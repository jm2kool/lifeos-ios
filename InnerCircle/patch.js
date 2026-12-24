const fs=require('fs');const f='public/index.html';let s=fs.readFileSync(f,'utf8');
for(const [a,b] of [['inner.css?v=2','inner.css?v=3'],['inner.js?v=2','inner.js?v=3']]){if(s.split(a).length!==2)throw new Error(a);s=s.replace(a,b)}
fs.writeFileSync(f,s);
