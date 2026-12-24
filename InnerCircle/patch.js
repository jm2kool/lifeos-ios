const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){const n=s.split(a).length-1;if(n!==1)throw new Error(f+': found '+n+'x: '+a.slice(0,90));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('index.html',[['inner.css?v=1','inner.css?v=2'],['inner.js?v=1','inner.js?v=2'],['app.js?v=21','app.js?v=22']]);
edit('assets/app.js',[
["let c='#F2E9DC';","let c=document.documentElement.classList.contains('inner')?'#0b0806':'#F2E9DC';"],
/* a stamp can be skipped: Skip (or a tap) jumps to the end of this one, Skip all closes the rest too */
["const A=(n,k,o)=>{if(!n||typeof n.animate!=='function')return null;try{return n.animate(k,Object.assign({fill:'both'},o))}","const runs=[],A=(n,k,o)=>{if(!n||typeof n.animate!=='function')return null;try{const an=n.animate(k,Object.assign({fill:'both'},o));runs.push(an);return an}"],
["<div class=\"sfx-cta\"><button","<div class=\"sfx-skip\"><button data-skip>Skip</button>${more?'<button data-all>Skip all</button>':''}</div>\n <div class=\"sfx-cta\"><button"],
["const ready=Date.now()+after+500;\n el.addEventListener('click',ev=>{if(Date.now()<ready||el.dataset.done)return;el.dataset.done=1;","let ready=Date.now()+after+500;const noSkip=()=>{const b=q('[data-skip]');if(b)b.remove()};setTimeout(noSkip,after+500);\n el.addEventListener('click',ev=>{if(el.dataset.done)return;const all=ev.target.closest('[data-all]');\n  if(!all&&Date.now()<ready){if(el.dataset.sk)return;el.dataset.sk=el.dataset.shown=1;runs.forEach(a=>{try{a.finish()}catch(_){}});noSkip();ready=Date.now()+350;return}\n  el.dataset.done=1;if(all&&S.fx&&S.fx.q)S.fx.q.splice(0).forEach(x=>{if(!replay)markSeen(stampKey(x))});"]]);
