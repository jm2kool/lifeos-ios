// Pocket Money widget for Scriptable.
// Shows what's left this cycle, today's daily limit and the next payback or bill.
// First run it inside Scriptable: it asks for three things from Pocket Money > Settings > Shortcut and widget,
// keeps them in Scriptable's Keychain, and then works as a home screen or lock screen widget.
// Run it again in the app any time to change them.
// To open Pocket Money when you tap the widget: in LiveContainer, hold Pocket Money > Add to Home Screen >
// Copy Launch URL, then hold the widget > Edit Widget and paste it into Parameter.

const KEYS = { url: "pm.url", key: "pm.publickey", token: "pm.widgetkey" }
const GOLD = new Color("#E8C886"), WARM = new Color("#F0A160"), SOFT = new Color("#FFFFFF", 0.62), FAINT = new Color("#FFFFFF", 0.38)

function serif(size) { return new Font("Georgia", size) }

function rupees(paise) {
  const n = Math.round(Math.abs(paise) / 100)
  // Indian grouping: 1,23,456
  const s = String(n)
  const last3 = s.slice(-3), rest = s.slice(0, -3)
  const grouped = rest ? rest.replace(/\B(?=(\d{2})+(?!\d))/g, ",") + "," + last3 : last3
  return (paise < 0 ? "−₹" : "₹") + grouped
}

function shortDate(iso) {
  const d = new Date(iso + "T00:00:00+05:30")
  const f = new DateFormatter(); f.dateFormat = "d MMM"
  return f.string(d)
}

async function setUp() {
  const a = new Alert()
  a.title = "Connect Pocket Money"
  a.message = "Copy these from Pocket Money > Settings > Shortcut and widget."
  a.addTextField("Database address (https://…supabase.co)", Keychain.contains(KEYS.url) ? Keychain.get(KEYS.url) : "")
  a.addTextField("Public key (sb_publishable_…)", Keychain.contains(KEYS.key) ? Keychain.get(KEYS.key) : "")
  a.addTextField("Widget key (pm_read_…)", Keychain.contains(KEYS.token) ? Keychain.get(KEYS.token) : "")
  a.addAction("Save")
  a.addCancelAction("Cancel")
  if (await a.present() === -1) return false
  const url = a.textFieldValue(0).trim().replace(/\/+$/, ""), key = a.textFieldValue(1).trim(), token = a.textFieldValue(2).trim()
  if (!url || !key || !token) return false
  Keychain.set(KEYS.url, url); Keychain.set(KEYS.key, key); Keychain.set(KEYS.token, token)
  return true
}

async function load() {
  if (!Keychain.contains(KEYS.url) || !Keychain.contains(KEYS.token)) return { ok: false, message: "Open Scriptable and run this script to connect." }
  const r = new Request(Keychain.get(KEYS.url) + "/rest/v1/rpc/widget_summary")
  r.method = "POST"
  r.timeoutInterval = 20
  r.headers = { "apikey": Keychain.get(KEYS.key), "Content-Type": "application/json" }
  r.body = JSON.stringify({ token: Keychain.get(KEYS.token) })
  try {
    const j = await r.loadJSON()
    if (j && j.ok) {
      Keychain.set("pm.last", JSON.stringify(j))
      return j
    }
    return { ok: false, message: (j && (j.message || j.msg)) || "Couldn't load" }
  } catch (e) {
    // offline: show the last good numbers
    if (Keychain.contains("pm.last")) { const j = JSON.parse(Keychain.get("pm.last")); j.stale = true; return j }
    return { ok: false, message: "Offline" }
  }
}

function background(w, tight) {
  const g = new LinearGradient()
  g.colors = tight ? [new Color("#3A1A10"), new Color("#0A0606"), new Color("#000000")] : [new Color("#2E2414"), new Color("#0B0907"), new Color("#000000")]
  g.locations = [0, 0.55, 1]
  g.startPoint = new Point(0.2, 0); g.endPoint = new Point(0.8, 1)
  w.backgroundGradient = g
}

function small(d) {
  const w = new ListWidget()
  const tight = d.safe_per_day_paise < 5000 || d.today_spent_paise > d.safe_per_day_paise
  background(w, tight)
  w.setPadding(14, 14, 12, 14)
  const l = w.addText("LEFT"); l.font = Font.semiboldSystemFont(10); l.textColor = FAINT
  w.addSpacer(2)
  const b = w.addText(rupees(d.balance_paise)); b.font = serif(30); b.textColor = Color.white(); b.minimumScaleFactor = 0.5; b.lineLimit = 1
  const o = w.addText("of " + rupees(d.reset_amount_paise) + " · " + d.days_left + (d.days_left == 1 ? " day" : " days"))
  o.font = Font.systemFont(10); o.textColor = SOFT
  w.addSpacer()
  const t = w.addText("Today " + rupees(d.today_spent_paise) + " / " + rupees(d.safe_per_day_paise))
  t.font = Font.mediumSystemFont(11); t.textColor = tight ? WARM : GOLD; t.lineLimit = 1; t.minimumScaleFactor = 0.7
  return w
}

function medium(d) {
  const w = new ListWidget()
  const tight = d.safe_per_day_paise < 5000 || d.today_spent_paise > d.safe_per_day_paise
  background(w, tight)
  w.setPadding(14, 16, 14, 16)
  const row = w.addStack(); row.centerAlignContent()
  const left = row.addStack(); left.layoutVertically()
  const l = left.addText("LEFT THIS CYCLE"); l.font = Font.semiboldSystemFont(10); l.textColor = FAINT
  const b = left.addText(rupees(d.balance_paise)); b.font = serif(36); b.textColor = Color.white(); b.minimumScaleFactor = 0.5; b.lineLimit = 1
  const o = left.addText("of " + rupees(d.reset_amount_paise) + " · resets " + shortDate(d.next_reset)); o.font = Font.systemFont(11); o.textColor = SOFT
  row.addSpacer()
  const right = row.addStack(); right.layoutVertically()
  const dl = right.addText("Daily limit"); dl.font = Font.systemFont(11); dl.textColor = SOFT
  const dv = right.addText(rupees(d.safe_per_day_paise)); dv.font = serif(24); dv.textColor = tight ? WARM : GOLD
  const ts = right.addText(rupees(d.today_spent_paise) + " today"); ts.font = Font.systemFont(11); ts.textColor = FAINT
  w.addSpacer()
  if (d.next) {
    const n = w.addText("Next: " + d.next.name + " " + rupees(d.next.amount_paise) + " on " + shortDate(d.next.date))
    n.font = Font.systemFont(11); n.textColor = SOFT; n.lineLimit = 1
  } else {
    const n = w.addText(d.days_left + (d.days_left == 1 ? " day" : " days") + " to go"); n.font = Font.systemFont(11); n.textColor = SOFT
  }
  return w
}

function lock(d, family) {
  const w = new ListWidget()
  if (family === "accessoryInline") {
    w.addText(rupees(d.balance_paise) + " left · " + rupees(d.safe_per_day_paise) + "/day")
    return w
  }
  if (family === "accessoryCircular") {
    const t = w.addText(rupees(d.safe_per_day_paise)); t.font = Font.semiboldSystemFont(12); t.minimumScaleFactor = 0.5; t.centerAlignText()
    const s = w.addText("a day"); s.font = Font.systemFont(9); s.centerAlignText()
    return w
  }
  const b = w.addText(rupees(d.balance_paise) + " left"); b.font = Font.semiboldSystemFont(15)
  const s = w.addText(rupees(d.safe_per_day_paise) + " a day · " + d.days_left + "d"); s.font = Font.systemFont(12)
  const t = w.addText(rupees(d.today_spent_paise) + " spent today"); t.font = Font.systemFont(12)
  return w
}

function problem(text) {
  const w = new ListWidget()
  background(w, false)
  const t = w.addText("Pocket Money"); t.font = serif(16); t.textColor = GOLD
  w.addSpacer(4)
  const m = w.addText(text); m.font = Font.systemFont(11); m.textColor = SOFT
  return w
}

if (config.runsInApp) {
  // tapping the widget only shows the numbers; running the script yourself lets you change the keys
  const viewOnly = args.queryParameters && args.queryParameters.view === "1" && Keychain.contains(KEYS.token)
  const ok = viewOnly ? true : await setUp()
  if (ok) {
    const d = await load()
    const w = d.ok ? medium(d) : problem(d.message)
    await w.presentMedium()
  }
  Script.complete()
} else {
  const d = await load()
  const fam = config.widgetFamily || "small"
  let w
  if (!d.ok) w = problem(d.message)
  else if (fam.startsWith("accessory")) w = lock(d, fam)
  else if (fam === "small") w = small(d)
  else w = medium(d)
  // put Pocket Money's launch URL from LiveContainer in the widget's Parameter to open the app on tap
  w.url = (args.widgetParameter || "").includes("://") ? args.widgetParameter.trim() : "scriptable:///run/" + encodeURIComponent(Script.name()) + "?view=1"
  w.refreshAfterDate = new Date(Date.now() + 15 * 60 * 1000)
  Script.setWidget(w)
  Script.complete()
}
