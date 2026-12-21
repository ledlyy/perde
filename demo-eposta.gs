/**
 * Demo bağlantısını formu dolduranlara otomatik e-postayla gönderir.
 *
 * Kurulum (ayrıntısı README.md, 2. bölüm):
 *  1. Google Form'un yanıtlarını bir E-Tablo'ya bağla.
 *  2. O E-Tablo'da: Uzantılar > Apps Script. Bu dosyanın tamamını yapıştır.
 *  3. AYAR bölümünü doldur, kaydet.
 *  4. Üstteki işlev listesinden "kurulum" seçip Çalıştır'a bas, izinleri onayla.
 * Bundan sonra her yeni kayıtta e-posta, E-Tablo'nun sahibi olan Gmail hesabından gider.
 */
const AYAR = {
  uygulamaAdi: 'Perde',
  // Demo bağlantıları. Boş bırakılanlar e-postada yer almaz.
  iosBaglantisi: 'https://testflight.apple.com/join/BURAYA_KOD',
  androidBaglantisi: 'https://play.google.com/apps/testing/BURAYA_PAKET_ADI',
  githubDepo: 'https://github.com/ledlyy/perde',
  githubSponsor: 'https://github.com/sponsors/ledlyy',
  // Formdaki soru başlıkları (birebir aynı yazılmalı)
  epostaSorusu: 'E-posta',
  platformSorusu: 'Platform'
};

function kurulum() {
  const ss = SpreadsheetApp.getActive();
  ScriptApp.getProjectTriggers()
    .filter(t => t.getHandlerFunction() === 'kayitGeldi')
    .forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('kayitGeldi').forSpreadsheet(ss).onFormSubmit().create();
}

function kayitGeldi(e) {
  const al = soru => String(((e && e.namedValues && e.namedValues[soru]) || [''])[0]).trim();
  const eposta = al(AYAR.epostaSorusu).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(eposta)) return;

  // Aynı adrese ikinci kez gönderme
  const kayit = PropertiesService.getScriptProperties();
  if (kayit.getProperty('gonderildi:' + eposta)) return;

  const platform = al(AYAR.platformSorusu);
  const satirlar = [];
  if (AYAR.iosBaglantisi && platform !== 'Android') satirlar.push(['iPhone (TestFlight)', AYAR.iosBaglantisi]);
  if (AYAR.androidBaglantisi && platform !== 'iPhone') satirlar.push(['Android', AYAR.androidBaglantisi]);
  if (!satirlar.length) return; // henüz bağlantı yoksa e-posta atma

  const kac = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const ad = AYAR.uygulamaAdi;
  const metin = [
    'Merhaba,', '',
    `${ad} demo sürümüne katıldığın için teşekkürler. İndirme bağlantın:`, '',
    ...satirlar.map(([n, u]) => `${n}: ${u}`), '',
    AYAR.githubDepo ? `Kod açık kaynak: ${AYAR.githubDepo}` : '',
    AYAR.githubSponsor ? `Destek olmak istersen: ${AYAR.githubSponsor}` : '', '',
    'Bu e-postayı demo sürüm formunu doldurduğun için aldın. Kaydının silinmesini istersen bu e-postaya yanıt vermen yeter.'
  ].join('\n');
  const html =
    `<p>Merhaba,</p><p>${kac(ad)} demo sürümüne katıldığın için teşekkürler. İndirme bağlantın:</p>` +
    satirlar.map(([n, u]) => `<p><b>${kac(n)}:</b> <a href="${kac(u)}">${kac(u)}</a></p>`).join('') +
    (AYAR.githubDepo ? `<p>Kod açık kaynak: <a href="${kac(AYAR.githubDepo)}">GitHub</a></p>` : '') +
    (AYAR.githubSponsor ? `<p>Destek olmak istersen: <a href="${kac(AYAR.githubSponsor)}">GitHub Sponsor ol</a></p>` : '') +
    `<p style="color:#777;font-size:13px">Bu e-postayı demo sürüm formunu doldurduğun için aldın. Kaydının silinmesini istersen bu e-postaya yanıt vermen yeter.</p>`;

  MailApp.sendEmail({ to: eposta, subject: `${ad} demo sürüm bağlantın`, body: metin, htmlBody: html, name: ad });
  kayit.setProperty('gonderildi:' + eposta, new Date().toISOString());
}
