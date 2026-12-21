/* ============================================================
   SİTE AYARLARI — yalnızca bu dosyayı düzenlemen yeterli.
   Ayrıntılı anlatım README.md dosyasında.
   ============================================================ */
window.SITE_CONFIG = {
  // Uygulamanın adı. Sayfadaki her yerde bu ad görünür.
  uygulamaAdi: "Perde",

  // GitHub adresleri. Boş bırakılırsa ilgili düğme gizlenir.
  githubDepo: "https://github.com/ledlyy/perde",
  githubSponsor: "https://github.com/sponsors/ledlyy",

  // Kayıt olanların silme isteği için yazacağı adres (gizlilik notunda görünür).
  iletisimEposta: "iletisim@example.com",

  // Kayıtlar nerede tutuluyor? Gizlilik notunda aynen yazılır.
  // Örnek: "Google Formlar / Google E-Tablolar", "Formspree", "Netlify Forms"
  saklamaYeri: "henüz seçilmedi",

  // Kayıt yöntemi: "yok" | "google-form" | "formspree" | "netlify"
  // "yok" iken form hiçbir yere gönderilmez, sadece uyarı gösterir.
  // Demo bağlantısının OTOMATİK e-postayla gitmesi için "google-form" seç
  // ve demo-eposta.gs dosyasını kur (README, 2. bölüm).
  kayitYontemi: "yok",

  // kayitYontemi "formspree" ise: Formspree'nin verdiği adres
  formspreeAdresi: "https://formspree.io/f/BURAYA_KODUN",

  // kayitYontemi "google-form" ise: formun formResponse adresi ve alan kodları
  googleForm: {
    adres: "https://docs.google.com/forms/d/e/BURAYA_FORM_KODU/formResponse",
    epostaAlani: "entry.1111111111",   // zorunlu
    platformAlani: "",                 // isteğe bağlı, örn. "entry.2222222222"
    seviyeAlani: ""                    // isteğe bağlı, örn. "entry.3333333333"
  }
};
