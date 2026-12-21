// Pocket Money widget for Scriptable. Halo look: small, medium, large, extra large and lock screen.
//
// First run it inside Scriptable: it asks for three things from Pocket Money > Settings > Shortcut and widget,
// keeps them in Scriptable's Keychain, and then works as a widget. Run it again in the app to change them.
//
// Extra large (iOS 27, a whole Home Screen page): needs Scriptable 1.8.3 or later. If the widget ever shows
// the large layout at that size, add the word xl to the widget's Parameter.
//
// Tapping:
// - The ↻ button fetches fresh numbers.
// - Paste Pocket Money's LiveContainer launch URL into the widget's Parameter
//   (LiveContainer: hold Pocket Money > Add to Home Screen > Copy Launch URL; then hold the widget > Edit Widget).
//   Then tapping the widget opens Pocket Money, and on the extra large widget the Log, Top up and Inbox
//   buttons open Pocket Money straight to that screen.
//   With no Parameter, tapping fetches fresh numbers, and the buttons explain how to set it up.

const KEYS = { url: "pm.url", key: "pm.publickey", token: "pm.widgetkey" }
const GOLD = new Color("#E8C886"), WARM = new Color("#F0A160")
const WHITE = Color.white(), SOFT = new Color("#FFFFFF", 0.66), FAINT = new Color("#FFFFFF", 0.4), TRACK = new Color("#FFFFFF", 0.12)

const serif = size => new Font("Georgia", size)
const label = size => Font.semiboldRoundedSystemFont(size)

function rupees(paise) {
  const n = Math.round(Math.abs(paise || 0) / 100)
  const s = String(n), last3 = s.slice(-3), rest = s.slice(0, -3)
  const grouped = rest ? rest.replace(/\B(?=(\d{2})+(?!\d))/g, ",") + "," + last3 : last3
  return (paise < 0 ? "−₹" : "₹") + grouped
}
function day(iso, fmt) {
  const f = new DateFormatter(); f.dateFormat = fmt
  return f.string(new Date(iso + "T00:00:00+05:30"))
}
function clock(iso) {
  const f = new DateFormatter(); f.dateFormat = "h:mm a"
  return f.string(iso ? new Date(iso) : new Date()).toLowerCase()
}
const plural = (n, w) => n + " " + w + (n == 1 ? "" : "s")

// ---------- data ----------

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
    if (j && j.ok) { Keychain.set("pm.last", JSON.stringify(j)); return j }
    return { ok: false, message: (j && (j.message || j.msg)) || "Couldn't load" }
  } catch (e) {
    if (Keychain.contains("pm.last")) { const j = JSON.parse(Keychain.get("pm.last")); j.stale = true; return j }
    return { ok: false, message: "Offline" }
  }
}

// the allowance plus any top ups this cycle
const pot = d => (d.reset_amount_paise || 0) + (d.topped_up_paise || 0)
const ofPot = d => "of " + rupees(d.reset_amount_paise) + (d.topped_up_paise > 0 ? " + " + rupees(d.topped_up_paise) : "")
const isTight = d => d.safe_per_day_paise < 5000 || d.today_spent_paise > d.safe_per_day_paise
const todayColor = d => d.today_spent_paise > d.safe_per_day_paise ? WARM : GOLD

// ---------- drawing ----------

function canvas(w, h) {
  const c = new DrawContext()
  c.size = new Size(w, h); c.opaque = false; c.respectScreenScale = true
  return c
}
function pill(c, x, y, w, h, color) {
  if (w <= 0) return
  const p = new Path(); p.addRoundedRect(new Rect(x, y, w, h), h / 2, h / 2)
  c.addPath(p); c.setFillColor(color); c.fillPath()
}

// a bar: the filled share, and an optional thin marker for where you'd be if spending evenly
function bar(width, height, frac, color, marker) {
  const c = canvas(width, height + 4)
  pill(c, 0, 2, width, height, TRACK)
  if (frac > 0) pill(c, 0, 2, Math.max(height, width * Math.min(frac, 1)), height, color)
  if (marker != null) {
    c.setFillColor(new Color("#FFFFFF", 0.75))
    c.fillRect(new Rect(Math.min(width - 2, Math.max(0, width * marker)), 0, 2, height + 4))
  }
  return c.getImage()
}

// 7 rounded bars for the last week, a dotted line at the daily limit, day letters underneath
function weekChart(d, width, height) {
  const week = d.week || []
  const lab = 14, plotH = height - lab
  const c = canvas(width, height)
  const max = Math.max(d.safe_per_day_paise * 1.25, ...week.map(x => x.spent_paise), 1)
  const gap = width * 0.06, bw = (width - gap * 6) / 7
  week.forEach((x, i) => {
    const bx = i * (bw + gap)
    pill(c, bx, 0, bw, plotH, new Color("#FFFFFF", 0.06))
    const h = Math.max(x.spent_paise > 0 ? 4 : 0, plotH * x.spent_paise / max)
    const isToday = i === week.length - 1
    const col = x.spent_paise > d.safe_per_day_paise ? WARM : isToday ? GOLD : new Color("#E8C886", 0.45)
    if (h > 0) {
      const r = Math.min(bw / 2, 5)
      const p = new Path(); p.addRoundedRect(new Rect(bx, plotH - h, bw, h), r, r)
      c.addPath(p); c.setFillColor(col); c.fillPath()
    }
    c.setFont(Font.semiboldSystemFont(9)); c.setTextColor(isToday ? GOLD : FAINT); c.setTextAlignedCenter()
    c.drawTextInRect(day(x.date, "EEEEE"), new Rect(bx - 2, plotH + 2, bw + 4, 12))
  })
  const ly = plotH - plotH * d.safe_per_day_paise / max
  c.setFillColor(new Color("#FFFFFF", 0.35))
  for (let x = 0; x < width; x += 6) c.fillRect(new Rect(x, ly, 3, 1))
  return c.getImage()
}

// a ring drawn from fine dots, so it stays crisp without arc support
function ring(size, frac, color, thickness) {
  const c = canvas(size, size)
  const r = size / 2 - thickness / 2, cx = size / 2, cy = size / 2, steps = 160
  for (let i = 0; i < steps; i++) {
    const a = -Math.PI / 2 + (i / steps) * Math.PI * 2
    c.setFillColor(i / steps < Math.min(frac, 1) ? color : TRACK)
    c.fillEllipse(new Rect(cx + r * Math.cos(a) - thickness / 2, cy + r * Math.sin(a) - thickness / 2, thickness, thickness))
  }
  return c.getImage()
}

// ---------- pieces ----------

function background(w, tight) {
  const g = new LinearGradient()
  g.colors = tight ? [new Color("#40200F"), new Color("#120A07"), new Color("#000000")] : [new Color("#332714"), new Color("#100C08"), new Color("#000000")]
  g.locations = [0, 0.5, 1]
  g.startPoint = new Point(0.15, 0); g.endPoint = new Point(0.85, 1)
  w.backgroundGradient = g
}
function text(stack, s, font, color, opts = {}) {
  const t = stack.addText(s); t.font = font; t.textColor = color
  t.lineLimit = opts.lines || 1
  if (opts.scale) t.minimumScaleFactor = opts.scale
  return t
}
function refreshButton(stack, url) {
  const b = stack.addStack()
  b.size = new Size(24, 24); b.cornerRadius = 12; b.backgroundColor = new Color("#FFFFFF", 0.1); b.centerAlignContent()
  const i = b.addImage(SFSymbol.named("arrow.clockwise").image)
  i.imageSize = new Size(11, 11); i.tintColor = GOLD
  b.url = url
}
function header(stack, d, refreshURL) {
  const row = stack.addStack(); row.centerAlignContent()
  text(row, "POCKET MONEY", label(9), GOLD)
  if (d.inbox_count > 0) {
    row.addSpacer(6)
    const chip = row.addStack(); chip.setPadding(1, 5, 1, 5); chip.cornerRadius = 6; chip.backgroundColor = new Color("#F0A160", 0.22)
    text(chip, d.inbox_count + " to sort", label(9), WARM)
  }
  row.addSpacer()
  text(row, (d.stale ? "offline · " : "") + clock(d.as_of), Font.systemFont(9), FAINT)
  if (refreshURL) { row.addSpacer(6); refreshButton(row, refreshURL) }
}
function nextLine(stack, n, font) {
  const row = stack.addStack(); row.centerAlignContent()
  const i = row.addImage(SFSymbol.named("calendar").image); i.imageSize = new Size(10, 10); i.tintColor = FAINT
  row.addSpacer(4)
  text(row, n.name.trim() + " " + rupees(n.amount_paise) + " · " + day(n.date, "d MMM"), font, SOFT, { scale: 0.8 })
}
function cycleFracs(d) {
  const spentFrac = pot(d) > 0 ? 1 - d.balance_paise / pot(d) : 0
  const total = Math.max(1, Math.round((new Date(d.next_reset) - new Date(d.cycle_start)) / 86400000))
  return { spentFrac, timeFrac: 1 - d.days_left / total }
}
const cycleColor = f => f.spentFrac > f.timeFrac + 0.05 ? WARM : GOLD

// ---------- sizes ----------

function small(d) {
  const w = new ListWidget(); background(w, isTight(d)); w.setPadding(14, 14, 12, 14)
  const top = w.addStack(); top.centerAlignContent()
  text(top, "LEFT", label(9), GOLD); top.addSpacer()
  if (d.inbox_count > 0) text(top, "● " + d.inbox_count, label(9), WARM)
  w.addSpacer(2)
  text(w, rupees(d.balance_paise), serif(30), WHITE, { scale: 0.5 })
  text(w, plural(d.days_left, "day") + " · resets " + day(d.next_reset, "d MMM"), Font.systemFont(10), SOFT, { scale: 0.8 })
  w.addSpacer()
  const row = w.addStack(); row.centerAlignContent()
  const frac = d.safe_per_day_paise > 0 ? d.today_spent_paise / d.safe_per_day_paise : 1
  row.addImage(ring(40, frac, todayColor(d), 5)).imageSize = new Size(40, 40)
  row.addSpacer(8)
  const col = row.addStack(); col.layoutVertically()
  text(col, "TODAY", label(8), FAINT)
  text(col, rupees(d.today_spent_paise), serif(17), todayColor(d), { scale: 0.6 })
  text(col, "of " + rupees(d.safe_per_day_paise), Font.systemFont(10), SOFT, { scale: 0.7 })
  return w
}

function medium(d, refreshURL) {
  const w = new ListWidget(); background(w, isTight(d)); w.setPadding(13, 15, 13, 15)
  header(w, d, refreshURL)
  w.addSpacer(6)
  const row = w.addStack()

  const left = row.addStack(); left.layoutVertically(); left.size = new Size(150, 0)
  text(left, "LEFT THIS CYCLE", label(8), FAINT)
  text(left, rupees(d.balance_paise), serif(32), WHITE, { scale: 0.5 })
  text(left, ofPot(d) + " · " + plural(d.days_left, "day") + " left", Font.systemFont(10), SOFT, { scale: 0.8 })
  left.addSpacer(7)
  const f = cycleFracs(d)
  left.addImage(bar(150, 6, f.spentFrac, cycleColor(f), f.timeFrac)).imageSize = new Size(150, 10)
  left.addSpacer()
  if (d.next) nextLine(left, d.next, Font.systemFont(10))
  else text(left, "Resets " + day(d.next_reset, "EEE d MMM"), Font.systemFont(10), SOFT)

  row.addSpacer()
  const right = row.addStack(); right.layoutVertically(); right.size = new Size(130, 0)
  const tr = right.addStack(); tr.bottomAlignContent()
  text(tr, rupees(d.today_spent_paise), serif(20), todayColor(d), { scale: 0.6 })
  tr.addSpacer(4)
  text(tr, "of " + rupees(d.safe_per_day_paise) + " today", Font.systemFont(10), SOFT, { scale: 0.7 })
  right.addSpacer(6)
  right.addImage(weekChart(d, 130, 62)).imageSize = new Size(130, 62)
  return w
}

function large(d, refreshURL) {
  const w = new ListWidget(); background(w, isTight(d)); w.setPadding(15, 16, 14, 16)
  header(w, d, refreshURL)
  w.addSpacer(8)

  text(w, "LEFT THIS CYCLE", label(9), FAINT)
  const hero = w.addStack(); hero.bottomAlignContent()
  text(hero, rupees(d.balance_paise), serif(42), WHITE, { scale: 0.5 })
  hero.addSpacer(6)
  text(hero, ofPot(d) + (d.topped_up_paise > 0 ? " topped up" : ""), Font.systemFont(12), SOFT)
  w.addSpacer(6)
  const f = cycleFracs(d)
  w.addImage(bar(306, 7, f.spentFrac, cycleColor(f), f.timeFrac)).imageSize = new Size(306, 11)
  const under = w.addStack()
  text(under, "Started " + day(d.cycle_start, "d MMM"), Font.systemFont(9), FAINT); under.addSpacer()
  text(under, "Resets " + day(d.next_reset, "d MMM"), Font.systemFont(9), FAINT)

  w.addSpacer(10)
  const tiles = w.addStack(); tiles.spacing = 8
  const tile = (title, value, sub, color) => {
    const t = tiles.addStack(); t.layoutVertically(); t.size = new Size(97, 56)
    t.setPadding(7, 9, 7, 9); t.cornerRadius = 12; t.backgroundColor = new Color("#FFFFFF", 0.07)
    text(t, title, label(8), FAINT)
    text(t, value, serif(18), color, { scale: 0.5 })
    text(t, sub, Font.systemFont(9), SOFT, { scale: 0.7 })
  }
  tile("DAILY LIMIT", rupees(d.safe_per_day_paise), plural(d.days_left, "day") + " to go", GOLD)
  tile("TODAY", rupees(d.today_spent_paise),
    d.today_spent_paise > d.safe_per_day_paise ? "over the limit" : rupees(d.safe_per_day_paise - d.today_spent_paise) + " to spare", todayColor(d))
  tile("THIS CYCLE", rupees(d.spent_paise), plural(d.payments_count || 0, "payment"), WHITE)

  w.addSpacer(10)
  const mid = w.addStack()
  const wk = mid.addStack(); wk.layoutVertically(); wk.size = new Size(140, 0)
  text(wk, "LAST 7 DAYS", label(8), FAINT); wk.addSpacer(4)
  wk.addImage(weekChart(d, 140, 74)).imageSize = new Size(140, 74)
  mid.addSpacer()
  const cats = mid.addStack(); cats.layoutVertically(); cats.size = new Size(150, 0)
  text(cats, "WHERE IT WENT", label(8), FAINT); cats.addSpacer(5)
  const list = (d.categories || []).slice(0, 4)
  if (!list.length) text(cats, "Nothing spent yet", Font.systemFont(10), SOFT)
  const most = Math.max(1, ...list.map(c => c.spent_paise))
  list.forEach(c => {
    const r = cats.addStack(); r.centerAlignContent()
    text(r, c.name, Font.systemFont(10), SOFT, { scale: 0.7 }); r.addSpacer()
    text(r, rupees(c.spent_paise), Font.mediumSystemFont(10), WHITE)
    cats.addSpacer(2)
    cats.addImage(bar(150, 3, c.spent_paise / most, new Color(c.color || "#E8C886"))).imageSize = new Size(150, 7)
    cats.addSpacer(3)
  })

  w.addSpacer()
  const up = d.upcoming || []
  if (up.length) up.slice(0, 2).forEach(n => nextLine(w, n, Font.systemFont(10)))
  else text(w, "No paybacks or bills before " + day(d.next_reset, "d MMM"), Font.systemFont(10), FAINT)
  return w
}

// ---------- extra large (iOS 27, a whole Home Screen page) ----------

// Names from receipts often come in capitals or with GPay's "by … on your behalf" tail.
function niceName(s) {
  let n = String(s || "").replace(/\s+by\s+.*\s+on your behalf\s*$/i, "").trim()
  if (n && n === n.toUpperCase()) n = n.toLowerCase().replace(/\b\p{L}/gu, ch => ch.toUpperCase())
  return n || "Payment"
}
// "Today, 9:03 pm", "Yesterday, 7:09 pm", "Sat 19 Dec, 1:46 pm"
function when(iso) {
  const t = new Date(iso), f = new DateFormatter()
  f.dateFormat = "yyyy-MM-dd"
  const k = f.string(t), now = new Date()
  const today = f.string(now), yday = f.string(new Date(now.getTime() - 86400000))
  const time = clock(iso)
  if (k === today) return "Today, " + time
  if (k === yday) return "Yesterday, " + time
  f.dateFormat = "EEE d MMM"
  return f.string(t) + ", " + time
}
function ago(iso) {
  const m = Math.max(0, Math.round((Date.now() - new Date(iso).getTime()) / 60000))
  if (m < 1) return "just now"
  if (m < 60) return m + " min ago"
  const h = Math.round(m / 60)
  if (h < 24) return plural(h, "hour") + " ago"
  return plural(Math.round(h / 24), "day") + " ago"
}
const signed = p => (p.direction === "credit" ? "+" : "") + rupees(p.amount_paise)
function payIcon(p) {
  if (p.kind === "topup") return "plus.circle.fill"
  if (p.direction === "credit") return "arrow.down.left.circle.fill"
  return p.paid_with === "fam" ? "creditcard.circle.fill" : "arrow.up.right.circle.fill"
}

// spending for every day of the cycle so far, with the even-spending line dotted across
function cycleChart(d, width, height) {
  const days = d.cycle_days || d.week || []
  const lab = 14, plotH = height - lab
  const c = canvas(width, height)
  const total = Math.max(1, Math.round((new Date(d.next_reset) - new Date(d.cycle_start)) / 86400000))
  const even = pot(d) / total
  const max = Math.max(even * 1.6, ...days.map(x => x.spent_paise), 1)
  const n = Math.max(days.length, 7)
  const gap = Math.max(2, width / n * 0.22), bw = (width - gap * (n - 1)) / n
  days.forEach((x, i) => {
    const bx = i * (bw + gap)
    const h = Math.max(x.spent_paise > 0 ? 3 : 0, plotH * x.spent_paise / max)
    const isToday = i === days.length - 1
    const col = x.spent_paise > even ? WARM : isToday ? GOLD : new Color("#E8C886", 0.5)
    pill(c, bx, 0, bw, plotH, new Color("#FFFFFF", 0.05))
    if (h > 0) {
      const r = Math.min(bw / 2, 4)
      const p = new Path(); p.addRoundedRect(new Rect(bx, plotH - h, bw, h), r, r)
      c.addPath(p); c.setFillColor(col); c.fillPath()
    }
    // day numbers every few bars, kept clear of "Today", which sits flush with the right edge
    const every = Math.max(1, Math.ceil(n / 6)), cx = bx + bw / 2
    c.setFont(Font.semiboldSystemFont(10))
    if (isToday) {
      c.setTextColor(GOLD); c.setTextAlignedRight()
      c.drawTextInRect("Today", new Rect(width - 40, plotH + 2, 40, 12))
    } else if (i % every === 0 && cx + 10 < width - 46) {
      c.setTextColor(FAINT); c.setTextAlignedCenter()
      const lx = Math.max(0, cx - 12)
      c.drawTextInRect(day(x.date, "d"), new Rect(lx, plotH + 2, 24, 12))
    }
  })
  const ly = plotH - plotH * even / max
  c.setFillColor(new Color("#FFFFFF", 0.35))
  for (let x = 0; x < width; x += 6) c.fillRect(new Rect(x, ly, 3, 1))
  return c.getImage()
}

function card(stack, w, h) {
  const t = stack.addStack(); t.layoutVertically()
  t.size = new Size(w, h); t.setPadding(9, 11, 9, 11); t.cornerRadius = 14; t.backgroundColor = new Color("#FFFFFF", 0.07)
  return t
}
function button(stack, w, symbol, title, url, strong) {
  const b = stack.addStack(); b.size = new Size(w, 38); b.cornerRadius = 19; b.centerAlignContent()
  b.backgroundColor = strong ? new Color("#E8C886", 0.92) : new Color("#FFFFFF", 0.1)
  const ink = strong ? new Color("#1A140C") : GOLD
  const i = b.addImage(SFSymbol.named(symbol).image); i.imageSize = new Size(14, 14); i.tintColor = ink
  b.addSpacer(6)
  text(b, title, Font.semiboldRoundedSystemFont(14), ink)
  b.url = url
}

// W is the width inside the padding: about 321 points on a 6.1-inch iPhone
function extraLarge(d, links) {
  const screenW = Device.screenSize().width
  const W = Math.round(Math.min(screenW, 430) * 0.82)
  const w = new ListWidget(); background(w, isTight(d)); w.setPadding(16, 16, 15, 16)

  // header
  const row = w.addStack(); row.centerAlignContent()
  text(row, "POCKET MONEY", label(11), GOLD)
  if (d.inbox_count > 0) {
    row.addSpacer(7)
    const chip = row.addStack(); chip.setPadding(2, 7, 2, 7); chip.cornerRadius = 8; chip.backgroundColor = new Color("#F0A160", 0.22)
    text(chip, d.inbox_count + " to sort", label(11), WARM)
    if (links.inbox) chip.url = links.inbox
  }
  row.addSpacer()
  text(row, (d.stale ? "offline · " : "") + clock(d.as_of), Font.systemFont(11), FAINT)
  row.addSpacer(7); refreshButton(row, links.refreshXL)

  // the money left, big
  w.addSpacer(6)
  text(w, "LEFT THIS CYCLE", label(11), FAINT)
  text(w, rupees(d.balance_paise), serif(52), WHITE, { scale: 0.5 })
  text(w, ofPot(d) + " · " + plural(d.days_left, "day") + " left · resets " + day(d.next_reset, "d MMM"),
    Font.systemFont(13), SOFT, { scale: 0.75 })
  w.addSpacer(6)
  const f = cycleFracs(d)
  w.addImage(bar(W, 8, f.spentFrac, cycleColor(f), f.timeFrac)).imageSize = new Size(W, 12)

  // three tiles
  w.addSpacer(8)
  const tiles = w.addStack(); tiles.spacing = 8
  const tws = [Math.floor((W - 16) / 3), Math.floor((W - 16) / 3)]; tws.push(W - 16 - tws[0] - tws[1])
  let ti = 0
  const elapsed = Math.max(1, (d.cycle_days || []).length)
  const tile = (title, value, sub, color) => {
    const t = card(tiles, tws[ti++], 60)
    text(t, title, label(10), FAINT)
    text(t, value, serif(22), color, { scale: 0.5 })
    text(t, sub, Font.systemFont(11), SOFT, { scale: 0.7 })
  }
  tile("DAILY LIMIT", rupees(d.safe_per_day_paise), plural(d.days_left, "day") + " to go", GOLD)
  tile("TODAY", rupees(d.today_spent_paise),
    d.today_spent_paise > d.safe_per_day_paise ? rupees(d.today_spent_paise - d.safe_per_day_paise) + " over" : rupees(d.safe_per_day_paise - d.today_spent_paise) + " to spare", todayColor(d))
  tile("SPENT", rupees(d.spent_paise), rupees(Math.round(d.spent_paise / elapsed)) + " a day", WHITE)

  // last logged: where to pick up after a gap
  w.addSpacer(8)
  const recent = d.recent || []
  const box = card(w, W, 88)
  if (links.home) box.url = links.home
  const lt = box.addStack(); lt.centerAlignContent()
  text(lt, "LAST LOGGED", label(10), FAINT); lt.addSpacer()
  if (recent.length) text(lt, ago(recent[0].paid_at), Font.systemFont(10), FAINT)
  box.addSpacer(4)
  if (!recent.length) {
    text(box, "Nothing logged yet", serif(18), SOFT)
  } else {
    const p = recent[0]
    const r1 = box.addStack(); r1.centerAlignContent()
    const ic = r1.addImage(SFSymbol.named(payIcon(p)).image); ic.imageSize = new Size(22, 22)
    ic.tintColor = p.direction === "credit" ? GOLD : new Color(p.color || "#E8C886")
    r1.addSpacer(8)
    const nm = r1.addStack(); nm.layoutVertically()
    text(nm, niceName(p.name), Font.semiboldSystemFont(16), WHITE, { scale: 0.7 })
    text(nm, when(p.paid_at) + (p.category ? " · " + p.category : "") + (p.paid_with === "fam" ? " · Fam" : ""),
      Font.systemFont(12), SOFT, { scale: 0.75 })
    r1.addSpacer()
    text(r1, signed(p), serif(20), p.direction === "credit" ? GOLD : WHITE)
    box.addSpacer(5)
    const inner = W - 22, nameW = Math.round((inner - 30) * 0.44), dateW = Math.round((inner - 30) * 0.38)
    const cell = (row, width, s, font, color) => {
      const c = row.addStack(); c.size = new Size(width, 15); c.centerAlignContent()
      text(c, s, font, color, { scale: 0.7 }); c.addSpacer()
    }
    recent.slice(1, 3).forEach(q => {
      const r = box.addStack(); r.centerAlignContent(); r.size = new Size(inner, 16)
      r.addSpacer(30)
      cell(r, nameW, niceName(q.name), Font.systemFont(11), SOFT)
      cell(r, dateW, when(q.paid_at), Font.systemFont(11), FAINT)
      r.addSpacer()
      text(r, signed(q), Font.mediumSystemFont(11), SOFT)
    })
  }

  // log or top up straight from here
  w.addSpacer(8)
  const btns = w.addStack(); btns.spacing = 8
  button(btns, tws[0], "plus", "Log", links.log, true)
  button(btns, tws[1], "arrow.up.circle", "Top up", links.topup, false)
  button(btns, tws[2], "tray", "Inbox", links.inbox, false)

  // the cycle by day, and where it went
  w.addSpacer(8)
  const mid = w.addStack(); mid.size = new Size(W, 0)
  const cw = Math.round(W * 0.47), kw = W - cw - 16
  const ch = mid.addStack(); ch.layoutVertically(); ch.size = new Size(cw, 0)
  text(ch, "THIS CYCLE BY DAY", label(10), FAINT); ch.addSpacer(4)
  ch.addImage(cycleChart(d, cw, 74)).imageSize = new Size(cw, 74)
  mid.addSpacer(16)
  const cats = mid.addStack(); cats.layoutVertically(); cats.size = new Size(kw, 0)
  text(cats, "WHERE IT WENT", label(10), FAINT); cats.addSpacer(4)
  const list = (d.categories || []).slice(0, 4)
  if (!list.length) text(cats, "Nothing spent yet", Font.systemFont(12), SOFT)
  const most = Math.max(1, ...list.map(c => c.spent_paise))
  list.forEach(c => {
    const r = cats.addStack(); r.centerAlignContent()
    text(r, c.name, Font.systemFont(11), SOFT, { scale: 0.7 }); r.addSpacer()
    text(r, rupees(c.spent_paise), Font.mediumSystemFont(11), WHITE)
    cats.addSpacer(1)
    cats.addImage(bar(kw, 3, c.spent_paise / most, new Color(c.color || "#E8C886"))).imageSize = new Size(kw, 7)
  })

  // a line of extra numbers
  w.addSpacer(8)
  const total = Math.max(1, Math.round((new Date(d.next_reset) - new Date(d.cycle_start)) / 86400000))
  const even = pot(d) / total
  const days = d.cycle_days || []
  const onBudget = days.filter(x => x.spent_paise <= even).length
  const bits = [onBudget + " of " + plural(days.length, "day") + " under " + rupees(even)]
  if (d.largest) { const f2 = new DateFormatter(); f2.dateFormat = "d MMM"; bits.push("biggest " + rupees(d.largest.amount_paise) + " on " + f2.string(new Date(d.largest.paid_at))) }
  if (d.topped_up_paise > 0) bits.push(rupees(d.topped_up_paise) + " topped up")
  if (d.fam_spent_paise > 0) bits.push(rupees(d.fam_spent_paise) + " via Fam")
  text(w, bits.join(" · "), Font.systemFont(11), SOFT, { scale: 0.7 })

  // upcoming
  const up = d.upcoming || []
  w.addSpacer(4)
  if (up.length) up.slice(0, 2).forEach(n => nextLine(w, n, Font.systemFont(12)))
  else text(w, "No paybacks or bills before " + day(d.next_reset, "d MMM"), Font.systemFont(12), FAINT)

  return w
}

function lock(d, family) {
  const w = new ListWidget()
  const frac = d.safe_per_day_paise > 0 ? d.today_spent_paise / d.safe_per_day_paise : 1
  if (family === "accessoryInline") {
    w.addText(rupees(d.balance_paise) + " left · " + rupees(d.safe_per_day_paise) + "/day")
  } else if (family === "accessoryCircular") {
    w.backgroundImage = ring(64, frac, WHITE, 5)
    const t = w.addText(rupees(Math.max(0, d.safe_per_day_paise - d.today_spent_paise)))
    t.font = Font.semiboldRoundedSystemFont(12); t.minimumScaleFactor = 0.5; t.centerAlignText()
    const s = w.addText("today"); s.font = Font.systemFont(8); s.centerAlignText()
  } else {
    const t = w.addText(rupees(d.balance_paise) + " left"); t.font = Font.semiboldRoundedSystemFont(15)
    const s = w.addText(rupees(d.today_spent_paise) + " of " + rupees(d.safe_per_day_paise) + " today"); s.font = Font.systemFont(12)
    w.addSpacer(3)
    w.addImage(bar(150, 4, frac, WHITE)).imageSize = new Size(150, 8)
  }
  return w
}

function problem(message) {
  const w = new ListWidget(); background(w, false)
  text(w, "Pocket Money", serif(16), GOLD)
  w.addSpacer(4)
  text(w, message, Font.systemFont(11), SOFT, { lines: 3 })
  return w
}

// ---------- run ----------

const runURL = q => "scriptable:///run/" + encodeURIComponent(Script.name()) + "?" + q
// The Parameter can hold the LiveContainer launch URL and, if ever needed, the word xl.
const param = (args.widgetParameter || "").trim()
const launch = (param.split(/\s+/).find(x => x.includes("://")) || "")
const forceXL = /(^|\s)xl(\s|$)/i.test(param)

// Opens Pocket Money inside LiveContainer straight to a screen: LiveContainer hands the app the
// pocketmoney:// address given (base64) in open-url.
function openIn(path) {
  if (!launch) return runURL("help=1")
  if (!path || !launch.includes("livecontainer-launch")) return launch
  const b64 = Data.fromString("pocketmoney://" + path).toBase64String()
  return launch + (launch.includes("?") ? "&" : "?") + "open-url=" + encodeURIComponent(b64)
}
const links = {
  refresh: runURL("refresh=1"), refreshXL: runURL("refresh=1&xl=1"),
  home: launch ? openIn("") : runURL("refresh=1"),
  log: openIn("add"), topup: openIn("topup"), inbox: openIn("inbox")
}

function isExtraLarge(fam) {
  if (forceXL) return true
  if (!fam || fam === "small" || fam === "medium" || fam === "large" || fam.startsWith("accessory")) return false
  if (fam === "extraLarge" && Device.isPad()) return false   // the wide iPad size keeps the large layout
  return true                                                // iOS 27's tall size, whatever Scriptable calls it
}

if (config.runsInApp) {
  const q = args.queryParameters || {}
  if (q.help === "1") {
    const a = new Alert()
    a.title = "Open Pocket Money from the widget"
    a.message = "In LiveContainer, hold Pocket Money > Add to Home Screen > Copy Launch URL. Then hold this widget > Edit Widget, and paste it into Parameter."
    a.addAction("OK"); await a.present()
    Script.complete()
  } else {
    const fromWidget = (q.refresh === "1" || q.view === "1") && Keychain.contains(KEYS.token)
    const ok = fromWidget ? true : await setUp()
    if (ok) {
      const d = await load()
      if (!d.ok) await problem(d.message).presentLarge()
      else {
        const pick = new Alert()
        pick.title = "Preview"
        pick.addAction("Extra large"); pick.addAction("Large"); pick.addCancelAction("Done")
        const i = fromWidget ? (q.xl === "1" ? 0 : 1) : await pick.present()
        if (i === 0) {
          const xl = extraLarge(d, links)
          if (typeof xl.presentExtraLarge === "function") await xl.presentExtraLarge()
          else await xl.presentLarge()
        } else if (i === 1) await large(d, null).presentLarge()
      }
    }
    Script.complete()
  }
} else {
  const d = await load()
  const fam = config.widgetFamily || "small"
  let w
  if (!d.ok) w = problem(d.message)
  else if (fam.startsWith("accessory")) w = lock(d, fam)
  else if (isExtraLarge(fam)) w = extraLarge(d, links)
  else if (fam === "small") w = small(d)
  else if (fam === "medium") w = medium(d, links.refresh)
  else w = large(d, links.refresh)
  w.url = launch ? openIn("") : links.refresh
  w.refreshAfterDate = new Date(Date.now() + 5 * 60 * 1000)
  Script.setWidget(w)
  Script.complete()
}
