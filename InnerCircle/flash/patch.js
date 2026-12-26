/* ring light and screen flash for the front camera, and a photobooth that turns around: node patch.js <public dir>
   Applied after admin-unlimited. A web page can't raise the phone's brightness, so the light comes from as much white as the screen can hold. */
const fs=require('fs'),P=(process.argv[2]||'public')+'/';
const file=(f,L)=>{let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': expected once: '+a.slice(0,80));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)};
file('assets/camera.js',[
 ["camStop();if(!CAM.manual)camStart()}\nfunction camFlash(){CAM.flash=!CAM.flash;const b=$('#cmfl');b.classList","camStop();camLight();if(!CAM.manual)camStart()}\nfunction camFlash(){CAM.flash=!CAM.flash;camLight()}\n/* flash on + front camera = the ring light: the camera's whole face glows while you frame, then the screen fires */\nconst FLASH_MS=450;   /* long enough for a phone's front camera to settle on the new light */\nfunction camLight(){const c=$('.cm'),b=$('#cmfl');if(!b)return;c.classList.toggle('ring',CAM.flash&&CAM.facing==='user'&&!CAM.manual);b.classList"],
 ['async function camTorch(on){try{const t=CAM.stream&&CAM.stream.getVideoTracks()[0]','async function camTorch(on,s=CAM.stream){try{const t=s&&s.getVideoTracks()[0]'],
 ["{sh.className='cm-sh wh';await new Promise(f=>setTimeout(f,160))}","{sh.className='cm-sh wh';await new Promise(f=>setTimeout(f,FLASH_MS))}"],
 [' styMount();CAM.eid=S.id;',' styMount();camLight();CAM.eid=S.id;'],
 ['function camManual(why){CAM.manual=true;','function camManual(why){CAM.manual=true;camLight();']]);
file('assets/booth.js',[
 ['<button class="bth-x" aria-label="Leave the photobooth">×</button>','<button class="bth-x" aria-label="Leave the photobooth">×</button><button class="bth-r" aria-label="Switch between front and back camera">${CAM_FLIP}</button>'],
 ['<div class="bth-v"><video playsinline muted autoplay></video><canvas></canvas></div>','<div class="bth-l"><div class="bth-v"><video playsinline muted autoplay></video><canvas></canvas></div></div>'],
 ["at:0,frames:[]","at:0,facing:'user',frames:[]"],
 [" const [prev,next]="," el.querySelector('.bth-r').onclick=()=>boothTurn(B);\n const [prev,next]="],
 ["B.stream=s;v.srcObject=s;v.play&&v.play().catch(()=>{});boothLive(B)};","boothShow(B,s);boothLive(B)};"],
 ['const boothReady=B=>',`function boothShow(B,s){B.stream=s;B.v.srcObject=s;B.v.play&&B.v.play().catch(()=>{});B.el.classList.toggle('back',B.facing!=='user')}
/* turn it around at any moment except during a flash; if the other camera won't start, go back to the one that did */
async function boothTurn(B){if(B.turning||B.firing||B.over||!B.stream)return;B.turning=true;const was=B.facing,to=was==='user'?'environment':'user',c=B.el.querySelector('.bth-v canvas');
 B.stream.getTracks().forEach(t=>t.stop());B.stream=null;B.v.srcObject=null;c.style.opacity=0;
 const get=f=>navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:f},width:{ideal:1920},height:{ideal:1440}}});
 try{let s;try{s=await get(to);B.facing=to}catch(err){console.warn('turn',err);s=await get(was)}
  if(B.over)s.getTracks().forEach(t=>t.stop());else boothShow(B,s)}
 catch(err){B.err=err;B.stop=true}finally{B.turning=false}}
const boothReady=B=>`],
 ["  if(!i){const late=Date.now()+7000;while(!boothReady(B)){if(B.stop||S.view!=='cam')return false;","  {const late=Date.now()+7000;while(!boothReady(B)){if(B.stop||S.view!=='cam')return false;"],
 ["/* the whole screen is the flash */\nasync function boothSnap(B,i){const w=B.el.querySelector('.bth-w'),v=B.v;w.style.opacity=1;await boothWait(240);","/* front: the whole screen is the flash. Back: the phone's own light, where the browser allows it */\nasync function boothSnap(B,i){const w=B.el.querySelector('.bth-w'),v=B.v,back=B.facing!=='user';B.firing=true;\n if(back){if(await camTorch(true,B.stream))await boothWait(320)}else{w.style.opacity=1;await boothWait(FLASH_MS)}"],
 [' const film={...styAt(CAM.sty),frame:0,stamp:0};'," if(back)camTorch(false,B.stream);B.firing=false;\n const film={...styAt(CAM.sty),frame:0,stamp:0};"],
 ['y.setTransform(-1,0,0,1,w,0);',"const me=B.facing==='user';y.setTransform(me?-1:1,0,0,1,me?w:0,0);"]]);
let c=fs.readFileSync(P+'assets/booth.css','utf8');
c=c.replace('.bth-v{position:relative;width:min(100%,430px,calc((100dvh - 400px)*1.4167));min-width:220px;','.bth-v{position:relative;width:min(100vw - 92px,400px,calc((100dvh - 450px)*1.4167));min-width:200px;');
if(!c.includes('100vw - 92px'))throw new Error('booth.css');
c=c.trimEnd()+`
/* the ring light round the photobooth's picture, for the front camera */
.bth-l{padding:26px;border-radius:34px;background:#fffaf2;box-shadow:0 0 44px 12px #fff1d8b0,0 0 120px 40px #ffe9c455;transition:background .45s,box-shadow .45s}.bth-v{border-radius:12px}
.bth.back .bth-l{background:#0000;box-shadow:none}.bth.back .bth-v video{transform:none}.bth-v canvas{transition:none}
.bth-r{position:absolute;z-index:2;top:calc(10px + env(safe-area-inset-top,0px));right:12px;width:44px;height:44px;border-radius:50%;background:#ffffff14;color:inherit;display:flex;align-items:center;justify-content:center}.bth-r svg{width:21px;height:21px}
.bth.out .bth-r,.bth.out .bth-x{opacity:0;pointer-events:none}
/* the disposable camera with its flash on, facing you */
.cm-b,.cm-f,.cm-k{transition:background .35s,color .35s}
.cm.ring .cm-b{background:#fffaf2;box-shadow:0 0 44px 12px #fff1d8b0,0 0 120px 40px #ffe9c455}
.cm.ring .cm-vf{box-shadow:0 0 0 1px #e9dcc4}.cm.ring .cm-f{background:none;color:#3a1710}.cm.ring .cm-k{background:#3a171010;color:#3a1710}.cm.ring .cm-k.on{background:#F3D27A}
.cm.ring .cm-n{color:var(--cream)}
.cm-sh.wh{z-index:9999}
`;fs.writeFileSync(P+'assets/booth.css',c);
let h=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','booth.js','booth.css'])h=h.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));fs.writeFileSync(P+'index.html',h);
