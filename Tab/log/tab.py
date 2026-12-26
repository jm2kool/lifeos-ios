#!/usr/bin/env python3
"""Works out what this Claude chat would have cost on the API, and prints the SQL that puts it on the tab.

  python3 Tab/log/tab.py --title "Chat title" --project Fathom --kind app --label "Added the day view"

It reads the session's own transcript, so the numbers are the real token counts. Run the printed SQL in the
pocket-money Supabase project. Logging the same chat twice is safe: usage is kept by hour and corrected, not added again.
On another branch: git fetch origin main && git show origin/main:Tab/log/tab.py | python3 - --title ...
"""
import argparse, glob, json, os, sys

# $ per million tokens: input, 5-minute cache write, 1-hour cache write, cache read, output
# from https://platform.claude.com/docs/en/about-claude/pricing.md, checked 2026-12-26
PRICES = {
    "fable-5-2": (8, 10, 16, .20, 40), "mythos-5-2": (8, 10, 16, .20, 40),
    "fable-5-1": (10, 12.5, 20, .25, 50), "mythos-5-1": (10, 12.5, 20, .25, 50),
    "fable-5": (10, 12.5, 20, 1, 50), "mythos-5": (10, 12.5, 20, 1, 50),
    "opus-5-6": (4, 5, 8, .20, 20), "opus-5-5": (4, 5, 8, .20, 20),
    "opus-5": (5, 6.25, 10, .5, 25), "opus-4-8": (5, 6.25, 10, .5, 25), "opus-4-7": (5, 6.25, 10, .5, 25),
    "opus-4-6": (5, 6.25, 10, .5, 25), "opus-4-5": (5, 6.25, 10, .5, 25),
    "sonnet-5-6": (2, 2.5, 4, .10, 10), "sonnet-5-5": (2, 2.5, 4, .10, 10), "sonnet-5": (2, 2.5, 4, .20, 10),
    "sonnet-4-6": (3, 3.75, 6, .3, 15), "sonnet-4-5": (3, 3.75, 6, .3, 15),
    "haiku-5-5": (.1, .125, .2, .01, .5), "haiku-4-5": (1, 1.25, 2, .1, 5),
}
HAIKU_LONG = (.5, .625, 1, .05, 2.5)  # Haiku 5.5, prompts over 100,000 tokens
SEARCH = 0.01  # one web search


def price(model, prompt):
    name = model.removeprefix("claude-")
    key = next((k for k in sorted(PRICES, key=len, reverse=True) if name == k or name.startswith(k + "-20")), None)
    if key is None:
        sys.exit(f"No price for {model}. Add it to PRICES in Tab/log/tab.py from the pricing page.")
    return HAIKU_LONG if key == "haiku-5-5" and prompt > 100_000 else PRICES[key]


def cost(model, u):
    new, read, out = u.get("input_tokens") or 0, u.get("cache_read_input_tokens") or 0, u.get("output_tokens") or 0
    write = u.get("cache_creation_input_tokens") or 0
    hour = (u.get("cache_creation") or {}).get("ephemeral_1h_input_tokens") or 0
    p = price(model, new + read + write)
    usd = (new * p[0] + (write - hour) * p[1] + hour * p[2] + read * p[3] + out * p[4]) / 1e6
    if u.get("speed") == "fast":
        usd *= 2
    return usd + SEARCH * ((u.get("server_tool_use") or {}).get("web_search_requests") or 0)


def transcripts(root, session):
    """The main transcript and its subagents'. Without a session id: everything, which is right in a cloud container."""
    files = glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True)
    mine = [f for f in files if session and session in f]
    return mine or (files if os.environ.get("CLAUDE_CODE_REMOTE") else [])


def usage(files):
    seen = {}
    for path in files:
        for line in open(path, encoding="utf-8", errors="replace"):
            try:
                d = json.loads(line)
            except ValueError:
                continue
            m = d.get("message")
            if d.get("type") != "assistant" or not isinstance(m, dict) or not m.get("usage") or not m.get("id"):
                continue
            if not str(m.get("model", "")).startswith("claude-"):
                continue  # messages Claude Code writes itself
            old = seen.get(m["id"])  # one reply is several lines with the same id
            if old is None or (m["usage"].get("output_tokens") or 0) >= (old[2].get("output_tokens") or 0):
                seen[m["id"]] = (old[0] if old else d["timestamp"], m["model"], m["usage"])
    rows = {}
    for at, model, u in seen.values():
        r = rows.setdefault((at[:13] + ":00:00Z", model), dict(i=0, o=0, r=0, w=0, c=0.0))
        r["i"] += u.get("input_tokens") or 0
        r["o"] += u.get("output_tokens") or 0
        r["r"] += u.get("cache_read_input_tokens") or 0
        r["w"] += u.get("cache_creation_input_tokens") or 0
        r["c"] += cost(model, u)
    times = sorted(v[0] for v in seen.values())
    return [dict(h=h, m=m, **{**r, "c": round(r["c"], 6)}) for (h, m), r in sorted(rows.items())], times


def main():
    a = argparse.ArgumentParser(description="Print the SQL that logs this chat's API cost")
    a.add_argument("--title", required=True)
    a.add_argument("--project", required=True, help="the app or thing worked on, spelled as in earlier logs")
    a.add_argument("--kind", default="app", choices=["app", "website", "video", "image", "document", "research", "chat", "other"])
    a.add_argument("--label", required=True, help="what was just finished, in a few words")
    a.add_argument("--id", default=os.environ.get("CLAUDE_CODE_REMOTE_SESSION_ID") or os.environ.get("CLAUDE_CODE_SESSION_ID"))
    a.add_argument("--root", default=os.path.expanduser("~/.claude/projects"))
    a = a.parse_args()
    rows, times = usage(transcripts(a.root, os.environ.get("CLAUDE_CODE_SESSION_ID")))
    if not rows or not a.id:
        sys.exit("No usage found for this chat, so there is nothing to log.")
    p = dict(id=a.id.replace("cse_", "session_", 1), title=a.title, project=a.project, kind=a.kind, label=a.label,
             first_at=times[0], last_at=times[-1], usage=rows)
    text = json.dumps(p, ensure_ascii=False, separators=(",", ":"))
    tag = "$tab$"
    if tag in text:
        sys.exit("Leave $tab$ out of the text.")
    print(f"-- ${sum(r['c'] for r in rows):.2f} so far", file=sys.stderr)
    print(f"select public.tab_log({tag}{text}{tag}::jsonb);")


if __name__ == "__main__":
    main()
