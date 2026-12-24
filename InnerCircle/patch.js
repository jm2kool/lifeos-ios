const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('assets/app.js',[
["animation-delay:${i*.12}s;${evTheme(e.acc)}\" onclick=\"go('event','${esc(e.id)}')\" onkeydown=\"if(event.key==='Enter'||event.key===' '){event.preventDefault();go('event','${esc(e.id)}')}\"","animation-delay:${i*.12}s;${evTheme(e.acc)}\" onclick=\"openEv('${esc(e.id)}')\" onkeydown=\"if(event.key==='Enter'||event.key===' '){event.preventDefault();openEv('${esc(e.id)}')}\""],
["onclick=\"go('event','${esc(a.eventId)}')\"","onclick=\"openEv('${esc(a.eventId)}')\""],
["[e.id]||{}).on?' · on':''}</button><button class=\"chip\" onclick=\"camEdit","[e.id]||{}).on?' · on':' · off'}</button><button class=\"chip\" onclick=\"camEdit"]]);
edit('assets/envelope.js',[
["<button class=\"ex-x\" type=\"button\" aria-label=\"Close\" data-a=\"x\">×</button>","${o.replay?'<button class=\"ex-skip\" type=\"button\" data-a=\"x\">Skip</button>':'<button class=\"ex-x\" type=\"button\" aria-label=\"Close\" data-a=\"x\">×</button>'}"],
["const showCta=()=>{","const showCta=()=>{const sk=q('.ex-skip');if(sk)sk.remove();"]]);
{const f=P+'assets/camera.js';let s=fs.readFileSync(f,'utf8');const i=s.indexOf("return [guestAsked['i'+k]"),j=s.indexOf("guestAsked['r'+k]||",i);if(i<0||j<0)throw new Error('camera');
 s=s.slice(0,i)+"invFollow(eid);\n  return ["+s.slice(j);fs.writeFileSync(f,s)}
edit('assets/camera.js',[["function clearGuestExtras(){","function clearGuestExtras(){invStop();"],["/* letters are read once; camera settings are","/* letters (invFollow) and camera settings are"]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['app.js','envelope.js','camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
