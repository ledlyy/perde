# Perde

Saz için "nota nota" video şablonu. Dikey 9:16 sahnede uzun saplı bağlamanın sapında
ezginin notaları sırayla altın renkte yanar, üstte saz tablatürü kayar, tel sesi uygulamanın
içinde üretilir. Başlat'a basınca kontroller kaybolur; telefonun kendi ekran kaydıyla
Reels / Shorts / TikTok videosu çekilir.

Uygulama kimliği: `tech.dorlion.perde` · Site: https://perde.dorlion.tech

## Özellikler

- **Sahne:** 17 perdeli (Yalçın Tura oranları) bağlama sapı, bağlama düzeni (Alt La · Orta Sol · Üst Re), koma perdeleri turkuaz, çalan notanın adı ve sıradaki üç nota.
- **Ses:** Karplus-Strong ile çift telli tezene sesi, ölçü başlarında boş tellerden dem. Ses cihazda üretilir; dışarıdan ses dosyası yok. iPhone sessiz moddayken de çalar.
- **Nota düzenleyici:** Metinle (`7/2 o.3 -/3 |`) ya da sapın perdelerine dokunarak yazma; dokunulan perde çalar.
- **Projeler:** Ezgiler cihazda saklanır; kopyala, düzenle, sil.
- **Spotify ile bağlanma (isteğe bağlı):** Authorization Code + PKCE ile giriş. Son çalınan ve beğenilen parçalar listesinden başlık seçilir, "Spotify'da aç" bağlantısı eklenir. Spotify sesi çalınmaz, kaydedilmez, videoya eklenmez (aşağıdaki kurallara bak).
- Örnek ezgi: *Dere Geliyor Dere* (anonim türkü). Uygulama telif hakkı süren şarkıların notalarını içermez; notaları kullanıcı yazar.

## Gereksinimler

- Flutter **3.50.3 stable** (Dart 3.14) veya daha yenisi. Bu sürümde Material bileşenleri `material_ui` paketinden gelir.
- iOS için: macOS, Xcode ve CocoaPods. En düşük iOS 15.
- Android için: Android Studio veya Android SDK. En düşük Android 7.0 (API 24).

## Çalıştırma

```bash
flutter pub get
flutter test            # 18 test
flutter run             # Spotify kapalı çalışır
```

Spotify ile çalıştırmak için `spotify.example.json` dosyasını `spotify.json` adıyla kopyala, Client ID'yi yaz:

```bash
cp spotify.example.json spotify.json
flutter run --dart-define-from-file=spotify.json
```

`spotify.json` git'e girmez. Client Secret **gerekmez**, uygulamaya da konmamalı.

## Spotify uygulaması kaydı

1. https://developer.spotify.com/dashboard adresinde Spotify hesabınla gir, **Create app** de.
2. Ad: Spotify kuralına göre ad "Spot" ile başlamamalı, Spotify'ın onayı varmış gibi görünmemeli. "Perde" uygun.
3. **Redirect URI** olarak birebir şunu ekle:
   ```
   tech.dorlion.perde://spotify-callback
   ```
   Değiştirmek istersen üç yer aynı olmalı: Spotify panosu, `lib/config.dart` (`spotifyCallbackScheme`), `android/app/src/main/AndroidManifest.xml` (CallbackActivity içindeki `android:scheme`).
4. API olarak **Web API**'yi seç. Client ID'yi `spotify.json`'a yaz.
5. Uygulama yalnızca iki izin ister: `user-read-recently-played`, `user-library-read`.

### Önemli: kimler bağlanabilir

Spotify 2026'da kuralları değiştirdi:

- Yeni uygulamalar **Personal** katmanda başlar. Uygulama sahibinin **Spotify Premium** hesabı olmalı. Sahibin dışında en fazla **5 kullanıcı** bağlanabilir; bu kişileri panoda **User Management** bölümüne e-postalarıyla eklemen gerekir. Listede olmayan biri bağlanmaya çalışırsa uygulama "Spotify bu hesaba izin vermedi" der.
- Mağazadaki herkesin bağlanabilmesi için **Business** katmana başvurman gerekir: kayıtlı bir şirket, şirket doğrulaması (KYB) ve entegrasyon onayı. Personal katman ticari olmayan kişisel projeler içindir.
- Spotify girişi isteğe bağlıdır; uygulama onsuz tam çalışır. Business onayı gelene kadar mağaza sürümünü `SPOTIFY_CLIENT_ID` vermeden derleyebilirsin; o zaman Spotify kartı "bu sürümde kapalı" der.

### Spotify kurallarına uyum (Developer Policy)

- **Ses görüntüyle eşlenmez:** Politika Spotify kayıtlarının görsel medyayla senkronlanmasını yasaklıyor. Bu yüzden uygulama Spotify sesini hiç çalmaz; videodaki ses uygulamanın kendi ürettiği tel sesidir.
- **Atıf ve geri bağlantı:** Spotify'dan gelen parça bilgisi gösterildiği her yerde "Spotify'dan" açıklaması ve "Spotify'da aç" bağlantısı var. Yayımlamadan önce Spotify'ın marka kılavuzuna göre resmi Spotify logosunu bu yerlere ekle (logo bu projede yok, kılavuzdan indirilip eklenmeli).
- **Veri silme:** "Bağlantıyı kes" cihazdaki Spotify jetonlarını ve projelerdeki Spotify parça bağlantılarını hemen siler (politika en geç 5 gün istiyor).
- Videonun başlığı, Spotify'dan seçilmiş olsa bile kullanıcının düzenleyebildiği düz metindir; videoda Spotify logosu ya da sesi yoktur. Bunun kendi kullanım şekline uyduğunu Spotify'ın güncel koşullarından bir kez daha kontrol et.

## Proje yapısı

```
lib/
  main.dart                  uygulama girişi
  config.dart                ad, site, Spotify ayarları
  model/tuning.dart          perde oranları, nota adları
  model/notation.dart        nota metni çözümleyici
  model/project.dart         proje verisi, örnek ezgi
  data/project_store.dart    cihazda JSON olarak saklama
  audio/pluck_synth.dart     Karplus-Strong sesi, efektler, WAV
  audio/saz_audio.dart       çalma (audioplayers)
  spotify/                   PKCE, giriş, Web API
  ui/                        ana sayfa, sahne, düzenleyici, Spotify seçici
test/                        birim ve arayüz testleri
GIZLILIK.md                  gizlilik politikası taslağı
```

## Nota yazımı

Her nota bir perde numarasıdır, boşlukla ayrılır. `0` boş tel, `7` yedinci perde. Süre sekizlik
cinsindendir: `7/2` iki sekizlik, `7/0.5` yarım sekizlik. Es `-` ya da `-/3`. Ölçüler `|` ile ayrılır.
Nota alt telde çalınır; orta tel için `o.3`, üst tel için `u.3`. Koma perdeleri: 2, 5, 9, 12, 16, 19.

## Mağazaya yükleme

Hesapları açmak, ücretleri ödemek, sözleşmeleri kabul etmek ve yüklemek senin adımların.

### Ortak hazırlık

- `pubspec.yaml` içinde `version: 1.0.0+1`. Her yüklemede `+` sonrasındaki sayıyı artır.
- `GIZLILIK.md` taslağını düzenleyip https://perde.dorlion.tech adresinde yayımla. İki mağaza da gizlilik politikası adresi ister.
- Ekran görüntüleri: sahne, düzenleyici, ana sayfa. iPhone 6.9" ve Android telefon boyutlarında.
- Simge `assets/icon/icon.png`; değiştirirsen `dart run flutter_launcher_icons` çalıştır.

### App Store (iOS)

1. Apple Developer Program'a katıl (yıllık ücretli; güncel tutar kayıt sayfasında).
2. Xcode'da `ios/Runner.xcworkspace`'i aç. Runner hedefinde **Signing & Capabilities** altında takımını seç. Paket kimliği `tech.dorlion.perde`.
3. App Store Connect'te yeni uygulama oluştur: ad (ör. "Perde - Saz Nota"), birincil dil Türkçe, paket kimliği `tech.dorlion.perde`, SKU.
4. Derle ve yükle:
   ```bash
   flutter build ipa --release --dart-define-from-file=spotify.json
   ```
   Çıkan `build/ios/ipa/*.ipa` dosyasını **Transporter** uygulamasıyla ya da Xcode Organizer'dan yükle.
5. **App Privacy** bölümü: Uygulama sana ya da bir sunucuya veri göndermez; Spotify bilgileri yalnızca cihazda kullanılır. Apple bu durumda genellikle "veri toplanmıyor" cevabını kabul eder. Emin değilsen Spotify bağlıyken "Kullanıcı Kimliği" ve "Diğer Kullanıcı İçeriği"ni yalnızca uygulama işlevi için, izleme olmadan beyan et.
6. Şifreleme: `Info.plist`'te `ITSAppUsesNonExemptEncryption = false` hazır (yalnızca standart HTTPS).
7. Önce **TestFlight** ile dene, sonra incelemeye gönder. İnceleme notuna "Spotify girişi isteğe bağlıdır, uygulama onsuz çalışır" yaz.

### Google Play (Android)

1. Google Play Console'da geliştirici hesabı aç (tek seferlik kayıt ücreti; kimlik doğrulaması istenir).
2. Yükleme anahtarı oluştur (bir kez; dosyayı ve parolayı güvenli sakla):
   ```bash
   keytool -genkey -v -keystore ~/perde-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. `android/key.properties` dosyasını oluştur (git'e girmez):
   ```
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=/Users/sen/perde-upload.jks
   ```
4. Derle:
   ```bash
   flutter build appbundle --release --dart-define-from-file=spotify.json
   ```
   Çıktı: `build/app/outputs/bundle/release/app-release.aab`.
5. Play Console'da uygulamayı oluştur, **Play App Signing**'i kabul et, `.aab`'yi önce **kapalı teste** yükle.
6. Kişisel geliştirici hesaplarında üretime çıkmadan önce **en az 12 test kullanıcısının 14 gün boyunca** kapalı teste katılmış olması gerekir; sonra panodan üretim erişimi istenir.
7. **Veri güvenliği** formu: App Store'daki gizlilik cevaplarıyla aynı. İçerik derecelendirme anketini doldur; hedef kitle 13+ önerilir.

## Bilinen sınırlar

- Bu proje Linux'ta `flutter analyze` ve `flutter test` ile doğrulandı. Android SDK ve Xcode bu ortamda olmadığı için APK/IPA derlenmedi ve gerçek cihazda denenmedi; ilk çalıştırmayı kendi bilgisayarında yap.
- Görüntü ile ses arasındaki küçük gecikme cihaza göre değişebilir; uygulama oynatıcının konumuna göre kendini hizalar.
