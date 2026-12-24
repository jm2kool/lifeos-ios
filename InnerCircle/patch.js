const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
/* the camera now follows the admin's buttons (step: out, open, dark, done) instead of the clock */
{let s=fs.readFileSync(P+'assets/camera.js','utf8');const a=s.indexOf('/* ---------- admin: load a camera for one event'),b=s.indexOf('/* removing an event also removes its letter');if(a<0||b<a)throw new Error('admin block');
 fs.writeFileSync(P+'assets/camera.js',s.slice(0,a)+'/* the admin buttons are in inner.js (camAdminView) */\n'+s.slice(b))}
edit('assets/camera.js',[
["{eventId,title,date,acc,on,shots,openAt,devAt,share}","{eventId,title,date,acc,on,shots,step,openAt,devAt,share}"],
["function camState(r){if(!r||!r.on)return 'off';","function camState(r){if(!r||!r.on)return 'off';if(r.step)return r.step==='out'?'early':r.step;"],
["r.shots,r.title,r.date,r.acc,camMs(r.openAt)","r.step,r.shots,r.title,r.date,r.acc,camMs(r.openAt)"],
["if(S.view==='cam'&&S.id===eid)render(true);else refresh()}","if(S.view==='cam'&&S.id===eid)render(true);else refresh();schedStamps()}"],
["function camBanner(){const out=[];for(const eid in S.rolls||{}){const r=S.rolls[eid],","function camBanner(){const out=[],L=camHanded();for(const eid in L){const r=L[eid],"],
["  else if(st==='done'&&camCame(eid)","  else if(r.step==='out')out.push([`go('cam','${esc(eid)}')`,'YOUR DISPOSABLE CAMERA','Yours for the night. It opens at the event.',r]);\n  else if(st==='dark')out.push([`openAlbum('${esc(r.token)}')`,'IN THE DARKROOM',`The ${r.title} photos are developing`,r]);\n  else if(st==='done'&&camCame(eid)"],
["no second takes. It unlocks ${esc(camWhen(r.openAt))}.</p><div class=\"cm-t\" data-until=\"${camMs(r.openAt)}\"></div>","no second takes. ${r.step?'It opens at the event.</p>':`It unlocks ${esc(camWhen(r.openAt))}.</p><div class=\"cm-t\" data-until=\"${camMs(r.openAt)}\"></div>`}"],
["if(st==='done')return loading();   /* camMount","if(st==='done'||st==='dark')return loading();   /* camMount"],
["if(st==='done'&&S.user)return toAlbum","if((st==='done'||st==='dark')&&S.user)return toAlbum"],
["All the photos develop together, ${esc(camWhen((camRoll(S.id)||{}).devAt))}.","All the photos develop together, ${(camRoll(S.id)||{}).step?'and the whole album is revealed at once':esc(camWhen((camRoll(S.id)||{}).devAt))}."],
["This page turns into the album ${esc(camWhen(m.devAt))}.</p><div class=\"cm-t\" data-until=\"${dev}\"></div>","${m.step?'This page turns into the album the moment they’re revealed.</p>':`This page turns into the album ${esc(camWhen(m.devAt))}.</p><div class=\"cm-t\" data-until=\"${dev}\"></div>`}"],
["Only admins can see these until ${esc(camWhen(m.devAt))}</div>","Only admins can see these until ${m.step?'you press Reveal':esc(camWhen(m.devAt))}</div>"],
["const albWaiting=A=>Date.now()<camMs(A.meta.devAt)||","const albWaiting=A=>!camOut(A.meta)||"],
["if(Date.now()<camMs(A.meta.devAt)||asking)return;","if(!camOut(A.meta)||asking)return;"],
["list:[],urls:{}};albLoad(t);return}","list:[],urls:{},peek:S.peekT===t};S.peekT='';albLoad(t);return}"],
["p.uid===S.user.uid&&Date.now()>=camMs(A.meta.devAt);","p.uid===S.user.uid&&camOut(A.meta);"],
["if(Date.now()>x.dev+2*864e5)","if(Date.now()>camDue(x)+2*864e5)"]]);
edit('assets/app.js',[
["if(S.view==='ecam'&&!S.cam)render(true)","if(S.view==='ecam')render(true)"],
["S.env=S.cam=null;","S.env=null;"],
["Camera${((S.rollAll||{})[e.id]||{}).on?' · on':''}</button>","Camera${camChip(e.id)}</button>"],
["if(!un.length)return innerCheck();","if(!un.length)return camGift()||innerCheck();"]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['app.js','camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
