// Looks at every widget size without a phone: node render.js [folder for the pictures]
const { chromium } = require("playwright"), fs = require("fs"), path = require("path")
const out = process.argv[2] || path.join(__dirname, "out"), art = path.join(__dirname, "../art"), code = fs.readFileSync(path.join(__dirname, "../fathom-widget.js"), "utf8")
const SIZES = { small: [158, 158], medium: [338, 158], large: [338, 354], extraLargePortrait: [338, 550], accessoryRectangular: [160, 72], accessoryCircular: [72, 72], accessoryInline: [240, 26] }
const day = new Date("2026-12-24T00:00:00").getTime(), T = (h, m = 0, d = 0) => new Date(day + d * 864e5 + h * 36e5 + m * 6e4).toISOString(), id = n => "5f0c2a1" + n + "-9b1e-4c57-8f3a-2d6b7e9012" + n + "4"
const block = (n, title, subject, color, a, b, pushes = 0, x = {}) => ({ id: id(n), title, subject, color, start: a, end: b, status: "planned", pushes, pushed_at: pushes ? T(8) : null, ...x })
const base = {
  ok: true, timezone: "UTC", meals: [{ name: "Breakfast", start: "08:00", end: "09:00" }, { name: "Lunch", start: "13:00", end: "14:00" }, { name: "Dinner", start: "20:00", end: "21:00" }], focus_minutes: 45, dive: null, reached: 1284, last_dive: T(18, 0, -1),
  blocks: [block(1, "Krebs cycle", "Biology", "#5BE3A1", T(17, 0, -1), T(17, 45, -1), 1), block(2, "Quadratics", "Maths", "#5CC8FF", T(10), T(10, 45), 2), block(3, "Causes of the war", "History", "#FFB35C", T(14, 15), T(15), 0), block(4, "Titration practice", "Chemistry", "#C38BFF", T(16), T(16, 45), 3), block(5, "Essay plan", "English", "#FF7A9C", T(18), T(18, 45), 1)],
  events: [{ title: "Piano", start: T(17), end: T(17, 45) }], week: [40, 0, 85, 130, 45, 0, 25].map((m, i) => ({ day: new Date(day - (6 - i) * 864e5 + 432e5).toISOString().slice(0, 10), minutes: m })),
  revisions: [{ id: id(6), title: "Current electricity", subject: "Physics", color: "#5CC8FF", minutes: 40, how_hard: "hard" }, { id: id(7), title: "Genetics", subject: "Biology", color: "#5BE3A1", minutes: 25, how_hard: "medium" }, { id: id(8), title: "Matrices", subject: "Maths", color: "#C38BFF", minutes: 15, how_hard: "easy" }],
  met: { name: "Vampire squid", at: T(18, 0, -1), during: "Maths" }, tests: [{ title: "Biology mock", held_at: T(9, 0, 5), color: "#5BE3A1", chapters: 6, chapters_done: 2 }]
}
const STATES = {
  now: [T(10, 5), base], next: [T(9, 20), { ...base, blocks: base.blocks.slice(2) }],
  dive: [T(10, 20), { ...base, dive: { title: "Quadratics", state: "down", started_at: T(10, 5), ends_at: T(10, 50) } }],
  free: [T(10, 40), { ...base, dive_minutes: 0, dive: { title: "Quadratics", state: "down", started_at: T(10, 5), since: T(10, 5) } }],
  nolimit: [T(9, 30), { ...base, dive_minutes: 0 }],
  again: [T(19), { ...base, blocks: [], events: [] }],
  empty: [T(19), { ...base, revisions: undefined, reached: 0, last_dive: null, blocks: [], events: [], tests: [], met: null, week: base.week.map(w => ({ ...w, minutes: 0 })) }],
  offline: [T(13, 10), null], stranger: [T(10), { ok: false, message: "That key no longer works. Copy a new one from Fathom." }]
}
;(async () => {
  fs.mkdirSync(out, { recursive: true })
  const pictures = Object.fromEntries(fs.readdirSync(art).filter(f => f.endsWith(".png")).map(f => [f, "data:image/png;base64," + fs.readFileSync(path.join(art, f)).toString("base64")]))
  const browser = await chromium.launch(); let bad = 0
  await Promise.all(Object.entries(STATES).map(async ([name, [time, reply]]) => {
    const page = await browser.newPage({ viewport: { width: 740, height: 1010 }, deviceScaleFactor: 2 })
    page.on("pageerror", e => { bad++; console.log("ERROR", name, e.message) })
    await page.setContent(`<style>body{margin:0;background:#3a3f4a;position:relative}.w{position:absolute;overflow:hidden;border-radius:24px;background:#000}.w>.back{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}.w>div{color:#fff;font:15px Arial;position:absolute;inset:0;width:100%;height:100%}</style>`)
    await page.addScriptTag({ path: path.join(__dirname, "scriptable.js") })
    const notes = await page.evaluate(async ({ code, sizes, reply, time, base, pictures }) => {
      const at = { small: [10, 10], medium: [10, 178], large: [10, 346], extraLargePortrait: [370, 10], accessoryRectangular: [178, 10], accessoryCircular: [370, 580], accessoryInline: [370, 670] }, notes = []
      for (const [family, [w, h]] of Object.entries(sizes)) {
        const data = { reply, pictures, keychain: { "fathom.key": "k", ...(reply ? {} : { "fathom.last": JSON.stringify(base) }) } }
        const s = window.makeScriptable({ family, param: "fathom", data, scale: 2, time: new Date(time).getTime() })
        const t0 = performance.now(); window.drawing = { calls: 0 }
        await new (Object.getPrototypeOf(async function () { }).constructor)(...Object.keys(s.api), code)(...Object.values(s.api))
        const box = document.createElement("div"); box.className = "w"; Object.assign(box.style, { width: w + "px", height: h + "px", left: at[family][0] + "px", top: at[family][1] + "px" })
        if (s.out.widget.back) box.append(s.out.widget.back)
        if (family.startsWith("accessory")) s.out.widget.el.style.justifyContent = "center"
        box.append(s.out.widget.el); document.body.append(box)
        const ms = Math.round(performance.now() - t0)
        // Text shrinks to fit, as on the phone; anything still cut off, or running out of the widget, is reported.
        for (const e of box.querySelectorAll(".text")) {
          let size = parseFloat(getComputedStyle(e).fontSize); const least = size * (e.dataset.min || 1), over = () => e.scrollWidth > e.clientWidth + 1 || e.scrollHeight > e.clientHeight + 3
          while (over() && size > least) { size -= 0.5; e.style.fontSize = size + "px" }
          if (over()) notes.push(`${family}: "${e.textContent}" is cut off`)
        }
        const root = s.out.widget.el
        if (root.scrollHeight > h + 1 || root.scrollWidth > w + 1) notes.push(`${family}: content is ${root.scrollWidth}x${root.scrollHeight}, bigger than ${w}x${h}`)
        if (!s.out.done) notes.push(family + ": Script.complete() not reached")
        notes.push(`${family}: ${window.drawing.calls} shapes, ${ms} ms, links ${[...new Set([...box.querySelectorAll("[data-url]")].map(e => e.dataset.url))].join(" ")}`)
      }
      return notes
    }, { code, sizes: SIZES, reply, time, base, pictures })
    const wrong = notes.filter(n => !/ shapes, /.test(n)); bad += wrong.length
    console.log(name + "\n  " + (name === "now" ? notes : wrong).join("\n  "))
    await page.screenshot({ path: path.join(out, name + ".png") })
  }))
  await browser.close(); process.exit(bad ? 1 : 0)
})()
