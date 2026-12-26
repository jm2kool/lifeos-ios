/* PREVIEW ONLY, never on the live site: a made-up guest, made-up events and a made-up album. Nothing is saved anywhere. */
if(!IPREV)location.replace(location.pathname+'?inner=camera'+location.hash);
(function(){
 TELL_ON=RATE_ON=true;
 const real=db,T=ms=>new Date(Date.now()+ms),PIC=(id,w,h)=>`https://picsum.photos/id/${id}/${w}/${h}`;
 const EVD=[{...STARTER,id:'demo-open',tag:'Preview event',title:'Supper & Strings',head:'Supper & Strings',sub:'Long tables, low lights, one guitar.',poster:PIC(1082,750,1000),acc:'#7a4a1a',date:'Saturday, 6 February 2027',short:'Sat 6 Feb 2027',order:-5},
  {...STARTER,id:'demo-soon',tag:'Preview event',title:'Lanterns',head:'Lanterns',poster:PIC(431,750,1000),acc:'#1f4d5a',date:'',short:'',soon:true,order:-6}];
 let base=S.pubEvents;Object.defineProperty(S,'pubEvents',{get:()=>base,set:v=>{base=[...EVD,...v.filter(e=>!e.id.startsWith('demo-'))]}});S.pubEvents=base;
 const ANS=['Aarav Khanna','@aarav.k','28','+91 98765 43210','The overall experience','A friend',"Architect by day, home cook by night. I collect old records and I’m always looking for the next good dinner.","Absolutely, that's the fun part",'Vegetarian'];
 const answers=()=>(S.myApps||[]).forEach(a=>{a.answers=QS.map((q,i)=>({q:q.q,a:ANS[i]}))});answers();
 S.adminEvents=EVD;S.waits=[['Meera S','+91 98450 11111'],['Kabir R','+91 98450 22222'],['Tara N','+91 98450 33333']].map(([name,phone],i)=>({id:'w'+i,eventId:'demo-open',name,phone,at:T(-9e6+i)}));
 camGift=()=>false;
 S.rates=[[5,'The strings between courses were magic. Please do this again.'],[4.5,'Loved the long table. A little more light on the menu would help.'],[4,''],[5,'Met three people I’m already having dinner with next week.'],[3.5,'Food came out slowly at first, but the night made up for it.'],[4.5,'']].map(([stars,text],i)=>({id:'r'+i,eventId:'demo-open',stars,text}));
 rateCheck=()=>false;   /* here it only opens from the menu, or right after the stamp below */
 openWA=()=>toast('On the live site this opens WhatsApp Business');
 /* the album */
 const TOK='previewalbum0001',IDS=[1060,1082,1080,117,145,158,195,250,30,312,326,351,365,39,395,407,429,431,452,453,454,548,628,635],BY=['Aarav','Meera','Kabir','Tara','Isha','Rohan'],hs={},hl=new Set();
 for(let g=0;g<11;g++)hs['g'+g]=IDS.map((_,i)=>i).filter(i=>(i*7+g*5)%11<(i%5===0?6:2)).map(i=>'p'+i);
 const snap=()=>({docs:Object.entries(hs).map(([id,ph])=>({id,data:()=>({ph})}))}),bytes=b=>({toUint8Array:()=>b});
 const mem={};const dev=(i,w,h)=>mem[i+'x'+w]||(mem[i+'x'+w]=(async()=>{const im=new Image();im.crossOrigin='anonymous';im.src=PIC(IDS[i],w,h);await im.decode();const c=document.createElement('canvas');c.width=w;c.height=h;c.getContext('2d').drawImage(im,0,0,w,h);filmDev(c,FILMS[i%9===4?1:i%6===3?2:0],{at:new Date(2026,11,26,20,i*3).getTime(),seed:i+5});const b=await new Promise(r=>c.toBlob(r,'image/jpeg',.86));return new Uint8Array(await b.arrayBuffer())})());
 const page=(from,n)=>({limit:k=>page(from,k),startAfter:d=>page(d.i+1,n),get:async()=>{const L=IDS.map((_,i)=>i).slice(from,from+n),th=await Promise.all(L.map(i=>dev(i,360,480)));const docs=L.map((i,k)=>({i,id:'p'+i,data:()=>({by:BY[i%6],uid:'g'+i%6,n:i+1,at:new Date(2026,11,26,20,i*3).getTime(),w:810,h:1080,th:bytes(th[k])})}));return {docs,size:docs.length}}});
 const sub={photos:{orderBy:()=>page(0,99)},full:{doc:id=>({get:async()=>({exists:true,data:()=>({img:null})})})},
  hearts:{onSnapshot:f=>{hl.add(f);setTimeout(()=>f(snap()),0);return ()=>hl.delete(f)},doc:u=>({set:async()=>{}})}};
 sub.full.doc=id=>({get:async()=>{const b=await dev(+id.slice(1),810,1080);return {exists:true,data:()=>({img:bytes(b)})}}});
 const none={doc:()=>none,where:()=>none,orderBy:()=>none,limit:()=>none,collection:()=>none,get:async()=>({docs:[],exists:false,size:0,data:()=>({})}),set:async()=>{},update:async()=>{},delete:async()=>{},onSnapshot:()=>()=>{}};
 const album={collection:k=>sub[k]||none,onSnapshot:f=>{setTimeout(()=>f({exists:true,metadata:{fromCache:false},data:()=>({eventId:'pv0',title:'Carols & Classics',date:'26 December 2026',acc:'#a5231d',on:true,share:true,step:'done',shots:10,openAt:new Date(2026,0,1),devAt:new Date(2026,0,2)})}),0);return ()=>{}}};
 db={collection:k=>k==='events'?real.collection(k):k==='albums'?{doc:t=>t===TOK?album:none}:none,batch:()=>({delete(){},set(){},commit:async()=>{}}),disableNetwork:async()=>{},enableNetwork:async()=>{}};
 heartTap=function(id,only){const A=S.alb,L=hs[S.user.uid]=hs[S.user.uid]||[],on=L.includes(id);if(on&&only)return heartPop();if(!on)heartPop();hs[S.user.uid]=on?L.filter(x=>x!==id):[...L,id];hl.forEach(f=>f(snap()))};
 const X=window.PV={
  step(){go('home');toast('Tap a poster')},
  draft(){draftDrop('demo-open');S.myApps.forEach(a=>{delete a.answers});go('event','demo-open');toast('Apply, answer two, then go to Events')},
  again(){draftDrop('demo-open');answers();S.tier=null;go('event','demo-open');toast('Tap Apply to join')},
  soon(){go('event','demo-soon')},opened(){EVD[1].soon=false;EVD[1].tiers=STARTER.tiers;S.tell={...S.tell,'demo-soon':{}};S.pubEvents=base;go('home')},
  wait(){tellSheet('demo-open')},album(){openAlbum(TOK)},
  rate(){const a={id:'pvrate',eventId:'demo-open',status:'approved',attended:true,attendedAt:new Date()};S.myApps=[...S.myApps.filter(x=>x.id!==a.id),a];S.fx={q:[]};stampFx(a,0,null,false);const i=setInterval(()=>{if(!S.fx&&!document.querySelector('.sfx')){clearInterval(i);rateOpen(a)}},150)},
  rates(){rateSheet('demo-open')},
  cal(){if(!S.myApps.some(a=>a.id==='pvcal'))S.myApps=[...S.myApps,{id:'pvcal',eventId:'carols-and-classics',eventTitle:'Carols & Classics',status:'approved',createdAt:new Date()}];go('home');toast('You’ve been selected: see the top of this page')}};
 const cc=calCan;calCan=id=>id==='carols-and-classics'?S.myApps.some(a=>a.id==='pvcal'):cc(id);
 const menu=()=>{$('#ov').innerHTML=`<div class="sheet" onclick="if(event.target===this)closeSheet()"><div style="max-height:82vh;overflow:auto"><h2 style="font-size:24px">What’s new to try</h2><div class="rv-l pvm">${[['cal','Add to calendar','You’ve been selected: Events, My seats and the event page'],['rate','How was it?','The stamp lands, then an anonymous rating'],['rates','…and the ratings in Admin','The average, and every comment without a name'],['step','Step inside','Tap a poster and it grows into the evening'],['draft','Pick up where you left off','A half-finished application waits for you'],['again','One-minute reapply','Last time’s answers, already filled in'],['soon','Tell me when it opens','On a coming-soon event'],['opened','…and once it has opened','The note on the Events page'],['wait','…and what you see in Admin','Everyone waiting, with a Message button'],['album','Hearts, and save all photos','Double-tap a photo, or tap the heart']].map(([k,a,b])=>`<button onclick="closeSheet();PV.${k}()"><small>${b}</small><b>${a}</b></button>`).join('')}</div></div></div>`};
 const st=document.createElement('style');st.textContent='.pvm button{color:inherit;border-color:#b26e4b33}.pvm small{opacity:.65}.preview-pill{pointer-events:auto!important;cursor:pointer}';document.head.appendChild(st);
 setTimeout(()=>{const b=document.querySelector('.preview-pill');b.textContent='Preview · tap here for what’s new';b.onclick=menu;answers();render(true);const i=setInterval(()=>{if(!document.querySelector('#intro')){clearInterval(i);if(!location.hash||location.hash==='#/')menu()}},300)},50);
})();
