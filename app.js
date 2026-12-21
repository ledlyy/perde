{
const C = window.SITE_CONFIG || {};
const $ = id => document.getElementById(id);

/* ---------- Ad, iletişim ve saklama yeri ---------- */
const AD = (C.uygulamaAdi || 'Perde').trim();
document.querySelectorAll('[data-ad]').forEach(e => { e.textContent = AD; });
document.title = `${AD} · Demo sürüm`;
if (C.iletisimEposta) document.querySelectorAll('[data-iletisim]').forEach(e => { e.textContent = C.iletisimEposta; e.href = 'mailto:' + C.iletisimEposta; });
if (C.saklamaYeri) document.querySelectorAll('[data-saklama]').forEach(e => { e.textContent = C.saklamaYeri; });
$('yil').textContent = new Date().getFullYear();
const link = (sel, url) => document.querySelectorAll(sel).forEach(e => { if (url) e.href = url; else e.hidden = true; });
link('[data-sponsor]', C.githubSponsor);
link('[data-depo]', C.githubDepo);

/* ---------- Kayıt formu ---------- */
const form = $('katil'), durum = $('durum'), btn = $('gonder');
const yaz = (msg, tur) => { durum.textContent = msg; durum.className = 'durum ' + (tur || ''); };
const EPOSTA = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

async function gonder(v){
  const yol = C.kayitYontemi || 'yok';
  if (yol === 'formspree'){
    const fd = new FormData(); fd.append('eposta', v.eposta); fd.append('platform', v.platform); fd.append('seviye', v.seviye); fd.append('onay', 'evet');
    const r = await fetch(C.formspreeAdresi, { method:'POST', body:fd, headers:{ Accept:'application/json' } });
    if (!r.ok) throw new Error('sunucu');
    return true;
  }
  if (yol === 'google-form'){
    const g = C.googleForm || {}; const p = new URLSearchParams();
    p.append(g.epostaAlani, v.eposta);
    if (g.platformAlani && v.platform) p.append(g.platformAlani, v.platform);
    if (g.seviyeAlani && v.seviye) p.append(g.seviyeAlani, v.seviye);
    // Google Formlar yanıtı okumaya izin vermez; istek gider ama sonucu göremeyiz.
    await fetch(g.adres, { method:'POST', mode:'no-cors', body:p });
    return true;
  }
  if (yol === 'netlify'){
    const p = new URLSearchParams({ 'form-name':'demo-surum', eposta:v.eposta, platform:v.platform, seviye:v.seviye, onay:'evet' });
    const r = await fetch('/', { method:'POST', headers:{ 'Content-Type':'application/x-www-form-urlencoded' }, body:p });
    if (!r.ok) throw new Error('sunucu');
    return true;
  }
  return false; // "yok": hiçbir yere gönderilmez
}

form.addEventListener('submit', async e => {
  e.preventDefault();
  const v = { eposta:$('eposta').value.trim(), platform:$('platform').value, seviye:$('seviye').value };
  if (!EPOSTA.test(v.eposta)){ yaz('E-posta adresini kontrol eder misin? Örnek: ornek@eposta.com', 'hata'); $('eposta').focus(); return; }
  if (!$('onay').checked){ yaz('Haber verebilmemiz için izin kutusunu işaretlemen gerekiyor.', 'hata'); $('onay').focus(); return; }
  if ($('_gotcha').value){ form.reset(); yaz('Kaydın alındı, teşekkürler!', 'ok'); return; } // spam botu
  btn.disabled = true; yaz('Gönderiliyor…', 'bilgi');
  try {
    const gitti = await gonder(v);
    if (!gitti){ yaz('Bu form henüz bir kayıt servisine bağlanmadı, adresin kaydedilmedi.', 'bilgi'); return; }
    form.reset();
    yaz(`Kaydın alındı! Demo bağlantısı birkaç dakika içinde ${v.eposta} adresine gelecek. Gelmezse spam klasörüne bak.`, 'ok');
  } catch(err){
    yaz('Şu an gönderemedik. Bağlantını kontrol edip biraz sonra yeniden dener misin?', 'hata');
  } finally { btn.disabled = false; }
});

/* ---------- Saz sapı önizlemesi ---------- */
const EZGI = '7 10 10 10 10/2 7 4/2 | 10 7 7/2 4 7 2 0/2 | 2 4 7 10 7/2 2 4/2 | 2 0 0/2 0/2 -/3';
const HIZ = 116, E = 30 / HIZ;                     // bir sekizlik, saniye
const R = [1,18/17,12/11,9/8,81/68,27/22,81/64,4/3,24/17,16/11,3/2,27/17,18/11,27/16,16/9,32/17,64/33,2];
const MAXP = 17;
const ADLAR = [['Do',''],['Do','yarım diyez'],['Do','diyez'],['Re','yarım bemol'],['Re',''],['Re','yarım diyez'],['Mi','bemol'],['Mi','yarım bemol'],['Mi',''],['Fa','yarım bemol'],['Fa',''],['Fa','yarım diyez'],['Fa','diyez'],['Sol','yarım bemol'],['Sol',''],['Sol','yarım diyez'],['Sol','diyez'],['La','yarım bemol'],['La',''],['La','yarım diyez'],['Si','bemol'],['Si','yarım bemol'],['Si',''],['Do','yarım bemol']];
const isim = p => { const c = 900 + 1200*Math.log2(R[p]); const i = ((Math.round(c/50)%24)+24)%24; return { ad:ADLAR[i][0], ek:ADLAR[i][1], mik:i%2===1 }; };

const notes = []; let t = 0;
for (const tok of EZGI.split(/\s+/)){
  if (tok === '|') continue;
  const [p, d] = tok.split('/'); const sure = +(d || 1);
  if (p !== '-') notes.push({ p:+p, t, d:sure });
  t += sure;
}
const LEN = t + 4;                                   // ezgi + kısa ara

/* Dikey sap: perdeler yukarıdan aşağı */
const Y0 = 70, Y1 = 620, XL = 58, XR = 142;
const fy = p => Y0 + (Y1 - Y0 - 16) * (1 - 1/R[p]) / (1 - 1/R[MAXP]);
const ny = p => p === 0 ? Y0 - 12 : fy(p) - Math.min(12, (fy(p) - fy(p-1)) * .45);
const NX = 78;                                       // alt tel
(function ciz(){
  let s = `<defs>
    <linearGradient id="ah" x1="0" x2="1"><stop offset="0" stop-color="#4e2812"/><stop offset=".5" stop-color="#8a4c27"/><stop offset="1" stop-color="#4e2812"/></linearGradient>
    <radialGradient id="gl"><stop offset="0" stop-color="#ffd76a" stop-opacity=".95"/><stop offset=".4" stop-color="#ffb52e" stop-opacity=".4"/><stop offset="1" stop-color="#ff9a1f" stop-opacity="0"/></radialGradient>
  </defs>`;
  s += `<path d="M66 ${Y0-6} L70 0 L130 0 L134 ${Y0-6} Z" fill="#3a1c0b"/>`;
  for (let i=0;i<4;i++){ const y = 10 + i*13; s += `<ellipse cx="56" cy="${y}" rx="9" ry="5" fill="#2b1407"/><ellipse cx="144" cy="${y+6}" rx="9" ry="5" fill="#2b1407"/>`; }
  s += `<rect x="${XL}" y="${Y0}" width="${XR-XL}" height="${Y1-Y0+30}" fill="url(#ah)"/>`;
  s += `<rect x="${XL-2}" y="${Y0-6}" width="${XR-XL+4}" height="6" fill="#efe3c6"/>`;
  for (let p=1;p<=MAXP;p++){
    const y = fy(p), m = isim(p).mik;
    s += `<line x1="${XL}" y1="${y}" x2="${XR}" y2="${y}" stroke="#efe0bd" stroke-width="${m?1:1.8}" opacity="${m?.7:.95}"/>`;
    s += `<text x="${XL-8}" y="${y - (y-fy(p-1))/2 + 4}" text-anchor="end" font-family="Rubik,sans-serif" font-weight="700" font-size="${m?10:13}" fill="${m?'#3cc6b4':'#f7ead3'}" opacity=".85">${p}</text>`;
  }
  [[74,82],[96,104],[115,121,127]].forEach((g,i) => g.forEach((x,j) => { s += `<line x1="${x}" y1="${Y0-6}" x2="${x}" y2="${Y1+30}" stroke="${i===2&&j===2?'#b9a27a':'#e8e3d8'}" stroke-width="${i===0?1.2:.9}"/>`; }));
  s += `<text x="78" y="${Y0-14}" text-anchor="middle" font-family="Rubik,sans-serif" font-size="9" fill="#d8bfa4">alt</text>`;
  s += `<g id="fx"></g>`;
  $('sap').innerHTML = s;
})();

let son = -2;
function sapFx(now){
  let ci = -1;
  for (let i=0;i<notes.length;i++){ if (notes[i].t <= now) ci = i; else break; }
  if (ci === son) return ci;
  son = ci;
  let s = '';
  const gelen = [];
  for (let j=ci+1;j<notes.length && gelen.length<2;j++){ const n = notes[j]; if (!gelen.some(q=>q.p===n.p) && !(ci>=0 && n.p===notes[ci].p)) gelen.push(n); }
  gelen.reverse().forEach((n,k) => { s += `<g opacity="${gelen.length===2&&k===0?.35:.6}"><circle cx="${NX}" cy="${ny(n.p)}" r="10" fill="#22090a" stroke="#f7ead3" stroke-opacity=".5"/><text x="${NX}" y="${ny(n.p)+4}" text-anchor="middle" font-family="Rubik,sans-serif" font-weight="700" font-size="11" fill="#f7ead3">${n.p}</text></g>`; });
  if (ci >= 0 && now < notes[ci].t + notes[ci].d + 1){
    const n = notes[ci], y = ny(n.p);
    s += `<circle cx="${NX}" cy="${y}" r="34" fill="url(#gl)"/><circle cx="${NX}" cy="${y}" r="12" fill="#ffc83d" stroke="#fff3c4" stroke-width="1.4"/><text x="${NX}" y="${y+4.5}" text-anchor="middle" font-family="Rubik,sans-serif" font-weight="700" font-size="12" fill="#3a1205">${n.p}</text>`;
    const nm = isim(n.p);
    $('nAd').textContent = nm.ad;
    $('nAlt').textContent = `${nm.ek ? nm.ek + ' · ' : ''}${n.p === 0 ? 'boş tel' : n.p + '. perde'}`;
    if (sesAcik) cal(220 * R[n.p], n.d * E);
  }
  $('fx').innerHTML = s;
  return ci;
}

/* Ses: Karplus-Strong ile tezene vuruşu (yalnızca düğmeye basınca) */
let ac = null, out = null, sesAcik = false; const cache = new Map();
function ks(f, sure){
  const sr = ac.sampleRate, n = Math.floor(sr*sure), buf = ac.createBuffer(1,n,sr), o = buf.getChannelData(0);
  for (const det of [-3, 3.5]){
    const P = sr/(f*2**(det/1200)); const N = Math.max(2, Math.round(P)); const line = new Float32Array(N);
    let lp = 0; for (let i=0;i<N;i++){ lp = lp*.25 + (Math.random()*2-1)*.75; line[i] = lp; }
    let i = 0; const dec = Math.pow(.42, 1/(f*1.6));
    for (let s=0;s<n;s++){ const cur = line[i], nx = line[(i+1)%N]; line[i] = (cur+nx)*.5*dec; o[s] += cur*.5; i = (i+1)%N; }
  }
  return buf;
}
function sesKur(){
  ac = new (window.AudioContext || window.webkitAudioContext)();
  const hp = ac.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 110;
  const pk = ac.createBiquadFilter(); pk.type = 'peaking'; pk.frequency.value = 380; pk.Q.value = 1.2; pk.gain.value = 4;
  const cmp = ac.createDynamicsCompressor(); cmp.threshold.value = -16; cmp.ratio.value = 3;
  out = ac.createGain(); out.gain.value = .8;
  out.connect(hp); hp.connect(pk); pk.connect(cmp); cmp.connect(ac.destination);
}
function cal(f, sure){
  if (!ac) return;
  const k = f.toFixed(2); if (!cache.has(k)) cache.set(k, ks(f, 2));
  const now = ac.currentTime, src = ac.createBufferSource(), g = ac.createGain();
  src.buffer = cache.get(k); g.gain.setValueAtTime(.9, now);
  const bit = now + Math.max(.2, sure); g.gain.setValueAtTime(.9, bit); g.gain.exponentialRampToValueAtTime(.001, bit + .1);
  src.connect(g); g.connect(out); src.start(now); src.stop(bit + .15);
}
$('ses').addEventListener('click', () => {
  try {
    if (!ac) sesKur();
    sesAcik = !sesAcik;
    if (sesAcik && ac.resume) ac.resume();
    $('ses').textContent = sesAcik ? 'Sesi kapat' : 'Sesi aç';
    $('ses').setAttribute('aria-pressed', String(sesAcik));
    if (sesAcik && azHareket) bas = performance.now(), dongu();
  } catch(err){ $('ses').textContent = 'Ses açılamadı'; }
});

/* Döngü */
const azHareket = matchMedia('(prefers-reduced-motion: reduce)').matches;
let bas = performance.now(), raf = 0;
function dongu(){
  const now = ((performance.now() - bas)/1000) / E;
  if (now > LEN){ bas = performance.now(); son = -2; }
  sapFx(now % LEN);
  if (!azHareket || sesAcik) raf = requestAnimationFrame(dongu);
}
if (azHareket) sapFx(notes[3].t); else raf = requestAnimationFrame(dongu);
document.addEventListener('visibilitychange', () => { if (document.hidden){ cancelAnimationFrame(raf); } else if (!azHareket || sesAcik){ bas = performance.now(); son = -2; raf = requestAnimationFrame(dongu); } });
}
