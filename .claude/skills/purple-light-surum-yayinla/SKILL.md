---
name: "purple-light-surum-yayinla"
description: "Purple Light'ta Boğaç 'paket çık' deyince kullan: notlar, paketler, kayıt, GitHub Pages yayını ve teslim."
---

# Purple Light · sürüm yayınlama

Kurallar ve adımların sırası `CLAUDE.md`, **Yayın** bölümündedir; çelişirse o geçerlidir. Burada yalnız komutlar durur (depo kökünden).

- **Sözdizimi:** `node proje/tests/chk.js proje/Hammadde_prototip.html`, sonra aynısı `index.html` için. `errors 0` olmalı, `?.` ve `??` sayıları artmamalı. `acorn` ister.
- **Belge:** `python3 proje/tools/belge/build.py`; `TASARIM.md` → `belge.md` ve `proje/Hammadde_tasarim_belgesi.md`, `tasarim.html` → `belge.html` ve `proje/Purple_Light_belgeler.html` (baş ve son satırları `yayinla.sh` içinde). "Sürüm" satırı (`parts/00_giris.md`) yalnız bu sürümü anlatır (29 Ekim).
- **Notlar:** `python3 proje/tools/notlar/notlar.py` hem HTML'i hem web oyununun ana menüsündeki notları yazar. Satır sonları LF kalmalı.
- **PDF:** Playwright varsa iki `pdf.js`; yoksa gizli Edge ile `--print-to-pdf` ve `--disable-pdf-tagging`.
- **Yayın bitti mi:** `gh api "repos/bogacavdar/purple-light/actions/runs?head_sha=$(git rev-parse HEAD)" --jq '.workflow_runs[]|.name+" "+.status+" "+.conclusion'` çıktısı "completed success" olmalı. Sonra sitedeki dosyalar yereldekilerle karşılaştırılır, oyun açılıp sürüm numarasına bakılır.
- **Projenin zip'i:** `git archive --format=zip --prefix=purple-light/ -o purple-light_vX.YZ_proje.zip origin/main`.
