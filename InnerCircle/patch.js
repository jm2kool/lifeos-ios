const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){const n=s.split(a).length-1;if(n!==1)throw new Error(f+': found '+n+'x: '+a.slice(0,90));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('index.html',[
['<link rel="stylesheet" href="assets/extras.css?v=16">','<link rel="stylesheet" href="assets/extras.css?v=16">\n<link rel="stylesheet" href="assets/inner.css?v=1">'],
['\n<nav id="nav">',"\n<script>try{if(localStorage.ic_inner||/[?&]inner=opening/.test(location.search)){document.documentElement.classList.add('inner');document.getElementById('intro').classList.add('ii')}}catch(e){}</script>\n<nav id=\"nav\">"],
['<script src="assets/app.js?v=20">','<script src="assets/inner.js?v=1"></script>\n<script src="assets/app.js?v=21">']]);
edit('assets/app.js',[
/* glow, preview, live data */
['function renderNav(){\n','function renderNav(){syncInner();\n'],
["else if(v==='cam'&&camState","else if(v==='event'&&iiLocked(EV()))c='#080604';\n else if(v==='cam'&&camState"],
[" else if(e)c=evCol("," else if(e&&!iiLocked(e))c=evCol("],
[' auth.onAuthStateChanged(async u=>{',' if(IPREV)innerDemo();else auth.onAuthStateChanged(async u=>{'],
['S.pubEvents=docs(s).sort(byOrder)','S.pubEvents=[...iiDemoEv(),...docs(s)].sort(byOrder)'],
['S.metaOk=true;S.rulesOld=false;mergeApps();refresh()}','S.metaOk=true;S.rulesOld=false;mergeApps();refresh();schedStamps()}'],
['function signOut(){if(!auth)return;',"function signOut(){if(!auth)return;if(IPREV)return location.assign(SITE);"],
['function submitApp(){',"function submitApp(){if(IPREV)return toast('This is a preview, so nothing is sent');"],
/* events */
['P=EVS().filter(isPast)','P=EVS().filter(e=>isPast(e)&&!iiLocked(e))'],
[`Active events</h1>\`:''):\n\`<div class="card" role`,`Active events</h1>\`:''):iiLocked(e)?iiSealed(e,i):\n\`<div class="card\${iiCls(e)}" role`],
[`'<span class="pill soon">Applied</span>':FREE()`,`'<span class="pill soon">Applied</span>':iiPill(e)?iiPill(e):FREE()`],
[' const m=mine(e.id),past=isPast(e)',' if(iiLocked(e))return iiSealedPage();\n const m=mine(e.id),past=isPast(e)'],
[':`<button class="btn" onclick="applyClick()">Apply to join</button>`',':iiDock(e)||`<button class="btn" onclick="applyClick()">Apply to join</button>`'],
['mine(e.id)||e.full||e.soon||isPast(e)){','mine(e.id)||e.full||e.soon||isPast(e)||iiShut(e)){'],
['if(e.full||isPast(e))return;','if(e.full||isPast(e)||iiShut(e))return;'],
['!e.soon&&!isPast(e))return go(','!e.soon&&!isPast(e)&&!iiShut(e))return go('],
/* account */
[' ${loyaltyCard()}\n',' ${iiMember()}\n ${loyaltyCard()}\n'],
/* the card: six, then four at a time */
["function loy(apps){apps=apps||S.myApps||[];","function loy(apps){const own=S.user&&isAdmin()?S.user.uid:'';apps=apps||[...(S.myApps||[]),...(own?ownStamps(own):[])];"],
['claims=Number((S.profile&&S.profile.freeClaims)||0);','claims=Math.max(Number((S.profile&&S.profile.freeClaims)||0),own?ownDoc(own).claims||0:0),size=used?INNER_M:CARD_N;'],
['card=att.slice(used*CARD_N,used*CARD_N+CARD_N)','card=att.slice(freeCost(used),freeCost(used)+size)'],
['return {att,used,card,credit,canClaim:!credit&&card.length>=CARD_N}}','return {att,used,card,credit,size,canClaim:!credit&&card.length>=size}}'],
['function loyaltyCard(){const L=loy(),n=L.card.length,','function loyaltyCard(){const L=loy(),n=L.card.length,Z=L.size,VX=iiSeal(),nth=L.used?\'fifth\':\'seventh\','],
['Array.from({length:CARD_N},(_,i)=>{const a=L.card[i]','Array.from({length:Z},(_,i)=>{const a=L.card[i]'],
['const left=CARD_N-n;let stub;','const left=Z-n;let stub;'],
["' pop':''}\"><b>VII</b>","' pop':''}\"><b>${VX}</b>"],
['else if(n>=CARD_N)stub=`<div class="seal ready"><b>VII</b>','else if(n>=Z)stub=`<div class="seal ready"><b>${VX}</b>'],
['<p>Six evenings stamped. The seventh is yours.</p>','<p>${WORD[Z]} evenings stamped. The ${nth} is yours.</p>'],
['else stub=`<div class="seal"><b>VII</b>','else stub=`<div class="seal"><b>${VX}</b>'],
['more and the seventh is on the house.`','more and the ${nth} is on the house.`'],
['<p class="lc-s">Six evenings. The seventh is on the house.</p>','<p class="lc-s">${WORD[Z]} evenings. The ${nth} is on the house.</p>'],
['<div class="lc-g">','<div class="lc-g${Z===4?\' four\':\'\'}">'],
['${n} of ${CARD_N}</span>','${n} of ${Z}</span>'],
[' if(!db)return ok();\n'," if(!db||IPREV)return ok();\n const own='stamps_'+S.user.uid;if(isAdmin()&&ownStamps(S.user.uid).length){S.meta={...S.meta,[own]:{...S.meta[own],claims:n}};return db.collection('appAdmin').doc(own).set({claims:n},{merge:true}).then(()=>{S.claimFx=1;render(true);claimSheet()}).catch(err=>{console.error(err);toast(rulesMsg(err))})}\n"],
['<div class="seal claimed pop"><b>VII</b>','<div class="seal claimed pop"><b>${iiSeal()}</b>'],
/* the stamp moment */
["if(S.fx&&!S.fx.env&&!document.querySelector('.sfx'))","if(S.fx&&!S.fx.env&&!document.querySelector('.sfx,.iix'))"],
[' if(!un.length)return;\n',' if(!un.length)return innerCheck();\n'],
['function markSeen(id){if(!S.user)return;',"function markSeen(id){if(!S.user||/^demo/.test(id))return;"],
["JSON.stringify(L))}}catch(_){}\n if(db)","JSON.stringify(L))}}catch(_){}\n if(db&&!IPREV)"],
['const a=(S.myApps||[]).find(x=>x.id===id);if(!a||S.fx','const a=loy().att.find(x=>x.id===id);if(!a||S.fx'],
['idx=Math.max(0,L.att.findIndex(x=>x.id===a.id)),pos=idx%CARD_N+1,left=CARD_N-pos,',"idx=S.fxAt!=null?S.fxAt:Math.max(0,L.att.findIndex(x=>x.id===a.id)),Z=idx<CARD_N?CARD_N:INNER_M,pos=idx<CARD_N?idx+1:(idx-CARD_N)%INNER_M+1,left=Z-pos,nth=Z===CARD_N?'seventh':'fifth',"],
["pos>=CARD_N?'Your card is complete. The seventh evening is on the house.':`${WORD[pos]} of six.","pos>=Z?`Your card is complete. The ${nth} evening is on the house.${idx===CARD_N-1?' And one more door is open.':''}`:`${WORD[pos]} of ${WORD[Z].toLowerCase()}."],
["more evenings'}, and the seventh is on the house.`;","more evenings'}, and the ${nth} is on the house.`;"],
['Array.from({length:CARD_N},(_,i)=>`<i class="${i<pos-1','Array.from({length:Z},(_,i)=>`<i class="${i<pos-1'],
[`<b class="\${pos>=CARD_N&&!replay?'nw':''}">VII</b>`,`<b class="\${pos>=Z&&!replay?'nw':''}">\${Z===CARD_N?'VII':'V'}</b>`],
["if(card&&S.view!=='acct')go('acct')","if(S.ani);else if(card&&S.view!=='acct')go('acct')"],
].concat([
[" ${S.adminLoaded&&!L.length?`<div class=\"box\"><h3>Publish your first"," ${iiAdmin()}\n ${S.adminLoaded&&!L.length?`<div class=\"box\"><h3>Publish your first"],
[`\${e.full?'Full':'Open'}</span>\`} \${S.appsLoaded`,`\${e.full?'Full':'Open'}</span>\`}\${iiTags(e)} \${S.appsLoaded`],
['The table is full (applications closed)</label></div>\n','The table is full (applications closed)</label></div>\n ${iiEditor(d)}\n'],
['soon:!!d.soon,full:!!d.full,','soon:!!d.soon,inner:!!d.inner,earlyUntil:Number(d.earlyUntil)||0,full:!!d.full,'],
[`aria-label="Approved"></i>':''}\${esc(a.name)}`,`aria-label="Approved"></i>':''}\${iiMark(a.uid)}\${esc(a.name)}`],
['st=M.filter(x=>x.attended&&!isFreeApp(x)).length,fr=','st=iiCount(a.uid),fr='],
[" let out=`<div class=\"loyline\"><span class=\"mini\">${Array.from({length:CARD_N},(_,i)=>`<i class=\"${i<(st-CARD_N*fr.filter(x=>x.id!==a.id).length)?"," const k=fr.filter(x=>x.id!==a.id).length;\n let out=(st>=INNER_N?`<div class=\"loyline\"><b>${iiCrownI()} Inner Inner Circle member</b></div>`:'')+`<div class=\"loyline\"><span class=\"mini\">${Array.from({length:k?INNER_M:CARD_N},(_,i)=>`<i class=\"${i<(st-freeCost(k))?"],
['need=CARD_N*(fr.filter(x=>x.id!==a.id).length+1),','need=freeCost(k+1),'],
/* the opening can be played again from the admin panel */
["(function(){const sc=$('#intro .sc1');","function startIntro(){const sc=$('#intro .sc1');"],
["setTimeout(landIntro,5000)}))})();","setTimeout(()=>{if($('#intro')===i)landIntro()},5600)}))}\nstartIntro();"]]));
