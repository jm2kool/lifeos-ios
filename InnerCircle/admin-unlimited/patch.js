/* admins shoot without limits, on the camera and in the photobooth: node patch.js <public dir>
   An admin's photo is numbered by the moment it was taken instead of by a slot on the roll, so nothing needs counting. */
const fs=require('fs'),P=(process.argv[2]||'public')+'/';
const file=(f,L)=>{let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': expected once: '+a.slice(0,80));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)};
file('assets/camera.js',[
 ['const camFree=(used,max)=>',`/* admins have no limit: their frames are numbered by the clock */
let camClockN=0;const camAll=()=>isAdmin(),camTick=()=>camClockN=Math.max(Date.now(),camClockN+1),camNext=r=>camAll()?camTick():camFree(CAM.used,r.shots);
async function camOneOnline(x){const s=await db.collection('albums').doc(x.token).collection('photos').doc(x.uid+'_'+x.n).get({source:'server'});return s.exists?[{n:s.data().n,at:s.data().at}]:[]}
const camFree=(used,max)=>`],
 ['used=await camUsedOnline(x.token)}','used=await (x.adm?camOneOnline(x):camUsedOnline(x.token))}'],
 ['SINGLE USE · ${r.shots} EXP',"${camAll()?'ADMIN · UNLIMITED':`SINGLE USE · ${r.shots} EXP`}"],
 ['You get ${boothMax(camRoll(S.id))}, on top of your shots.',"${camAll()?'As an admin, you can take as many as you like.':`You get ${boothMax(camRoll(S.id))}, on top of your shots.`}"],
 ['const full=camLocal(r).length>=r.shots&&','const full=!camAll()&&camLocal(r).length>=r.shots&&'],
 ['async function camLoadUsed(r){','async function camLoadUsed(r){if(camAll()){CAM.used=[];BOOTH.used=[];CAM.tok=r.token+S.user.uid;CAM.ready=true;return camCount(true)}\n '],
 ['&&CAM.used.length>=r.shots&&!boothLeft(r)','&&!camAll()&&CAM.used.length>=r.shots&&!boothLeft(r)'],
 ['const left=Math.max(0,r.shots-CAM.used.length),n=',"const left=camAll()?Infinity:Math.max(0,r.shots-CAM.used.length),show=left===Infinity?'∞':String(left),n="],
 [" try{localStorage.setItem('ic_used_'"," if(!camAll())try{localStorage.setItem('ic_used_'"],
 ['if(n&&n.textContent!==String(left))','if(n&&n.textContent!==show)'],
 ['{n.textContent=left}','{n.textContent=show}'],
 ['||camFree(CAM.used,r.shots)===0)return;','||!camNext(r))return;'],
 ['const n=camFree(CAM.used,r.shots),at=Date.now()','const n=camNext(r),at=Date.now()'],
 [' CAM.used.push(n);',' if(!camAll())CAM.used.push(n);'],
 ['h:c.height,max:r.shots,','h:c.height,max:r.shots,adm:camAll(),']]);
file('assets/booth.js',[
 ['const boothLeft=r=>{if(!r||!S.user||!boothCan())return 0;','const boothLeft=r=>{if(!r||!S.user||!boothCan())return 0;if(camAll())return boothMax(r)?Infinity:0;'],
 ['const boothSay=n=>',"const boothSay=n=>n===Infinity?'Unlimited':"],
 ['const n=boothFree(BOOTH.used,boothMax(r));','const n=camAll()?camTick():boothFree(BOOTH.used,boothMax(r));'],
 ['BOOTH.used.push(B.n);boothKeep(B.r)}','if(!camAll()){BOOTH.used.push(B.n);boothKeep(B.r)}}'],
 ['max:boothMax(B.r),','max:boothMax(B.r),adm:camAll(),'],
 [' on their camera at this event.</small>',' on their camera at this event. Admins have no limit.</small>']]);
file('assets/inner.js',[["const n=Math.max(0,x.r.shots-camLocal(x.r).length);","if(camAll())return ['Unlimited shots','on'];const n=Math.max(0,x.r.shots-camLocal(x.r).length);"]]);
let h=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','booth.js','inner.js'])h=h.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));fs.writeFileSync(P+'index.html',h);
