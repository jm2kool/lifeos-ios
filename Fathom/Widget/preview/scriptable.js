// A stand-in for Scriptable, just enough of it to look at the widget in a browser. Used by render.js.
window.makeScriptable = ({ family, param, data, scale, time }) => {
  const RealDate = Date
  class Color { constructor(hex, a = 1) { this.hex = hex; this.a = a } get css() { const n = parseInt(this.hex.slice(1), 16); return `rgba(${n >> 16},${n >> 8 & 255},${n & 255},${this.a})` } }
  class Point { constructor(x, y) { this.x = x; this.y = y } }
  class Size { constructor(w, h) { this.width = w; this.height = h } }
  class Rect { constructor(x, y, w, h) { Object.assign(this, { x, y, width: w, height: h }) } }
  class Path { constructor() { this.p = new Path2D() } addLines(l) { l.forEach((q, i) => i ? this.p.lineTo(q.x, q.y) : this.p.moveTo(q.x, q.y)) } closeSubpath() { this.p.closePath() } }
  const sans = "-apple-system, Inter, 'DejaVu Sans', Arial, sans-serif"
  class Font { constructor(name, size, css) { this.css = css || `${/Bold/.test(name) ? 600 : 500} ${size}px Charter, 'Bitstream Charter', 'Liberation Serif', serif` } }
  const sys = (w, st = "") => size => new Font("", size, `${st} ${w} ${size}px 'Liberation Sans', ${sans}`)
  Object.assign(Font, { systemFont: sys(400), lightSystemFont: sys(300), mediumSystemFont: sys(500), semiboldSystemFont: sys(600), boldSystemFont: sys(700), italicSystemFont: sys(400, "italic"), mediumMonospacedSystemFont: s => new Font("", s, `500 ${s}px 'Liberation Mono', monospace`) })
  window.drawing = { calls: 0, contexts: 0 }
  class DrawContext {
    constructor() { this.canvas = document.createElement("canvas"); this.x = this.canvas.getContext("2d"); window.drawing.contexts++ }
    set size(s) { this.canvas.width = s.width * scale; this.canvas.height = s.height * scale; this.w = s.width; this.h = s.height; this.x.scale(scale, scale) }
    setFillColor(c) { this.x.fillStyle = c.css } setStrokeColor(c) { this.x.strokeStyle = c.css } setLineWidth(w) { this.x.lineWidth = w }
    addPath(p) { this.path = p.p } fillPath() { window.drawing.calls++; this.x.fill(this.path) } strokePath() { window.drawing.calls++; this.x.stroke(this.path) }
    fillRect(r) { window.drawing.calls++; this.x.fillRect(r.x, r.y, r.width, r.height) }
    fillEllipse(r) { window.drawing.calls++; this.x.beginPath(); this.x.ellipse(r.x + r.width / 2, r.y + r.height / 2, r.width / 2, r.height / 2, 0, 0, 7); this.x.fill() }
    drawImageInRect(i, r) { this.x.drawImage(i.el, r.x, r.y, r.width, r.height) }
    setFont(f) { this.x.font = f.css } setTextColor(c) { this.text = c.css } setTextAlignedCenter() { this.x.textAlign = "center" }
    drawTextInRect(s, r) { this.x.fillStyle = this.text; this.x.textBaseline = "top"; this.x.fillText(s, r.x + r.width / 2, r.y) }
    getImage() { return { el: this.canvas, size: new Size(this.w, this.h) } }
  }
  class LinearGradient { }
  // Stacks behave like Scriptable's: content hugs, spacers push, sizes are fixed.
  class Item {
    constructor(el) { this.el = el }
    set url(u) { this.el.dataset.url = u } get url() { return this.el.dataset.url }
    set textColor(c) { this.el.style.color = c.css } set font(f) { this.el.style.font = f.css; this.el.style.lineHeight = 1.19 } set textOpacity(o) { this.el.style.opacity = o }
    set lineLimit(n) { this.lines = n; Object.assign(this.el.style, n === 1 ? { whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" } : { display: "-webkit-box", webkitLineClamp: n, webkitBoxOrient: "vertical", overflow: "hidden" }) }
    set minimumScaleFactor(k) { this.el.dataset.min = k } centerAlignText() { this.el.style.textAlign = "center"; this.el.style.alignSelf = "center" } applyTimerStyle() { }
    set imageSize(s) { Object.assign(this.el.style, { width: s.width + "px", height: s.height + "px" }) } set tintColor(c) { this.el.style.color = c.css; this.el.style.background = c.css } centerAlignImage() { this.el.style.alignSelf = "center" }
  }
  class Stack extends Item {
    constructor(el, column) { super(el); Object.assign(el.style, { display: "flex", minWidth: 0, minHeight: 0, flexShrink: 0, boxSizing: "border-box" }); this.dir(column); if (!column) el.style.alignItems = "flex-start" }
    dir(c) { this.column = c; this.el.style.flexDirection = c ? "column" : "row"; if (c) this.el.style.alignItems = "stretch" }
    layoutVertically() { this.dir(true) } layoutHorizontally() { this.dir(false) }
    centerAlignContent() { this.el.style.alignItems = "center"; if (!this.column && this.el.style.width) this.el.style.justifyContent = "center" } bottomAlignContent() { this.el.style.alignItems = "last baseline" } topAlignContent() { this.el.style.alignItems = "flex-start" }
    set spacing(n) { this.el.style.gap = n + "px" }
    set size(s) { if (s.width) this.el.style.width = s.width + "px"; if (s.height) this.el.style.height = s.height + "px"; this.el.style.justifyContent = "center"; if (this.column) this.el.style.justifyContent = "flex-start" }
    set cornerRadius(r) { this.el.style.borderRadius = r + "px"; this.el.style.overflow = "hidden" } set backgroundColor(c) { this.el.style.background = c.css }
    setPadding(t, l, b, r) { this.el.style.padding = `${t}px ${r}px ${b}px ${l}px` }
    put(el) { this.el.append(el); return el }
    addStack() { return new Stack(this.put(document.createElement("div")), false) }
    addSpacer(n) { const e = this.put(document.createElement("div")); e.style.flex = n === undefined ? "1 0 0" : `0 0 ${n}px`; if (n === undefined) this.el.style.justifyContent = "flex-start" }
    addText(s) { const e = this.put(document.createElement("div")); if (typeof s !== "string") throw new Error("addText needs a string, got " + s); e.textContent = s; e.style.minWidth = 0; e.className = "text"; return new Item(e) }
    addDate(d) { const m = Math.max(0, Math.round((d - time) / 1000)); return this.addText(`${Math.floor(m / 60)}:${String(m % 60).padStart(2, "0")}`) }
    addImage(i) { const e = this.put(i.symbol ? document.createElement("div") : i.el); e.style.flexShrink = 0; if (i.symbol) e.style.clipPath = "circle(45%)"; return new Item(e) }
  }
  class ListWidget extends Stack {
    constructor() { super(document.createElement("div"), true) }
    set backgroundImage(i) { i.el.className = "back"; this.back = i.el } set backgroundGradient(g) { this.el.style.background = `linear-gradient(${g.colors.map((c, i) => c.css + " " + g.locations[i] * 100 + "%").join()})` }
    set refreshAfterDate(d) { this.after = d }
  }
  const box = { ...(data.keychain || {}) }
  const Keychain = { contains: k => k in box, get: k => { if (!(k in box)) throw new Error("no key"); return box[k] }, set: (k, v) => { box[k] = v } }
  class Request {
    constructor(u) { this.url = u }
    async loadJSON() { if (!data.reply) throw new Error("offline"); return JSON.parse(JSON.stringify(data.reply)) }
    async loadImage() { const src = data.pictures[this.url.split("/").pop()]; if (!src) throw new Error("no picture"); const i = new Image(); i.src = src; await i.decode(); return { el: i } }
  }
  class DateFormatter {
    useNoDateStyle() { } useShortTimeStyle() { this.t = true }
    string(d) { if (this.t) return d.toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit" }); return d.toLocaleDateString("en-US", { weekday: this.dateFormat === "EEEEE" ? "narrow" : "short" }) }
  }
  class FixedDate extends RealDate { constructor(...a) { a.length ? super(...a) : super(time) } static now() { return time } }
  const files = {}, FileManager = { local: () => ({ documentsDirectory: () => "/d", joinPath: (a, b) => a + "/" + b, fileExists: f => f in files, readImage: f => files[f], createDirectory: f => { files[f] = 1 }, writeImage: (f, i) => { files[f] = i } }) }
  const out = {}
  return { out, box, api: { Color, Point, Size, Rect, Path, Font, DrawContext, LinearGradient, ListWidget, Keychain, Request, DateFormatter, FileManager, Date: FixedDate,
    SFSymbol: { named: () => ({ image: { symbol: true } }) }, Device: { screenSize: () => new Size(393, 852), isPad: () => false }, Data: { fromString: s => ({ toBase64String: () => btoa(s) }) },
    Script: { name: () => "Fathom", setWidget: w => { out.widget = w }, complete: () => { out.done = true } }, Pasteboard: { paste: () => "", copy: () => { } }, Alert: class { },
    args: { widgetParameter: param, queryParameters: {} }, config: { runsInApp: false, widgetFamily: family } } }
}
