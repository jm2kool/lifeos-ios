const fs=require('fs');const P='public/';
function edit(f,L){let s=fs.readFileSync(P+f,'utf8');for(const [a,b] of L){if(s.split(a).length!==2)throw new Error(f+': '+(s.split(a).length-1)+'x '+a);s=s.split(a).join(b)}fs.writeFileSync(P+f,s)}
edit('assets/app.js',[["\n ${rollShelf()}",""],["S.myApps=docs(s);S.myLoaded=true;refresh();","S.myApps=docs(s);S.myLoaded=true;refresh();albAgain();"]]);
/* the album list that used to sit in Account */
{const f=P+'assets/camera.js';let s=fs.readFileSync(f,'utf8');const i=s.indexOf('/* Account: every roll, kept together.'),j=s.indexOf('function openAlbum(t)');if(i<0||j<i)throw new Error('shelf');fs.writeFileSync(f,s.slice(0,i)+s.slice(j))}
edit('assets/camera.js',[
["else if(st==='done'&&age<14*864e5)","else if(st==='done'&&camCame(eid)&&age<14*864e5)"],
[" if(st==='done')b.push("," if(st==='done'&&camCame(a.eventId))b.push("],
[" if(A.locked)return `"," if(A.meta&&S.user&&!S.myLoaded&&albOut(A))return loading();\n if(A.locked||albOut(A))return `"],
["`This album can only be opened by guests approved for the event. You’re signed in as ${esc(S.user.email||'')}.`","`This album is only for the guests who came. If you were there, message us and we’ll mark you as attended. You’re signed in as ${esc(S.user.email||'')}.`"],
["Private. Only guests approved for this event can open the link.","Private. Only guests who came to this event can open the link."],
["if(A.err||A.locked||!A.meta)return;","if(A.err||A.locked||!A.meta||albOut(A))return;"],
["if(Date.now()<camMs(A.meta.devAt)||asking)return;asking=true;","if(Date.now()<camMs(A.meta.devAt)||asking)return;if(albOut(A)){clearInterval(CAM.tick);return render(true)}asking=true;"],
["Off: only guests approved for this event can open the link, after signing in.","Off: only guests you’ve marked Attended can see the photos, after signing in."]]);
/* every changed file gets a new version number */
{let s=fs.readFileSync(P+'index.html','utf8');for(const f of ['app.js','camera.js','inner.js']){const n=s.replace(new RegExp('('+f.replace('.','\\.')+'\\?v=)(\\d+)'),(m,a,v)=>a+(+v+1));if(n===s)throw new Error('version '+f);s=n}fs.writeFileSync(P+'index.html',s)}
