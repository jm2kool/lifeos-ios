/* lets admins use any frame number: node rules.js <live rules> <output>. Read the live rules from Firebase first. */
const fs=require('fs');let s=fs.readFileSync(process.argv[2],'utf8');
const a='&& ((d.n >= 1 && d.n <= icAlbum(token).shots)',b="&& ((icAdmin() && d.n >= 1)   // admins shoot without limits\n          || (d.n >= 1 && d.n <= icAlbum(token).shots)";
if(s.split(a).length!==2)throw new Error('the frame rule has changed');fs.writeFileSync(process.argv[3],s.replace(a,()=>b));
