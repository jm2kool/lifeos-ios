const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){const n=s.split(a).length-1;if(n!==1)throw new Error(f+': found '+n+'x: '+a.slice(0,90));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('index.html',[['inner.css?v=1','inner.css?v=2'],['inner.js?v=1','inner.js?v=2'],['app.js?v=21','app.js?v=22']]);
edit('assets/app.js',[
["let c='#F2E9DC';","let c=document.documentElement.classList.contains('inner')?'#080706':'#F2E9DC';"],
/* a stamp can be skipped: Skip (or a tap) jumps to the end of this one, Skip all closes the rest too */
["const A=(n,k,o)=>{if(!n||typeof n.animate!=='function')return null;try{return n.animate(k,Object.assign({fill:'both'},o))}","const runs=[],A=(n,k,o)=>{if(!n||typeof n.animate!=='function')return null;try{const an=n.animate(k,Object.assign({fill:'both'},o));runs.push(an);return an}"],
["<div class=\"sfx-cta\"><button","<div class=\"sfx-skip\"><button data-skip>Skip</button>${more?'<button data-all>Skip all</button>':''}</div>\n <div class=\"sfx-cta\"><button"],
["const ready=Date.now()+after+500;\n el.addEventListener('click',ev=>{if(Date.now()<ready||el.dataset.done)return;el.dataset.done=1;","let ready=Date.now()+after+500;const noSkip=()=>{const b=q('[data-skip]');if(b)b.remove()};setTimeout(noSkip,after+500);\n el.addEventListener('click',ev=>{if(el.dataset.done)return;const all=ev.target.closest('[data-all]');\n  if(!all&&Date.now()<ready){if(el.dataset.sk)return;el.dataset.sk=el.dataset.shown=1;runs.forEach(a=>{try{a.finish()}catch(_){}});noSkip();ready=Date.now()+350;return}\n  el.dataset.done=1;if(all&&S.fx&&S.fx.q)S.fx.q.splice(0).forEach(x=>{if(!replay)markSeen(stampKey(x))});"]]);

{const f=P+'assets/app.js';let s=fs.readFileSync(f,'utf8');
 /* the full-size event card becomes its own function, shared by Events and the page behind the door */
 const a="iiLocked(e)?iiSealed(e,i):\n",i=s.indexOf(a),j=s.indexOf(").join('')+(L.length?",i);if(i<0||j<0)throw new Error('card');const card=s.slice(i+a.length,j);
 s=s.slice(0,i)+"e===1?iiDoor(i):evCard(e,i)"+s.slice(j);s=s.replace('VIEWS.home=function home(){',()=>'function evCard(e,i){return '+card+'}\nVIEWS.home=function home(){');fs.writeFileSync(f,s)}
edit('assets/app.js',[
["const L=EVS().filter(e=>!isPast(e)&&!e.soon),C=EVS().filter(e=>e.soon),","const L=[...(iiKept().length?[1]:[]),...EVS().filter(e=>!isPast(e)&&!e.soon&&!e.inner)],C=EVS().filter(e=>e.soon&&!e.inner),"],
["const VIEWS={","const VIEWS={door:doorView,"],
["  if (v === 'acct') return '#/account';","  if (v === 'acct') return '#/account';\n  if (v === 'door') return '#/invited';"],
["  if (p[0] === 'account') return {v:'acct'};","  if (p[0] === 'account') return {v:'acct'};\n  if (p[0] === 'invited') return {v:'door'};"],
["(S.view==='event'||(S.view==='album'","(S.view==='event'||S.view==='door'||(S.view==='album'"],
["['home','event','apply','rules','tix','album','cam'].includes(g)?0","['home','door','event','apply','rules','tix','album','cam'].includes(g)?0"]]);
edit('assets/app.js',[["const LIVE=['home','event','wait','acct','admin','resp','rapp'];","const LIVE=['door','home','event','wait','acct','admin','resp','rapp'];"],["const FX_VIEWS=['home',","const FX_VIEWS=['home','door',"]]);
