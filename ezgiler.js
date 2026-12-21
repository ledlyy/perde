/* ================================================================
   DEMO EZGİLERİ: 30 anonim türkü, her biri bir çalgıya göre.
   Notalar kulaktan, sadeleştirilmiş açılış bölümleridir; uygulamadaki
   tam düzenlemeler değildir. Bir sazcıya kontrol ettirip düzeltebilirsin.

   Biçim, sitedeki saz şablonuyla aynı: perde/süre (süre sekizlik),
   "-" es, "|" ölçü çizgisi. Perde numarası bağlamanın alt telinde
   (La) Yalçın Tura dizisine göredir: 0 La, 2 Si (koma), 3 Si, 4 Do,
   7 Re, 9 Mi (koma), 10 Mi, 11 Fa, 13 Fa diyez, 14 Sol, 17 La.
   Çalgı ezgiyi kendi sesinde çalar (cura, kemençe, kanun, ney bir
   oktav tiz; gitar koma perdelerini en yakın yarım sese yuvarlar).

   ruh: "neseli" | "huzunlu" | "oyun" | "cocuk"
   zorluk: "kolay" | "orta"
   ================================================================ */
window.EZGILER = [
  { ad: 'Dere Geliyor Dere',      calgi: 'baglama', ruh: 'neseli',  zorluk: 'kolay', hiz: 116, notalar: '7 10 10 10 10/2 7 4/2 | 10 7 7/2 4 7 2 0/2 | 2 4 7 10 7/2 2 4/2 | 2 0 0/2 0/2 -/3' },
  { ad: 'Çanakkale İçinde',        calgi: 'gitar',   ruh: 'huzunlu', zorluk: 'kolay', hiz: 72,  notalar: '10/2 10 10 10 7 | 7/2 10 11 10 7 | 4/2 7 4 3 0 | 0/4 -/2' },
  { ad: 'Üsküdar\'a Gider İken',   calgi: 'kanun',   ruh: 'neseli',  zorluk: 'kolay', hiz: 100, notalar: '0 3 4/2 3 0 | 3 4 7/2 4 3 | 4 7 10 7 4 3 | 3 4 3 0/3' },
  { ad: 'Sarı Gelin',              calgi: 'ud',      ruh: 'huzunlu', zorluk: 'orta',  hiz: 80,  notalar: '0 1 6/2 7 6 | 7/2 10 7 6 1 | 6/2 1 0/3 | 1 6 1 0/3' },
  { ad: 'Hey Onbeşli',             calgi: 'baglama', ruh: 'huzunlu', zorluk: 'orta',  hiz: 88,  notalar: '7 7 10/2 10 9 7 | 9 10 9 7 4/2 | 7 4 2 0/3' },
  { ad: 'Yemen Türküsü',           calgi: 'ney',     ruh: 'huzunlu', zorluk: 'orta',  hiz: 66,  notalar: '7/2 10 9 7 4 | 4/2 7 4 2 0 | 2 4 2 0/3' },
  { ad: 'Çemberimde Gül Oya',      calgi: 'kanun',   ruh: 'neseli',  zorluk: 'kolay', hiz: 110, notalar: '10 10 9 7 9 10 | 7 7 4 2 4 7 | 4 2 0 0/3' },
  { ad: 'Kırmızı Gülün Alı Var',   calgi: 'ney',     ruh: 'huzunlu', zorluk: 'orta',  hiz: 70,  notalar: '10/2 14 12 10 9 | 10/2 9 7 4/2 | 7 4 2 0/3' },
  { ad: 'Ah Bir Ataş Ver',         calgi: 'kemence', ruh: 'huzunlu', zorluk: 'orta',  hiz: 92,  notalar: '7 9 10 10 10 9 | 7 9 7 4 2/2 | 2 4 2 0/3' },
  { ad: 'Entarisi Ala Benziyor',   calgi: 'kanun',   ruh: 'oyun',    zorluk: 'orta',  hiz: 120, notalar: '0 2 4 7 4 2 | 4 2 0 2/2 0 | 0 2 4 2 0/2' },
  { ad: 'Bülbülüm Altın Kafeste',  calgi: 'ney',     ruh: 'huzunlu', zorluk: 'kolay', hiz: 76,  notalar: '10/2 9 7 9/2 | 7 4 2/2 4 | 2 0/4' },
  { ad: 'Fidayda',                 calgi: 'cura',    ruh: 'neseli',  zorluk: 'kolay', hiz: 132, notalar: '0 2 4 4 4 2 | 4 7 4 2 0/2 | 0 2 4 2 0/2' },
  { ad: 'Telgrafın Tellerine',     calgi: 'ud',      ruh: 'huzunlu', zorluk: 'orta',  hiz: 84,  notalar: '4 7 10/2 10 9 | 10 12 10 9 7/2 | 7 9 7 4 2 0/2' },
  { ad: 'Yüksek Yüksek Tepelere',  calgi: 'baglama', ruh: 'huzunlu', zorluk: 'orta',  hiz: 74,  notalar: '10/2 14 10 9 7 | 9 10 9 7 4/2 | 4 7 4 2 0/3' },
  { ad: 'Ankara\'nın Taşına Bak',  calgi: 'cura',    ruh: 'oyun',    zorluk: 'kolay', hiz: 138, notalar: '7 7 7 4 7 10 | 9 7 4 2/2 4 | 2 0 0/3' },
  { ad: 'Çökertme',                calgi: 'baglama', ruh: 'oyun',    zorluk: 'orta',  hiz: 60,  notalar: '0/2 2 4/2 7 | 4/2 2 0/3 | 2 4 2 0/4' },
  { ad: 'Aman Avcı Vurma Beni',    calgi: 'ud',      ruh: 'huzunlu', zorluk: 'orta',  hiz: 70,  notalar: '10/2 9 7 9 10 | 7/2 4 2 4/2 | 2 0/4' },
  { ad: 'Gesi Bağları',            calgi: 'baglama', ruh: 'huzunlu', zorluk: 'kolay', hiz: 80,  notalar: '7 9 10/2 9 7 | 9 7 4 2 4/2 | 2 4 2 0/3' },
  { ad: 'Dandini Dandini Dastana', calgi: 'ney',     ruh: 'cocuk',   zorluk: 'kolay', hiz: 72,  notalar: '7 7 4 4 7 7 4/2 | 4 4 2 2 4 4 2/2 | 2 2 0 0 0/4' },
  { ad: 'Kızılcıklar Oldu mu',     calgi: 'cura',    ruh: 'oyun',    zorluk: 'kolay', hiz: 140, notalar: '4 4 7 7 4 2 | 4 4 2 0/2 | 2 4 2 0/2' },
  { ad: 'Kara Üzüm Habbesi',       calgi: 'baglama', ruh: 'oyun',    zorluk: 'orta',  hiz: 120, notalar: '0 3 4 7 7 7 | 7 9 7 4 3/2 | 4 3 0/3' },
  { ad: 'Erik Dalı',               calgi: 'cura',    ruh: 'oyun',    zorluk: 'orta',  hiz: 150, notalar: '0 3 4 3 0 3 4 7/2 | 7 4 3 4 3 0 3/3 | 4 3 0 0/2 -/2' },
  { ad: 'Ormancı',                 calgi: 'kemence', ruh: 'oyun',    zorluk: 'orta',  hiz: 130, notalar: '10 10 9 7 9 10 | 9 7 4 2 4/2 | 2 0 0/3' },
  { ad: 'Mavilim',                 calgi: 'baglama', ruh: 'neseli',  zorluk: 'kolay', hiz: 104, notalar: '0 2 4 7/2 4 | 2 4 2 0/2 | 4 7 4 2 0/2' },
  { ad: 'Ayva Çiçek Açmış',        calgi: 'ud',      ruh: 'neseli',  zorluk: 'kolay', hiz: 96,  notalar: '4 7 10 10/2 9 | 7 9 7 4/2 | 2 4 2 0/3' },
  { ad: 'Allı Turnam',             calgi: 'baglama', ruh: 'huzunlu', zorluk: 'orta',  hiz: 68,  notalar: '14/2 12 10 9 10 | 9 7 9/2 7 | 4 2 0/3' },
  { ad: 'Zeytinyağlı Yiyemem',     calgi: 'gitar',   ruh: 'neseli',  zorluk: 'kolay', hiz: 126, notalar: '0 3 4 3 4 7 | 4 3 0 3/2 | 4 3 0/3' },
  { ad: 'Ben Giderim Batum\'a',    calgi: 'kemence', ruh: 'neseli',  zorluk: 'kolay', hiz: 138, notalar: '7 7 7 10 9 7 | 9 7 4 2/2 | 4 2 0/3' },
  { ad: 'Bu Gala Daşlı Gala',      calgi: 'gitar',   ruh: 'huzunlu', zorluk: 'orta',  hiz: 92,  notalar: '0 3 4 7 4 3 | 4 3 0/2 3 | 4/2 3 0 3 4 | 3 0/4' },
  { ad: 'Misket',                  calgi: 'cura',    ruh: 'oyun',    zorluk: 'kolay', hiz: 144, notalar: '4 7 7 7 4 7 | 10 7 4 2/2 | 4 2 0/3' }
];
