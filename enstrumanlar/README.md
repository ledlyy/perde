# Perde Perde · Enstrüman modelleri

Blender'da betikle sıfırdan üretilmiş özgün 3B modeller. Hazır model ya da marka tasarımı kullanılmadı.

| Enstrüman | Dosya | Teller / delikler | Nota sistemi |
|---|---|---|---|
| Bağlama (uzun sap) | baglama.glb | 3 kurs, 7 tel, 23 perde | Tura 17 perde (web şablonuyla aynı) |
| Cura | cura.glb | 3 kurs, 6 tel, 17 perde | Tura 17 perde, bağlamadan bir oktav tiz |
| Ud | ud.glb | 6 kurs, 11 tel, perdesiz | Konumlar Tura oranlarıyla |
| Klasik gitar | gitar.glb | 6 tel, 19 perde | 12 eşit ses |
| Karadeniz kemençesi | kemence.glb | 3 tel (Si-Mi-La), yay ayrı | Konumlar Tura oranlarıyla |
| Kanun | kanun.glb | 26 kurs × 3 tel | Kurs başına tek ses (La'dan doğal dizi) |
| Ney (Mansur) | ney.glb | 6 ön + 1 arka delik | Delik konumları |

Her enstrüman için: `.glb` (uygulama ve web), `.png` önizleme (saydam arka plan, 1080×1080), `.blend` (Blender'da düzenlemek için).

## Nota konumları: enstrumanlar.json

- Birim metre, glTF ekseni (Y yukarı). Konumlar modelin kendi uzayında, yani modeli nasıl ölçeklersen aynı dönüşümü konumlara da uygula.
- Telli sazlarda her tel için `esik` (üst eşik) ve `kopru` noktaları, ve her perde için `konum` (parmağın bastığı nokta, perdenin hemen gerisinde) verilir. Perdeli sazlarda `perde_konumu` perdenin kendisidir.
- `t`: eşikten köprüye tel boyunun oranı (0 = boş tel). Modeli değiştirirsen konumu `esik + t × (kopru − esik)` ile yeniden hesaplayabilirsin.
- Bağlama notalarının adları ve perde numaraları web şablonundaki `isim()` ile birebir aynı (ör. alt telde 2. perde Si yarım bemol, koma).
- Kanunda `konum` mızrabın vurduğu nokta. Ney'de `delikler` listesi var, nota-parmak tablosu henüz yok.
- Nesne adları: `<id>_teller`, `<id>_perdeler`, `<id>_govde` vb. Teller ayrı nesne olduğundan uygulamada tel titreşimi ya da vurgusu eklenebilir.

## Bilinen sınırlar

- Malzemeler düz renk (doku yok), dosyalar küçük kalsın diye.
- Ud ve kemençe akortları varsayılan; kanunda mandal (koma) değerleri yok.
- Ney delik yerleri yaklaşık; bir neyzenle doğrulanmalı.

## Yeniden üretmek

```
pip install bpy pillow
python build.py <çıkış_klasörü> [baglama cura ud gitar kemence kanun ney]
```
