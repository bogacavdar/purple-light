# Claude Code'a geçiş notu (10 Aralık 2026)

Bu not, claude.ai sohbetinde yürüyen Godot çalışmasını Claude Code'a devretmek için yazıldı. Önce `CLAUDE.md`'yi (Boğaç'ın kuralları), sonra bu notu oku. Kurallar aynen geçerli; burada yalnız **nerede ne var** ve **sırada ne var** yazıyor.

## Depo ve dallar (hepsi `bogacavdar/purple-light`)

| Dal | Ne var |
|---|---|
| `main` | Web oyunu (`index.html`, geliştirme kopyası `proje/Hammadde_prototip.html`), tasarım belgesi (`proje/tools/belge/parts/*.md` → `yayinla.sh` → `belge.*`), notlar, **Godot'un web derlemesi** `godot-deneme/` (oyun: https://bogacavdar.github.io/purple-light/godot-deneme/ ) ve Windows indirmesi `godot-deneme/indir/PurpleLight_Windows.zip`. GitHub Pages buradan yayınlar. |
| `godot` | Godot projesi: `godot/` (project.godot, `scripts/*.gd`, `art/`, `data/`, `fonts/`, `scenes/`, `tools/`). Derleme çıktısı `godot/build/` depoya girmez. |
| `bekleyen-paket` | `main` ile aynı tutulur; yayın önce buraya, sonra `bekleyen-paket:main` olarak gider. |

Pratik kurulum: aynı depodan iki çalışma klasörü, biri `main` (ör. `purple-light/`), biri `godot` dalı (ör. `pl-godot/`, `git worktree add ../pl-godot godot`).

## Godot

- Sürüm **Godot 4.7.1 stable**, export şablonları 4.7.1 (Web, Windows, Linux; `export_presets.cfg`). Renderer: Compatibility (web için).
- Sürüm etiketi: `godot/scripts/oyun.gd` içinde `const SURUM := "Godot · 5.56"`. Son yayın **5.56**; sıradaki **5.57**. Web oyununun sürümü (`Versiyon 5.56`) aynı numarayla birlikte ilerler.
- Kod kuralları: GDScript'te tür çıkarılamayan yerlerde açık tür yaz (`var x: int = ...`). `oyun.harita` Dictionary'dir, büyük harita modülü `oyun.harita_k`. Silah kademesi modülü `oyun.kademe_k` (`kademe` başka bir değişken).
- Ortak arayüz teması: `scripts/tema.gd` (varsayılan temaya katılır; koyu düz panel/düğmeleri ahşap panoya çevirir). Resimler `art/ui/panel.png`, `dugme.png`, `menu_arka.png`.
- 2x grafik: Çayır zemini `art/zemin2x_{0,1,2}.png` (karo 32 px, `scale 0.5`), ağaçlar `art/agaclar2x/`, ışık haritaları `*_n.png` (`tools/normal_uret.py`).

### Test kancaları (adres sorgusu ya da komut satırı)

`oyun.gd` web'de `location.search`'ü, masaüstünde komut satırı kullanıcı argümanlarını okur: `godot --path godot -- uigaleri`. Örnek kancalar: `uigaleri` (sırayla ana menü, envanter, ayarlar, el yapımı, konuşma, yetenekler, pazar, karakter, oyun içi menü açar; her adımda `UIGAL n` yazar), `grafiktest`, `agac2xtest`, `akistest` (hikâye akışı), `kademetest`, `yunustest`, `duyurutest`. Yeni kanca adı var olanlarla çakışmamalı (`yaytest`, `kayatest` zaten var).

Eskiden kullanılan Playwright ekran görüntüsü betikleri bulut ortamıyla birlikte kayboldu; gerekirse yeniden yazılır (web derlemesini `python -m http.server` ile sun, `?uigaleri` ile aç, `UIGAL n` iletisinde ekran görüntüsü al). Masaüstünde Godot doğrudan çalıştırılabildiği için gerek de kalmayabilir.

## Yayın (Godot sürümü)

`CLAUDE.md` ve `.claude/skills/purple-light-surum-yayinla` kuralları geçerli. Godot sürümünde sıra (`proje/tools/godot_yayin.sh` bunu yapar):

1. Belge: `proje/tools/belge/parts/99_godot.md` ilgili satır (önce belge, sonra kod).
2. `oyun.gd` `SURUM` etiketi → Web dışa aktarımı (`godot/build/web/`) → `godot` dalına commit + push (mesaj `Godot · X.YZ: ...`).
3. `main` klasöründe: `GUNCELLEME_NOTLARI.md` en üste not, `proje/DEVAM_NOTU.md` en üste not (ikisi de son 20 sürüm), web oyununun sürüm etiketi, `godot-deneme/`'ye `index.pck` + `index.html` kopyası, `bash proje/tools/belge/yayinla.sh`, `index.html` eşitlemesi, `chk.js`.
4. Commit `vX.YZ: ...` → push `bekleyen-paket` ve `bekleyen-paket:main` → "pages build and deployment completed success" beklenir (bitmeden `main`'e yeni push yok).
5. Windows: `--export-release "Windows" build/windows/PurpleLight.exe` → zip. Şu an zip depoda (`godot-deneme/indir/`, ~57 MB; GitHub 50 MB üstünü uyarıyla kabul ediyor). Bulut oturumunda GitHub sürüm sayfası (Releases) açılamıyordu; Code'da açılabiliyorsa zip'i oraya taşımak depoyu şişirmez (link değişeceği için önce Boğaç'a sorulur).

Commit sonuna her zaman:
```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

## ComfyUI (Boğaç'ın bilgisayarı, http://127.0.0.1:8188)

- Kural (`CLAUDE.md`): aynı anda en çok **2** iş, `front:true`; "ComfyUI'yi bırak" denince kuyruktaki bizim işler silinir; iş listesi `godot/tools/comfy_is_listesi.md`'de tutulur.
- İş akışı: `UNETLoader` z_image_turbo_bf16 → `LoraLoaderModelOnly` pixel_art_style_z_image_turbo (1.0) → `ModelSamplingAuraFlow` shift 3; `CLIPLoader` qwen_3_4b (lumina2); `VAELoader` ae.safetensors; `KSampler` 9 adım, cfg 1, euler/simple; `SaveImage` önek `purple/<ad>`. Nesneler magenta (#ff00ff) zemin üstüne istenir, sonra anahtarlanır (`tools/nesne2x.py`).
- Çıktılar: `C:\Users\bogac\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\purple\`.
- İşe yarayan istemler: çim için "cartoon grass tufts" + serpiştirme (`tools/serpistir.py`); kavak için "plump teardrop". Su dokuları eskisinden kötü çıktı, kullanılmadı.

## Sırada ne var

1. **Ana menüyü web'den birebir taşı (ilk iş, Boğaç'a söz verildi):** web'deki piksel "PURPLE LIGHT" logosu ve mor parıltısı, ay/bulut/kayıklı mor ışıklı ada arka planı, solda mor çerçeveli düğme sütunu (Yeni oyun, Yükle, Arena + altında "Kilitli · oyunu bitir ya da hile modunu aç", Hakkında), sağ üstte Başarımlar / Ayarlar / Çıkış simgeleri, altta "Versiyon X.YZ" ve "Güncelleme notları". Kaynak: web oyununun ana menü kodu (`index.html`). 5.56'daki ComfyUI adası (`art/ui/menu_arka.png`) ve ortalı ahşap düğmeler bunun yerine kalkar. Belgeye (99_godot "Arayüz teması" satırı) ana menünün web'deki gibi olduğu yazılır.
2. Alttaki hızlı erişim kutuları ve küçük harita çerçevesi henüz eski görünüşte; ortak temaya uydurulacak.
3. Grafik yenileme devamı (Boğaç'ın kararları 99_godot "Grafik yenileme · karar"): **parçalı kahraman** (kollar omuzdan ayrı, kendi dış çizgileriyle, yalnız eylemde döner; sonra 8 yön, yürüme kareleri, saç çeşitleri), NPC'lerin 2x çizimi, sonra diğer biyomlar.
4. Boğaç'a açık soru: sahne geçişlerindeki ekran sarsıntıları kaldırılsın mı? ("Ekranı oynatan efekt yok" kuralı grafik iyileştirmeleri için yazıldı; var olan sarsıntılar için cevap bekleniyor.)
5. `godot/tools/comfy_is_listesi.md`'ye `ui_panel_a`, `ui_panel_b`, `ui_dugme_a`, `ui_arka_a` işleri eklenecek.
