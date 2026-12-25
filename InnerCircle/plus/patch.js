/* node patch.js <dir>: adds the seven features to the site files in <dir>. Every edit must match exactly once. */
const fs=require('fs'),path=require('path'),D=process.argv[2];
const ed=(f,L)=>{const p=path.join(D,f);let s=fs.readFileSync(p,'utf8');for(const [a,b] of L){const n=s.split(a).length-1;if(n!==1){console.error(`${f}: expected 1 match, found ${n}: ${a.slice(0,70)}`);process.exit(1)}s=s.replace(a,()=>b)}fs.writeFileSync(p,s)};
ed('assets/app.js',[
 ["closeSheet(); render() });\nfunction go(v, id) { S.view = v;","closeSheet(); render(); stepRun(st) });\nfunction go(v, id) { const st = stepPlan(v, id === undefined ? S.id : id); S.view = v;"],
 ["const r = fromHash(); S.view = r.v;","const r = fromHash(), st = stepPlan(r.v, r.id, ev.hasUAVisualTransition || (IS_IOS && !('hasUAVisualTransition' in ev))); S.view = r.v;"],
 ["window.addEventListener('popstate', () => {","window.addEventListener('popstate', ev => {"],
 ["render(); syncHash(v === 'done') }","render(); syncHash(v === 'done'); stepRun(st) }"],
 ['return `<div class="card${iiCls(e)}" role="link"','return `<div class="card${iiCls(e)}" data-ev="${esc(e.id)}" role="link"'],
 ['return `<div class="pcard" role="link"','return `<div class="pcard" data-ev="${esc(e.id)}" role="link"'],
 [`<span class="pill soon">Applied</span>':iiPill(e)`,`<span class="pill soon">Applied</span>':!iiShut(e)&&draftGet(e)?'<span class="pill">Continue</span>':iiPill(e)`],
 [`<span class="pill soon">The table’s being set</span>'`,`<span class="pill soon">'+(tellOn(e.id)?'You’re on the list':'The table’s being set')+'</span>'`],
 ['style="padding-top:84px">${camBanner()}','style="padding-top:84px">${camBanner()}${tellBanner()}'],
 ['<p class="soonmsg">Coming soon!<br>Check back later</p>','<p class="soonmsg">Coming soon!</p>'],
 ['<div class="dock"><button class="btn" disabled>The table’s being set</button></div>','<div class="dock">${tellDock(e)}</div>'],
 ["there's always next time.</div>`:iiDock(e)||","there's always next time.</div>`:draftDock(e)||iiDock(e)||"],
 ["function startApply(){const e=EV();S.step=0;S.ans={};","function startApply(){const e=EV();if(draftGet(e))return draftOpen();S.step=0;S.ans={};"],
 ["if(!tiersOf(e).length)S.tier=null;else if(S.tier!=null","againFill(e);\n if(!tiersOf(e).length)S.tier=null;else if(S.tier!=null"],
 ["function pickTier(i){S.tier=i;","function pickTier(i){S.tier=i;draftSave();"],
 [" if(a&&a.v==='rules'){S.id=a.id;"," if(a&&a.v==='tell'){S.id=a.id;S.view='event';render(true);return tellMe(a.id)}\n if(a&&a.v==='rules'){S.id=a.id;"],
 ["function listenUser(){","function listenUser(){tellListen();"],
 ["function listenAdmin(){","function listenAdmin(){tellAdmin();"],
 ["clearGuestExtras();S.meta={}","clearGuestExtras();plusClear();S.meta={}"],
 ["const e=EV(),q=e.qs[S.step],v=S.ans[S.step]||'',last=","const e=EV();if(S.rev)return againView(e);const q=e.qs[S.step],v=S.ans[S.step]||'',last="],
 [`onclick="\${S.step?'stepTo(S.step-1)'`,`onclick="\${S.edit?'againBack()':S.step?'stepTo(S.step-1)'`],
 ["onclick=\"next()\">${last?'Submit':'Next'}","onclick=\"next()\">${S.edit?'Done':last?'Submit':'Next'}"],
 [" if(S.step<e.qs.length-1)stepTo(S.step+1);"," if(S.edit)return againDone();\n if(S.step<e.qs.length-1)stepTo(S.step+1);"],
 ["S.myApps.push({...S.lastApp,id:e.id+'_'+u.uid});","S.myApps.push({...S.lastApp,id:e.id+'_'+u.uid});draftDrop(e.id);S.rev=false;S.edit=0;"],
 ["function stepTo(n){S.step=n;","function stepTo(n){S.step=n;draftSave();"],
 [" ${loyaltyCard()}\n"," ${loyaltyCard()}${tiltRow()}\n"],
 ["auth.signOut().then(()=>{","auth.signOut().then(()=>{draftTidy(1);"],
 [`<button class="chip" onclick="toggleSoon('`,"${tellChip(e)}<button class=\"chip\" onclick=\"toggleSoon('"],
 ["evUpdate(id,{soon:!e.soon},e.soon?'Applications are open':'Marked coming soon')","const was=e.soon;evUpdate(id,{soon:!was},was?'Applications are open':'Marked coming soon').then(()=>was&&tellOpened(id))"],
]);
ed('assets/camera.js',[
 ["let albUn=null;function albStop(){","let albUn=null;function albStop(){heartStop();"],
 [" if($('#alg')){$('#alg').innerHTML='';"," if($('#alg')){heartStart(A);$('#alg').innerHTML='';"],
 ['onclick="albShare()">Share album</button></div>','onclick="albShare()">Share album</button><button class="lbtn ghost" onclick="rollSave()">Save all photos</button></div>'],
 ["<em>${esc(p.by)}</em>`;b.onclick=()=>albOpen(p.id);g.appendChild(b)","<em>${esc(p.by)}</em><span class=\"hc\" data-h=\"${esc(p.id)}\" aria-hidden=\"true\"></span>`;b.onclick=e=>e.target.closest('.hc')?heartTap(p.id):albOpen(p.id);g.appendChild(b);heartPaint()"],
 ["el.addEventListener('click',e=>{","el.addEventListener('click',e=>{heartTwice(e);"],
 ['<div class="lb-e"><button id="lbsave"','<div class="lb-e"><button class="hc" id="lbh" data-h="${esc(id)}" onclick="heartTap(\'${esc(id)}\')"></button><button id="lbsave"'],
 ["</div>`;\n const f=el.querySelector('figure');","</div>`;heartPaint();\n const f=el.querySelector('figure');"],
 [" await del(L)}"," const W=await db.collection('waitlist').where('eventId','==',id).get().catch(()=>null);if(W)W.docs.forEach(x=>L.push(x.ref));\n if(r){const H=await db.collection('albums').doc(r.token).collection('hearts').get().catch(()=>null);if(H)H.docs.forEach(x=>L.unshift(x.ref))}\n await del(L)}"],
]);
let v=n=>new RegExp(n);const ix=path.join(D,'index.html');let h=fs.readFileSync(ix,'utf8');
const one=(re,b)=>{if((h.match(new RegExp(re,'g'))||[]).length!==1){console.error('index.html: '+re);process.exit(1)}h=h.replace(new RegExp(re),b)};
one('<script src="assets/camera\\.js\\?v=24">','<script src="assets/camera.js?v=25">');
one('<script src="assets/app\\.js\\?v=30">','<script src="assets/plus.js?v=1"></script>\n<script src="assets/app.js?v=31">');
one('(<link[^>]*href="assets/booth\\.css[^>]*>)','$1<link rel="stylesheet" href="assets/plus.css?v=1">');
fs.writeFileSync(ix,h);console.log('patched');
