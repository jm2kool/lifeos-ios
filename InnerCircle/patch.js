const fs=require('fs');const P='public/';
/* only inner.js and inner.css changed: every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
