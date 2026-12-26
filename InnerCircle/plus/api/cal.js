// Add to calendar, for guests who have been selected.
// /api/cal?id=EVENT-ID      -> a calendar file (Apple Calendar, Outlook and the rest)
// /api/cal?id=EVENT-ID&g=1  -> straight to Google Calendar, filled in
// Everything comes from the published event itself, so nobody can use this address for a made-up event.
const SITE = 'https://inner-circle-blr.web.app/';
const DB = process.env.IC_DB || 'https://firestore.googleapis.com/v1/projects/inner-circle-blr/databases/(default)/documents/events/';
const MON = { jan: 0, feb: 1, mar: 2, apr: 3, may: 4, jun: 5, jul: 6, aug: 7, sep: 8, oct: 9, nov: 10, dec: 11 }, MIN = 6e4, DAY = 864e5, IST = 330 * MIN;
function day(t) {   // midnight in India, as if it were UTC
  let m, k; t = String(t || '');
  if (m = t.match(/(\d{4})-(\d{1,2})-(\d{1,2})/)) return Date.UTC(+m[1], m[2] - 1, +m[3]);
  if ((m = t.match(/(\d{1,2})(?:st|nd|rd|th)?\s+([A-Za-z]{3})[A-Za-z]*\.?,?\s+(\d{4})/)) && (k = MON[m[2].toLowerCase()]) != null) return Date.UTC(+m[3], k, +m[1]);
  if ((m = t.match(/([A-Za-z]{3})[A-Za-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})/)) && (k = MON[m[1].toLowerCase()]) != null) return Date.UTC(+m[3], k, +m[2]);
  return null;
}
// "6:00 PM – 9:30 PM", "9:30 PM onwards", "6 – 9 PM", "19:30" -> minutes after midnight
function times(t) {
  const L = [...String(t || '').matchAll(/(\d{1,2})(?:[:.](\d{2}))?\s*(?:([ap])\.?\s?m\b\.?)?/gi)].filter(m => m[2] || m[3] || /^\s*(?:[–—-]|to\b)/i.test(t.slice(m.index + m[0].length))).slice(0, 2);
  const half = (L.find(m => m[3]) || [])[3];
  return L.map(m => { const h = +m[1], a = m[3] || (h <= 12 ? half : ''); return h > 23 || +(m[2] || 0) > 59 ? null : (a ? h % 12 + (/p/i.test(a) ? 12 : 0) : h) * 60 + +(m[2] || 0); }).filter(x => x != null);
}
function when(e) {
  const d = day(e.date) ?? day(e.short); if (d == null) return null;
  const [a, b] = times(e.time); if (a == null) return { all: true, from: d, to: d + DAY };
  let to = b == null ? a + 180 : b; if (to <= a) to += 1440;
  return { from: d + a * MIN - IST, to: d + to * MIN - IST };
}
const stamp = (t, all) => new Date(t).toISOString().replace(/[-:]|\.\d+/g, '').slice(0, all ? 8 : 16);
const tx = s => String(s).replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n');
function fold(l) { const out = []; let c = '', n = 0; for (const ch of l) { const b = Buffer.byteLength(ch); if (n + b > 73) { out.push(c); c = ' '; n = 1; } c += ch; n += b; } return [...out, c].join('\r\n'); }
async function event(id) {
  if (!/^[A-Za-z0-9_-]{1,120}$/.test(id)) return null;
  try {
    const r = await fetch(DB + id, { signal: AbortSignal.timeout(6000) }); if (!r.ok) return null;
    const f = (await r.json()).fields || {}, s = k => (f[k] && f[k].stringValue) || '';
    if (!f.published || f.published.booleanValue !== true) return null;
    return { id, title: s('head') || s('title') || 'Inner Circle', date: s('date'), short: s('short'), time: s('time'), loc: s('loc') || s('city') };
  } catch (_) { return null; }
}
module.exports = async (req, res) => {
  const u = new URL(req.url, 'https://x'), e = await event(u.searchParams.get('id') || ''), w = e && when(e);
  res.setHeader('X-Content-Type-Options', 'nosniff');
  if (!w) { res.statusCode = 404; res.setHeader('Content-Type', 'text/plain; charset=utf-8'); return res.end('We couldn’t find that event’s date. Please check with the Inner Circle team.'); }
  const [loc, ...rest] = e.loc.split(' · '), link = SITE + '#/e/' + e.id, name = e.title + ' · Inner Circle', text = [e.time, ...rest, link].filter(Boolean).join('\n');
  res.setHeader('Cache-Control', 'public, max-age=0, s-maxage=30');
  if (u.searchParams.get('g')) {
    const q = new URLSearchParams({ action: 'TEMPLATE', text: name, dates: stamp(w.from, w.all) + '/' + stamp(w.to, w.all), ctz: 'Asia/Kolkata', location: loc, details: text });
    res.statusCode = 302; res.setHeader('Location', 'https://calendar.google.com/calendar/render?' + q); return res.end();
  }
  const D = w.all ? ';VALUE=DATE:' : ':';
  res.setHeader('Content-Type', 'text/calendar; charset=utf-8; method=PUBLISH');
  res.setHeader('Content-Disposition', `inline; filename="${e.id}.ics"`);
  res.end(['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Inner Circle//Events//EN', 'CALSCALE:GREGORIAN', 'METHOD:PUBLISH', 'BEGIN:VEVENT', `UID:${e.id}@inner-circle-blr`, `DTSTAMP:${stamp(Date.now())}`,
    `DTSTART${D}${stamp(w.from, w.all)}`, `DTEND${D}${stamp(w.to, w.all)}`, 'SUMMARY:' + tx(name), 'LOCATION:' + tx(loc), 'DESCRIPTION:' + tx(text), 'URL:' + link, 'END:VEVENT', 'END:VCALENDAR', ''].map(fold).join('\r\n'));
};
