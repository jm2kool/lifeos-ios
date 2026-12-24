const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
{const f=P+'assets/camera.js';let s=fs.readFileSync(f,'utf8');const i=s.indexOf('const FILM={r:'),j=s.indexOf("/* '26 12 26 in glowing");if(i<0||j<i)throw new Error('film');fs.writeFileSync(f,s.slice(0,i)+'/* the cameras themselves are in inner.js (FILMS, filmDev) */\nconst filmLook=(c,o)=>filmDev(c,o.film||FILMS[0],o);\n'+s.slice(j))}
edit('assets/camera.js',[
["\n  <div class=\"cm-f\">","\n  ${styRow()}<div class=\"cm-f\">"],
["filmLook(c,{film,","filmLook(c,{film,cap:r.title,"],
["'Swipe the picture to change the film, then shoot.'","'Swipe the picture to change cameras, then shoot.'"],
["Swipe across the viewfinder to try each film.","Swipe across the viewfinder to try each camera."]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
