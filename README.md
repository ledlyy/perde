# Perde · Demo sürüm sitesi

Tek sayfalık, sade HTML/CSS/JS. Derleme, kurulum ya da sunucu gerekmez. Kod MIT lisanslı (`LICENSE`).

| Dosya | Ne işe yarar |
|---|---|
| `index.html` | Sayfanın kendisi (metinler burada) |
| `style.css` | Görünüm |
| `app.js` | Form gönderimi ve saz sapı önizlemesi |
| `config.js` | **Değiştireceğin ana dosya:** ad, GitHub adresleri, iletişim adresi, kayıt yöntemi |
| `demo-eposta.gs` | Formu dolduranlara demo bağlantısını otomatik gönderen Google Apps Script |
| `LICENSE` | MIT lisansı |

## 1. Adı, GitHub adreslerini ve iletişim adresini yaz

`config.js` içinde:

- `uygulamaAdi`: şimdilik **"Perde"**. Değiştirdiğinde sayfadaki her yerde değişir.
  (`index.html` başındaki `<title>` ve `og:title` satırlarındaki adı da elle değiştir.)
- `githubDepo` ve `githubSponsor`: ledlyy hesabına göre dolu (depo adı `perde`). Boş bırakırsan ilgili düğme gizlenir.
- `iletisimEposta`: silme isteklerinin geleceği adres. `example.com` yer tutucudur, mutlaka değiştir.
- `saklamaYeri`: kayıtları nerede tuttuğun (gizlilik notunda görünür), örneğin `"Google Formlar / Google E-Tablolar"`.

## 2. Kayıtları topla ve demo bağlantısını otomatik gönder (önerilen: Google Formlar)

Statik bir site kendisi e-posta gönderemez. Ücretsiz ve en kolay yol: kayıtlar Google Form'a gider, Google Form'un E-Tablo'suna bağlı küçük bir Apps Script her yeni kayıtta demo bağlantısını kendi Gmail hesabından gönderir.

**Form:**

1. forms.google.com'da yeni boş form aç. Üç **Kısa yanıt** sorusu ekle, başlıkları tam olarak şöyle olsun: `E-posta` (zorunlu), `Platform`, `Seviye`.
2. **Ayarlar > Yanıtlar**: "E-posta adreslerini topla" kapalı, "1 yanıtla sınırla" kapalı olsun (yoksa ziyaretçiden Google girişi ister).
3. **Yanıtlar** sekmesinde E-Tablolar simgesine basıp yanıtları bir tabloya bağla.
4. Üç nokta > **Önceden doldurulmuş bağlantı al**. Her alana bir şey yaz, "Bağlantı al"a bas, bağlantıyı kopyala. İçinde her soru için bir `entry.123456789` kodu görürsün.
5. Bağlantının başı `https://docs.google.com/forms/d/e/UZUN_KOD/viewform` şeklindedir; `viewform` yerine `formResponse` yaz.
6. `config.js`:
   ```js
   kayitYontemi: "google-form",
   googleForm: {
     adres: "https://docs.google.com/forms/d/e/UZUN_KOD/formResponse",
     epostaAlani: "entry.111111111",
     platformAlani: "entry.222222222",
     seviyeAlani: "entry.333333333"
   }
   ```

**Otomatik demo e-postası:**

1. Yanıtların düştüğü E-Tablo'yu aç: **Uzantılar > Apps Script**.
2. `demo-eposta.gs` dosyasının tamamını yapıştır, kaydet.
3. `AYAR` bölümünü doldur: iPhone için TestFlight genel test bağlantısı, Android için Google Play test bağlantısı. Birini boş bırakırsan o platformun satırı e-postada çıkmaz; ikisi de boşsa e-posta gönderilmez.
4. Üstteki işlev listesinden **kurulum**'u seçip **Çalıştır**'a bas, Google'ın izin ekranını onayla. Bu bir kez yapılır.
5. Sitede kendi adresinle bir deneme kaydı yap, e-postanın geldiğini kontrol et.

Bilmen gerekenler:
- E-posta, E-Tablo'nun sahibi olan Gmail hesabından gider. Ücretsiz Gmail hesaplarında Apps Script'in günlük gönderim sınırı var (güncel sınırı Google'ın "Apps Script kotaları" sayfasından kontrol et). Çok kayıt beklersen ayrı bir Gmail hesabı aç.
- Aynı adrese ikinci kez gönderilmez.
- Google gönderimin sonucunu sayfaya bildirmediği için site her zaman "kaydın alındı" der; ilk denemede tabloya bakıp kontrol et.

**Diğer seçenekler (otomatik e-posta yok, sadece kayıt toplar):**

- *Formspree:* formspree.io'da form oluştur, adresi `formspreeAdresi`'ne yaz, `kayitYontemi: "formspree"`. Otomatik yanıt ücretli planlarda; bu durumda demo bağlantısını elle gönderirsin.
- *Netlify Forms:* siteyi Netlify'da yayınlarsan `kayitYontemi: "netlify"`. Kayıtlar Netlify panelinde **Forms** bölümünde görünür.

Her seçenekte gizli bir `_gotcha` alanı spam botlarını eler.

## 3. Açık kaynak ve GitHub Sponsors

1. GitHub'da yeni bir depo aç (örneğin `perde`), **Public** seç, bu klasördeki dosyaları yükle.
2. `LICENSE` dosyasındaki "Perde katkıcıları" yerine kendi adını yazabilirsin. Başka bir lisans istersen dosyayı değiştir.
3. GitHub Sponsors için github.com/sponsors adresinden profil başvurusu yap. GitHub başvuruyu onaylar ve banka/ödeme bilgilerini ister; ülkenin desteklenip desteklenmediğini orada görürsün. Onaylanınca `githubSponsor` adresi çalışır.
4. Klasördeki `.github/FUNDING.yml` dosyası depo sayfasında "Sponsor" düğmesini çıkarır. İçinde şu yazıyor:
   ```yaml
   github: ledlyy
   ```

## 4. Yayına al (ücretsiz)

- **GitHub Pages:** kodu zaten GitHub'a koyduysan en kolayı bu. Depoda **Settings > Pages**'te "Deploy from a branch", `main` / `(root)` seç.
- **Netlify Drop:** app.netlify.com/drop sayfasına bu klasörü sürükle bırak.
- **Vercel (seçtiğin yol):**
  1. Bu klasörü GitHub'da ledlyy hesabındaki `perde` deposuna yükle.
  2. vercel.com/new adresinde GitHub ile giriş yap, `perde` deposunu **Import** et. Framework olarak "Other" kalsın, ayar gerekmez.
  3. Projede **Settings > Domains** bölümüne `perde.dorlion.tech` ekle. Vercel sana dorlion.tech DNS paneline girmen gereken kaydı gösterir; onu ekle.
  4. Bundan sonra depoya her yüklemende site kendiliğinden güncellenir. Vercel'de `CNAME` dosyasına gerek yok, zararı da yok.

## 5. Gizlilik ve yasal not

Sayfadaki gizlilik notu kısa bir başlangıçtır, hukuki danışmanlık değildir. Türkiye'deki ziyaretçilerden e-posta topluyorsan KVKK aydınlatma yükümlülüğüne ve ticari e-ileti (İYS) kurallarına bir uzmanla bakman iyi olur.
Sayfada "reklam için kullanmıyoruz, kimseye satmıyoruz" yazıyor; böyle değilse bu cümleyi değiştir.
Yazı tipleri Google Fonts'tan yüklenir. İstersen yazı tiplerini indirip klasöre koyarak bunu kaldırabilirsin.

## 6. Alan adı: perde.dorlion.tech

Klasörde `CNAME` dosyası var, içinde `perde.dorlion.tech` yazıyor. GitHub Pages bu dosyayı görünce siteyi o adreste sunar.

1. dorlion.tech alan adının DNS panelinde bir **CNAME** kaydı ekle: ad `perde`, değer `ledlyy.github.io`.
2. Depoda **Settings > Pages > Custom domain** alanında `perde.dorlion.tech` yazdığını kontrol et, "Enforce HTTPS" kutusunu işaretle (sertifika birkaç dakika ile birkaç saat içinde hazır olur).
3. Netlify ya da Vercel kullanırsan `CNAME` dosyasına gerek yok; alan adını kendi panellerinden ekleyip gösterdikleri DNS kaydını gir.
