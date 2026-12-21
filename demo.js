{
/* ================================================================
   PERDE · Tarayıcı demosu
   30 türkü, 7 çalgı. Ses tarayıcıda sentezlenir (dosya indirilmez).
   ================================================================ */
const $ = id => document.getElementById(id);
const kok = $('dene');
if (kok && Array.isArray(window.EZGILER)) {

const AZ = matchMedia('(prefers-reduced-motion: reduce)');
const kac = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));

/* ---------- Perde dizisi (Yalçın Tura, bir oktavda 17 perde) ---------- */
const R = [1,18/17,12/11,9/8,81/68,27/22,81/64,4/3,24/17,16/11,3/2,27/17,18/11,27/16,16/9,32/17,64/33,2];
const UST = [1,2,3,4,6,7].map(i => 2*R[i]);
const oran = p => p <= 17 ? R[p] : UST[p-18];
const cent = p => 1200*Math.log2(oran(p));
const AD24 = [['Do',''],['Do','yarım diyez'],['Do','diyez'],['Re','yarım bemol'],['Re',''],['Re','yarım diyez'],['Mi','bemol'],['Mi','yarım bemol'],['Mi',''],['Fa','yarım bemol'],['Fa',''],['Fa','yarım diyez'],['Fa','diyez'],['Sol','yarım bemol'],['Sol',''],['Sol','yarım diyez'],['Sol','diyez'],['La','yarım bemol'],['La',''],['La','yarım diyez'],['Si','bemol'],['Si','yarım bemol'],['Si',''],['Do','yarım bemol']];
const AD12 = [['Do',''],['Do','diyez'],['Re',''],['Mi','bemol'],['Mi',''],['Fa',''],['Fa','diyez'],['Sol',''],['Sol','diyez'],['La',''],['Si','bemol'],['Si','']];

/* ---------- Çalgılar ---------- */
const CALGI = {
  baglama: { ad:'Bağlama',  tur:'sap',     taban:220, tet:false, ses:'tezene', not:'Uzun sap, alt tel La. Perdeler Tura dizisinde, koma perdeleri dahil.' },
  cura:    { ad:'Cura',     tur:'sap',     taban:440, tet:false, ses:'cura',   not:'Bağlama ailesinin en küçüğü, bir oktav tiz ve parlak.' },
  ud:      { ad:'Ud',       tur:'perdesiz',taban:220, tet:false, ses:'ud',     not:'Perdesiz sap: parmak konumu ezginin perdesine göre kayar.' },
  gitar:   { ad:'Gitar',    tur:'sap',     taban:220, tet:true,  ses:'gitar',  not:'Eşit perdeler: koma perdeleri en yakın yarım sese yuvarlanır.' },
  kemence: { ad:'Kemençe',  tur:'perdesiz',taban:440, tet:false, ses:'yay',    not:'Karadeniz kemençesi, yayla çalınır; ses sürer, titreşir.' },
  kanun:   { ad:'Kanun',    tur:'kanun',   taban:440, tet:false, ses:'kanun',  not:'Her notanın kendi teli var; koma sesler mandalla bulunur.' },
  ney:     { ad:'Ney',      tur:'ney',     taban:440, tet:false, ses:'nefes',  not:'Kamış ney, nefesle çalınır. Delik görünümü temsilidir.' }
};
const RUH = { neseli:'Neşeli', huzunlu:'Hüzünlü', oyun:'Oyun havası', cocuk:'Çocuklar için' };

function notaBilgi(c, p){
  const ce = cent(p);
  if (c.tet){
    const y = Math.round(ce/100); const i = ((y + 9) % 12 + 12) % 12;
    return { ad:AD12[i][0], ek:AD12[i][1], koma:false, hz:c.taban*2**(y/12), konum:1-2**(-y/12), etiket:`${y}. perde`, y };
  }
  const i = ((Math.round((900+ce)/50) % 24) + 24) % 24;
  const hz = c.taban*oran(p);
  return { ad:AD24[i][0], ek:AD24[i][1], koma:i%2===1, hz, konum:1-1/oran(p), etiket: p===0 ? 'boş tel' : `${p}. perde`, y:p };
}

/* ---------- Nota metni ---------- */
function coz(txt){
  const notes=[], bars=[]; let t=0;
  for (const tok of (txt.match(/\||[^\s|]+/g)||[])){
    if (tok==='|'){ bars.push(t); continue; }
    const m = tok.match(/^(-|\d{1,2})(?:\/(\d+(?:\.\d+)?))?$/); if (!m) continue;
    const d = +(m[2]||1);
    if (m[1] !== '-') notes.push({ p:+m[1], t, d });
    t += d;
  }
  return { notes, bars, len:t };
}

/* ---------- Ses ---------- */
let ac=null, cikis=null, sesAcik=true; const tampon = new Map();
function sesKur(){
  if (ac) return;
  ac = new (window.AudioContext||window.webkitAudioContext)();
  const hp=ac.createBiquadFilter(); hp.type='highpass'; hp.frequency.value=90;
  const cmp=ac.createDynamicsCompressor(); cmp.threshold.value=-18; cmp.ratio.value=3;
  const cv=ac.createConvolver(); const sr=ac.sampleRate, n=sr*1.4, ir=ac.createBuffer(2,n,sr);
  for (let ch=0;ch<2;ch++){ const d=ir.getChannelData(ch); for(let i=0;i<n;i++) d[i]=(Math.random()*2-1)*Math.pow(1-i/n,3); }
  cv.buffer=ir; const islak=ac.createGain(); islak.gain.value=.18;
  cikis=ac.createGain(); cikis.gain.value=.8;
  cikis.connect(hp); hp.connect(cmp); hp.connect(cv); cv.connect(islak); islak.connect(cmp); cmp.connect(ac.destination);
}
function ks(f, sure, parlak, sonum){
  const key = `${f.toFixed(2)}|${parlak}|${sonum}`; if (tampon.has(key)) return tampon.get(key);
  const sr=ac.sampleRate, n=Math.floor(sr*sure), buf=ac.createBuffer(1,n,sr), o=buf.getChannelData(0);
  for (const det of [-3, 3.5]){
    const N=Math.max(2, Math.round(sr/(f*2**(det/1200)))), line=new Float32Array(N);
    let lp=0; for(let i=0;i<N;i++){ lp = lp*(1-parlak) + (Math.random()*2-1)*parlak; line[i]=lp; }
    let i=0; const dec=Math.pow(sonum, 1/(f*1.6));
    for (let s=0;s<n;s++){ const a=line[i], b=line[(i+1)%N]; line[i]=(a+b)*.5*dec; o[s]+=a*.5; i=(i+1)%N; }
  }
  tampon.set(key, buf); return buf;
}
function cal(c, hz, t, sure){
  if (!ac || !sesAcik) return;
  const g=ac.createGain(); g.connect(cikis);
  const son = t + Math.max(.12, sure);
  if (c.ses==='yay' || c.ses==='nefes'){
    const yay = c.ses==='yay';
    const o1=ac.createOscillator(); o1.type = yay ? 'sawtooth' : 'sine'; o1.frequency.value=hz;
    const o2=ac.createOscillator(); o2.type = yay ? 'square' : 'triangle'; o2.frequency.value=hz*(yay?1:2);
    const g2=ac.createGain(); g2.gain.value = yay ? .12 : .18;
    const lp=ac.createBiquadFilter(); lp.type='lowpass'; lp.frequency.value = yay ? 2600 : 3200; lp.Q.value = yay ? 1.5 : .7;
    const lfo=ac.createOscillator(); lfo.frequency.value = yay ? 5.6 : 4.8; const lg=ac.createGain(); lg.gain.value = hz*(yay?.006:.004);
    lfo.connect(lg); lg.connect(o1.frequency); lg.connect(o2.frequency);
    o1.connect(lp); o2.connect(g2); g2.connect(lp); lp.connect(g);
    const v = yay ? .22 : .3;
    g.gain.setValueAtTime(0,t); g.gain.linearRampToValueAtTime(v, t+(yay?.05:.08)); g.gain.setValueAtTime(v*.85, son-.02); g.gain.exponentialRampToValueAtTime(.001, son+.12);
    if (!yay){ // nefes sesi
      const nb=ac.createBuffer(1, ac.sampleRate*.4, ac.sampleRate), d=nb.getChannelData(0); for(let i=0;i<d.length;i++) d[i]=(Math.random()*2-1)*(1-i/d.length);
      const ns=ac.createBufferSource(); ns.buffer=nb; const bp=ac.createBiquadFilter(); bp.type='bandpass'; bp.frequency.value=hz*2; bp.Q.value=2; const ng=ac.createGain(); ng.gain.value=.08;
      ns.connect(bp); bp.connect(ng); ng.connect(cikis); ns.start(t);
    }
    [o1,o2,lfo].forEach(o=>{ o.start(t); o.stop(son+.2); });
    return;
  }
  const ayar = { tezene:[.75,.42], cura:[.85,.35], ud:[.55,.3], gitar:[.45,.5], kanun:[.9,.25] }[c.ses];
  const src=ac.createBufferSource(); src.buffer=ks(hz, 2.2, ayar[0], ayar[1]);
  let hedef=g;
  if (c.ses==='gitar' || c.ses==='ud'){ const lp=ac.createBiquadFilter(); lp.type='lowpass'; lp.frequency.value = c.ses==='ud'?2200:3000; lp.connect(g); hedef=lp; }
  src.connect(hedef);
  g.gain.setValueAtTime(.9,t); g.gain.setValueAtTime(.9, son+.05); g.gain.exponentialRampToValueAtTime(.001, son+(c.ses==='kanun'?.6:.12));
  src.start(t); src.stop(son+.7);
}

/* ---------- Durum ---------- */
const ezg = window.EZGILER.map((e,i) => ({ ...e, i, c: coz(e.notalar) }));
let secili = ezg[0], filtre = 'hepsi', arama = '';
let hizK = 1, dongu = true, calisiyor = false, konum = 0, t0 = 0, sonPlan = 0, sonIdx = -2, raf = 0, plan = 0;
const E = () => 30/(secili.hiz*hizK);          // bir sekizlik, saniye
const C = () => CALGI[secili.calgi];

/* ---------- Liste ---------- */
const liste = $('dListe'), filtreler = $('dFiltre');
const FILTRE = [['hepsi','Hepsi'], ...Object.entries(RUH), ...Object.entries(CALGI).map(([k,v])=>[k,v.ad])];
filtreler.innerHTML = FILTRE.map(([k,ad]) => `<button type="button" class="chip" data-f="${k}" aria-pressed="${k==='hepsi'}">${kac(ad)}</button>`).join('');
function listeCiz(){
  const q = arama.toLocaleLowerCase('tr');
  const gor = ezg.filter(e => (filtre==='hepsi' || e.ruh===filtre || e.calgi===filtre) && (!q || e.ad.toLocaleLowerCase('tr').includes(q) || CALGI[e.calgi].ad.toLocaleLowerCase('tr').includes(q)));
  liste.innerHTML = gor.length ? gor.map((e,k) => `
    <button type="button" class="kart" data-i="${e.i}" aria-pressed="${e===secili}" style="--k:${Math.min(k,12)}">
      <img src="img/${e.calgi}.webp" alt="" loading="lazy" width="64" height="54">
      <span class="kb"><b>${kac(e.ad)}</b><small>${kac(CALGI[e.calgi].ad)} · ${kac(RUH[e.ruh])} · ${e.zorluk==='kolay'?'Kolay':'Orta'}</small></span>
      <span class="oynat" aria-hidden="true"></span>
    </button>`).join('') : '<p class="bos">Bu aramaya uyan türkü yok.</p>';
  $('dSay').textContent = `${gor.length} türkü`;
}
filtreler.addEventListener('click', e => { const b=e.target.closest('.chip'); if(!b) return; filtre=b.dataset.f; [...filtreler.children].forEach(x=>x.setAttribute('aria-pressed', x===b)); listeCiz(); });
$('dAra').addEventListener('input', e => { arama=e.target.value.trim(); listeCiz(); });
liste.addEventListener('click', e => {
  const b=e.target.closest('.kart'); if(!b) return;
  sec(ezg[+b.dataset.i], true);
  if (matchMedia('(max-width: 999px)').matches) $('dSahne').scrollIntoView({ behavior: AZ.matches?'auto':'smooth', block:'start' });
});

/* ---------- Görsel: sap / kanun / ney ---------- */
const svg = $('dGorsel');
let geo = null;
function gorselCiz(){
  const c = C(), notes = secili.c.notes;
  const ust = Math.max(...notes.map(n => notaBilgi(c,n.p).y));
  const W = 1000, H = 180;
  let s = `<defs>
    <linearGradient id="dAg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9a5a30"/><stop offset=".5" stop-color="#7b4322"/><stop offset="1" stop-color="#4e2812"/></linearGradient>
    <radialGradient id="dGl"><stop offset="0" stop-color="#ffd76a" stop-opacity=".95"/><stop offset=".35" stop-color="#ffb52e" stop-opacity=".45"/><stop offset="1" stop-color="#ff9a1f" stop-opacity="0"/></radialGradient>
  </defs>`;
  if (c.tur==='sap' || c.tur==='perdesiz'){
    const sonP = c.tet ? Math.max(12, ust+2) : Math.min(23, Math.max(12, ust+2));
    const sonK = c.tet ? 1-2**(-sonP/12) : 1-1/oran(sonP);
    const x0 = 70, x1 = W-30, xK = k => x0 + (x1-x0)*(k/sonK);
    const y0 = 52, y1 = 148, tel = [72, 100, 128];
    s += `<rect x="${x0-14}" y="${y0-14}" width="${x1-x0+14}" height="${y1-y0+28}" rx="10" fill="url(#dAg)"/>`;
    s += `<rect x="${x0-16}" y="${y0-16}" width="10" height="${y1-y0+32}" rx="3" fill="#efe3c6"/>`;
    const per = [];
    if (c.tur==='sap'){
      for (let p=1; p<=sonP; p++){
        const k = c.tet ? 1-2**(-p/12) : 1-1/oran(p); const x=xK(k); const koma = !c.tet && [2,5,9,12,16,19].includes(p);
        s += `<line x1="${x}" y1="${y0-14}" x2="${x}" y2="${y1+14}" stroke="#efe0bd" stroke-width="${koma?1.2:2.4}" opacity="${koma?.6:.95}"/>`;
        per.push([p, x, koma]);
      }
      per.forEach(([p,x,koma],j) => { const xp = j? per[j-1][1] : x0-6; s += `<text x="${(x+xp)/2}" y="${y0-24}" text-anchor="middle" font-family="Rubik,sans-serif" font-weight="700" font-size="${koma?13:17}" fill="${koma?'#3cc6b4':'#f7ead3'}" opacity=".9">${p}</text>`; });
    } else {
      s += `<text x="${(x0+x1)/2}" y="${y0-24}" text-anchor="middle" font-family="Rubik,sans-serif" font-size="15" fill="#d8bfa4">perdesiz sap: parmak sürekli kayar</text>`;
    }
    tel.forEach((y,i) => { s += `<line x1="${x0-16}" y1="${y}" x2="${x1}" y2="${y}" stroke="#e8e3d8" stroke-width="${i===0?2.2:1.6}" opacity=".85"/>`; });
    s += `<g id="dIz"></g><g id="dFx"></g>`;
    geo = { tip:'sap', x:p => { const b=notaBilgi(c,p); return p===0 ? x0-8 : xK(b.konum) - (c.tur==='sap' ? 14 : 0); }, y:() => tel[0], dok: (px) => {
      let en=0, ed=1e9; for (let p=0;p<=23;p++){ const x=geo.x(p); if (x > x1) break; const d=Math.abs(x-px); if(d<ed-.5){ed=d;en=p;} } return en; } };
  } else if (c.tur==='kanun'){
    const dogal = [0,3,4,7,10,11,14,17,20,21,23];
    const x0=60, x1=W-40, dx=(x1-x0)/(dogal.length-1);
    s += `<rect x="20" y="24" width="${W-40}" height="140" rx="12" fill="#e9d6b4"/><rect x="20" y="24" width="${W-40}" height="140" rx="12" fill="none" stroke="#7b4322" stroke-width="6"/>`;
    dogal.forEach((p,i) => { const x=x0+i*dx; const b=notaBilgi(c,p);
      s += `<line x1="${x}" y1="36" x2="${x}" y2="152" stroke="#6b4a2a" stroke-width="2"/><line x1="${x+5}" y1="36" x2="${x+5}" y2="152" stroke="#6b4a2a" stroke-width="1.2" opacity=".7"/>`;
      s += `<text x="${x+2}" y="178" text-anchor="middle" font-family="Rubik,sans-serif" font-size="14" fill="#d8bfa4">${kac(b.ad)}</text>`; });
    s += `<g id="dIz"></g><g id="dFx"></g>`;
    const enYakin = p => { let en=0, ed=1e9; dogal.forEach((q,i)=>{ const d=Math.abs(cent(q)-cent(p)); if(d<ed){ed=d;en=i;} }); return en; };
    geo = { tip:'kanun', x:p => x0+enYakin(p)*dx+2, y:() => 94, dok: px => dogal[Math.max(0,Math.min(dogal.length-1, Math.round((px-x0)/dx)))] };
  } else {
    const x0=40, x1=W-40;
    s += `<rect x="${x0}" y="74" width="${x1-x0}" height="40" rx="20" fill="#c9a46a"/><rect x="${x0}" y="74" width="${x1-x0}" height="40" rx="20" fill="none" stroke="#8a6232" stroke-width="3"/>`;
    for (let i=1;i<9;i++){ const x=x0+i*(x1-x0)/9; s += `<line x1="${x}" y1="74" x2="${x}" y2="114" stroke="#8a6232" stroke-width="2" opacity=".6"/>`; }
    const delik = [520,590,660,760,830,900];
    delik.forEach((x,i) => { s += `<circle class="dl" data-d="${i}" cx="${x}" cy="94" r="11" fill="#2b1407"/>`; });
    s += `<text x="${(x0+x1)/2}" y="160" text-anchor="middle" font-family="Rubik,sans-serif" font-size="15" fill="#d8bfa4">delikler temsili: ses tizleştikçe açılır</text>`;
    s += `<g id="dIz"></g><g id="dFx"></g>`;
    geo = { tip:'ney', x:p => 520 + Math.min(1, cent(p)/1200)*380, y:() => 94, dok: px => [0,2,4,7,10,12,14,17][Math.max(0,Math.min(7, Math.round((px-470)/60)))] };
  }
  svg.setAttribute('viewBox', `0 0 ${W} ${H+10}`);
  svg.innerHTML = s;
}
svg.addEventListener('pointerdown', e => {
  if (!geo) return;
  const r = svg.getBoundingClientRect(), vb = svg.viewBox.baseVal;
  const px = (e.clientX - r.left) * vb.width / r.width;
  dokun(geo.dok(px));
});

function dokun(p){
  sesKur(); ac.resume && ac.resume();
  const c=C(), b=notaBilgi(c,p);
  cal(c, b.hz, ac.currentTime+.01, .5);
  isik({ p, t:0, d:2 }, true);
  const pad = $('dPad').querySelector(`[data-p="${p}"]`); if (pad){ pad.classList.remove('vur'); void pad.offsetWidth; pad.classList.add('vur'); }
}

function isik(n, elle){
  const c=C(), b=notaBilgi(c, n.p), fx=$('dFx'); if(!fx) return;
  const x=geo.x(n.p), y=geo.y();
  let s='';
  if (geo.tip==='kanun') s += `<line x1="${x}" y1="36" x2="${x}" y2="152" stroke="#ffc83d" stroke-width="5"/>`;
  if (geo.tip==='ney'){ const acik = Math.round(Math.min(1, cent(n.p)/1200)*6); svg.querySelectorAll('.dl').forEach((d,i)=> d.setAttribute('fill', i < 6-acik ? '#2b1407' : '#ffc83d')); }
  s += `<circle cx="${x}" cy="${y}" r="46" fill="url(#dGl)" class="glw"/>`;
  s += `<g transform="translate(${x} ${y})"><g class="pop"><circle r="15" fill="#ffc83d" stroke="#fff3c4" stroke-width="2"/><text y="5.5" text-anchor="middle" font-family="Rubik,sans-serif" font-weight="700" font-size="15" fill="#3a1205">${b.y}</text></g></g>`;
  fx.innerHTML = s;
  $('dNota').textContent = b.ad; $('dNotaEk').textContent = `${b.ek ? b.ek+' · ' : ''}${geo.tip==='sap' ? b.etiket : geo.tip==='kanun' ? (b.koma ? 'mandallı tel' : 'tel') : (geo.tip==='ney' ? 'nefes' : 'konum')}`;
  $('dKoma').hidden = !b.koma;
  const nb = $('dNotaKutu'); nb.classList.remove('pop2'); void nb.offsetWidth; nb.classList.add('pop2');
  const img = $('dImg'); img.classList.remove('titre'); void img.offsetWidth; img.classList.add('titre');
}

/* ---------- Nota şeridi (canvas) ---------- */
const cv = $('dSerit'), cx = cv.getContext('2d'); let W=0,H=0,dpr=1;
const boyut = () => { dpr=Math.min(3,devicePixelRatio||1); W=cv.clientWidth; H=cv.clientHeight; cv.width=W*dpr; cv.height=H*dpr; seritCiz(konum); };
const roSerit = new ResizeObserver(boyut); roSerit.observe(cv);
function seritCiz(now){
  if (!W) return;
  cx.setTransform(dpr,0,0,dpr,0,0); cx.clearRect(0,0,W,H);
  const c=C(), N=secili.c.notes, px = Math.max(26, W/16), ox = W*.28;
  const ys = N.map(n=>notaBilgi(c,n.p).y), lo=Math.min(...ys), hi=Math.max(...ys,lo+1);
  const yP = y => H-16 - (y-lo)/(hi-lo)*(H-40);
  cx.strokeStyle='rgba(247,234,211,.12)'; cx.lineWidth=1;
  for (const b of secili.c.bars){ const x=ox+(b-now)*px; if(x>0&&x<W){ cx.beginPath(); cx.moveTo(x,6); cx.lineTo(x,H-6); cx.stroke(); } }
  cx.font = `700 ${Math.round(Math.min(15, px*.5))}px Rubik,sans-serif`; cx.textAlign='center'; cx.textBaseline='middle';
  N.forEach((n,i) => {
    const x=ox+(n.t-now)*px, w=Math.max(10, n.d*px-4); if (x+w<0||x>W) return;
    const y=yP(ys[i]), on=now>=n.t&&now<n.t+n.d, past=now>=n.t+n.d;
    cx.fillStyle = on ? '#ffc83d' : past ? 'rgba(247,234,211,.18)' : 'rgba(247,234,211,.55)';
    if (on){ cx.shadowColor='#ffb52e'; cx.shadowBlur=16; }
    const r=8; cx.beginPath(); cx.roundRect ? cx.roundRect(x, y-11, w, 22, r) : cx.rect(x,y-11,w,22); cx.fill(); cx.shadowBlur=0;
    cx.fillStyle = on ? '#3a1205' : '#1d0507'; if (w>16) cx.fillText(String(ys[i]), x+w/2, y+1);
  });
  cx.fillStyle='#ffc83d'; cx.fillRect(ox-1.5, 4, 3, H-8);
  $('dIlerle').style.transform = `scaleX(${Math.max(0,Math.min(1, now/secili.c.len))})`;
}

/* ---------- Oynatma (ileriye bakan zamanlayıcı) ---------- */
function simdi(){ return calisiyor && ac ? konum + (ac.currentTime - t0)/E() : konum; }
function planla(){
  if (!calisiyor) return;
  const N=secili.c.notes, c=C(), ileri = simdi() + .25/E();
  while (true){
    let n = N[plan % N.length]; const tur = Math.floor(plan / N.length);
    if (tur>0 && !dongu) break;
    const tn = n.t + tur*secili.c.len; if (tn > ileri) break;
    const zaman = t0 + (tn - konum)*E();
    if (zaman >= ac.currentTime - .02) cal(c, notaBilgi(c,n.p).hz, Math.max(ac.currentTime, zaman), n.d*E()*.95);
    plan++;
  }
}
function kare(){
  const now = simdi(), L = secili.c.len;
  if (!dongu && now >= L + 1){ dur(); konum = 0; sonIdx=-2; seritCiz(0); return; }
  const yerel = dongu ? now % L : Math.min(now, L);
  const N=secili.c.notes; let ci=-1; for (let i=0;i<N.length;i++){ if (N[i].t <= yerel) ci=i; else break; }
  if (ci!==sonIdx && ci>=0 && yerel < N[ci].t+N[ci].d+.5){ sonIdx=ci; isik(N[ci]); }
  seritCiz(yerel);
  planla();
  raf = requestAnimationFrame(kare);
}
function basla(){
  sesKur(); ac.resume && ac.resume();
  if (konum >= secili.c.len) konum = 0;
  calisiyor = true; t0 = ac.currentTime + .05; sonIdx=-2;
  plan = secili.c.notes.findIndex(n => n.t >= konum); if (plan<0) plan = secili.c.notes.length;
  cancelAnimationFrame(raf); raf = requestAnimationFrame(kare);
  kontrol();
}
function dur(){ if (calisiyor){ konum = simdi() % secili.c.len; } calisiyor=false; cancelAnimationFrame(raf); kontrol(); }
function kontrol(){
  const b=$('dCal'); b.setAttribute('aria-pressed', calisiyor); b.querySelector('span').textContent = calisiyor ? 'Durdur' : 'Çal';
  kok.classList.toggle('caliyor', calisiyor);
}
$('dCal').addEventListener('click', () => calisiyor ? dur() : basla());
$('dBasa').addEventListener('click', () => { const c=calisiyor; dur(); konum=0; sonIdx=-2; seritCiz(0); if(c) basla(); });
$('dDongu').addEventListener('click', e => { dongu=!dongu; e.currentTarget.setAttribute('aria-pressed', dongu); });
$('dSes').addEventListener('click', e => { sesAcik=!sesAcik; e.currentTarget.setAttribute('aria-pressed', !sesAcik); e.currentTarget.querySelector('span').textContent = sesAcik ? 'Ses açık' : 'Sessiz'; });
$('dHiz').addEventListener('input', e => {
  const c = calisiyor; if (c) dur(); hizK = +e.target.value/100; $('dHizDeg').textContent = `%${e.target.value}`; if (c) basla();
});
kok.addEventListener('keydown', e => { if (e.code==='Space' && !/INPUT|TEXTAREA|SELECT|BUTTON/.test(e.target.tagName)){ e.preventDefault(); calisiyor?dur():basla(); } });

/* ---------- Seçim ---------- */
function sec(e, oto){
  const cal2 = calisiyor || oto; dur(); secili=e; konum=0; sonIdx=-2;
  const c=C();
  $('dAd').textContent = e.ad;
  $('dAlt').textContent = `${c.ad} · ${RUH[e.ruh]} · ${e.zorluk==='kolay'?'Kolay':'Orta'} · ${e.hiz} hız`;
  $('dCalgiNot').textContent = c.not;
  const img=$('dImg'); img.src = `img/${e.calgi}.webp`; img.alt = c.ad; img.dataset.c = e.calgi;
  if (!AZ.matches && img.animate) img.animate([{opacity:0, transform:'translateY(18px) scale(.92) rotate(-4deg)'},{opacity:1, transform:'none'}], {duration:520, easing:'cubic-bezier(.2,.8,.2,1)'});
  const st=$('dSahneIc'); if (!AZ.matches && st.animate) st.animate([{opacity:.35},{opacity:1}], {duration:360, easing:'ease-out'});
  gorselCiz();
  const tek = [...new Set(e.c.notes.map(n=>n.p))].sort((a,b)=>a-b);
  $('dPad').innerHTML = tek.map(p => { const b=notaBilgi(c,p); return `<button type="button" class="pad${b.koma?' koma':''}" data-p="${p}">${(c.tur==='kanun'||c.tur==='ney') ? `<b>${kac(b.ad)}${b.koma?'*':''}</b>` : `<b>${b.y}</b><small>${kac(b.ad)}${b.koma?'*':''}</small>`}</button>`; }).join('');
  $('dNota').textContent = '—'; $('dNotaEk').textContent = 'Çal\'a bas ya da sapa dokun'; $('dKoma').hidden = true;
  liste.querySelectorAll('.kart').forEach(k => k.setAttribute('aria-pressed', +k.dataset.i===e.i));
  seritCiz(0);
  if (cal2) basla();
}
$('dPad').addEventListener('click', e => { const b=e.target.closest('.pad'); if(b) dokun(+b.dataset.p); });
$('dRastgele').addEventListener('click', () => { const g=[...liste.querySelectorAll('.kart')]; const h = g.length ? ezg[+g[Math.floor(Math.random()*g.length)].dataset.i] : ezg[Math.floor(Math.random()*ezg.length)]; sec(h, true); });

/* ---------- Görünür olunca beliren öğeler ---------- */
const reveal = new IntersectionObserver(es => es.forEach(en => { if (en.isIntersecting){ en.target.classList.add('gorundu'); reveal.unobserve(en.target); } }), { threshold:.15 });
document.querySelectorAll('[data-reveal]').forEach(el => reveal.observe(el));
document.addEventListener('visibilitychange', () => { if (document.hidden && calisiyor) dur(); });

listeCiz(); sec(ezg[0], false); boyut();
}
}
