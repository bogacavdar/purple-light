# Purple Light · Çalışma kuralları

Tarihli maddeler Boğaç'ın kararıdır. Karar değişince eski satır silinir, altına eklenmez. Eski uzun hâli: `git show 2c081d0:CLAUDE.md`. Oyun kurallarının tam metni belgede (`proje/tools/belge/parts/`), burada özeti var.

```mermaid
flowchart TD
  A[İstek geldi] --> B{Ne tür?}
  B -->|Yeni fikir, denge,<br/>hikâye, yeni sistem| C[Toplu öneri yaz<br/>onaysız girmez]
  B -->|Görünüş: karakter,<br/>poz, eşya| D[Seçenekleri resimle<br/>yan yana göster]
  B -->|Hata, küçük kullanım<br/>ya da metin| E[Ölç, sebebi bul]
  C --> F{Onay?}
  D --> F
  F -->|Konuşalım| G[Dur, yarım değişikliği geri al]
  F -->|Evet| H[Belgeye yaz]
  E --> I{Boğaç'ın bir kararını<br/>değiştiriyor mu?}
  I -->|Evet| J[Verisiyle sor]
  I -->|Hayır| H
  J --> H
  H --> K[Kodu yaz, aynı kayıtta]
  K --> L[chk.js + oyun açılıyor mu]
  L --> M{Paket çık dedi mi?<br/>ya da hata ciddi / kritik mi?}
  M -->|Hayır| N[Bekleyen pakete ekle<br/>yükleme yok, sorma]
  M -->|Evet| O[Yayın sırası, 8 adım]
```

## Asla
| Yasak | Tek istisna |
|---|---|
| Boğaç'ın kararını sormadan değiştirmek ya da daraltmak (7 Kasım). İzi belgede yoksa `git show 807976e:proje/Hammadde_tasarim_belgesi.md` | yok |
| "Paket çık" denmeden kayıt, yükleme, dosya gönderme; "çıkayım mı?" diye sormak (29 Ekim) | "ciddi / kritik" hata ve istediği büyük güncelleme aynı turda yayınlanır |
| Eşya kaldırmak (12 Kasım) | listeyi görüp onaylarsa; genel onay sayılmaz |
| E2E koşmak (8 Kasım) | "E2E" derse, `purple-light-e2e` skill'iyle |
| Oyuncuya "şunu kur, şu ayarı değiştir" demek; Boğaç'a kurcalama tarifi (5 Kasım) | tuşları anlatmak |
| Kamera sallantısı, hareket bulanıklığı (28 Kasım) | yok; ışık, gölge, parçacık, nesnenin kendi titremesi olur |
| Kalkan sistemi `if(false)` ile susturmak, "eskiden şöyleydi" yazmak (6 Kasım) | yok; belgeden de koddan da silinir |
| `belge.*` ve `proje/` içindeki kopyalarını, `sw.js`'i, `telefon/`'u elle değiştirmek | `telefon/` için o söylerse |
| Ölçülmeyen düzeltmeye "giderildi" demek (30 Ekim) | yok; "deneme" yazılır |
| Performans için görsel efekti durdurmak | başka yol yoksa sor |

## O derse
| Söz | Anlamı |
|---|---|
| Paket çık | Yayın sırası başlar |
| Konuşalım | Dur, yarım değişikliği geri al |
| E2E | Uçtan uca test. Para, XP, malzeme gerekirse oyunun hile modu, rapora yazılır; biyom gerçek seviyesinde denenir (Bataklık yaklaşık 20) |
| %50 büyüt | Alan büyür, kenar ×1,2247 (6 Kasım); şüphede sor |
| ComfyUI'yi bırak / devam | Kuyruktaki işlerimiz silinir / kalınan yerden sürer |

## Oyun kuralları
| Ne değişince | Yapılacak |
|---|---|
| Denge | Biyomlar arasında sıçrama olmaz: canlı gücü, görev, ödül, fiyat, kaynak beklenen seviyeyle artar; sayılarla bak (7 Kasım) |
| Bir sayı | Ondan türeyen bütün sayılar belgenin her yerinde aynı kayıtta değişir, eskisi `grep` ile aranır (6 Kasım) |
| Eşya, tarif ve her paket | Denetle: fiyatsız eşya, tarifte kullanılmayan ya da elde edilemeyen malzeme, kazanda öğrenilemeyen tarif (ACT 1 Zümrüt ve kuzenleri, ACT 2 Yıldız), kendi adında eşya düşüren canlı olmaz (8–9 Kasım) |
| Yeni eşya | Aynı sürümde kendi resmi: envanter, kitap, el, yer, kurulu hâl (6 Kasım) |
| Yeni konuşan | Kendi konuşma resmi; yoksa pencere resimsiz açılır (30 Ekim) |
| Silah, alet, zırh, ok, etki | Aynı sürümde arenaya da girer (web'de `weaponList`, `pickerHTML`), belgede ve notlarda yazılır (1 Kasım) |
| Ders, görev penceresi | Dışına basmak "Anladım" demektir; tek düğmeye takılmaz (3 Kasım) |
| Kare döngüsü, açılış, harita verisi | Eski ve yeni sürüm `proje/tests/olcum.js` ile ölçülür, sayılar DEVAM_NOTU'na (30 Ekim) |

**Performans:** önce sebep. Web'de ilk bakılacaklar: menüde "klasik çizim" yazısı, `PERF.lvl`, hangi sürümde başladığı. Kendiliğinden değişen ayar kalıcı olmaz, ekranda görünür. Oyun sırasında bütün harita taranmaz. Yüklemede bekleme en çok 2,5 saniye.

**İletişim:** ilkesi belli iş sorulmaz, yapılır; yalnız gerçekten onun kararı olan konu verisiyle sorulur. Belge ile kod çelişirse belge doğrudur; belge açıkça yanlışsa sor. İlerlemede yalnız yeni olan yazılır. Testi Boğaç yapar. Küçük iş ajansız; büyük işte ajan tek tek açılır, yüzdeler rol rol verilir.

## Depo
| Dal | İçinde |
|---|---|
| `main` | Web oyunu, tasarım belgesi, notlar, Godot'nun web çıktısı (`godot-deneme/`), Windows zip'i. Site buradan yayınlanır |
| `godot` | Godot projesi (`godot/`). `build/` depoya girmez |
| `bekleyen-paket` | Yayın önce buraya, sonra `main`'e |

- **Web oyunu** tek dosya: `proje/Hammadde_prototip.html`. Kök `index.html` bunun aynısı ile 11. satırdan sonraki 4 satırdır. Yeni davranış `</body>` öncesine `<script id="vNNN">` bloğu (`window.__plEval`). ES2018: `?.` ve `??` yok, `nn(a,b)` var.
- `ICON`, `ICONC`, `PSPR` önbelleği yalnız yeni eşyanın adı için silinir; hiçbir denetim `icon()`'u bütün eşyalar için çağırmaz (6 Kasım).
- Telefon ve tablet aynı sürümü oynar (27 Ekim). `telefon/` dondurulmuş yedektir (`purple-light-phone`).
- **Godot** 4.7, Compatibility. Tür çıkarılamayan yerde açık tür. `oyun.harita` sözlük, `oyun.harita_k` büyük harita, `oyun.kademe_k` silah kademesi. Tema `scripts/tema.gd`. Adresten açılan denemeler yalnız "Web Deneme" derlemesinde (liste: `oyun.gd` `_sorgu`).
- **ComfyUI ortaktır:** aynı anda en çok 2 iş, sıranın sonuna. Liste ve ayarlar `godot/tools/comfy_is_listesi.md`, komut `comfy_ciz.py`.

## Yayın sırası
Tek yer GitHub Pages; claude.ai sayfası yapılmaz (28 Ekim). Bekleyen pakette tek sürüm durur; yeni istek ona eklenir, eklenemiyorsa hemen paket çıkılır (9 Kasım).

1. `git fetch`. Önceki site yayını bitmiş olmalı.
2. Notlar. `GUNCELLEME_NOTLARI.md`: bütün değişiklikler, oyuncunun diliyle, başlıklarla (Oynanış, Düzeltmeler, Görsel, Ses, Arayüz, Kayıtlar, Tasarım belgesi, Proje). `proje/DEVAM_NOTU.md`: değişen dosya, eski kayda etkisi, nasıl geri alınacağı. İkisi de son 20 sürüm.
3. Sürüm 0,01 artar ve her yerde aynıdır: `oyun.gd` `SURUM`, prototip ve `index.html` `verlab`, belgenin "Sürüm" satırı, `data/surum_notu.json` (`tools/surum_notu.py`).
4. Godot "Web" paketi `godot-deneme/index.pck`, boyu oradaki `index.html`'e. Windows oyunu `godot-deneme/indir/PurpleLight_Windows.zip`.
5. Belgenin ve notların HTML'i ile PDF'i yenilenir. `chk.js` iki web dosyasında `errors 0`.
6. Her sürüm ayrı kayıt: `godot` dalında `Godot · X.YZ: …`, `main`'de `vX.YZ: …`. Geri alma `git revert`, belge ve kod birlikte.
7. "pages build and deployment" **completed success** olmadan `main`'e yeni kayıt gitmez (5 Kasım), Boğaç'a "çıktı" denmez. Önceki yayın bitmişken yenisi hata verir ya da 1 dakikadan uzun kuyrukta kalırsa iptal et, yeni kayıtla yayınla (1 Kasım).
8. Boğaç'a: kayıt numarası, sitedeki linkler (depo yolu değil), notların **HTML ve PDF'i** (md değil), değiştiyse belgenin üç hâli, projenin zip'i.

Komutlar: `.claude/skills/purple-light-surum-yayinla/SKILL.md`. Bulut ortamında aynı adımlar: `proje/tools/godot_yayin.sh`, `proje/tools/belge/yayinla.sh` (python3 ve Playwright ister).

## Linkler
- Web oyunu: https://bogacavdar.github.io/purple-light/ · Godot: https://bogacavdar.github.io/purple-light/godot-deneme/
- Notlar: https://bogacavdar.github.io/purple-light/GUNCELLEME_NOTLARI.html · [PDF](https://bogacavdar.github.io/purple-light/GUNCELLEME_NOTLARI.pdf)
- Belge: https://bogacavdar.github.io/purple-light/belge.html · [PDF](https://bogacavdar.github.io/purple-light/belge.pdf) · [md](https://bogacavdar.github.io/purple-light/belge.md)
