/* =====================================================================
   INNER CIRCLE — opening on time
   ===================================================================== */

/* ---------- opening on time ----------
   The opening animation is the only waiting there is. early.js (inside index.html) asks for the evenings before Firebase has
   even arrived; posters follow on their own and are kept on the phone. The curtain goes up when everything on the first
   screen is really there, or after HOUSE_CAP at the latest. Live updates join once the guest is in, so the heavy
   records never hold up someone's own seats. */
const HOUSE_CAP=10000,HUSH_CAP=7000,POSTERS='ic-posters-1';
const PO={};let poOk=false,fontsOk=false,roomOpen=false;
const restVal=v=>{const k=Object.keys(v)[0],x=v[k];return k==='integerValue'||k==='doubleValue'?Number(x):k==='timestampValue'?new Date(x):k==='nullValue'?null:k==='arrayValue'?(x.values||[]).map(restVal):k==='mapValue'?restObj(x.fields):x};
const restObj=f=>Object.fromEntries(Object.entries(f||{}).map(([k,v])=>[k,restVal(v)]));
const restDocs=raw=>(raw||[]).filter(r=>r.document).map(r=>({id:r.document.name.split('/').pop(),at:r.document.updateTime,f:r.document.fields||{}}));
/* a poster written into the record itself becomes a small file in memory, so drawing the page again costs nothing */
const poSig=s=>s.length+':'+s.substr(s.length>>1,40)+s.slice(-60);
function poBlob(s){const m=/^data:([^;,]+);base64,/.exec(s);if(!m)return null;const b=atob(s.slice(m[0].length)),a=new Uint8Array(b.length);for(let i=0;i<b.length;i++)a[i]=b.charCodeAt(i);return new Blob([a],{type:m[1]})}
function poUse(id,s){if(!s||!/^data:/.test(s))return s||'';const g=poSig(s);if(PO[id]&&PO[id].g===g)return PO[id].u;
 try{const b=poBlob(s);if(!b)return s;PO[id]={g,u:URL.createObjectURL(b),b};return PO[id].u}catch(_){return s}}
const poKeep=()=>{try{localStorage.ic_po=JSON.stringify(IC0.po)}catch(_){}};
const poPath=(id,at)=>'/_poster/'+encodeURIComponent(id)+'?'+encodeURIComponent(at);
const decoded=u=>new Promise(r=>{if(!u)return r();const i=new Image();i.onload=()=>(i.decode?i.decode():Promise.resolve()).then(r,r);i.onerror=r;i.src=u});
async function poGet(d){const k=IC0.po[d.id];
 if(k&&k.at===d.at){if(!k.g)return k.u||'';
  try{const r=await (await caches.open(POSTERS)).match(poPath(d.id,d.at));if(r){const b=await r.blob();if(!PO[d.id]||PO[d.id].g!==k.g)PO[d.id]={g:k.g,u:URL.createObjectURL(b),b};return PO[d.id].u}}catch(_){}}
 let f=null;if(IC0.pics)try{f=(restDocs(await IC0.pics).find(x=>x.id===d.id&&x.at===d.at)||{}).f}catch(_){}
 if(!f){const r=await fetch(`${IC0.P}/events/${encodeURIComponent(d.id)}?mask.fieldPaths=poster`);if(!r.ok)throw r.status;f=(await r.json()).fields||{}}
 const s=f.poster?restVal(f.poster):'',u=poUse(d.id,s),p=PO[d.id];
 if(p&&p.u===u)try{const c=await caches.open(POSTERS);for(const q of await c.keys())if(new URL(q.url).pathname===poPath(d.id,'').slice(0,-1))await c.delete(q);await c.put(poPath(d.id,d.at),new Response(p.b));IC0.po[d.id]={at:d.at,g:p.g};poKeep()}catch(_){}
 else{IC0.po[d.id]={at:d.at,u};poKeep()}
 return u}
/* live records, tidied: poster as above, and the old stamp artwork nobody sees any more left out */
const houseDocs=L=>L.map(e=>{const {stampImg,...x}=e;x.poster=poUse(e.id,e.poster);return x});
const houseSig=L=>JSON.stringify(L.map(e=>Object.keys(e).filter(k=>k!=='posterPath'&&k!=='createdBy'&&k!=='stampImg').sort().map(k=>[k,k==='createdAt'||k==='updatedAt'?+(toDate(e[k])||0):e[k]])));
function firstLight(attach){let live=false,seq=0;
 const join=()=>{if(live)return;live=true;S.pubLive=true;attach()};
 const take=async raw=>{const n=++seq,D=restDocs(raw),L=D.map(d=>({...restObj(d.f),id:d.id,poster:(PO[d.id]||{}).u||''}));
  S.pubEvents=[...iiDemoEv(),...L].sort(byOrder);S.loaded=true;S.loadErr=false;refresh();
  await Promise.all(D.map(async d=>{try{const u=await poGet(d);await decoded(u);if(live||n!==seq)return;const e=S.pubEvents.find(x=>x.id===d.id);if(e&&e.poster!==u){e.poster=u;refresh()}}catch(err){console.warn('poster',err)}}));
  return n===seq};
 (async()=>{await null;   /* let app.js finish setting itself up */
  let kept=null;if(IC0.kept)kept=take(IC0.kept).catch(()=>{});
  try{const raw=await IC0.text;if(!live){const same=JSON.stringify(restDocs(raw))===JSON.stringify(restDocs(IC0.kept));
    if(same&&kept)await kept;else await take(raw);
    try{localStorage.ic_ev=JSON.stringify(raw)}catch(_){}}}
  catch(err){console.warn('evenings',err);join()}
  poOk=true})();
 const mine=()=>S.authReady&&(!S.user||(S.profileReady&&S.myLoaded&&S.rollTried));
 const t=setInterval(()=>{if(live)return clearInterval(t);if((roomOpen&&mine())||Date.now()-IC0.t>12000){clearInterval(t);setTimeout(join,900)}},300)}
try{const F=document.fonts;Promise.race([Promise.all(['600 20px "Cormorant Garamond"','700 20px "Playfair Display"','500 14px Inter','600 14px Inter','20px "Pinyon Script"'].map(f=>F.load(f))),new Promise(r=>setTimeout(r,4000))]).then(()=>{fontsOk=true},()=>{fontsOk=true})}catch(_){fontsOk=true}
/* is everything the guest is about to see really here? */
function roomReady(){if(!fontsOk||!S.authReady)return false;if(S.loadErr)return true;if(!S.loaded||!poOk)return false;
 if(S.user&&!IPREV&&!(S.profileReady&&S.myLoaded&&S.rollTried&&innerReady()))return false;
 if(S.view==='album')return !!(S.alb&&(S.alb.meta||S.alb.err||S.alb.locked));
 if(isAdmin()&&['admin','resp','rapp','einv','ecam'].includes(S.view))return !!(S.adminLoaded&&S.appsLoaded&&S.invLoaded&&S.rollLoaded);
 return true}
function whenRoom(fn,cap){const go=()=>{if(roomReady()||Date.now()-IC0.t>cap){roomOpen=true;fn();return true}};if(go())return;const t=setInterval(()=>{if(go())clearInterval(t)},50)}
/* what a page shows in the rare moment it has nothing yet: the page itself, and after a beat the mark, very faint */
const houseMark=()=>`<div class="hsh" aria-hidden="true"><svg viewBox="0 0 200 200">${segRing(100,84,13,8,8,'currentColor',1)}<circle cx="100" cy="100" r="96" fill="none" stroke="currentColor" stroke-width="3"/></svg></div>`;
