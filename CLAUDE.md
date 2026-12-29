# Purple Light · Çalışma kuralları

Tarihli maddeler Boğaç'ın kararıdır. 27 Aralık 2026'da sadeleştirildi; eski uzun hâli ve gerekçeleri: `git show 2c081d0:CLAUDE.md`. Oyun kurallarının tam metni belgede durur (`proje/tools/belge/parts/`), burada yalnız özeti vardır.

## Çalışma düzeni
- **Önce belge, sonra kod (28 Ekim).** Oyunun davranışını değiştiren her iş, hata düzeltmesi de, önce belgeye yazılır; belge ve kod aynı kayıtta gider. Çelişirlerse belge doğrudur; belge açıkça yanlışsa önce Boğaç'a sorulur. Büyük değişiklikte belge gösterilip onay alınır.
- **Boğaç'ın kararı ancak ona sorularak değişir (7 Kasım).** Onu daraltan küçük bir iyileştirme de sorulur. Kararın izi belgede yoksa git geçmişinde aranır (`git show 807976e:proje/Hammadde_tasarim_belgesi.md`).
- **Akıllıca soru (7 Kasım).** Oyun önce gerçekçi koşulda oynanıp ölçülür; yalnız gerçekten onun kararı olan konu, verisiyle sorulur. İlkesi belli olan iş sorulmaz, yapılır.
- **Yeni fikir onaysız girmez (6 Kasım).** Küçük kullanım ve metin düzeltmesi yapılır; denge, hikâye, yeni sistem ve yeni fikir Boğaç'a toplu öneri olarak gider.
- **Görünüş değişikliğinde önce resim (29 Ekim).** Karakter, poz, eşya çizimi seçenekleri yan yana gösterilir; Boğaç seçince belgeye ve oyuna girer. "Konuşalım" derse durulur, yarım değişiklik geri alınır.
- **Testi Boğaç yapar (26 Ekim).** Claude sözdizimine (`chk.js`) ve oyunun açıldığına bakar; fazlası o isteyince. Küçük iş ajansız yapılır; ajan yalnız büyük işte, tek tek açılır.
- **E2E yalnız "E2E" deyince (8 Kasım).** Adımları `purple-light-e2e` skill'inde. Denemede para, XP, malzeme gerekirse oyunun kendi hile modu kullanılır ve rapora yazılır (6 Kasım). Biyom, oyuncunun oraya gerçekte vardığı seviyede denenir (Bataklık yaklaşık 20; 7 Kasım).
- **İlerleme mesajında yalnız yeni olan yazılır (6 Kasım).** Ajanlar çalışıyorsa yüzdeler rol rol verilir (8 Kasım).

## Oyun kuralları
- **Oyuncuya iş yaptırılmaz (5 Kasım).** Oyun "şunu kur, şu klasörü bul, şu ayarı değiştir" demez; kendisi yapar, yapamıyorsa o özelliği göstermez. Tuşları anlatmak serbest. Boğaç'a da kurcalama tarifi verilmez, olmuyorsa "yapamıyorum" denir.
- **Biyomlar arasında sıçrama olmaz (7 Kasım).** Canlı gücü, görev zorluğu, ödül, fiyat ve kaynak beklenen seviyeyle sürekli artar; her denge değişikliğinde sayılarla bakılır.
- **Büyüklük yüzdesi alan içindir (6 Kasım).** %50 büyütmek kenarı ×1,2247 yapar. Şüphede önce sorulur.
- **Türeyen sayılar birlikte değişir (6 Kasım).** Bir sayı değişince ondan hesaplanan her sayı belgenin her yerinde, aynı kayıtta düzeltilir; eskisi `grep` ile aranır.
- **Eşya denetimi (8–9 Kasım).** Yeni eşya ya da tarif eklenince ve her pakette bakılır: fiyatsız eşya, hiçbir tarifte kullanılmayan malzeme, elde edilemeyen malzeme isteyen tarif, kazanda öğrenilemeyen tarif (ACT 1 Zümrüt ve kuzenleri, ACT 2 Yıldız), kendi adında eşya düşüren canlı olmaz.
- **Eşya konuşulmadan kaldırılmaz (12 Kasım).** Önce liste gösterilir; liste görülmeden verilen genel onay sayılmaz.
- **Her eşyanın kendi resmi olur (6 Kasım).** Aynı sürümde, ne olduğuna uygun çizilir; envanterde, kitapta, elde, yerde ve kurulunca kullanılır.
- **Her konuşanın kendi resmi olur (30 Ekim).** Yeni kişi ya da şey eklenince konuşma resmi de eklenir; yoksa pencere resimsiz açılır, başkasının yüzü konmaz.
- **Arena oyunla aynıdır (1 Kasım).** Yeni ya da değişen silah, alet, zırh, ok ve etki aynı sürümde arenaya da girer (web'de `weaponList`, `pickerHTML`); belgede ve notlarda yazılır.
- **Pencerenin dışına basmak "Anladım" demektir (3 Kasım).** Hiçbir ders ya da görev tek bir düğmeye bağlı kalıp takılmaz.
- **Ekranı oynatan efekt yok (28 Kasım).** Kamera sallantısı ve hareket bulanıklığı eklenmez; ışık, gölge, yansıma, parçacık ve nesnenin kendi titremesi olur.
- **Eski kural tutulmaz (6 Kasım).** Belge yalnız bugünü anlatır; 20 sürümden eski etiketler ve "eskiden şöyleydi" cümleleri silinir. Kalkan sistem belgeden de koddan da silinir, `if(false)` ile susturulmaz.

## Performans (30 Ekim; ayrıntı: belge, Teknoloji › Performans kuralları)
- Önce sebep bulunur, sonra düzeltilir. Ölçülmeyen düzeltme notlarda "deneme" diye yazılır, "giderildi" denmez. Web'de ilk bakılacaklar: menüde "klasik çizim" yazısı, `PERF.lvl`, hangi sürümde başladığı.
- Kare döngüsü, açılış ya da harita verisi değişince eski ve yeni sürüm `proje/tests/olcum.js` ile ölçülür, sayılar DEVAM_NOTU'na yazılır.
- Kendiliğinden değişen ayar cihazda kalıcı olmaz ve ekranda görünür. Oyun sırasında bütün harita taranmaz. Yüklemede bekleme en çok 2,5 saniyedir.
- Görsel efekti durdurmak düzeltme değildir; başka yol yoksa Boğaç'a sorulur.

## Depo
| Dal | İçinde |
|---|---|
| `main` | Web oyunu, tasarım belgesi, notlar, Godot'nun web çıktısı (`godot-deneme/`) ve Windows zip'i. Site buradan yayınlanır. |
| `godot` | Godot projesi (`godot/`). `build/` depoya girmez. |
| `bekleyen-paket` | Yayın önce buraya, sonra `main`'e gider. |

- **Belge** `proje/tools/belge/parts/*.md` dosyalarından üretilir. `belge.*` ve `proje/` içindeki kopyaları elle düzenlenmez.
- **Web oyunu** tek dosyadır: `proje/Hammadde_prototip.html`. Kök `index.html` bunun aynısı ile 11. satırdan sonraki 4 satırdır; `sw.js`'e dokunulmaz. Yeni davranış `</body>` öncesine `<script id="vNNN">` bloğu olarak girer (`window.__plEval`). ES2018: `?.` ve `??` yok, `nn(a,b)` var.
- Web'de `ICON`, `ICONC`, `PSPR` önbelleği yalnız yeni eklenen eşyanın adı için silinir; hiçbir denetim `icon()`'u bütün eşyalar için çağırmaz (6 Kasım).
- Telefon ve tablet aynı sürümü oynar (27 Ekim). `telefon/` dondurulmuş yedektir (deposu `purple-light-phone`), Boğaç söylemeden değişmez.
- **Godot** 4.7, Compatibility. Tür çıkarılamayan yerde açık tür yazılır. `oyun.harita` sözlük, `oyun.harita_k` büyük harita, `oyun.kademe_k` silah kademesidir. Arayüz teması `scripts/tema.gd`. Adresten açılan denemeler yalnız "Web Deneme" derlemesinde çalışır (liste: `oyun.gd` `_sorgu`).
- **ComfyUI ortaktır (25 Kasım).** Aynı anda en çok 2 iş verilir; sıranın sonuna eklenir, öbür projenin önüne geçmez (27 Aralık). "ComfyUI'yi bırak" deyince kuyruktaki işlerimiz silinir, "devam" deyince kalınan yerden sürer. Liste ve ayarlar: `godot/tools/comfy_is_listesi.md`; komut: `comfy_ciz.py`.

## Yayın
**Yalnız Boğaç "paket çık" deyince (29 Ekim).** O zamana kadar kayıt, yükleme ve dosya gönderme yoktur; "paket çıkayım mı?" diye de sorulmaz. İki istisna: "ciddi" ya da "kritik" dediği hata ve istediği büyük güncelleme (yeni sistem ya da çok sayıda içerik) aynı turda yayınlanır (29–30 Ekim). Bekleyen pakette tek sürüm durur; yeni istek ona eklenir, eklenemiyorsa hemen paket çıkılır (9 Kasım). Tek yayın yeri GitHub Pages'tir, claude.ai sayfası yapılmaz (28 Ekim).

1. `git fetch`. Önceki site yayını bitmiş olmalı.
2. Notlar yazılır. `GUNCELLEME_NOTLARI.md`: bütün değişiklikler, oyuncunun diliyle, başlıklarla (Oynanış, Düzeltmeler, Görsel, Ses, Arayüz, Kayıtlar, Tasarım belgesi, Proje). `proje/DEVAM_NOTU.md`: değişen dosya, eski kayda etkisi, nasıl geri alınacağı. İkisi de son 20 sürümü tutar (6 Kasım).
3. Sürüm numarası 0,01 artar (5.58 → 5.59) ve her yerde aynıdır: `oyun.gd` `SURUM`, prototip ve `index.html` `verlab`, belgenin "Sürüm" satırı, `data/surum_notu.json` (`tools/surum_notu.py`).
4. Godot'nun "Web" paketi `godot-deneme/index.pck` olur, boyu oradaki `index.html`'e yazılır. Windows oyunu `godot-deneme/indir/PurpleLight_Windows.zip` olur.
5. Belgenin ve notların HTML'i ile PDF'i yenilenir. `chk.js` iki web dosyasında `errors 0` vermeli.
6. Her sürüm ayrı kayıttır: `godot` dalında `Godot · X.YZ: …`, `main`'de `vX.YZ: …`. Geri alma `git revert` ile, belge ve kod birlikte.
7. "pages build and deployment" **completed success** olmadan `main`'e yeni kayıt gitmez (5 Kasım) ve Boğaç'a "çıktı" denmez (1 Kasım). Önceki yayın bitmişken yenisi hata verir ya da 1 dakikadan uzun kuyrukta kalırsa beklenmez: çalışma iptal edilir, yeni kayıtla yeniden yayınlanır (1 Kasım).
8. Boğaç'a kayıt numarası, sitedeki linkler (depo yolu değil), notların **HTML ve PDF'i (md gönderilmez, 30 Ekim)**, değiştiyse belgenin üç hâli ve projenin zip'i verilir.

Komutlar: `.claude/skills/purple-light-surum-yayinla/SKILL.md`. `proje/tools/godot_yayin.sh` ile `proje/tools/belge/yayinla.sh` aynı adımları bulut ortamı için yapar (python3 ve Playwright ister).

## Linkler
- Web oyunu: https://bogacavdar.github.io/purple-light/ · Godot sürümü: https://bogacavdar.github.io/purple-light/godot-deneme/
- Notlar: https://bogacavdar.github.io/purple-light/GUNCELLEME_NOTLARI.html · [PDF](https://bogacavdar.github.io/purple-light/GUNCELLEME_NOTLARI.pdf)
- Belge: https://bogacavdar.github.io/purple-light/belge.html · [PDF](https://bogacavdar.github.io/purple-light/belge.pdf) · [md](https://bogacavdar.github.io/purple-light/belge.md)
