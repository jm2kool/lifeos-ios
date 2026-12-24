const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b,n=1] of L){if(s.split(a).length!==n+1)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('assets/app.js',[
["  if (v === 'cam') return '#/camera/' + id;","  if (v === 'cams') return '#/cameras';\n  if (v === 'cam') return '#/camera/' + id;"],
["  if (p[0] === 'camera' && p[1])","  if (p[0] === 'cameras') return {v:'cams'};\n  if (p[0] === 'camera' && p[1])"],
["'tix','album','cam'].includes(g)?0:g==='wait'?1:2;","'tix'].includes(g)?0:g==='wait'?1:['cams','cam','album'].includes(g)?2:3;"],
["['My seats','seat','wait'],","['My seats','seat','wait'],['Camera','cam','cams'],"],
["\nseat:'<svg","\ncam:'<svg viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.7\" stroke-linejoin=\"round\" stroke-linecap=\"round\"><path d=\"M4 7.5h3.6L9 5h6l1.4 2.5H20a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 20 19.5H4A1.5 1.5 0 0 1 2.5 18V9A1.5 1.5 0 0 1 4 7.5z\"/><circle cx=\"12\" cy=\"13\" r=\"3.6\"/></svg>',\nseat:'<svg"],
["ecam:camAdminView,cam:camView,","ecam:camAdminView,cams:camsView,cam:camView,"],
["const LIVE=['door',","const LIVE=['cams','door',"],
["if(S.view==='cam'&&!$('#cmv'))render(true)","if(S.view==='cams'||(S.view==='cam'&&!$('#cmv')))render(true)"]]);
edit('assets/camera.js',[
["<button onclick=\"go('home')\" aria-label=\"Close\">×</button>","<button onclick=\"go('cams')\" aria-label=\"Close\">×</button>"],
["<button class=\"lbtn ghost\" onclick=\"go('home')\">Back</button>","<button class=\"lbtn ghost\" onclick=\"go('cams')\">Back</button>"],
["async function camPut(x){","async function camPut(x){if(IPREV)return;"],
["async function camFlush(){if(","async function camFlush(){if(IPREV||"],
["async function camUsedOnline(token){","async function camUsedOnline(token){if(IPREV)return [];"]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['app.js','camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
