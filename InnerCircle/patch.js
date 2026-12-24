const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('assets/camera.js',[
["<div class=\"cm-vg\"></div><div class=\"cm-msg\"","${styBar()}<div class=\"cm-vg\"></div><div class=\"cm-msg\""],
[" CAM.eid=S.id;if(CAM.tok!=="," styMount();CAM.eid=S.id;if(CAM.tok!=="],
["at=Date.now();if(!n)return;CAM.shotAt=at;","at=Date.now(),film=styAt(CAM.sty);if(!n)return;CAM.shotAt=at;"],
["filmLook(c,{flash:CAM.flash,at,","filmLook(c,{film,flash:CAM.flash,at,"],
["function filmLook(c,o){const ","function filmLook(c,o){const F=o.film||FILMS[0],"],
["p[i]=255*k;p[i+1]=104*k;p[i+2]=44*k}","p[i]=F.glow[0]*k;p[i+1]=F.glow[1]*k;p[i+2]=F.glow[2]*k}"],
["if(rnd()<.34){","if(rnd()<.34&&!F.mono){"],
["'Point and shoot. No previews.'","'Swipe the picture to change the film, then shoot.'"],
["<li>Point, tap the button, and that’s one frame used.</li>","<li>Swipe across the viewfinder to try each film. What you see is how the photo will look.</li><li>Tap the button, and that’s one frame used.</li>"],
["<li>You won’t see the photo. That’s the point.</li>","<li>You won’t see the photo you took. That’s the point.</li>"]]);
{const f=P+'assets/camera.js';let s=fs.readFileSync(f,'utf8');const i=s.indexOf(' const im=x.getImageData(0,0,w,h),d=im.data,N=4096'),j=s.indexOf(' x.putImageData(im,0,0);\n',i);if(i<0||j<0)throw new Error('tone');fs.writeFileSync(f,s.slice(0,i)+' const im=x.getImageData(0,0,w,h);filmTone(im.data,w,h,{A:F,flash:o.flash},rnd);\n'+s.slice(j))}
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
