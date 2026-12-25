/* adds the photobooth and the clean album to the live site's files: node patch.js <public dir> <src dir> */
const fs=require('fs'),P=(process.argv[2]||'public')+'/',D=(process.argv[3]||'src')+'/';
const file=(f,L)=>{let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': expected once: '+a.slice(0,80));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)};
file('assets/camera.js',[
 ['r.step,r.shots,r.title','r.step,r.shots,r.booth,r.title'],
 ['if(!S.user||x.uid!==S.user.uid)break;','if(!S.user||x.uid!==S.user.uid)break;if(x.id===BOOTH.live)continue;   /* a strip still being shot */'],
 ['if(same){const n=camFree(','if(same){const n=(x.n>BOOTH_AT?boothFree:camFree)('],
 ['<p id="cmst"></p></div></div>','<p id="cmst"></p>${boothBtn(r)}</div></div>'],
 ['<li>You won’t see the photo you took. That’s the point.</li>','<li>You won’t see the photo you took. That’s the point.</li>${boothMax(camRoll(S.id))?`<li>Photobooth takes a strip of four, five seconds apart, with no reshoots. You get ${boothMax(camRoll(S.id))}, on top of your shots.</li>`:\'\'}'],
 ['{CAM.ready=false;CAM.used=[]}','{CAM.ready=false;CAM.used=[];BOOTH.used=[]}'],
 ['const full=camLocal(r).length>=r.shots,got','const full=camLocal(r).length>=r.shots&&!boothLeft(r),got'],
 ['&&CAM.used.length<r.shots)camStart()})','&&(CAM.used.length<r.shots||boothLeft(r)))camStart()})'],
 ['on=camLocal(r).concat(was)}','on=camLocal(r).concat(was,boothLocal(r))}'],
 ['...on,...q])];CAM.tok=','...on,...q])];BOOTH.used=[...new Set([...CAM.used.filter(n=>n>BOOTH_AT),...(BOOTH.on&&BOOTH.live?[BOOTH.on.n]:[])])];CAM.used=CAM.used.filter(n=>n<=BOOTH_AT);boothKeep(r);CAM.tok='],
 ['&&CAM.used.length>=r.shots)toAlbum(r.token)','&&CAM.used.length>=r.shots&&!boothLeft(r)&&!BOOTH.on)toAlbum(r.token)'],
 [' if(!left)camDone(r);',' const bl=boothLeft(r);boothCount(r);if(!left&&!bl&&!BOOTH.on)camDone(r);'],
 ["!left?'That’s the whole roll. Off to the darkroom…':p?","!left&&!bl?'That’s the whole roll. Off to the darkroom…':p?"],
 ["'Keep this page open a moment.'}`:''}\nasync function camStart(){const v=$('#cmv'),m=$('#cmmsg');if(!v)return;","'Keep this page open a moment.'}`:left?'':`That’s the whole roll. You still have ${bl} photobooth strip${bl===1?'':'s'}.`}\nasync function camStart(){const v=$('#cmv'),m=$('#cmmsg');if(!v||BOOTH.on)return;"],
 ["b.className='pr-t'+(still?' still':'');b.style.cssText=`--r:${((hashStr(p.id)%7)-3)*.55}deg;--d:","b.className='pr-t'+(still?' still':'')+(p.h>p.w*2?' strip':'');b.style.cssText=`--d:"],
 ["' photographer'","' photographer'"]].filter(([a,b])=>a!==b));
file('assets/inner.js',[
 ["'Off to the darkroom','on']}","boothLeft(x.r)?boothSay(boothLeft(x.r)):'Off to the darkroom','on']}"],
 ['shots:(r&&r.shots)||CAM_SHOTS,share:','shots:(r&&r.shots)||CAM_SHOTS,...(r&&r.booth!=null?{booth:r.booth}:{}),share:'],
 ["${r&&r.step&&k<3?camTimerBox(e,r):''}</div>`}","${r&&r.step&&k<3?camTimerBox(e,r)+boothBox(e,r):''}</div>`}"],
 ['x.font=`500 ${f.toFixed(1)}px Caveat,"Snell Roundhand",cursive`','x.font=`600 ${f.toFixed(1)}px "Cormorant Garamond",Georgia,serif`'],
 ["envFontCSS([HANDS[0]]).then(()=>document.fonts&&document.fonts.load('500 24px Caveat')).catch(()=>{});","document.fonts&&document.fonts.load('600 24px \"Cormorant Garamond\"').catch(()=>{});"]]);
file('assets/story.js',[
 [' x.save();x.translate(W/2,812);x.rotate(-1.6*Math.PI/180);x.translate(-pw/2,-phh/2);',` if(r<.5){const sh=1270,sw=sh*r;x.save();x.translate(W/2,800);x.rotate(-1.6*Math.PI/180);x.shadowColor='rgba(0,0,0,.55)';x.shadowBlur=80;x.shadowOffsetY=36;x.drawImage(ph,-sw/2,-sh/2,sw,sh);x.restore()}   /* a photobooth strip is its own print */
 else{x.save();x.translate(W/2,812);x.rotate(-1.6*Math.PI/180);x.translate(-pw/2,-phh/2);`],
 ["x.fillText('by Laksh Malhotra',pw/2,pad+ih+132*k+(1-k)*30);x.restore();","x.fillText('by Laksh Malhotra',pw/2,pad+ih+132*k+(1-k)*30);x.restore()}"]]);
let h=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','story.js','inner.js'])h=h.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));fs.writeFileSync(P+'index.html',h);
file('index.html',[['</head><body>','\n<link rel="stylesheet" href="assets/booth.css?v=1"></head><body>'],['<script src="assets/inner.js','<script src="assets/booth.js?v=1"></script>\n<script src="assets/inner.js']]);
for(const f of ['booth.js','booth.css'])fs.copyFileSync(D+f,P+'assets/'+f);
