/* =====================================================================
   INNER CIRCLE RESERVE — six stamps open it.
   Membership = 6 attended evenings on the guest's own applications (only admins can mark those), so nothing extra is stored.
   users/{uid}.stampsSeen has 'inner:1'   once the welcome moment has been watched; the glow starts then
   events/{id}.inner                      true = only members can open and apply
   events/{id}.earlyUntil                 ms; until then only members can apply, everyone else sees when it opens
   appAdmin/stamps_{uid}                  {list,claims} stamps an admin gave themselves (guests can't read or write this)
   Card: 6 evenings then a free one; for members, every 4 evenings then a free one.
   Look at it without signing in: ?inner=preview (the welcome) · ?inner=opening (a member's opening) · ?inner=guest (not a member)
   ===================================================================== */
/* the club's name: change it here and it changes everywhere */
const CLUB='Inner Circle Reserve';
document.documentElement.style.setProperty('--club','"'+CLUB.toUpperCase()+'"');
const INNER_N=6,INNER_M=6,INNER_KEY='ic_inner',INNER_SEEN='inner:1';
const IPREV=(p=>['preview','opening','guest','envelope','camera'].includes(p)?p:'')(new URLSearchParams(location.search).get('inner'));
const INTRO_HTML=(i=>{const c=i.cloneNode(true);c.classList.remove('ii');return c.outerHTML})(document.getElementById('intro'));
const iiCalm=()=>!!(window.matchMedia&&matchMedia('(prefers-reduced-motion: reduce)').matches);
const iiLS=v=>{try{if(v===undefined)return localStorage.getItem(INNER_KEY)||'';v?localStorage.setItem(INNER_KEY,v):localStorage.removeItem(INNER_KEY)}catch(_){}return ''};
if(IPREV)try{localStorage.removeItem('ic_seen_preview')}catch(_){}

/* ---------- membership ---------- */
const freeCost=k=>k>0?INNER_N+(k-1)*INNER_M:0;            /* stamps used up by k free evenings */
const ownDoc=uid=>(S.meta||{})['stamps_'+uid]||{};
const ownStamps=uid=>(ownDoc(uid).list||[]).map(x=>({id:x.id,eventId:x.ev||'',eventTitle:x.t,uid,status:'approved',attended:true,attendedAt:new Date(x.at),stamp:{t:x.t,d:x.d,acc:x.acc}}));
const innerReady=()=>S.myLoaded&&S.profileReady&&(!isAdmin()||S.metaOk||S.rulesOld);
const isInner=()=>!!S.user&&(innerReady()?loy().att.length>=INNER_N:iiLS()===S.user.uid);
const iiSeal=()=>loy().used?'V':'VII';
/* the glow: on once the welcome has been watched. Remembered on the phone so the next opening knows straight away */
function syncInner(){if(!S.authReady||(S.user&&!innerReady()))return;const on=isInner()&&seenSet().has(INNER_SEEN);
 document.documentElement.classList.toggle('inner',on);if(!IPREV)iiLS(on?S.user.uid:null)}
function unseeInner(){const p=S.profile;if(p&&p.stampsSeen)p.stampsSeen=p.stampsSeen.filter(x=>x!==INNER_SEEN);
 try{const k='ic_seen_'+S.user.uid;localStorage.setItem(k,JSON.stringify(JSON.parse(localStorage.getItem(k)||'[]').filter(x=>x!==INNER_SEEN)))}catch(_){}
 if(db&&!IPREV)db.collection('users').doc(S.user.uid).set({stampsSeen:firebase.firestore.FieldValue.arrayRemove(INNER_SEEN)},{merge:true}).catch(()=>{})}

/* ---------- artwork ---------- */
let IIN=0;
const iiGold=id=>`<linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF3D2"/><stop offset=".35" stop-color="#E9C98C"/><stop offset=".62" stop-color="#A97842"/><stop offset=".82" stop-color="#F3DDB2"/><stop offset="1" stop-color="#B98A4E"/></linearGradient>`;
const CROWN='M-34 17 L-40 -14 L-20 2 L0 -24 L20 2 L40 -14 L34 17Z';
function iiEmblem(){const k='ii'+(++IIN),g=`url(#${k})`;return `<svg viewBox="0 0 200 200" aria-hidden="true"><defs>${iiGold(k)}</defs>
<circle cx="100" cy="100" r="97" fill="none" stroke="${g}" stroke-width="1.6"/><g class="r1">${segRing(100,86,9,8,8,g,1)}</g><circle cx="100" cy="100" r="76" fill="none" stroke="${g}" stroke-width=".8" stroke-opacity=".7"/>
<g class="r2">${segRing(100,63,6,8,9,g,.95)}</g><circle cx="100" cy="100" r="55.5" fill="none" stroke="${g}" stroke-width=".8" stroke-opacity=".7"/>
<g transform="translate(100 98) scale(.86)" fill="${g}"><path d="${CROWN}"/><circle cx="-40" cy="-18" r="4"/><circle cx="0" cy="-29" r="4.6"/><circle cx="40" cy="-18" r="4"/><rect x="-34" y="22" width="68" height="4.5" rx="2"/></g></svg>`}
const iiCrownI=()=>`<svg class="ii-cr" viewBox="-46 -36 92 66" role="img" aria-label="${CLUB}"><path fill="currentColor" d="${CROWN}"/><rect fill="currentColor" x="-34" y="21" width="68" height="6"/></svg>`;
function iiSince(){const a=loy().att[INNER_N-1],d=a&&toDate(a.attendedAt);return (d||new Date()).toLocaleDateString('en-IN',{month:'short',year:'numeric'}).toUpperCase()}
const iiRings=Array.from({length:15},(_,i)=>`<circle cx="318" cy="100" r="${26+i*17}"/>`).join('');
function iiCard(name,since,n,play){return `<div class="iic"><div class="iic-f"><svg class="iic-gu" viewBox="0 0 320 200" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><g fill="none" stroke="#E9C98C" stroke-width=".5">${iiRings}</g></svg><div class="iic-wm">${iiEmblem()}</div>
<div class="iic-t"><span>INNER CIRCLE</span>${play?`<div class="iic-r">${iiCrownI()}<button class="iic-pl" type="button" onpointerdown="event.stopPropagation()" onkeydown="event.stopPropagation()" onclick="event.stopPropagation();iiReplay()" aria-label="Play your welcome again"><i><svg viewBox="0 0 12 12" aria-hidden="true"><path d="M4 2.6v6.8L9.4 6z" fill="currentColor"/></svg></i></button></div>`:iiCrownI()}</div>
<div class="iic-c"><div class="iic-m">${CLUB}</div><p>There is always a chair with your name on it.</p></div>
<div class="iic-b"><span class="nm"><i>HELD BY</i><b style="font-size:${Math.max(3.3,Math.min(5,50/String(name).length)).toFixed(2)}cqw">${esc(name)}</b></span><span><i>EVENINGS</i>${n}</span><span><i>SINCE</i>${esc(since)}</span></div><div class="iic-sw"></div></div></div>`}
const iiBack=()=>`<div class="iic iic-k"><div class="iic-f"><div class="iic-t"><span>YOUR PRIVILEGES</span>${iiCrownI()}</div>${iiPerks()}</div></div>`;
/* members pay 10% less: the price they see is the price saved with their application (tier.p), with the full one in tier.was */
const iiCut=p=>{const m=String(p||'').match(/\d[\d,]*(\.\d+)?/);if(!m)return '';const n=Number(m[0].replace(/,/g,''));return n>0?String(p).replace(m[0],Math.round(n*.9).toLocaleString('en-IN')):''};
const iiPrice=p=>S.user&&isInner()?iiCut(p):'';
const iiOffNote=()=>S.user&&isInner()?`<div class="freenote"><small>${CLUB.toUpperCase()}</small>Your member’s price: 10% off every ticket.</div>`:'';
const iiOffBox=(a,st)=>a.tier&&a.tier.off?`<div class="freebox ${st>=INNER_N?'ok':'warn'}"><b>10% off</b> (${CLUB}, normally ${esc(a.tier.was||'')}). ${st>=INNER_N?'Checked: they’re a member.':`Check this one: they have ${st} stamp${st===1?'':'s'}, and ${INNER_N} are needed.`}</div>`:'';
/* the printed ticket always fits the screen, however long the event's details are */
function tktFit(){const p=$('.printer');if(!p)return;const fit=()=>{const d=p.parentNode;if(d)d.style.setProperty('--k',Math.min(1,(d.clientHeight-56)/p.offsetHeight).toFixed(3))};fit();if(document.fonts&&document.fonts.ready)document.fonts.ready.then(fit)}
const PERKS=[['The member’s price','Every event is 10% off.'],['By invitation only','Evenings kept for this circle alone.'],['First to the table','Apply before an evening opens to everyone.']];
const iiPerks=()=>`<div class="iip">${PERKS.map((p,i)=>`<div><em>${ROMAN[i]}</em><p><b>${p[0]}</b>${p[1]}</p></div>`).join('')}</div>`;
/* Account tab, above the Circle Card */
function iiMember(){if(!isInner()||!seenSet().has(INNER_SEEN))return '';
 return `<div class="iim"><div class="iim-c" id="iimc" role="button" tabindex="0" aria-label="Your ${CLUB} card. Tap or spin it to see your privileges"><div class="iim-3" style="transform:rotateY(${S.cardTurn||0}deg)"><div class="iim-f">${iiCard(S.user.name||'Member',iiSince(),loy().att.length,true)}</div><div class="iim-k">${iiBack()}</div></div></div></div>`}
/* tap to turn, or drag sideways to spin; it always settles flat on one side */
function turnMount(){const c=$('#iimc'),d=c&&c.firstElementChild;if(!d)return;let a=S.cardTurn||0,x0=0,y0=0,a0=0,on=false,mv=false,lx=0,lt=0,v=0;
 const put=(t,ms)=>{d.style.transition=ms&&!iiCalm()?`transform ${ms}ms cubic-bezier(.2,.75,.2,1)`:'none';d.style.transform=`rotateY(${t}deg)`};
 const rest=t=>{const ms=Math.min(1500,650+Math.abs(t-a)*1.6);a=S.cardTurn=t;put(t,ms)};
 c.addEventListener('pointerdown',e=>{on=true;mv=false;x0=lx=e.clientX;y0=e.clientY;lt=e.timeStamp;v=0;a0=a});
 c.addEventListener('pointermove',e=>{if(!on)return;const dx=e.clientX-x0;if(!mv){if(Math.abs(dx)<7)return;mv=true;try{c.setPointerCapture(e.pointerId)}catch(_){}}v=.6*v+.4*(e.clientX-lx)/Math.max(1,e.timeStamp-lt);lx=e.clientX;lt=e.timeStamp;a=a0+dx*.62;put(a)});
 const up=e=>{if(!on)return;on=false;if(!mv){if(e.type==='pointerup')rest(a0+180);return}const g=Math.abs(v)>.25?Math.max(-540,Math.min(540,v*230)):0;let t=Math.round((a+g)/180)*180;if(t===a0&&Math.abs(v)>.25)t+=v>0?180:-180;rest(t)};
 c.addEventListener('pointerup',up);c.addEventListener('pointercancel',up);
 c.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();rest(a+180)}})}
function iiReplay(){if(S.fx)return;S.fx={inner:1};try{innerFx(true)}catch(err){iiFail(err)}}

/* ---------- every Circle Card, side by side: finished ones, the current one, and one already started after it ---------- */
function allCards(){const L=loy(),out=[],size=k=>k?INNER_M:CARD_N,at=k=>L.att.slice(freeCost(k),freeCost(k)+size(k)),ms=a=>{const d=toDate(a.createdAt);return d?d.getTime():9e15};
 const free=(S.myApps||[]).filter(a=>isFreeApp(a)&&a.status!=='rejected').sort((a,b)=>ms(a)-ms(b));
 for(let k=0;k<L.used;k++)out.push({card:at(k),size:size(k),used:k,past:true,free:free[k]});
 out.push(L);for(let k=L.used+1;L.att.length>freeCost(k);k++)out.push({card:at(k),size:size(k),used:k,next:true});return {L,out}}
function cardStub(c,v){if(c.next){const left=c.size-c.card.length;return `<div class="seal"><b>${v}</b><i>FREE</i></div><div class="lst"><h4>${left?'Already begun':'Complete, and waiting'}</h4><p>${left?'These evenings are safe here.':'All six are stamped.'} Use the free evening on your earlier card first.</p></div>`}
 const e=c.free&&evById(c.free.eventId),t=stampName(e||{title:c.free&&c.free.eventTitle});return `<div class="seal claimed"><b>${v}</b><i>USED</i></div><div class="lst"><h4>A card well spent</h4><p>${t?`Its free evening went to ${esc(t)}.`:'Its free evening has been used.'}</p></div>`}
function loyaltyCard(){const {L,out}=allCards(),many=out.length>1;if(S.cardN!==out.length){S.cardN=out.length;S.cardAt=L.used}
 return `<div class="lcs${many?' many':''}" id="lcs"${many?' role="group" aria-label="Your Circle Cards. Swipe to see them all"':''}>${out.map((c,i)=>`<div class="lci${c.past?' past':''}${i===S.cardAt?' at':''}">${oneCard(c)}</div>`).join('')}</div>
 ${many?`<div class="lcd">${out.map((c,i)=>`<button class="${i===S.cardAt?'on':''}" onclick="cardGo(${i})" aria-label="Card ${i+1} of ${out.length}"><i></i></button>`).join('')}</div>`:''}${L.used?`<p class="fine" style="margin-top:4px;text-align:center">${L.att.length} evenings stamped · ${L.used} free evening${L.used===1?'':'s'} enjoyed</p>`:''}`}
const cardX=(w,n)=>n.offsetLeft-(w.clientWidth-n.offsetWidth)/2;
function cardGo(i){const w=$('#lcs');if(w&&w.children[i])w.scrollTo({left:cardX(w,w.children[i]),behavior:iiCalm()?'auto':'smooth'})}
function cardMount(){turnMount();const w=$('#lcs');if(!w||w.children.length<2)return;const K=[...w.children],D=[...document.querySelectorAll('.lcd button')];w.scrollLeft=cardX(w,K[S.cardAt]);let f=0;
 w.addEventListener('scroll',()=>{if(f)return;f=requestAnimationFrame(()=>{f=0;if(!w.isConnected)return;let b=0,m=1e9;K.forEach((n,i)=>{const d=Math.abs(cardX(w,n)-w.scrollLeft);if(d<m){m=d;b=i}});if(b!==S.cardAt){S.cardAt=b;K.forEach((n,i)=>n.classList.toggle('at',i===b));D.forEach((n,i)=>n.classList.toggle('on',i===b))}})},{passive:true});
 K.forEach((n,i)=>n.addEventListener('click',ev=>{if(i!==S.cardAt){ev.stopPropagation();ev.preventDefault();cardGo(i)}},true))}

/* ---------- gold dust (canvas) ---------- */
function iiDust(c,n){const x=c.getContext('2d');if(!x||iiCalm())return {burst(){},stop(){}};
 const k=Math.min(2,devicePixelRatio||1),sp=document.createElement('canvas');sp.width=sp.height=32;const s=sp.getContext('2d'),g=s.createRadialGradient(16,16,0,16,16,16);
 g.addColorStop(0,'rgba(255,246,220,1)');g.addColorStop(.25,'rgba(240,208,146,.75)');g.addColorStop(1,'rgba(200,150,80,0)');s.fillStyle=g;s.fillRect(0,0,32,32);
 let W=0,H=0,on=true,last=0;const R=Math.random,fit=()=>{W=c.clientWidth;H=c.clientHeight;c.width=W*k;c.height=H*k};fit();
 const P=Array.from({length:n},()=>({x:R()*W,y:R()*H,vx:(R()-.5)*8,vy:-4-R()*12,r:.8+R()*2,p:R()*6.3,l:Infinity}));
 const fr=t=>{if(!on||!c.isConnected)return;const d=Math.min(.05,(t-last)/1000||0);last=t;if(c.clientWidth!==W||c.clientHeight!==H)fit();
  x.setTransform(k,0,0,k,0,0);x.clearRect(0,0,W,H);x.globalCompositeOperation='lighter';
  for(let i=P.length;i--;){const p=P[i];p.x+=p.vx*d;p.y+=p.vy*d;
   if(p.l===Infinity){if(p.y<-8){p.y=H+8;p.x=R()*W}}else{p.l-=d;p.vx*=1-1.5*d;p.vy=p.vy*(1-1.5*d)+16*d;if(p.l<=0){P.splice(i,1);continue}}
   x.globalAlpha=(.35+.4*Math.sin(t/700+p.p))*(p.l===Infinity?.8:Math.min(1,p.l))+.05;const z=p.r*(p.l===Infinity?3:4);x.drawImage(sp,p.x-z,p.y-z,z*2,z*2)}
  requestAnimationFrame(fr)};requestAnimationFrame(fr);
 return {burst(cx,cy){for(let i=0;i<130;i++){const a=R()*6.283,v=60+R()*420;P.push({x:cx,y:cy,vx:Math.cos(a)*v,vy:Math.sin(a)*v,r:.7+R()*1.9,p:R()*6.3,l:1.4+R()*2.4})}},stop(){on=false}}}

/* ---------- a member's opening: the usual one, on black and gold, with light running round the ring.
   The logo forms as always, then INNER CIRCLE steps up and RESERVE takes the middle of the ring, with the card's sweep of light through it ---------- */
function iiReserve(){const w=document.querySelector('#intro.ii .wm');if(!w||w.parentNode.querySelector('.rsv'))return;const T='<text x="485" y="607" text-anchor="middle">RESERVE</text>';
 w.insertAdjacentHTML('afterend',`<g class="rsv"><defs><clipPath id="rsvc">${T}</clipPath><linearGradient id="rsvg" gradientUnits="userSpaceOnUse" x1="150" y1="470" x2="810" y2="610"><stop offset="0" stop-color="#EBCB90"/><stop offset=".4" stop-color="#CFA05F"/><stop offset=".68" stop-color="#B07F45"/><stop offset="1" stop-color="#E6C285"/></linearGradient><linearGradient id="rsvs"><stop offset="0" stop-color="#fffbee" stop-opacity="0"/><stop offset=".42" stop-color="#fffbee"/><stop offset=".58" stop-color="#fffbee"/><stop offset="1" stop-color="#fffbee" stop-opacity="0"/></linearGradient></defs><g fill="url(#rsvg)">${T}</g><g clip-path="url(#rsvc)"><rect class="rsw" x="-260" y="470" width="340" height="180" fill="url(#rsvs)"/></g></g>`);
 w.closest('svg').setAttribute('aria-label',CLUB)}
function iiIntro(){iiReserve();const s=document.querySelector('#intro.ii .sc1');if(!s||s.querySelector('canvas'))return;const c=document.createElement('canvas');c.className='ii-dust';s.prepend(c);iiDust(c,46)}
iiIntro();

/* ---------- the welcome: six stamps gather, become one circle within the circle, and turn into a black card ---------- */
function iiFail(err){console.error('inner circle',err);document.querySelectorAll('.iix').forEach(n=>n.remove());S.fx=null}
function innerCheck(){if(!innerReady()||!isInner()||seenSet().has(INNER_SEEN))return;S.fx={inner:1};try{innerFx(false)}catch(err){iiFail(err)}}
function innerFx(replay,demo){
 const six=(demo||loy().att).slice(0,INNER_N),el=document.createElement('div');el.className='iix';el.setAttribute('role','dialog');el.setAttribute('aria-label','Welcome to '+CLUB);
 el.innerHTML=`<div class="iix-bg"></div><canvas></canvas><div class="iix-st"><div class="iix-halo"></div><svg class="iix-rg" viewBox="0 0 200 200" aria-hidden="true"><circle cx="100" cy="100" r="99" fill="none" stroke="#E6CF9F" stroke-width=".7" pathLength="1" stroke-dasharray="1 1.1"/></svg>
 ${six.map(a=>`<div class="iix-s">${stampSVG(stampOf(a))}</div>`).join('')}<div class="iix-em">${iiEmblem()}</div><i class="iix-w"></i><i class="iix-w"></i><div class="iix-fl"></div></div>
 <p class="iix-l">Six evenings.</p><p class="iix-l">There is a circle within the circle.</p><p class="iix-l">And you are in it.</p>
 <div class="iix-end"><div class="iix-c3"><div class="iix-c"><div class="iix-ff">${iiCard(S.user&&S.user.name||'Member',iiSince(),Math.max(INNER_N,loy().att.length))}</div><div class="iix-bk">${iiEmblem()}</div></div></div>
 <div class="iix-x"><small>WELCOME TO</small><h2>${CLUB}</h2></div>${iiPerks()}<div class="iix-x"><button class="lbtn" data-a="go">Enter</button></div></div><div class="iix-sk">TAP TO SKIP</div>`;
 document.body.appendChild(el);
 const q=s=>el.querySelector(s),Q=s=>[...el.querySelectorAll(s)],runs=[],T=[];
 const A=(n,k,o)=>{if(!n||!n.animate)return;try{runs.push(n.animate(k,Object.assign({fill:'both'},o)))}catch(err){console.warn('inner animation',err)}};
 const soft='cubic-bezier(.22,.7,.2,1)',glide='cubic-bezier(.6,0,.18,1)',st=q('.iix-st'),R=st.clientWidth/2,dust=iiDust(q('canvas'),44);
 const HIT=4700,CARD=6900,END=8500,at=(t,f)=>T.push(setTimeout(f,t));
 A(el,[{opacity:0},{opacity:1}],{duration:900});
 A(q('.iix-rg circle'),[{strokeDashoffset:1,opacity:0},{opacity:1,offset:.1},{strokeDashoffset:0,opacity:1}],{delay:500,duration:2000,easing:glide});
 A(q('.iix-rg'),[{transform:'scale(1)',opacity:1},{transform:'scale(.1)',opacity:0}],{delay:3500,duration:1200,easing:'cubic-bezier(.6,0,.9,.4)'});
 /* the stamps take their places, drift round, then spiral into the middle */
 Q('.iix-s').forEach((n,i)=>{const a=i*60,f=(r,d,s)=>`rotate(${r}deg) translateY(${-d}px) rotate(${-r}deg) scale(${s})`,t0=600+i*220,D=HIT-t0,o=t=>(t-t0)/D;
  A(n,[{offset:0,opacity:0,transform:f(a-30,R*1.35,.7),easing:soft},{offset:Math.min(.5,900/D),opacity:1,transform:f(a+12,R,1),easing:'cubic-bezier(.4,0,.7,.6)'},{offset:o(3300),opacity:1,transform:f(a+70,R*1.03,1),easing:'cubic-bezier(.6,0,.9,.45)'},{offset:.97,opacity:1,transform:f(a+500,R*.05,.22)},{offset:1,opacity:0,transform:f(a+520,0,.1)}],{delay:t0,duration:D})});
 A(q('.iix-halo'),[{opacity:.15,transform:'scale(.6)'},{opacity:.4,transform:'scale(.9)',offset:.45},{opacity:1,transform:'scale(1.25)',offset:.56},{opacity:.75,transform:'scale(1.1)'}],{delay:600,duration:9000});
 /* the flash, and the circle within the circle */
 A(q('.iix-fl'),[{opacity:0,transform:'scale(.1)'},{opacity:1,transform:'scale(1)',offset:.22},{opacity:0,transform:'scale(1.9)'}],{delay:HIT-180,duration:1300,easing:'ease-out'});
 Q('.iix-w').forEach((n,i)=>A(n,[{opacity:.9,transform:'scale(.1)'},{opacity:0,transform:'scale(2.7)'}],{delay:HIT+i*220,duration:1900,easing:'cubic-bezier(.1,.6,.3,1)',fill:'forwards'}));
 A(q('.iix-em'),[{opacity:0,transform:'scale(.12)',easing:soft},{opacity:1,transform:'scale(1)',offset:.52},{opacity:1,transform:'scale(1.03)',offset:.8,easing:glide},{opacity:0,transform:'scale(.3)'}],{delay:HIT,duration:CARD-HIT+500});
 A(q('.iix-em .r1'),[{transform:'rotate(-200deg)'},{transform:'rotate(0)'}],{delay:HIT,duration:2000,easing:soft});A(q('.iix-em .r2'),[{transform:'rotate(260deg)'},{transform:'rotate(0)'}],{delay:HIT,duration:2000,easing:soft});
 [[700,1900],[2700,1900],[HIT+500,1700]].forEach(([d,t],i)=>A(Q('.iix-l')[i],[{opacity:0,transform:'translateY(8px)'},{opacity:1,transform:'none',offset:.3},{opacity:1,transform:'none',offset:.75},{opacity:0,transform:'translateY(-6px)'}],{delay:d,duration:t}));
 /* the card */
 A(q('.iix-c3'),[{opacity:0,transform:'translateY(46vh) scale(.7)'},{opacity:1,offset:.25},{opacity:1,transform:'none'}],{delay:CARD,duration:1700,easing:soft});
 A(q('.iix-c'),[{transform:'rotateX(28deg) rotateY(-540deg)'},{transform:'rotateX(0deg) rotateY(0deg)'}],{delay:CARD,duration:2100,easing:'cubic-bezier(.2,.65,.2,1)'});
 A(q('.iix-end .iic-sw'),[{transform:'translateX(-160%) skewX(-18deg)'},{transform:'translateX(420%) skewX(-18deg)'}],{delay:CARD+1700,duration:1500,easing:glide});
 [...Q('.iix-x').slice(0,1),...Q('.iix-end .iip>div'),Q('.iix-x')[1]].forEach((n,i)=>A(n,[{opacity:0,transform:'translateY(12px)'},{opacity:1,transform:'none'}],{delay:END+i*170,duration:1000,easing:soft}));
 A(q('.iix-sk'),[{opacity:0},{opacity:.5}],{delay:1400,duration:800});
 const hit=()=>{const r=st.getBoundingClientRect();dust.burst(r.left+r.width/2,r.top+r.height/2);try{navigator.vibrate&&navigator.vibrate([12,60,30])}catch(_){}};
 at(HIT-80,hit);at(END+1200,()=>shown());
 let ready=0,done=false;const shown=()=>{if(ready)return;ready=Date.now()+450;q('.iix-sk').remove();el.dataset.shown=1};
 const skip=()=>{T.forEach(clearTimeout);runs.slice(1).forEach(a=>{try{a.finish()}catch(_){}});shown()};
 if(iiCalm())skip();
 /* same promise as a stamp: it only counts once the card has been seen, and starts again if the guest leaves before that */
 const seen=()=>{if(!replay)markSeen(INNER_SEEN)},end=()=>{done=true;T.forEach(clearTimeout);dust.stop();document.removeEventListener('visibilitychange',onVis)};
 const onVis=()=>{if(document.visibilityState!=='hidden'||done)return;if(ready)return seen();end();el.remove();S.fx=null};document.addEventListener('visibilitychange',onVis);
 el.addEventListener('click',ev=>{if(done)return;if(!ready)return skip();if(Date.now()<ready)return;end();seen();S.fx=null;syncInner();
  if(!replay&&!demo&&ev.target.closest('[data-a]')&&S.view!=='acct')go('acct');else if(!demo)refresh();
  const f=el.animate?el.animate([{opacity:1},{opacity:0}],{duration:700,easing:'ease-in-out',fill:'both'}):null,rm=()=>el.remove();if(f)f.onfinish=rm;setTimeout(rm,f?900:0)})}

/* ---------- the sealed envelope: arriving, and playing again ---------- */
/* each approved guest's letter is followed live, so switching an envelope on reaches phones that are already open; a refused or failed read is tried again */
const invSubs={},invWait={};
function invFollow(eid){const u=S.user;if(!u||!db||IPREV||invSubs[eid])return;const me=()=>S.user&&S.user.uid===u.uid;clearTimeout(invWait[eid]);
 invSubs[eid]=db.collection('invites').doc(eid).onSnapshot(s=>{if(!me())return;S.inv=S.inv||{};const was=JSON.stringify(S.inv[eid]||null);if(s.exists)S.inv[eid]=s.data();else if(!s.metadata.fromCache)delete S.inv[eid];
   if(JSON.stringify(S.inv[eid]||null)!==was){refresh();schedStamps()}},
  err=>{console.warn('invitation',err&&err.code);delete invSubs[eid];if(me())invWait[eid]=setTimeout(()=>{if(me())invFollow(eid)},20000)})}
function invStop(){for(const k in invSubs){invSubs[k]();delete invSubs[k]}for(const k in invWait){clearTimeout(invWait[k]);delete invWait[k]}}
document.addEventListener('visibilitychange',()=>{if(document.visibilityState==='visible'&&S.user&&S.myLoaded)(S.myApps||[]).filter(a=>a.status==='approved').forEach(a=>invFollow(a.eventId))});
/* tapping an event you have a seat at: its invitation plays again over the page, with Skip */
function openEv(id){go('event',id);const a=mine(id),v=(S.inv||{})[id],e=evById(id);
 if(a&&a.status==='approved'&&v&&v.on&&e&&!isPast(e)&&seenSet().has('env:'+a.id))envReplay(id)}

/* ---------- the Camera tab: every camera you've been handed, and the way in through its lens ---------- */
let czN=0;
/* one disposable camera, wrapped in its event's colour. The lens sits at 150,124 of a 300 × 214 drawing */
const CZ={w:300,h:214,x:150,y:124,p:13};
function camArt(acc,shots){const k='cz'+(++czN),c=/^#[0-9a-f]{6}$/i.test(acc||'')?acc:'#8E2733',hi=envTone(c,.09),lo=envTone(c,-.12);
 return `<svg viewBox="0 0 300 214" aria-hidden="true"><defs><linearGradient id="${k}b" x2=".25" y2="1"><stop stop-color="${hi}"/><stop offset=".55" stop-color="${c}"/><stop offset="1" stop-color="${lo}"/></linearGradient>
<radialGradient id="${k}g" cx=".36" cy=".3" r=".85"><stop stop-color="#6f8a99"/><stop offset=".35" stop-color="#2b3b46"/><stop offset="1" stop-color="#0a0e12"/></radialGradient><linearGradient id="${k}r" x2=".7" y2="1"><stop stop-color="#4a423c"/><stop offset=".5" stop-color="#15110f"/><stop offset="1" stop-color="#2e2824"/></linearGradient>
<linearGradient id="${k}f" x2="1" y2="1"><stop stop-color="#fff"/><stop offset=".5" stop-color="#d9d4c8"/><stop offset="1" stop-color="#f6f1e6"/></linearGradient><clipPath id="${k}c"><rect x="8" y="20" width="284" height="186" rx="20"/></clipPath></defs>
<rect x="38" y="8" width="46" height="18" rx="7" fill="#8f4d12"/><rect x="38" y="6" width="46" height="15" rx="7" fill="#E58B2A"/><rect x="222" y="13" width="34" height="12" rx="3" fill="#1a1412"/>
<g clip-path="url(#${k}c)"><rect x="8" y="20" width="284" height="186" fill="url(#${k}b)"/><rect x="8" y="20" width="284" height="46" fill="#F0E3CB"/><rect x="8" y="66" width="284" height="1.5" fill="#000" fill-opacity=".18"/><rect x="8" y="178" width="284" height="5" fill="#E6CF9F" fill-opacity=".75"/><rect x="8" y="187" width="284" height="1.6" fill="#E6CF9F" fill-opacity=".5"/></g>
<rect x="8.7" y="20.7" width="282.6" height="184.6" rx="19.3" fill="none" stroke="#fff" stroke-opacity=".22" stroke-width="1.4"/>
<text x="26" y="42" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="14.5" letter-spacing="2.2" fill="#3a1710">INNER</text><text x="26" y="57" font-family="'Cormorant Garamond',Georgia,serif" font-weight="600" font-size="14.5" letter-spacing="2.2" fill="#3a1710">CIRCLE</text>
<rect x="127" y="29" width="46" height="28" rx="6" fill="#15110f"/><rect x="132" y="33.5" width="36" height="19" rx="3.5" fill="#4f6673"/><path d="M132 48 150 33.500H160L138 52.500H135.500Q132 52.5 132 49Z" fill="#fff" fill-opacity=".22"/>
<rect x="206" y="28" width="70" height="31" rx="6" fill="#15110f"/><rect x="211" y="32.5" width="60" height="22" rx="3" fill="url(#${k}f)"/>${[218,226,234,242,250,258].map(x=>`<path d="M${x} 32.500v22" stroke="#a79f90" stroke-opacity=".5" stroke-width="1"/>`).join('')}
<g font-family="Inter,sans-serif" font-weight="600" fill="#F0E3CB"><text x="28" y="150" font-size="26" font-family="'Cormorant Garamond',Georgia,serif">${esc(shots||CAM_SHOTS)}</text><text x="28" y="163" font-size="7" letter-spacing="1.4">EXPOSURES</text><text x="272" y="163" text-anchor="end" font-size="7" letter-spacing="1.4">SINGLE USE</text></g>
<circle cx="150" cy="127" r="57" fill="#000" fill-opacity=".28"/><circle cx="150" cy="124" r="55" fill="url(#${k}r)"/><circle cx="150" cy="124" r="54.2" fill="none" stroke="#fff" stroke-opacity=".2"/><circle cx="150" cy="124" r="44" fill="none" stroke="#E6CF9F" stroke-opacity=".8" stroke-width="1.5"/><g transform="translate(100 74)">${segRing(50,49.2,1.6,24,6,'#8d8176',.55)}</g>
<circle cx="150" cy="124" r="37" fill="#080605"/><circle cx="150" cy="124" r="32" fill="url(#${k}g)"/><circle cx="150" cy="124" r="22" fill="#0b1015" stroke="#8fb0c0" stroke-opacity=".28"/><circle cx="150" cy="124" r="${CZ.p}" fill="#050302"/>
<ellipse cx="137" cy="108" rx="9" ry="5" fill="#fff" fill-opacity=".5" transform="rotate(-38 137 108)"/><circle cx="165" cy="140" r="2.6" fill="#c79bff" fill-opacity=".45"/></svg>`}
/* once the film is developed, a camera and its photos are only for people marked Attended (the database rules say the same) */
const camCame=eid=>isAdmin()||!!IPREV||!!(mine(eid)||{}).attended;
const albOut=A=>!!A.meta&&!A.meta.share&&!isAdmin()&&camOut(A.meta)&&!camCame(A.meta.eventId);
/* your applications changed: an album you're looking at may have just opened to you, or closed */
function albAgain(){const A=S.alb;if(S.view!=='album'||!A||($('.al')&&!albOut(A)))return;if(A.locked)S.alb=null;render(true)}
function camsList(){const adm=isAdmin(),L=adm?{...S.rolls,...S.rollAll}:S.rolls||{},k={open:0,early:1,dark:2,done:3};
 return Object.entries(L).filter(([,r])=>r&&r.on).map(([eid,r])=>({eid,r,st:camState(r)})).filter(x=>x.st!=='done'||camCame(x.eid)).sort((a,b)=>k[a.st]-k[b.st]||(a.st==='early'?camMs(a.r.openAt)-camMs(b.r.openAt):camMs(b.r.devAt)-camMs(a.r.devAt)))}
function camSays(x){if(x.st==='early')return ['Opening soon',''];if(x.st==='dark')return [camTimer(x.r)?'Out '+camShort(x.r.devAt):'In the darkroom',''];if(x.st==='done')return ['Photos are ready','ok'];const n=Math.max(0,x.r.shots-camLocal(x.r).length);return [n?`${n} shot${n===1?'':'s'} left`:'Off to the darkroom','on']}
function camsView(){const top='<h1 class="hero-t" style="margin-top:4px">Your cameras</h1>',W=x=>`<div class="wrap cms" style="padding-top:84px">${x}</div>`;
 if(!S.authReady)return loading();
 if(!S.user)return W(`${top}<p class="sub" style="margin:10px 0 0">Every event hands you a disposable camera. Sign in to pick yours up.</p><div class="cms-0">${camArt('#8E2733')}</div><button class="btn g" onclick="login({v:'cams'})">${I.g}<span>Continue with Google</span></button>`);
 const L=camsList();
 if(!L.length)return !S.myLoaded||!(S.rollTried||(isAdmin()&&S.rollLoaded))?loading():W(`${top}<p class="sub" style="margin:10px 0 0">None yet. You’re handed one at each event you have a seat at.</p><div class="cms-0">${camArt('#8E2733')}</div><button class="btn" onclick="go('home')">See active events</button>`);
 return W(`${top}<p class="sub" style="margin:10px 0 0">Pick one up. No previews, no second takes.</p><div class="cms-g${L.length===1?' one':''}">${L.map((x,i)=>{const [t,c]=camSays(x);return `<button class="cmsc" style="animation-delay:${Math.min(i,7)*.07}s" onclick="camZoom(this,'${esc(x.eid)}')"><span class="cmsc-a">${camArt(x.r.acc,x.r.shots)}</span><b>${esc(x.r.title)}</b>${x.r.date?`<small>${esc(x.r.date)}</small>`:''}<em class="${c}">${esc(t)}</em></button>`}).join('')}</div>`)}
/* where a camera leads: the viewfinder or its countdown, or the album once the film is developed */
function camEnter(eid){const x=camsList().find(y=>y.eid===eid);if(!x)return;
 if((x.st==='done'||x.st==='dark')&&IPREV)return toast('A made-up camera, so there are no photos in it');
 if(x.st==='done'||x.st==='dark')openAlbum(x.r.token);else go('cam',eid)}
/* the camera flies up, you go in through the lens, and the aperture opens on what's inside. Only transform and opacity move */
let czOn=false;
async function camZoom(btn,eid){if(czOn)return;const x=camsList().find(y=>y.eid===eid),svg=btn.querySelector('svg');if(!x)return;
 if(!svg||!svg.animate||((x.st==='done'||x.st==='dark')&&IPREV)||(window.matchMedia&&matchMedia('(prefers-reduced-motion: reduce)').matches))return camEnter(eid);
 czOn=true;let entered=false;const el=document.createElement('div');el.className='cmz';
 try{const b=svg.getBoundingClientRect(),W=innerWidth,H=innerHeight,D=Math.ceil(Math.hypot(W,H)),F=Math.round(Math.min(W,H*.8)*2.5),u=F/CZ.w,s0=b.width/F,s1=D*.56/(CZ.p*u);
  const lx=b.left+b.width*CZ.x/CZ.w,ly=b.top+b.height*CZ.y/CZ.h,cx=W/2,cy=H/2;
  el.innerHTML=`<div class="cmz-bg"></div><div class="cmz-c" style="width:${F}px;left:${-CZ.x*u}px;top:${-CZ.y*u}px;transform-origin:${CZ.x*u}px ${CZ.y*u}px">${camArt(x.r.acc,x.r.shots)}</div><div class="cmz-i">${Array.from({length:8},()=>`<i style="width:${2*D}px;height:${D}px;margin-left:${-D}px"></i>`).join('')}</div>`;
  /* the zoom is sampled so it grows by the same factor each instant, which is what moving into something looks like */
  const ez=t=>t<.5?2*t*t:1-Math.pow(-2*t+2,2)/2,N=40,K=[];
  for(let i=0;i<=N;i++){const t=i/N,p=Math.min(1,t/.55),m=1-Math.pow(1-p,3),s=s0*Math.pow(s1/s0,ez(t));K.push({transform:`translate(${(lx+(cx-lx)*m).toFixed(2)}px,${(ly+(cy-ly)*m).toFixed(2)}px) rotate(${(-5*Math.sin(Math.PI*Math.min(1,t/.7))).toFixed(2)}deg) scale(${s.toFixed(5)})`})}
  const c=el.querySelector('.cmz-c');c.style.transform=K[0].transform;document.body.appendChild(el);btn.classList.add('up');try{navigator.vibrate&&navigator.vibrate(10)}catch(_){}
  el.querySelector('.cmz-bg').animate([{opacity:0},{opacity:1}],{duration:620,easing:'ease-out',fill:'both'});
  await envWait(c.animate(K,{duration:1350,fill:'both'}).finished,2200);if(!el.isConnected)return;
  /* inside the lens: closed aperture, while the page behind gets ready */
  const iris=el.querySelector('.cmz-i'),L=[...iris.children],at=(k,d)=>`rotate(${k*45}deg) translateY(${d}px)`;L.forEach((n,k)=>{n.style.transform=at(k,0)});iris.style.visibility='visible';c.remove();el.querySelector('.cmz-bg').remove();
  entered=true;camEnter(eid);
  const t0=Date.now();await new Promise(r=>setTimeout(r,160));while(S.view==='cam'&&x.st==='open'&&!CAM.stream&&!CAM.manual&&Date.now()-t0<900)await new Promise(r=>setTimeout(r,60));
  if(!el.isConnected)return;
  iris.animate([{transform:'rotate(0deg)'},{transform:'rotate(38deg)'}],{duration:950,easing:'cubic-bezier(.5,0,.2,1)',fill:'both'});
  await envWait(Promise.all(L.map((n,k)=>n.animate([{transform:at(k,0)},{transform:at(k,D*.56)}],{duration:950,easing:'cubic-bezier(.55,0,.25,1)',fill:'both'}).finished)),1600)}
 catch(err){console.error('camera zoom',err)}
 finally{const gone=!el.isConnected&&!entered;el.remove();btn.classList.remove('up');czOn=false;if(!entered&&!gone)camEnter(eid)}}
window.addEventListener('popstate',()=>document.querySelectorAll('.cmz').forEach(n=>n.remove()));
function camDemo(){const n=Date.now(),R=(title,date,acc,a,d)=>({title,date,acc,on:true,share:false,shots:10,token:'preview'+acc.slice(1),openAt:new Date(n+a*36e5),devAt:new Date(n+d*36e5)});
 S.rolls={c1:R('Carols & Classics','26 December','#1f4d3a',-2,14),c2:{...R('First Light Supper','9 January','#1f4d5a',300,320),step:'out'},c3:R('Graze & Bluff','31 October','#8E2733',-1300,-1280),c4:R('Pace & Pour','28 November','#9a5a1c',-640,-620)};S.rollTried=true}

/* ---------- the camera, run by the admin's buttons ---------- */
/* step: out (handed out, still locked) > open > dark (closed, photos hidden) > done (revealed). Cameras saved before the buttons have no step and still follow their times.
   openAt and devAt are kept in line because the database rules go by them: far off until the button is pressed, then the server's own time. */
const camOut=r=>r.step==='done'||(camMs(r.devAt)>0&&Date.now()>=camMs(r.devAt));
/* a reveal time the admin has set (the far-off date means there isn't one) */
const camTimer=r=>!!r&&r.step!=='done'&&camMs(r.devAt)>0&&camMs(r.devAt)<CAM_FAR().getTime()-864e5;
/* when the event starts, from its own Date and Time: what a handed-out camera counts down to */
function camSoon(eid,r){if(!r.step)return camMs(r.openAt);const e=S.pubEvents.find(x=>x.id===eid),d=e&&evDay(e),m=String((e&&e.time)||'').match(/(\d{1,2})(?:[:.](\d{2}))?\s*([AP])\.?M/i);
 return d&&m?new Date(d.getFullYear(),d.getMonth(),d.getDate(),(+m[1]%12)+(/p/i.test(m[3])?12:0),+(m[2]||0)).getTime():0}
function camEarly(eid,r){const t=camSoon(eid,r),on=t>Date.now();
 return `<h1>Opening soon</h1><p>${r.shots} shots, no previews, no second takes. ${on?`Your camera opens ${esc(camWhen(new Date(t)))}.`:'Your camera opens at the event.'}</p>${t?`<div class="cm-t" data-soon="1" data-until="${t}"></div>`:''}`}
const camDue=x=>{const r=Object.values({...S.rollAll,...S.rolls}).find(r=>r&&r.token===x.token);return r?camMs(r.devAt)||x.dev:x.dev};
const camHanded=()=>isAdmin()?{...S.rolls,...Object.fromEntries(Object.entries(S.rollAll||{}).filter(([,r])=>r.step))}:S.rolls||{};
const camChip=id=>({early:' · handed out',open:' · open',dark:' · closed',done:' · revealed'})[camState((S.rollAll||{})[id])]||'';
const CAM_STEPS=[['out','Hand it out'],['open','Open camera for everyone'],['dark','Close camera'],['done','Reveal']],CAM_FAR=()=>new Date(2099,0,1);
const camAt=r=>({early:0,open:1,dark:2,done:3})[camState(r)]??-1;
const camShort=t=>toDate(t).toLocaleString('en-IN',{weekday:'short',day:'numeric',month:'short',hour:'numeric',minute:'2-digit'});
function camEdit(id){S.camT=null;go('ecam',id)}
function camNow(r){const k=camAt(r);if(k<0)return 'Not handed out yet.';if(!r.step&&k<2)return k?`Open now. It was set to reveal by itself ${camWhen(r.devAt)}. Press a button to take over.`:`It was set to open by itself ${camWhen(r.openAt)}. Press a button to take over.`;
 return ['On every guest’s home screen, counting down to the event. It stays locked until you open it.','Open. Guests can shoot.',camTimer(r)?`Closed. The photos come out ${camWhen(r.devAt)}.`:'Closed. The photos are in the darkroom.','Revealed. Guests who came can see the photos.'][k]}
function camAdminView(){if(!S.adminLoaded||!S.rollLoaded)return loading();const e=S.adminEvents.find(x=>x.id===S.id);if(!e){setTimeout(()=>go('admin'),0);return loading()}
 const r=(S.rollAll||{})[e.id],k=camAt(r),B=S.camBusy;
 return `<div class="wrap" style="padding-top:84px"><button class="chip" style="color:var(--ox)" onclick="go('admin')">← Back</button><div class="eyebrow" style="margin-top:14px">Disposable camera</div><h1 class="hero-t">${esc(e.title||'')}</h1><p class="sub" style="margin:10px 0 24px" aria-live="polite">${esc(B?'Saving…':camNow(r))}</p>
 <div class="cbt">${CAM_STEPS.map(([s,t],i)=>`<button class="btn${i===k&&r.step?'':' ghost'}" data-s="${s}" aria-pressed="${i===k&&!!r.step}" ${B||(i>1&&k<1)?'disabled':''} onclick="camPress('${esc(e.id)}','${s}')">${t}</button>`).join('')}
 <button class="btn ghost" data-s="view" ${r?'':'disabled'} onclick="camPeek('${esc(e.id)}')">View (admin)</button></div>${r&&r.step&&k<3?camTimerBox(e,r):''}</div>`}
/* optional: a time for the photos to come out of the darkroom by themselves. Guests see it counting down */
function camTimerBox(e,r){const on=camTimer(r),p=x=>String(x).padStart(2,'0'),f=d=>`${d.getFullYear()}-${p(d.getMonth()+1)}-${p(d.getDate())}T${p(d.getHours())}:${p(d.getMinutes())}`;
 if(!S.camT){const day=evDay(e),n=new Date(),d=on?toDate(r.devAt):day&&day.getTime()+864e5+36e6>n?new Date(day.getFullYear(),day.getMonth(),day.getDate()+1,10):new Date(n.getFullYear(),n.getMonth(),n.getDate()+1,10);S.camT=f(d)}
 return `<div class="box" style="margin-top:26px"><h3>Reveal timer</h3><small>${on?`The photos come out by themselves ${esc(camWhen(r.devAt))}. Guests see the countdown in the darkroom.`:'Pick when the photos come out of the darkroom. Guests see a countdown, and the album opens by itself.'}</small>
 <input class="note-in" id="camt" aria-label="Reveal date and time" style="margin-top:12px" type="datetime-local" value="${esc(S.camT)}" oninput="S.camT=this.value"><div class="btns"><button class="chip fill" ${S.camBusy?'disabled':''} onclick="camTime('${esc(e.id)}')">${on?'Change time':'Start timer'}</button>${on?`<button class="chip" ${S.camBusy?'disabled':''} onclick="camTime('${esc(e.id)}',1)">Remove timer</button>`:''}</div></div>`}
async function camTime(id,off){const r=(S.rollAll||{})[id],d=new Date(S.camT||'');if(!r||S.camBusy)return;if(!off&&(isNaN(d)||d<=Date.now()))return toast('Pick a time that’s still to come');
 S.camBusy=true;render(true);let slow=0;
 try{await Promise.race([db.collection('albums').doc(r.token).update({devAt:firebase.firestore.Timestamp.fromDate(off?CAM_FAR():d),updatedAt:TS()}),new Promise(k=>setTimeout(()=>{slow=1;k()},12000))]);toast(slow?'Slow connection. Keep this page open until it goes through':off?'Timer removed':'Timer set');if(off)S.camT=null}
 catch(err){console.error(err);toast(rulesMsg(err))}
 finally{S.camBusy=false;if(S.view==='ecam')render(true)}}
function camPeek(id){const r=(S.rollAll||{})[id];if(!r)return;S.peekT=r.token;openAlbum(r.token)}
/* going forward is one tap. Revealing, or taking something back from guests, asks first */
function camPress(id,s){const r=(S.rollAll||{})[id],k=camAt(r),i=CAM_STEPS.findIndex(x=>x[0]===s);if(S.camBusy||(i===k&&r.step))return;
 const go_=()=>{closeSheet();camSet(id,s)};
 if(s==='done')return ask('Reveal the photos?','Everyone you’ve marked Attended will see the whole album straight away.','Reveal',go_);
 if(i<k)return ask(k===3?'Hide the photos again?':s==='out'?'Lock the camera again?':'Open the camera again?',k===3?'Guests won’t be able to see the album until you press Reveal again.':s==='out'?'Guests keep the camera, but can’t shoot until you open it.':'Guests with shots left can carry on shooting.','Yes',go_);
 camSet(id,s)}
async function camSet(id,s){const e=S.adminEvents.find(x=>x.id===id);if(!e||S.camBusy)return;const r=(S.rollAll||{})[id],T=firebase.firestore.Timestamp,far=T.fromDate(CAM_FAR()),tok=r?r.token:camToken(),w=db.batch(),was=r&&toDate(r.openAt),past=was&&was.getTime()<=Date.now();
 w.set(db.collection('albums').doc(tok),{eventId:id,title:stampName(e)||e.title||'Inner Circle',date:e.date||e.short||'',acc:e.acc||'#8E2733',on:true,shots:(r&&r.shots)||CAM_SHOTS,share:!!(r&&r.share),step:s,openAt:s==='out'?far:past?r.openAt:TS(),devAt:s==='done'?TS():r&&r.step&&camTimer(r)&&!camOut(r)?r.devAt:far,updatedAt:TS()});
 w.set(db.collection('rolls').doc(id),{token:tok});const show=()=>{if(S.view==='ecam')render(true)};S.camBusy=true;show();let slow=0;
 try{await Promise.race([w.commit(),new Promise(k=>setTimeout(()=>{slow=1;k()},12000))]);toast(slow?'Slow connection. Keep this page open until it goes through':{out:'Handed out',open:'The camera is open',dark:'The camera is closed',done:'The photos are out'}[s])}
 catch(err){console.error(err);toast(rulesMsg(err))}
 finally{S.camBusy=false;show()}}
/* the moment a camera is handed out: it lands on the guest's screen once */
const giftGot=new Set();
function camGift(){if(IPREV&&IPREV!=='camera')return false;const L=camHanded(),k=r=>'ic_gift_'+r.token+S.user.uid,got=r=>{if(giftGot.has(k(r)))return true;try{return !IPREV&&!!localStorage.getItem(k(r))}catch(_){return false}};
 const x=Object.entries(L).find(([,r])=>(r.step==='out'||r.step==='open')&&!got(r));if(!x)return false;const [eid,r]=x,open=r.step==='open';
 giftGot.add(k(r));if(!IPREV)try{localStorage.setItem(k(r),'1')}catch(_){}
 S.fx={env:1};const el=document.createElement('div');el.className='cgf';el.setAttribute('role','dialog');el.setAttribute('aria-modal','true');el.setAttribute('aria-label','Your camera');el.style.cssText=evTheme(r.acc);
 el.innerHTML=`<div class="cgf-c">${camArt(r.acc,r.shots)}</div><small>${esc(r.title)}</small><h1>This one’s yours</h1><p>${r.shots} shots. No previews, no second takes. ${open?'It’s open now.':'It opens at the event.'}</p><button class="lbtn">${open?'Start shooting':'Keep it'}</button>`;
 let shut=false;const end=to=>{if(shut)return;shut=true;el.classList.add('bye');setTimeout(()=>el.remove(),380);S.fx=null;if(to)go('cam',eid);else{refresh();schedStamps(900)}};
 el.querySelector('button').onclick=()=>end(open);el.addEventListener('click',ev=>{if(ev.target===el)end()});window.addEventListener('popstate',()=>end(),{once:true});document.body.appendChild(el);el.querySelector('button').focus({preventScroll:true});return true}

/* ---------- invitation-only evenings and early access ---------- */
const iiFree=e=>isInner()||isAdmin()||!!mine(e.id);
const iiLocked=e=>!!(e&&e.inner)&&!iiFree(e);
const iiEarly=e=>(Number(e&&e.earlyUntil)||0)>Date.now();
const iiWait=e=>iiEarly(e)&&!iiFree(e);
const iiShut=e=>iiLocked(e)||iiWait(e);
const iiWhen=(ms,short)=>new Date(ms).toLocaleString('en-IN',short?{day:'numeric',month:'short'}:{weekday:'short',day:'numeric',month:'short',hour:'numeric',minute:'2-digit'});
const iiCls=e=>e.inner||(iiEarly(e)&&isInner())?' iig':'';
function iiPill(e){const f=FREE()?' · Free':'';return iiWait(e)?`<span class="pill soon">Opens ${esc(iiWhen(e.earlyUntil,1))}</span>`:e.inner?`<span class="pill iipl">You’re invited${f}</span>`:iiEarly(e)&&isInner()?`<span class="pill iipl">Early access${f}</span>`:''}
function iiDock(e){if(iiWait(e))return `<button class="btn" disabled>Opens ${esc(iiWhen(e.earlyUntil))}</button><div class="nexttime">${CLUB} members are choosing their seats first.</div>`;
 if(e.inner)return `<button class="btn" onclick="applyClick()">Accept your invitation</button>`;
 if(iiEarly(e)&&isInner())return `<button class="btn" onclick="applyClick()">Apply before everyone else</button>`;return ''}
/* one crowned card on Events stands for every invitation-only evening; what is behind it depends on who opens it */
const iiKept=()=>EVS().filter(e=>e.inner&&!isPast(e));
const iiDoor=i=>`<div class="card iiz" role="link" tabindex="0" style="animation-delay:${i*.12}s" onclick="go('door')" onkeydown="if(event.key==='Enter'||event.key===' '){event.preventDefault();go('door')}"><div class="iiz-e">${iiEmblem()}</div><div class="iiz-t"><small>${CLUB.toUpperCase()}</small><h3>By invitation only</h3><p>An evening kept for a smaller table.</p></div></div>`;
function doorView(){if(!S.loaded||!S.authReady||(S.user&&!S.myLoaded))return loading();const L=iiKept().filter(iiFree);
 if(!L.length&&!isInner()&&!isAdmin())return iiSealedPage();
 return `<div class="iizp iidr"><div class="iiz-e">${iiEmblem()}</div><small>${CLUB.toUpperCase()}</small><h1>By invitation only</h1><p>${L.length?(L.length===1?'One evening is':`${WORD[L.length]||L.length} evenings are`)+' being kept for you.':'Nothing behind this door just yet. The next one will be waiting here.'}</p><div class="iidr-l">${L.map(evCard).join('')}</div>${L.length?'':`<button class="lbtn ghost" onclick="go('home')">See active events</button>`}</div>`}
function iiSealedPage(){const n=S.user?Math.min(INNER_N,loy().att.length):0,left=INNER_N-n;return `<div class="iizp"><div class="iiz-e">${iiEmblem()}</div><small>${CLUB.toUpperCase()}</small><h1>By invitation only</h1><p>This evening is kept for guests who have been to six. ${S.user?(n?`You have ${n} stamp${n===1?'':'s'}. ${WORD[left]} more and this door opens.`:'Your first stamp starts the count.'):'If that is you, sign in.'}</p>
 <div class="sfx-prog">${Array.from({length:INNER_N},(_,i)=>`<i class="${i<n?'on':''}"></i>`).join('')}</div>${S.user||!S.authReady?'':`<button class="lbtn" onclick="login({v:S.view,id:S.id})">Sign in</button>`}<button class="lbtn ghost" onclick="go('home')">See active events</button></div>`}
/* an early window that closes while the page is open updates by itself */
let iiKey='';setInterval(()=>{const k=EVS().filter(iiEarly).map(e=>e.id).join();if(k!==iiKey){iiKey=k;refresh()}},30000);

/* ---------- admin: event options, member badge ---------- */
const iiLocal=ms=>{if(!ms)return '';const d=new Date(ms);return new Date(ms-d.getTimezoneOffset()*6e4).toISOString().slice(0,16)};
const iiEditor=d=>`<label class="lab">${CLUB}</label><div class="fld soonfld"><label><input type="checkbox" ${d.inner?'checked':''} onchange="D().inner=this.checked"> <span><b>Invitation only</b><small>Only guests with six stamps can open it and apply. It waits behind the “By invitation only” card on Events. Everyone else finds that door sealed, with no name, date or poster.</small></span></label></div>
 <label class="lab">Early access until (optional)</label><input class="note-in" type="datetime-local" value="${iiLocal(Number(d.earlyUntil)||0)}" oninput="D().earlyUntil=this.value?new Date(this.value).getTime():0"><p style="font-size:12px;opacity:.65;margin-top:6px">Members can apply straight away. Everyone else can look, and apply from this time.</p>`;
const iiTags=e=>(e.inner?'<span class="st off">Invitation only</span>':'')+(iiEarly(e)?`<span class="st off">Members first until ${esc(iiWhen(e.earlyUntil,1))}</span>`:'');
const iiCount=uid=>S.allApps.filter(x=>x.uid===uid&&x.attended&&!isFreeApp(x)).length+ownStamps(uid).length;
const iiMark=uid=>iiCount(uid)>=INNER_N?iiCrownI()+' ':'';

/* ---------- admin: your own stamps, without applying ---------- */
function iiAdmin(){const own=ownDoc(S.user.uid).list||[],n=loy().att.length;
 const row=(k,t,s)=>`<button class="olde" aria-expanded="${!!S[k]}" onclick="S.${k}=!S.${k};render(true)"><span><b>${t}</b><small>${s}</small></span><i aria-hidden="true">›</i></button>`;
 return row('ownOpen','My stamps',`${n} on your card · add them without applying`)+(S.ownOpen?`<div class="box">${S.metaOk||IPREV?`<small>These go on your own Circle Card only. No application is made, and event numbers don’t change.</small>
 <select class="note-in" id="ownev" style="margin-top:12px">${S.adminEvents.map(e=>`<option value="${esc(e.id)}">${esc(e.title)}</option>`).join('')}</select>
 <div class="btns"><button class="chip" onclick="ownAdd(1)">Add stamp</button>${n<INNER_N?`<button class="chip" onclick="ownAdd(${INNER_N-n})">Fill to six</button>`:''}<button class="chip" onclick="go('acct')">View my card</button>${own.length?`<button class="chip red" onclick="ownSet([])">Remove all ${own.length}</button>`:''}</div>
 ${own.map(x=>`<div class="ownr"><span>${esc(x.t)}</span><button class="chip red" onclick="ownSet((ownDoc(S.user.uid).list||[]).filter(y=>y.id!=='${esc(x.id)}'))">Remove</button></div>`).join('')}`:'<small>Loading…</small>'}</div>`:'')+
 row('aniOpen','Animations','Play any of them, or all in a row')+(S.aniOpen?`<div class="box"><div class="btns" style="margin-top:0"><button class="chip fill" onclick="aniRun(ANIS.map((_,i)=>i))">Play all</button>${ANIS.map((a,i)=>`<button class="chip" onclick="aniRun([${i}])">${a[0]}</button>`).join('')}</div><small style="display:block;margin-top:12px">Nothing is saved. Finish or close one to move to the next.</small></div>`:'')}
function ownAdd(k){const s=$('#ownev'),E=S.adminEvents,at=E.findIndex(e=>e.id===(s&&s.value));if(at<0)return toast('Add an event first');const t=Date.now();
 ownSet([...(ownDoc(S.user.uid).list||[]),...Array.from({length:k},(_,i)=>{const e=E[(at+i)%E.length];return {id:'own-'+(t+i).toString(36),ev:e.id,t:stampName(e),d:stampDate(e),acc:e.acc||'#8E2733',at:t+i}})])}
function ownSet(list){const u=S.user.uid,k='stamps_'+u,was=S.meta[k],doc=list.length?{list,claims:ownDoc(u).claims||0}:{list:[],claims:0},add=list.length>((was&&was.list)||[]).length;
 S.meta={...S.meta,[k]:{...doc,id:k}};if(loy().att.length<INNER_N&&seenSet().has(INNER_SEEN))unseeInner();render(true);
 db.collection('appAdmin').doc(k).set(doc).then(()=>toast(add?'Added. Leave the admin panel to watch it land':'Removed')).catch(err=>{console.error(err);S.meta={...S.meta,[k]:was};render(true);toast(rulesMsg(err))})}

/* ---------- admin: play the animations ---------- */
const iiSix=()=>{const E=S.adminEvents.length?S.adminEvents:[STARTER];return Array.from({length:6},(_,i)=>{const e=E[i%E.length];return {id:'demo'+i,eventId:e.id,attended:true,stamp:{t:stampName(e),d:stampDate(e),acc:e.acc}}})};
const aniGone=s=>new Promise(r=>{const t=setInterval(()=>{if(!document.querySelector(s)){clearInterval(t);r()}},150)});
function aniIntro(ii){const o=$('#intro');if(o)o.remove();window.scrollTo(0,0);document.body.insertAdjacentHTML('afterbegin',INTRO_HTML);const i=$('#intro');if(ii)i.classList.add('ii');document.documentElement.classList.toggle('inner',!!ii);
 iiIntro();i.addEventListener('click',endIntro);startIntro();return aniGone('#intro')}
function aniStamp(i){S.fxAt=i;S.fx={q:[]};stampFx(iiSix()[i],0,null,false);S.fxAt=null;return aniGone('.sfx')}
const ANIS=[['Opening',()=>aniIntro(0)],['Members’ opening',()=>aniIntro(1)],['New stamp',()=>aniStamp(0)],['Sixth stamp',()=>aniStamp(5)],
 [CLUB+' welcome',()=>{S.fx={inner:1};innerFx(true,iiSix());return aniGone('.iix')}],['Free evening claimed',()=>{claimSheet();return aniGone('#ov .sheet')}],
 ['Envelope',()=>{const e=S.adminEvents[0]||STARTER,v={...envDefaults(e),...((S.invAll||{})[e.id]||{})};S.fx={env:1};return new Promise(r=>envOpen({v,e,name:S.user.name||'Guest',replay:true,onClose:()=>{S.fx=null;r()}}).catch(x=>{envFail(x);r()}))}],
 ['Printed ticket',()=>{const e=S.adminEvents[0]||STARTER;S.lastApp={name:S.user.name||'Guest',tier:tiersOf(e)[0]||null,ticketNo:123456};go('done',e.id);return aniGone('.done')}]];
async function aniRun(L){if(S.ani||S.fx)return;S.ani=1;if(L.length>1){const b=document.createElement('button');b.className='ani-stop';b.textContent='Stop after this';b.onclick=()=>{S.ani=2;b.remove()};document.body.appendChild(b)}
 for(const i of L){if(S.ani===2)break;try{await ANIS[i][1]()}catch(err){console.error('animation',err);S.fx=null;document.querySelectorAll('.sfx,.iix').forEach(n=>n.remove())}
  if(S.view!=='admin')go('admin');await new Promise(r=>setTimeout(r,250))}
 S.ani=0;const b=$('.ani-stop');if(b)b.remove();syncInner()}

/* ---------- ?inner=… : made-up guest, nothing is saved ---------- */
const iiDemoEv=()=>IPREV?[{...STARTER,id:'demo-invite',tag:'By invitation',title:'The Thirteenth Chair',head:'The Thirteenth Chair',sub:'One table. Twelve guests. One seat kept back.',date:'Date shared with guests',short:'Date with your invitation',poster:'',acc:'#6b4a1e',inner:true,order:-2},
  {...STARTER,id:'demo-invite2',tag:'By invitation',title:'After the Last Course',head:'After the Last Course',sub:'The part of the night nobody posts about.',date:'Date shared with guests',short:'Date with your invitation',poster:'',acc:'#4a2030',inner:true,order:-2},
 {...STARTER,id:'demo-early',tag:'Early access',title:'First Light Supper',head:'First Light Supper',sub:'Dinner that ends at dawn.',date:'Date to be announced',short:'Soon',poster:'',acc:'#1f4d5a',earlyUntil:Date.now()+3*864e5,order:-1}]:[];
function innerDemo(){const T=[['Graze & Bluff','31 OCT 2026','#8E2733'],['Supper & Vinyl','7 NOV 2026','#1f4d5a'],['The Blind Pour','14 NOV 2026','#4b2a63'],['Garden Party','28 NOV 2026','#2f5a34'],['Monsoon Table','5 DEC 2026','#28486e'],['Candlelight','19 DEC 2026','#9a5a1c']];
 S.user={uid:'preview',email:'',name:'Aarav Khanna',photo:'',verified:false};S.myApps=T.slice(0,IPREV==='guest'||IPREV==='envelope'||IPREV==='camera'?2:6).map(([t,d,acc],i)=>({id:'pv'+i,eventId:'pv'+i,eventTitle:t,status:'approved',attended:true,attendedAt:new Date(2026,9,31+i*8),createdAt:new Date(2026,9,20+i*8),stamp:{t,d,acc}}));
 S.profile={phone:'+91 98765 43210',stampsSeen:[...S.myApps.map(a=>a.id),...(IPREV==='opening'?[INNER_SEEN]:[])]};S.authReady=S.profileReady=S.myLoaded=true;
 if(IPREV==='camera'||IPREV==='opening')camDemo();
 if(IPREV==='envelope'){const e=S.pubEvents.find(x=>x.id==='demo-early')||iiDemoEv().find(x=>x.id==='demo-early');S.myApps.push({id:'pe',eventId:'demo-early',eventTitle:e.title,name:'Aarav Khanna',status:'approved',createdAt:new Date()});S.inv={'demo-early':{...envDefaults(e),on:true}}}
 if(IPREV==='opening'){const more=[['Rooftop Jazz','9 JAN 2027','#7a4a1a'],['Salt & Smoke','23 JAN 2027','#3a4a52'],['The Long Lunch','6 FEB 2027','#7c1b3a'],['Paper Lanterns','20 FEB 2027','#8a3a1c'],['Chess & Chai','6 MAR 2027','#3f3a6e'],['Spring Table','20 MAR 2027','#41602c']].map(([t,d,acc],i)=>({id:'pw'+i,eventId:'pw'+i,eventTitle:t,status:'approved',attended:true,attendedAt:new Date(2027,0,9+i*14),createdAt:new Date(2027,0,2+i*14),stamp:{t,d,acc}}));
  const fr=(i,t,m)=>({id:'pf'+i,eventId:'pf'+i,eventTitle:t,status:'approved',attended:true,tier:{n:'Free evening',p:'₹0',free:true},createdAt:new Date(2027,m,1)});more.length=4;S.myApps.push(...more,fr(0,'Winter Solstice',0));S.profile.stampsSeen.push(...more.map(a=>a.id));S.profile.freeClaims=1}
 setTimeout(()=>{document.body.insertAdjacentHTML('beforeend','<div class="preview-pill">Preview · made-up guest, nothing is saved</div>');render(true);schedStamps()},0)}

/* ---------- the cameras: swipe the viewfinder, see it live, shoot it ---------- */
/* Each one is a different kind of camera, not a tint. The viewfinder and the finished photo both go through filmDev, so they match.
   r,g,b: film curves (black, white, gamma, contrast) · sat: colour kept · grain · cn: colour noise · soft: lens softness · edge: corner fall-off
   glow: colour and strength round the lights · leak: chance of a light leak · dust · tape / frame: what makes that camera itself */
const camType=(n,r,g,b,x)=>({n,r:filmCurve(...r),g:filmCurve(...g),b:filmCurve(...b),sat:[.9,.86,.84],tint:[1,1,1],grain:.7,cn:0,soft:.42,edge:1,glow:[255,104,44],gl:1,leak:0,dust:0,stamp:1,...x});
const FILMS=[
 camType('Disposable',[17,255,.93,.6],[20,247,.98,.52],[23,220,1.1,.46],{leak:.34}),
 camType('Noir',[8,250,1.08,1],[8,248,1.08,1],[10,244,1.08,1],{sat:[0,0,0],grain:2.7,edge:1.25,glow:[190,184,176],dust:.5}),
 camType('Seventies',[52,246,.88,.15],[42,228,.96,.15],[34,178,1.06,.1],{sat:[.72,.7,.66],tint:[1.04,1,.92],grain:.85,glow:[255,140,70],leak:.6,dust:1}),
 camType('Instant',[40,250,.86,.35],[42,246,.9,.35],[44,232,.96,.3],{sat:[.86,.86,.84],grain:.5,soft:.62,edge:.8,frame:1,stamp:0}),
 camType('Camcorder',[24,238,.94,.3],[24,240,.94,.3],[28,236,.96,.3],{sat:[.82,.84,.86],grain:.7,cn:.7,soft:0,edge:.35,gl:.5,glow:[255,220,200],tape:1,stamp:0}),
 camType('Digicam',[2,255,.88,.8],[4,255,.88,.8],[8,255,.88,.75],{sat:[1.04,1.04,1.04],grain:.5,cn:.6,soft:0,edge:.4,gl:.6,glow:[255,240,225],stamp:2})];
const styAt=i=>FILMS[(i%FILMS.length+FILMS.length)%FILMS.length];
CAM.sty=(()=>{try{return Math.max(0,FILMS.findIndex(f=>f.n===localStorage.getItem('ic_film')))}catch(_){return 0}})();
/* working canvases, kept and reused because the viewfinder needs them many times a second */
const filmPad={};function filmTmp(k,w,h){const c=filmPad[k]||(filmPad[k]=document.createElement('canvas'));w=Math.max(1,w|0);h=Math.max(1,h|0);if(c.width!==w||c.height!==h){c.width=w;c.height=h}const x=c.getContext('2d',{willReadFrequently:true});x.setTransform(1,0,0,1,0,0);x.globalAlpha=1;x.globalCompositeOperation='source-over';x.imageSmoothingEnabled=true;return [c,x]}
const GN=256,filmNoise=(()=>{const t=new Float32Array(GN*GN);for(let i=0;i<t.length;i++)t[i]=(Math.random()+Math.random()+Math.random()-1.5)*30;return t})();
/* o: {at, flash, seed, live, cap} */
function filmDev(c,F,o){const w=c.width,h=c.height,x=c.getContext('2d',{willReadFrequently:true});let sd=(o.seed||1)>>>0;const rnd=o.live?Math.random:()=>{sd=(sd*1664525+1013904223)>>>0;return sd/4294967296};
 if(F.frame&&!o.in)return filmFrame(c,x,w,h,F,o);
 if(F.tape){const [s,y]=filmTmp('tp',Math.min(w,300),Math.min(w,300)*h/w);y.drawImage(c,0,0,s.width,s.height);x.drawImage(s,0,0,w,h)}
 /* plastic lens, then a glow around bright lights */
 const [s1,y1]=filmTmp('s1',w/2.6,h/2.6);y1.imageSmoothingQuality='high';y1.drawImage(c,0,0,s1.width,s1.height);if(F.soft){x.imageSmoothingQuality='high';x.globalAlpha=F.soft;x.drawImage(s1,0,0,w,h);x.globalAlpha=1}
 const [g,y2]=filmTmp('g',w/9,h/9);y2.drawImage(s1,0,0,g.width,g.height);const gd=y2.getImageData(0,0,g.width,g.height),p=gd.data;
 for(let i=0;i<p.length;i+=4){const l=(p[i]*.3+p[i+1]*.59+p[i+2]*.11)/255,k=Math.max(0,(l-.7)/.3);p[i]=F.glow[0]*k;p[i+1]=F.glow[1]*k;p[i+2]=F.glow[2]*k}y2.putImageData(gd,0,0);
 const [g2,y3]=filmTmp('g2',g.width/3,g.height/3);y3.drawImage(g,0,0,g2.width,g2.height);
 x.globalCompositeOperation='screen';x.globalAlpha=.34*F.gl;x.drawImage(g,0,0,w,h);x.globalAlpha=.4*F.gl;x.drawImage(g2,0,0,w,h);x.globalAlpha=1;x.globalCompositeOperation='source-over';
 const im=x.getImageData(0,0,w,h);filmTone(im.data,w,h,F,o,rnd);x.putImageData(im,0,0);
 if(!o.live){if(rnd()<F.leak){const side=rnd()<.5,px=side?0:w,q=x.createRadialGradient(px,h*rnd(),0,px,h*rnd(),w*(.42+rnd()*.3));q.addColorStop(0,'rgba(255,120,40,.62)');q.addColorStop(.45,'rgba(255,60,30,.24)');q.addColorStop(1,'rgba(255,40,20,0)');x.globalCompositeOperation='screen';x.fillStyle=q;x.fillRect(0,0,w,h);x.globalCompositeOperation='source-over'}
  if(F.dust)filmDust(x,w,h,F.dust,rnd)}
 if(F.tape)filmTape(x,w,h,o);
 const d=new Date(o.at||Date.now());if(F.stamp===1)filmDate(x,w,h,d);else if(F.stamp===2){const z=n=>String(n).padStart(2,'0');filmText(x,`${d.getFullYear()}/${z(d.getMonth()+1)}/${z(d.getDate())} ${z(d.getHours())}:${z(d.getMinutes())}`,w*.95,h*.955,w*.042,'#FFC53D','right','rgba(120,40,0,.8)')}}
function filmText(x,t,px,py,s,col,al,sh){x.save();x.font=`700 ${s.toFixed(1)}px ui-monospace,Menlo,"Courier New",monospace`;x.textAlign=al;x.fillStyle=sh;x.fillText(t,px+s*.07,py+s*.07);x.fillStyle=col;x.fillText(t,px,py);x.restore()}
/* colour, grain and corner fall-off. Grain is sized against the photo, so it stays visible on a phone instead of vanishing in a big file */
function filmTone(d,w,h,F,o,rnd){const cell=Math.max(1,w/430),fl=o.flash?1.2:1.03,edge=(o.flash?.72:.46)*F.edge,cx=w/2,cy=h*(o.flash?.47:.5),mr=cx*cx+(h/2)*(h/2),R=F.r,G=F.g,B=F.b,s0=F.sat[0],s1=F.sat[1],s2=F.sat[2],t0=F.tint[0],t1=F.tint[1],t2=F.tint[2],gm=F.grain,cn=F.cn,M=GN-1,T=filmNoise;
 const ox=(rnd()*GN)|0,oy=(rnd()*GN)|0,GX=new Int32Array(w);for(let i=0;i<w;i++)GX[i]=(i/cell)|0;const fine=cell>1.2?.45:0;
 for(let yy=0,i=0;yy<h;yy++){const dy=(yy-cy)*(yy-cy),gy=(yy/cell)|0,row=((gy+oy)&M)*GN,sh=ox+(gy>>8)*37,fr=((yy*7+oy)&M)*GN;
  for(let xx=0;xx<w;xx++,i+=4){const r2=(dy+(xx-cx)*(xx-cx))/mr,v=fl*(1-edge*r2*(.35+.65*r2));
   let a=d[i]*v,b=d[i+1]*v,e=d[i+2]*v;const l=a*.3+b*.59+e*.11;a=(l+(a-l)*s0)*t0;b=(l+(b-l)*s1)*t1;e=(l+(e-l)*s2)*t2;
   const gx=GX[xx]+sh,k=1-Math.abs(l-112)/230,n=(T[row+(gx&M)]*.8+(fine?T[fr+((xx*5+ox)&M)]*fine:0))*k*gm;let n0=n,n1=n*.94,n2=n*.9;
   if(cn){n0+=T[row+((gx+83)&M)]*k*cn*.55;n2+=T[row+((gx+171)&M)]*k*cn*.75}
   d[i]=R[a<0?0:a>255?255:a|0]+n0;d[i+1]=G[b<0?0:b>255?255:b|0]+n1;d[i+2]=B[e<0?0:e>255?255:e|0]+n2}}}
/* camcorder: colours slip sideways, scan lines, a torn line of tape noise and the display */
function filmTape(x,w,h,o){const im=x.getImageData(0,0,w,h),d=im.data,s=new Uint8ClampedArray(d),k=Math.max(1,Math.round(w*.007))*4,ln=Math.max(1.5,h/250),at=o.live?(Date.now()/9%h)|0:(h*.86)|0,band=Math.max(2,h*.012);
 for(let y=0,i=0;y<h;y++){const dark=((y/ln)|0)&1?.86:1.03,near=y>=at&&y<at+band,sl=near?Math.round(w*.03)*4:0;for(let xx=0;xx<w;xx++,i+=4){const a=xx*4+sl;d[i]=s[(a>=k?i+sl-k:i)]*dark;d[i+1]=s[i]*0+s[i+1]*dark;d[i+2]=s[(xx*4+k<w*4?i+k:i)+2]*dark;if(near){const n=filmNoise[(xx*3+y*131)&65535]*1.6+16;d[i]+=n;d[i+1]+=n;d[i+2]+=n}}}
 x.putImageData(im,0,0);const t=new Date(o.at||Date.now()),z=n=>String(n).padStart(2,'0'),f=w*.05,S='rgba(0,0,0,.6)',W='rgba(255,255,255,.93)',m=w*.07;
 filmText(x,'REC',m+f*.95,m+f*.8,f,W,'left',S);if(!o.live||Date.now()%1200<700){x.fillStyle='#FF3B30';x.beginPath();x.arc(m+f*.3,m+f*.45,f*.3,0,7);x.fill()}
 filmText(x,'SP',w-m,m+f*.8,f,W,'right',S);
 filmText(x,`${t.getHours()%12||12}:${z(t.getMinutes())} ${t.getHours()<12?'AM':'PM'}`,m,h-m-f*1.25,f,W,'left',S);filmText(x,`${['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'][t.getMonth()]} ${z(t.getDate())} ${t.getFullYear()}`,m,h-m,f,W,'left',S)}
/* hairs, specks and a scratch or two on old film */
function filmDust(x,w,h,a,rnd){x.save();x.lineCap='round';for(let i=0;i<26*a;i++){x.fillStyle=`rgba(255,248,230,${(.25+rnd()*.45).toFixed(2)})`;x.beginPath();x.arc(w*rnd(),h*rnd(),w*(.0008+rnd()*.0018),0,7);x.fill()}
 for(let i=0;i<4*a;i++){const px=w*rnd(),py=h*rnd(),s=w*.035;x.strokeStyle='rgba(255,248,230,.42)';x.lineWidth=w*.0013;x.beginPath();x.moveTo(px,py);x.quadraticCurveTo(px+s*(rnd()-.5)*2,py+s*(rnd()-.5)*2,px+s*(rnd()-.5)*2,py+s*(rnd()-.5)*2);x.stroke()}
 if(rnd()<.7*a){const px=w*(.1+rnd()*.8);x.strokeStyle='rgba(255,246,225,.2)';x.lineWidth=w*.0014;x.beginPath();x.moveTo(px,0);x.lineTo(px+w*.006,h);x.stroke()}x.restore()}
/* instant: a white card with the picture set into it and the evening written underneath */
function filmFrame(c,x,w,h,F,o){const b=Math.round(w*.06),pw=w-2*b,ph=Math.round(h*.785),[n,y]=filmTmp('in',pw,ph),ar=pw/ph,sw=Math.min(w,h*ar),sh=sw/ar;y.drawImage(c,(w-sw)/2,(h-sh)/2,sw,sh,0,0,pw,ph);filmDev(n,F,{...o,in:1});
 const q=x.createLinearGradient(0,0,w,h);q.addColorStop(0,'#F8F4EA');q.addColorStop(1,'#ECE5D6');x.fillStyle=q;x.fillRect(0,0,w,h);x.drawImage(n,b,b);
 x.save();x.strokeStyle='rgba(40,26,14,.28)';x.lineWidth=Math.max(1,w*.003);x.strokeRect(b,b,pw,ph);const t=String(o.cap||'').trim();if(t){let f=w*.082;x.fillStyle='#3a2a22';x.textAlign='center';x.textBaseline='middle';do{x.font=`500 ${f.toFixed(1)}px Caveat,"Snell Roundhand",cursive`;f*=.94}while(x.measureText(t).width>pw*.94&&f>w*.03);x.fillText(t,w/2,(b+ph+h)/2)}x.restore()}
const styBar=()=>`<canvas id="cmlv" aria-hidden="true"></canvas><div class="cm-sty"><div><b id="cmsn" aria-live="polite">${esc(styAt(CAM.sty).n)}</b><small>Swipe for styles</small></div></div>`;
let styOff=0,styRun=0,styAnim=0,styW=390;   /* styOff: how far the finger has pulled, as a share of the width; negative brings in the next style */
function stySet(i){CAM.sty=(i%FILMS.length+FILMS.length)%FILMS.length;styOff=0;const f=styAt(CAM.sty);try{localStorage.setItem('ic_film',f.n)}catch(_){}
 const n=$('#cmsn');if(n&&n.textContent!==f.n){n.textContent=f.n;styLabel();if(n.animate)n.animate([{opacity:0,transform:'translateY(5px)'},{opacity:1,transform:'none'}],{duration:260,easing:'ease-out'})}
 try{navigator.vibrate&&navigator.vibrate(6)}catch(_){}}
/* let go: the new style slides the rest of the way, or back */
function stySlide(to){cancelAnimationFrame(styAnim);const from=styOff,t0=performance.now(),ms=Math.max(90,260*Math.abs(to-from));
 const step=t=>{const k=Math.min(1,Math.max(0,(t-t0)/ms));styOff=from+(to-from)*(1-Math.pow(1-k,3));if(k<1){styAnim=requestAnimationFrame(step);return}styAnim=0;if(to)stySet(CAM.sty-to);else styOff=0};styAnim=requestAnimationFrame(step)}
/* the label over the picture: 'Swipe for styles' once each time the camera is opened, and just the name for a moment after a swipe */
let styT=0;function styLabel(hint){const d=$('.cm-sty div');if(!d)return;clearTimeout(styT);d.classList.toggle('hint',!!hint);d.classList.add('on');styT=setTimeout(()=>d.classList.remove('on'),hint?3200:1100)}
function styMount(){const vf=$('.cm-vf'),c=$('#cmlv');if(!vf||!c)return;envFontCSS([HANDS[0]]).then(()=>document.fonts&&document.fonts.load('500 24px Caveat')).catch(()=>{});let x0=null,id=0;cancelAnimationFrame(styAnim);styAnim=0;styOff=0;
 vf.addEventListener('pointerdown',e=>{if(e.target.closest('button')||styAnim||x0!==null)return;x0=e.clientX;id=e.pointerId;try{vf.setPointerCapture(id)}catch(_){}});
 vf.addEventListener('pointermove',e=>{if(x0===null||e.pointerId!==id)return;styOff=Math.max(-1,Math.min(1,(e.clientX-x0)/(vf.clientWidth||300)))});
 const up=e=>{if(x0===null||e.pointerId!==id)return;x0=null;stySlide(e.type==='pointerup'&&Math.abs(styOff)>.18?Math.sign(styOff):0)};vf.addEventListener('pointerup',up);vf.addEventListener('pointercancel',up);
 /* the live picture: a small copy of the viewfinder, developed about 24 times a second; it gets smaller if the phone can't keep up */
 const run=++styRun,x=c.getContext('2d');let last=0,slow=0;
 const tick=t=>{if(run!==styRun||!c.isConnected)return;requestAnimationFrame(tick);if(t-last<40)return;const v=$('#cmv'),on=!!(CAM.stream&&v&&v.videoWidth&&v.readyState>=2);vf.classList.toggle('sty',on);if((on||CAM.manual)&&!CAM.hint&&!czOn){CAM.hint=1;styLabel(true)}if(!on||document.visibilityState==='hidden')return;last=t;
  const ar=(vf.clientWidth/vf.clientHeight)||.75,w=styW,h=Math.round(w/ar);if(c.width!==w||c.height!==h){c.width=w;c.height=h}
  const s=performance.now(),vw=v.videoWidth,vh=v.videoHeight,sw=Math.min(vw,vh*ar),sh=sw/ar,me=CAM.facing==='user';
  try{const cap=(camRoll(S.id)||{}).title,one=(k,F)=>{const [n,y]=filmTmp(k,w,h);y.setTransform(me?-1:1,0,0,1,me?w:0,0);y.drawImage(v,(vw-sw)/2,(vh-sh)/2,sw,sh,0,0,w,h);y.setTransform(1,0,0,1,0,0);filmDev(n,F,{live:1,cap,flash:0});return n},o=styOff;
   x.drawImage(one('la',styAt(CAM.sty)),0,0);
   if(o){const n=one('lb',styAt(CAM.sty+(o<0?1:-1))),q=Math.round((o>0?o:1+o)*w);if(o>0&&q>0)x.drawImage(n,0,0,q,h,0,0,q,h);else if(o<0&&q<w)x.drawImage(n,q,0,w-q,h,q,0,w-q,h)}
   if(o){x.fillStyle='rgba(255,244,222,.75)';x.fillRect(Math.round((o>0?o:1+o)*w)-1,0,2,h)}}
  catch(err){console.warn('live film',err);styRun++;vf.classList.remove('sty');return}
  slow=slow*.9+(performance.now()-s)*.1;if(slow>26&&styW>240){styW=Math.round(styW*.8);slow=0}};
 requestAnimationFrame(tick)}
