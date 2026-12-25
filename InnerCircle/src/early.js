/* runs before anything else: asks for the evenings while the rest of the page is still arriving (see house.js) */
(function(w){var P='https://firestore.googleapis.com/v1/projects/inner-circle-blr/databases/(default)/documents',L={},
F='tag title head sub acc desc date short time loc city guests dress tiers note signoff rules seats qs soon inner earlyUntil full published order createdAt updatedAt'.split(' '),
q=function(f){return fetch(P+':runQuery',{method:'POST',body:JSON.stringify({structuredQuery:{select:{fields:f.map(function(x){return{fieldPath:x}})},from:[{collectionId:'events'}],where:{fieldFilter:{field:{fieldPath:'published'},op:'EQUAL',value:{booleanValue:true}}}}})}).then(function(r){if(!r.ok)throw r.status;return r.json()})},
I=w.IC0={P:P,t:Date.now()};try{L=localStorage;I.kept=JSON.parse(L.ic_ev||'null');I.po=JSON.parse(L.ic_po||'{}')}catch(e){}I.po=I.po||{};
I.text=q(F);I.text.catch(function(){});if(!Object.keys(I.po).length){I.pics=q(['poster']);I.pics.catch(function(){})}})(window);
