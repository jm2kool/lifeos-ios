const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('index.html',[['inner.css?v=3','inner.css?v=4'],['inner.js?v=3','inner.js?v=4'],['app.js?v=22','app.js?v=23']]);
edit('assets/app.js',[['const MOUNT={','const MOUNT={done:tktFit,']]);
