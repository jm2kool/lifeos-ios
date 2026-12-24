// Fathom's widget for Scriptable: small, medium, large, extra large (iOS 27) and Lock Screen.
//
// Set up: in Fathom, Settings > Set up the widget. It copies this script, then its key; run this once and it finds
// the key on the clipboard. The key can only read what's drawn here, and it's kept in Scriptable's Keychain.
//
// The widget's Parameter is where its buttons go:
// - Fathom in LiveContainer: paste its launch URL (hold Fathom > Add to Home Screen > Copy Launch URL).
// - Fathom sideloaded by itself: type  fathom
// If a full-page widget ever shows the large layout, add the word  xl .

const SERVER = "https://pryljjakjcswekcwxcog.supabase.co"
const PUBLIC_KEY = "sb_publishable_I91KuA6XXzqt-li5CCzXFg_u0F7QEOZ" // safe to share: on its own it reads nothing
const ART = "https://raw.githubusercontent.com/jm2kool/lifeos-ios/main/Fathom/Widget/art/"
const KEY = "fathom.key", LAST = "fathom.last"

const LAMP = "#FFC46B", FOAM = "#EAF4FB", HAZE = "#9DB6C9", DEEP = "#6F8CA3", INK = "#241503"
const color = (hex, a = 1) => new Color(hex, Math.max(0, Math.min(1, a)))
const story = size => new Font("Charter-Bold", size)   // the closest thing to the app's serif that Scriptable can use
const dial = size => Font.lightSystemFont(size)

// ---------- the same rules as the app ----------

const NAMES = ["Later", "In-a-Bit", "Tomorrow", "After Lunch", "Five More", "Eventually", "Monday", "Soonish", "Not Now", "One Episode", "Mañana", "In a Sec",
  "Nearly", "Quick Nap", "Tonight", "Someday", "After This", "Next Week", "Hang On", "Give Me Ten", "Snack First", "Almost Ready", "Low Battery", "New Year"]
const ZONES = [[0, "Sunlight"], [200, "Twilight"], [1000, "Midnight"], [4000, "The Abyss"], [6000, "The Trench"], [10935, "Below the Map"]]
const LIFT = [0, 8, 20, 36], PLUNGE = [0, 20, 40, 60]
const M64 = (1n << 64n) - 1n, GOLDEN = 0x9E3779B97F4A7C15n

// Small, repeatable randomness: the same id draws the same creature here and in the app.
class Seed {
  constructor(v) { this.v = (v + GOLDEN) & M64 }
  static id(uuid) {
    let h = 0xcbf29ce484222325n
    for (const b of uuid.replace(/-/g, "").match(/../g)) h = ((h ^ BigInt(parseInt(b, 16))) * 0x100000001b3n) & M64
    return new Seed(h)
  }
  next() {
    this.v = (this.v + GOLDEN) & M64
    let z = this.v
    z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & M64
    z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & M64
    return z ^ (z >> 31n)
  }
  unit() { return Number(this.next() >> 11n) / 9007199254740992 }
  range(a, b) { return a + this.unit() * (b - a) }
}
const nameOf = id => NAMES[Number(Seed.id(id).v % BigInt(NAMES.length))]

const at = iso => new Date(iso).getTime()
const metres = n => String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
function clock(t) { const f = new DateFormatter(); f.useNoDateStyle(); f.useShortTimeStyle(); return f.string(new Date(t)) }
function weekday(t, fmt = "EEE") { const f = new DateFormatter(); f.dateFormat = fmt; return f.string(new Date(t)) }
const sameDay = (a, b) => new Date(a).toDateString() === new Date(b).toDateString()
const minutes = m => m < 60 ? m + " min" : m % 60 === 0 ? m / 60 + " h" : Math.floor(m / 60) + " h " + m % 60 + " min"
const often = n => n === 1 ? "put off once" : n === 2 ? "put off twice" : "put off " + n + " times"

function understand(d, now) {
  const planned = d.blocks.filter(b => b.status === "planned")
  const slipped = b => at(b.end) <= now
  const stage = b => Math.min(3, b.pushes + (slipped(b) ? 1 : 0))
  const last = d.last_dive ? at(d.last_dive) : 0
  const strays = planned.filter(b => stage(b) > 0 && at(b.end) > now - 3 * 86400000).map(b => {
    const grabbed = Math.max(b.pushed_at ? at(b.pushed_at) : 0, slipped(b) ? at(b.end) : 0)
    return { ...b, stage: stage(b), slipped: slipped(b), holding: grabbed > last, grabbed, name: nameOf(b.id) }
  }).sort((a, b) => b.grabbed - a.grabbed).slice(0, 5)
  const lift = Math.min(100, d.reached, strays.reduce((s, x) => s + (x.holding ? LIFT[x.stage] : 0), 0))
  const depth = d.reached - lift
  const meals = d.meals.map(m => {
    const t = hm => { const x = new Date(now), [h, mi] = hm.split(":").map(Number); x.setHours(h, mi, 0, 0); return x.getTime() }
    return { name: m.name, start: t(m.start), end: t(m.end) }
  }).sort((a, b) => a.start - b.start)

  const current = planned.filter(b => at(b.start) <= now && at(b.end) > now).pop()
  const next = planned.find(b => at(b.start) > now && sameDay(at(b.start), now))
  const meal = meals.find(m => m.start <= now && m.end > now)
  const loose = strays.find(s => s.slipped)
  const extra = b => LIFT[stage(b)] + PLUNGE[stage(b)]
  const subject = b => b.subject && b.subject !== b.title ? b.subject : null
  const line = b => [subject(b), b.pushes > 0 ? often(b.pushes) : null].filter(x => x).join(" · ")
  const soon = b => { const m = Math.floor((at(b.start) - now) / 60000) + 1; return m < 60 ? "in " + m + " min" : clock(at(b.start)) }

  // Due to be gone over again and not in the plan. Yesterday's copy doesn't know what's been done since.
  const again = d.stale && !sameDay(at(d.as_of || now), now) ? [] : d.revisions || []

  let say
  const dive = d.dive, ends = dive && dive.ends_at ? at(dive.ends_at) : null
  // A dive without a limit counts up. The app ends a forgotten one after four hours.
  const since = dive && dive.state === "down" && dive.since ? at(dive.since) : null, over = since && now - since > 14400000
  if (since && !over) say = { label: "Diving", title: dive.title, detail: "No limit. Deeper the longer you stay.", timer: since, up: true, live: "down" }
  else if (dive && dive.state === "down" && ends > now) say = { label: "Diving", title: dive.title, detail: "Up at " + clock(ends) + ".", timer: ends, live: "down" }
  else if (dive && dive.state === "down" && (over || ends > now - 7200000)) say = { label: "You're there", title: dive.title, detail: "Come and see who turned up.", live: "arrived" }
  else if (dive && dive.state === "paused") say = { label: "Paused", title: dive.title, detail: "The clock's stopped. Nothing's lost.", live: "paused" }
  else if (dive && dive.state === "adrift") say = { label: "Drifting up", title: dive.title, detail: "Lamp's dimmed, clock's stopped. One tap and you're back down.", live: "adrift" }
  else if (dive && dive.state === "resting" && ends > now) say = { label: "Break", title: "Stand up. Find a window.", detail: next ? "Then " + next.title + " at " + clock(at(next.start)) : null, timer: ends, live: "resting" }
  else if (current) say = { label: "Now · until " + clock(at(current.end)), title: current.title, detail: line(current) || "The sub's warm.", block: current }
  else if (meal) say = { label: meal.name + " · until " + clock(meal.end), title: "Eat something.", detail: next ? "Then " + next.title + " at " + clock(at(next.start)) + "." : "The sea keeps.", block: next, meal: meal.name + " until " + clock(meal.end) }
  else if (next && at(next.start) - now <= 1200000) say = { label: "Next · " + soon(next), title: next.title, detail: line(next) || "Start early if you like.", block: next }
  else if (loose) say = { label: "Slipped by · still here", title: loose.title, detail: "Do it now and drop an extra " + extra(loose) + " m.", block: loose }
  else if (next) say = { label: "Next · " + soon(next), title: next.title, detail: line(next) || "Start early if you like.", block: next }
  else if (again.length) say = { label: "Time again", title: again[0].title, detail: (again.length > 1 ? again.length + " to go over today. " : "") + minutes(again[0].minutes) + " should do it.", again: again[0] }
  else {
    const today = d.week[d.week.length - 1].minutes, h = new Date(now).getHours()
    say = { label: "Open water", title: today >= 90 ? "A proper day's diving." : h >= 22 ? "Late, dark, quiet." : h < 9 ? "The whole sea's yours." : "Nothing planned.", detail: today > 0 ? minutes(today) + " down today." : "Dive anyway?" }
  }
  // A dive that would run into a meal comes up in time for it.
  const ahead = meals.find(m => m.start > now), room = ahead ? Math.floor((ahead.start - now) / 60000) : 999
  const wanted = d.dive_minutes === undefined ? d.focus_minutes : d.dive_minutes
  const needs = say.again ? say.again.minutes : wanted, long = !needs || meal || room >= needs || room < 10 ? needs : room
  const today = planned.filter(b => sameDay(at(b.start), now) && at(b.end) > now && !(say.live && b.title === say.title)).map(b => ({ ...b, stage: stage(b), t: at(b.start) }))
    .concat(d.events.map(e => ({ title: e.title, t: at(e.start), event: true }))).sort((a, b) => a.t - b.t)
  const wreck = d.tests.map(t => ({ ...t, days: Math.round((new Date(at(t.held_at)).setHours(0, 0, 0, 0) - new Date(now).setHours(0, 0, 0, 0)) / 86400000) }))[0]
  return { ...d, now, strays, lift, depth, zone: ZONES.filter(z => depth >= z[0]).pop()[1], say, long, today, wreck, again }
}

// ---------- drawing: gradients built from layers, because Scriptable only fills flat colours ----------

const rgb = hex => [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16))
const hex2 = c => "#" + c.map(v => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, "0")).join("")
const mix = (a, b, k) => a.map((v, i) => v + (b[i] - v) * k)
const lighter = (c, k) => mix(c, [255, 255, 255], k), darker = (c, k) => mix(c, [0, 0, 0], k)

function ellipse(x, y, rx, ry, n = 22) { return Array.from({ length: n }, (_, i) => [x + Math.cos(i / n * 2 * Math.PI) * rx, y + Math.sin(i / n * 2 * Math.PI) * ry]) }
function smooth(p, closed = false, k = 5) {
  const n = p.length, out = [], g = i => closed ? p[(i % n + n) % n] : p[Math.max(0, Math.min(n - 1, i))]
  for (let i = 0; i < (closed ? n : n - 1); i++) {
    const [a, b, c, d] = [g(i - 1), g(i), g(i + 1), g(i + 2)]
    for (let j = 0; j < k; j++) {
      const t = j / k, u = 1 - t
      out.push([0, 1].map(q => u * u * u * b[q] + 3 * u * u * t * (b[q] + (c[q] - a[q]) / 6) + 3 * u * t * t * (c[q] - (d[q] - b[q]) / 6) + t * t * t * c[q]))
    }
  }
  if (!closed) out.push(p[n - 1])
  return out
}
// keeps the part of a shape on one side of a line
function clip(p, nx, ny, off) {
  const out = []
  for (let i = 0; i < p.length; i++) {
    const a = p[i], b = p[(i + 1) % p.length], da = a[0] * nx + a[1] * ny - off, db = b[0] * nx + b[1] * ny - off
    if (da >= 0) out.push(a)
    if ((da >= 0) !== (db >= 0)) { const t = da / (da - db); out.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]) }
  }
  return out
}
function shadeAt(stops, t) {
  if (t <= stops[0][0]) return stops[0].slice(1)
  for (let i = 1; i < stops.length; i++) if (t <= stops[i][0]) {
    const k = (t - stops[i - 1][0]) / (stops[i][0] - stops[i - 1][0] || 1)
    return [mix(stops[i - 1][1], stops[i][1], k), stops[i - 1][2] + (stops[i][2] - stops[i - 1][2]) * k]
  }
  return stops[stops.length - 1].slice(1)
}

// A stop is [position, [r, g, b], alpha].
class Brush {
  constructor(c, x = 0, y = 0, s = 1, angle = 0, flip = 1) { this.c = c; this.x = x; this.y = y; this.s = s; this.co = Math.cos(angle); this.si = Math.sin(angle); this.f = flip }
  at(x, y, s = 1, angle = 0, flip = 1) {
    const [px, py] = this.pt([x, y]), b = new Brush(this.c, px, py, this.s * s, 0, flip)
    b.co = this.co * Math.cos(angle) - this.si * Math.sin(angle); b.si = this.si * Math.cos(angle) + this.co * Math.sin(angle)
    return b
  }
  pt([x, y]) { const X = x * this.f * this.s, Y = y * this.s; return [this.x + X * this.co - Y * this.si, this.y + X * this.si + Y * this.co] }
  poly(p, c, a) {
    if (p.length < 3 || a < 0.004) return
    const path = new Path()
    path.addLines(p.map(q => new Point(q[0], q[1]))); path.closeSubpath()
    this.c.setFillColor(color(hex2(c), a)); this.c.addPath(path); this.c.fillPath()
  }
  fill(p, c, a = 1) { this.poly(p.map(q => this.pt(q)), c, a) }
  layers(p, stops, n, cut) {
    // Painted from the faint end to the strong end, each layer adding just enough to reach the right strength.
    const order = Array.from({ length: n }, (_, i) => i), first = shadeAt(stops, 0)[1], last = shadeAt(stops, 1)[1]
    const inward = first >= last
    let sum = 0
    for (const i of order) {
      const t = inward ? 1 - i / n : i / n, [c, a] = shadeAt(stops, inward ? t - 0.5 / n : t + 0.5 / n)
      const add = sum >= 0.999 ? (a >= 0.999 ? 1 : 0) : a >= 0.999 ? 1 : 1 - (1 - a) / (1 - sum)
      if (add > 0) { this.poly(i === 0 ? p : cut(p, t, inward), c, add); sum = Math.max(sum, a) }
    }
  }
  radial(p, stops, x, y, r) {
    const [cx, cy] = this.pt([x, y]), R = r * this.s, n = Math.max(5, Math.min(18, Math.round(R / 2.2)))
    this.layers(p.map(q => this.pt(q)), stops, n, (q, t) => {
      for (let k = 0; k < 20 && q.length; k++) { const a = k / 20 * 2 * Math.PI, nx = -Math.cos(a), ny = -Math.sin(a); q = clip(q, nx, ny, cx * nx + cy * ny - R * t) }
      return q
    })
  }
  linear(p, stops, [x0, y0], [x1, y1], n = 9) {
    const a = this.pt([x0, y0]), b = this.pt([x1, y1]), dx = b[0] - a[0], dy = b[1] - a[1], l = dx * dx + dy * dy
    this.layers(p.map(q => this.pt(q)), stops, n, (q, t, inward) => {
      const k = inward ? -1 : 1
      return clip(q, k * dx, k * dy, k * (a[0] * dx + a[1] * dy + l * t))
    })
  }
  stroke(p, c, a, w, closed = false) {
    const path = new Path()
    path.addLines(p.map(q => { const r = this.pt(q); return new Point(r[0], r[1]) }))
    if (closed) path.closeSubpath()
    this.c.setStrokeColor(color(hex2(c), a)); this.c.setLineWidth(w * this.s); this.c.addPath(path); this.c.strokePath()
  }
  light(x, y, r, c, a) {
    const [cx, cy] = this.pt([x, y]), R = r * this.s, n = Math.max(4, Math.min(14, Math.round(R / 2)))
    let sum = 0
    for (let i = 0; i < n; i++) {
      const t = 1 - i / n, want = a * shadeAt([[0, c, 1], [0.35, c, 0.45], [0.7, c, 0.12], [1, c, 0]], t - 0.5 / n)[1], add = 1 - (1 - want) / (1 - sum)
      sum = want
      this.c.setFillColor(color(hex2(c), add)); this.c.fillEllipse(new Rect(cx - R * t, cy - R * t, 2 * R * t, 2 * R * t))
    }
  }
}

// ---------- the strays, drawn exactly as the app draws them ----------

function lookOf(id, stage, hex) {
  const s = Seed.id(id), l = { stage, c: rgb(hex) }
  l.wide = s.range(0.88, 1.16); l.square = s.range(2, 2.9); l.wavy = s.unit() < 0.35 ? s.range(0.05, 0.085) : 0
  const e = s.unit()
  l.eyes = e < 0.13 ? 1 : e < 0.86 ? 2 : 3
  l.eyeSize = l.eyes === 1 ? s.range(0.34, 0.4) : s.range(0.2, 0.28)
  l.eyeGap = s.range(0.27, 0.36); l.hat = Number(s.next() % 6n); l.spots = Number(s.next() % 4n) + 3; l.fin = Number(s.next() % 3n); l.phase = s.range(0, 10)
  return l
}
const WHITE = [255, 255, 255], DARK = [18, 9, 16]

function drawStray(b, l, time, look = [0, 0.6], joy = 0) {
  const t = time + l.phase, c = l.c, { sin, cos, abs, PI } = Math
  const body = inset => smooth(Array.from({ length: 30 }, (_, i) => {
    const a = i / 30 * 2 * PI, ca = cos(a), sa = sin(a)
    let r = Math.pow(Math.pow(abs(ca), l.square) + Math.pow(abs(sa), l.square), -1 / l.square)
    if (sa > 0) r += l.wavy * sin(a * 9 + t * 2.4) * sa
    r += 0.018 * sin(a * 3 + t * 1.7) + 0.012 * sin(a * 5 - t * 1.1)
    return [ca * (r - inset) * l.wide, sa * (r - inset)]
  }), true, 2)
  b.light(0, 0, 2.1, c, 0.24)
  if (l.stage >= 2) {
    for (const s of [-1, 1]) {
      const sway = sin(t * 1.6 + s) * 0.12, tip = [s * (0.62 + 0.05 * l.wide) + sway, -1.52 - 0.08 * cos(t * 1.3 + s)]
      b.stroke(smooth([[s * 0.34, -0.84], [s * 0.4, -1.18], [s * 0.52 + sway * 0.5, -1.42], tip]), darker(c, 0.1), 1, 0.055)
      b.light(tip[0], tip[1], 0.4, lighter(c, 0.4), 0.7 * (0.7 + 0.3 * sin(t * 2.6 + s * 2)))
      b.fill(ellipse(tip[0], tip[1], 0.085, 0.085, 10), lighter(c, 0.72))
    }
    const shape = [[[0, -0.16], [0.42, -0.28], [0.58, 0.02], [0.36, 0.22], [0, 0.14]], [[0, -0.12], [0.36, -0.34], [0.34, -0.06], [0.56, 0], [0.32, 0.1], [0.3, 0.32], [0, 0.14]],
      [[0, -0.1], [0.5, -0.12], [0.62, 0.08], [0.44, 0.2], [0, 0.12]]][l.fin]
    for (const s of [-1, 1]) {
      const f = b.at(s * 0.88 * l.wide, 0.16, 1, s * (0.25 + 0.3 * sin(t * 3.2)), s), o = smooth(shape, true, 4)
      f.linear(o, [[0, darker(c, 0.32), 1], [1, lighter(c, 0.18), 0.75]], [0, 0], [0.55, 0], 4)
      f.stroke(o, lighter(c, 0.5), 0.4, 0.025, true)
    }
  }
  const tail = [0, 1, 2, 3, 4, 5].map(i => [sin(t * 2.1 - i * 0.7) * 0.06 * i, 0.86 + i * 0.09])
  b.fill(smooth(tail.map((p, i) => [p[0] - (0.26 * (1 - i / 5) + 0.05) / 2, p[1]]).concat(tail.map((p, i) => [p[0] + (0.26 * (1 - i / 5) + 0.05) / 2, p[1]]).reverse()), true, 3), darker(c, 0.3))

  b.radial(body(0), [[0, lighter(c, 0.42), 1], [0.3, lighter(c, 0.08), 1], [0.68, darker(c, 0.36), 1], [1, darker(c, 0.72), 1]], -0.28, -0.38, 1.75)
  b.radial(body(0.05), [[0, lighter(c, 0.3), 0.6], [0.6, c, 0.17], [1, c, 0]], 0.1, 0.55, 0.95)
  b.stroke(body(0.03), lighter(c, 0.45), 0.6, 0.045, true)
  if (l.stage >= 2) {
    const s = new Seed(BigInt(Math.floor(l.phase * 1e6)))
    for (let i = 0; i < l.spots * (l.stage - 1); i++) {
      const p = [s.range(-0.68, 0.68) * l.wide, s.range(0.28, 0.76)]
      if (Math.hypot(p[0], p[1]) >= 0.88) continue
      const r = s.range(0.03, 0.06)
      b.fill(ellipse(p[0], p[1], r, r, 8), lighter(c, 0.7), 0.35 + 0.5 * (0.55 + 0.45 * sin(t * 1.8 + p[0] * 9)))
    }
  }
  b.fill(ellipse(-0.4 * l.wide, -0.6, 0.2, 0.1), WHITE, 0.5)
  b.fill(ellipse(-0.66 * l.wide, -0.38, 0.045, 0.045, 8), WHITE, 0.42)

  const z = l.eyeSize, xs = l.eyes === 1 ? [0] : l.eyes === 2 ? [-l.eyeGap, l.eyeGap] : [-l.eyeGap * 1.45, 0, l.eyeGap * 1.45]
  xs.forEach((x, i) => {
    const ex = x * l.wide, ey = -0.14 - (l.eyes === 3 && i === 1 ? 0.2 : 0), px = ex + look[0] * z * 0.36, py = ey + look[1] * z * 0.34, pu = z * (0.56 + 0.08 * joy)
    b.fill(ellipse(ex, ey, z, z * 1.06), [246, 251, 255])
    b.fill(ellipse(px, py, pu, pu), [10, 13, 20])
    b.fill(ellipse(px - pu * 0.32, py - pu * 0.38, pu * 0.3, pu * 0.3, 10), WHITE)
    const lid = (1 - joy) * 0.36, y = ey - z * 1.1, h = z * 2 * lid
    if (lid > 0.05) b.fill(smooth([[ex - z * 1.08, y + h], [ex - z * 0.8, y + h * 0.3], [ex, y - z * 0.05], [ex + z * 0.8, y + h * 0.3], [ex + z * 1.08, y + h], [ex, y + h * 1.04]], true, 4), darker(c, 0.22))
  })
  const y = l.eyes === 1 ? 0.42 : 0.3
  if (joy > 0.5) b.fill(smooth([[-0.17, y], [0, y + 0.03], [0.17, y], [0.1, y + 0.16], [0, y + 0.2], [-0.1, y + 0.16]], true, 4), [26, 11, 18])
  else b.stroke(smooth([[-0.11, y + 0.03], [-0.03, y + 0.07], [0.05, y + 0.05], [0.12, y - 0.01]]), DARK, 0.85, 0.045)
  for (const s of [-1, 1]) b.fill(ellipse(s * (l.eyeGap + 0.3) * l.wide, 0.18, 0.12, 0.07, 14), [255, 159, 178], 0.22 + 0.25 * joy)
  if (l.stage >= 3) drawHat(b.at(0, -0.93, 1, sin(t * 1.3) * 0.05 - 0.1), l.hat)
}

function drawHat(b, kind) {
  const box = (x, y, w, h) => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]], h = rgb
  if (kind === 0) {
    b.linear([[-0.32, 0.04], [0.02, -0.82], [0.32, 0.04]], [[0, h("#FF7AA8"), 1], [1, h("#B63A78"), 1]], [-0.3, 0], [0.3, 0], 6)
    for (const [x, y] of [[-0.1, -0.12], [0.1, -0.28], [-0.02, -0.48]]) b.fill(ellipse(x, y, 0.055, 0.055, 8), h("#FFE9A8"))
    b.fill(ellipse(0.02, -0.84, 0.11, 0.11, 12), h("#FFF4CF"))
  } else if (kind === 1) {
    b.linear(box(-0.27, -0.62, 0.54, 0.64), [[0, h("#4A5163"), 1], [1, h("#161A24"), 1]], [-0.27, 0], [0.27, 0], 6)
    b.fill(box(-0.27, -0.16, 0.54, 0.12), h("#E45B6B")); b.fill(ellipse(0, 0.02, 0.5, 0.085), h("#262C39"))
  } else if (kind === 2) {
    b.linear([[-0.4, 0.05], [-0.44, -0.44], [-0.19, -0.2], [0, -0.56], [0.19, -0.2], [0.44, -0.44], [0.4, 0.05]], [[0, h("#FFE59A"), 1], [1, h("#D89A2B"), 1]], [0, -0.5], [0, 0.05], 6)
    for (const [x, y, c] of [[-0.44, -0.46, "#FF8DA1"], [0, -0.58, "#8DE3FF"], [0.44, -0.46, "#FF8DA1"]]) b.fill(ellipse(x, y, 0.065, 0.065, 8), h(c))
  } else if (kind === 3) {
    b.fill(smooth([[-0.46, 0.02], [-0.4, -0.34], [0, -0.56], [0.4, -0.34], [0.46, 0.02]], true), h("#4E9F8D"))
    b.fill(box(-0.5, -0.1, 1, 0.18), h("#F3EBDC")); b.fill(ellipse(0, -0.6, 0.13, 0.13, 12), h("#F3EBDC"))
  } else if (kind === 4) {
    b.fill(smooth([[-0.5, -0.24], [-0.2, -0.46], [0.26, -0.45], [0.52, -0.22], [0, -0.12]], true), h("#F4F7FB"))
    b.fill(box(-0.38, -0.2, 0.76, 0.22), h("#23314F")); b.fill(ellipse(0, -0.09, 0.065, 0.065, 8), h("#FFD27A"))
  } else {
    b.fill([[-0.58, -0.14], [0.58, -0.14], [0.36, 0.08], [-0.36, 0.08]], h("#E9F1F8"))
    b.linear([[-0.3, -0.14], [0, -0.62], [0.3, -0.14]], [[0, h("#FFFFFF"), 1], [1, h("#B9CADB"), 1]], [-0.2, -0.3], [0.3, -0.2], 5)
  }
}

// ---------- the sea ----------

const WATER = [[0, "#14658F", "#062B45"], [150, "#0C4467", "#041D31"], [600, "#07233A", "#020E19"], [1500, "#040F1B", "#01060C"], [4000, "#04060E", "#010206"], [6500, "#050309", "#010103"]]
function water(depth) {
  let i = WATER.findIndex(w => w[0] > depth)
  if (i < 0) i = WATER.length - 1
  const [a, b] = [WATER[Math.max(0, i - 1)], WATER[i]], k = Math.max(0, Math.min(1, (depth - a[0]) / (b[0] - a[0] || 1)))
  return [mix(rgb(a[1]), rgb(b[1]), k), mix(rgb(a[2]), rgb(b[2]), k)]
}

// o: sub [x, y, radius], strays (how many), floor (where the water has gone black), creature [image, x, y, size]
function scene(W, H, d, o) {
  const c = new DrawContext(); c.size = new Size(W, H); c.opaque = true; c.respectScreenScale = true
  const [top, mid] = water(d.depth), hour = new Date(d.now).getHours(), day = hour >= 7 && hour < 18 ? 1 : hour >= 5 && hour < 20 ? 0.6 : 0.2, sun = 0.32 + 0.68 * day
  const stops = [[0, darker(top, 1 - sun), 1], [0.42, darker(mid, 1 - sun), 1], [1, [0, 0, 0], 1]]
  for (let y = 0; y < H; y++) { c.setFillColor(color(hex2(shadeAt(stops, y / (H * (o.floor || 1)))[0]))); c.fillRect(new Rect(0, y, W, 1.5)) }
  const b = new Brush(c), dice = new Seed(BigInt(Math.floor(d.now / 3600000))), t = d.now / 1000 % 1000
  const rays = Math.max(0, 1 - d.depth / 260) * sun
  if (rays > 0.02) for (let i = 0; i < 5; i++) {
    const x = W * (0.02 + i * 0.23), w = W * (0.04 + 0.04 * Math.abs(Math.sin(i * 2.1))), long = H * (0.5 + 0.2 * Math.abs(Math.sin(i * 1.3))), lean = W * 0.2
    b.linear([[x - w, 0], [x + w, 0], [x + w * 2.2 + lean, long], [x - w * 1.4 + lean, long]], [[0, [159, 216, 242], 0.13 * rays], [1, [159, 216, 242], 0]], [x, 0], [x + lean, long], 12)
  }
  const [sx, sy, R] = o.sub
  for (let i = 0; i < Math.round(W * H / 2600); i++) {
    const x = dice.unit() * W, y = dice.unit() * H, z = dice.range(0.3, 1), lit = Math.max(0, 1 - Math.hypot(x - sx, y - sy) / (R * 4)), glow = dice.unit() < 0.14
    const r = 0.4 + z * 0.8
    c.setFillColor(color(glow ? "#7CF5E0" : lit > 0.3 ? LAMP : "#C9DCEB", glow ? 0.6 : 0.14 + z * 0.2 + lit * 0.4)); c.fillEllipse(new Rect(x - r, y - r, 2 * r, 2 * r))
  }
  if (o.creature && o.creature[0]) { const [img, x, y, s] = o.creature; c.drawImageInRect(img, new Rect(x - s / 2, y - s / 2, s, s)) }

  // the line to the surface, bent by whoever's hanging on
  const live = d.say.live, away = live === "down" || live === "resting" || live === "arrived"
  const crowd = away ? [] : d.strays.slice(0, o.strays), size = R * 0.44, spots = crowd.map((s, i) => {
    const side = i % 2 === 0 ? 1 : -1, r = size * (0.86 + s.stage * 0.14)
    return { s, r, side, x: sx + side * (R * 0.92 + (i % 3) * R * 0.2), y: sy - R * 1.34 - R * 0.42 - i * R * 0.82 }
  }).filter(p => p.y > -p.r)
  const cord = [[sx, sy - R * 1.34], ...spots.map(p => [p.x - p.side * 0.86 * p.r, p.y + 0.5 * p.r]).filter(p => p[1] > 4), [sx + (o.lean || 0), -6]]
  b.stroke(smooth(cord), rgb("#8FA9C2"), 0.5, 1)
  if (o.art) { const k = R / 60; c.drawImageInRect(live === "paused" || live === "adrift" ? o.art.dim : o.art.sub, new Rect(sx - 220 * k, sy - 180 * k, 440 * k, 600 * k)) } else plainSub(b.at(sx, sy, R))
  spots.reverse().forEach(p => { const dx = sx - p.x, dy = sy - p.y, l = Math.hypot(dx, dy) || 1; drawStray(b.at(p.x, p.y, p.r), lookOf(p.s.id, p.s.stage, p.s.color), t, [dx / l, dy / l]) })
  return c.getImage()
}

// Only used until the sub's picture has been fetched once.
function plainSub(b) {
  b.light(0, 0, 2.6, rgb(LAMP), 0.3)
  b.linear([[-0.15, 1], [0.15, 1], [1.8, 5], [-1.8, 5]], [[0, rgb(LAMP), 0.35], [1, rgb(LAMP), 0]], [0, 1], [0, 5])
  b.radial(ellipse(0, 0, 1, 1, 30), [[0, [76, 91, 112], 1], [0.4, [43, 53, 68], 1], [1, [7, 9, 13], 1]], -0.36, -0.46, 1.62)
  b.fill(ellipse(0, 0, 0.62, 0.62), [90, 106, 128]); b.radial(ellipse(0, 0, 0.5, 0.5), [[0, [255, 240, 201], 1], [0.4, [255, 203, 115], 1], [1, [200, 110, 40], 1]], 0.14, -0.2, 0.74)
}

// ---------- art and data ----------

async function picture(name) {
  const fm = FileManager.local(), dir = fm.joinPath(fm.documentsDirectory(), "fathom-art"), file = fm.joinPath(dir, name + ".png")
  try {
    if (fm.fileExists(file)) return fm.readImage(file)
    if (!fm.fileExists(dir)) fm.createDirectory(dir, true)
    const r = new Request(ART + name + ".png"); r.timeoutInterval = 12
    const img = await r.loadImage()
    if (r.response && r.response.statusCode && r.response.statusCode !== 200) return null
    fm.writeImage(file, img)
    return img
  } catch (e) { return null }
}
const slug = s => s.toLowerCase().replace(/[^a-z]+/g, "-")

async function load() {
  if (!Keychain.contains(KEY)) return { ok: false, message: "In Fathom, open Settings and tap Set up the widget." }
  const r = new Request(SERVER + "/rest/v1/rpc/fathom_widget")
  r.method = "POST"; r.timeoutInterval = 15
  r.headers = { "apikey": PUBLIC_KEY, "Content-Type": "application/json" }
  r.body = JSON.stringify({ p_key: Keychain.get(KEY) })
  try {
    const j = await r.loadJSON()
    if (j && j.ok) { Keychain.set(LAST, JSON.stringify(j)); return j }
    if (j && j.ok === false) return { ok: false, message: j.message }
    throw new Error("server")
  } catch (e) {
    // Offline: the plan from last time still knows what's next.
    if (Keychain.contains(LAST)) return { ...JSON.parse(Keychain.get(LAST)), stale: true }
    return { ok: false, message: "No connection yet. It'll try again." }
  }
}

// ---------- pieces ----------

function text(to, s, font, c, o = {}) {
  const t = to.addText(s); t.font = font; t.textColor = typeof c === "string" ? color(c) : c; t.lineLimit = o.lines || 1
  if (o.scale) t.minimumScaleFactor = o.scale
  return t
}
const label = (to, s, c = HAZE, size = 10) => text(to, s.toUpperCase(), Font.semiboldSystemFont(size), c, { scale: 0.7 })

function gauge(to, d, size) {
  const g = to.addStack(); g.layoutVertically()
  const r = g.addStack(); r.bottomAlignContent(); r.spacing = 3
  text(r, metres(d.depth), dial(size), FOAM); text(r, "m", dial(size * 0.5), HAZE)
  label(g, d.stale ? d.zone + " · offline" : d.zone, HAZE, Math.max(8, size * 0.32))
  if (d.lift > 0 && size > 24 && !d.say.live) text(g, "held up " + d.lift + " m", Font.systemFont(11), DEEP)
  return g
}
function refresh(to, d, url) {
  const b = to.addStack(); b.size = new Size(26, 26); b.cornerRadius = 13; b.backgroundColor = color("#FFFFFF", 0.12); b.centerAlignContent()
  const i = b.addImage(SFSymbol.named(d.stale ? "wifi.slash" : "arrow.clockwise").image); i.imageSize = new Size(11, 11); i.tintColor = color(FOAM)
  b.url = url
}
function briefing(to, d, size, lines = 2) {
  const s = d.say, row = to.addStack(); row.centerAlignContent()
  if (s.again || s.block && !s.meal) { const dot = row.addStack(); dot.size = new Size(6, 6); dot.cornerRadius = 3; dot.backgroundColor = color((s.again || s.block).color); row.addSpacer(5) }
  label(row, s.label, s.live ? LAMP : HAZE, size > 20 ? 10 : 9)
  to.addSpacer(2)
  text(to, s.title, story(size), FOAM, { lines, scale: 0.7 })
}
function timer(to, d, size) {
  const t = to.addDate(new Date(d.say.timer)); t.applyTimerStyle(); t.font = dial(size); t.textColor = color(FOAM); t.lineLimit = 1
  return t
}
function button(to, w, h, title, sub, url, lit) {
  const b = to.addStack(); b.size = new Size(w, h); b.cornerRadius = h / 2; b.centerAlignContent(); b.spacing = 6
  b.backgroundColor = lit ? color(LAMP) : color("#FFFFFF", 0.13)
  text(b, title, Font.boldSystemFont(h > 40 ? 17 : 14), lit ? INK : FOAM, { scale: 0.7 })
  if (sub) text(b, sub, Font.mediumSystemFont(h > 40 ? 13 : 11), lit ? color(INK, 0.65) : color(HAZE), { scale: 0.7 })
  b.url = url
}
function buttons(to, d, go, W, h, third) {
  const row = to.addStack(); row.spacing = 8
  const live = d.say.live, id = d.say.block ? "?block=" + d.say.block.id : d.say.again ? "?chapter=" + d.say.again.id : ""
  if (live) return button(row, W, h, live === "arrived" ? "See what you found" : live === "resting" ? "Open Fathom" : live === "down" ? "You're diving" : "Back down", null, go("now"), live !== "down")
  const small = third ? 62 : 54, other = small + 18, rest = W - other - 8 - (third ? small + 8 : 0)
  // The second button is the way you didn't leave the dial: no limit, or a set time.
  const swap = d.long ? 0 : d.focus_minutes
  button(row, rest, h, "Dive", d.long ? d.long + " min" : "no limit", go("dive" + id), !d.say.meal)
  button(row, other, h, swap ? swap + " min" : "No limit", null, go("dive" + (id ? id + "&" : "?") + "minutes=" + swap), false)
  if (third) button(row, small, h, "Plan", null, go("plan"), false)
}
function list(to, d, W, n, now) {
  // The last line is for what's due to be gone over again, if anything is.
  const due = d.again.filter(x => x !== d.say.again), rows = d.today.filter(x => !d.say.block || x.id !== d.say.block.id).slice(0, due.length ? n - 1 : n)
  if (due.length) rows.push({ title: due[0].title + (due.length > 1 ? " and " + (due.length - 1) + " more" : ""), color: due[0].color, again: due[0] })
  if (!rows.length) { text(to, d.wreck ? "Nothing else today." : "Clear water for the rest of today.", Font.italicSystemFont(12), DEEP); return }
  rows.forEach((x, i) => {
    if (i) to.addSpacer(6)
    const r = to.addStack(); r.centerAlignContent(); r.size = new Size(W, 17)
    const w = r.addStack(); w.size = new Size(62, 16); w.centerAlignContent(); text(w, x.again ? "Go over" : clock(x.t), Font.mediumMonospacedSystemFont(10), DEEP, { scale: 0.7 }); w.addSpacer()
    const dot = r.addStack(); dot.size = new Size(6, 6); dot.cornerRadius = 3; dot.backgroundColor = x.event ? color("#FFFFFF", 0.2) : color(x.color); r.addSpacer(7)
    text(r, x.title, Font.mediumSystemFont(13), x.event ? HAZE : FOAM, { scale: 0.8 }); r.addSpacer()
    if (x.again) text(r, minutes(x.again.minutes), Font.systemFont(11), HAZE)
    if (x.stage > 0) text(r, x.pushes > 1 ? "×" + x.pushes : nameOf(x.id), Font.systemFont(11), LAMP)
  })
}
// The last week as lines let down from the surface: the longer the focus, the deeper it hangs.
function weekLines(d, W, H) {
  const c = new DrawContext(); c.size = new Size(W, H); c.opaque = false; c.respectScreenScale = true
  const b = new Brush(c), most = Math.max(60, ...d.week.map(x => x.minutes)), gap = W / 7
  d.week.forEach((x, i) => {
    const cx = gap * (i + 0.5), today = i === 6, len = x.minutes ? 8 + (H - 38) * x.minutes / most : 3, y = 14 + len, tint = rgb(today ? LAMP : FOAM)
    c.setFont(Font.semiboldSystemFont(9)); c.setTextColor(color(today ? LAMP : DEEP)); c.setTextAlignedCenter()
    c.drawTextInRect(weekday(at(x.day + "T12:00:00"), "EEEEE"), new Rect(cx - 10, 0, 20, 12))
    b.linear([[cx - 0.7, 14], [cx + 0.7, 14], [cx + 0.7, y], [cx - 0.7, y]], [[0, tint, 0.15], [1, tint, 0.8]], [0, 14], [0, y], 6)
    if (x.minutes) {
      b.light(cx, y, 9, tint, 0.4); b.fill(ellipse(cx, y, 3, 3, 14), tint)
      c.setFont(Font.systemFont(9)); c.setTextColor(color(HAZE)); c.drawTextInRect(String(x.minutes), new Rect(cx - 12, y + 5, 24, 12))
    } else b.fill(ellipse(cx, y, 1.6, 1.6, 8), WHITE, 0.3)
  })
  return c.getImage()
}

// ---------- sizes ----------

// Points on this phone. The background fills the widget, so being a point or two out never shows.
const screen = Device.screenSize(), SW = Math.min(screen.width, screen.height)
const S = Math.round(SW * 0.402), MW = Math.round(SW * 0.86), LH = MW + 16, XH = 2 * LH - S

function small(d, art) {
  const w = new ListWidget(); w.setPadding(13, 14, 12, 12)
  w.backgroundImage = scene(S, S, d, { sub: [S * 0.7, S * 0.42, 19], strays: 2, art, lean: -10 })
  gauge(w, d, 17)
  w.addSpacer()
  if (d.say.timer) { label(w, d.say.label, LAMP, 9); timer(w, d, 26); text(w, d.say.title, story(13), HAZE, { scale: 0.7 }) } else briefing(w, d, 17)
  return w
}

function medium(d, art, go) {
  const w = new ListWidget(); w.setPadding(14, 16, 14, 14)
  w.backgroundImage = scene(MW, S, d, { sub: [MW * 0.745, S * 0.6, 25], strays: 2, art, lean: -14 })
  const row = w.addStack(), left = row.addStack(); left.layoutVertically(); left.size = new Size(MW * 0.6, S - 28)
  if (d.say.timer) { label(left, d.say.label, LAMP); timer(left, d, 34); text(left, d.say.title, story(15), HAZE, { scale: 0.7 }) } else {
    briefing(left, d, 21)
    if (d.say.detail) { left.addSpacer(3); text(left, d.say.detail, Font.systemFont(12), HAZE, { lines: 2, scale: 0.8 }) }
  }
  left.addSpacer()
  buttons(left, d, go, Math.round(MW * 0.57), 36)
  row.addSpacer()
  const right = row.addStack(); right.layoutVertically()
  refresh(right, d, go.refresh)
  return w
}

function large(d, art, go) {
  const w = new ListWidget(), W = MW - 34; w.setPadding(15, 17, 15, 17)
  w.backgroundImage = scene(MW, LH, d, { sub: [MW * 0.62, LH * 0.34, 32], strays: 4, art, floor: 0.75, lean: -20 })
  const top = w.addStack(); gauge(top, d, 30); top.addSpacer(); refresh(top, d, go.refresh)
  w.addSpacer()
  if (d.say.timer) { label(w, d.say.label, LAMP); timer(w, d, 44); text(w, d.say.title, story(17), HAZE) } else {
    briefing(w, d, 25)
    if (d.say.detail) { w.addSpacer(3); text(w, d.say.detail, Font.systemFont(13), HAZE, { scale: 0.7 }) }
  }
  w.addSpacer(10)
  buttons(w, d, go, W, 42, true)
  w.addSpacer(12)
  list(w, d, W, 2)
  return w
}

function extraLarge(d, art, go) {
  const w = new ListWidget(), W = MW - 36; w.setPadding(17, 18, 17, 18)
  w.backgroundImage = scene(MW, XH, d, { sub: [MW * 0.58, XH * 0.32, 38], strays: 5, art, floor: 0.62, lean: -26, creature: art && [art.met, MW * 0.2, XH * 0.28, 84] })
  const top = w.addStack(); gauge(top, d, 36); top.addSpacer(); refresh(top, d, go.refresh)
  w.addSpacer()
  if (d.say.timer) { label(w, d.say.label, LAMP, 11); timer(w, d, 52); text(w, d.say.title, story(20), HAZE) } else {
    briefing(w, d, 29)
    if (d.say.detail) { w.addSpacer(3); text(w, d.say.detail, Font.systemFont(14), HAZE, { lines: 2, scale: 0.8 }) }
  }
  w.addSpacer(12)
  buttons(w, d, go, W, 48, true)
  w.addSpacer(14)
  list(w, d, W, 3)
  w.addSpacer(14)
  const low = w.addStack(); low.topAlignContent()
  const wk = Math.round(W * 0.52)
  low.addImage(weekLines(d, wk, 84)).imageSize = new Size(wk, 84)
  low.addSpacer(16)
  const side = low.addStack(); side.layoutVertically(); side.size = new Size(W - wk - 16, 84)
  if (d.wreck) {
    label(side, d.wreck.days <= 0 ? "Today" : d.wreck.days === 1 ? "Tomorrow" : "In " + d.wreck.days + " days", d.wreck.days <= 3 ? LAMP : HAZE, 9)
    text(side, d.wreck.title, story(15), FOAM, { lines: 2, scale: 0.8 })
    if (d.wreck.chapters > 0) text(side, d.wreck.chapters + (d.wreck.chapters === 1 ? " chapter" : " chapters"), Font.systemFont(11), HAZE)
    side.addSpacer(5)
  }
  if (d.met) { label(side, "Last seen", HAZE, 9); text(side, d.met.name, story(14), FOAM, { scale: 0.7 }) }
  side.addSpacer()
  return w
}

function lock(d, family) {
  const w = new ListWidget(), s = d.say
  if (family === "accessoryInline") w.addText(s.live ? s.label + " · " + s.title : s.meal ? s.meal : s.block ? s.title + (at(s.block.start) > d.now ? " " + clock(at(s.block.start)) : " now") : metres(d.depth) + " m · " + d.zone)
  else if (family === "accessoryCircular") {
    w.addAccessoryWidgetBackground = true
    const c = new DrawContext(); c.size = new Size(40, 26); c.opaque = false; c.respectScreenScale = true
    const b = new Brush(c)
    b.stroke(ellipse(20, 14, 9, 9), WHITE, 1, 1.6, true); b.fill(ellipse(20, 14, 4, 4), WHITE); b.stroke([[20, 5], [20, 0]], WHITE, 1, 1.4); b.fill([[18, 23], [22, 23], [25, 26], [15, 26]], WHITE, 0.6)
    const i = w.addImage(c.getImage()); i.imageSize = new Size(40, 26); i.centerAlignImage()
    if (s.timer) { const t = w.addDate(new Date(s.timer)); t.applyTimerStyle(); t.font = Font.semiboldSystemFont(12); t.centerAlignText() }
    else { const t = w.addText(metres(d.depth)); t.font = Font.semiboldSystemFont(13); t.minimumScaleFactor = 0.6; t.centerAlignText() }
  } else {
    const l = w.addText(s.label.toUpperCase()); l.font = Font.semiboldSystemFont(10); l.textOpacity = 0.7; l.lineLimit = 1
    const t = w.addText(s.title); t.font = Font.boldSystemFont(15); t.lineLimit = 1; t.minimumScaleFactor = 0.7
    if (s.timer) { const m = w.addDate(new Date(s.timer)); m.applyTimerStyle(); m.font = Font.mediumSystemFont(13) }
    else { const m = w.addText(s.detail || metres(d.depth) + " m · " + d.zone); m.font = Font.systemFont(12); m.lineLimit = 1; m.minimumScaleFactor = 0.7 }
  }
  return w
}

function problem(message, family) {
  const w = new ListWidget(), g = new LinearGradient()
  if (family.startsWith("accessory")) {
    const t = w.addText(family === "accessoryCircular" ? "?" : family === "accessoryInline" ? "Fathom needs its key" : "Fathom needs its key. Open Settings in the app.")
    t.font = Font.mediumSystemFont(13); t.centerAlignText()
    return w
  }
  g.colors = [color("#0C4467"), color("#041D31"), color("#000000")]; g.locations = [0, 0.4, 1]; w.backgroundGradient = g
  text(w, "Fathom", story(18), LAMP); w.addSpacer(4); text(w, message, Font.systemFont(12), HAZE, { lines: 5, scale: 0.8 })
  return w
}

// ---------- where taps go ----------

const runURL = q => "scriptable:///run/" + encodeURIComponent(Script.name()) + "?" + q
function router(param) {
  const launch = param.split(/\s+/).find(x => x.includes("://")) || "", direct = /(^|\s)fathom(\s|$)/i.test(param)
  const go = path => {
    if (launch) {
      if (!launch.includes("livecontainer-launch")) return launch
      // LiveContainer opens Fathom and hands it this address.
      return launch + (launch.includes("?") ? "&" : "?") + "open-url=" + encodeURIComponent(Data.fromString("fathom://" + path).toBase64String())
    }
    return direct ? "fathom://" + path : runURL("help=1")
  }
  go.refresh = runURL("refresh=1"); go.ready = !!launch || direct
  return go
}
function isExtraLarge(family, param) {
  if (/(^|\s)xl(\s|$)/i.test(param)) return true
  if (["small", "medium", "large"].includes(family) || family.startsWith("accessory")) return false
  return !(family === "extraLarge" && Device.isPad()) // the wide iPad size keeps the large layout
}
function build(d, family, param, art) {
  const go = router(param)
  let w
  if (!d.ok) w = problem(d.message, family)
  else if (family.startsWith("accessory")) w = lock(d, family)
  else if (isExtraLarge(family, param)) w = extraLarge(d, art, go)
  else w = family === "small" ? small(d, art) : family === "medium" ? medium(d, art, go) : large(d, art, go)
  w.url = go.ready ? go("now") : go.refresh
  // Look again in five minutes, or the moment the dive or break ends.
  const five = Date.now() + 300000, ends = d.ok && d.say.timer && !d.say.up ? d.say.timer + 2000 : five
  w.refreshAfterDate = new Date(Math.min(five, ends))
  return w
}
async function gather(family) {
  const raw = await load(), d = raw.ok ? understand(raw, Date.now()) : raw
  if (!d.ok || (family || "").startsWith("accessory")) return [d, null]
  const [sub, dim, met] = await Promise.all([picture("sub"), picture("sub-dim"), d.met ? picture(slug(d.met.name)) : null])
  return [d, sub ? { sub, dim: dim || sub, met } : null]
}

// ---------- run ----------

async function tell(title, message) { const a = new Alert(); a.title = title; a.message = message; a.addAction("OK"); await a.present() }

const param = (args.widgetParameter || "").trim()
if (config.runsInApp) {
  const q = args.queryParameters || {}, found = (Pasteboard.paste() || "").match(/fathom_[0-9a-f]{64}/)
  if (found) { Keychain.set(KEY, found[0]); Pasteboard.copy("") }
  if (q.help === "1") await tell("Open Fathom from the widget", "In LiveContainer, hold Fathom > Add to Home Screen > Copy Launch URL. Then hold this widget > Edit Widget and paste it into Parameter. If you sideloaded Fathom by itself, just type fathom there.")
  else if (!Keychain.contains(KEY)) await tell("One thing first", "In Fathom, open Settings > Set up the widget and tap Copy its key. Then run this again.")
  else {
    const [d, art] = await gather("large")
    if (!d.ok) await tell("Fathom", d.message)
    else if (q.refresh === "1") await build(d, "medium", param, art).presentMedium()
    else {
      const a = new Alert(); a.title = found ? "Connected" : "Fathom"; a.message = "Have a look, then add it to your Home Screen."
      const sizes = ["Small", "Medium", "Large", "Extra large"]; sizes.forEach(s => a.addAction(s)); a.addCancelAction("Done")
      const i = await a.present()
      if (i >= 0) {
        const w = build(d, ["small", "medium", "large", "xl"][i], param, art)
        if (i === 3 && typeof w.presentExtraLarge === "function") await w.presentExtraLarge()
        else await [w.presentSmall, w.presentMedium, w.presentLarge, w.presentLarge][i].call(w)
      }
    }
  }
} else {
  const family = config.widgetFamily || "small", [d, art] = await gather(family)
  Script.setWidget(build(d, family, param, art))
}
Script.complete()
