/* node patch-ratings.js <dir>: adds ratings and the calendar on top of the published six features (new.sha256). Every edit must match exactly once. */
const fs=require('fs'),path=require('path'),D=process.argv[2];
const ed=(f,L)=>{const p=path.join(D,f);let s=fs.readFileSync(p,'utf8');for(const [a,b] of L){const n=s.split(a).length-1;if(n!==1){console.error(`${f}: expected 1 match, found ${n}: ${a.slice(0,70)}`);process.exit(1)}s=s.replace(a,()=>b)}fs.writeFileSync(p,s)};
ed('assets/app.js',[
 ["!FX_VIEWS.includes(S.view)||$('#intro')","!(FX_VIEWS.includes(S.view)||rateHere())||$('#intro')"],
 ["if(!un.length)return camGift()||innerCheck();","if(!un.length)return camGift()||innerCheck()||S.fx||rateCheck();"],
 ["function listenAdmin(){tellAdmin();","function listenAdmin(){tellAdmin();rateListen();"],
 ["clearGuestExtras();plusClear();","clearGuestExtras();plusClear();rateClear();"],
 [" ${now.map(evBox).join('')}"," ${rateAdmin()}${now.map(evBox).join('')}"],
 ["${camBanner()}${tellBanner()}","${camBanner()}${calBanner()}${tellBanner()}"],
 ["View my application</button>`:past","View my application</button>${calDock(e)}`:past"],
 ["${tellChip(e)}","${tellChip(e)}${rateChip(e)}"],
 ["its envelope and any camera photos. This can’t be undone.`:'This also deletes its envelope and any camera photos.","its envelope, ratings and any camera photos. This can’t be undone.`:'This also deletes its envelope, ratings and any camera photos."],
]);
ed('assets/camera.js',[
 [" return b.length?`<div class=\"btns seatx\">"," b.push(...[calChip(a),rateChipMe(a)].filter(Boolean));\n return b.length?`<div class=\"btns seatx\">"],
 ["W.docs.forEach(x=>L.push(x.ref));","W.docs.forEach(x=>L.push(x.ref));const Q=RATE_ON&&await db.collection('ratings').where('eventId','==',id).get().catch(()=>null);if(Q)Q.docs.forEach(x=>L.push(x.ref));"],
]);
ed('index.html',[['camera.js?v=25','camera.js?v=26'],['app.js?v=31','app.js?v=32'],['plus.js?v=1','plus.js?v=2'],['plus.css?v=1','plus.css?v=2']]);
console.log('ratings and calendar patched');
