const fs=require('fs');const P=(process.argv[2]||'public')+'/',S=process.argv[3]||'src';
const file=(f,L)=>{let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': expected once: '+a.slice(0,70));s=s.split(a).join(b)}fs.writeFileSync(P+f,s)};
const rd=f=>fs.readFileSync(S+'/'+f,'utf8').trim();
const bump=(s,f)=>s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));
let h=fs.readFileSync(P+'index.html','utf8');
h=h.replace(/<link href="https:\/\/fonts\.googleapis\.com[^>]+>/,()=>rd('fonts.html'));
h=bump(bump(h,'app.js'),'inner.js');
fs.writeFileSync(P+'index.html',h);
file('index.html',[
 ['<title>','<script>'+rd('early.js')+'</script>\n<title>'],
 ['</head>','\n<link rel="stylesheet" href="assets/house.css?v=1"></head>'],
 ["document.getElementById('intro').classList.add('ii')}}catch(e){}","document.getElementById('intro').classList.add('ii')}}catch(e){}\n(function(c,h){if((h&&h!=='#/')||/[?&]to=/.test(location.search))c.add('hush');else if(!c.contains('ii')){c.add('p1');IC0.p1=Date.now()}})(document.getElementById('intro').classList,location.hash)"],
 ['<script src="assets/app.js','<script src="assets/house.js?v=1"></script>\n<script src="assets/app.js']]);
file('assets/inner.js',[["c.classList.remove('ii')","c.classList.remove('ii','p1','hush')"],["i.addEventListener('click',endIntro);startIntro()","i.addEventListener('click',skipIntro);startIntro()"]]);
const app=fs.readFileSync(P+'assets/app.js','utf8'),fn=(a,b)=>{const i=app.indexOf(a),j=app.indexOf(b,i);if(i<0||j<0)throw new Error(a);return app.slice(i,j)};
file('assets/app.js',[
 [fn('function loading(){','\n'),'function loading(){return houseMark()}'],
 [`return \`<div class="wrap" style="padding-top:84px"><h1 class="hero-t" style="margin-top:4px">Active events</h1><div class="skel"></div></div>\``,'return loading()'],
 [`loading="\${i?'lazy':'eager'}"`,'decoding="sync"'],['alt="" loading="lazy">`:`<div class="ph"><div>IC','alt="" decoding="sync">`:`<div class="ph"><div>IC'],
 ['   S.pubEvents=[...iiDemoEv(),...docs(s)].sort(byOrder);S.loaded=true;S.loadErr=false;refresh()},','   const was=houseSig(S.pubEvents),first=!S.loaded||S.loadErr;S.pubEvents=[...iiDemoEv(),...houseDocs(docs(s))].sort(byOrder);S.loaded=true;S.loadErr=false;if(first||houseSig(S.pubEvents)!==was)refresh()},'],
 ['  ()=>{S.loaded=true;S.loadErr=true;refresh()});','  ()=>{S.loadErr=!S.loaded||!EVS().length;S.loaded=true;refresh()});'],
 [fn(" live('ameta'","\n live('ainv'")+'\n',''],
 [" live('aev',",fn(" live('ameta'","\n live('ainv'")+"\n live('aev',"],
 ['},15000);','},9700);'],['after 15s (','after 10s ('],["events: 15s timeout","events: 10s timeout"],
 ['\n listenPublic();','\n firstLight(listenPublic);'],
 ["$('#intro').addEventListener('click',endIntro);","/* a tap opens the room, but never before it's ready */\nfunction skipIntro(){const i=$('#intro');if(i&&i.classList.contains('p1'))whenRoom(endIntro,HOUSE_CAP)}\n$('#intro').addEventListener('click',skipIntro);"],
 [fn('function startIntro(){','startIntro();   /*'),`function startIntro(){const i=$('#intro');if(!i||i.classList.contains('hush'))return;
 whenRoom(()=>i.classList.add('rdy'),HOUSE_CAP);
 const run=t0=>setTimeout(()=>{if($('#intro')!==i)return;if(!roomReady())i.classList.add('hold');whenRoom(()=>{if($('#intro')===i)landIntro()},HOUSE_CAP)},Math.max(0,(i.classList.contains('ii')?5400:4100)-(Date.now()-t0)));
 if(i.classList.contains('p1')&&IC0.p1){const t=IC0.p1;IC0.p1=0;return run(t)}
 requestAnimationFrame(()=>requestAnimationFrame(()=>{i.classList.add('p1');run(Date.now())}))}
`],
 ['startIntro();   /* backup in case animationend never fires (scene runs 4.1s) */','startIntro();'],
 [" /* skip the intro when someone opens a shared event link directly */\n if(S.view!=='home'){const i=$('#intro');if(i)i.remove();document.body.classList.add('ready')}"," /* a shared link gets no show: just the finished mark, for as long as the page behind it needs */\n {const i=$('#intro');if(i&&i.classList.contains('hush')){document.body.classList.add('ready');whenRoom(endIntro,HUSH_CAP)}else if(S.view!=='home'&&i){i.remove();document.body.classList.add('ready')}}"]
]);
fs.copyFileSync(S+'/house.js',P+'assets/house.js');fs.copyFileSync(S+'/house.css',P+'assets/house.css');
