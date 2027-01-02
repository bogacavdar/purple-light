## v5.60 (2 Ocak 2027) · Godot: yeni sistemler, yeni çizimler, yeni pencereler
- Yeni sistemler: `guc.gd` (seviye güçleri), `bolge.gd` (tehlikeler), `gemi_sav.gd` (üç dalga), `magara_is.gd` (mağara işleri), `ozel_kaynak.gd` (gizli yerler). Kayda `guc`, `bolge`, `ozk` ve mağaraya `mek` eklendi; yoksa boş sayılır. Veri: `kusanma.json`, `pazar.json`, `toplama.json` (Gaz maskesi, Serin pelerin).
- Dövüş: `sef_magara.gd` (beş boss), `canli.gd` (hamleler, saldırgan sınırı), `oyuncu.gd`, `ozel.gd`, `vurus.gd`. Denge: zırh K = 25 + 5 × bölge seviyesi, 17 sonrası deneyim yarı, satış bonusu yalnız doğal eşyaya.
- Çizim: `art/kahraman2x`, `art/kisiler2x`, `art/agaclar2x`, `art/esyalar` (32 × 32), `canli_resim.gd`, `doga.gd` + `data/doga.json`. Anılar eski çizim sayfasını kullanır.
- Arayüz: `pencere.gd` (ortak kalıp), `kol.gd` (oyun kolu), `menu_3b.gd` + `data/menu_ada.bin` (Windows açılışı; `include_filter` içinde `data/*.bin`).
- Denendi (penceresiz): `akistest` 257/257 görev, `sistemtest`, `gemitest` (üç dalga ve son sahne), `yoltest` Hikâye yolu. Elle oynanmadı.
- Geri almak: bu commit'i `git revert` et (iki depoda; yeni kayıt alanlarını eski sürüm okumaz).

## v5.59 (30 Aralık 2026) · Godot: elle yapılan görevler, ara sahneler, dövüş
- Görev işleri: yeni `isler.gd`, `is_adim.gd`, `is_adim2.gd`, `is_adim3.gd`, `data/isler.json`; `gorev.gd` işi bitmeyen görevi kapatmaz. Kayda `isler` eklendi, yoksa boş sayılır. Deneme (yalnız "Web Deneme"): `istest=K8.0@X,Y,720`.
- Ara sahneler: `sahne.gd` `film()`, `tesekkur()`, `_arayuz_gizle()` (visibility_layer); adımların `sfx` ve `wait` alanları işler, geçilen sahnenin olayı yine olur. `magara.gd` `_boss_cagir`, `_boss_yeri`; `_cik` yenilmemiş boss'ta `kaya_durum` 2 → 1. `kopru.gd`, `gecit.gd`, `kuzen.gd`. Deneme: `istest=olay.boss0…5|kopru|dag|gemi|teslim`.
- Öğretici: `istasyon.gd` `iscilik` derste Taş balta için 0; `ogretici.gd` kazan adımında Zümrüt konuşur.
- Anıların gelişi: `ani.gd`, `hikaye_yolu.gd`, `uyanis.gd`; kayda `ani.a` eklendi. Duyuru sırası `duyuru.gd`, harita işaretleri `isaret.gd`.
- Dövüş: `canli.gd`, `oyuncu.gd`, `ozel.gd`, `dovus.gd` (savuruş, ısırık uyarısı, sürü sırası); `sef_kralice.gd` yeni, `magara.json`, `art/magara/`, `art/ses/damla.wav`.
- Denendi: görev akışı 257/257, 766 tarif, öğretici, altı mağara görevi, rastgele oynama. Geri almak: bu commit'i `git revert` et (iki depoda; yeni kayıt alanlarını eski sürüm okumaz).

## v5.58 (27 Aralık 2026) · Godot: Hikâye modu kesintisiz
- `oyun.tus_kapali()` (ana menü, giriş, uyanış, anı, göstergeler gizliyken ve konuşmayı kapatan tuşun karesinde oyun tuşları işlemez; `pencere_acik()` bunu içerir), `oyun.sandalda()`. `konusma.gd` `_input` (F / Enter / Boşluk / 1–9), `az_once()`. `imlec.gd` `_ok_gizle()`, artık duraklatmada da çalışır. `uyanis.gd` `_gostergeler()` göstergeleri açar. `kisi.gd` "!" ayrı düğümde (`unlem`, z 2).
- Hikâye kaydı `{hikaye = "adımın adı", sira = n}`; adımların `ad` alanı değişmez, 5.57 ve öncesinin sıra numaraları donmuş `SIRA_557` listesinden çevrilir. Son yolculuğun saati 21.30.
- `project.godot`: ad "Purple Light", `use_custom_user_dir`; `Kayit.eskiyi_al()` eski "Purple Light (Godot deneme)" klasöründen kopyalar (`user://eski_alindi` bir kez işareti).
- `Girdi.deneme()`: F9, `_sorgu()` denemeleri yalnız hata ayıklama ya da `deneme` özellikli derlemede. `export_presets.cfg` yeni "Web Deneme"; `onizle.sh` onu kullanır. Yayın "Web" ile çıkar, orada `?yoltest` çalışmaz.
- Sekiz anı karesi yenilendi (`art/ani_sahne/` bisiklet_a, kolye_c, bilet_a, semsiye_a, konser_b, kaktus_c, pasta_a, pasta_c ve maskeleri); `tools/ani_maske.py` boyama alanları ve `GOZ` listesine semsiye_c (mavi çizilmiş gözler kahverengi), kadeh ve diz (gri çizilmiş gözler seçilen göz rengini alır; son sahnenin döngüsü de `goz()` çağırır), `tools/ani_hazirla.py` konser ve bisiklet ışıkları, `data/ani_sahne.json`.
- Bütün anı ve son sahne kareleri `ani_hazirla.py` `az()`den geçer: renk azaltmada (MEDIANCUT) rengi kayan yerler canlı paletten (MAXCOVERAGE) alınır, kalanı aynıdır. `TAM` listesindeki karelerin boyama bölgesi canlı hâlden çıkar, ötekilerinki aynı kaldı.
- `zaman.gd` `ISIK_TAVAN`, `isik_toplam()`; `yaratici.gd` ve `ana_menu.gd` klavye seçimi, `yazilar()`. Geri almak: bu commit'i `git revert` et (iki depoda; kayıtlar yeni klasörde kalır).

## v5.57 (23 Aralık 2026) · Godot: ana menü web'deki gibi
- Godot yeni `scripts/menu_sahne.gd` (web v48-b5 drawTitle, buildIsland, hdIsland; SubViewport, 180 birim yükseklik, 2 kat incelik, tohumlar web'le aynı), `scripts/ana_menu.gd` (logo, düğmeler, simgeler, pencereler; düğmeler `tema_yok`, ölçüler `_yerlestir`), `art/ui/logo{,_parilti,_kenar}.png` (`tools/menu_logo.py`), `data/surum_notu.json` (`tools/surum_notu.py`, godot_yayin.sh çağırır). `kayit.gd`'nin eski ana menü çizimi ve `art/ui/menu_arka.png` silindi; `ses.gd` ana menüde wind (0,16) ve b5drone çalar. Geri almak: bu commit'i `git revert` et (iki depoda).
- Godot anıları: `scripts/ani_sahne.gd` (CanvasLayer 35, `data/ani_sahne.json` planları, boyama maskesi, kar/yağmur/yaprak/toz/ışık çizimi), `art/ani_sahne/` (512×288, açılırken 3 kat), `tools/ani_planlar.py` → `tools/comfy_ciz.py` → `tools/ani_hazirla.py` (boyama bölgeleri `tools/ani_maske.py`). `ani.gd` `_ac` uygunsa tam ekranı açar, değilse eski pencere. `ayarlar.gd` `durakti` (ana menüde duraklatma geri gelir), `el_yapimi.gd` yazılı sayfalar tam genişlik.
- Godot telefon düzeni: `boyut.gd` `olcek_kur` (kısa kenar 480 birim, `content_scale_factor`), `sigdir` (sabit pencereleri küçültür), `_kaydir` (listelerde düğme üstünden kaydırma); `hud_menu.gd` `kapli`, ✕ (`kapat_d`), küçük harita 0,62; `canta.gd` sağ sütun kayar; `ani_sahne.gd` `yazi_kat`. `el_yapimi.gd` `sayfa`: kitapta sayfa değişince liste baştan. Küçük harita çerçevesi sağdan taşmaz (`oyun.gd`, her ekranda).
- Godot yazıları: `Tema.dunya` (kamera büyütmesi kadar `oversampling`, `_yakinlik` günceller; CanvasLayer dışındaki Label'lara `_duzelt` verir), `Tema.yazi_tipi(k)` (ara sahne ve anı resimleri), arayüz yazı tipinde alt piksel kapalı; `olcek_kur` bilgisayarda da 0,25 adımla ölçekler; `kisi.gd` ad görünürken ! yukarıda.
- Godot anı çizimleri: 7 plan yeniden (`kar_a`, `kar_b`, `otogar_a`, `kolye_b`, `kolye_c`, `konser_b`, `pasta_c`); mavi/yeşil gözler `ani_maske.py` `GOZ` ile kahverengi. `hikaye.gd` sahne penceresi ağaca eklendikten sonra konumlandığı için taşıyordu, artık iki yöne büyüyerek ortalanır.
- `ani_sahne.gd` `_yer` / `UST_PAY`: yassı ekranda resim alttan kesilir. `tema.gd` `_duzelt` düğümü kimliğiyle alır (silinen düğümde sürekli "Lambda capture was freed" hatası veriyordu). `oyun.gd` `gemitest` teklif sahnesinin sonuna kadar yürür.
- Hikâye modu: `hikaye_yolu.gd` (`ogretici.gd` türevi; adımlar `_adimlar()`, kayıt `{hikaye = adım}`), `oyun.sakin()` tehlikeleri, `ogr.sade()` göstergeleri kapatır; `tik_hedef` tıklanan parıltı / sandal; sandal `art/hikaye/sandal.png` (ComfyUI). Deneme: `yoltest`, `yoltest=ADIM`, `yoltest_yukle`; önizlemede `?yoltest=ADIM&elle`. `yaratici.gd` `_kart` büyük zorluk kartları.
- `oyun.gd` `YAN_ESYA` / `_esya_ciz` / `esya_engel`: web v425esya çizimleri `art/kisi_esya/`. Hikâye yolunda Zümrüt'ün çadırı `cadir`.
- Zemin TileMapLayer yerine `zemin.gd` + `zemin.gdshader`; `golge.gd`, `isik_kati.gd`, `yakin.gd` yeni; `gecis.gd` kalktı, `su.gd` yalnız yansıma. `canlilari_ver()` çocuk listesi değişince tarar.
- Godot vuruş hissi: yeni `vurus.gd` (`yay`, `cizgi`, `darbe`, `oyuncuya`, `toz`, `malzeme`), `efekt.gd` `hasar`/`kirik`, `canli.gd` `dondu`/`ezil`/`hp_g`/`_it` (kb sözlüğü artık `s` ister), `oyuncu.gd` `_savur`/`_yaslan`/`yara`; eski `kavis` kalktı. Deneme: `?yoltest=12&elle&normal&dovus=Kurt&silah=Demir kılıç&yavas=8`.
- Godot modelleri: `tools/canli_kare.py` (tek ComfyUI resminden 6 kare: duruş, 4 yürüyüş, hamle), `data/canlilar_*.json` ve `data/ada2/canlilar_*.json` yalnız ölçü alanları (`fw,fh,ox,oy,top,shadow`) değişti. Yan yana bakmak: `&sergi=Kurt,Tavşan`. `tools/aktar.py` en güncel hâli Boğaç'ın klasörüne koyar.

## v5.56 (5 Aralık 2026) · Godot: arayüz teması + Windows indirme
- Godot yeni `scripts/tema.gd` (Tema.kur: varsayılan temaya katılır; node_added ile koyu düz StyleBoxFlat panelleri ahşap panoya, küçükleri `_kart_renk`e, koyu düğmeleri ortak düğmeye çevirir), `art/ui/{panel,dugme,menu_arka}.png` (ComfyUI ui_panel_a, ui_dugme_a, ui_arka_a). `kayit.gd` ana menü (arka plan, ortalı düğmeler, kısa Arena yazısı), `oyun.gd` Tema.kur + masaüstünde komut satırı test kancaları, `canta.gd` yuva stili, `basarim.gd` harita_k.yuzde, `hava.gd` tint tipi.
- `godot-deneme/indir/PurpleLight_Windows.zip` (Windows dışa aktarımı, ~57 MB). Geri almak: bu commit'i `git revert` et (iki depoda).

## v5.55 (5 Aralık 2026) · Godot: Kavak ayrıntılı
- Godot `art/agaclar2x/agac_kavak_{0..2}.png` + `_n` (ComfyUI "agac2x_kavakb", tools/nesne2x.py). Geri almak: bu commit'i `git revert` et.

## v5.54 (5 Aralık 2026) · Godot: grafik yenileme 1 (Çayır zemini, ağaçlar, geçişler)
- Godot: `art/zemin2x_0..2.png` (tools/serpistir.py, tools/zemin2x.py), oyun.gd `_zemin` (zemin2x varsa karo 32 px, katman yarı ölçek, eski karolar `_buyut` ile 2 kat), yeni `scripts/gecis.gd` (çim saçağı), `art/agaclar2x/agac_{elma,armut,cam}_{0..2}.png` + `_n` (tools/nesne2x.py, mor zemin anahtarlama, yaprak rengi eskiye yakınlaştırma), agac.gd `kur(..., olcek)`, oyun.gd `_agaclar` 2x resmi tercih eder. ComfyUI iş listesi: tools/comfy_is_listesi.md. Test kancası `agac2xtest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.53 (5 Aralık 2026) · Godot: görev sayaçları (B1, D4, N3 açılmıyordu)
- Godot `gorev.gd`: DESTEK'e "campup", QC_DESTEK'e "sharp", "sold", "cook"; `ilerleme`/`satir` "campup"; `hedef` "c" yalnız balık/tuzak. Sayaçlar: kamp.gd `yak` (campset) ve `_bitir` (cook), oyun.gd `bile` (sharp), pazar.gd `sat`/`toplu_sat` (sold). Akış denemesi `_akis_test` (kanca `akistest`). Geri almak: bu commit'i `git revert` et (kayıtta `gorev.qc` alanına yeni anahtarlar eklenir, eski sürüm okumaz, zararsız).

## v5.52 (5 Aralık 2026) · Godot: elde yay
- Godot `kademe.gd`: `_yay_ciz()` (web drawBow), `bs_t/bs_a/bs_h` (yay_at), BOWT'a ahşap rengi, `ok_ciz(..., iz)`. Test kancası `eldeyay`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.51 (28 Kasım 2026) · Godot: kabartmalı ışık
- Godot: `tools/normal_uret.py` (kubbe 0,6, ayrıntı 0,25, güç 1,0) → `art/agaclar/*_n.png`, `art/dugumler/*_n.png`, `art/kahraman_n.png`; `grafik.gd` `kabart()` (CanvasTexture), `_kahraman()`, `_isik_yukseklik()` (PointLight2D height 150). Test kancası `kabarttest` (`&duz`, `&yukN`). Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.50 (28 Kasım 2026) · Godot: su yansıması
- Godot `su.gd`: `_yansima/_spr/_ters/_kova/_yakin_su` (128 px kovalar; yalnız su karolarına, karo karo kırpılmış ters çizim), parıltı rengi saate göre. Test kancası `yansitest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.49 (28 Kasım 2026) · Godot: ortam parçacıkları
- Godot `grafik.gd`: `Ortam` (follow_viewport CanvasLayer, CanvasModulate'ten etkilenmez), `_ortam_tur/_ortam`. Test kancası `grafiktest&bioN&gece`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.48 (28 Kasım 2026) · Godot: parıltı ve gölge
- Godot `grafik.gd`: `PARILTI`, `_isik_kur/_parilti` (12 PointLight2D havuzu, 0,4 sn'de en yakınlar), `Golge` (maden ve çalı düğümlerine show_behind_parent çocuk). Test kancası `grafiktest&bioN&gece`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.47 (28 Kasım 2026) · Godot: biyom renk havası ve rüzgâr
- Godot: yeni `scripts/grafik.gd` (oyun.gd'de `grafik`; `renk_guncelle` biyom tonuyla çarpar; `RUZGAR` gölgelendiricisi ağaç `spr` ve ot düğümlerine, `dugum_ekle` de `ot_ver` çağırır). CLAUDE.md: "EKRANI OYNATAN EFEKT YOK" kuralı. Test kancası `grafiktest` (`&bio2`..`&bio5`). Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.46 (28 Kasım 2026) · Godot: eldeki alet
- Godot `oyuncu.gd`: `_elde_ciz()`, `elde_spr`, `ELDE_Z` (web drawHeld + v322tier z). Test kancası `eldetest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.45 (28 Kasım 2026) · Godot: maden kayası duvardır
- Godot `oyun.gd`: `kaya_at()` (48 px ızgara, 1,5 sn'de bir ya da düğüm sayısı değişince yeniden kurulur), `engel()` onu sorar; `_kaya_kurtar()` (_process, 0,25 sn). Web v229. Test kancası `kayaduvar`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.44 (28 Kasım 2026) · Godot: yunuslar
- Godot: yeni `scripts/yunus.gd` (web v67; oyun.gd'de `yunus`), resim `art/yunus.png` (web DROWS/DPAL'den). Test kancası `yunustest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.43 (28 Kasım 2026) · Godot: farenin altındakinin adı
- Godot `imlec.gd`: `_ipucu_kur/_ipucu/_ne/_kazma` (web v146 hovtip). Test kancası `ipucutest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.42 (28 Kasım 2026) · Godot: Börü B5 eşyası
- Godot `gorev.gd`: `_b5_esya()` (web v426b5), `giyili()`; "any" ilerlemesi giyileni de sayar, satırı p[2]/p[3] etiketini kullanır. Test kancası `b5test`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).

## v5.41 (28 Kasım 2026) · Godot: onay kutusu
- Godot `konusma.gd`: `onay(metin, f, evet, hayir)` (web confirmBox #q2cf; `onay_kat`, `onay_kutu`, Enter = evet, dışarı/Esc = Vazgeç). kopru.gd, gecit.gd, kuzen.gd (gemi) bunu çağırır. Test kancası `onaytest`. Geri almak: bu commit'i `git revert` et (kayıt alanı yok).
