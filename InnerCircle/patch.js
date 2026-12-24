const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
/* "opening soon" counts down to the event; the darkroom counts down to the reveal time, if there is one */
{let s=fs.readFileSync(P+'assets/camera.js','utf8');const a=s.indexOf('<h1>Your camera is waiting</h1>'),b=s.indexOf("<button class=\"lbtn ghost\" onclick=\"go('cams')\">Back</button>",a);if(a<0||b<a||b-a>600)throw new Error('early');
 fs.writeFileSync(P+'assets/camera.js',s.slice(0,a)+'${camEarly(eid,r)}'+s.slice(b))}
edit('assets/camera.js',[
["if(r.step)return r.step==='out'?'early':r.step;","if(r.step)return camOut(r)?'done':r.step==='out'?'early':r.step;"],
["n.textContent=camLeft(+n.dataset.until-Date.now())","const ms=+n.dataset.until-Date.now(),any=ms<=0&&!!n.dataset.soon;n.classList.toggle('any',any);n.textContent=any?'Any moment now':camLeft(ms)"],
["The ${r.title} photos are developing`","The ${r.title} photos ${camTimer(r)?'come out '+camShort(r.devAt):'are developing'}`"],
["Yours for the night. It opens at the event.","Opening soon. Keep it close."],
["${(camRoll(S.id)||{}).step?'and the whole","${!camTimer(camRoll(S.id))?'and the whole"],
["${m.step?'This page turns","${!camTimer(m)?'This page turns"],
["${m.step?'you press Reveal'","${!camTimer(m)?'you press Reveal'"]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['camera.js','inner.js','inner.css']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
