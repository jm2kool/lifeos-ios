const fs=require('fs');const P='public/';
/* only inner.js changed: give it a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['inner.js']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
