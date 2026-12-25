/* =====================================================================
   THE PHOTOBOOTH — four frames, five seconds apart, no reshoots
   Lives inside the disposable camera. A strip is saved like any other photo of the event:
          albums/{token}/photos|full/{uid_101…}   numbers above 100 are strips, so they never use up camera shots
          albums/{token}.booth                    strips per guest at this event (2 unless the admin changes it, 0 = off)
   The strip is rebuilt and saved on the phone after every flash, so closing the page half way still prints what was taken.
   ===================================================================== */
const BOOTH_AT=100,BOOTH_GAP=5000,BOOTH_N=4;
const BOOTH={on:null,used:[],live:null};
const boothMax=r=>r&&r.booth!=null?Math.max(0,Math.min(9,+r.booth||0)):2;
const boothFree=(used,max)=>{for(let i=1;i<=max;i++)if(!used.includes(BOOTH_AT+i))return BOOTH_AT+i;return 0};
const boothKey=r=>'ic_booth_'+r.token+S.user.uid;
const boothLocal=r=>{try{return JSON.parse(localStorage.getItem(boothKey(r))||'[]')}catch(_){return []}};
const boothKeep=r=>{try{localStorage.setItem(boothKey(r),JSON.stringify(BOOTH.used))}catch(_){}};
const boothCan=()=>!!(navigator.mediaDevices&&navigator.mediaDevices.getUserMedia)&&!CAM.manual;
const boothLeft=r=>{if(!r||!S.user||!boothCan())return 0;const u=CAM.ready&&CAM.tok===r.token+S.user.uid?BOOTH.used:boothLocal(r);return Math.max(0,boothMax(r)-u.length)};
const boothSay=n=>`${n} strip${n===1?'':'s'} left`;
const boothBtn=r=>boothMax(r)?`<button class="cm-booth" id="cmbt" onclick="boothStart()" disabled><svg viewBox="0 0 16 34" aria-hidden="true"><rect x=".7" y=".7" width="14.6" height="32.6" rx="1.6" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M3.4 3.6h9.2v5.6H3.4zM3.4 10.8h9.2v5.6H3.4zM3.4 18h9.2v5.6H3.4zM3.4 25.2h9.2v5.6H3.4z" fill="currentColor"/></svg><b>Photobooth</b><span id="cmbn"></span></button>`:'';
function boothCount(r){const b=$('#cmbt');if(!b)return;const n=boothLeft(r);$('#cmbn').textContent=boothCan()?n?boothSay(n):'None left':'Needs camera access';b.disabled=!n||!CAM.ready||CAM.busy||!!BOOTH.on}

const boothWait=ms=>new Promise(f=>setTimeout(f,ms));
async function boothStart(){const r=camRoll(CAM.eid);if(BOOTH.on||CAM.busy||czOn||!r||!CAM.ready||!boothLeft(r)||camState(r)!=='open')return;
 const n=boothFree(BOOTH.used,boothMax(r));if(!n)return;
 const B=BOOTH.on={r,n,eid:CAM.eid,at:0,frames:[],work:Promise.resolve(),stop:false,stream:null},el=B.el=document.createElement('div');
 el.className='bth';el.style.cssText=evTheme(r.acc);el.setAttribute('role','dialog');el.setAttribute('aria-modal','true');el.setAttribute('aria-label','Photobooth');
 el.innerHTML=`<button class="bth-x" aria-label="Leave the photobooth">×</button><div class="bth-m"><div class="bth-t" aria-live="polite"><h1>Grab your friends.</h1><p>No reshoots.</p></div>
  <div class="bth-b" aria-hidden="true">${'<i></i>'.repeat(BOOTH_N)}</div>
  <div class="bth-v"><video playsinline muted autoplay></video><canvas></canvas></div>
  <div class="bth-f"><button aria-label="Previous filter">‹</button><b aria-live="polite">${esc(styAt(CAM.sty).n)}</b><button aria-label="Next filter">›</button></div>
  <div class="bth-n" aria-hidden="true">5</div></div>
  <div class="bth-o"><div class="bth-s"><div class="bth-p"><i></i></div></div><h1>Into the darkroom.</h1><p>You’ll see it when the photos come out.</p></div><div class="bth-w"></div>`;
 document.body.appendChild(el);document.body.classList.add('bth-on');boothCount(r);styRun++;   /* the camera's own viewfinder rests meanwhile */
 el.querySelector('.bth-x').onclick=()=>{B.stop=true};
 const [prev,next]=el.querySelectorAll('.bth-f button');prev.onclick=()=>{if(!styAnim)stySlide(1)};next.onclick=()=>{if(!styAnim)stySlide(-1)};
 const hide=()=>{if(document.visibilityState==='hidden')B.stop=true};document.addEventListener('visibilitychange',hide);
 let ok=false;
 try{boothOpen(B);ok=await boothRun(B)}
 catch(err){console.error('photobooth',err);B.err=err}
 finally{document.removeEventListener('visibilitychange',hide);B.over=true;
  try{await B.work}catch(_){}
  if(B.stream)B.stream.getTracks().forEach(t=>t.stop());
  BOOTH.live=null;if(B.frames.length)camFlush();
  if(ok&&B.saved&&S.view==='cam')try{await boothOut(B)}catch(err){console.warn('strip',err)}
  el.remove();document.body.classList.remove('bth-on');BOOTH.on=null;
  if(B.err)toast(B.frames.length?'The photobooth stopped early. What you took is saved.':'We couldn’t start the photobooth. It hasn’t used a strip.');
  if(S.view==='cam')render(true)}}

/* the front camera; if it's already running it is simply handed over */
function boothOpen(B){const v=B.v=B.el.querySelector('video');
 const take=s=>{if(B.over){s.getTracks().forEach(t=>t.stop());return}B.stream=s;v.srcObject=s;v.play&&v.play().catch(()=>{});boothLive(B)};
 if(CAM.stream&&CAM.stream.active&&CAM.facing==='user'){const s=CAM.stream;CAM.stream=null;CAM.want=null;return take(s)}
 camStop();navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'user'},width:{ideal:1920},height:{ideal:1440}}}).then(take,err=>{B.err=err;B.stop=true})}
const boothReady=B=>!!(B.stream&&B.v.videoWidth&&B.v.readyState>=2);
/* counts down to a moment; false if the guest left, or the page went away */
async function boothTo(B,t){const n=B.el.querySelector('.bth-n');for(;;){if(B.stop||S.view!=='cam'||S.id!==B.eid)return false;const ms=t-Date.now();if(ms<=0)return true;
  const s=String(Math.ceil(ms/1000));if(n.textContent!==s){n.textContent=s;if(n.animate)n.animate([{transform:'scale(1.18)',opacity:.4},{transform:'none',opacity:1}],{duration:260,easing:'ease-out'})}
  await boothWait(Math.min(60,ms))}}
async function boothRun(B){let t=Date.now()+BOOTH_GAP;const say=B.el.querySelector('.bth-t'),x=B.el.querySelector('.bth-x'),bulbs=B.el.querySelectorAll('.bth-b i');
 for(let i=0;i<BOOTH_N;i++){if(!await boothTo(B,t))return false;
  if(!i){const late=Date.now()+7000;while(!boothReady(B)){if(B.stop||S.view!=='cam')return false;if(Date.now()>late)throw new Error('no picture');await boothWait(80)}}
  t=Date.now()+BOOTH_GAP;x.hidden=true;await boothSnap(B,i);bulbs[i].className='off';
  const left=BOOTH_N-1-i;say.innerHTML=left?`<h1>${['','Last one.','Two more.','Three more.'][left]}</h1><p>${['','Make it count.','Change it up.','Swap places.'][left]}</p>`:'<h1>That’s it.</h1><p>&nbsp;</p>'}
 return true}
/* the whole screen is the flash */
async function boothSnap(B,i){const w=B.el.querySelector('.bth-w'),v=B.v;w.style.opacity=1;await boothWait(240);
 const c=document.createElement('canvas');c.width=STRIP.fw;c.height=STRIP.fh;const vw=v.videoWidth,vh=v.videoHeight,ar=c.width/c.height,sw=Math.min(vw,vh*ar),sh=sw/ar,x=c.getContext('2d');x.imageSmoothingQuality='high';x.drawImage(v,(vw-sw)/2,(vh-sh)/2,sw,sh,0,0,c.width,c.height);
 const film={...styAt(CAM.sty),frame:0,stamp:0};
 if(!i){B.at=Date.now();BOOTH.live=B.r.token+'_'+S.user.uid+'_'+B.n;BOOTH.used.push(B.n);boothKeep(B.r)}   /* from the first flash this strip is spent */
 B.frames.push(c);w.style.opacity='';if(w.animate)w.animate([{opacity:1},{opacity:0}],{duration:420,easing:'ease-out'});try{navigator.vibrate&&navigator.vibrate(12)}catch(_){}
 const uid=S.user.uid,by=(((mine(B.eid)||{}).name||S.user.name||'Guest').trim().split(/\s+/)[0]).slice(0,40);
 B.work=B.work.then(async()=>{await boothWait(60);filmDev(c,film,{flash:1,at:Date.now(),seed:Math.random()*1e9|0});await boothStore(B,uid,by,i===BOOTH_N-1)}).catch(err=>{console.error('strip',err);B.err=err})}

/* ---------- the strip ---------- */
const STRIP={w:760,h:2200,m:40,g:14,fw:680,fh:480};
function boothStrip(frames,r,at){const c=document.createElement('canvas'),T=STRIP;c.width=T.w;c.height=T.h;const x=c.getContext('2d'),g=x.createLinearGradient(0,0,T.w,T.h);g.addColorStop(0,'#F7F1E4');g.addColorStop(1,'#ECE4D3');x.fillStyle=g;x.fillRect(0,0,T.w,T.h);
 for(let i=0;i<BOOTH_N;i++){const y=T.m+i*(T.fh+T.g);x.fillStyle='#17110e';x.fillRect(T.m,y,T.fw,T.fh);if(frames[i])x.drawImage(frames[i],T.m,y)}
 const y=T.m+BOOTH_N*(T.fh+T.g)-T.g,mid=(y+T.h)/2;x.fillStyle='#3a1710';x.textAlign='center';x.textBaseline='middle';
 let f=60;const t=String(r.title||'Inner Circle');do{x.font=`600 ${f}px "Cormorant Garamond",Georgia,serif`;f-=2}while(x.measureText(t).width>T.fw&&f>24);x.fillText(t,T.w/2,mid-24);
 x.font='500 32px "Cormorant Garamond",Georgia,serif';x.fillStyle='rgba(58,23,16,.72)';x.fillText('Inner Circle  ·  '+new Date(at).toLocaleDateString('en-IN',{day:'numeric',month:'long',year:'numeric'}),T.w/2,mid+34);return c}
async function boothStore(B,uid,by,last){const c=boothStrip(B.frames,B.r,B.at);let q=last?.84:.62,b=await camBlob(c,q);while(b.size>620000&&q>.3){q-=.08;b=await camBlob(c,q)}
 const t=document.createElement('canvas');t.width=320;t.height=Math.round(320*c.height/c.width);const x=t.getContext('2d');x.imageSmoothingQuality='high';x.drawImage(c,0,0,t.width,t.height);const tb=await camBlob(t,.72);
 await camPut({id:B.r.token+'_'+uid+'_'+B.n,token:B.r.token,uid,n:B.n,at:B.at,by,w:c.width,h:c.height,max:boothMax(B.r),dev:camMs(B.r.devAt),img:await b.arrayBuffer(),th:await tb.arrayBuffer()});B.saved=true}

/* ---------- on screen ---------- */
/* the live picture, developed with the chosen filter; swiping slides the next one in, as on the camera */
function boothLive(B){const box=B.el.querySelector('.bth-v'),c=box.querySelector('canvas'),x=c.getContext('2d'),name=B.el.querySelector('.bth-f b');let last=0,slow=0,W=styW,x0=null,id=0;
 box.addEventListener('pointerdown',e=>{if(styAnim||x0!==null)return;x0=e.clientX;id=e.pointerId;try{box.setPointerCapture(id)}catch(_){}});
 box.addEventListener('pointermove',e=>{if(x0!==null&&e.pointerId===id)styOff=Math.max(-1,Math.min(1,(e.clientX-x0)/(box.clientWidth||300)))});
 const up=e=>{if(x0===null||e.pointerId!==id)return;x0=null;stySlide(e.type==='pointerup'&&Math.abs(styOff)>.18?Math.sign(styOff):0)};box.addEventListener('pointerup',up);box.addEventListener('pointercancel',up);
 const tick=t=>{if(B.over||!c.isConnected)return;requestAnimationFrame(tick);if(t-last<42||!boothReady(B))return;last=t;
  const f=styAt(CAM.sty).n;if(name.textContent!==f)name.textContent=f;
  const ar=STRIP.fw/STRIP.fh,w=W,h=Math.round(w/ar);if(c.width!==w||c.height!==h){c.width=w;c.height=h}
  const s=performance.now(),v=B.v,vw=v.videoWidth,vh=v.videoHeight,sw=Math.min(vw,vh*ar),sh=sw/ar;
  try{const one=(k,F)=>{const [n,y]=filmTmp(k,w,h);y.setTransform(-1,0,0,1,w,0);y.drawImage(v,(vw-sw)/2,(vh-sh)/2,sw,sh,0,0,w,h);y.setTransform(1,0,0,1,0,0);filmDev(n,{...F,frame:0,stamp:0},{live:1,flash:0});return n},o=styOff;
   x.drawImage(one('la',styAt(CAM.sty)),0,0);
   if(o){const n=one('lb',styAt(CAM.sty+(o<0?1:-1))),q=Math.round((o>0?o:1+o)*w);if(o>0&&q>0)x.drawImage(n,0,0,q,h,0,0,q,h);else if(o<0&&q<w)x.drawImage(n,q,0,w-q,h,q,0,w-q,h);x.fillStyle='rgba(255,244,222,.75)';x.fillRect(q-1,0,2,h)}
   c.style.opacity=1}
  catch(err){console.warn('live film',err);c.style.opacity=0;last=Infinity;return}
  slow=slow*.9+(performance.now()-s)*.1;if(slow>26&&W>240){W=Math.round(W*.8);slow=0}};
 requestAnimationFrame(tick)}
/* the strip comes out of the slot face down, a frame at a time, and drops into the darkroom */
async function boothOut(B){const el=B.el,p=el.querySelector('.bth-p');el.classList.add('out');if(!p.animate)return boothWait(1200);await boothWait(420);
 const K=[];for(let i=0;i<=4;i++){const y=-100+i*25;K.push({transform:`translateY(${y}%)`,offset:i/4,easing:'cubic-bezier(.3,0,.2,1)'})}
 await envWait(p.animate(K,{duration:1500,fill:'both'}).finished,2200);await boothWait(260);el.querySelector('.bth-s').style.overflow='visible';
 await envWait(p.animate([{transform:'translateY(0)',opacity:1},{transform:'translateY(150%) rotate(9deg)',opacity:0}],{duration:620,easing:'cubic-bezier(.5,0,.9,.5)',fill:'both'}).finished,1200);await boothWait(700);
 await envWait(el.animate([{opacity:1},{opacity:0}],{duration:320,fill:'both'}).finished,700)}

/* ---------- admin: shots and strips per guest, for each event ---------- */
const SHOTS_MAX=50;   /* frame numbers above 100 are strips, so this must stay well under that */
function boothBox(e,r){const n=boothMax(r),id=esc(e.id),B=S.camBusy?'disabled':'',m=shotsDraft(e.id,r);
 return `<div class="box" style="margin-top:26px"><h3>Shots</h3><small>Each guest gets ${r.shots} shot${r.shots===1?'':'s'} on their camera at this event.</small><div class="shn"><button class="chip" aria-label="One fewer" ${B||(m<=1?'disabled':'')} onclick="shotsStep('${id}',-1)">−</button><input id="shn" type="number" inputmode="numeric" min="1" max="${SHOTS_MAX}" aria-label="Shots per guest" value="${m}" ${B} oninput="shotsType('${id}',this.value,1)" onchange="shotsType('${id}',this.value)"><button class="chip" aria-label="One more" ${B||(m>=SHOTS_MAX?'disabled':'')} onclick="shotsStep('${id}',1)">+</button><button class="chip fill" id="shs" ${B||(m===r.shots?'disabled':'')} onclick="shotsSave('${id}')">Save</button></div></div>
 <div class="box" style="margin-top:26px"><h3>Photobooth</h3><small>${n?`Each guest gets ${n} strip${n===1?'':'s'} at this event, on top of their ${r.shots} shot${r.shots===1?'':'s'}.`:'Switched off for this event.'}</small><div class="btns bt-n">${[0,1,2,3,4,5].map(i=>`<button class="chip${i===n?' fill':''}" aria-pressed="${i===n}" ${B} onclick="boothSet('${id}',${i})">${i||'Off'}</button>`).join('')}</div></div>`}
/* the number being edited, kept until it's saved */
let shotsNew=null;const shotsDraft=(id,r)=>shotsNew&&shotsNew.id===id?shotsNew.n:r.shots;
function shotsType(id,v,typing){const r=(S.rollAll||{})[id];if(!r)return;const n=Math.round(+v);shotsNew={id,n:n>=1?Math.min(SHOTS_MAX,n):r.shots};
 /* changed in place, never redrawn, so tapping Save straight after typing always lands */
 const m=shotsNew.n,x=$('#shn'),b=$('#shs'),c=x&&x.parentNode.querySelectorAll('button');if(!x)return;if(!typing)x.value=m;c[0].disabled=m<=1;c[1].disabled=m>=SHOTS_MAX;b.disabled=m===r.shots}
function shotsStep(id,d){const r=(S.rollAll||{})[id];if(r)shotsType(id,Math.max(1,shotsDraft(id,r)+d))}
function shotsSave(id){const r=(S.rollAll||{})[id];if(!r||S.camBusy)return;const n=shotsDraft(id,r),go_=()=>{closeSheet();albumSet(id,{shots:n},`${n} shot${n===1?'':'s'} per guest`).then(ok=>{if(ok)shotsNew=null;if(S.view==='ecam')render(true)})};if(n===r.shots)return;
 if(n<r.shots&&camAt(r)>0)return ask(`Lower it to ${n}?`,`Photos already in the album stay. Anyone who has taken ${n} or more can’t take another, and any photo past number ${n} that’s still uploading won’t arrive.`,'Lower it',go_);
 go_()}
function boothSet(id,n){const r=(S.rollAll||{})[id];if(r&&n!==boothMax(r))albumSet(id,{booth:n},n?`${n} strip${n===1?'':'s'} per guest`:'Photobooth switched off')}
async function albumSet(id,v,done){const r=(S.rollAll||{})[id];if(!r||S.camBusy)return false;S.camBusy=true;if(S.view==='ecam')render(true);let slow=0,ok=false;
 try{await Promise.race([db.collection('albums').doc(r.token).update({...v,updatedAt:TS()}),new Promise(k=>setTimeout(()=>{slow=1;k()},12000))]);ok=true;toast(slow?'Slow connection. Keep this page open until it goes through':done)}
 catch(err){console.error(err);toast(rulesMsg(err))}
 finally{S.camBusy=false;if(S.view==='ecam')render(true)}return ok}
