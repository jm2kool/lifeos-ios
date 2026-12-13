// To-do widget for Scriptable: your open to-dos on the Home Screen or Lock Screen.
//
// Set up: in the To-do app, Settings > Widget > Copy widget key, then run this script once inside Scriptable.
// It reads the key from the clipboard and keeps it in Scriptable's Keychain. Run it again any time to see the list.
//
// Tap: paste To-do's LiveContainer launch URL into the widget's Parameter to open the app from the widget.

const STORE = "todo.widget.setup", LAST = "todo.widget.last"
const BLUE = new Color("#3478F6"), ORANGE = new Color("#FF9F0A")
const INK = Color.dynamic(new Color("#111111"), Color.white())
const SOFT = Color.dynamic(new Color("#111111", 0.6), new Color("#FFFFFF", 0.62))
const FAINT = Color.dynamic(new Color("#111111", 0.35), new Color("#FFFFFF", 0.38))

function readClipboard() {
  const clip = (Pasteboard.paste() || "").trim()
  if (!clip.startsWith("TODO-WIDGET ")) return null
  try {
    const s = JSON.parse(clip.slice("TODO-WIDGET ".length))
    if (s.url && s.key && s.token) return s
  } catch (e) {}
  return null
}

function setup() {
  if (!Keychain.contains(STORE)) return null
  try { return JSON.parse(Keychain.get(STORE)) } catch (e) { return null }
}

async function load() {
  const s = setup()
  if (!s) return { ok: false, message: "Run this script in Scriptable to connect." }
  const r = new Request(s.url.replace(/\/+$/, "") + "/rest/v1/rpc/todo_widget")
  r.method = "POST"
  r.timeoutInterval = 20
  r.headers = { "apikey": s.key, "Content-Type": "application/json" }
  r.body = JSON.stringify({ token: s.token })
  try {
    const j = await r.loadJSON()
    if (j && j.ok) { Keychain.set(LAST, JSON.stringify(j)); return j }
    return { ok: false, message: (j && (j.message || j.msg)) || "Couldn't load" }
  } catch (e) {
    if (Keychain.contains(LAST)) { const j = JSON.parse(Keychain.get(LAST)); j.stale = true; return j }
    return { ok: false, message: "Offline" }
  }
}

function when(item, today) {
  let day = ""
  if (item.due_date) {
    if (item.overdue) day = "Overdue"
    else if (!item.today) {
      const f = new DateFormatter(); f.dateFormat = "EEE d"
      day = f.string(new Date(item.due_date + "T00:00:00"))
    }
  }
  let time = ""
  if (item.due_time) {
    const [h, m] = item.due_time.split(":").map(Number)
    const f = new DateFormatter(); f.dateFormat = "h:mm a"
    const d = new Date(); d.setHours(h, m, 0, 0)
    time = f.string(d).toLowerCase()
  }
  return [day, time].filter(Boolean).join(" ")
}

function addRow(stack, item, size, today) {
  const row = stack.addStack()
  row.layoutHorizontally()
  row.centerAlignContent()
  const dot = row.addText("○")
  dot.font = Font.systemFont(size)
  dot.textColor = item.overdue ? ORANGE : FAINT
  row.addSpacer(6)
  const t = row.addText(item.title)
  t.font = Font.mediumSystemFont(size)
  t.textColor = INK
  t.lineLimit = 1
  row.addSpacer()
  const w = when(item, today)
  if (w) {
    row.addSpacer(4)
    const l = row.addText(w)
    l.font = Font.semiboldSystemFont(size - 3)
    l.textColor = item.overdue ? ORANGE : SOFT
  }
}

function build(d) {
  const fam = config.widgetFamily || "medium"
  const w = new ListWidget()
  w.refreshAfterDate = new Date(Date.now() + 5 * 60 * 1000)
  if (args.widgetParameter) w.url = args.widgetParameter

  if (!d.ok) {
    const t = w.addText(d.message)
    t.font = Font.mediumSystemFont(12)
    t.textColor = SOFT
    return w
  }
  const items = d.items || []

  if (fam === "accessoryCircular") {
    w.addAccessoryWidgetBackground = true
    const s = w.addStack(); s.layoutVertically(); s.centerAlignContent()
    const n = s.addText(String(d.open)); n.font = Font.boldRoundedSystemFont(22); n.centerAlignText()
    const l = s.addText("to-do"); l.font = Font.mediumSystemFont(9); l.centerAlignText()
    return w
  }
  if (fam === "accessoryInline") {
    const t = w.addText(items.length ? `${d.open} · ${items[0].title}` : "Nothing to do")
    return w
  }
  if (fam === "accessoryRectangular") {
    if (!items.length) { w.addText("All clear").font = Font.mediumSystemFont(13); return w }
    for (const it of items.slice(0, 3)) {
      const w2 = when(it)
      const t = w.addText((w2 ? w2 + "  " : "") + it.title)
      t.font = Font.mediumSystemFont(12)
      t.lineLimit = 1
    }
    return w
  }

  w.setPadding(14, 16, 14, 16)
  const head = w.addStack()
  head.centerAlignContent()
  const title = head.addText("To-do")
  title.font = Font.boldRoundedSystemFont(fam === "small" ? 15 : 16)
  title.textColor = BLUE
  head.addSpacer()
  const count = head.addText(d.open ? String(d.open) : "")
  count.font = Font.semiboldRoundedSystemFont(14)
  count.textColor = SOFT
  w.addSpacer(8)

  if (!items.length) {
    const t = w.addText("All clear")
    t.font = Font.mediumSystemFont(14); t.textColor = SOFT
    w.addSpacer()
    return w
  }
  const max = fam === "small" ? 4 : fam === "large" || fam === "extraLarge" ? 12 : 5
  const size = fam === "small" ? 12 : 13
  const list = w.addStack(); list.layoutVertically(); list.spacing = fam === "large" ? 9 : 6
  for (const it of items.slice(0, max)) {
    if (fam === "small") {
      const t = list.addText("○ " + it.title)
      t.font = Font.mediumSystemFont(size); t.lineLimit = 1
      t.textColor = it.overdue ? ORANGE : INK
    } else addRow(list, it, size)
  }
  w.addSpacer()
  if (d.open > max) {
    const more = w.addText(`+${d.open - max} more`)
    more.font = Font.mediumSystemFont(11); more.textColor = FAINT
  }
  if (d.stale) {
    const s = w.addText("offline"); s.font = Font.mediumSystemFont(9); s.textColor = FAINT
  }
  return w
}

// ---------- run ----------
if (config.runsInApp) {
  const fresh = readClipboard()
  if (fresh) {
    Keychain.set(STORE, JSON.stringify(fresh))
    Pasteboard.copy("")
    const a = new Alert(); a.title = "Connected"; a.message = "Now add a Scriptable widget and pick this script."; a.addAction("OK")
    await a.present()
  } else if (!setup()) {
    const a = new Alert(); a.title = "Copy the widget key first"
    a.message = "In To-do, open Settings > Widget > Copy widget key, then run this script again."
    a.addAction("OK"); await a.present()
    Script.complete()
    return
  }
}
const data = await load()
const widget = build(data)
if (config.runsInWidget) Script.setWidget(widget)
else await widget.presentMedium()
Script.complete()
