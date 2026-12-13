# Profil ikonları (Tech Stack)

## Amaç

README'deki **Tech Stack** bölümünü üretir. Her araç ayrı bir ikondur: fare üstüne gelince adı
görünür (`title`), tıklayınca kendi sitesine gider. İkonlar tek tip koyu kutudadır (skillicons.dev
ölçüsü: 256 kutu, `rx=60`, `#242938`).

Çağır: Tech Stack'e araç eklerken, çıkarırken ya da bir aracın logosu, linki veya ipucu değişince.

Neden yerel ikon seti: skillicons.dev bir satırı tek resim olarak verir, ikon başına ipucu
olmaz. GitHub README'de JavaScript ve CSS çalışmaz (`<script>`, `<style>`, `style=` silinir);
`title` ise korunur. Bu yüzden ipucu ancak her ikon ayrı `<img title>` olursa çalışır.

## Girdi

| Girdi | Açıklama |
|-------|----------|
| `scripts/icons.tsv` | Manifest: bölüm · dosya adı · ipucu · link · kaynak. Satır sırası README sırasıdır. Kaynak biçimleri dosyanın başında yazılı. |
| Ağ | skillicons.dev, cdn.simpleicons.org ve `image:` satırlarındaki siteler |
| Araçlar | `curl`, `base64`, `file`, `awk` (macOS'ta hazır) |
| README işaretleri | `<!-- tech-stack:start -->` ve `<!-- tech-stack:end -->` |

Logo rengi seçimi: simple-icons'ın koyu marka renkleri (ör. siyah, lacivert) koyu kutuda okunmaz;
manifestte o araç için açık bir renk yazılır.

## Komut

```bash
scripts/build-icons.sh
```

Yeni araç eklemek: `scripts/icons.tsv`'ye bir satır ekle, script'i çalıştır.

## Çıktı

- `assets/icons/<ad>.svg` — dizin her çalıştırmada manifestle birebir yeniden kurulur.
- `README.md` — işaretlerin arası yeniden yazılır; dışına dokunulmaz.

Doğrulama:

```bash
git diff --stat
rsvg-convert assets/icons/<ad>.svg -o /tmp/<ad>.png   # tek ikonu gözle kontrol
```

Push'tan sonra profil sayfasında bozuk görsel olmadığını ve ipuçlarının çıktığını kontrol et.

## Geri alma

Script commit atmaz. Commit'ten önce: `git restore README.md assets/icons`.
Commit'ten sonra: `git revert <commit>`.

## İlgili

- Kod istatistikleri bloğu ayrı script'tedir: `~/Backup/scripts/profile_stats.sh` (backup-system).
