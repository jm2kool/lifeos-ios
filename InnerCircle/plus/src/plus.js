/* =====================================================================
   PLUS: stepping into a poster, brass that catches the light, applications that wait for you,
   one-minute reapply, "tell me when it opens", hearts, and saving the whole roll.
   ===================================================================== */
const plusCalm=()=>!!(window.matchMedia&&matchMedia('(prefers-reduced-motion: reduce)').matches);

/* ---------- 1. step inside: the poster you tap grows until you are standing in the evening ---------- */
let stepEls=[],stepRuns=[];
function stepEnd(){stepRuns.forEach(a=>{try{a.cancel()}catch(_){}});stepRuns=[];stepEls.forEach(x=>x.remove());stepEls=[];document.body.classList.remove('stepping')}
const stepArt=id=>{const c=[...document.querySelectorAll('#app [data-ev]')].find(x=>x.dataset.ev===id),b=c&&c.querySelector('.art-w,.pth'),im=b&&b.querySelector('img');if(!im||!im.naturalWidth)return null;
 const r=b.getBoundingClientRect();return r.width&&r.bottom>70&&r.top<innerHeight-60?{r,im,big:b.className==='art-w'}:null};
/* called before the page changes: what are we leaving, and is there a poster to follow? */
function stepPlan(v,id,byPhone){stepEnd();if(byPhone||plusCalm()||!document.body.animate)return null;
 if(v==='event'&&S.view==='home'){const a=stepArt(id);if(!a)return null;const old=document.createElement('div');old.className='step-old quiet';old.setAttribute('aria-hidden','true');old.inert=true;
  const p=$('#app').cloneNode(true),b=$('#app').getBoundingClientRect();p.removeAttribute('id');p.querySelectorAll('[id]').forEach(x=>{if(!x.closest('svg'))x.removeAttribute('id')});p.style.cssText=`position:absolute;margin:0;left:${b.left}px;top:${b.top}px;width:${b.width}px;animation:none`;
  old.style.background=getComputedStyle(document.body).backgroundColor;old.appendChild(p);return {dir:1,id,a,old}}
 if(v==='home'&&S.view==='event'){const im=$('.ev .poster img');if(!im||!im.naturalWidth)return null;const r=im.getBoundingClientRect();return r.bottom>innerHeight*.45?{dir:-1,id:S.id,im,r}:null}
 return null}
/* the flying poster is laid out at its full-page size and only clipped, moved and scaled, so it stays smooth */
function stepGhost(im,F){const g=document.createElement('div');g.className='step-g';g.setAttribute('aria-hidden','true');g.style.cssText=`left:${F.left}px;top:${F.top}px;width:${F.width}px;height:${F.height}px`;
 g.innerHTML='<div><img alt=""></div><i></i>';g.querySelector('img').src=im.currentSrc||im.src;document.body.appendChild(g);stepEls.push(g);return g}
function stepFrames(F,c,im,big){const w=im.naturalWidth,h=im.naturalHeight,k=Math.max(c.width/w,c.height/h)/Math.max(F.width/w,F.height/h);
 const x=c.left+c.width/2-F.left-F.width/2,y=c.top+c.height/2-F.top-F.height/2,q=n=>n.toFixed(2)+'px';
 return {clip:`inset(${q(c.top-F.top)} ${q(F.left+F.width-c.right)} ${q(F.top+F.height-c.bottom)} ${q(c.left-F.left)} round ${big?'22px 22px 0px 0px':'9px 9px 9px 9px'})`,move:`translate(${q(x)},${q(y)}) scale(${k.toFixed(4)})`}}
const stepAnim=(el,k,o)=>{const a=el.animate(k,{fill:'both',...o});stepRuns.push(a);return a};
function stepRun(p){if(!p)return;const app=$('#app');
 if(p.dir>0){const pi=$('.ev .poster img');if(!pi)return;app.style.animation='none';const F=pi.getBoundingClientRect();if(!F.width||!F.height)return;
  document.body.appendChild(p.old);stepEls.push(p.old);document.body.classList.add('stepping');
  const g=stepGhost(p.a.im,F),c=p.a.r,s=stepFrames(F,c,p.a.im,p.a.big),E='cubic-bezier(.62,.02,.16,1)',D=820;
  p.old.firstChild.style.transformOrigin=`${c.left+c.width/2-p.old.firstChild.offsetLeft}px ${c.top+c.height/2-p.old.firstChild.offsetTop}px`;
  stepAnim(p.old.firstChild,[{transform:'scale(1)'},{transform:'scale(1.16)'}],{duration:D*.8,easing:'cubic-bezier(.5,0,.7,.4)'});
  stepAnim(p.old,[{opacity:1},{opacity:1,offset:.25},{opacity:0}],{duration:D*.72,easing:'ease-in-out'});
  const sh=g.querySelector('i');sh.style.setProperty('--bg1',getComputedStyle($('.ev')).getPropertyValue('--bg1'));stepAnim(sh,[{opacity:0},{opacity:1}],{duration:D*.6,delay:D*.4,easing:'ease-out'});
  stepAnim(g,[{opacity:0},{opacity:1}],{duration:110});
  stepAnim(g,[{clipPath:s.clip},{clipPath:'inset(0px 0px 0px 0px round 0px 0px 0px 0px)'}],{duration:D,easing:E});
  stepAnim(g.querySelector('img'),[{transform:s.move},{transform:'none'}],{duration:D,easing:E});
  const done=stepAnim(g.firstChild,[{transform:'scale(1)'},{transform:'scale(1.09)',offset:.62,easing:'cubic-bezier(.3,.6,.2,1)'},{transform:'scale(1)'}],{duration:D+260,easing:'cubic-bezier(.5,0,.6,1)'});
  done.finished.then(()=>{stepEnd();const d=$('.ev .dock');if(d&&d.animate)d.animate([{opacity:0,transform:'translateY(18px)'},{opacity:1,transform:'none'}],{duration:420,easing:'cubic-bezier(.2,.8,.2,1)'})}).catch(()=>{});return}
 /* and back out: the evening folds into its card again */
 app.style.animation='none';const F={left:p.r.left,top:p.r.top,width:p.r.width,height:p.r.height},g=stepGhost(p.im,F);
 requestAnimationFrame(()=>requestAnimationFrame(()=>{if(!g.isConnected)return;app.classList.add('quiet');const a=stepArt(p.id),fin=x=>x.finished.then(stepEnd).catch(()=>{});
  if(!a)return fin(stepAnim(g,[{opacity:1},{opacity:0}],{duration:300,easing:'ease-out'}));
  const s=stepFrames(F,a.r,p.im,a.big),o={duration:560,easing:'cubic-bezier(.5,.05,.15,1)'};
  stepAnim(g,[{clipPath:'inset(0px 0px 0px 0px round 0px 0px 0px 0px)'},{clipPath:s.clip}],o);stepAnim(g.querySelector('img'),[{transform:'none'},{transform:s.move}],o);
  fin(stepAnim(g,[{opacity:1},{opacity:1,offset:.8},{opacity:0}],{duration:660}))}))}

/* ---------- 2. brass catches the light: --gx / --gy say where the light is, the stylesheet does the rest ---------- */
const tilt={x:50,y:50,tx:50,ty:50,raf:0,b0:null,g0:null,on:false,ask:!!(window.DeviceOrientationEvent&&typeof DeviceOrientationEvent.requestPermission==='function')};
function tiltGo(x,y){tilt.tx=Math.max(0,Math.min(100,x));tilt.ty=Math.max(0,Math.min(100,y));if(!tilt.raf&&!document.hidden)tilt.raf=requestAnimationFrame(tiltStep)}
function tiltStep(){tilt.x+=(tilt.tx-tilt.x)*.14;tilt.y+=(tilt.ty-tilt.y)*.14;const s=document.documentElement.style;s.setProperty('--gx',tilt.x.toFixed(1)+'%');s.setProperty('--gy',tilt.y.toFixed(1)+'%');
 tilt.raf=Math.abs(tilt.tx-tilt.x)+Math.abs(tilt.ty-tilt.y)>.15?requestAnimationFrame(tiltStep):0}
/* measured from however the phone is being held; that resting angle follows along slowly */
function tiltTurn(e){if(e.gamma==null||e.beta==null)return;if(!tilt.on){tilt.on=true;tilt.g0=e.gamma;tilt.b0=e.beta;const r=$('.tiltr');if(r)r.remove()}
 let g=e.gamma-tilt.g0,b=e.beta-tilt.b0;if(Math.abs(g)>60||Math.abs(b)>60){tilt.g0=e.gamma;tilt.b0=e.beta;return}
 tilt.g0+=g*.006;tilt.b0+=b*.006;tiltGo(50+g*2.6,50+b*2.2)}
const tiltHear=()=>{removeEventListener('deviceorientation',tiltTurn);addEventListener('deviceorientation',tiltTurn)};
/* iPhones ask first, and only from a tap. Until then (and on computers) the light moves as you scroll or point */
function tiltAsk(quiet){if(!tilt.ask)return;DeviceOrientationEvent.requestPermission().then(r=>{if(r==='granted'){try{localStorage.setItem('ic_tilt','1')}catch(_){}tiltHear();const x=$('.tiltr');if(x)x.remove();if(!quiet)toast('Now tilt your phone')}
  else if(!quiet)toast('Motion is off. You can allow it the next time you open the site.')}).catch(()=>{})}
const tiltWas=()=>{try{return localStorage.getItem('ic_tilt')==='1'}catch(_){return false}};
const tiltRow=()=>tilt.ask&&!tilt.on&&!plusCalm()?`<button class="tiltr" onclick="tiltAsk()"><b>Let the brass catch the light</b><span>Tilt your phone and your card shines. Your iPhone will ask to allow motion.</span></button>`:'';
if(!plusCalm()){if(!tilt.ask)tiltHear();else if(tiltWas()){tiltAsk(1);document.addEventListener('click',()=>{if(!tilt.on)tiltAsk(1)},{once:true})}
 addEventListener('scroll',()=>{if(!tilt.on)tiltGo(50+46*Math.sin(scrollY/240),50+30*Math.cos(scrollY/310))},{passive:true});
 addEventListener('pointermove',e=>{if(!tilt.on&&e.pointerType==='mouse')tiltGo(e.clientX/innerWidth*100,e.clientY/innerHeight*100)},{passive:true})}

/* ---------- 8. an application you didn't finish waits for you, on this phone only, for two weeks ---------- */
const DRAFT_MS=14*864e5,draftMem={},DRAFT='ic_draft_';let draftT=0;
const draftKey=id=>DRAFT+(S.user?S.user.uid:'')+'_'+id;
function draftGet(e){if(!e||!S.user)return null;const k=draftKey(e.id);let d=draftMem[k]||null;if(!IPREV)try{d=JSON.parse(localStorage.getItem(k))}catch(_){}
 return d&&d.a&&Date.now()-d.at<DRAFT_MS?d:null}
function draftSave(){clearTimeout(draftT);const e=EV();if(!S.user||!e||!e.qs||!['apply','tix'].includes(S.view)||S.sending||mine(e.id))return;const a={};e.qs.forEach((q,i)=>{const v=(S.ans[i]||'').toString();if(v.trim())a[q.q]=v});
 const q=e.qs[S.step],T=S.tier!=null&&tiersOf(e)[S.tier],d={at:Date.now(),a,q:S.view==='apply'&&q?q.q:'',tier:T?T.n+'|'+T.p:'',rev:!!(S.rev||S.edit)},k=draftKey(e.id);draftMem[k]=d;if(!IPREV)try{localStorage.setItem(k,JSON.stringify(d))}catch(_){}}
function draftDrop(id){clearTimeout(draftT);const k=draftKey(id);delete draftMem[k];if(!IPREV)try{localStorage.removeItem(k)}catch(_){}}
/* signing out clears them all; otherwise only the ones that have run out */
function draftTidy(all){try{Object.keys(localStorage).filter(k=>k.startsWith(DRAFT)).forEach(k=>{let d=null;try{d=JSON.parse(localStorage.getItem(k))}catch(_){}if(all||!d||!(Date.now()-d.at<DRAFT_MS))localStorage.removeItem(k)})}catch(_){}if(all)for(const k in draftMem)delete draftMem[k]}
draftTidy();
document.addEventListener('input',e=>{if(S.view==='apply'&&e.target.id==='in'){clearTimeout(draftT);draftT=setTimeout(draftSave,350)}});
addEventListener('pagehide',()=>{if(S.view==='apply')draftSave()});document.addEventListener('visibilitychange',()=>{if(document.hidden&&S.view==='apply')draftSave()});
const draftAt=(e,d)=>{const i=e.qs.findIndex(q=>q.q===d.q);return i<0?0:i};
function draftOpen(){const e=EV(),d=draftGet(e);if(!d)return applyClick();S.ans={};e.qs.forEach((q,i)=>{if(d.a[q.q]!=null)S.ans[i]=d.a[q.q]});
 const T=tiersOf(e),t=T.findIndex(x=>x.n+'|'+x.p===d.tier);S.tier=t<0?null:t;S.edit=0;S.rev=!!d.rev;S.step=draftAt(e,d);go(T.length&&(t<0||!d.q)?'tix':'apply')}
function draftAsk(){const e=EV();ask('Start again?','The answers you’ve written for this event will be cleared.','Start again',()=>{draftDrop(e.id);render(true);applyClick()})}
function draftDock(e){if(iiShut(e))return '';const d=draftGet(e);if(!d)return '';const T=tiersOf(e).length&&(!d.tier||!d.q);
 return `<button class="btn" onclick="draftOpen()">Continue your application</button><div class="nexttime dkl">${T?'You were choosing your ticket.':d.rev?'You were checking your answers.':`You’re on question ${draftAt(e,d)+1} of ${e.qs.length}.`} <button onclick="draftAsk()">Start again</button></div>`}

/* ---------- 9. applied before? Your last answers are already filled in: check them and send ---------- */
const againKey=q=>String(q||'').toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();
function againPast(){const m={};[...(S.myApps||[])].sort((a,b)=>(toDate(b.createdAt)||0)-(toDate(a.createdAt)||0)).forEach(p=>(Array.isArray(p.answers)?p.answers:[]).forEach(x=>{const k=againKey(x&&x.q),v=String((x&&x.a)||'').trim();if(k&&v&&!(k in m))m[k]=v}));return m}
function againFill(e){S.rev=false;S.edit=0;const m=againPast();let n=0;e.qs.forEach((q,i)=>{const v=m[againKey(q.q)];if(!v||(q.t==='choice'&&!(q.o||[]).includes(v))||(q.t==='tel'&&S.ans[i]))return;S.ans[i]=v;n++});
 S.rev=n>=3&&n*2>=e.qs.length;if(S.rev)S.step=0}
const againNeeds=e=>e.qs.map((q,i)=>i).filter(i=>{const q=e.qs[i],v=(S.ans[i]||'').toString().trim();return v?(q.t==='tel'&&!cleanPhone(v)):q.r});
function againView(e){const need=againNeeds(e),T=tiersOf(e),t=T[S.tier];
 return `<div class="ap rl rv th" style="${evTheme(e.acc)}"><div class="prog"><i style="width:100%"></i></div><div class="q"><small>WELCOME BACK</small><h2>${need.length?'Nearly there.':'Same as last time?'}</h2><div class="hint">Your answers are already filled in. Tap any of them to change it.</div>
 <div class="rv-l">${t?`<button onclick="go('tix')"><small>YOUR TICKET</small><b>${esc(t.n)}${t.p?' · '+(FREE()?'₹0':esc(iiPrice(t.p)||t.p)):''}</b></button>`:''}${e.qs.map((q,i)=>{const v=(S.ans[i]||'').toString().trim(),bad=need.includes(i);return `<button class="${bad?'need':''}" onclick="againEdit(${i})"><small>${esc(q.q)}</small><b class="${v&&!bad?'':'none'}">${v?esc(v):bad?'Add your answer':'Left blank'}</b></button>`}).join('')}</div>
 <div class="err" id="err" role="alert"></div><div class="qnav"><button class="btn ghost" onclick="${T.length?"go('tix')":"go('rules')"}">Back</button><button class="btn" id="nbtn" onclick="${need.length?`againEdit(${need[0]},1)`:'submitApp()'}">${need.length?`Answer ${need.length} more`:'Send application'}</button></div></div></div>`}
function againEdit(i,fill){if(S.sending)return;S.rev=false;S.edit=fill?2:1;S.was=S.ans[i];S.step=i;go('apply');const f=$('#in');if(f&&!IS_IOS)f.focus()}
function againBack(){S.ans[S.step]=S.was;S.edit=0;S.rev=true;go('apply');draftSave()}
function againDone(){const e=EV(),need=S.edit===2?againNeeds(e):[];if(need.length){S.step=need[0];S.was=S.ans[need[0]];render();draftSave();return}S.edit=0;S.rev=true;go('apply');draftSave()}

/* ---------- 11. tell me when it opens: waitlist/{event}_{guest}. The team messages them from Admin ---------- */
function tellListen(){if(db&&!IPREV)live('tell',db.collection('waitlist').where('uid','==',S.user.uid),s=>{S.tell=Object.fromEntries(docs(s).map(d=>[d.eventId,d]));refresh()})}
function tellAdmin(){live('waits',db.collection('waitlist'),s=>{S.waits=docs(s);refresh();if($('.tls')&&S.tellId)tellSheet(S.tellId)})}
function plusClear(){stop('tell');stop('waits');S.tell={};S.waits=[];S.tellId=null}
const tellOn=id=>!!(S.tell||{})[id];
function tellDock(e){return tellOn(e.id)?`<button class="btn tlon" disabled>You’re on the list</button><div class="nexttime dkl">We’ll message you on WhatsApp when it opens. <button onclick="tellOff('${esc(e.id)}')">Take me off</button></div>`:`<button class="btn" id="tlb" onclick="tellMe('${esc(e.id)}')">Tell me when it opens</button>`}
function tellMe(id){const e=evById(id);if(!e||!e.soon||tellOn(id))return;if(!S.user)return login({v:'tell',id});if(!S.profile||!S.profile.phone){S.after={v:'tell',id};return phoneSheet()}
 const d={eventId:id,uid:S.user.uid,name:(S.user.name||S.user.email||'').slice(0,200),phone:S.profile.phone.slice(0,40),email:S.user.email,at:TS()},ok=()=>{S.tell={...S.tell,[id]:d};render(true);const n=$('.dock');if(n&&n.animate&&!plusCalm())n.animate([{transform:'scale(.97)'},{transform:'scale(1)'}],{duration:380,easing:'cubic-bezier(.2,1.6,.4,1)'})};
 if(IPREV)return ok();const b=$('#tlb');if(b){b.disabled=true;b.textContent='Adding you…'}
 db.collection('waitlist').doc(id+'_'+S.user.uid).set(d).then(ok).catch(err=>{console.error('tell',err);render(true);toast('Couldn’t add you. Check your connection and try again.')})}
function tellOff(id){const ok=()=>{const t={...S.tell};delete t[id];S.tell=t;render(true)};if(IPREV)return ok();db.collection('waitlist').doc(id+'_'+S.user.uid).delete().then(ok).catch(err=>{console.error('tell',err);toast('Couldn’t save. Check your connection and try again.')})}
/* on Events, once an evening you asked about has opened */
const tellSeen=id=>{try{return !IPREV&&!!localStorage.getItem('ic_opened_'+id)}catch(_){return false}};
function tellBanner(){return EVS().filter(e=>tellOn(e.id)&&!e.soon&&!e.full&&!isPast(e)&&!iiShut(e)&&!mine(e.id)&&!tellSeen(e.id)).map(e=>`<button class="cbn tlbn" style="${evTheme(e.acc)}" onclick="tellGo('${esc(e.id)}')"><span><small>IT’S OPEN</small><b>${esc(e.head||e.title)}</b></span><i aria-hidden="true">›</i></button>`).join('')}
function tellGo(id){if(!IPREV)try{localStorage.setItem('ic_opened_'+id,'1')}catch(_){}openEv(id)}
/* Admin: who is waiting, and one tap to message each of them */
const tellFor=id=>(S.waits||[]).filter(w=>w.eventId===id).sort((a,b)=>(toDate(a.at)||0)-(toDate(b.at)||0));
const tellChip=e=>{const n=tellFor(e.id).length;return n?`<button class="chip" onclick="tellSheet('${esc(e.id)}')">Waiting · ${n}</button>`:''};
function tellText(w,e){return `Hey ${((w.name||'').trim().split(/\s+/)[0])||'there'}!❤️‍🔥

You asked us to tell you when ${(e.head||e.title||'').toUpperCase()} opens. It’s open now, and you can apply here:
${SHARE}${e.id}

See you soon,
INNER CIRCLE`}
function tellSheet(id){const e=S.adminEvents.find(x=>x.id===id),L=tellFor(id);if(!e)return;S.tellId=id;const left=L.filter(w=>!w.told).length,had=$('.tls-l'),at=had?had.scrollTop:0;
 $('#ov').innerHTML=`<div class="sheet${had?' still':''}" onclick="if(event.target===this){S.tellId=null;closeSheet()}"><div class="tls"><h2 style="font-size:24px">Waiting for ${esc(e.head||e.title)}</h2><p style="margin:6px 0 12px;line-height:1.5">${e.soon?'They asked to hear when this opens. Tap <b>Open applications</b> on the event first, then message them here.':left?`${left} still to message. Each tap opens WhatsApp Business with the message ready to send.`:'Everyone has been messaged.'}</p>
 <div class="tls-l">${L.map(w=>`<div class="tls-r"><div><b>${esc(w.name)}</b><small>${esc(w.phone)}</small></div><button class="chip ${w.told?'':'fill'}" ${e.soon?'disabled':''} onclick="tellSend('${esc(w.id)}')">${w.told?'Messaged ✓':'Message'}</button></div>`).join('')||'<p>Nobody yet.</p>'}</div>
 <button class="btn ghost" style="margin-top:16px" onclick="S.tellId=null;closeSheet()">Done</button></div></div>`;const l=$('.tls-l');if(l)l.scrollTop=at}
function tellSend(wid){const w=(S.waits||[]).find(x=>x.id===wid),e=w&&S.adminEvents.find(x=>x.id===w.eventId);if(!e)return;openWA(waDigits(w),tellText(w,e),true);
 db.collection('waitlist').doc(wid).update({told:TS()}).catch(err=>{console.error(err);toast(rulesMsg(err))})}
/* applications have just been opened: offer the list straight away */
function tellOpened(id){if(tellFor(id).some(w=>!w.told))setTimeout(()=>tellSheet(id),350)}

/* ---------- 34. hearts: albums/{album}/hearts/{guest} holds the photos that guest has hearted ---------- */
const HEART='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 20.3S3.6 15.4 3.6 9.3A4.6 4.6 0 0 1 12 6.7a4.6 4.6 0 0 1 8.4 2.6C20.4 15.4 12 20.3 12 20.3z"/></svg>';
let heartUn=null;
function heartStop(){if(heartUn){heartUn();heartUn=null}}
function heartStart(A){if(heartUn||!db||A.hOff)return;heartUn=db.collection('albums').doc(A.token).collection('hearts').onSnapshot(s=>{if(S.alb!==A)return;const n={},me=albWho();A.mineH=new Set();
  s.docs.forEach(d=>{const L=d.data().ph;(Array.isArray(L)?[...new Set(L)]:[]).forEach(p=>{n[p]=(n[p]||0)+1;if(d.id===me)A.mineH.add(p)})});A.hearts=n;A.hOk=true;heartPaint()},
 err=>{console.warn('hearts',err);heartUn=null;if(err.code==='permission-denied')A.hOff=true})}
const heartSays=(A,id)=>{const n=(A.hearts||{})[id]||0;return HEART+(n?`<span>${n}</span>`:'')};
const heartMine=(A,id)=>!!(A.mineH&&A.mineH.has(id));
function heartPaint(){const A=S.alb;if(!A)return;document.querySelectorAll('.hc[data-h]').forEach(x=>{const id=x.dataset.h,h=heartSays(A,id),on=heartMine(A,id);if(x._h!==h){x._h=h;x.innerHTML=h}x.classList.toggle('on',on);
  if(x.id==='lbh'){x.setAttribute('aria-pressed',on);x.setAttribute('aria-label',(on?'Take your heart back':'Heart this photo')+((A.hearts||{})[id]?`, ${A.hearts[id]} so far`:''))}});
 document.querySelectorAll('.al-g,.lb-e').forEach(x=>x.classList.toggle('hok',!!A.hOk))}
function heartTap(id,only){const A=S.alb;if(!A||!A.hOk)return;if(!S.user){const t=A.token;albClose();return login({v:'album',id:t})}
 const on=heartMine(A,id);if(on&&only)return heartPop();const F=firebase.firestore.FieldValue;if(!on)heartPop();
 db.collection('albums').doc(A.token).collection('hearts').doc(S.user.uid).set({ph:on?F.arrayRemove(id):F.arrayUnion(id)},{merge:true}).catch(err=>{console.error('heart',err);toast(err.code==='permission-denied'?'Only guests who can open this album can heart photos.':'Couldn’t save your heart. Try again.')})}
/* the big one that blooms over the photo */
function heartPop(){const f=$('.lbx figure');if(!f||!f.animate||plusCalm())return;const h=document.createElement('div');h.className='hpop';h.innerHTML=HEART;f.appendChild(h);
 h.animate([{transform:'translate(-50%,-50%) scale(.2) rotate(-14deg)',opacity:0},{transform:'translate(-50%,-50%) scale(1.14) rotate(4deg)',opacity:1,offset:.32},{transform:'translate(-50%,-50%) scale(1) rotate(0)',opacity:1,offset:.62},{transform:'translate(-50%,-62%) scale(1.06)',opacity:0}],{duration:900,easing:'cubic-bezier(.2,.8,.3,1)'}).finished.finally(()=>h.remove())}
/* two quick taps on the photo */
let heartT=0,heartId='';function heartTwice(ev){if(!ev.target.closest('figure img'))return;const A=S.alb,p=A&&A.list[A.at];if(!p)return;const n=Date.now();if(n-heartT<340&&heartId===p.id){heartT=0;heartTap(p.id,1)}else{heartT=n;heartId=p.id}}

/* ---------- 35. the whole roll: straight into Photos on an iPhone, one zip everywhere else ---------- */
const ROLL_N=20,rollPhone=()=>{try{return IS_IOS&&!!navigator.canShare&&navigator.canShare({files:[new File([new Uint8Array(1)],'a.jpg',{type:'image/jpeg'})]})}catch(_){return false}};
let roll=null;
function rollSheet(h){const o=$('#ov');if(!$('.rls'))o.innerHTML=`<div class="sheet" onclick="if(event.target===this)rollClose()"><div class="rls"></div></div>`;$('.rls').innerHTML=h}
function rollClose(){roll=null;closeSheet()}
function rollCount(R){const n=R.files.length+R.miss,all=R.A.end?R.A.list.length:0,b=$('.rls-b i'),t=$('.rls-t');if(roll!==R||!t)return;t.textContent=all?`Collecting ${n} of ${all}`:'Counting the photos…';b.style.transform=`scaleX(${all?n/all:0})`}
async function rollSave(){const A=S.alb;if(!A||!A.meta)return;const R=roll={A,files:[],miss:0};
 rollSheet(`<h2 style="font-size:24px">The whole roll</h2><p class="rls-t" role="status">Counting the photos…</p><div class="rls-b"><i></i></div><p class="fine">Keep this page open. On mobile data this can take a minute.</p><button class="btn ghost" style="margin-top:14px" onclick="rollClose()">Cancel</button>`);
 const live=()=>roll===R&&S.alb===A&&$('.rls'),nap=ms=>new Promise(r=>setTimeout(r,ms));
 try{for(let bad=0;!A.end;){if(!live())return;if(A.loading){await nap(120);continue}const n=A.list.length;await albPage();if(!A.end&&A.list.length===n&&++bad>2)throw new Error('list')}
  const L=[...A.list],out=[];if(!L.length){rollSheet('');rollClose();return toast('There are no photos on this roll yet')}rollCount(R);
  const base=slug(A.meta.title),pad=String(L.length).length;let at=0;
  await Promise.all([0,1,2,3].map(async()=>{while(at<L.length&&live()){const i=at++,p=L[i];let b=null;for(let k=0;k<3&&!b&&live();k++){if(k)await nap(500*k);await albFull(p.id);b=(A.blobs||{})[p.id]}
   if(!b){R.miss++;rollCount(R);continue}out[i]=new File([b],`${base}-${String(i+1).padStart(pad,'0')}-${slug(p.by||'guest').slice(0,20)}.jpg`,{type:'image/jpeg',lastModified:Number(p.at)||Date.now()});R.files.push(1);rollCount(R)}}));
  if(!live())return;R.files=out.filter(Boolean);if(!R.files.length)throw new Error('none');R.done=new Set();rollReady()}
 catch(err){console.warn('roll',err);if(roll===R)rollSheet(`<h2 style="font-size:24px">That didn’t finish</h2><p style="margin:8px 0 18px;line-height:1.5">Check your connection and try again. The photos you already have load faster the second time.</p><div class="sticky" style="margin-top:0"><button class="btn ghost" onclick="rollClose()">Close</button><button class="btn" onclick="rollSave()">Try again</button></div>`)}}
function rollReady(){const R=roll;if(!R)return;const n=R.files.length,ph=rollPhone(),miss=R.miss?`<p class="fine" style="margin-top:12px">${R.miss} photo${R.miss===1?'':'s'} couldn’t be loaded and ${R.miss===1?'is':'are'} not included.</p>`:'';
 if(!ph)return rollSheet(`<h2 style="font-size:24px">${n} photo${n===1?'':'s'}, ready</h2><p style="margin:8px 0 18px;line-height:1.5">They come as one zip file. Open it to see them all.</p><button class="btn" onclick="rollZip()">Download the roll</button>${miss}<button class="btn ghost" style="margin-top:10px" onclick="rollClose()">Close</button>`);
 const G=[];for(let i=0;i<n;i+=ROLL_N)G.push([i,Math.min(n,i+ROLL_N)]);
 rollSheet(`<h2 style="font-size:24px">${n} photo${n===1?'':'s'}, ready</h2><p style="margin:8px 0 14px;line-height:1.5">${G.length>1?`Your iPhone takes them ${ROLL_N} at a time. Tap each one, then`:'Tap below, then'} choose <b>Save Image${n===1?'':'s'}</b>.</p><div class="rls-g">${G.map(([a,b],i)=>`<button class="btn${R.done.has(i)?' ghost':''}" onclick="rollShare(${i})">${R.done.has(i)?'Saved ':'Save '}${G.length>1?`${a+1} to ${b}`:'to Photos'}${R.done.has(i)?' ✓':''}</button>`).join('')}</div>${miss}<button class="rls-z" onclick="rollZip()">Or download one zip file</button>`)}
async function rollShare(i){const R=roll;if(!R)return;try{await navigator.share({files:R.files.slice(i*ROLL_N,(i+1)*ROLL_N)});R.done.add(i);if(roll===R)rollReady()}catch(err){if(err.name!=='AbortError'){console.warn('share',err);toast('That didn’t open. Try the zip file instead.')}}}
async function rollZip(){const R=roll;if(!R)return;const z=await rollPack(R.files),l=document.createElement('a'),u=URL.createObjectURL(z);l.href=u;l.download=slug(R.A.meta.title)+'-photos.zip';document.body.appendChild(l);l.click();l.remove();setTimeout(()=>URL.revokeObjectURL(u),60000)}
/* a plain zip: photos are already compressed, so they are only packed together */
let crcT=null;function crc32(u){if(!crcT){crcT=new Uint32Array(256);for(let i=0;i<256;i++){let c=i;for(let k=0;k<8;k++)c=c&1?0xEDB88320^(c>>>1):c>>>1;crcT[i]=c>>>0}}let c=0xFFFFFFFF;for(let i=0;i<u.length;i++)c=crcT[(c^u[i])&255]^(c>>>8);return (c^0xFFFFFFFF)>>>0}
async function rollPack(files){const parts=[],dir=[],E=new TextEncoder();let off=0,dl=0;
 for(const f of files){const u=new Uint8Array(await f.arrayBuffer()),n=E.encode(f.name),c=crc32(u),d=new Date(f.lastModified),T=(d.getHours()<<11)|(d.getMinutes()<<5)|(d.getSeconds()>>1),D=((d.getFullYear()-1980)<<9)|((d.getMonth()+1)<<5)|d.getDate();
  const h=new DataView(new ArrayBuffer(30));h.setUint32(0,0x04034b50,true);h.setUint16(4,20,true);h.setUint16(6,0x800,true);h.setUint16(10,T,true);h.setUint16(12,D,true);h.setUint32(14,c,true);h.setUint32(18,u.length,true);h.setUint32(22,u.length,true);h.setUint16(26,n.length,true);
  const e=new DataView(new ArrayBuffer(46));e.setUint32(0,0x02014b50,true);e.setUint16(4,20,true);e.setUint16(6,20,true);e.setUint16(8,0x800,true);e.setUint16(12,T,true);e.setUint16(14,D,true);e.setUint32(16,c,true);e.setUint32(20,u.length,true);e.setUint32(24,u.length,true);e.setUint16(28,n.length,true);e.setUint32(42,off,true);
  parts.push(h.buffer,n,f);dir.push(e.buffer,n);off+=30+n.length+u.length;dl+=46+n.length}
 const z=new DataView(new ArrayBuffer(22));z.setUint32(0,0x06054b50,true);z.setUint16(8,files.length,true);z.setUint16(10,files.length,true);z.setUint32(12,dl,true);z.setUint32(16,off,true);return new Blob([...parts,...dir,z.buffer],{type:'application/zip'})}
