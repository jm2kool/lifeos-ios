// Turns recorded art (JSON) into see-through PNGs: the sub at twice its size, animals at 300 pixels.
const { chromium } = require("playwright"), fs = require("fs"), path = require("path")
const [, , from, to] = process.argv
;(async () => {
  const b = await chromium.launch(), p = await b.newPage()
  for (const f of fs.readdirSync(from).filter(f => f.endsWith(".json"))) {
    const url = await p.evaluate(d => {
      const c = document.createElement("canvas"), x = c.getContext("2d"), k = d.w > 300 ? 2 : 1.5; c.width = d.w * k; c.height = d.h * k; x.scale(k, k); x.lineCap = x.lineJoin = "round"
      const paint = p => { if (typeof p === "string") return p; const g = p[0] === "r" ? x.createRadialGradient(p[1], p[2], 0, p[1], p[2], Math.max(.01, p[3])) : x.createLinearGradient(p[1], p[2], p[3], p[4]); for (const [a, k] of p.at(-1)) g.addColorStop(Math.min(1, Math.max(0, a)), k); return g }
      for (const o of d.frames[0]) { x.globalCompositeOperation = o[3] ? "lighter" : "source-over"; const q = new Path2D(o[1]); if (o[0] === "f") { x.fillStyle = paint(o[2]); x.fill(q) } else { x.strokeStyle = paint(o[2]); x.lineWidth = o[4]; x.stroke(q) } }
      // The lamp's beam fades out before the picture ends.
      if (d.w > 300) { const g = x.createLinearGradient(0, d.h * 0.62, 0, d.h); g.addColorStop(0, "#000"); g.addColorStop(1, "#0000"); x.globalCompositeOperation = "destination-in"; x.fillStyle = g; x.fillRect(0, 0, d.w, d.h) }
      return c.toDataURL("image/png")
    }, JSON.parse(fs.readFileSync(path.join(from, f))))
    fs.writeFileSync(path.join(to, f.replace(".json", ".png")), Buffer.from(url.split(",")[1], "base64"))
  }
  await b.close()
})()
