const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('index.html',[['inner.css?v=4','inner.css?v=5'],['inner.js?v=4','inner.js?v=5'],['app.js?v=23','app.js?v=24']]);
edit('assets/app.js',[
["VX=L.used?'V':'VII',nth=L.used?'fifth':'seventh'","VX='VII',nth='seventh'"],
["${Z===CARD_N?'VII':'V'}","VII"],
["Inner Inner Circle member</b>","${CLUB} member</b>"],
["it is on the house.</div>`:''}${tiersOf(e).map(t=>`<div class=\"tier\"><div class=\"p\">${fr?`<s>${esc(t.p)}</s> ₹0`:esc(t.p)}</div>","it is on the house.</div>`:past?'':iiOffNote()}${tiersOf(e).map(t=>`<div class=\"tier\"><div class=\"p\">${fr?`<s>${esc(t.p)}</s> ₹0`:!past&&iiPrice(t.p)?`<s>${esc(t.p)}</s> ${esc(iiPrice(t.p))}`:esc(t.p)}</div>"],
["<b>₹0</b></div><i>ON THE HOUSE</i>`:`","<b>₹0</b></div><i>ON THE HOUSE</i>`:iiPrice(t.p)?`<div class=\"pr fr\"><s>${esc(t.p)}</s><b>${esc(iiPrice(t.p))}</b></div><i>10% OFF</i>`:`"],
["was:'',free:true};\n","was:'',free:true};\n else if(tk&&iiPrice(tk.p))tk={...tk,p:iiPrice(tk.p),was:tk.p,off:10};\n"],
["₹0`:esc(t.p)}</dd>`:''}","₹0`:`${t.off?`<s>${esc(t.was)}</s> `:''}${esc(t.p)}`}</dd>`:''}${t.off?`<dt>MEMBER</dt><dd>10% off</dd>`:''}"],
["normally '+esc(a.tier.was):''})`:''}</p>","normally '+esc(a.tier.was):''})`:a.tier.off?` (10% off, normally ${esc(a.tier.was)})`:''}</p>"],
["normally '+a.tier.was:''})`:a.tier.p);","normally '+a.tier.was:''})`:a.tier.off?`${a.tier.p} (10% off, normally ${a.tier.was})`:a.tier.p);"],
[" if(isFreeApp(a)){const need="," out+=iiOffBox(a,st);\n if(isFreeApp(a)){const need="]]);
