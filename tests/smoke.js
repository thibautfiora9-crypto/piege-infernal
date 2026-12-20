// Test de non-régression du site (à lancer AVANT et APRÈS chaque mise à jour).
// Utilisation : depuis la racine du dépôt, lance « python3 -m http.server 8765 » dans un autre terminal, puis « node tests/smoke.js ».
// Il charge les pages principales, joue un peu à Ville Folle 3D (histoire, voitures, téléphone, carte, îles, bateau, combat)
// et échoue (code 1) s'il y a la moindre erreur JavaScript. Aucune donnée n'est envoyée au vrai serveur : Supabase est bloqué.
const {chromium}=require('playwright');
const BASE=process.env.BASE||'http://localhost:8765/';
(async()=>{
  const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const errs=[],ok=[];const fail=(w,e)=>errs.push(w+' : '+String(e&&e.message||e).slice(0,200));
  // 0. modèles compressés : chaque modeles/*.bin.gz doit être identique à son .bin (sinon : python3 tools/gz.py)
  {const fs=require('fs'),zl=require('zlib');let bad=0;for(const f of fs.readdirSync('modeles').filter(f=>f.endsWith('.bin'))){const g='modeles/'+f+'.gz';if(!fs.existsSync(g)||!zl.gunzipSync(fs.readFileSync(g)).equals(fs.readFileSync('modeles/'+f))){bad++;fail('modeles','pas à jour : '+g+' (lance python3 tools/gz.py)')}}if(!bad)ok.push('modèles compressés')}
  const page=async()=>{const pg=await b.newPage({viewport:{width:1000,height:600}});pg.on('pageerror',e=>fail(pg.url().split('/').pop(),e));pg.on('dialog',d=>d.accept());
    await pg.addInitScript(()=>{try{if(!localStorage.getItem('piege-cu'))localStorage.setItem('piege-cu',JSON.stringify({p:'testeur',pin:'1234'}))}catch(e){}});
    await pg.route(/supabase|fonts\.g/,r=>{const u=r.request().url();if(/rpc\/(idea_list|rate_list|gp_social|adm_)/.test(u))return r.fulfill({status:200,contentType:'application/json',body:'{"ok":true,"ideas":[],"updates":[],"friends":[],"incoming":[],"outgoing":[],"now":[],"recent":[],"days":[],"ua":[],"pages":[],"bans":[],"list":[]}'});r.abort()});return pg};
  // 1. pages du site
  for(const f of['index.html','idees.html','potes.html','admin.html','jeu.html','g-fps.html']){try{const pg=await page();await pg.goto(BASE+f,{waitUntil:'load',timeout:60000});await pg.waitForTimeout(1500);ok.push(f);await pg.close()}catch(e){fail(f,e)}}
  // 2. Ville Folle 3D en jeu
  try{const pg=await page();await pg.goto(BASE+'gta.html');await pg.waitForFunction(()=>!document.getElementById('goStory').disabled,null,{timeout:300000});
    const st=await pg.evaluate(()=>({ver:typeof GAME_VER!=='undefined'?GAME_VER:'?',blocked:typeof verBlocked!=='undefined'&&verBlocked}));if(st.blocked)fail('gta.html','écran « Mise à jour disponible » affiché : GAME_VER ('+st.ver+') et version.json ne correspondent pas');
    await pg.click('#goStory');await pg.waitForTimeout(3000);
    const steps=[
      ['téléphone',()=>{openShopForce('phone');shopRender();closeShop()}],
      ['carte + recherche',()=>{togglePause(true);MAPQ='banque';mapResults();drawBigMap();MAPQ='';togglePause(false)}],
      ['voiture',()=>{const c=mkCar('sedan',P.x+4,P.z,0,'idle');tpTo(P.x+4,P.z+3,0);enterCar(c);exitCar()}],
      ['combat',()=>{P.wpn=0;IN.fireP=true;playerShoot(.05);playerPunch(.05)}],
      ['îles',()=>{for(const I of ISL){tpTo(I.x,I.z,0)}}],
      ['nage',()=>{tpTo(coastX(600)-25,600,0)}],
      ['pont',()=>{tpTo(-200,8*CELL+HALF,0);P.y=9}],
    ];
    for(const[n,f]of steps){try{await pg.evaluate(`(${f.toString()})()`);await pg.waitForTimeout(1200);ok.push('gta:'+n)}catch(e){fail('gta:'+n,e)}}
    for(let i=0;i<25;i++){await pg.evaluate(()=>{const r=Math.random();if(r<.65)tpTo(40+Math.random()*1180,40+Math.random()*1180,Math.random()*6);else{const I=ISL[Math.floor(Math.random()*ISL.length)];tpTo(I.x+(Math.random()-.5)*I.R,I.z+(Math.random()-.5)*I.R,0)}P.invuln=99}).catch(e=>fail('gta:balade',e));await pg.waitForTimeout(700)}
    ok.push('gta:balade');const s=await pg.evaluate(()=>game.state);if(s!=='play')fail('gta','état du jeu inattendu : '+s);await pg.close()}catch(e){fail('gta.html',e)}
  await b.close();
  console.log('✅ OK : '+ok.join(', '));
  if(errs.length){console.log('❌ ERREURS ('+errs.length+') :\n- '+[...new Set(errs)].join('\n- '));process.exit(1)}
  console.log('🎉 Aucun bug détecté');process.exit(0)})();
