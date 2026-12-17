/* Piège Infernal Games : statistiques de visite anonymes + écran « banni ».
   Enregistre seulement : la page, un identifiant d'appareil aléatoire, le type d'appareil et le pseudo si connecté. */
(function(){
  var URL='https://sbnkndyvmhmfyijilmqd.supabase.co',KEY='sb_publishable_aXvh-KEaBdyCWFpHaWI0IQ_g2rKlVAd';
  function get(k){try{return localStorage.getItem(k)}catch(e){return null}}
  function set(k,v){try{localStorage.setItem(k,v)}catch(e){}}
  var did=get('pi-did');if(!did||did.length<12){did='';var c='abcdefghijkmnpqrstuvwxyz23456789';for(var i=0;i<16;i++)did+=c[Math.floor(Math.random()*c.length)];set('pi-did',did)}
  var acct=null;try{acct=JSON.parse(get('piege-cu')||'null')}catch(e){}
  var ua=navigator.userAgent||'',dev=/iPad|Macintosh.*Mobile/.test(ua)||(/Macintosh/.test(ua)&&navigator.maxTouchPoints>1)?'iPad':/iPhone/.test(ua)?'iPhone':/Android/.test(ua)?'Android':/Mac/.test(ua)?'Mac':/Windows/.test(ua)?'Windows':/CrOS/.test(ua)?'Chromebook':'Autre';
  var page=(location.pathname.split('/').pop()||'index.html').replace(/\.html$/,'')||'index';
  function banScreen(b){if(document.getElementById('pi-ban'))return;var d=document.createElement('div');d.id='pi-ban';
    d.style.cssText='position:fixed;inset:0;z-index:2147483647;background:radial-gradient(circle,#2a0008,#050005);color:#fff;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:24px;font-family:Inter,-apple-system,system-ui,sans-serif';
    var until=b.until?new Date(b.until):null,txt=until&&until.getFullYear()<9000?'jusqu’au '+until.toLocaleString('fr-FR',{dateStyle:'medium',timeStyle:'short'}):'définitivement';
    d.innerHTML='<div style="font-size:80px">🚫</div><div style="font:900 clamp(34px,8vw,64px) Impact,Oswald,sans-serif;letter-spacing:2px;color:#ff3d5a">TU ES BANNI</div><div style="font-size:18px;margin-top:10px;opacity:.9">Tu ne peux plus jouer sur Piège Infernal Games '+txt+'.</div>'+(b.reason?'<div style="margin-top:14px;padding:10px 16px;border-radius:12px;background:#ffffff14;font-size:16px">Raison : '+String(b.reason).replace(/[<>&]/g,'')+'</div>':'')+(until&&until.getFullYear()<9000?'<div style="margin-top:18px;font-size:15px;opacity:.85">⏳ Fin du ban dans</div><div id="pi-ban-t" style="font:900 clamp(30px,7vw,54px) Impact,Oswald,sans-serif;letter-spacing:2px;color:#ffd166;font-variant-numeric:tabular-nums"></div>':'<div style="margin-top:18px;font:900 22px Impact,Oswald,sans-serif;color:#ffd166">⛔ BAN DÉFINITIF</div>');
    (document.body||document.documentElement).appendChild(d);if(until&&until.getFullYear()<9000){var tick=function(){var ms=until-new Date(),el=document.getElementById('pi-ban-t');if(!el)return;if(ms<=0){el.textContent='0 s';try{localStorage.removeItem('pi-ban')}catch(e){}setTimeout(function(){location.reload()},1500);return}
      var t=Math.floor(ms/1000),j=Math.floor(t/86400),h=Math.floor(t%86400/3600),m=Math.floor(t%3600/60),sc=t%60,p=function(v){return(v<10?'0':'')+v};
      el.textContent=(j?j+' j ':'')+(j||h?p(h)+' h ':'')+p(m)+' min '+p(sc)+' s';setTimeout(tick,1000-(ms%1000))};tick()}try{document.exitPointerLock&&document.exitPointerLock()}catch(e){}try{if(typeof game!=='undefined'&&game)game.paused=true}catch(e){}
    // coupe le son et les entrées
    ['keydown','keyup','mousedown','touchstart','pointerdown','click'].forEach(function(ev){addEventListener(ev,function(e){if(!d.contains(e.target)){e.stopImmediatePropagation();e.preventDefault()}},true)})}
  // Compte obligatoire pour jouer (seuls l'accueil, l'admin, les idées et les potes restent ouverts)
  var FREE={index:1,admin:1,idees:1,potes:1};
  function hasAcct(){var a=null;try{a=JSON.parse(get('piege-cu')||'null')}catch(e){}return!!(a&&a.p&&a.pin)}
  function acctScreen(){if(hasAcct()||document.getElementById('pi-acct'))return;var d=document.createElement('div');d.id='pi-acct';
    d.style.cssText='position:fixed;inset:0;z-index:2147483646;background:radial-gradient(circle,#1d1033,#07040d);color:#fff;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:24px;font-family:Inter,-apple-system,system-ui,sans-serif';
    d.innerHTML='<div style="font-size:72px">🔒</div><div style="font:900 clamp(28px,7vw,52px) Impact,Oswald,sans-serif;letter-spacing:1px;color:#ffd166">CRÉE TON COMPTE POUR JOUER</div><div style="font-size:17px;margin-top:10px;opacity:.9;max-width:520px">C’est gratuit et ça prend 10 secondes : un pseudo et un code PIN. Ta progression sera sauvegardée sur tous tes appareils.</div><a href="index.html#compte" style="margin-top:22px;padding:14px 26px;border-radius:14px;background:linear-gradient(135deg,#ff3d5a,#ffb703);color:#fff;font-weight:900;font-size:19px;text-decoration:none">👤 Créer mon compte / me connecter</a>';
    document.body.appendChild(d)}
  if(!FREE[page]&&!hasAcct()){document.readyState==='loading'?addEventListener('DOMContentLoaded',acctScreen):acctScreen()}
  var cached=null;try{cached=JSON.parse(get('pi-ban')||'null')}catch(e){}
  if(cached&&(!cached.until||new Date(cached.until)>new Date()))document.readyState==='loading'?addEventListener('DOMContentLoaded',function(){banScreen(cached)}):banScreen(cached);
  var LOCAL=location.hostname==='localhost'||location.hostname==='127.0.0.1'; // pas de statistiques en test local
  // appareil de BIGBOSS : on le marque (avec son PIN) pour qu'il ne soit jamais associé aux autres comptes ni banni
  if(!LOCAL&&acct&&String(acct.p||'').toLowerCase()==='bigboss'&&acct.pin&&get('pi-admdev')!==did)fetch(URL+'/rest/v1/rpc/adm_device',{method:'POST',headers:{apikey:KEY,'Content-Type':'application/json'},body:JSON.stringify({p_pseudo:acct.p,p_pin:acct.pin,p_did:did})}).then(function(r){return r.json()}).then(function(r){if(r&&r.ok)set('pi-admdev',did)}).catch(function(){});
  // bannissement instantané : on revérifie toutes les 5 s (le serveur ne recompte pas la visite avant 2 min)
  function banCheck(){if(LOCAL)return;var a=acct;try{a=JSON.parse(get('piege-cu')||'null')||acct}catch(e){}
    fetch(URL+'/rest/v1/rpc/site_hello',{method:'POST',headers:{apikey:KEY,'Content-Type':'application/json'},body:JSON.stringify({p_did:did,p_pseudo:a&&a.p||null,p_page:page,p_ua:dev})})
    .then(function(r){return r.json()}).then(function(r){if(!r||!r.ok)return;if(r.banned){set('pi-ban',JSON.stringify({reason:r.reason,until:r.until}));banScreen(r);try{if(typeof window.mpStop==='function')window.mpStop()}catch(e){}}else if(cached||document.getElementById('pi-ban')){cached=null;try{localStorage.removeItem('pi-ban')}catch(e){};var o=document.getElementById('pi-ban');if(o)location.reload()}}).catch(function(){})}
  banCheck();setInterval(function(){if(!document.hidden)banCheck()},5000);document.addEventListener('visibilitychange',function(){if(!document.hidden)banCheck()});
  // présence : un battement toutes les 30 s tant que la page est visible (pour « qui est en ligne » et le statut des potes)
  var sid='';for(var j=0;j<14;j++)sid+='abcdefghijkmnpqrstuvwxyz23456789'[Math.floor(Math.random()*32)];
  function ping(){if(LOCAL)return;if(document.visibilityState&&document.visibilityState!=='visible')return;var a=null;try{a=JSON.parse(get('piege-cu')||'null')}catch(e){}
    fetch(URL+'/rest/v1/rpc/site_ping',{method:'POST',headers:{apikey:KEY,'Content-Type':'application/json'},body:JSON.stringify({p_sid:sid,p_did:did,p_pseudo:a&&a.p||null,p_page:page,p_ua:dev}),keepalive:true}).catch(function(){})}
  ping();setInterval(ping,30000);
  // alertes « nouveau message » / « demande de pote » sur toutes les pages (sauf la page potes elle-même)
  var seenU=null;function toast(t,go){var d=document.createElement('div');d.style.cssText='position:fixed;left:50%;top:calc(12px + env(safe-area-inset-top));transform:translateX(-50%);z-index:2147483646;background:#18152ef2;color:#fff;border:2px solid #4aa3ff;border-radius:16px;padding:12px 18px;font:700 15px -apple-system,system-ui,sans-serif;box-shadow:0 8px 30px #0008;max-width:88vw;cursor:pointer;transition:opacity .4s';d.textContent=t;
    d.onclick=function(){d.remove();go()};document.body.appendChild(d);setTimeout(function(){d.style.opacity='0'},6000);setTimeout(function(){d.remove()},6500);
    try{var A=window.AudioContext||window.webkitAudioContext,c=new A(),o=c.createOscillator(),gn=c.createGain();o.frequency.value=880;gn.gain.value=.06;o.connect(gn);gn.connect(c.destination);o.start();o.frequency.setValueAtTime(1320,c.currentTime+.09);o.stop(c.currentTime+.2)}catch(e){}
    try{if(document.hidden&&window.Notification&&Notification.permission==='granted')new Notification('Piège Infernal Games',{body:t,icon:'icon-192.png'})}catch(e){}}
  function social(){if(page==='potes'||document.hidden)return;var a=null;try{a=JSON.parse(get('piege-cu')||'null')}catch(e){}if(!a||!a.p||!a.pin)return;
    fetch(URL+'/rest/v1/rpc/gp_social',{method:'POST',headers:{apikey:KEY,'Content-Type':'application/json'},body:JSON.stringify({p_pseudo:a.p,p_pin:a.pin})}).then(function(r){return r.json()}).then(function(r){if(!r||!r.ok)return;
      var cur={};(r.friends||[]).forEach(function(f){cur['m:'+f.n]=f.u|0;if(seenU&&(f.u|0)>(seenU['m:'+f.n]|0))toast('💬 '+f.n+' : '+(f.lm||'nouveau message'),function(){open(f.n)})});
      (r.incoming||[]).forEach(function(n){cur['r:'+n]=1;if(seenU&&!seenU['r:'+n])toast('📩 '+n+' veut être ton pote',function(){open()})});seenU=cur}).catch(function(){})}
  function open(w){if(typeof window.potesOpen==='function'){window.potesOpen(w);return}location.href='potes.html'+(w?'?with='+encodeURIComponent(w):'')}
  setTimeout(social,2500);setInterval(social,20000);document.addEventListener('visibilitychange',function(){if(document.visibilityState==='visible')ping()});
})();
