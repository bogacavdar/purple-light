## Adım 0 · Deneme: Çayır'ın oyuncunun başladığı 80×60 karelik parçası.
## Bütün sayılar ve resimler web oyunundan otomatik dökülür (godot/tools/disa_aktar.js → data/*.json, art/*.png).
extends Node2D

const SURUM := "Godot · 5.60"

var harita: Dictionary
var ada := 1               # 1 = Yıldızsız Ada, 2 = ACT 2'nin adası (yonca ada); bir anda bellekte tek ada (web ISLE)
var ada_diger := {}        # öbür adanın kendi durumu (yer, kurulanlar, mezarlar, köprü, geçit, tuzaklar); kayıtta korunur
var yerler2 := {}          # ikinci adanın yerleri (data/ada2/yerler.json)
const ADA_YEREL := ["yapi", "insa", "mezarlar", "kopru", "gecit", "balik", "kesif"]
var dunya: Dictionary
var canlilar: Dictionary
var oyuncu_veri: Dictionary

var T := 16
var bx0 := 0  # bölgenin dünya karesi cinsinden sol üstü
var by0 := 0
var bw := 0
var bh := 0
var tiles: PackedByteArray
var tvar: PackedByteArray
var agac_izgara := {}  # 32 px'lik hücre → o hücredeki ağaçlar (web: TGRID)
var agaclar: Array = []
var dugumler: Array = []
var env
var el_yapimi
var istasyon
var konusma
var kisiler: Array = []
var gorev
var sahne
var canli_liste := {}         # biyom → [[tür, istenen, koşul]] (web BANIM)
var atis                      # canlıların attığı diken ve tükürükler (atis.gd)
var dogum_t := 1.0
var paket_no := 0
var pazar
var zaman
var kayit
var basta := false
var gorunus := {}            # oyuncunun görünüşü (karakter yaratma)
var sevgili := {}
var zorluk := "normal"
var tehlike := 1               # Ayarlar'daki tehlike: 0 Rahat · 1 Normal · 2 Zor (kayıtta durur, oyun sırasında değişir)
var ad_kahraman := ""
var ad_sevgili := ""
var cine
var uyanis
var kol
var mezarlar: Array = []   # bayılınca kalan çantalar: {p, inv, vio, dugum}
var balon_yazi: Label
var balon_t := 0.0
var magara
var mesale
var ortam: CanvasModulate
var taban_renk := Color.WHITE
var sahne_renk := Color.WHITE
var bio_arr: PackedByteArray
var kh_resim: TextureRect
var toplama_veri: Dictionary
var toplama

var nesneler: Node2D  # y sıralı: ağaçlar, düğümler, canlılar, oyuncu
var efekt: Node2D
var oyuncu: Node2D
var kamera: Camera2D
var hud: CanvasLayer
var can_cubugu: ProgressBar
var enerji_cubugu: ProgressBar
var etki_yazi: RichTextLabel
var yetenekler := {}        # web skills: S1 atılma, P0 savuşturma (yetenek ağacı 1f-3b-3)
var ders                    # Börü'nün dersleri (ders.gd)
var yetenek                 # yetenek ağacı (yetenek.gd)
var ogr                     # öğretici (ogretici.gd)
var kuzen                   # kuzenler, pazarcı kuzenler, Sinan (kuzen.gd)
var kisi_veri := {}         # data/kisiler_orman.json (ustalar, biyomlar)
var istasyonlar: Array = [] # Orman'ın kazanı, ocak, örsler, tezgâh
var kademe := {}            # dövülen tarif → kademe (web tierOf)
var zirh_set := {}          # zırh tarifleri (web ARMORSET)
var kusanma := {}           # data/kusanma.json (web EQUIP, silahlar, SPS)
var kusam := {}             # yuva → giyilen eşya (web equip)
var puan := {}              # özellik → verilen seviye puanı (web SPT)
var puan_ders := 0          # ilk seviye kartı: 0 gösterilmedi, 1 gösterildi, 2 ilk puan verildi
var karakter                # karakter penceresi (karakter_pen.gd)
var yapi                    # kurulan yapılar ve evler (yapi.gd)
var sinan                   # Usta Sinan'ın sipariş pencereleri (sinan.gd)
var atolye                  # Atölye penceresi ve üretimi (atolye.gd)
var yan                     # yan görevler (yan.gd)
var isler                   # ana görevlerin elle yapılan işleri (isler.gd)
var iz                      # eşinden kalan izler (iz.gd)
var gecit                   # Doğu geçidi ve sıradağ (gecit.gd)
var zemin                   # zemin.gd: karo haritasını ekran kartında çizer
var kopru                   # büyük nehrin köprüleri (kopru.gd)
var camur_dedi := false
var evcil                   # evcil hayvanlar ve Çoban Davut (evcil.gd)
var ev                      # evin içi ve Döşe (ev_ici.gd)
var enkaz: Node2D           # Barbaros'un gemisinin enkazı (kuzen.gd çizer)
var portal                  # adalar arası portallar (portal.gd)
var hikaye                  # Ada halkı hikâyeleri (hikaye.gd)
var isikci                  # Yıldızsız Işıkçı ve Kafa lambası (isikci.gd)
var gezgin                  # Yıldızsız Gezgin ve robot köpekler (gezgin.gd)
var reis                    # Reisler (reis.gd)
var ozel                    # özel vuruşlar (ozel.gd)
var dovus                   # Börü'nün dövüş dersleri ve ulti (dovus.gd)
var ult := 0.0              # ulti çubuğu (0–100)
var harita_k                # keşif sisi, büyük harita (M), yan görev işaretleri (harita.gd)
var ani                     # anılar (ani.gd)
var roket                   # ACT 2'nin sonu: fırlatma, kavuşma, son kart (roket.gd)
var almanak                 # almanak.gd (U)
var gizli                   # gizli.gd: gizli şeyler
var ayarlar                 # ayarlar.gd (O)
var isaret                  # isaret.gd: kendi işaretlerin ve yol gösteren ok (T)
var ist                     # istatistik.gd: sayaçlar ve oyun süresi
var ses                     # ses.gd: müzik, ortam sesleri, efektler
var hava                    # hava.gd: hava, mevsim, sıcaklık, kar
var soguk                   # soguk.gd: üşüme, buzlanma, ayak izleri
var halat                   # halat.gd: Tuncay'ın halat yolları
var yemek                   # yemek.gd: yemek etkileri ve yemek listesi
var kamp                    # kamp.gd: kamp ateşi ve ateşte pişirme
var sise                    # sise.gd: kıyıya vuran şişeler
var yazilimci               # yazilimci.gd: gece beliren Boğaç
var istem                   # istem.gd: F'nin ne yapacağını söyleyen eylem ipucu
var doga                   # doga.gd: bölgelerin kendi taşları, gövdeleri, simge yerleri
var yakin                  # yakin.gd: yalnız çevredeki ağaç ve otlar çizilir
var golgeler               # golge.gd: güneşten ve ateşten düşen gölgeler
var vurus                  # vurus.gd: vuruş hissi (iz, darbe yıldızı, parçalar)
var isik_kati              # isik_kati.gd: ışık taşması, bulut gölgesi, altın saat
var grafik                  # grafik.gd: biyom renk havası ve rüzgâr (Godot'ya özgü, durağan)
var yunus                   # yunus.gd: açık denizde sıçrayan yunuslar (web v67)
var kademe_k                # kademe.gd: silahların kademe kimliği (web v322tier)
var duyuru                  # duyuru.gd: gün, seviye ve keşif afişleri (web daybanner/lvlup/discover)
var kopek                   # kopek.gd: robot köpeklerin gizli günlüğü (ACT 3)
var imlec                   # imlec.gd: mor ışıkta piksel el imleci
var hud_menu                # hud_menu.gd: sol kare düğmeler, sağ üst düğmeler, büyük çubuklar
var kontrol                 # kontrol.gd: tıkla-git, H, Alt+Enter, yuvaya sağ tık
var dokun                   # dokun.gd: dokunmatik joystick ve dövüş düğmeleri
var hile                    # hile.gd: hile modu, ped, pencere (oturumluk)
var arena = null            # arena.gd: yalnız arenadayken
var kesif                   # kesif.gd: keşif defteri ve Zümrüt'ün bilmecesi
var basarim                 # basarim.gd (cihaza kayıtlı başarımlar)
var ys                      # mor ışık saldırıları ve Yıldızsızlar (yildizsiz.gd)
var guc                     # seviye güçleri (guc.gd)
var bolge                   # bölge tehlikeleri (bolge.gd)
var magara_is               # mağaraların kendi işi (magara_is.gd)
var gemi_sav                # gemi savunması (gemi_sav.gd)
var ozel_kaynak             # gizli kaynak yerleri (ozel_kaynak.gd)
var buyu                    # mor mana ve asalar (buyu.gd)
var act2                    # ACT 2 adasının ustaları: Yıldız (act2.gd); yalnız ikinci adada
var poyraz                  # Gemici Poyraz ve deniz (poyraz.gd)
var ciftlik                 # Çiftçi Ekin ve Bereket Adası (ciftlik.gd)
var balik                   # balık tutma, tuzaklar, gece buluntuları (balik.gd)
var insa                    # İnşa kipi: zemin, çit, duvar, kapı, fener (insa.gd)
var dl_agac := false        # Börü'nün dersi bitti, yetenek ağacını gösterecek (1f-3b-3)
var silah_yazi: Label
var parlama_shader: Shader
var rng := RandomNumberGenerator.new()
var canli_sayac := {}

func _ready() -> void:
	Kayit.eskiyi_al()
	Girdi.kur()
	Boyut.olcek_kur(get_window())
	if Tema.tema == null: Tema.kur(get_tree().root)
	ada = int(Kayit.bekleyen.get("ada", 1)) if not Kayit.bekleyen.is_empty() else 1
	var dk := "res://data/ada2/" if ada == 2 else "res://data/"
	harita = _json(dk + "harita.json")
	dunya = _json(dk + "dunya.json")
	if ada == 2: yerler2 = _json("res://data/ada2/yerler.json")
	var CC: Dictionary = _json("res://data/canlilar_cayir.json")
	canlilar = CC.canlilar
	canli_liste = {0: CC.liste} if ada == 1 else {}
	var dosyalar := {1: "orman", 2: "bataklik", 3: "kayalik", 4: "kul", 5: "kristal"}
	for bi in dosyalar:
		if ada == 2:
			var C3: Dictionary = _json("res://data/canlilar_%s.json" % dosyalar[bi])
			for k in C3.canlilar: canlilar[k] = C3.canlilar[k]
			continue
		var C2: Dictionary = _json("res://data/canlilar_%s.json" % dosyalar[bi])
		for k in C2.canlilar: canlilar[k] = C2.canlilar[k]
		canli_liste[bi] = C2.liste
	if ada == 2:
		# ikinci adanın kendi canlıları (web __I2C.anim + NEWN; tools/disa_aktar_canli.js ADA=2)
		for b2 in 6:
			var A2: Dictionary = _json("res://data/ada2/canlilar_%d.json" % b2)
			for k in A2.canlilar: canlilar[k] = A2.canlilar[k]
			canli_liste[b2] = A2.liste
	oyuncu_veri = _json("res://data/oyuncu.json")
	T = int(harita.T)
	bx0 = int(harita.region.x0); by0 = int(harita.region.y0)
	bw = int(harita.region.w); bh = int(harita.region.h)
	tiles = Marshalls.base64_to_raw(harita.tiles)
	tvar = Marshalls.base64_to_raw(harita.tvar)
	parlama_shader = load("res://scripts/parlama.gdshader")
	# yazı tipine yedek: ✓ ✗ ▸ gibi işaretler DejaVu'dan, sahnedeki duygu işaretleri (💧 💡 💢 ✨) küçük bir Noto Emoji parçasından
	var yf: Font = ThemeDB.fallback_font
	yf.fallbacks = [load("res://fonts/DejaVuSans.ttf"), load("res://fonts/emoji.ttf")]
	Tema.dunya = yf.duplicate()
	yf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED     # arayüz ölçeği 1,25 ya da telefon ölçeğiyken harfler silinip kaymasın
	_hud()
	_zemin()
	_kucuk_harita()
	nesneler = Node2D.new()
	nesneler.y_sort_enabled = true
	nesneler.child_entered_tree.connect(func(c): if c.has_method("vuruldu"): _canlilar.append(c))
	nesneler.child_exiting_tree.connect(func(c): _canlilar.erase(c))
	add_child(nesneler)
	toplama_veri = _json("res://data/toplama.json")
	if ada == 2:
		var EK: Dictionary = _json("res://data/ada2/toplama_ek.json")
		for k in EK.nodes: toplama_veri.nodes[k] = EK.nodes[k]
		for k in EK.trees: toplama_veri.trees[k] = EK.trees[k]
		for k in EK.items:
			if not toplama_veri.items.has(k): toplama_veri.items[k] = EK.items[k]
	_agaclar()
	_dugumler()
	oyuncu = preload("res://scripts/oyuncu.gd").new()
	oyuncu.oyun = self
	oyuncu.position = Vector2(harita.spawn.x, harita.spawn.y)
	nesneler.add_child(oyuncu)
	env = preload("res://scripts/envanter.gd").new()
	add_child(env)
	env.kur(self)
	el_yapimi = preload("res://scripts/el_yapimi.gd").new()
	add_child(el_yapimi)
	el_yapimi.kur(self)
	pazar = preload("res://scripts/pazar.gd").new()
	add_child(pazar)
	istasyon = preload("res://scripts/istasyon.gd").new()
	add_child(istasyon)
	istasyon.kur(self)
	pazar.kur(self)
	konusma = preload("res://scripts/konusma.gd").new()
	hud.add_child(konusma)
	konusma.kur(self)
	_kisiler()
	ders = preload("res://scripts/ders.gd").new()
	add_child(ders)
	ders.kur(self)
	yetenek = preload("res://scripts/yetenek.gd").new()
	add_child(yetenek)
	yetenek.kur(self)
	sahne = preload("res://scripts/sahne.gd").new()
	hud.add_child(sahne)
	hud.move_child(sahne, konusma.get_index())
	sahne.kur(self)
	gorev = preload("res://scripts/gorev.gd").new()
	add_child(gorev)
	gorev.kur(self)
	kuzen = preload("res://scripts/kuzen.gd").new()
	add_child(kuzen)
	kuzen.kur(self)
	yapi = preload("res://scripts/yapi.gd").new()
	add_child(yapi)
	yapi.kur(self)
	insa = preload("res://scripts/insa.gd").new()
	add_child(insa)
	insa.kur(self)
	iz = preload("res://scripts/iz.gd").new()
	add_child(iz)
	iz.kur(self)
	gecit = preload("res://scripts/gecit.gd").new()
	add_child(gecit)
	gecit.kur(self)
	balik = preload("res://scripts/balik.gd").new()
	add_child(balik)
	balik.kur(self)
	ciftlik = preload("res://scripts/ciftlik.gd").new()
	add_child(ciftlik)
	ciftlik.kur(self)
	poyraz = preload("res://scripts/poyraz.gd").new()
	add_child(poyraz)
	poyraz.kur(self)
	gezgin = preload("res://scripts/gezgin.gd").new()
	add_child(gezgin)
	gezgin.kur(self)
	isikci = preload("res://scripts/isikci.gd").new()
	add_child(isikci)
	isikci.kur(self)
	hikaye = preload("res://scripts/hikaye.gd").new()
	add_child(hikaye)
	hikaye.kur(self)
	portal = preload("res://scripts/portal.gd").new()
	add_child(portal)
	portal.kur(self)
	kopru = preload("res://scripts/kopru.gd").new()
	add_child(kopru)
	kopru.kur(self)
	ozel = preload("res://scripts/ozel.gd").new()
	add_child(ozel)
	ozel.kur(self)
	dovus = preload("res://scripts/dovus.gd").new()
	add_child(dovus)
	dovus.kur(self)
	reis = preload("res://scripts/reis.gd").new()
	add_child(reis)
	reis.kur(self)
	harita_k = preload("res://scripts/harita.gd").new()
	add_child(harita_k)
	harita_k.kur(self)
	ani = preload("res://scripts/ani.gd").new()
	add_child(ani)
	ani.kur(self)
	roket = preload("res://scripts/roket.gd").new()
	add_child(roket)
	roket.kur(self)
	isaret = preload("res://scripts/isaret.gd").new()
	add_child(isaret)
	isaret.kur(self)
	ist = preload("res://scripts/istatistik.gd").new()
	add_child(ist)
	ist.kur(self)
	ayarlar = preload("res://scripts/ayarlar.gd").new()
	add_child(ayarlar)
	ayarlar.kur(self)
	ses = preload("res://scripts/ses.gd").new()
	add_child(ses)
	ses.kur(self)
	yardim_guncelle()
	hile = preload("res://scripts/hile.gd").new()
	add_child(hile)
	hile.kur(self)
	gizli = preload("res://scripts/gizli.gd").new()
	add_child(gizli)
	gizli.kur(self)
	kesif = preload("res://scripts/kesif.gd").new()
	add_child(kesif)
	kesif.kur(self)
	almanak = preload("res://scripts/almanak.gd").new()
	add_child(almanak)
	almanak.kur(self)
	basarim = preload("res://scripts/basarim.gd").new()
	add_child(basarim)
	basarim.kur(self)
	guc = preload("res://scripts/guc.gd").new()
	add_child(guc)
	guc.kur(self)
	ys = preload("res://scripts/yildizsiz.gd").new()
	add_child(ys)
	ys.kur(self)
	buyu = preload("res://scripts/buyu.gd").new()
	add_child(buyu)
	buyu.kur(self)
	evcil = preload("res://scripts/evcil.gd").new()
	add_child(evcil)
	evcil.kur(self)
	yan = preload("res://scripts/yan.gd").new()
	add_child(yan)
	yan.kur(self)
	isler = preload("res://scripts/isler.gd").new()
	add_child(isler)
	isler.kur(self)
	ev = preload("res://scripts/ev_ici.gd").new()
	add_child(ev)
	move_child(ev, hud.get_index())
	ev.kur(self)
	atolye = preload("res://scripts/atolye.gd").new()
	add_child(atolye)
	atolye.kur(self)
	sinan = preload("res://scripts/sinan.gd").new()
	add_child(sinan)
	sinan.kur(self)
	karakter = preload("res://scripts/karakter_pen.gd").new()
	add_child(karakter)
	karakter.kur(self)
	ogr = (preload("res://scripts/hikaye_yolu.gd") if str(Kayit.bekleyen.get("zorluk", "")) == "hikaye" or _sorgu().contains("yoltest") else preload("res://scripts/ogretici.gd")).new()
	add_child(ogr)
	ogr.kur(self)
	ortam = CanvasModulate.new()
	add_child(ortam)
	mesale = preload("res://scripts/mesale.gd").new()
	add_child(mesale)
	magara = preload("res://scripts/magara.gd").new()
	add_child(magara)
	magara.kur(self)
	magara_is = preload("res://scripts/magara_is.gd").new()
	add_child(magara_is)
	magara_is.kur(self)
	bolge = preload("res://scripts/bolge.gd").new()
	add_child(bolge)
	bolge.kur(self)
	gemi_sav = preload("res://scripts/gemi_sav.gd").new()
	add_child(gemi_sav)
	gemi_sav.kur(self)
	ozel_kaynak = preload("res://scripts/ozel_kaynak.gd").new()
	add_child(ozel_kaynak)
	ozel_kaynak.kur(self)
	mesale.kur(self, magara.M.mesale)
	zaman = preload("res://scripts/zaman.gd").new()
	add_child(zaman)
	zaman.kur(self)
	hava = preload("res://scripts/hava.gd").new()
	add_child(hava)
	hava.kur(self)
	soguk = preload("res://scripts/soguk.gd").new()
	add_child(soguk)
	soguk.kur(self)
	yemek = preload("res://scripts/yemek.gd").new()
	add_child(yemek)
	yemek.kur(self)
	kamp = preload("res://scripts/kamp.gd").new()
	add_child(kamp)
	kamp.kur(self)
	sise = preload("res://scripts/sise.gd").new()
	add_child(sise)
	sise.kur(self)
	yazilimci = preload("res://scripts/yazilimci.gd").new()
	add_child(yazilimci)
	yazilimci.kur(self)
	istem = preload("res://scripts/istem.gd").new()
	add_child(istem)
	istem.kur(self)
	kopek = preload("res://scripts/kopek.gd").new()
	add_child(kopek)
	kopek.kur(self)
	duyuru = preload("res://scripts/duyuru.gd").new()
	add_child(duyuru)
	duyuru.kur(self)
	vurus = preload("res://scripts/vurus.gd").new()
	add_child(vurus)
	vurus.kur(self)
	kademe_k = preload("res://scripts/kademe.gd").new()
	add_child(kademe_k)
	kademe_k.kur(self)
	yunus = preload("res://scripts/yunus.gd").new()
	add_child(yunus)
	yunus.kur(self)
	grafik = preload("res://scripts/grafik.gd").new()
	add_child(grafik)
	grafik.kur(self)
	yakin = preload("res://scripts/yakin.gd").new()
	add_child(yakin)
	yakin.kur(self)
	golgeler = preload("res://scripts/golge.gd").new()
	add_child(golgeler)
	golgeler.kur(self)
	if ogr.get("cadir") != null: golgeler.esya.append(ogr.cadir)
	doga = preload("res://scripts/doga.gd").new()
	add_child(doga)
	doga.kur(self)
	if yapi != null:
		for y in yapi.kurulu: yapi.doga_ac(y)
	isik_kati = preload("res://scripts/isik_kati.gd").new()
	add_child(isik_kati)
	isik_kati.kur(self)
	imlec = preload("res://scripts/imlec.gd").new()
	add_child(imlec)
	imlec.kur(self)
	hud_menu = preload("res://scripts/hud_menu.gd").new()
	add_child(hud_menu)
	hud_menu.kur(self)
	kontrol = preload("res://scripts/kontrol.gd").new()
	add_child(kontrol)
	kontrol.kur(self)
	dokun = preload("res://scripts/dokun.gd").new()
	add_child(dokun)
	dokun.kur(self)
	kol = preload("res://scripts/kol.gd").new()
	add_child(kol)
	kol.kur(self)
	balon_yazi = Label.new()
	Tema.soz_yazi(balon_yazi)
	balon_yazi.add_theme_stylebox_override("normal", Tema.soz_kutu())
	Tema.soz_ok(balon_yazi)
	balon_yazi.visible = false
	hud.add_child(balon_yazi); hud.move_child(balon_yazi, 0)      # açık pencerenin üstüne çıkmaz
	# küçük düğmeler ve kemer konuşma kutusunun altında kalır (telefonda kutunun üstüne biniyor, konuşurken basılıyordu)
	for d in [almanak.dugme, hud_menu.kitap_d, env.kemer_kutu, mesale.yuva]:
		if d != null and d.get_parent() == hud and d.get_index() > sahne.get_index(): hud.move_child(d, sahne.get_index())
	toplama = preload("res://scripts/toplama.gd").new()
	toplama.oyun = self
	toplama.env = env
	toplama.G = toplama_veri
	add_child(toplama)
	atis = preload("res://scripts/atis.gd").new()
	atis.oyun = self
	atis.z_index = 4
	add_child(atis)
	efekt = preload("res://scripts/efekt.gd").new()
	efekt.z_index = 50
	add_child(efekt)
	kamera = Camera2D.new()
	kamera_sinir()
	oyuncu.add_child(kamera)
	kamera.make_current()
	# web derlemesinde adrese ?kurt ya da ?tavsan yazılırsa (denetim için) o canlı oyuncunun 5–7 kare yakınına konur
	var q := _sorgu()
	if q != "":
		if q.contains("sestest"): _ses_test.call_deferred()
		if q.contains("havatest"): _hava_test.call_deferred(q)
		if q.contains("halattest"): _halat_test.call_deferred()
		if q.contains("muziktest"): _muzik_test.call_deferred()
		if q.contains("yemektest"): _yemek_test.call_deferred()
		if q.contains("kamptest"): _kamp_test.call_deferred()
		if q.contains("islevtest"): _islev_test.call_deferred()
		if q.contains("sisetest"): _sise_test.call_deferred()
		if q.contains("devtest"): _dev_test.call_deferred()
		if q.contains("rozettest"): _rozet_test.call_deferred()
		if q.contains("istemtest"): _istem_test.call_deferred()
		if q.contains("istest="): isler.onizle.call_deferred(q)
		if q.contains("tiklatest"): _tikla_test.call_deferred()
		if q.contains("kurt"):
			_canli_koy_yakin("Kurt", 6.0)
		if q.contains("tavsan"):
			_canli_koy_yakin("Tavşan", 4.0)
		if q.contains("kemal"):
			oyuncu.position = Vector2(toplama_veri.kisiler[0].x + 20, toplama_veri.kisiler[0].y + 6)
		if q.contains("insatest"):
			oyuncu.position = Vector2(5400, 1720)
			for n3 in ["Çit", "Taş duvar", "Toprak yol", "Tahta kapı", "Direk feneri", "Dal çit"]: env.ekle(n3, 20)
			if q.contains("kirtest"): _kir_test.call_deferred()
		if q.contains("evtest"):
			oyuncu.position = Vector2(5400, 1720)
			var c0: Vector2i = insa.karo(oyuncu.position)
			var ev0 := {n = "Kulübe", tx = c0.x - 1, ty = c0.y - 4, rot = 0, yatak = null}
			yapi.kurulu.append(ev0)
			yapi._kur_dugum(ev0)
			for n4 in ["Hasır yatak", "Taş lamba", "Masa", "Halı", "Perde", "Sandalye", "Asma fener"]: env.ekle(n4)
			if q.contains("gece"):
				zaman.dk = 1300.0
				ev.gir.call_deferred(ev0)
		if q.contains("kecitest") or q.contains("evcilat") or q.contains("evcilkurt"): _evcil_test.call_deferred(q)
		if q.contains("uigaleri"): _ui_galeri.call_deferred()
		if q.contains("agac2xtest"): _agac2x_test.call_deferred()
		if q.contains("kalantest"): _kalan_test.call_deferred()
		if q.contains("akistest"): _akis_test.call_deferred()
		if q.contains("eldeyay"): _yayel_test.call_deferred()
		if q.contains("kabarttest"): _kabart_test.call_deferred()
		if q.contains("yansitest"): _yansi_test.call_deferred()
		if q.contains("grafiktest"): _grafik_test.call_deferred()
		if q.contains("eldetest"): _elde_test.call_deferred()
		if q.contains("kayaduvar"): _kaya_test.call_deferred()
		if q.contains("yunustest"): _yunus_test.call_deferred()
		if q.contains("ipucutest"): _ipucu_test.call_deferred()
		if q.contains("b5test"): _b5_test.call_deferred()
		if q.contains("onaytest"): _onay_test.call_deferred()
		if q.contains("taklatest"): _takla_test.call_deferred()
		if q.contains("kademetest"): q_kademe_yavas = q.contains("yavas"); _kademe_test.call_deferred()
		if q.contains("derskart"): _derskart_test.call_deferred()
		if q.contains("baltakilit"): _baltakilit_test.call_deferred()
		if q.contains("duyurutest"): _duyuru_test.call_deferred()
		if q.contains("kusaktest"): _kusak_test.call_deferred()
		if q.contains("koprutest"): _kopru_test.call_deferred(q.contains("camur"))
		if q.contains("iztest"):
			oyuncu.position = Vector2(7664 + 8, 2280 + 6)
			ad_sevgili = "Elif"
		if q.contains("yantest_"): _yan_test.call_deferred(RegEx.create_from_string("yantest_([a-z]+)").search(q).get_string(1))
		if q.contains("ekintest"): _ekin_test.call_deferred()
		if q.contains("adatest"): _ada_test.call_deferred(q)
		if q.contains("denizt"): _deniz_test.call_deferred()
		if q.contains("kopektest"): _kopek_test.call_deferred()
		if q.contains("lambatest"): _lamba_test.call_deferred()
		if q.contains("hikayetest"): _hikaye_test.call_deferred()
		if q.contains("gemitest"): _gemi_test.call_deferred()
		if q.contains("sistemtest"): _sistem_test.call_deferred()
		if q.contains("yoltest"): _yol_test.call_deferred(q)
		if q.contains("ada2test"): _ada2_test.call_deferred(q)
		if q.contains("anitest"): _ani_test.call_deferred(q)
		if q.contains("haritatest"): _harita_test.call_deferred(q)
		if q.contains("reistest"): _reis_test.call_deferred(q)
		if q.contains("yaytest"): _yay_test.call_deferred(q)
		if q.contains("s2btest"): _s2b_test.call_deferred(q)
		if q.contains("ozeltest"): _ozel_test.call_deferred(q)
		if q.contains("derstest"): _ders_test.call_deferred(q)
		if q.contains("imzatest"): _imza_test.call_deferred(q)
		if q.contains("ystest"): _ys_test.call_deferred(q)
		if q.contains("tutumtest"): _tutum_test.call_deferred(q)
		if q.contains("almtest"): _alm_test.call_deferred(q)
		if q.contains("bsrtest"): _bsr_test.call_deferred(q)
		if q.contains("kdeftest"): _kdef_test.call_deferred(q)
		if q.contains("gizlitest"): _gizli_test.call_deferred(q)
		if q.contains("arenatest"): _arena_test.call_deferred(q)
		if q.contains("hiletest"): _hile_test.call_deferred(q)
		if q.contains("ayartest"): _ayar_test.call_deferred(q)
		if q.contains("isttest"): _ist_test.call_deferred(q)
		if q.contains("kupatest"): _kupa_test.call_deferred(q)
		if q.contains("isrtest"): _isr_test.call_deferred(q)
		if q.contains("sontest"): _son_test.call_deferred(q)
		if q.contains("dersdon"): _dersdon_test.call_deferred(q)
		if q.contains("dztest"):
			el_yapimi.bilinen["Gemi"] = true
			for m in ["Ay otu", "Işık mantarı"]: env.gorulen[m] = true
			for id in ["E1", "E2", "E3", "E4", "E5"]: gorev.bitenler.append(id)
			oyuncu.dokunulmaz = 9999.0
			for n in kisiler:
				if n.K.k == "denizci": oyuncu.position = n.position + Vector2(-14, 4)
			_dz_test.call_deferred()
		if q.contains("baliktest") or q.contains("tuzaktest") or q.contains("gecetest"): _balik_test.call_deferred(q)
		if q.contains("gecittest"):
			oyuncu.position = Vector2(gecit.x0 * T - 20, gecit.cy)
			env.ekle("Kaya patlatıcı", 2); env.ekle("Çelik kazma"); oyuncu.dokunulmaz = 9999.0
			gorev._baslat.call_deferred(gorev.QI["E3"], "npc", true)
		if q.contains("yapitest"):
			env.ekle("Kulübe"); env.ekle("Hasır yatak"); env.vio_ekle(3000); env.ekle("Atölye"); env.ekle("Dal", 20); env.ekle("Taş", 20)
		if q.contains("kusan"):
			for n2 in ["Kemik zırh", "Kürk başlık", "Taş kılıç", "Diş kolye"]: env.ekle(n2)
			while env.sv < 8: env.xp_ekle(300)
		if q.contains("git_"):
			var m2 := RegEx.create_from_string("git_([a-z_]+)").search(q)
			for n in kisiler:
				if m2 != null and n.K.k == m2.get_string(1): oyuncu.position = n.position + Vector2(0, 22)
			if q.contains("tz0"): ogr.gec()
		if q.contains("orman"):
			oyuncu.position = Vector2(5400, 1720)
			yetenekler["S1"] = true; yetenekler["P0"] = true
			while env.sv < 10: env.xp_ekle(400)
			_orman_test(q)
		if q.contains("ogr"):
			oyuncu.position = Vector2(toplama_veri.kisiler[0].x + 20, toplama_veri.kisiler[0].y + 6)
			ogr.basla()
			var rx := RegEx.create_from_string("ogr(\\d+)")
			var m := rx.search(q)
			if m != null:
				ogr.tz = int(m.get_string(1))
				var yer := {3: "witch", 4: "witch", 7: "witch", 9: "market", 10: "market", 11: "alp", 12: "alp", 13: "smith"}
				if yer.has(ogr.tz):
					oyuncu.position = ogr._kisi(yer[ogr.tz]).position + Vector2(0, 20)
				if ogr.tz >= 9: env.ekle("Keskin taş")
				if q.contains("k3"): ogr.ftut = 3
				ogr.ciz()
		if q.contains("boru"):
			var al = alp_dugum()
			oyuncu.position = al.position + Vector2(0, 40)
			ders.oto = q.contains("oto")
			if q.contains("boru2"): yetenekler["S1"] = true
			if q.contains("tum"):
				for id in yetenek.L: yetenekler[id] = true
				oyuncu.yetenek_uygula()
			if q.contains("agac"):
				env.vio_ekle(5000)
				while env.sv < 9: env.xp_ekle(400)
			if q.contains("boru3"):
				yetenekler["S1"] = true; yetenekler["P0"] = true
			else: ders.basla("parry" if q.contains("boru2") else "dodge")
		if q.contains("e1"):
			env.ekle("Dal", 6)
			env.ekle("Kuru ot", 2)
		if q.contains("ders"):
			gorev.ders_goster("chop", 0)
		if q.contains("magara"):
			oyuncu.position = Vector2(magara.M.kapi.x, float(magara.M.kapi.y) + 30.0)
			env.ekle("Kaba meşale", 2)
			while env.sv < 5:
				env.xp_ekle(200)
			mesale.degistir()
		if q.contains("kayatest"):
			env.ekle("Kaba meşale", 2)
			env.ekle("Yankı mantarı", 4)
			env.ekle("Taş kılıç")
			while env.sv < 10:
				env.xp_ekle(400)
			mesale.degistir()
			magara._gir()
			oyuncu.position = magara.kaya.position + Vector2(18, 10)
		if q.contains("mag_c1") or q.contains("mag_c2"):
			env.ekle("Kaba meşale", 3)
			env.ekle("Parıltı yosunu", 4); env.ekle("Kök reçinesi", 3)
			while env.sv < 20: env.xp_ekle(800)
			mesale.degistir()
			magara.cur = magara.MAGS[1 if q.contains("mag_c1") else 2]
			magara._gir()
			if q.contains("dip"): oyuncu.position = magara.kaya.position + Vector2(18, 10)
		if q.contains("magdogum"):
			env.ekle("Kaba meşale", 2)
			mesale.degistir()
			magara._gir()
		if q.contains("gece"):
			zaman.dk = 1270.0
			zaman.gun = 2
			zaman.mesale_verildi = true
			if q.contains("gece2"): oyuncu.position = Vector2(magara.M.kapi.x, float(magara.M.kapi.y) + 60.0)
			env.ekle("Dal", 5)
			env.vio_ekle(50)
		if q.contains("pazar"):
			var nz: Dictionary = toplama_veri.kisiler[4]
			oyuncu.position = Vector2(nz.x + 20, nz.y + 8)
			for e in [["Dal", 12], ["Taş", 9], ["Böğürtlen", 4], ["Keskin taş", 3], ["Lif", 5]]:
				env.ekle(e[0], e[1])
		if q.contains("ors"):
			oyuncu.position = Vector2(toplama_veri.istasyon.ors.x - 14, toplama_veri.istasyon.ors.y + 4)
			for e in [["Taş", 6], ["Sopa", 2], ["İp", 4], ["Dal", 2], ["Keskin taş", 4]]:
				env.ekle(e[0], e[1])
			env.vio_ekle(50)
			el_yapimi.bilinen["Mızrak"] = true
		if q.contains("kazan"):
			oyuncu.position = Vector2(toplama_veri.istasyon.kazan.x - 26, toplama_veri.istasyon.kazan.y + 6)
			for e in [["Taş", 6], ["Sopa", 2], ["İp", 4], ["Dal", 2], ["Keskin taş", 4]]:
				env.ekle(e[0], e[1])
			env.vio_ekle(50)
	get_viewport().size_changed.connect(_yakinlik)
	_yakinlik()
	gorunus_uygula(Karakter.gorunus(Karakter.varsayilan("e")))
	sevgili = Karakter.gorunus(Karakter.varsayilan("k"))
	uyanis = preload("res://scripts/uyanis.gd").new()
	hud.add_child(uyanis)
	uyanis.kur(self)
	cine = preload("res://scripts/cine.gd").new()
	hud.add_child(cine)
	cine.kur(self)
	kayit = preload("res://scripts/kayit.gd").new()
	hud.add_child(kayit)
	kayit.kur(self)
	var test := OS.has_feature("web") and _sorgu().length() > 1
	var yeni := false
	if bool(Kayit.bekleyen.get("arena", false)) or (test and _sorgu().contains("arenada")):
		Kayit.bekleyen = {}
		Kayit.dogrudan = false
		arena = preload("res://scripts/arena.gd").new()
		add_child(arena)
		arena.kur(self)
		kayit.ana_gizle()
		arena.gir.call_deferred()
		return
	if not Kayit.bekleyen.is_empty():
		yeni = bool(Kayit.bekleyen.get("yeni", false))
		var varis := str(Kayit.bekleyen.get("varis", ""))
		durum_yukle(Kayit.bekleyen)
		Kayit.bekleyen = {}
		if Kayit.devam:
			Kayit.devam = false
			gizli.devam_satiri()
		if varis != "": _varis.call_deferred(varis)
	if Kayit.dogrudan or test:
		Kayit.dogrudan = false
		kayit.ana_gizle()
		if yeni or (test and _sorgu().contains("giris")):
			cine.oyna(zorluk == "zor", func(): uyanis.basla())
	else:
		kayit.ana_goster()

## öbür adadan gelince nereye inilir (web applyState: land → iniş yeri, portal → Barbaros'un portalı, Kemal → Kemal'in portalı)
func _varis(how: String) -> void:
	if how == "land": oyuncu.position = Vector2(harita.spawn.x, harita.spawn.y)
	else:
		var p = portal.yer(how)
		if p != null: oyuncu.position = p + Vector2(0, 14)
	if ada == 2: env.mesaj("ACT 2 · %s" % yerler2.bname[maxi(0, bio_at(oyuncu.position))])
	else: env.mesaj("Portal · Yıldızsız Ada")

func _json(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())

## web: S = max(2, round(min(ekran) / 260)); dünya pikseli başına ekran pikseli
func _yakinlik() -> void:
	var v := get_viewport().get_visible_rect().size
	var s := maxf(2.0, roundf(minf(v.x, v.y) / 260.0))
	var k := get_window().content_scale_factor
	s = roundf(s * k) / k     # bir dünya pikseli her zaman tam sayıda ekran pikseli
	kamera.zoom = Vector2(s, s)
	Tema.dunya.oversampling = s * k

# ------------------------------------------------------------------ zemin
## web v425karo: Çayır çimi, orman zemini, kum ve suların karoları ComfyUI'de çizilmiş 128 px dikişsiz dokulardan gelir;
## bir karo dokunun dünyadaki yerine düşen parçasını alır (x mod 8, y mod 8), yan yana karolar kesintisiz birleşir.
## Dokusu olmayan türler (öbür biyomlar) web'in eski karo setinden (tvar) çizilir. Çizim: zemin.gd (belge Godot › Grafik-6).
func _zemin() -> void:
	zemin = preload("res://scripts/zemin.gd").new()
	zemin.z_index = -10
	add_child(zemin)
	zemin.kur(self)
	var su := preload("res://scripts/su.gd").new()
	su.oyun = self
	su.z_index = -9
	add_child(su)

## Bataklık'ın çamur karosu (web MUD: karo seti 12)
func camur_mu(p: Vector2) -> bool:
	if magara != null and magara.icinde: return false
	var x := int(floor(p.x / T)) - bx0
	var y := int(floor(p.y / T)) - by0
	if x < 0 or y < 0 or x >= bw or y >= bh: return false
	return (int(tvar[y * bw + x]) >> 3) == 12

## giyilen bir eşya çamurda yavaşlatmıyor mu (web mudProof)
func camur_gecmez() -> bool:
	for y in kusam:
		var n = kusam[y]
		if n != null and kusanma.esya.has(n) and int(kusanma.esya[n].mud) == 1: return true
	return false

func bio_at(p: Vector2) -> int:
	var x := int(p.x / T) - bx0
	var y := int(p.y / T) - by0
	if x < 0 or y < 0 or x >= bw or y >= bh or bio_arr.is_empty():
		return -1
	return int(bio_arr[y * bw + x])

func tile_at(p: Vector2) -> int:
	if magara != null and magara.icinde:
		return 1
	var x := int(floor(p.x / T)) - bx0
	var y := int(floor(p.y / T)) - by0
	if x < 0 or y < 0 or x >= bw or y >= bh:
		return 4
	return tiles[y * bw + x]

static func su_mu(t: int) -> bool:
	return t >= 3

## web blocked(): kutunun dört köşesinden biri sudaysa ya da bir ağaç gövdesine değiyorsa geçilmez
func arena_mi() -> bool:
	return arena != null

func engel(p: Vector2, half: float = 5.0, canli := false) -> bool:
	if arena != null and arena.engel(p): return true
	if magara != null:
		if magara.icinde:
			return magara.engel(p, half)
		if magara.kapi_engel(p):
			return true
	if ciftlik != null and ciftlik.engel(p, half):
		return true
	if poyraz != null and poyraz.engel(p):
		return true
	for d in [Vector2(-half, -half), Vector2(half, -half), Vector2(-half, half), Vector2(half, half)]:
		if su_mu(tile_at(p + d)) and not (kopru != null and kopru.ustunde(p + d)) and not (gizli != null and gizli.yolda(p + d)):
			return true
	if gecit != null and gecit.engel(p):
		return true
	for e in esya_engel:
		if absf(e[0].x - p.x) < half + e[1].x and absf(e[0].y - p.y) < half + e[1].y: return true
	if yapi != null and yapi.engel(p, half):
		return true
	if insa != null and insa.engel(p, half, canli):
		return true
	if kaya_at(p, half) != null:
		return true
	if doga != null and doga.engel(p, half):
		return true
	var cx := int(floor(p.x / 32.0))
	var cy := int(floor(p.y / 32.0))
	for gy in range(cy - 1, cy + 2):
		for gx in range(cx - 1, cx + 2):
			var L = agac_izgara.get(Vector2i(gx, gy))
			if L == null:
				continue
			for t in L:
				if absf(t.x - p.x) < half + 4.0 and absf(t.y + 2.0 - p.y) < half + 3.0:
					return true
	return false

# ------------------------------------------------------------------ yakındaki düğüm ve ağaçlar (belge Godot › Grafik-9)
## Adada 14.000'den çok düğüm var; ipucu, imleç ve ışıklar hepsini taramaz, 128 px'lik kovalardan yalnız çevreyi okur.
## Kova, liste büyüyüp küçülünce yeniden kurulur; dönen dizi adaydır, uzaklığı çağıran ölçer.
var _yk := [{}, {}]
var _yk_n := [-1, -1]
func _yakin_ara(no: int, hep: Array, p: Vector2, r: float) -> Array:
	var K: Dictionary = _yk[no]
	if _yk_n[no] != hep.size():
		_yk_n[no] = hep.size(); K.clear()
		for d in hep:
			if not is_instance_valid(d): continue
			var q := Vector2i((d.position / 128.0).floor())
			if not K.has(q): K[q] = []
			K[q].append(d)
	var a := Vector2i(((p - Vector2(r, r)) / 128.0).floor()); var b := Vector2i(((p + Vector2(r, r)) / 128.0).floor())
	var L: Array = []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for d in K.get(Vector2i(x, y), []):
				if is_instance_valid(d): L.append(d)
	return L
func dugum_yakin(p: Vector2, r: float) -> Array: return _yakin_ara(0, dugumler, p, r)
func agac_yakin(p: Vector2, r: float) -> Array: return _yakin_ara(1, agaclar, p, r)

# ------------------------------------------------------------------ maden kayası duvardır (web v229; belge ACT 1 › Madenler)
## Kayanın çizimi kadar (2 kat çizilir: altta 32, ortada 24, üstte 14 px geniş; tabandan 28 px yukarı) + yarım gövde payı engeldir.
## Izgara kaya listesi değişince yeniden kurulur; dolu mu diye sorulurken bakılır (yeniden çıkan kaya hemen engel olur).
var _kaya_iz := {}
var _kaya_n := -1
func kaya_at(p: Vector2, half: float = 5.0):
	if dugumler.size() != _kaya_n:
		_kaya_iz.clear(); _kaya_n = dugumler.size()
		for d in dugumler:
			if not bool(toplama_veri.nodes.get(d.ad, {}).get("mine", false)): continue
			var k := Vector2i(int(floor(d.position.x / 48.0)), int(floor(d.position.y / 48.0)))
			if not _kaya_iz.has(k): _kaya_iz[k] = []
			_kaya_iz[k].append(d)
	var gx := int(floor(p.x / 48.0)); var gy := int(floor(p.y / 48.0))
	for a in range(gx - 1, gx + 2):
		for b in range(gy - 1, gy + 2):
			for d in _kaya_iz.get(Vector2i(a, b), []):
				if not is_instance_valid(d) or not d.canli: continue
				var base: float = round(d.position.y) + 3.0
				var dy: float = (p.y - base) / 2.0
				var dx: float = absf(p.x - round(d.position.x))
				if dy > half / 2.0 or dy < -15.0: continue
				var hw := 8.0 if dy >= -9.0 else (6.0 if dy >= -12.0 else 3.5)
				if dx < hw * 2.0 + half: return d
	return null

## eski kayıtta kayanın içinde kalan kahraman hemen altına (olmazsa üstüne, yanına, en yakın boş yere) alınır
var _kaya_cik := 0.0
func _kaya_kurtar(dt: float) -> void:
	_kaya_cik -= dt
	if _kaya_cik > 0.0 or oyuncu == null or basta: return
	_kaya_cik = 0.25
	var P: Vector2 = oyuncu.position
	var d = kaya_at(P)
	if d == null:
		if doga == null or not doga.engel(P, 3.0): return      # eski kayıtta bir doğa süsünün içinde kalan kahraman
		d = {position = P}
	var base: float = round(d.position.y) + 3.0
	for c in [Vector2(P.x, base + 7.0), Vector2(P.x, base - 28.0 - 8.0), Vector2(d.position.x + (-1.0 if P.x < d.position.x else 1.0) * 23.0, P.y)]:
		if not engel(c): oyuncu.position = c; return
	for r in range(6, 97, 4):
		for k in 24:
			var a := k / 24.0 * TAU
			var c := P + Vector2(cos(a), sin(a)) * r
			if not engel(c): oyuncu.position = c; return

# ------------------------------------------------------------------ ağaçlar (ComfyUI resimleri, web v424dunya)
func _agaclar() -> void:
	var resim: Dictionary = dunya.agacResimleri
	for a in dunya.agaclar:
		var R: Dictionary = resim[a.key]
		var n := preload("res://scripts/agac.gd").new()
		n.position = Vector2(a.x, a.y)
		var y2 := str(R.file).replace("/agaclar/", "/agaclar2x/")
		if ResourceLoader.exists(y2):   # ayrıntılı resim: tabanı resmin alt satırından 2 piksel yukarıda
			var t2: Texture2D = load(y2)
			n.kur(t2, t2.get_height() - 3, a.seed if a.has("seed") else int(a.x * 7 + a.y), 2)
		else:
			n.kur(load(R.file), int(R.bot), a.seed if a.has("seed") else int(a.x * 7 + a.y))
		n.oyun = self
		n.tur = a.k
		nesneler.add_child(n)
		agaclar.append(n)
		var k := Vector2i(int(floor(a.x / 32.0)), int(floor(a.y / 32.0)))
		if not agac_izgara.has(k):
			agac_izgara[k] = []
		agac_izgara[k].append(Vector2(a.x, a.y))

# ------------------------------------------------------------------ yerdeki toplanabilirler (bu adımda yalnız görünür)
## öğretici yere malzeme koyar (web tzPlace: nodes.push)
func dugum_ekle(n: String, p: Vector2) -> void:
	var resim: Dictionary = dunya.dugumResimleri
	if not resim.has(n): return
	var R: Dictionary = resim[n]
	var k := float(R.get("k", 1))
	var s := preload("res://scripts/dugum.gd").new()
	s.ad = n
	s.texture = load(R.file)
	s.centered = false
	s.offset = Vector2(-float(R.ox), -float(R.oy))
	s.scale = Vector2(1.0 / k, 1.0 / k)
	s.position = p
	s.bas_kalan = 3 if (toplama_veri.nodes.has(n) and toplama_veri.nodes[n].bush) else 1
	s.kalan = s.bas_kalan
	dugumler.append(s)
	nesneler.add_child(s)
	if grafik != null: grafik.ot_ver(s)

func _dugumler() -> void:
	var resim: Dictionary = dunya.dugumResimleri
	for d in dunya.dugumler:
		if not resim.has(d.n):
			continue
		var R: Dictionary = resim[d.n]
		# v > 0.5: web draws these kinds in their second look (mirrored or the other picture), captured as "b"
		if float(d.v) > 0.5 and R.has("b"):
			R = R.b
		var k := float(resim[d.n].get("k", 1))
		var s := preload("res://scripts/dugum.gd").new()
		s.ad = d.n
		s.texture = load(R.file)
		s.centered = false
		s.offset = Vector2(-float(R.ox), -float(R.oy))
		# captured k times finer than the world: same size in the world, the web's detail on screen
		s.scale = Vector2(1.0 / k, 1.0 / k)
		s.position = Vector2(d.x, d.y)
		# maden kayası web'de birkaç kazmada tükenir (left); böğürtlen çalısı 3 kez toplanır
		s.bas_kalan = 3 if (d.mine or (toplama_veri.nodes.has(d.n) and toplama_veri.nodes[d.n].bush)) else 1
		s.kalan = s.bas_kalan
		dugumler.append(s)
		nesneler.add_child(s)

# ------------------------------------------------------------------ canlılar
func _evcil_test(q: String) -> void:
	kuzen.tanis["k_davut"] = true
	while env.sv < 3: env.xp_ekle(300)
	var dn = evcil.davut()
	if q.contains("kecitest"):
		oyuncu.position = dn.position + Vector2(0, 20)
		gorev._baslat(gorev.QI["CB1"], "k_davut", true)
		konusma.visible = false
		for k in 8:
			await get_tree().create_timer(1.5).timeout
			oyuncu.position = evcil.keci.n.position + Vector2(4, 0)
			print("KECI ", k, " ", evcil.keci.durum, " cnt=", evcil.keci.cnt, " p=", evcil.keci.n.position)
		oyuncu.position = dn.position + Vector2(60, 0)
		for k in 6:
			await get_tree().create_timer(1.0).timeout
			print("KECI2 ", evcil.keci.durum, " d=", evcil.keci.n.position.distance_to(dn.position), " satir=", gorev.satir(["sq", "husnu"]))
		return
	if q.contains("evcilkurt"):
		gorev.bitenler.append_array(["CB1", "CB2", "CB3"])
		gorev.biyomlar[1] = true
		var dk: Vector2 = Vector2(evcil.V["in"].kurt.x, evcil.V["in"].kurt.y)
		oyuncu.position = dk + Vector2(0, 70)
		var c1: Vector2i = insa.karo(oyuncu.position)
		var ag1 := {n = "Ağıl", tx = c1.x + 4, ty = c1.y + 2, rot = 0, yatak = null}
		yapi.kurulu.append(ag1)
		yapi._kur_dugum(ag1)
		env.ekle("Tavşan eti", 10)
		gorev._baslat(gorev.QI["CB4"], "k_davut", true)
		konusma.visible = false
		zaman.dk = 600.0
		for k in 4:
			await get_tree().create_timer(1.5).timeout
			var u = evcil.PUP.get("kurt", null)
			if u == null:
				print("KURT pup yok")
				continue
			oyuncu.position = u.n.position + Vector2(20, 0)
			print("KURT ipucu=", evcil.ipucu(), " f=", evcil.f())
			oyuncu.position = u.n.position + Vector2(140, 0)
			await get_tree().create_timer(4.0).timeout
			print("KURT tr=", evcil.PT.tr)
			zaman.dk += 70.0
		await get_tree().create_timer(1.5).timeout
		evcil._ad_bitti()
		print("KURT pets=", evcil.PT.pets.size(), " grow=", evcil.PT.pets[0].grow if not evcil.PT.pets.is_empty() else 0.0)
		_canli_koy("Kurt", 5.0, 2.0)
		for c in nesneler.get_children():
			if c.get("tur") == "Kurt": c.mad = true
		if not evcil.PT.pets.is_empty(): evcil.PT.pets[0].grow = 0.0
		await get_tree().create_timer(6.0).timeout
		print("KURT sonra hp=", evcil.PT.pets[0].hp if not evcil.PT.pets.is_empty() else -1.0, " dead=", evcil.PT.dead)
		return
	oyuncu.position = dn.position + Vector2(0, 60)
	gorev.bitenler.append_array(["CB1", "CB2"])
	evcil.keci.durum = "davut"
	var c0: Vector2i = insa.karo(oyuncu.position)
	var ag := {n = "Ağıl", tx = c0.x + 3, ty = c0.y - 1, rot = 0, yatak = null}
	yapi.kurulu.append(ag)
	yapi._kur_dugum(ag)
	env.ekle("Elma", 10)
	gorev._baslat(gorev.QI["CB3"], "k_davut", true)
	konusma.visible = false
	_canli_koy("Yaban atı", 4.0, 2.0)
	var at = null
	for c in nesneler.get_children():
		if c.get("tur") == "Yaban atı": at = c
	for k in 4:
		await get_tree().create_timer(1.0).timeout
		oyuncu.position = at.position + Vector2(30, 0)
		print("AT ipucu=", evcil.ipucu(), " f=", evcil.f(), " FD=", evcil.FD.size())
		oyuncu.position = at.position + Vector2(170, 0)
		await get_tree().create_timer(4.0).timeout
		if not evcil.FD.is_empty(): print("AT FD0 ", evcil.FD[0].p, " a=", evcil.FD[0].a, " at=", at.position if is_instance_valid(at) else Vector2.ZERO, " ok=", evcil.evcillesir("at"), " meta=", at.has_meta("yem") if is_instance_valid(at) else false, " flash=", at.flash if is_instance_valid(at) else 0.0)
		print("AT tr=", evcil.PT.tr, " FD=", evcil.FD.size(), " d=", at.position.distance_to(oyuncu.position) if is_instance_valid(at) else -1.0)
		zaman.dk += 70.0
	await get_tree().create_timer(1.5).timeout
	evcil._ad_bitti()
	print("AT pets=", evcil.PT.pets.size(), " ever=", evcil.PT.ever, " satir=", gorev.satir(["tame", "at"]))
	await get_tree().create_timer(1.0).timeout
	evcil.bin()
	print("AT binilen=", evcil.binilen != null, " hiz=", evcil.hiz())

## arayüz galerisi: her 3 sn'de bir pencere açar (test betiği aynı aralıkla ekran görüntüsü alır)
func _ui_galeri() -> void:
	await get_tree().create_timer(5.0).timeout
	var adim := [
		func(): kayit.ana_goster(),
		func(): kayit.ana_gizle(); env.canta.ac(),
		func(): env.canta.visible = false; ayarlar.ac(),
		func(): ayarlar.visible = false; el_yapimi._ac("el"),
		func(): el_yapimi.pencere.visible = false; konusma.ac("Yaşlı Kemal", null, "Hoş geldin evlat. Bu ada seni bekliyordu.", [{t = "Tamam", pri = true, kapat = true}, {t = "Ne demek istiyorsun?"}]),
		func(): konusma.visible = false; yetenek.ac(),
		func(): yetenek.visible = false; pazar.ac("al", "Pazarcı Nazlı"),
		func(): pazar.pencere.visible = false; karakter.ac(),
		func(): karakter.visible = false; kayit.ic_ac(),
	]
	for i in adim.size():
		adim[i].call()
		print("UIGAL ", i)
		await get_tree().create_timer(3.0).timeout

func _agac2x_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var hedef := "Elma"
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("armut"): hedef = "Armut"
	var bd := 1e12; var bp := oyuncu.position
	for a in agaclar:
		if a.tur == hedef:
			var q: float = a.position.distance_squared_to(oyuncu.position)
			if q < bd: bd = q; bp = a.position
	oyuncu.position = bp + Vector2(20, 14)
	zaman.dk = 720.0
	print("AGAC2X ", hedef, " ", bp)

func _kalan_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var ok := 0
	for c in iz.V:
		var p := Vector2(c.x, c.y)
		var bos := false
		for d in [Vector2(0, 10), Vector2(10, 0), Vector2(-10, 0), Vector2(0, -10)]:
			if not engel(p + d): bos = true
		if bos: ok += 1
		else: print("KALAN iz ulaşılmaz ", c.id, " ", p, " t=", tile_at(p))
	print("KALAN iz ", iz.V.size(), " ulaşılır ", ok)
	for c in iz.V:
		iz.bulunan[c.id] = true
	print("KALAN iz sayi ", iz.sayi())
	# fidan: dik, günleri ilerlet
	print("KALAN fidan yerleri ", ciftlik.sap.size(), " büyüyen ", ciftlik.fidan_buyudu())
	# deniz
	print("KALAN deniz ph ", poyraz.ph, " bolgeler ", poyraz.ZONES.size(), " ilk ", poyraz.ZONES[0] if poyraz.ZONES.size() > 0 else null)

## Godot akış denemesi: ana ve yan kişilerin görev zincirini sırayla verir, koşulları oyunun kendi yoluyla (seviye, tanışma,
## biyom, eşya) sağlar, görevi bitirir; ilerleyemeyen görevi ve sebebini yazar. Sonunda bitmeyen her görev listelenir.
func _akis_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var G = gorev
	var zorla := {}      # zorla sağlanan dünya koşulları: tür → sayı
	var adim := 0
	var adim0 := 0
	var takildi := {}
	for tur in 600:
		var secilen = null
		for q in G.PRI:
			if G.bitti(q.id) or q.has("filler") or G.sonraki(q.g) != q: continue
			if takildi.has(q.id): continue
			secilen = q; break
		if secilen == null:
			if takildi.is_empty() or adim == adim0: break
			adim0 = adim; takildi = {}      # başka birinin görevini bekleyenler: ilerleme oldukça yeniden bakılır
			continue
		var q: Dictionary = secilen
		# koşulları sağla
		for r in q.r:
			if G.kosul(r): continue
			var k := str(r[0])
			match k:
				"lv":
					while env.sv < int(r[1]): env.xp_ekle(200)
				"met": kuzen.tanis[str(r[1])] = true
				"bio": G.biyomlar[int(r[1])] = true
				"has": env.ekle(str(r[1][0]))
				"tool":
					for n in env.G.tools:
						if env.G.tools[n].kind == r[1] and int(env.G.tools[n].tier) >= int(r[2]): env.ekle(n); break
				"forged":
					for n in env.G.tools:
						if env.G.tools[n].kind == r[1]: G.dovulen[n] = true; break
				"dull":
					for n in env.G.tools:
						if env.adet(n) > 0: env.dayan[n] = 1; break
				"ekin": ciftlik.st = "home"
				"nuri": poyraz.ph = maxi(poyraz.ph, 1)
				"sea":      # bölgenin seviyesi ve oltası; tekneyi G4 onarır
					var z: Dictionary = poyraz.ZONES[int(r[1]) - 1]
					while env.sv < int(z.lv): env.xp_ekle(200)
					if env.adet(str(z.rod)) == 0: env.ekle(str(z.rod))
					if konusma.visible: konusma._cik()
					basta = false
					await get_tree().create_timer(0.6).timeout
					basta = true
					if not G.kosul(r): print("AKIS deniz ph ", poyraz.ph, " kademe ", poyraz.kademe(), " sv ", env.sv, " G4 ", G.bitti("G4"))
				"q": pass      # başka bir görev: sırası gelince biter
				_: zorla[k] = int(zorla.get(k, 0)) + 1
		var kalan := []
		for r in q.r: if not G.kosul(r): kalan.append(r)
		if not kalan.is_empty():
			print("AKIS takıldı ", q.id, " koşul ", kalan); takildi[q.id] = true; continue
		if not G.destekli(q):
			print("AKIS takıldı ", q.id, " desteklenmeyen ", q.p); takildi[q.id] = true; continue
		for pp in q.p:
			if pp[0] == "b" and not G.gordu_mu(pp[1]): env.gorulen[G.grup(pp[1])[0]] = true
		var tg: Array = G.tarif_gerek(q)
		for r in tg:
			for n in (r if r is Array else [r]): G.ey.bilinen[str(n)] = true
		if not G.acik(q):
			print("AKIS takıldı ", q.id, " açılmıyor (tarif ", G.tarif_gerek(q), ")"); takildi[q.id] = true; continue
		G._baslat(q, q.g, true)
		konusma.visible = false
		# işleri yap
		for pp in q.p:
			var t := str(pp[0])
			match t:
				"b", "h": env.ekle(G.grup(pp[1])[0], int(pp[2]))
				"any": env.ekle(str(pp[1][0]))
				"k": G.kills[pp[1]] = int(G.kills.get(pp[1], 0)) + int(pp[2])
				"c":
					var kk := str(pp[1])
					G.qc_ekle(kk + "Sazan" if kk == "fish:" else (kk + "Tavşan eti" if kk == "trap:" else kk), int(pp[2]))
				"learn":
					var i := 0
					for n in el_yapimi.R: if i < int(pp[1]): G.ey.bilinen[n] = true; i += 1
				"kn": G.ey.bilinen[str(pp[1])] = true
				"lv":
					while env.sv < int(pp[1]): env.xp_ekle(200)
				"reach": G.biyomlar[int(pp[1])] = true
				"sleep": yapi.barinak_uyudu = true
				"campup": G.qc_ekle("campset")
				"rock": gecit.acik = true
				"ship": kuzen.tanis["gemi"] = true
				"gun": zaman.gun += 1
				"is": isler.hizli()
				"wear":
					if str(pp[1]) == "*silah": env.ekle("Taş kılıç")
					else: env.ekle(str(pp[1])); kusam["govde"] = str(pp[1])
				"sq":
					if str(pp[1]) == "husnu": evcil.keci.durum = "davut"
					else: yan.done[str(pp[1])] = true
				"bridge": kopru.ana().fixed = true
				"place", "house", "bed":
					var nn := str(pp[1]) if t == "place" else "Taş ev"
					oyuncu.position = Vector2(5400, 1720)
					if insa.V.parca.has(nn):      # çit, duvar, yol: yapı kipinin parçaları
						env.ekle(nn)
						var c0: Vector2i = insa.karo(oyuncu.position)
						for i in 100:
							if insa.var_mi(nn): break
							insa.koy(c0 + Vector2i(i % 10 - 5, i / 10 - 5), nn, true)
					else: yapi.kurulu.append({n = nn, tx = int(oyuncu.position.x / T) + 2 + 5 * (yapi.kurulu.size() % 8), ty = int(oyuncu.position.y / T) + 4, rot = 0, yatak = ("Hasır yatak" if t == "bed" else null)})
				"tame": evcil.PT.ever[str(pp[1])] = true
				"fidan":      # Ekin'in adasında dikilir, üç gün beklenir
					if env.adet("Elma fidanı") == 0: env.ekle("Elma fidanı")
					oyuncu.position = ciftlik.fidan_yeri(0)
					if not ciftlik.etkiles(): print("AKIS fidan dikilemedi")
					zaman.gun += 3
					if konusma.visible: konusma._cik()
					basta = false
					await get_tree().create_timer(0.6).timeout
					basta = true
					if ciftlik.fidan_buyudu() == 0: print("AKIS fidan büyümedi, duran ", zaman.durdu(), " uyanış ", uyanis.acik, " sahne ", sahne.acik, " cine ", cine.acik)
				"clues":      # izlerin yanına gidilip F ile okunur
					for c in iz.V:
						oyuncu.position = Vector2(c.x, c.y + 8)
						if not iz.f(): print("AKIS iz okunamadı ", c.id)
						konusma.visible = false
				_: zorla[t] = int(zorla.get(t, 0)) + 1
		if not G.tamam():
			var eks := []
			for pp in q.p: if not G.yapildi(pp): eks.append(pp)
			print("AKIS bitmedi ", q.id, " eksik ", eks)
			G.aktif = null; takildi[q.id] = true; continue
		G._bitir(true)
		konusma.visible = false
		adim += 1
		await get_tree().process_frame
	var kalan2 := []
	for q in G.Q:
		if not G.bitti(q.id) and not q.has("filler"): kalan2.append(q.id)
	print("AKIS biten ", adim, " / ", G.Q.size(), " · zorla ", zorla, " · bitmeyen ", kalan2.size())
	print("AKIS bitmeyenler ", kalan2)
	if DisplayServer.get_name() == "headless": get_tree().quit()

func _yayel_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var h := "Kadim odun yayı" if buyu.YAY.has("Kadim odun yayı") else "Basit yay"
	env.ekle(h); env.ekle("Mor kristal ok", 10)
	env.kemer[0] = h; env.el = 0; env.kemer_ciz()
	oyuncu.bakis = Vector2(1, 0)
	await get_tree().create_timer(2.0).timeout
	print("YAYEL ", env.elde(), " bilgi ", kademe_k.bilgi(h))
	kamera.zoom = Vector2(6, 6)

func _kabart_test() -> void:
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("duz"): grafik.kabart_kapali = true
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("yuk"): grafik.YUKSEK = float(str(JavaScriptBridge.eval("location.search")).split("yuk")[1].to_int())
	await get_tree().create_timer(5.0).timeout
	var a = agaclar[0]
	var bd := 1e12
	for x in agaclar:
		var q: float = x.position.distance_squared_to(oyuncu.position)
		if q < bd: bd = q; a = x
	oyuncu.position = a.position + Vector2(-22, 2)
	zaman.dk = 60.0
	env.ekle("Meşale"); env.kemer[0] = "Meşale"; env.el = 0; env.kemer_ciz()
	await get_tree().create_timer(2.5).timeout
	print("KABART agac ", a.spr.texture is CanvasTexture, " kahraman ", oyuncu.spr.texture is CanvasTexture, " mesale yuk ", mesale.isik.height)
	kamera.zoom = Vector2(4, 4)

func _yansi_test() -> void:
	await get_tree().create_timer(5.0).timeout
	# kıyıya, suya bakan bir yer: altı tatlı su/deniz, kendisi kara
	var P0 := oyuncu.position
	var best := Vector2.ZERO; var bd := 1e12
	for i in range(0, tiles.size(), 3):
		var t := int(tiles[i])
		if t != 3: continue
		var p := Vector2((i % bw + bx0 + 0.5) * T, (i / bw + by0 + 0.5) * T)
		var u := p + Vector2(0, -T)
		if su_mu(tile_at(u)) or engel(u + Vector2(0, -6)): continue
		var q := p.distance_squared_to(P0)
		if q < bd: bd = q; best = u + Vector2(0, -2)
	oyuncu.position = best
	print("YANSI kiyi ", best)
	zaman.dk = 720.0
	await get_tree().create_timer(0.5).timeout
	kamera.zoom = Vector2(4, 4)

func _grafik_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var hb := 1
	for a in ["bio1", "bio2", "bio3", "bio4", "bio5"]:
		if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains(a): hb = int(a.substr(3))
	for i in range(0, bio_arr.size(), 97):
		if int(bio_arr[i]) == hb and not su_mu(int(tiles[i])):
			var p := Vector2((i % bw + bx0 + 0.5) * T, (i / bw + by0 + 0.5) * T)
			if not engel(p): oyuncu.position = p; break
	zaman.dk = 60.0 if (OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("gece")) else 720.0
	await get_tree().create_timer(5.0).timeout
	var ac := 0
	for l in grafik.isiklar: if l.enabled: ac += 1
	print("GRAFIK isik ", ac, " parcacik ", grafik.ortam.P.size() if grafik.ortam != null else -1, " tur ", grafik._ortam_tur())
	print("GRAFIK biyom ", bio_at(oyuncu.position), " renk ", grafik.renk, " ortam ", ortam.color, " agac mat ", agaclar[0].spr.material != null)

func _elde_test() -> void:
	await get_tree().create_timer(5.0).timeout
	env.ekle("Kara çelik kılıç")
	env.kemer[0] = "Kara çelik kılıç"; env.el = 0; env.kemer_ciz()
	oyuncu.bakis = Vector2(1, 0)
	await get_tree().create_timer(0.3).timeout
	print("ELDE ", oyuncu.elde_spr.visible, " ", oyuncu.elde_spr.texture != null)
	kamera.zoom = Vector2(6, 6)

func _kaya_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var d = null
	for x in dugumler:
		if x.canli and bool(toplama_veri.nodes.get(x.ad, {}).get("mine", false)) and not engel(x.position + Vector2(0, 30)) and not engel(x.position + Vector2(40, -4)): d = x; break
	if d == null:
		for x in dugumler:
			if x.canli and bool(toplama_veri.nodes.get(x.ad, {}).get("mine", false)): d = x; break
	var q2: Vector2 = d.position + Vector2(0, 16)
	print("KAYA bilesen arena=", arena != null and arena.engel(q2), " mag=", magara.kapi_engel(q2), " cift=", ciftlik.engel(q2, 5.0), " poy=", poyraz.engel(q2), " gecit=", gecit.engel(q2), " yapi=", yapi.engel(q2, 5.0), " insa=", insa.engel(q2, 5.0, false), " oyuncu_engel=", engel(oyuncu.position))
	for o2 in [Vector2(0, 0), Vector2(40, 0), Vector2(-40, 0), Vector2(0, -60)]:
		var pp: Vector2 = oyuncu.position + o2
		print("KAYA nokta ", o2, " engel=", engel(pp), " kaya=", kaya_at(pp) != null, " t=", tile_at(pp), " su=", su_mu(tile_at(pp)))
	print("KAYA ", d.ad, " ", d.position)
	var q3: Vector2 = d.position + Vector2(0, 14)
	var su := false
	for dd in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]: if su_mu(tile_at(q3 + dd)): su = true
	var agc := false
	for gy in range(int(floor(q3.y / 32.0)) - 1, int(floor(q3.y / 32.0)) + 2):
		for gx in range(int(floor(q3.x / 32.0)) - 1, int(floor(q3.x / 32.0)) + 2):
			for t in agac_izgara.get(Vector2i(gx, gy), []):
				if absf(t.x - q3.x) < 9.0 and absf(t.y + 2.0 - q3.y) < 8.0: agc = true
	print("KAYA neden engel=", engel(q3), " kaya=", kaya_at(q3), " icinde=", magara.icinde, " su=", su, " agac=", agc, " arena=", arena != null and arena.engel(q3), " mag=", magara.kapi_engel(q3), " cift=", ciftlik.engel(q3, 5.0), " poy=", poyraz.engel(q3), " gecit=", gecit.engel(q3), " yapi=", yapi.engel(q3, 5.0), " insa=", insa.engel(q3, 5.0, false))
	for o in [Vector2(0, 5), Vector2(0, 9), Vector2(0, -10), Vector2(0, -32), Vector2(20, -2), Vector2(26, -2), Vector2(0, 14)]:
		print("KAYA ", o, " engel=", engel(d.position + o), " kaya=", kaya_at(d.position + o) != null, " t=", tile_at(d.position + o))
	oyuncu.position = d.position + Vector2(0, -6)
	await get_tree().create_timer(0.6).timeout
	print("KAYA kurtarildi ", oyuncu.position - d.position, " engel=", engel(oyuncu.position))

func _yunus_test() -> void:
	await get_tree().create_timer(5.0).timeout
	oyuncu.position += Vector2(0, 80)
	await get_tree().create_timer(0.5).timeout
	for i in 20:
		yunus._sicra()
		if not yunus.L.is_empty(): break
		await get_tree().process_frame
	print("YUNUS ", yunus.L.size())
	await get_tree().create_timer(0.6).timeout
	Engine.time_scale = 0.02

func _ipucu_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var I = imlec
	print("IPUCU kisi ", I._ne(kisiler[0].position + Vector2(0, -12)))
	var nd := 0
	for d in dugumler:
		if d.canli and nd < 3:
			print("IPUCU dugum ", I._ne(d.position + Vector2(0, -4))); nd += 1
	print("IPUCU agac ", I._ne(agaclar[0].position + Vector2(0, -14)))
	var cs: Array = canlilari_ver()
	if cs.size() > 0: print("IPUCU canli ", I._ne(cs[0].position + Vector2(0, -6)))
	toplama.dusur("Dal", oyuncu.position + Vector2(30, 0))
	await get_tree().create_timer(1.0).timeout
	print("IPUCU yer ", I._ne(toplama.dusenler[-1].node.position))
	I.etkin = false
	I._ipucu(I._ne(kisiler[0].position + Vector2(0, -12)))

func _b5_test() -> void:
	await get_tree().create_timer(5.0).timeout
	var q: Dictionary = gorev.QI.get("B5", {}) if "QI" in gorev else {}
	if q.is_empty():
		for x in gorev.Q: if x.id == "B5": q = x
	print("B5 silah ", q.p[0][1].size(), " zirh ", q.p[1][1].size())
	for p in q.p: print("B5 ", gorev.satir(p))
	env.ekle("Çakmaktaşı topuz"); kusam["govde"] = "Kürk yelek"
	for p in q.p: print("B5 sonra ", gorev.ilerleme(p))

func _onay_test() -> void:
	await get_tree().create_timer(6.0).timeout
	var sonuc := []
	konusma.onay("[b]Kaya yığını[/b]\n2 kaya patlatıcı harcanacak. Kayalar patlatılsın mı?", func(): sonuc.append("evet"), "Patlat")
	await get_tree().create_timer(0.3).timeout
	konusma._cik()
	print("ONAY disari ", sonuc, " acik ", konusma.visible)
	konusma.onay("[b]Ana köprü[/b]\n10 odun harcanacak. Köprü onarılsın mı?", func(): sonuc.append("evet"), "Onar")
	await get_tree().create_timer(0.3).timeout
	var ev := InputEventKey.new(); ev.keycode = KEY_ENTER; ev.pressed = true
	konusma._unhandled_input(ev)
	print("ONAY enter ", sonuc, " acik ", konusma.visible)
	konusma.onay("[b]Barbaros'un enkazı[/b]\n8 kalas, 4 halat, 3 demir levha, 6 hasır ve 2 kristal ipek enkaza konacak. Gemi kurulsun mu?", func(): pass, "Kur")
	await get_tree().create_timer(0.2).timeout
	print("ONAY kat ", konusma.onay_kat.is_visible_in_tree(), " ", konusma.onay_kat.size, " ", konusma.onay_kat.global_position, " idx ", konusma.onay_kat.get_index(), " kmod ", konusma.onay_kat.color)

func _takla_test() -> void:
	await get_tree().create_timer(6.0).timeout
	yetenekler["S1"] = true
	oyuncu.st = 100.0
	var p0 := oyuncu.position
	oyuncu._atil(Vector2.RIGHT)
	await get_tree().create_timer(0.6).timeout
	print("TAKLA sag mesafe ", snappedf(oyuncu.position.distance_to(p0), 0.1), " cd ", snappedf(oyuncu.atilma_cd, 0.01))
	await get_tree().create_timer(0.5).timeout
	oyuncu.st = 100.0
	Engine.time_scale = 0.02
	oyuncu._atil(Vector2.LEFT)
	await get_tree().create_timer(0.005).timeout
	print("TAKLA kare ", oyuncu.takla_spr.frame, " flip ", oyuncu.takla_spr.flip_h)

var q_kademe_yavas := false
func _kademe_test() -> void:
	await get_tree().create_timer(6.0).timeout
	for n in ["Taş kılıç", "Kemik yay", "Granit savaş çekici", "Alevli Taş topuz", "Çelik kazma", "Işın kılıcı", "Mızrak", "Ametist kılıcı"]:
		print("KADEME ", n, " ", kademe_k.bilgi(n))
	env.ekle("Taş kılıç")
	env.ekle("Demir kılıç")
	await get_tree().create_timer(0.3).timeout
	print("KADEME sira ", duyuru.kuyruk, " cur ", duyuru.ks_cur, " best ", kademe_k.BEST)
	env.ekle("Güçlü odun yayı"); env.ekle("Çelik ok", 20)
	env._canta_tik("Güçlü odun yayı")
	for i in 3:
		buyu._yay("Güçlü odun yayı")
		await get_tree().create_timer(0.12).timeout
	env.ekle("Mor kristal kılıç")
	env._canta_tik("Mor kristal kılıç")
	await get_tree().create_timer(0.5).timeout
	kademe_k.patla(6, oyuncu.position + Vector2(30, -6))
	kademe_k.isabet("Kara çelik kılıç", oyuncu.position + Vector2(-30, -6), 40)
	print("KADEME elde ", env.elde(), " halka ", kademe_k.halkalar.size(), " kayit ", JSON.stringify(kademe_k.kayit()))
	env.ekle("Mor kristal ok", 40); buyu.ok_sec("Mor kristal ok")
	if q_kademe_yavas: Engine.time_scale = 0.03
	for i in 40:
		buyu.scd = 0.0
		buyu._yay("Kadim odun yayı" if buyu.YAY.has("Kadim odun yayı") else "Güçlü odun yayı")
		await get_tree().create_timer(0.15).timeout

func _derskart_test() -> void:
	await get_tree().create_timer(7.0).timeout
	ogr.basla()
	await get_tree().create_timer(0.5).timeout
	ogr.kart_kucult.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	print("DERS kucuk=", Ayarlar.ders_kucuk, " yazi=", ogr.kart_yazi.visible, " boy=", ogr.kart.size.y)
	yan.ac()

func _baltakilit_test() -> void:
	await get_tree().create_timer(6.0).timeout
	ogr.tz = 12; ogr.axe = 0
	el_yapimi.bilinen["Keskin taş"] = true
	for r in ["Taş balta", "Sopa", "İp"]: el_yapimi.bilinen[r] = true
	env.inv["Taş"] = 4
	el_yapimi._ac("el")
	await get_tree().create_timer(0.5).timeout
	var kapali := 0
	for b in el_yapimi.liste.get_children(): if b is Button and b.disabled: kapali += 1
	print("BALTA kilit=", el_yapimi.ders_k, " secili=", el_yapimi.secili, " kapali=", kapali, " acik=", el_yapimi.pencere.visible)
	env.inv["Taş"] = 0
	el_yapimi.ciz()
	await get_tree().create_timer(1.2).timeout
	print("BALTA eksikken acik=", el_yapimi.pencere.visible)
	env.inv["Taş"] = 4
	el_yapimi._ac("el")

func _duyuru_test() -> void:
	await get_tree().create_timer(6.0).timeout
	duyuru.duyur("Çakmaktaşı")
	duyuru.duyur("Taş balta", "Yeni tarif öğrendin")
	duyuru.gun(2)
	env.xp_ekle(5000)
	await get_tree().create_timer(1.0).timeout
	print("DUYURU gun ", duyuru.gun_k.visible, " sv ", duyuru.sv_k.visible, " ks ", duyuru.ks_k.visible, " sira ", duyuru.kuyruk.size())
	harita_k.ac()
	await get_tree().create_timer(0.5).timeout
	print("DUYURU harita acik: gun ", duyuru.gun_k.visible, " bekleyen gun ", duyuru.gun_bekle)
	harita_k.kapat()
	await get_tree().create_timer(4.2).timeout
	print("DUYURU durum gt ", duyuru.gun_t, " gb ", duyuru.gun_bekle, " st ", duyuru.sv_t, " sb ", duyuru.sv_bekle, " kt ", duyuru.ks_t, " q ", duyuru.kuyruk.size(), " durdu ", zaman.durdu(), " sessiz ", duyuru._sessiz())
	print("DUYURU sonra: gun ", duyuru.gun_k.visible, " sv ", duyuru.sv_k.visible, " ", duyuru.sv_n.text)
	await get_tree().create_timer(3.2).timeout
	print("DUYURU kart: ", duyuru.ks_k.visible, " ", duyuru.ks_ad.text, " / ", duyuru.ks_lab.text)

func _kusak_test() -> void:
	await get_tree().create_timer(3.0).timeout
	var mx := {3: 0, 4: 0, 5: 0}
	for i in ldepth.size():
		var b := int(bio_arr[i])
		if mx.has(b) and ldepth[i] < 65535: mx[b] = maxi(mx[b], ldepth[i])
	print("KUSAK derinlik max ", mx)
	for sv in [20, 30, 40]:
		env.sv = sv
		var ok := {}
		for i in range(0, bio_arr.size(), 7):
			var b := int(bio_arr[i])
			if b < 2: continue
			var p := Vector2((i % bw + bx0 + 0.5) * T, (i / bw + by0 + 0.5) * T)
			for k in ["Yaban öküzü", "Kartal", "Mağara ayısı", "Kül cini", "Kara ejder", "Kristal golem", "Timsah", "Zehirli kurbağa"]:
				if dogabilir(k, p): ok[k] = int(ok.get(k, 0)) + 1
		print("KUSAK sv ", sv, " ", ok)

func _kopru_test(camur: bool) -> void:
	var b: Dictionary = kopru.ana()
	oyuncu.position = Vector2(b.x0 * T - 14, b.cy)
	env.ekle("Odun", 12); env.ekle("Sert odun", 10)
	await get_tree().create_timer(1.0).timeout
	print("KOPRU f(gorevsiz)=", kopru.f(), " fixed=", b.fixed)
	gorev._baslat(gorev.QI["E2"], "npc", true)
	konusma.visible = false
	print("KOPRU satir=", gorev.satir(["bridge"]), " f=", kopru.f())
	await get_tree().create_timer(1.5).timeout
	kopru._onar(b)
	konusma.visible = false
	await get_tree().create_timer(5.0).timeout
	print("KOPRU fixed=", b.fixed, " odun=", kopru.odun(), " satir=", gorev.satir(["bridge"]))
	await get_tree().create_timer(4.0).timeout
	print("KOPRU x=", oyuncu.position.x, " bitis=", (b.x1 + 1) * T, " bio=", bio_at(oyuncu.position))
	if not camur: return
	for y in bh:
		for x in bw:
			if (int(tvar[y * bw + x]) >> 3) == 12 and absf(x * T - oyuncu.position.x) < 400 and absf(y * T - oyuncu.position.y) < 400:
				oyuncu.position = Vector2((bx0 + x) * T + 8, (by0 + y) * T + 8)
				print("KOPRU camur=", camur_mu(oyuncu.position), " carpan=", oyuncu._camur())
				return

func _yan_test(id: String) -> void:
	for i in 32: gorev.bitenler.append("X%d" % i)
	gorev.bitenler.append_array(["E2", "E3"])
	kopru.ana().fixed = true
	var q: Dictionary = yan.BY[id]
	zaman.dk = float(q.win[0]) + 20.0
	oyuncu.position = Vector2(q.x + 14, q.y + 6)
	while env.sv < 15: env.xp_ekle(800)
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	print("YAN gorunur=", yan.kisi_n[id].visible, " acik=", yan.acik_mi(q))
	yan._basla(q)
	konusma.visible = false
	for s in q.steps:
		await get_tree().create_timer(1.0).timeout
		konusma.visible = false
		var st = yan._adim()
		if st == null: break
		print("YAN adim=", st.t, " yazi=", yan.adim_yazi())
		if st.t == "collect" or st.t == "use":
			for k in st.ps:
				if st.t == "use": env.ekle(str(st.need))
				oyuncu.position = Vector2(q.pts[k].x, q.pts[k].y)
				await get_tree().create_timer(0.6).timeout
				while konusma.visible:
					konusma._cik()
					await get_tree().create_timer(0.2).timeout
			await get_tree().create_timer(0.8).timeout
			print("YAN toplandi got=", yan.A.got if yan.A != null else [])
		elif st.t == "bring":
			for it in st.items: env.ekle(str(it[0]), int(it[1]))
			oyuncu.position = Vector2(q.x + 10, q.y + 6)
			yan._konus(q)
		elif st.t == "back":
			oyuncu.position = Vector2(q.x + 10, q.y + 6)
			yan._konus(q)
		elif st.t == "go":
			oyuncu.position = Vector2(q.pts[st.p].x, q.pts[st.p].y)
		elif st.t == "chase":
			for k in 8:
				if yan.A == null or yan._adim() != st: break
				oyuncu.position = yan.A.keci + Vector2(4, 0)
				await get_tree().create_timer(1.6).timeout
				print("YAN kovala cnt=", yan.A.cnt if yan.A != null else -1)
		elif st.t == "escort":
			for k in 40:
				if yan.A == null or yan._adim() != st: break
				var hd: Vector2 = yan._hedef(st, q)
				oyuncu.position = oyuncu.position.move_toward(hd, 40.0)
				await get_tree().create_timer(0.5).timeout
			print("YAN eslik bitti? ", yan.A == null or yan._adim() != st)
		elif st.t == "kill":
			oyuncu.position = Vector2(q.pts[st.p].x, q.pts[st.p].y) + Vector2(0, 40)
			await get_tree().create_timer(1.0).timeout
			print("YAN canavar=", yan._canavarlar().size(), " yazi=", yan.adim_yazi())
			for c in yan._canavarlar(): c.vuruldu(99999, Vector2.RIGHT)
			await get_tree().create_timer(2.0).timeout
			print("YAN sonra yazi=", yan.adim_yazi())
		await get_tree().create_timer(1.0).timeout
		while konusma.visible:
			konusma._cik()
			await get_tree().create_timer(0.3).timeout
	print("YAN bitti=", yan.done.has(id), " vio=", env.vio)

func _ekin_test() -> void:
	oyuncu.dokunulmaz = 9999.0
	while env.sv < 3: env.xp_ekle(200)
	var ek = gorev.kisi("k_ekin")
	oyuncu.position = ek.position + Vector2(-14, 4)
	await get_tree().create_timer(1.0).timeout
	konus_ya_da_istasyon(); print("EKIN 1 ", konusma.yazi.text.substr(0, 50)); konusma._cik()
	gorev._baslat(gorev.QI["EK1"], "k_ekin", true); print("EKIN 2 aktif ", gorev.aktif.id if gorev.aktif != null else "-"); konusma._cik()
	await get_tree().create_timer(1.0).timeout
	var q: Dictionary = yan.BY.ekin1
	print("EKIN satir ", gorev.satir(gorev.aktif.p[0]))
	for k in ["s1", "s2", "s3"]:
		oyuncu.position = Vector2(q.pts[k].x, q.pts[k].y) + Vector2(0, 6)
		await get_tree().create_timer(1.5).timeout
		if konusma.visible: konusma._cik()
		await get_tree().create_timer(0.6).timeout
		print("EKIN ", k, " ", gorev.satir(gorev.aktif.p[0]))
	env.ekle("Elma")
	oyuncu.position = Vector2(q.pts.k.x, q.pts.k.y) + Vector2(0, 6)
	await get_tree().create_timer(1.5).timeout
	if konusma.visible: konusma._cik()
	await get_tree().create_timer(0.8).timeout
	if konusma.visible: konusma._cik()
	print("EKIN kirpi ", gorev.satir(gorev.aktif.p[0]), " elma ", env.adet("Elma"))
	oyuncu.position = ek.position + Vector2(-14, 4)
	await get_tree().create_timer(2.0).timeout
	print("EKIN donus ", gorev.bitti("EK1"), " ", konusma.yazi.text.substr(0, 40))
	konusma._cik()
	await get_tree().create_timer(0.5).timeout
	konus_ya_da_istasyon(); print("EKIN veda ", konusma.yazi.text.substr(0, 40)); konusma._cik()
	await get_tree().create_timer(0.5).timeout
	print("EKIN gitti ", kuzen.tanis.has("ekin_gitti"), " gorunur ", ek.visible)

func _ada_test(q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	el_yapimi.bilinen["Gemi"] = true
	for id in ["E1", "E2", "E3", "E4", "E5", "EK1", "L1", "L2", "L3", "L4"]: gorev.bitenler.append(id)
	ciftlik.st = "gone"
	var dz = gorev.kisi("denizci")
	oyuncu.position = dz.position + Vector2(-40, 10)
	await get_tree().create_timer(1.5).timeout
	for i in 6:
		print("ADA sahne ", ciftlik.st, " ", konusma.yazi.text.substr(0, 40))
		if konusma.visible: konusma._cik()
		await get_tree().create_timer(0.3).timeout
	oyuncu.position = ciftlik.kayik() + Vector2(4, -6)
	print("ADA kayik ", ciftlik.etkiles())
	await get_tree().create_timer(2.0).timeout
	print("ADA adada ", ciftlik.adada(oyuncu.position), " ", oyuncu.position, " ekin ", ciftlik.ekin_n.position, " gorunur ", ciftlik.ekin_n.visible)
	for n in ["Tırmık", "Sulama kabı", "Tırpan"]: env.ekle(n)
	env.ekle("Buğday tohumu", 2)
	env.kemer[0] = "Tırmık"; env.kemer[1] = "Sulama kabı"; env.kemer[2] = "Tırpan"; env.el = 0; env.kemer_ciz()
	oyuncu.position = ciftlik.tarh(0) + Vector2(0, 2)
	for adim in [0, 0, 1, 2]:
		env.el = adim; env.kemer_ciz()
		if adim == 2: ciftlik.plots[0].t = 999.0
		print("ADA tarla ", ciftlik.etkiles(), " ", ciftlik.is_.get("ad", "-"))
		await get_tree().create_timer(2.0).timeout
		print("ADA tarh ", ciftlik.plots[0], " bugday ", env.adet("Buğday"))
	print("ADA kuyu ", ciftlik.etkiles())
	if q.contains("gece"): zaman.dk = 1320.0
	oyuncu.position = ciftlik.P(0, 2)

func _deniz_test() -> void:
	oyuncu.dokunulmaz = 9999.0
	while env.sv < 3: env.xp_ekle(200)
	env.ekle("Olta")
	poyraz.gun_d = zaman.gun
	await get_tree().create_timer(1.5).timeout
	while konusma.visible:
		konusma._cik()
		await get_tree().create_timer(0.3).timeout
	print("DENIZ ph ", poyraz.ph, " D ", poyraz.gun_d)
	var pz = gorev.kisi("trader")
	oyuncu.position = pz.position + Vector2(0, 14)
	await get_tree().create_timer(0.5).timeout
	if konusma.visible: konusma._cik()
	konus_ya_da_istasyon(); print("DENIZ konus ", konusma.yazi.text.substr(0, 40)); konusma._cik()
	for id in ["G1", "G2", "G3", "G4"]: gorev.bitenler.append(id)
	await get_tree().create_timer(2.5).timeout
	print("DENIZ ph ", poyraz.ph, " ", konusma.yazi.text.substr(0, 30))
	if konusma.visible: konusma._cik()
	poyraz.harita_ac()
	await get_tree().create_timer(0.5).timeout
	poyraz._bolge_sec(poyraz.ZONES[0])
	print("DENIZ denizde ", poyraz.denizde, " paused ", get_tree().paused, " G5 acik ", gorev.acik(gorev.QI["G5"]))
	for i in 400:
		await get_tree().create_timer(0.1).timeout
		var f = poyraz.f
		if f == null: poyraz.bas()
		elif f.st == "bite" and f.t > 0.3: poyraz.bas()
		elif f.st == "reel" and f.pos > f.z0 + 0.02 and f.pos < f.z1 - 0.02: poyraz.bas()
		if poyraz.caught.size() >= 2 and i > 100: break
	print("DENIZ tutulan ", poyraz.caught, " log ", poyraz.log_)

func _kopek_test() -> void:
	oyuncu.dokunulmaz = 9999.0
	zaman.gun = 5
	await get_tree().create_timer(1.0).timeout
	print("KOPEK wiz ", gezgin.wiz.shown)
	oyuncu.position = gezgin.wiz_n.position + Vector2(-10, 4)
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	konus_ya_da_istasyon(); print("KOPEK 1 ", konusma.yazi.text.substr(0, 30))
	konusma._sec(konusma.liste[0]); print("KOPEK 2 ", konusma.yazi.text.substr(0, 30))
	konusma._sec(konusma.liste[0]); print("KOPEK 3 ", konusma.yazi.text.substr(0, 30))
	konusma._sec(konusma.liste[0])
	await get_tree().create_timer(1.0).timeout
	print("KOPEK kopek ", gezgin.kopekler.size(), " menu ", gezgin.acik(), " wiz ", gezgin.wiz.shown)
	gezgin._sec(gezgin.kopekler[0], "Dal")
	gezgin.kapat()
	await get_tree().create_timer(25.0).timeout
	var d = gezgin.kopekler[0]
	print("KOPEK durum ", d.st, " torba ", d.bag, " dal ", env.adet("Dal"), " wiz ", gezgin.wiz.shown)
	gezgin._cagir_kopek(d)
	await get_tree().create_timer(12.0).timeout
	print("KOPEK cagir ", d.st, " torba ", d.bag, " dal ", env.adet("Dal"))
	zaman.gun = 21
	await get_tree().create_timer(1.5).timeout
	print("KOPEK v2 ", gezgin.wiz.shown, " ", gezgin.wiz.v2)

func _lamba_test() -> void:
	oyuncu.dokunulmaz = 9999.0
	zaman.gun = 15; zaman.dk = 1100.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("LAMBA shown ", isikci.shown)
	oyuncu.position = isikci.n.position + Vector2(-12, 4)
	konus_ya_da_istasyon(); print("LAMBA 1 ", konusma.yazi.text.substr(0, 30)); konusma._sec(konusma.liste[0])
	print("LAMBA yan ", yan.act("isikci") != null, " ", yan.adim_yazi()); konusma._cik()
	env.ekle("Mor kıymık", 5); env.ekle("Gece sefası", 3); env.ekle("Tunç külçesi", 1)
	konus_ya_da_istasyon(); print("LAMBA 2 ", konusma.liste[0].t); konusma._sec(konusma.liste[0])
	print("LAMBA 3 ", konusma.yazi.text.substr(0, 20)); konusma._sec(konusma.liste[0])
	await get_tree().create_timer(1.5).timeout
	print("LAMBA son lamba ", isikci.lamba(), " gone ", isikci.gone, " yan bitti ", yan.done.has("isikci"), " isikta ", zaman.isikta(oyuncu.position))

func _hikaye_test() -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	for id in ["N2", "N3", "N5", "N6", "N8"]: gorev.bitenler.append(id)
	var m = gorev.kisi("market")
	oyuncu.position = m.position + Vector2(0, 20)
	konusma.ac("Pazarcı Nazlı", null, "deneme", [{t = "Sat"}, {t = "Hoşça kal", kapat = true}])
	var L := []
	for s in konusma.liste: L.append(s.t)
	print("HIKAYE secenek ", L)
	konusma._sec(konusma.liste[1])
	for i in 5:
		konusma._sec(konusma.liste[0])
		print("HIKAYE parca ", hikaye.duydu, " ", konusma.yazi.text.substr(0, 30))
	await get_tree().create_timer(0.5).timeout
	print("HIKAYE sahne ", hikaye.cur != null, " paused ", get_tree().paused)
	await get_tree().create_timer(1.0).timeout
	for i in 4: hikaye._ileri()
	print("HIKAYE bitti ", hikaye.gordu, " paused ", get_tree().paused)

## hikâye yolunu baştan sona oynar (belge: Oyun akışı › Hikâye modu): komut satırında "-- yoltest" ya da "yoltest=ADIM"
func _sorgu() -> String:
	if not Girdi.deneme(): return ""      # yayın sürümünde adres ve komut satırı denemeleri yok
	return str(JavaScriptBridge.eval("location.search")) if OS.has_feature("web") else " ".join(OS.get_cmdline_user_args())

func _sef_bak(q: String) -> void:
	env.sv = 10; oyuncu.kilit = false
	for k in ["P0", "K1", "S1"]: yetenekler[k] = true
	var s := RegEx.create_from_string("silah=([^&]+)").search(q)
	var ad := s.get_string(1).uri_decode() if s != null else "Çakmaktaşı kılıç"
	env.ekle(ad, 1); kusam["silah"] = ad
	mesale.yanma["Kaba meşale"] = 5000.0
	oyuncu.position = magara.kaya.position + Vector2(-34, 74)
	oyuncu.dokunulmaz = -1.0
	magara._boss_cagir()
	while q.contains("hamleler") and not canlilari_ver().any(func(x): return x.cvb):
		oyuncu.hp = oyuncu.hp_max
		await get_tree().process_frame
	for c in canlilari_ver():
		if not c.cvb: continue
		if q.contains("evre2"): c.hp = float(c.D.hp) * 0.5
		if q.contains("hamleler"):      # öbür beş boss'un üç hamlesi sırayla; her biri "SIRA n" yazıp başlar
			while sahne.acik: await get_tree().process_frame
			var y0: Vector2 = oyuncu.position
			var i := 0
			for h in c.sef.HAMLE[c.tur]:
				c.sef._birak(); c.sef.ara = 99.0; c.sef.bolge = []; atis.liste.clear()
				c.position = y0 + Vector2(64, -6); c.wind = 0.0; c.lunge = {}
				if q.contains("evre2"): c.sef.evre = 2
				c.sef.hamle_ad = h; c.sef.faz = h; c.sef.t = 0.0; c.sef.adim = 0; c.sef.vurdu = false
				c.sef.yon = (oyuncu.position - c.position).normalized()
				print("SIRA ", i); i += 1
				var t := 0.0
				while t < 3.2:
					oyuncu.hp = 1e6; c.atk = 9.0; t += get_process_delta_time()
					await get_tree().process_frame
				oyuncu.position = y0
			print("SIRA bitti")
			return
		if q.contains("faz=bitis"):
			while c.sef.faz != "": await get_tree().process_frame
			Engine.time_scale = 0.35
			c.hp = 1.0; c.vuruldu(18, Vector2.RIGHT)
			return
		for f in ["nefes", "yuksel", "yanki"]:      # tek hamleye bakmak için: faz=…, ağır çekimde, art arda
			if not q.contains("faz=" + f): continue
			oyuncu.dokunulmaz = 1e6
			while c.sef.faz != "": await get_tree().process_frame
			Engine.time_scale = 0.35
			while is_instance_valid(c):
				if c.sef.faz == "" and c.sersem <= 0.0:
					if f == "yuksel": c.sef._faz("yuksel")
					else:
						c.sef.sonra = "yanki" if f == "yanki" else ""
						c.sef._nefes(0.8)
				await get_tree().process_frame

func _dovus_bak(q: String, adlar: PackedStringArray) -> void:
	var sl := RegEx.create_from_string("silah=([^&]+)").search(q)
	if sl != null:
		var n := sl.get_string(1).uri_decode()
		env.ekle(n, 1); kusam["silah"] = n
	var L := []
	for i in adlar.size():
		var c = _canli_yeni(adlar[i], oyuncu.position + (Vector2(24, 0) if i == 0 else Vector2(-20 + 34 * i, -46)), 0)
		L.append(c)
	await get_tree().create_timer(0.5).timeout
	var yv := RegEx.create_from_string("yavas=(\\d+)").search(q)
	if yv != null: Engine.time_scale = 1.0 / float(yv.get_string(1))
	while is_instance_valid(L[0]) and L[0].olu < 0.0:
		oyuncu.st = oyuncu.st_max
		oyuncu.vur((L[0].position - oyuncu.position).normalized())
		print("VURUS hp %d savrulus %.2f" % [int(L[0].hp), oyuncu.savrulus])
		await get_tree().create_timer(0.75).timeout
	print("VURUS bitti")
	if DisplayServer.get_name() == "headless": get_tree().quit()

## vuruşlara ve hamlelere tek tek bakmak için: sira=silah:Taş kılıç,ritim:Taş kılıç,Kurt:ikili… her biri "SIRA n" yazıp başlar
func _sira_bak(L: PackedStringArray) -> void:
	for c in canlilari_ver(): c.queue_free()
	canlilar.merge(magara.CD)
	var y0: Vector2 = oyuncu.position + Vector2(150, -70)
	kuzen.tanis["ders_c2"] = true; kuzen.tanis["ders_c3"] = true
	for i in L.size():
		var a := L[i].split(":")
		oyuncu.position = y0; oyuncu.hp = oyuncu.hp_max; oyuncu.st = oyuncu.st_max; oyuncu.bakis = Vector2.RIGHT
		oyuncu.etkiler.clear()
		if a[0] == "silah" or a[0] == "ritim":
			env.ekle(a[1], 1); kusam["silah"] = a[1]
			env.kemer[0] = a[1]; env.el = 0 if a[1].contains("balta") or a[1].contains("kazma") else -1
		await get_tree().create_timer(0.8).timeout
		print("SIRA ", i)
		if a[0] == "silah":
			Engine.time_scale = 0.33
			for k in 3:
				oyuncu.atk_cd = 0.0
				oyuncu.vur(Vector2.RIGHT)
				await get_tree().create_timer(0.42).timeout
			Engine.time_scale = 1.0
		elif a[0] == "ritim":
			for k in 3:
				ozel.bas(Vector2.RIGHT); ozel.birak()
				var t := 0.0
				while t < 1.5 and ozel.parilti() < 0.1: t += get_process_delta_time(); await get_tree().process_frame
				await get_tree().create_timer(0.12).timeout
		else:
			var c = _canli_yeni(a[0], y0 + Vector2(62, 0), 0)
			if c == null: continue
			c.set_meta("hamle", a[1]); c.mad = true; c.st = "chase"; c.atk = 9.0
			c._imza_basla(oyuncu, y0 - c.position, 62.0)
			await get_tree().create_timer(2.4).timeout
			c.queue_free()
	print("SIRA bitti")

func _pencere_bak(L: PackedStringArray) -> void:
	for k in ["Odun", "Taş", "Lif", "Dal", "Çilek", "Demir cevheri", "Kürk yelek", "Kil lamba", "Balmumu", "Bal şerbeti", "Balık yağı", "Taş balta", "Demir kılıç"]: env.ekle(k, 3)
	env.vio_ekle(1250)
	if _sorgu().contains("agac"):
		for id in yetenek.L:
			if int(yetenek.L[id].d) < 5: yetenekler[id] = true
	var i := 0
	while i < L.size():
		_pencere_ac(L[i]); i += 1
		while not Input.is_key_pressed(KEY_HOME): await get_tree().process_frame
		while Input.is_key_pressed(KEY_HOME): await get_tree().process_frame

func _pencere_ac(k: String) -> void:
	for p in [el_yapimi, almanak, basarim, yetenek, karakter, yemek, ayarlar, harita_k, gezgin, yan, arena, kamp]:
		if p != null and p.has_method("kapat"): p.kapat()
	istasyon.pencere.visible = false; pazar.pencere.visible = false; sinan.visible = false; konusma.visible = false; env.canta.visible = false
	match k:
		"el", "kitap": el_yapimi._ac(k)
		"defter", "ani", "halk", "izler":
			for d in ["defter", "ani", "halk", "izler"]: el_yapimi.set(d, d == k)
			el_yapimi.kip = ""; el_yapimi._ac("kitap")
		"kazan", "smith", "durmus": istasyon.ac(k)
		"sat", "al": pazar.ac(k)
		"canta": env.canta.ac()
		"siparis", "ev": sinan.ac(k)
		"konusma": konusma.ac("Yaşlı Kemal", null, "Hoş geldin evlat. [b]Adada[/b] yapılacak çok iş var.", [{t = "Anladım", pri = true}, {t = "Sonra", kapat = true}])
		"onay": konusma.onay("Bu görevi bırakmak istiyor musun?", func(): pass)
		"kamp": kamp.ac(kamp.get("L")[0] if kamp.get("L") is Array and not kamp.get("L").is_empty() else {})
		_:
			var p = {almanak = almanak, basarim = basarim, yetenek = yetenek, karakter = karakter, yemek = yemek, ayarlar = ayarlar, harita = harita_k, gezgin = gezgin, yan = yan, arena = arena}.get(k)
			if p != null: p.ac()

func _yol_test(q: String) -> void:
	zorluk = "hikaye"
	ad_kahraman = "Test"; ad_sevgili = "Mavi"
	kayit.ana_gizle()
	var y = ogr
	y.basla()
	var m := RegEx.create_from_string("yoltest=(\\d+)").search(q)
	if m != null:
		y.adim = int(m.get_string(1))
		y._adima_gir()
		for a in ani._a1().slice(0, y._ani_sirasi()): ani.mems[a.n] = true
	if q.contains("yukle"):      # her adımda kaydedilmiş oyun açılınca hangi adımda, nerede başlıyor
		for i in y.S.size():
			ani.mems = {}
			y.adim = i
			for a in ani._a1().slice(0, y._ani_sirasi()): ani.mems[a.n] = true
			var d := {hikaye = str(y.S[i].ad)}
			oyuncu.kilit = false; y.sefer = -1.0; y.otur.visible = false; hud.visible = true
			y.yukle(d)
			await get_tree().create_timer(0.05).timeout
			var h: Vector2 = y.hedef()
			print("YUKLE %d %s saat %d hava %s hedef %s engel %s sandal %s hud %s" % [i, y.S[i].t, int(zaman.dk), hava.k, h, h != Vector2.INF and engel(h, 3.0), y.sandal.visible, hud.visible])
			y.adim = -1
		get_tree().quit()
		return
	if q.contains("elle"):       # o adımdan elle oynamak için
		if q.contains("ada2") and ada == 1:      # ikinci adaya bakmak için; sahne orada yeniden kurulup buraya döner
			seyahat(2, "land"); return
		if ada == 2: await get_tree().create_timer(1.0).timeout      # iniş yeri ve kayıtlı saat yerleşsin
		if q.contains("normal"): zorluk = "normal"; oyuncu.dokunulmaz = 9999.0; y.adim = y.S.size()
		if q.contains("tarifler"):      # el yapımı penceresine dolu bakmak için
			for r in el_yapimi.R: el_yapimi.bilinen[r] = true
			for k in ["Odun", "Taş", "Lif", "Sopa", "İp"]: env.ekle(k, 6)
		if q.contains("mesale") or q.contains("magara="): env.ekle("Kaba meşale", 1); mesale.ts = "Kaba meşale"; mesale.yaniyor = true; mesale.yanma["Kaba meşale"] = 50.0
		zaman.dk = y.saat
		var g: Vector2 = y.hedef()
		if g != Vector2.INF: oyuncu.position = y._bos(g + Vector2(-40, 20))
		var sm := RegEx.create_from_string("saat=(\\d+)").search(q)      # görüntüye başka bir saatte bakmak için
		if sm != null: zaman.dk = float(sm.get_string(1)); y.saat = zaman.dk
		var gm := RegEx.create_from_string("magara=(\\d)").search(q)
		if gm != null: magara.cur = magara.MAGS[int(gm.get_string(1))]; magara._yukle(magara.M.ad, "", magara._gir)
		if gm != null and q.contains("sef"):      # doğrudan boss dövüşü: sef, silah=ad, evre2 (canı yarıda başlar)
			while not magara.icinde: await get_tree().process_frame
			await _sef_bak(q)
		for ym in RegEx.create_from_string("yer=(\\d+),(\\d+)").search_all(q):      # birden çok yer verilirse 10 saniyede bir sıradakine geçer
			oyuncu.position = y._bos(Vector2(float(ym.get_string(1)), float(ym.get_string(2))))
			await get_tree().create_timer(4.0).timeout
		var dv := RegEx.create_from_string("dovus=([^&]+)").search(q)      # vuruşa bakmak için: canlı adları (virgülle), silah=ad, yavas=kat
		var sv2 := RegEx.create_from_string("sergi=([^&]+)").search(q)      # canlılara yan yana bakmak için: hepsi yerinde donuk durur
		if sv2 != null:
			var i := 0
			for k in sv2.get_string(1).uri_decode().split(","):
				var c = _canli_yeni(k, oyuncu.position + Vector2(-190 + (i % 7) * 62, -70 + (i / 7) * 62), 0)
				if c != null: c.set_process(false); c.set_physics_process(false)
				i += 1
		var srv := RegEx.create_from_string("sira=([^&]+)").search(q)
		if srv != null: await _sira_bak(srv.get_string(1).uri_decode().split(","))
		if dv != null: await _dovus_bak(q, dv.get_string(1).uri_decode().split(","))
		var pn := RegEx.create_from_string("pencere=([^&]+)").search(q)      # pencerelere bakmak için: Home tuşu sıradakini açar
		if pn != null: await _pencere_bak(pn.get_string(1).uri_decode().split(","))
		return
	var son := -1
	var bekle := 0.0
	var anilar := []
	Engine.time_scale = 6.0
	var dm := RegEx.create_from_string("dur=(\\d+)").search(q)      # yolu parça parça denemek için
	while y.acik() and (dm == null or y.adim < int(dm.get_string(1))):
		await get_tree().create_timer(0.1).timeout
		bekle += 0.1
		if y.adim != son and y.acik():
			son = y.adim
			bekle = 0.0
			var A: Dictionary = y.S[son]
			print("YOL %d %s %s | %s | saat %d" % [son, A.t, A.get("kim", ""), A.get("b", ""), int(zaman.dk)])
		if bekle > 60.0:
			print("YOL TAKILDI ", son); break
		if ani.tam.acik:
			if ani.cur != null and not anilar.has(ani.cur.i):
				anilar.append(ani.cur.i)
				print("   anı ", ani.A[ani.cur.i].n)
			elif ani.tam.bekleme: print("   bekleme ekranı")
			ani.tam.t = maxf(ani.tam.t, 9.0); ani.tam._ileri()
			continue
		if konusma.visible:
			konusma._sec(konusma.liste[0])
			continue
		if y.otur.visible: y._oturdu()
		if y.sefer >= 0.0: y.sefer = maxf(y.sefer, 0.9)
		var S: Dictionary = y._su_an() if y.acik() else y.S[-1]
		if S.t == "topla":
			var h: Vector2 = y.hedef()
			if h == Vector2.INF:
				print("   HATA malzeme yok"); continue
			if engel(h, 3.0): print("   uyarı: malzeme engelde ", h)
			oyuncu.position = h + Vector2(0, 6)
			toplama.f_bas()
			await get_tree().create_timer(0.3).timeout
			while not toplama.is_.is_empty() and not ani.tam.acik: await get_tree().process_frame
			if ani.tam.acik: continue
			for d in toplama.dusenler.duplicate(): oyuncu.position = d.hedef; await get_tree().create_timer(0.4).timeout
		elif S.t in ["iz", "binis", "konus", "zar", "git"]:
			var h2: Vector2 = y.hedef()
			var yer: Vector2 = y._bos(h2 + (Vector2(0, 14) if S.t in ["konus", "zar"] else Vector2.ZERO))
			if yer.distance_to(h2) > 25.0: print("   uyarı: hedefe yanaşılamıyor ", h2, " ", yer)
			oyuncu.position = yer
			await get_tree().create_timer(0.3).timeout
			if S.t != "git" and not konusma.visible: toplama.f_bas()
	print("YOL bitti adim ", y.adim, "/", y.S.size(), " anı ", anilar.size(), " kayıt ", ani.mems.size(), " hud ", hud.visible, " kilit ", oyuncu.kilit, " ada ", ada)
	get_tree().quit()

## 2 Ocak 2027 sistemleri: güçler, tehlikeler, mağara işleri, gizli kaynak yerleri ("-- sistemtest")
func _sistem_test() -> void:
	await get_tree().create_timer(3.0).timeout
	while konusma.visible: konusma._cik(); await get_tree().create_timer(0.1).timeout
	oyuncu.kilit = false; hud.visible = true; basta = false
	var kapat := Timer.new(); kapat.wait_time = 0.3; kapat.autostart = true; kapat.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(kapat)
	kapat.timeout.connect(func(): if konusma.visible: konusma._cik())      # seviye sözleri denemeyi duraklatmasın
	print("SIS kaynak yeri ", ozel_kaynak.yerler.map(func(z): return [z.b, int(z.p.x), int(z.p.y), z.L.size()]))
	var say := {}; var top := {}
	for i in bolge.alan.size():
		var b := bio_at(Vector2((i % bolge.gw + 0.5) * 64.0 + bx0 * 16.0, (i / bolge.gw + 0.5) * 64.0 + by0 * 16.0))
		if b >= 2 and not su_mu(tile_at(Vector2((i % bolge.gw + 0.5) * 64.0 + bx0 * 16.0, (i / bolge.gw + 0.5) * 64.0 + by0 * 16.0))):
			top[b] = int(top.get(b, 0)) + 1
			if bolge.alan[i] > 0.0: say[b] = int(say.get(b, 0)) + 1
	for b in top: print("SIS tehlike bölge ", b, " pay ", snappedf(float(say.get(b, 0)) / top[b], 0.01))
	while env.sv < 50: env.xp_ekle(5000)
	oyuncu.hp = oyuncu.hp_max
	# her tehlikenin içinde 14 sn (oyun hızı 4 kat)
	Engine.time_scale = 4.0
	for b in [2, 3, 4, 5]:
		for i in bolge.alan.size():
			var p := Vector2((i % bolge.gw + 0.5) * 64.0 + bx0 * 16.0, (i / bolge.gw + 0.5) * 64.0 + by0 * 16.0)
			if bolge.alan[i] > 0.1 and bio_at(p) == b and not engel(p, 6.0): oyuncu.position = p; break
		for gy in ["", {2: "Gaz maskesi", 3: "Kürk yelek", 4: "Serin pelerin", 5: ""}[b]]:
			for s in kusam: kusam[s] = null
			if gy != "": env.ekle(gy); kusam[str(kusanma.esya[gy].s)] = gy
			bolge.sifirla(); soguk.cold = 0.0; oyuncu.etkiler.clear(); oyuncu.hp = oyuncu.hp_max; oyuncu.st = 10.0
			for g in 14:
				for c in canlilari_ver(): c.queue_free()
				await get_tree().create_timer(1.0).timeout
			print("SIS ", b, " giysi '", gy, "' şimdi ", bolge.simdi, " dolu ", snappedf(bolge.doluluk, 0.01), " üşüme ", int(soguk.cold), " karart ", snappedf(bolge.karart, 0.01), " etki ", oyuncu.etkiler.keys(), " can ", int(oyuncu.hp), "/", int(oyuncu.hp_max), " enerji ", int(oyuncu.st), " savunma ", savunma(), " yazı ", etki_yazi.text, " | isinma ", soguk._isinma(oyuncu.position), " meşale ", mesale.elde(), " duruk ", zaman.durdu(), " canlı ", hava.canli(), " tuş ", tus_kapali())
	# güçler
	oyuncu.etkiler.clear(); oyuncu.hp = oyuncu.hp_max
	for L in guc.LISTE: guc.sec[str(L.sv)] = "a"
	guc.savusturdu(); print("SIS karşı ", guc.darbe(100), " ikinci ", guc.darbe(100), " demir ", guc.korur())
	guc.siyrildi(); print("SIS ritim hız ", guc.hiz())
	guc.ritim3()
	oyuncu.hp = oyuncu.hp_max * 0.3; guc.can_dustu(); print("SIS demir irade ", guc.korur())
	for L in guc.LISTE: guc.sec[str(L.sv)] = "b"
	oyuncu.hp = 0.0; guc.can_dustu(); print("SIS sığınak can ", oyuncu.hp, " kalan ", guc.siginak_t, " sofra ", guc.tokluk_kat("Közlenmiş sazan"), " ", guc.enerji_kat())
	print("SIS kayıt ", JSON.stringify(guc.kayit()), " ", JSON.stringify(bolge.kayit()))
	_konus_alp(kisiler[0].K, null); print("SIS Börü ", konusma.liste.map(func(x): return x.t)); konusma._cik()
	# mağaralar
	env.ekle("Meşale", 5); mesale.ts = "Meşale"; mesale.yaniyor = true
	for C in magara.MAGS:
		magara.cur = C
		magara._gir()
		oyuncu.dokunulmaz = 9999.0
		await get_tree().create_timer(1.0).timeout
		var N = magara_is.nes
		print("SIS mağara ", C.M.id, " iş ", N.size(), " bitti ", magara_is.bitti(), " yer ", N.map(func(x): return [magara.hucre(x.p), magara.engel(x.p, 5.0)]))
		match str(C.M.id):
			"c0":
				oyuncu.position = N[0].p; magara_is.f()
				await get_tree().create_timer(6.0).timeout
				for k in magara_is.dizi.duplicate(): oyuncu.position = N[k].p; magara_is.f()
			"c1":
				Input.action_press("topla")
				for x in N.duplicate(): oyuncu.position = x.p; await get_tree().create_timer(3.5).timeout
				Input.action_release("topla")
			"c2":
				for g in 26:
					await get_tree().create_timer(1.0).timeout
					if g % 5 == 0: print("SIS su ", snappedf(magara_is.su_k, 0.01), " hız ", magara_is.hiz(), " ıslak hücre ", magara_is.su_bol.count(1))
			"c3":
				var p0: Vector2 = oyuncu.position
				await get_tree().create_timer(12.0).timeout
				print("SIS rüzgâr kayma ", oyuncu.position.distance_to(p0))
			"c4":
				for x in N.duplicate(): oyuncu.position = x.p; magara_is.f()
			"c5":
				for k in 3:
					for g in 6:
						if int(N[k].a) == 0: break
						oyuncu.position = N[k].p; magara_is.f()
		await get_tree().create_timer(0.5).timeout
		print("SIS mağara ", C.M.id, " sonunda bitti ", magara_is.bitti(), " mek ", C.get("mek", false))
		magara._cik(true)
		await get_tree().create_timer(0.3).timeout
	Engine.time_scale = 1.0
	print("SIS bitti")
	if DisplayServer.get_name() == "headless": get_tree().quit()

func _gemi_test() -> void:
	hud.visible = true; basta = false
	oyuncu.dokunulmaz = 9999.0
	el_yapimi.bilinen["Gemi"] = true
	for id in ["E1", "E2", "E3", "E4", "E5", "EK1", "L1", "L2", "L3", "L4", "L6", "L7", "L8"]: gorev.bitenler.append(id)
	ciftlik.st = "home"
	kuzen.tanis["denizci"] = true
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	gorev._baslat(gorev.QI["L5"], "denizci", true)
	while konusma.visible or sahne.acik:
		if konusma.visible: konusma._cik()
		if sahne.acik and sahne.faz == "oyna": sahne._bitir()
		await get_tree().create_timer(0.2).timeout
	print("GEMI aktif ", gorev.aktif.id if gorev.aktif != null else "-", " satir ", gorev.satir(gorev.aktif.p[0]) if gorev.aktif != null else "")
	for x in el_yapimi.R["Gemi"].i: env.ekle(str(x[0]), int(x[1]))
	oyuncu.position = enkaz.position + Vector2(0, 16)
	print("GEMI f ", konus_ya_da_istasyon(), " onay ", konusma.onay_kutu.visible)
	konusma._onay_kapat(true)
	await get_tree().create_timer(1.0).timeout
	while sahne.acik: sahne._bitir(); await get_tree().create_timer(0.3).timeout
	print("GEMI savunma ", gemi_sav.dalga, " malzeme ", kuzen.tanis.has("gemi_malzeme"), " kalan kalas ", env.adet(str(el_yapimi.R["Gemi"].i[0][0])))
	gemi_sav.dur("")      # bayılmış gibi: F malzeme istemeden sürdürmeli
	oyuncu.position = enkaz.position + Vector2(0, 16)
	kuzen.enkaz_f()
	konusma._onay_kapat(true)
	for g in 400:
		if gemi_sav.dalga == 0: break
		if konusma.visible: konusma._cik()
		if g % 40 == 0: print("GEMI dalga ", gemi_sav.dalga, " nokta ", gemi_sav.noktalar.map(func(x): return [snappedf(x.k, 0.1), x.ok, engel(x.p, 5.0)]), " düşman ", gemi_sav._sag(), " ", gemi_sav.yazilar(), " kilit ", oyuncu.kilit, " duruk ", zaman.durdu(), " pencere ", pencere_acik(), " konuşma ", konusma.visible, " uzak ", int(oyuncu.position.distance_to(gemi_sav.noktalar[0].p)) if gemi_sav.noktalar.size() > 0 else -1)
		oyuncu.hp = oyuncu.hp_max
		for c in gemi_sav.dusman:
			if is_instance_valid(c) and c.olu < 0.0 and g % 10 == 9: c.vuruldu(99999, Vector2.RIGHT)
		for x in gemi_sav.noktalar:
			if not x.ok: oyuncu.position = x.p; break
		Input.action_press("topla")
		await get_tree().create_timer(0.2).timeout
	Input.action_release("topla")
	await get_tree().create_timer(1.0).timeout
	while sahne.acik: sahne._bitir(); await get_tree().create_timer(0.3).timeout
	print("GEMI kuruldu ", kuzen.gemi, " tamam ", gorev.tamam())
	oyuncu.position = gorev.kisi("denizci").position + Vector2(-14, 4)
	await get_tree().create_timer(1.5).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.3).timeout
	print("GEMI L5 bitti ", gorev.bitti("L5"))
	konus_ya_da_istasyon()
	await get_tree().create_timer(0.5).timeout
	print("GEMI hikaye sahne ", hikaye.cur != null)
	hikaye._atla()
	await get_tree().create_timer(1.0).timeout
	for g in 20:      # puan ve ders sözleri kapanır, yolculuk sorusu kalır
		if gorev.bitti("L5") and konusma.visible and not konusma.yazi.text.contains("uan"): break
		if konusma.visible: konusma._cik()
		await get_tree().create_timer(0.3).timeout
	print("GEMI teklif ", konusma.yazi.text.substr(0, 40))
	konusma._sec(konusma.liste[0])
	await get_tree().create_timer(1.0).timeout
	print("GEMI teklif sahnesi ", ani.tam.acik, " plan ", ani.tam.P.size())
	var oncekiP := -1
	for i in 600:
		if kuzen.yol_t >= 0.0: break
		if ani.tam.acik:
			if ani.tam.sira != oncekiP: oncekiP = ani.tam.sira; print("GEMI plan ", ani.tam.sira + 1, "/", ani.tam.P.size(), " anı ", ani.mems.size(), " söz ", ani.tam.sozler[ani.tam.sira].size(), " tur ", i)
			ani.tam._ileri()
		await get_tree().create_timer(0.25).timeout
	await get_tree().create_timer(2.0).timeout
	print("GEMI sahne kapandı ", not ani.tam.acik, " yolculuk ", kuzen.yol_t)
	get_tree().quit()

func _ada2_test(q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	if ada == 1:
		if q.contains("_don") and kuzen.tanis.has("act2"):
			print("ADA2 birinci adaya döndü; konum ", oyuncu.position, " portal ", portal.yer("Kemal"), " gorunur ", portal.P[0].n.visible)
			return
		el_yapimi.bilinen["Gemi"] = true
		kuzen.tanis["act2"] = true; kuzen.tanis["denizci"] = true
		env.ekle("Dal", 7)
		print("ADA2 gidiyor; dal ", env.adet("Dal"))
		seyahat(2, "land")
		return
	print("ADA2 ada ", ada, " konum ", oyuncu.position, " bio ", bio_at(oyuncu.position), " dal ", env.adet("Dal"), " kisiler ", kisiler.size(), " portallar ", portal.P.size(), " barbaros portal açık ", portal.acik_mi(portal.P[1]))
	var dz = gorev.kisi("denizci")
	oyuncu.position = dz.position + Vector2(-14, 4)
	konus_ya_da_istasyon(); print("ADA2 barbaros ", konusma.yazi.text.substr(0, 40)); konusma._cik()
	if q.contains("don"):
		oyuncu.position = portal.P[1].p + Vector2(0, 4)
		print("ADA2 portal f ", portal.etkiles())
	if q.contains("kopru2"):
		var b: Dictionary = kopru.ana()
		oyuncu.position = Vector2(b.x0 * T - 6, b.cy)
		env.ekle("Odun", 20)
		print("KB f ", kopru.f(), " ", konusma.yazi.text.substr(0, 60).replace("\n", " "))
		for c in konusma.liste.duplicate():
			if c.t == "Onar": konusma._sec(c)
		print("KB fixed ", b.fixed, " ustunde ", kopru.ustunde(Vector2(b.cx, b.cy)), " engel ", engel(Vector2(b.cx, b.cy)), " yaka ", kopru._yakalar(), " gecit ", gecit.x0, " ", gecit.engel(Vector2(gecit.cx, gecit.cy)))
	if q.contains("gokay"):
		bitenler_ekle(["gk1", "gk2", "gk3", "pv1", "pv2", "pv3", "sl1", "sl2", "sl3", "sl4", "mk1", "mk2", "mk3", "ej1", "ej2", "ej3", "ej4"])
		for g2 in ["gok", "pervin", "tamer", "selin", "alara"]: kuzen.tanis[g2] = true
		var Gk = gorev.kisi("tuna")
		await get_tree().create_timer(0.5).timeout
		print("GK hedef ", gorev.hedef().get("ad", "-"), " kart ", gorev.kart_baslik.text, " / ", gorev.kart_ad.text, " G ", Gk.position)
		oyuncu.position = Gk.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("GK 1 ", konusma.yazi.text.substr(0, 60)); konusma._cik()
		bitenler_ekle(["as1", "as2", "as3", "as4"])
		await get_tree().create_timer(0.3).timeout
		el_yapimi.bilinen["Roket"] = true
		for p in el_yapimi.R["Roket"].i: env.ekle(str(p[0]), int(p[1]))
		env.vio_ekle(3000)
		act2._yap(Gk, "Roket", 2000, act2.gokay)
		print("GK yaptı ", konusma.yazi.text.substr(0, 50), " ", env.adet("Roket"), " vio ", env.vio)
		konusma._cik()
		await get_tree().create_timer(0.3).timeout
		print("GK vis ", gorev.vis.map(func(x): return x.q.id))
		gorev.aktif = gorev.QI["as5"]; gorev.b = {}
		await get_tree().create_timer(0.6).timeout
		while konusma.visible:
			konusma._cik(); await get_tree().create_timer(0.2).timeout
		print("GK as5 ", gorev.bitti("as5"), " kart ", gorev.kart_ad.text)
		konus_ya_da_istasyon(); print("GK fırlat ", konusma.yazi.text.substr(0, 40))
		for c in konusma.liste.duplicate():
			if str(c.t).contains("Fırlat"): konusma._sec(c)
		await get_tree().create_timer(5.0).timeout
		print("GK faz ", roket.faz, " t ", roket.t)
		roket._gec(); await get_tree().create_timer(0.3).timeout; roket._gec(); await get_tree().create_timer(9.0).timeout
		print("GK faz2 ", roket.faz, " ", roket.yazi.text)
		roket._gec(); await get_tree().create_timer(0.3).timeout
		print("GK son ", roket.faz, " roket ", kuzen.tanis.has("roket"), " kart ", gorev.kart_ad.text)
	if q.contains("tomris"):
		bitenler_ekle(["gk1", "gk2", "gk3", "pv1", "pv2", "pv3", "sl1", "sl2", "sl3", "sl4", "mk1", "mk2", "mk3"])
		for g2 in ["gok", "pervin", "tamer", "selin"]: kuzen.tanis[g2] = true
		var Tm = gorev.kisi("alara")
		await get_tree().create_timer(0.5).timeout
		print("TM hedef ", gorev.hedef().get("ad", "-"), " kart ", gorev.kart_baslik.text, " / ", gorev.kart_ad.text, " T ", Tm.position)
		oyuncu.position = Tm.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("TM 1 ", konusma.yazi.text.substr(0, 60)); konusma._cik()
		bitenler_ekle(["ej1", "ej2", "ej3", "ej4"])
		await get_tree().create_timer(0.3).timeout
		el_yapimi.bilinen["Işın kılıcı"] = true
		for p in el_yapimi.R["Işın kılıcı"].i: env.ekle(str(p[0]), int(p[1]))
		env.vio_ekle(1000)
		konus_ya_da_istasyon()
		for c in konusma.liste.duplicate():
			if str(c.t).contains("Işın kılıcı"): konusma._sec(c)
		print("TM yaptı ", konusma.yazi.text.substr(0, 50), " ", env.adet("Işın kılıcı"), " vio ", env.vio, " kart ", gorev.kart_ad.text, " verilen ", el_yapimi.verilen.has("Plazma hücresi"))
		konusma._cik()
		env.el = env.kemer.find("Işın kılıcı")
		print("TM silah ", oyuncu.silah_v())
	if q.contains("isin"):
		bitenler_ekle(["gk1", "gk2", "gk3", "pv1", "pv2", "pv3", "sl1", "sl2", "sl3", "sl4"])
		kuzen.tanis["gok"] = true; kuzen.tanis["pervin"] = true; kuzen.tanis["tamer"] = true
		var Is = gorev.kisi("selin")
		await get_tree().create_timer(0.5).timeout
		print("IS hedef ", gorev.hedef().get("ad", "-"), " kart ", gorev.kart_baslik.text, " / ", gorev.kart_ad.text, " I ", Is.position)
		oyuncu.position = Is.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("IS 1 ", konusma.yazi.text.substr(0, 60)); konusma._cik()
		await get_tree().create_timer(0.4).timeout
		print("IS pv4 verilebilir ", gorev.acik(gorev.QI["pv4"]), " vis ", gorev.vis.map(func(x): return x.q.id))
		bitenler_ekle(["mk1", "mk2", "mk3"])
		await get_tree().create_timer(0.3).timeout
		el_yapimi.bilinen["Meka zırh"] = true
		for p in el_yapimi.R["Meka zırh"].i: env.ekle(str(p[0]), int(p[1]))
		env.vio_ekle(1000)
		konus_ya_da_istasyon()
		for c in konusma.liste.duplicate():
			if str(c.t).contains("Meka"): konusma._sec(c)
		print("IS yaptı ", konusma.yazi.text.substr(0, 50), " ", env.adet("Meka zırh"), " vio ", env.vio, " kart ", gorev.kart_ad.text)
		konusma._cik()
		var h0: float = oyuncu.hp_max; var m0: float = stat("move")
		giy("Meka zırh")
		print("IS giydi can ", h0, " → ", oyuncu.hp_max, " hız ", m0, " → ", stat("move"))
	if q.contains("tufan"):
		bitenler_ekle(["gk1", "gk2", "gk3", "pv1", "pv2", "pv3"])
		el_yapimi.bilinen["Ateş asası"] = true
		kuzen.tanis["gok"] = true; kuzen.tanis["pervin"] = true
		var Tf = gorev.kisi("tamer")
		await get_tree().create_timer(0.5).timeout
		print("TF hedef ", gorev.hedef().get("ad", "-"), " kart ", gorev.kart_baslik.text, " / ", gorev.kart_ad.text, " T ", Tf.position)
		oyuncu.position = Tf.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("TF 1 ", konusma.yazi.text.substr(0, 60)); konusma._cik()
		bitenler_ekle(["sl1", "sl2", "sl3", "sl4"])
		await get_tree().create_timer(0.3).timeout
		print("TF verilen ", el_yapimi.verilen.keys().filter(func(x): return x in ["Tabanca", "Pompalı", "Barut", "Tabanca mermisi"]))
		el_yapimi.bilinen["Tabanca"] = true; el_yapimi.bilinen["Tabanca mermisi"] = true; el_yapimi.bilinen["Pompalı"] = true
		for p in el_yapimi.R["Tabanca"].i: env.ekle(str(p[0]), int(p[1]))
		for p in el_yapimi.R["Tabanca mermisi"].i: env.ekle(str(p[0]), int(p[1]))
		env.vio_ekle(1000)
		el_yapimi.yap("Tabanca mermisi")
		print("TF mermi ", env.adet("Tabanca mermisi"))
		konus_ya_da_istasyon()
		for c in konusma.liste.duplicate():
			if str(c.t).contains("Tabanca"): konusma._sec(c)
		print("TF yaptı ", konusma.yazi.text.substr(0, 50), " ", env.adet("Tabanca"), " vio ", env.vio, " kart ", gorev.kart_ad.text)
		konusma._cik()
		env.ekle("Pompalı", 1); env.ekle("Pompalı fişeği", 3)
		for sn in ["Pompalı", "Tabanca", "Tabanca"]:
			env.el = env.kemer.find(sn)
			oyuncu.position = Tf.position + Vector2(0, 200)
			for c in canlilari_ver(): c.queue_free()
			await get_tree().process_frame
			var c1 = _canli_yeni("Bulut koyunu", oyuncu.position + Vector2(70, 0), 1)
			oyuncu.bakis = Vector2(1, 0)
			var h0: float = c1.hp
			oyuncu.vur(Vector2(1, 0))
			await get_tree().create_timer(0.6).timeout
			print("TF ", sn, " elde ", env.elde(), " hasar ", h0 - c1.hp, " mermi ", env.adet("Tabanca mermisi"), " fişek ", env.adet("Pompalı fişeği"))
	if q.contains("efsun"):
		bitenler_ekle(["gk1", "gk2", "gk3"])
		var E = gorev.kisi("pervin")
		await get_tree().create_timer(0.5).timeout
		print("EF hedef ", gorev.hedef().get("ad", "-"), " kart ", gorev.kart_baslik.text, " / ", gorev.kart_ad.text, " E ", E.position, " mana açık ", buyu.acik_mi(), " bar ", buyu.bar.visible)
		oyuncu.position = E.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("EF 1 ", konusma.yazi.text.substr(0, 60)); konusma._cik()
		await get_tree().create_timer(0.3).timeout
		konus_ya_da_istasyon(); print("EF 2 ", konusma.yazi.text.substr(0, 70).replace("\n", " ")); konusma._cik()
		await get_tree().create_timer(0.3).timeout
		while konusma.visible:
			konusma._cik(); await get_tree().create_timer(0.2).timeout
		print("EF aktif ", gorev.aktif.id if gorev.aktif != null else "-")
		gorev.aktif = null
		bitenler_ekle(["pv1", "pv2", "pv3"])
		await get_tree().create_timer(0.3).timeout
		print("EF verilen ", el_yapimi.verilen.has("Ateş asası"), " ", el_yapimi.verilen.has("Mana iksiri"))
		el_yapimi.bilinen["Ateş asası"] = true; el_yapimi.bilinen["Buz asası"] = true; el_yapimi.bilinen["Yıldırım asası"] = true
		for p in el_yapimi.R["Ateş asası"].i: env.ekle(str(p[0]), int(p[1]))
		env.vio_ekle(1000)
		konus_ya_da_istasyon(); print("EF menü ", konusma.yazi.text.substr(0, 40))
		var bt := []
		for c in konusma.liste: bt.append(c.t)
		print("EF seçenekler ", bt)
		for c in konusma.liste.duplicate():
			if str(c.t).contains("Ateş asası"): konusma._sec(c)
		print("EF yaptı ", konusma.yazi.text.substr(0, 40), " asa ", env.adet("Ateş asası"), " vio ", env.vio)
		konusma._cik()
		for h in ["Buz asası", "Yıldırım asası"]: env.ekle(h, 1)
		for sn in ["Ateş asası", "Buz asası", "Yıldırım asası"]:
			env.el = env.kemer.find(sn)
			buyu.mana = 200.0
			oyuncu.position = E.position + Vector2(0, 200)
			for c in canlilari_ver(): c.queue_free()
			await get_tree().process_frame
			var c1 = _canli_yeni("Bulut koyunu", oyuncu.position + Vector2(60, 0), 1)
			var c2 = _canli_yeni("Bulut koyunu", oyuncu.position + Vector2(100, 10), 2)
			oyuncu.bakis = Vector2(1, 0)
			var h0: float = c1.hp; var h2: float = c2.hp
			oyuncu.vur(Vector2(1, 0))
			await get_tree().create_timer(0.8).timeout
			print("EF ", sn, " elde ", env.elde(), " mana ", int(buyu.mana), " hasar ", h0 - c1.hp, " ikinci ", h2 - c2.hp, " donuk ", c1.donuk)
	if q.contains("yildiz"):
		var Y = gorev.kisi("gok")
		print("YZ hedef ", gorev.hedef().get("ad", "-"), " kazan ", toplama_veri.istasyon.kazan, " Y ", Y.position, " portal Yıldız açık ", portal.acik_mi(portal.P[0]))
		oyuncu.position = Y.position + Vector2(-14, 4)
		konus_ya_da_istasyon(); print("YZ 1 ", konusma.yazi.text.substr(0, 50)); konusma._cik()
		await get_tree().create_timer(0.3).timeout
		print("YZ isaret ", gorev.isaret("gok"), " vis ", gorev.vis.map(func(x): return x.q.id))
		for gi in ["gk1", "gk2", "gk3"]:
			konus_ya_da_istasyon(); print("YZ ver ", konusma.yazi.text.substr(0, 60).replace("\n", " ")); konusma._cik()
			await get_tree().create_timer(0.3).timeout
			if sahne.acik and sahne.faz == "oyna": sahne._bitir()
			while konusma.visible:
				konusma._cik(); await get_tree().create_timer(0.2).timeout
			print("YZ aktif ", gorev.aktif.id if gorev.aktif != null else "-", " kart ", gorev.kart_ad.text, " ", gorev.satir(gorev.aktif.p[0]) if gorev.aktif != null else "")
			if gi == "gk1": env.ekle("Ulu odun kalası", 4); env.ekle("Halat", 2)
			if gi == "gk2": zaman.gun += 1
			if gi == "gk3": env.ekle("Kristal", 2); env.ekle("Demir levha", 2); env.ekle("Mor kıymık", 2)
			await get_tree().create_timer(0.6).timeout
			while konusma.visible:
				print("YZ teslim ", konusma.yazi.text.substr(0, 60).replace("\n", " ")); konusma._cik(); await get_tree().create_timer(0.2).timeout
			print("YZ bitti ", gi, " ", gorev.bitti(gi), " vio ", env.vio)
		await get_tree().create_timer(0.5).timeout
		print("YZ portallar ", portal.bilinen(), " Yıldız portalı ", portal.acik_mi(portal.P[0]), " kart ", gorev.kart_ad.text)
		konus_ya_da_istasyon(); print("YZ son ", konusma.yazi.text.substr(0, 50)); konusma._cik()
		oyuncu.position = Vector2(toplama_veri.istasyon.kazan.x, toplama_veri.istasyon.kazan.y) + Vector2(-12, 6)
		konus_ya_da_istasyon(); print("YZ kazan ", istasyon.baslik.text, " ", istasyon.pencere.visible); istasyon.pencere.visible = false
		oyuncu.dokunulmaz = 9999.0
		await get_tree().create_timer(6.0).timeout
		var tc := {}
		for c in canlilari_ver(): tc[c.tur] = int(tc.get(c.tur, 0)) + 1
		print("YZ canlılar ", tc, " bio ", bio_at(oyuncu.position))

func _cimen_yeri() -> bool:
	for rr in range(2, 60):
		for an in 16:
			var q: Vector2 = oyuncu.position + Vector2(cos(an * TAU / 16.0), sin(an * TAU / 16.0)) * rr * 16.0
			var ok := true
			for o in [Vector2.ZERO, Vector2(60, 0), Vector2(-60, 0), Vector2(0, 60), Vector2(0, -60), Vector2(150, 0), Vector2(-150, 0)]:
				if tile_at(q + o) != 0 or engel(q + o, 6.0, true) or zaman.kampta(q + o) or bio_at(q + o) != 0: ok = false
			if ok:
				oyuncu.position = q
				return true
	return false

func _dersdon_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var alp = alp_dugum()
	oyuncu.position = alp.position + Vector2(40, 40)
	env.vio_ekle(5000)
	var L: Dictionary = dovus.DERSLER[0]
	dovus.basla(L, alp)
	var v0: int = env.vio
	await get_tree().create_timer(0.5).timeout
	oyuncu.position = alp.position + Vector2(300, 0)
	await get_tree().create_timer(0.5).timeout
	print("DERS soru ", konusma.visible, " duraklı ", get_tree().paused, " yazı ", konusma.yazi.text.substr(0, 30))
	konusma._cik()
	await get_tree().create_timer(0.3).timeout
	print("DERS döndü uzaklık ", int(oyuncu.position.distance_to(alp.position)), " ders açık ", dovus.acik(), " duraklı ", get_tree().paused)
	oyuncu.position = alp.position + Vector2(-300, 0)
	await get_tree().create_timer(0.5).timeout
	konusma._sec(konusma.liste[1])
	await get_tree().create_timer(0.3).timeout
	print("DERS bırakıldı açık ", dovus.acik(), " vio geri ", env.vio - v0, " ücret ", L.ucret)

func _son_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var c = _canli_yeni("Engerek", oyuncu.position + Vector2(100, 0), 1)
	print("SON engerek biyomu ", bio_at(c.position))
	c.vuruldu(99999, Vector2.RIGHT)
	print("SON konuk ", almanak.konuk)
	if q.contains("deniz"):
		almanak.ac("deniz")
		return
	if q.contains("alm"):
		almanak.ac(); almanak.sayfa = "b0"; almanak._ciz()
		return
	Ayarlar.butun_sahne = true
	el_yapimi._ac("kitap")
	el_yapimi.ani = true
	el_yapimi.ciz()

func _isr_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var e := InputEventKey.new(); e.physical_keycode = KEY_T; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.3).timeout
	print("ISR pencere ", isaret.pen.visible)
	isaret.ad_kutu.text = "Böğürtlenler"; isaret.renk_sec = 3
	isaret._koy()
	isaret.L.append({x = oyuncu.position.x + 900, y = oyuncu.position.y - 300, ad = "Uzak kaya", r = 1})
	mezarlar.append({p = oyuncu.position + Vector2(400, 200), inv = {}, vio = 0})
	var kemal = null
	for n in kisiler:
		if n.K.k == "alp": kemal = n
	isaret.hedef = kemal; isaret.hedef_ad = "Börü"
	oyuncu.position += Vector2(-600, 0)
	await get_tree().create_timer(0.3).timeout
	print("ISR işaret ", isaret.L.size(), " ok yönü ", isaret.ok_yon)
	if q.contains("harita"):
		harita_k.ac(); harita_k.zoom = 2.0; harita_k.merkez = oyuncu.position / float(T)

func _kupa_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	for k in ["Kurt", "Tavşan", "Geyik", "Keklik", "Yaban atı", "Porsuk", "Bıldırcın", "Kerevit", "Sincap"]: reis.bd[k] = true
	env.ekle("Kraliçe tılsımı"); env.ekle("Dev yüreği tılsımı")
	var hp0: float = oyuncu.hp_max
	ev.gir({n = "Kulübe", oda = {it = [{n = "Kupa panosu", x = 1, y = 0, r = 0}], seen = true}})
	await get_tree().create_timer(0.5).timeout
	print("KUPA asılan ", tilsimlar.keys(), " can ", hp0, " → ", oyuncu.hp_max, " dmg stat ", stat("dmg"))

func _ist_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	for k in ["Tavşan", "Tavşan", "Geyik"]:
		var c = _canli_yeni(k, oyuncu.position + Vector2(200, 0), 1)
		c.vuruldu(99999, Vector2.RIGHT)
	env.vio_ekle(120); env.vio_ekle(-20)
	for i in 30:
		oyuncu._kay(Vector2(3, 0)); await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	env.canta.visible = true
	await get_tree().create_timer(2.0).timeout
	env.canta.visible = false
	print("IST aktif ", int(ist.aktif), " menü ", int(ist.menu), " yol ", ist.yol_yaz(ist.yol), " vio + ", ist.kazanilan, " - ", ist.harcanan)
	karakter.ac()
	karakter.sekme = "st"
	karakter.ciz()

func _ayar_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("AYAR harita tuşu ", Ayarlar.tus_adi("harita"))
	ayarlar.ac()
	ayarlar.bekle = "harita"
	var e := InputEventKey.new(); e.physical_keycode = KEY_P; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.3).timeout
	print("AYAR yeni harita tuşu ", Ayarlar.tus_adi("harita"), " kayıtlı ", Ayarlar.tuslar)
	Ayarlar.rk = true
	if q.contains("renk"):
		ayarlar.kapat()
		env.ekle("Taş", 2)
		el_yapimi._ac("el")
		el_yapimi._ac("kitap")
		el_yapimi.secili = "Keskin taş"; el_yapimi._ayrinti()
		return
	ayarlar._ciz()

func _hile_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	hile._degis(true)
	hile._anahtar("sonsuz", true); hile._anahtar("tek", true); hile._anahtar("tanri", true)
	var v0: int = env.vio
	env.vio_ekle(-50)
	print("HILE mod ", Hile.mod, " sonsuz: vio ", v0, " → ", env.vio, " başarım hile ", basarim.bayraklar.has("hile"))
	var c = _canli_yeni("Kurt", oyuncu.position + Vector2(200, 0), 1)
	c.vuruldu(1, Vector2.RIGHT)
	print("HILE tek vuruş kurt ölü ", c.olu >= 0.0)
	oyuncu.isirildi(99999, oyuncu.position + Vector2(10, 0), null, "n")
	await get_tree().process_frame
	print("HILE tanrı bayıldı ", oyuncu.bayildi, " can ", int(oyuncu.hp))
	hile.harita_ac()
	print("HILE harita yüzde ", harita_k.yuzde())
	hile.ara.text = "kılıç"
	hile._ac_pen()
	hile._ara_ciz()

func _arena_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	for c in canlilari_ver(): c.queue_free()
	arena = preload("res://scripts/arena.gd").new()
	add_child(arena)
	arena.kur(self)
	arena.gir()
	await get_tree().create_timer(0.5).timeout
	print("ARENA merkez ", arena.merkez, " gruplar ", arena.gruplar.map(func(g): return [g.ad, g.turler.size()]))
	if q.contains("panel"): return
	arena.dovus("Kurt")
	await get_tree().create_timer(0.3).timeout
	var k = null
	for c in canlilari_ver():
		if c.has_meta("arn"): k = c
	for i in 5: k.vuruldu(30, Vector2.RIGHT)
	await get_tree().create_timer(3.0).timeout
	print("ARENA kurt can ", int(k.hp), "/", int(k.D.hp), " verilen ", arena.dealt, " alınan ", arena.recv, " oyuncu can ", int(oyuncu.hp), "/", int(oyuncu.hp_max), " kayıt edilebilir ", kayit.kaydedilebilir())
	arena.dovus("Kurt", true)
	await get_tree().create_timer(1.0).timeout
	for c in canlilari_ver():
		if c.has_meta("arn"): print("ARENA reis ", c.tur, " can ", int(c.hp))

func _gizli_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("GZL yol ", gizli.SP, " kamp ", gizli.C, " uzaklık Kemal ", gizli.C.distance_to(Vector2(toplama_veri.kisiler[0].x, toplama_veri.kisiler[0].y)) / 16.0 if gizli.C != null else -1)
	# kemer
	for n in kisiler:
		if n.K.k == "alp": oyuncu.position = n.position + Vector2(14, 0)
	for i in 50:
		gizli.son_vur = 0.0
		gizli.yumruk()
	print("GZL Börü konuşma ", konusma.visible)
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("GZL kemer ", env.adet(gizli.BELT), " savunma ", kusanma.esya[gizli.BELT].def, " fiyat ", pazar.taban(gizli.BELT))
	# çöp
	var cop := []
	for n in pazar.P.esya:
		env.inv[n] = 1
		if gizli.copluk(n): cop.append(n)
		env.inv.erase(n)
	print("GZL çöp olabilenler ", cop.size(), " ", cop.slice(0, 8))
	if q.contains("kazan"):
		for n in cop.slice(0, 3): env.ekle(n)
		istasyon.ac("kazan")
		return
	for k in 3:
		for n in cop.slice(0, 5):
			env.ekle(n); gizli.cop_at(n)
		await get_tree().create_timer(0.8).timeout
		while konusma.visible:
			konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("GZL kızma ", gizli.S, " görünmez ", gizli.gorunmez(), " başarım ", basarim.bayraklar.keys())
	# yıldızlar
	zaman.gun = 100; zaman.dk = 1250.0
	await get_tree().create_timer(0.5).timeout
	print("GZL yıldızlı ", gizli.yildizli(), " ışıkta ", zaman.isikta(oyuncu.position))
	# gece beliren sevdiğin kişi
	zaman.gun = 12; zaman.dk = 1300.0
	gizli.K.gece = 12; gizli.K.at = 0
	await get_tree().create_timer(1.0).timeout
	print("GZL sevdiğin kişi ", gizli.K.on, " uzaklık ", gizli.K.p.distance_to(oyuncu.position) if gizli.K.on else -1, " sayaç ", gizli.D.get("klonN"))
	if q.contains("klon"): return
	if q.contains("dans"):
		zaman.dk = 600.0
		for c in canlilari_ver(): c.queue_free()
		await get_tree().process_frame
		for i in 4: _canli_yeni("Tavşan" if i % 2 else "Geyik", oyuncu.position + Vector2(80 + i * 30, 40), 1)
		for c in ["sol", "sag", "sol", "sag", "sol", "sag"]:
			var ev := InputEventAction.new(); ev.action = c; ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().create_timer(0.15).timeout
			var ev2 := InputEventAction.new(); ev2.action = c; ev2.pressed = false
			Input.parse_input_event(ev2)
			await get_tree().create_timer(0.1).timeout
		print("GZL dans ", gizli.dansta())
		await get_tree().create_timer(23.0).timeout
		var n := 0
		for c in canlilari_ver():
			if c.has_meta("dnc"): n += 1
		print("GZL dans hâlâ ", gizli.dansta(), " izleyen ", n)
		return
	# deniz yolu
	if not gizli.SP.is_empty():
		var a: Vector2 = Vector2((gizli.SP.x - gizli.SP.dx + 0.5) * 16, (gizli.SP.y - gizli.SP.dy + 0.5) * 16)
		oyuncu.position = a
		var dy: Vector2 = Vector2(gizli.SP.dx, gizli.SP.dy)
		for i in 60:
			oyuncu._kay(dy * 4.0)
			await get_tree().process_frame
			if gizli.busy: break
		print("GZL yolda yürüdü, düştü ", gizli.busy)
		await get_tree().create_timer(4.0).timeout
		print("GZL Kemal konuşuyor ", konusma.visible, " oyuncu Kemal'e ", int(oyuncu.position.distance_to(Vector2(toplama_veri.kisiler[0].x, toplama_veri.kisiler[0].y))))
		while konusma.visible:
			konusma._cik(); await get_tree().create_timer(0.3).timeout
		print("GZL başarımlar ", basarim.bayraklar.keys())

func _kdef_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var top := 0
	for c in kesif.kat_n: top += int(kesif.kat_n[c])
	print("KDEF ulaşılır ", kesif.ulasir.size(), " / ", el_yapimi.R.size(), " Ateş ", kesif.kat_n.get("Ateş"), " Yiyecek ", kesif.kat_n.get("Yiyecek"))
	var v0: int = env.vio
	for r in el_yapimi.R:
		if el_yapimi.R[r].c == "Ateş" and kesif.ulasir.has(r): el_yapimi.bilinen[r] = true
	await get_tree().create_timer(1.5).timeout
	print("KDEF Ateş seviye ", kesif.codex.get("Ateş"), " usta ", kesif.usta("Ateş"), " vio +", env.vio - v0)
	for n in ["Dal", "Taş", "Lif", "Yaprak", "Kuru ot", "Çakmaktaşı", "Böğürtlen", "Papatya", "Kemik", "Sinir"]: env.gorulen[n] = true
	kesif.bilmece = kesif._sec()
	print("KDEF bilmece ", kesif.bilmece, " ", kesif.bilmece_yazi(kesif.bilmece))
	var v1: int = env.vio
	if kesif.bilmece != null: el_yapimi.bilinen[kesif.bilmece.r] = true
	await get_tree().create_timer(1.5).timeout
	print("KDEF bilmece çözüldü ", kesif.bilmece == null, " vio +", env.vio - v1, " sayı ", kesif.bilmece_n)
	el_yapimi._ac("kitap")
	el_yapimi.defter = true
	el_yapimi.ciz()

func _bsr_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("BSR başta ", basarim.got.keys(), " listeler anim ", basarim.L_anim.size(), " boss ", basarim.L_boss.size(), " maden ", basarim.L_ore.size(), " ağaç ", basarim.L_tree.size(), " toplama ", basarim.L_gath.size(), " düşen ", basarim.L_drop.size())
	var c = _canli_yeni("Tavşan", oyuncu.position + Vector2(200, 0), 1)
	c.vuruldu(99999, Vector2.RIGHT)
	zaman.gun = 8
	await get_tree().create_timer(1.5).timeout
	print("BSR kazanılan ", basarim.got.keys(), " kuyruk ", basarim.kuyruk.size(), " kart ", basarim.kart.visible, " ", basarim.kart_ad.text)
	if q.contains("liste"):
		await get_tree().create_timer(0.5).timeout
		basarim.ac()

func _alm_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("ALM başta yeni ", almanak.yeni_sayisi(), " sayfalar ", almanak._sayfalar())
	for k in ["Kurt", "Tavşan", "Geyik"]:
		var c = _canli_yeni(k, oyuncu.position + Vector2(200, 0), 1)
		c.vuruldu(99999, Vector2.RIGHT)
	gorev.biyomlar[1] = true
	reis.bd["Tavşan"] = true
	await get_tree().create_timer(0.5).timeout
	print("ALM av sonrası yeni ", almanak.yeni_sayisi(), " ilk_goster ", almanak.ilk_goster, " kuyruk ", duyuru.kuyruk.size())
	await get_tree().create_timer(2.0).timeout
	almanak.ac()
	print("ALM açık sayfa ", almanak.sayfa, " kart ", almanak.izgara.get_child_count(), " sol ", almanak.sol.get_child_count())
	if q.contains("orman"):
		almanak.sayfa = "b1"; almanak._ciz()

func _tutum_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	oyuncu.hp_max = 99999.0; oyuncu.hp = 99999.0
	print("TUTUM çimen ", _cimen_yeri())
	var P: Vector2 = oyuncu.position
	var temizle := func():
		for c in canlilari_ver(): c.queue_free()
		await get_tree().process_frame
	await temizle.call()
	# 1) fark etme: durana 100 px'teki kurt fark etmez (138 × 0,55 = 76), 60 px'teki "?" ile bekler
	var w = _canli_yeni("Kurt", P + Vector2(100, 0), 1)
	await get_tree().create_timer(1.0).timeout
	print("TUTUM kurt 100px duran oyuncu mad=", w.mad, " fark=", w.fark, " kip ", oyuncu.hiz_kip, " uzaklık ", int(w.position.distance_to(oyuncu.position)))
	w.position = P + Vector2(60, 0)
	await get_tree().create_timer(0.3).timeout
	print("TUTUM kurt 60px 0,3 sn mad=", w.mad, " fark>0=", w.fark > 0.0)
	await get_tree().create_timer(0.8).timeout
	print("TUTUM kurt 60px 1,1 sn mad=", w.mad)
	await temizle.call()
	# 2) nötr uyarı
	var g = _canli_yeni("Geyik", P + Vector2(20, 0), 1)
	await get_tree().create_timer(0.6).timeout
	print("TUTUM geyik dibinde 0,6 sn uyarı=", g.uyari > 0.0, " mad=", g.mad)
	await get_tree().create_timer(1.3).timeout
	print("TUTUM geyik 1,9 sn mad=", g.mad)
	await temizle.call()
	# 3) yaralı kaçma (%60 ihtimal; 10 geyikte say)
	var kac := 0
	for i in 10:
		var h = _canli_yeni("Geyik", P + Vector2(40, 0), 1)
		h.vuruldu(int(float(h.D.hp) * 0.85), Vector2.RIGHT)
		if h.kacis > 0.0: kac += 1
		h.queue_free()
	print("TUTUM 10 yaralı geyikten kaçan ", kac)
	await temizle.call()
	# 4) güçlüden çekinme: Sv 20'de Çayır kurdu saldırmaz
	var sv0: int = env.sv
	env.sv = 20
	var w2 = _canli_yeni("Kurt", P + Vector2(50, 0), 1)
	await get_tree().create_timer(1.5).timeout
	print("TUTUM Sv20 kurt mad=", w2.mad, " uzaklık ", int(w2.position.distance_to(oyuncu.position)))
	env.sv = sv0
	await temizle.call()
	# 5) avcı-av: oyuncu uzakta, kurt tavşanı avlar
	var Q := P + Vector2(0, 0)
	var t1 = _canli_yeni("Tavşan", Q + Vector2(150, 0), 1)
	var w3 = _canli_yeni("Kurt", Q + Vector2(90, 0), 1)
	var dus0: int = toplama.dusenler.size()
	for i in 40:
		await get_tree().create_timer(0.2).timeout
		while konusma.visible: konusma._cik()
		if i == 0: print("TUTUM avcı başladı av=", w3.av == t1, " kurt mad=", w3.mad)
		if not is_instance_valid(t1) or t1.olu >= 0.0: break
	print("TUTUM av yakalandı=", (not is_instance_valid(t1)) or t1.olu >= 0.0, " kurt yiyor=", w3.yeme_t > 0.0, " yere düşen +", toplama.dusenler.size() - dus0)

func _ys_test(q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	oyuncu.hp_max = 99999.0; oyuncu.hp = 99999.0
	env.sv = 14
	zaman.gun = 6; zaman.dk = 1198.0; ys.sira = 6
	var v0: int = env.vio
	await get_tree().create_timer(2.0).timeout
	print("YS aktif ", ys.aktif(), " bekleyen ", ys.ATK.pend.size() if ys.ATK != null else -1, " dalga2 ", ys.ATK.w2 if ys.ATK != null else [])
	await get_tree().create_timer(2.5).timeout
	var L: Array = ys._canli()
	print("YS sahada ", L.map(func(c): return [c.tur, int(c.hp), int(c.D.dmg), c.position.distance_to(oyuncu.position)]))
	if q.contains("bekle"): return
	for tur_ in 3:
		for c in ys._canli(): c.vuruldu(99999, Vector2.RIGHT)
		await get_tree().create_timer(2.5).timeout
	print("YS bitti aktif ", ys.aktif(), " vio +", env.vio - v0, " sıradaki ", ys.sira, " sayı ", ys.sayi, " öldürülen ", ys.oldurulen, " ilan ", ys.ilan.text, " / ", ys.ilan_alt.text)

func _imza_test(_q: String) -> void:
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	oyuncu.hp_max = 99999.0; oyuncu.hp = 99999.0
	var bul := false
	for rr in range(2, 60):
		for an in 16:
			var q: Vector2 = oyuncu.position + Vector2(cos(an * TAU / 16.0), sin(an * TAU / 16.0)) * rr * 16.0
			var ok := true
			for o in [Vector2.ZERO, Vector2(60, 0), Vector2(-60, 0), Vector2(0, 60), Vector2(0, -60), Vector2(90, 10)]:
				if tile_at(q + o) != 0 or engel(q + o, 6.0, true): ok = false
			if ok:
				oyuncu.position = q; bul = true; break
		if bul: break
	print("IMZA çimen yeri ", bul)
	for k in ["Geyik", "Yaban domuzu", "Dikenli kirpi", "Engerek"]:
		for c in canlilari_ver(): c.queue_free()
		await get_tree().process_frame
		var a = _canli_yeni(k, oyuncu.position + Vector2(60, 0), 1)
		a.mad = true; a.imza_t = 0.5
		var gor := {}
		var h0: float = oyuncu.hp
		for i in 50:
			await get_tree().create_timer(0.1).timeout
			if not a.imza.is_empty(): gor[str(a.imza.tip)] = true
		print("IMZA ", k, " hamleler ", gor.keys(), " oyuncu hasar ", h0 - oyuncu.hp)
	for c in canlilari_ver(): c.queue_free()
	await get_tree().process_frame
	var w1 = _canli_yeni("Kurt", oyuncu.position + Vector2(50, 0), 2)
	var w2 = _canli_yeni("Kurt", oyuncu.position + Vector2(80, 10), 2)
	w1.mad = true; w2.mad = true
	await get_tree().create_timer(2.0).timeout
	var a1: float = (w1.position - oyuncu.position).angle(); var a2: float = (w2.position - oyuncu.position).angle()
	print("IMZA sürü açı farkı ", rad_to_deg(absf(angle_difference(a1, a2))), " uzaklıklar ", w1.position.distance_to(oyuncu.position), " ", w2.position.distance_to(oyuncu.position))

func _ders_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	env.sv = 8; env.vio_ekle(1000)
	var n := 0
	for i in harita_k.kesif.size():
		if int(bio_arr[i]) == 1 and n < 70:
			harita_k.kesif[i] = 1; n += 1
	var alp = alp_dugum()
	oyuncu.position = alp.position + Vector2(30, 10)
	dovus.liste(alp)
	print("DERS liste ", konusma.yazi.text.replace("\n", " | ").substr(0, 300))
	print("DERS seçenekler ", konusma.liste.map(func(c): return c.t))
	for c in konusma.liste.duplicate():
		if c.t == "Çift vuruş": konusma._sec(c)
	await get_tree().create_timer(0.5).timeout
	print("DERS açık ", dovus.acik(), " ", dovus.kutu.text.replace("\n", " | "), " vio ", env.vio)
	env.ekle("Demir kılıç", 1); env.el = env.kemer.find("Demir kılıç")
	for k in 9:
		var c = dovus.can_
		oyuncu.position = c.position + Vector2(-18, 0); oyuncu.st = oyuncu.st_max; oyuncu.atk_cd = 0.0; ozel.cd = 0.0
		ozel.bas(Vector2.RIGHT); await get_tree().create_timer(0.08).timeout; ozel.bas(Vector2.RIGHT)
		await get_tree().create_timer(0.6).timeout
		if not dovus.acik(): break
	print("DERS bitti ", not dovus.acik(), " öğrenildi ", kuzen.tanis.has("ders_double"), " sv xp ", env.xp if "xp" in env else -1)
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	kuzen.tanis["act2"] = true
	ult = 100.0
	for c in canlilari_ver(): c.queue_free()
	await get_tree().process_frame
	var g = _canli_yeni("Geyik", oyuncu.position + Vector2(30, 0), 7)
	g.D = g.D.duplicate(); g.hp = 5000.0; g.D.spd = 0.0
	print("DERS ulti hazır ", dovus.ulti_hazir(), " bar ", dovus.bar.visible)
	dovus.ulti()
	await get_tree().create_timer(1.2).timeout
	print("DERS ulti hasar ", 5000.0 - g.hp, " ult ", ult, " uzaklık ", g.position.distance_to(oyuncu.position), " r ", g.D.r)

func _ozel_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var P := oyuncu.position
	env.ekle("Demir kılıç", 1); env.el = env.kemer.find("Demir kılıç")
	var yeni = func() -> Node:
		for c in canlilari_ver(): c.queue_free()
		await get_tree().process_frame
		var a = _canli_yeni("Geyik", oyuncu.position + Vector2(22, 0), 9)
		a.D = a.D.duplicate(); a.hp = 5000.0; a.D.spd = 0.0
		oyuncu.st = 200.0; oyuncu.st_max = 200.0; oyuncu.atk_cd = 0.0; ozel.cd = 0.0
		return a
	# kapalı: çift tık normal vuruş
	var a = await yeni.call()
	ozel.bas(Vector2.RIGHT); await get_tree().create_timer(0.1).timeout; ozel.bas(Vector2.RIGHT)
	await get_tree().create_timer(0.4).timeout
	print("OZEL kapalı çift ", 5000.0 - a.hp)
	kuzen.tanis["act2"] = true
	a = await yeni.call()
	ozel.bas(Vector2.RIGHT); await get_tree().create_timer(0.1).timeout; ozel.bas(Vector2.RIGHT)
	await get_tree().create_timer(0.4).timeout
	print("OZEL çift kesik ", 5000.0 - a.hp)
	a = await yeni.call()
	ozel.bas(Vector2.RIGHT); await get_tree().create_timer(0.9).timeout; ozel.birak()
	await get_tree().create_timer(0.3).timeout
	print("OZEL güçlü ", 5000.0 - a.hp)
	a = await yeni.call()
	a.position = oyuncu.position + Vector2(110, 0)
	yetenekler["S1"] = true; oyuncu.bakis = Vector2.RIGHT; oyuncu._atil(Vector2.RIGHT); await get_tree().create_timer(0.1).timeout; ozel.bas(Vector2.RIGHT)
	await get_tree().create_timer(0.4).timeout
	print("OZEL takla vuruşu ", 5000.0 - a.hp)
	a = await yeni.call()
	ozel.bas(Vector2.RIGHT); await get_tree().create_timer(0.05).timeout
	var bek: float = ozel._sure()
	await get_tree().create_timer(bek).timeout; ozel.bas(Vector2.RIGHT)
	await get_tree().create_timer(0.36).timeout; ozel.bas(Vector2.RIGHT)
	await get_tree().create_timer(0.7).timeout
	print("OZEL ritim (normal + ters + ağır) ", 5000.0 - a.hp)

func _s2b_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	print("S2B ihtimal Demir kılıç ", krit_ihtimal("Demir kılıç"), " Mor kristal topuz ", krit_ihtimal("Mor kristal topuz"), " Taş kılıç ", krit_ihtimal("Taş kılıç"), " Tabanca ", krit_ihtimal("Tabanca"))
	var P := oyuncu.position
	for c in canlilari_ver(): c.queue_free()
	await get_tree().process_frame
	# savuşturma sonrası kritik
	env.ekle("Taş kılıç", 1); env.el = env.kemer.find("Taş kılıç")
	var a = _canli_yeni("Yaban domuzu", P + Vector2(18, 0), 1)
	a.set_meta("pc", true)
	var h0: float = a.hp
	oyuncu.atk_cd = 0.0; oyuncu.st = 100.0
	oyuncu.vur(Vector2(1, 0))
	print("S2B kritik hasar ", h0 - a.hp, " (Taş kılıç 12)")
	a.queue_free()
	await get_tree().process_frame
	# topuz kombo
	env.ekle("Taş topuz", 1); env.el = env.kemer.find("Taş topuz")
	var b = _canli_yeni("Geyik", P + Vector2(18, 0), 2)
	for i in 5:
		oyuncu.atk_cd = 0.0; oyuncu.st = 100.0
		var hb: float = b.hp
		oyuncu.vur(Vector2(1, 0))
		print("S2B topuz ", i, " hasar ", hb - b.hp, " kombo ", oyuncu.kombo)
		await get_tree().create_timer(0.3).timeout
	b.queue_free()
	# savaş çekici çevre
	env.ekle("Taş savaş çekici", 1); env.el = env.kemer.find("Taş savaş çekici")
	var c1 = _canli_yeni("Geyik", P + Vector2(20, 0), 3)
	var c2 = _canli_yeni("Geyik", P + Vector2(40, 10), 4)
	var g2: float = c2.hp
	for i in 3:
		oyuncu.atk_cd = 0.0; oyuncu.st = 100.0
		oyuncu.vur(Vector2(1, 0))
		await get_tree().create_timer(0.3).timeout
	print("S2B çekiç ikinciye ", g2 - c2.hp, " sersem ", c1.sersem)
	c1.queue_free(); c2.queue_free()
	await get_tree().process_frame
	# sapan ve bola
	env.ekle("Sapan", 1); env.ekle("Taş", 3); env.el = env.kemer.find("Sapan")
	var k1 = _canli_yeni("Keklik", P + Vector2(80, 0), 5)
	buyu.scd = 0.0
	oyuncu.vur(Vector2(1, 0))
	print("S2B sapan atış ", buyu.shots.map(func(x): return [x.p, x.v, x.left]), " hedef ", k1.position, " oyuncu ", oyuncu.position, " elde ", env.elde())
	await get_tree().create_timer(0.6).timeout
	print("S2B sapan keklik sersem ", k1.sersem, " taş ", env.adet("Taş"), " hp ", k1.hp)
	k1.queue_free()
	await get_tree().process_frame
	env.ekle("Bola", 1); env.el = env.kemer.find("Bola")
	var k2 = _canli_yeni("Geyik", P + Vector2(80, 0), 6)
	buyu.scd = 0.0
	oyuncu.vur(Vector2(1, 0))
	await get_tree().create_timer(0.6).timeout
	print("S2B bola yavaş ", k2.yavas)
	# ok seçimi ve bileme
	env.ekle("Basit ok", 3); env.ekle("Bakır ok", 3)
	env._canta_tik("Basit ok")
	print("S2B seçili ", buyu.secili_ok, " ok ", buyu._ok()[0])
	env.ekle("Odun yayı", 1); env.dayan["Odun yayı"] = 3
	print("S2B bileme ", bileme())

func _yay_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	env.ekle("Odun yayı", 1); env.ekle("Basit ok", 5); env.ekle("Alevli Bakır ok", 2)
	env.el = env.kemer.find("Odun yayı")
	print("YAY elde ", env.elde(), " tür ", env.elde_tur())
	for sn in 3:
		for c in canlilari_ver(): c.queue_free()
		await get_tree().process_frame
		var c1 = _canli_yeni("Yaban domuzu", oyuncu.position + Vector2(90, 0), 1)
		oyuncu.bakis = Vector2(1, 0)
		var h0: float = c1.hp
		oyuncu.vur(Vector2(1, 0))
		print("YAY ok uçuyor ", buyu.shots.size(), " ", buyu.shots.map(func(x): return [x.p, x.v]), " hedef ", c1.position, " oyuncu ", oyuncu.position, " scd ", buyu.scd)
		await get_tree().create_timer(0.1).timeout
		print("YAY 0.1 ", buyu.shots.map(func(x): return x.p), " ", c1.position)
		await get_tree().create_timer(0.2).timeout
		var h1: float = c1.hp
		await get_tree().create_timer(2.2).timeout
		print("YAY atış ", sn, " hasar ", h0 - h1, " etki ", c1.etkiler.keys(), " sonra ", h1 - c1.hp, " ok ", env.adet("Alevli Bakır ok"), "/", env.adet("Basit ok"), " dayanıklılık ", env.dayan.get("Odun yayı", -1))
	env.ekle("Alevli Taş kılıç", 1)
	env.el = env.kemer.find("Alevli Taş kılıç")
	for c in canlilari_ver(): c.queue_free()
	await get_tree().process_frame
	var c2 = _canli_yeni("Yaban domuzu", oyuncu.position + Vector2(18, 0), 2)
	oyuncu.vur(Vector2(1, 0))
	await get_tree().create_timer(0.2).timeout
	print("YAY kılıç etki ", c2.etkiler)
	var y0: int = env.adet("Basit ok")
	el_yapimi.bilinen["Basit ok"] = true
	for p in el_yapimi.R["Basit ok"].i: env.ekle(str(p[0]), int(p[1]))
	el_yapimi.yap("Basit ok")
	print("YAY yapım ", env.adet("Basit ok") - y0)

func _reis_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var k := "Tavşan"
	print("REIS gerek ", reis.gerek(k), " Kurt ", reis.gerek("Kurt"), " Geyik ", reis.gerek("Geyik"))
	reis.bc[k] = reis.gerek(k) - 1
	var c = _canli_yeni(k, oyuncu.position + Vector2(40, 0), 0)
	await get_tree().process_frame
	c.vuruldu(9999, Vector2.RIGHT)
	await get_tree().create_timer(1.0).timeout
	var r = reis._canli(k)
	print("REIS geldi ", r != null, " ", r.tur if r else "", " can ", r.hp if r else 0, " vuruş ", r.D.dmg if r else 0, " xp ", r.D.xp if r else 0)
	oyuncu.dokunulmaz = 0.0
	oyuncu.position = r.position + Vector2(30, 0)
	await get_tree().create_timer(3.5).timeout
	print("REIS halka ", reis.slamlar.size(), " can ", oyuncu.hp)
	r.vuruldu(99999, Vector2.RIGHT)
	await get_tree().create_timer(0.5).timeout
	print("REIS yenildi ", reis.bd, " sayaç ", reis.bc)

func _harita_test(_q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	var p0 := oyuncu.position
	for k in 40:
		oyuncu.position = p0 + Vector2(k * 40.0, sin(k * 0.4) * 120.0)
		await get_tree().process_frame
	oyuncu.position = p0
	var n := 0
	for q2 in yan.Q:
		if yan.var_mi(q2) and not yan.done.has(q2.id): n += 1
	print("HARITA yüzde ", harita_k.yuzde(), " yan görünür ", n, " kayit uzunluk ", harita_k.kayit().length())
	harita_k.ac()
	await get_tree().create_timer(1.0).timeout
	print("HARITA açık ", harita_k.acik(), " ", harita_k.bilgi.text)

func _ani_test(q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	await get_tree().create_timer(1.0).timeout
	while konusma.visible:
		konusma._cik(); await get_tree().create_timer(0.2).timeout
	ad_sevgili = "Elif"; ad_kahraman = "Can"
	var x0: int = env.xp if "xp" in env else 0
	if q.contains("gelis"):      # ACT 1 boyunca anılar ne zaman geliyor: görevler sırayla biter, seviye eşit artar, her görev 25 dakika sürer
		kayit.ana_gizle(); ogr.tz = 0; hud.visible = true
		await get_tree().create_timer(1.0).timeout
		print("GELIS basta ", basta, " konusma ", konusma.visible, " cine ", cine.acik, " uyanis ", uyanis.acik, " duraklı ", get_tree().paused, " ev ", ev.acik, " sahne ", sahne.acik)
		var son := 0.0
		var n := 0
		for i in ani.ZINCIR.size():
			gorev.bitenler.append(ani.ZINCIR[i])
			env.sv = 1 + int(35.0 * (i + 1) / ani.ZINCIR.size())
			for sn in 1500:
				son += 1.0
				ani._gez()
				if not ani.kuyruk.is_empty():
					ani.kuyruk.clear(); n += 1
					print("GELIS %d. anı, %d. görevden sonra (%s), %d dk, sv %d, %s" % [n, i + 1, ani.ZINCIR[i], int(son / 60), env.sv, ani.tur.values()[-1]])
		print("GELIS toplam ", n, " kalan ", ani.sonraki_a1() != null, " bos ", ani._bos(), " tus ", tus_kapali(), " tehlike ", ani._tehlike())
		ani.mems.erase("Yüzme dersi")
		ani.teklif_once(func(): print("GELIS söz bitti ", ani.mems.size()); get_tree().quit())
		while true:
			await get_tree().create_timer(0.3).timeout
			if ani.tam.acik:
				if ani.cur != null: print("GELIS oynuyor ", ani.A[ani.cur.i].n)
				ani.tam.t = 9.0; ani.tam._ileri()
	ani.getir(ani.sonraki_a1(), "quest")
	await get_tree().create_timer(1.5).timeout
	print("ANI açık ", ani.visible, " ", ani.ad_yazi.text, " | ", ani.metin.text.substr(0, 60), " | ", ani.dugme.text)
	for k in 6:
		if ani.cur == null: break
		ani._ileri(); await get_tree().create_timer(0.2).timeout
	print("ANI bitti ", ani.mems.keys(), " tür ", ani.tur)
	var i := 14 if q.contains("waffle") else (5 if q.contains("sahil") else 17)
	ani.izle(i)
	ani.cur.line = 1 if i != 5 else 0
	ani._satir()
	await get_tree().create_timer(1.2).timeout
	print("ANI izle ", ani.ad_yazi.text, " | ", ani.metin.text.substr(0, 80))

func bitenler_ekle(L: Array) -> void:
	for id in L:
		if not gorev.bitti(id): gorev.bitenler.append(id)

func _dz_test() -> void:
	await get_tree().create_timer(2.0).timeout
	print("DZ yakin ", konus_ya_da_istasyon(), " ", konusma.yazi.text.substr(0, 60))
	konusma._cik()
	await get_tree().create_timer(0.5).timeout
	print("DZ ikinci ", konus_ya_da_istasyon(), " ", konusma.yazi.text.substr(0, 60), " aktif ", gorev.aktif.id if gorev.aktif != null else "-")

func _balik_test(q: String) -> void:
	oyuncu.dokunulmaz = 9999.0
	# Çayır'da nehir kıyısı ara: oyuncunun çevresinde suya bakan kara karesi
	var P := oyuncu.position
	var bul := Vector2.ZERO
	var bd := 1e18
	var cx := int(P.x / T) - bx0
	var cy := int(P.y / T) - by0
	for y in range(maxi(1, cy - 150), mini(bh - 1, cy + 150)):
		for x in range(maxi(1, cx - 150), mini(bw - 2, cx + 150)):
			if tiles[y * bw + x] == 3 and tiles[y * bw + x - 1] <= 2:
				var p := Vector2((x + bx0 - 1) * T + 8, (y + by0) * T + 8)
				var dd := p.distance_squared_to(P)
				if dd < bd and not engel(p):
					bd = dd
					bul = p
	if q.contains("baliktest"):
		oyuncu.position = bul
		oyuncu.bakis = Vector2(1, 0)
		env.ekle("Olta")
		env.kemer[0] = "Olta"; env.el = 0; env.kemer_ciz()
		gorev._baslat(gorev.QI["N2"], "market", true)
		if konusma.visible: konusma._cik()
		balik.oto = true
		print("BALIK yer ", bul, " su_onde ", balik.su_onde(), " etkiles ", balik.etkiles())
	if q.contains("tuzaktest"):
		env.ekle("Tuzak"); env.ekle("Balık kapanı")
		env.kemer[0] = "Tuzak"; env.kemer[1] = "Balık kapanı"; env.el = 0; env.kemer_ciz()
		print("TUZAK kur ", balik.etkiles(), " ", tile_at(oyuncu.position))
		oyuncu.position = bul; oyuncu.bakis = Vector2(1, 0); env.el = 1
		print("TUZAK kapan ", balik.etkiles(), " sayi ", balik.tuzaklar.size())
		for t in balik.tuzaklar: t.t = 1.0
		await get_tree().create_timer(3.0).timeout
		for t in balik.tuzaklar: print("TUZAK av ", t.k, " ", t.tur, " ", t.got)
		print("TUZAK kapan al ", balik.etkiles(), " qc ", gorev.qc)
		print("TUZAK kayit ", JSON.stringify(balik.kayit()))
	if q.contains("gecetest"):
		zaman.dk = 1320.0
		await get_tree().create_timer(14.0).timeout
		var L := []
		for n in balik.gece_dugum: L.append([n.ad, int(n.position.distance_to(oyuncu.position))])
		print("GECE ", L, " bocek ", balik.bocek.size())
		if not balik.gece_dugum.is_empty():
			oyuncu.position = balik.gece_dugum[0].position + Vector2(0, 6)
			print("GECE koruyor ", balik.koruyor(oyuncu.position), " isikta ", zaman.isikta(oyuncu.position))

func _kir_test() -> void:
	var c0: Vector2i = insa.karo(oyuncu.position)
	for i in range(-3, 4):
		for c in [c0 + Vector2i(i, -3), c0 + Vector2i(i, 3), c0 + Vector2i(-3, i), c0 + Vector2i(3, i)]:
			insa.G1[c] = {k = 2, turn = false}
			insa._duvar_yenile(c)
	insa.avlu_hesapla()
	print("KIRTEST avlu=", insa.AVLU.size(), " ic=", insa.avluda(oyuncu.position))
	_canli_koy("Kurt", 6.0, 2.0)
	for c in nesneler.get_children():
		if c.get("tur") == "Kurt": c.mad = true
	for k in 20:
		await get_tree().create_timer(2.0).timeout
		var kr := 0
		for c in insa.G1: if insa.G1[c].get("kirik", false): kr += 1
		print("KIRTEST t=", k * 2, " hasar=", insa.HP.size(), " kirik=", kr, " avlu=", insa.AVLU.size(), " can=", oyuncu.hp)

func _canli_koy_yakin(k: String, min_kare: float) -> void:
	_canli_koy(k, min_kare, 2.0)

func _canli_koy(k: String, min_kare: float, aralik: float = 14.0) -> void:
	var D: Dictionary = canlilar[k]
	var land: Array = D.landTiles
	for deneme in 300:
		var p := oyuncu.position + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(min_kare, min_kare + aralik) * T
		if not land.has(float(tile_at(p))) or engel(p, 6.0):
			continue
		var d := p.distance_to(oyuncu.position)
		if d < min_kare * T or d > (min_kare + aralik) * T:
			continue
		var c := preload("res://scripts/canli.gd").new()
		c.oyun = self
		c.tur = k
		c.D = D
		c.position = p
		nesneler.add_child(c)
		return

## kritik vuruş (web v3.11; belge Silahlar › Kritik vuruş): normal hasarın %50 fazlası (Ölümcül vuruş ile %80); savuşturmayla sersemleyen canlıya
## ilk vuruş her zaman kritik. İhtimal = (seviye 2'den her seviye %0,2 + Keskin göz I %3 / II %6 + silahın kademesi × %1) × silah türü.
const KRIT_KADEME := [["Tunç", 1], ["Granit", 1], ["Meşe", 1], ["Ihlamur", 1], ["Demir", 2], ["Timsah", 2], ["Kızılağaç", 2], ["Söğüt", 2], ["Çelik", 3], ["Gümüş", 3], ["Kuvars", 3], ["Akçaağaç", 3], ["Huş", 3],
	["Kara çelik", 4], ["Ejder", 4], ["Obsidyen", 4], ["Kızıl sedir", 4], ["Kor odun", 4], ["Mor kristal", 5], ["Ametist", 5], ["Gece ağacı", 5], ["Işık ağacı", 5]]
const KRIT_ACT2 := ["Tabanca", "Pompalı", "Işın kılıcı", "Ateş asası", "Buz asası", "Yıldırım asası"]
## ulti çubuğu (web v122 ULT): isabet +1,5, özel vuruş +4, ritimli 2. +5, ritimli 3. +10, savuşturma +10
func ult_ekle(n: float) -> void:
	ult = minf(100.0, ult + n)

func krit_ihtimal(n: String) -> float:
	if n == "": return 0.0
	var tur := ""
	if env.G.tools.has(n): tur = str(env.G.tools[n].kind)
	elif kusanma.silah.has(n):
		var w: Dictionary = kusanma.silah[n]
		tur = "spear" if w.kind == "hunt" else (str(w.mace) if w.mace != null else "sword")
	var m := float({"bow": 1.5, "gun": 1.5, "spear": 1.2, "topuz": 1.1, "sword": 1.0, "staff": 0.8, "gurz": 0.6}.get(tur, 0.0))
	var t := 6 if KRIT_ACT2.has(n) else 0
	if t == 0:
		for k in KRIT_KADEME:
			if n.begins_with(str(k[0])):
				t = int(k[1]); break
	if m == 0.0 or t == 0: return 0.0
	var lv := maxf(0.0, (env.sv - 1) * 0.2)
	return (lv + (6.0 if sk("K4") else (3.0 if sk("H6") else 0.0)) + t) * m

func kritik(dm: int, n: String, a) -> int:
	var zorla: bool = a != null and a.has_meta("pc")
	if zorla: a.remove_meta("pc")
	var c := krit_ihtimal(n)
	if not zorla and (c <= 0.0 or randf() * 100.0 >= c): return dm
	var ex := maxi(1, int(round(dm * (0.8 if sk("H8") else 0.5))))
	if a != null:
		a.set_meta("krt", true)   # vuruldu() yazıyı ve darbeyi kritik gösterir
		for i in 10:
			var tt := randf() * TAU
			var sp := 60.0 + randf() * 80.0
			parca(a.position + Vector2(0, -8), Vector2(cos(tt) * sp, sin(tt) * sp - 30.0), 0.3, Color("#ff4a3a") if i % 2 else Color("#ffd040"))
	return dm + ex

func canli_oldu(k: String, c = null) -> void:
	if arena != null: return   # arenada hiçbir şey sayılmaz
	if ys != null and c != null and c.has_meta("ys"):
		ys.oldu(c)
		return
	if yan != null and yan.oldu(c): return
	if isler != null and isler.oldu(c): return
	if reis != null: reis.oldu(k, c)
	if c != null and c.ogr: ogr.yengec_oldu()
	if gorev: gorev.av(k)
	if almanak != null: almanak.avlandi(k, c)
	if basarim != null: basarim.oldurdu(k)
	if magara != null and c != null and c.cvb:
		magara.boss_oldu()

## web spawnAnimals/spawnIn (Çayır, BANIM[0]): 1,5 sn'de bir her türden istenen kadar (sürülerde sürü sayısı), oyuncudan 330–470 px
## uzakta, kendi zemininde ve Çayır'da doğar; 760 px'ten uzaklaşan silinir, gece canlısı gündüz 360 px'ten uzaksa gider.
## Kurt yalnız gece; Sv 1–5'te sahada en çok bir kurt ve tek başına; Yaban atı Sv 2'den; saldırganlar Kemal'in kampının yanında doğmaz.
func _dogur(dt: float) -> void:
	if magara.icinde or basta or cine.acik or arena != null: return
	dogum_t -= dt
	if dogum_t > 0.0: return
	dogum_t = 1.5
	var P: Vector2 = oyuncu.position
	var gece: bool = zaman.gece_mi()
	var hepsi := canlilari_ver()
	for c in hepsi:
		var d: float = c.position.distance_to(P)
		if c.has_meta("ders") or c.has_meta("gemi"): continue
		if insa.avluda(c.position) and not c.has_meta("avlu_bakildi"):
			c.queue_free()
			continue
		c.set_meta("avlu_bakildi", true)
		if c.has_meta("ys"): continue
		if d > 760.0 or (bool(c.D.get("night", false)) and not gece and d > 360.0):
			c.queue_free()
	var bio := bio_at(P)
	if not canli_liste.has(bio): return
	for L in canli_liste[bio]:
		var k: String = L[0]
		var want: int = int(L[1])
		if L[2] == "gece" and not gece: continue
		if L[2] == "sv2" and env.sv < 2: continue
		if L[2] == "sv10" and env.sv < 10: continue
		if L[2] == "sv6" and env.sv < 6: continue
		if L[2] == "sv6gun3" and ((env.sv < 6 and zaman.gun < 3) or (env.sv < 10 and _atici_var(k, hepsi))): continue
		_dogur_tur(k, want, hepsi, bio)

func _orman_test(q: String) -> void:
	await get_tree().create_timer(8.0).timeout
	for k2 in ["Engerek", "Dikenli kirpi", "Yaban domuzu", "Oklu kirpi"]:
		if q.contains(k2.to_lower().replace(" ", "")): _canli_koy_yakin(k2, 5.0)

## web rangedNear: sahada başka bir saldırgan atıcı varsa (Sv 10'dan önce) ikinci bir atıcı doğmaz
func _atici_var(haric: String, hepsi: Array) -> bool:
	for c in hepsi:
		if c.tur != haric and c.D.get("ranged", null) != null and c.D.temper == "saldırgan": return true
	return false

func _dogur_tur(k: String, want: int, hepsi: Array, bio: int = 0) -> void:
	var D: Dictionary = canlilar[k]
	var paket = D.get("pack", null)
	var ayni := []
	for c in hepsi:
		if c.tur == k and is_instance_valid(c) and not c.ders: ayni.append(c)
	if k == "Kurt" and env.sv <= 5 and not ayni.is_empty(): return
	var var_ := ayni.size()
	if paket != null:
		var pk := {}
		for c in ayni: pk[c.get_meta("pk", 0)] = true
		var_ = pk.size()
	if var_ >= want: return
	var land: Array = D.landTiles
	var Pp: Vector2 = oyuncu.position
	for deneme in 12:
		var p := Pp + Vector2.from_angle(rng.randf() * TAU) * (330.0 + rng.randf() * 140.0)
		if not land.has(float(tile_at(p))) or engel(p, 6.0) or bio_at(p) != bio: continue
		if int(D.aggro) > 0 and zaman.kampta(p): continue
		if insa.avluda(p): continue
		if not dogabilir(k, p): continue
		paket_no += 1
		var n := 1
		if paket != null:
			var lo: int = int(paket[0]); var hi: int = int(paket[1])
			if D.temper == "saldırgan":
				if env.sv < 4: hi = mini(hi, 2)
				elif env.sv < 7: hi = mini(hi, 3)
				if env.sv < 7: lo = mini(lo, 2)
			n = 1 if (k == "Kurt" and env.sv <= 5) else rng.randi_range(lo, hi)
		_canli_yeni(k, p, paket_no)
		var g := 0
		var m := 1
		while m < n and g < 40:
			g += 1
			var q := p + Vector2(rng.randf_range(-22, 22), rng.randf_range(-22, 22))
			if engel(q, 6.0) or not land.has(float(tile_at(q))) or bio_at(q) != bio: continue
			_canli_yeni(k, q, paket_no)
			m += 1
		return

## web LDEPTH: Kayalık, Kül ve Mor Kristal'de her karonun bir önceki biyomun sınırından uzaklığı (karo); oyun açılırken bir kez
var ldepth := PackedInt32Array()
func _ldepth_kur() -> void:
	var N := bw * bh
	ldepth.resize(N)
	ldepth.fill(0)
	var Q := PackedInt32Array()
	Q.resize(N)
	var n := 0
	for i in range(bw, N - bw):
		var b := int(bio_arr[i])
		if b < 3 or b > 5: continue
		ldepth[i] = 65535
		var c := b - 1
		if int(tiles[i]) != 3 and (int(bio_arr[i - 1]) == c or int(bio_arr[i + 1]) == c or int(bio_arr[i - bw]) == c or int(bio_arr[i + bw]) == c):
			ldepth[i] = 0
			Q[n] = i; n += 1
	var h := 0
	while h < n:
		var i := Q[h]; h += 1
		var b := int(bio_arr[i]); var d := ldepth[i] + 1
		for j in [i - 1, i + 1, i - bw, i + bw]:
			if j >= 0 and j < N and int(bio_arr[j]) == b and ldepth[j] > d:
				ldepth[j] = d
				Q[n] = j; n += 1

## web __plSpawnOK (belge ACT 1 › Kuşaklar; Bataklık'ın üç kuşağı; Orman doğma koşulları): bir canlı bu yerde, bu seviyede doğabilir mi.
## Kayalık/Kül/Kristal: [Giriş, Orta] kuşağında hangi seviyeden (null: hiç), Derin: her zaman. Bataklık: ana köprüye uzaklık (karo).
const BANDR := {3: {b = [45, 85], r = {"Yaban öküzü": [23, 0], "Kartal": [25, 23], "Vaşak": [null, 25], "Mağara ayısı": [null, null]}},
	4: {b = [30, 60], r = {"Kül cini": [36, 36], "Lav kertenkelesi": [36, 36], "Kor yarasası": [36, 36], "Ateş akrebi": [null, 36], "Kül kurdu": [null, 38], "Kara ejder": [null, null]}},
	5: {b = [25, 55], r = {"Kristal örümcek": [44, 0], "Işık engereği": [44, 0], "Gölge kurdu": [null, 45], "Kristal golem": [null, null]}}}
func dogabilir(k: String, p: Vector2) -> bool:
	if ada != 1: return true
	var lv: int = env.sv
	var b: Dictionary = kopru.ana()
	var d := p.distance_to(Vector2(b.cx, b.cy)) / T
	if k == "Oklu kirpi": return lv >= 14 or (lv >= 10 and d <= 100.0)
	var bi := bio_at(p)
	if bi >= 3 and bi <= 5:
		var R: Dictionary = BANDR[bi]
		if not R.r.has(k) or ldepth.is_empty(): return true
		var x := int(p.x / T) - bx0; var y := int(p.y / T) - by0
		if x < 0 or y < 0 or x >= bw or y >= bh: return true
		var dp := ldepth[y * bw + x]
		var band := 0 if dp <= int(R.b[0]) else (1 if dp <= int(R.b[1]) else 2)
		if band == 2: return true
		var v = R.r[k][band]
		return v != null and lv >= int(v)
	if bi != 2: return true
	var band2 := 0 if d <= 85.0 else (1 if d <= 150.0 else 2)
	if k == "Zehirli kurbağa": return band2 > 0 or lv >= 12
	if k == "Bataklık kurdu" or k == "Timsah": return band2 == 2 or (band2 == 1 and lv >= 20)
	return true

func _canli_yeni(k: String, p: Vector2, pk: int):
	var c := preload("res://scripts/canli.gd").new()
	c.oyun = self
	c.tur = k
	c.D = canlilar[k]
	c.position = p
	c.set_meta("pk", pk)
	nesneler.add_child(c)
	return c

var _canlilar: Array = []       # nesneler'deki canlılar; yalnız çocuk listesi değişince yeniden taranır
func canlilari_ver() -> Array:
	return _canlilar.filter(func(c): return is_instance_valid(c) and c.hp > 0)

# ------------------------------------------------------------------ ekrandaki yazılar ve göstergeler
var yardim_yazi: Label

## tuş yardımı güncel tuşlardan kurulur (Ayarlar → Kontroller'de değişince yeni tuşları gösterir)
func yardim_guncelle() -> void:
	if yardim_yazi == null: return
	var t := func(a): return Ayarlar.tus_adi(a).split(", ")[0]
	yardim_yazi.text = "%s%s%s%s / oklar: yürü · %s: koş · %s ya da sol tık: vur · %s: atıl · Sağ tık ya da %s: savuştur (basılı: gard) · %s: topla · %s: ye · %s: çanta · %s: el yapımı · %s: tarif kitabı · %s: yetenekler · %s: kemer · G: görevler · %s: karakter · %s: inşa · %s: bin · %s: köpekler · %s: harita · %s: işaret · %s: almanak · %s: ayarlar\nKol: sol çubuk yürü · L3 koş · X ya da RT vur · B atıl · LT savuştur · A topla · LB ye · Y kemer · Back çanta · Start el yapımı" % [
		t.call("yukari"), t.call("sol"), t.call("asagi"), t.call("sag"), t.call("kos"), t.call("vur"), t.call("atil"), t.call("savus"), t.call("topla"), t.call("ye"), t.call("canta"),
		t.call("el_yapimi"), t.call("kitap"), t.call("yetenek"), env.kemer_tuslari() if env != null else "1–5", t.call("karakter"), t.call("insa"), t.call("bin"), t.call("kopek"), t.call("harita"), t.call("isaret"), t.call("almanak"), t.call("ayarlar")]

func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var kutu := VBoxContainer.new()
	kutu.position = Vector2(12, 10)
	hud.add_child(kutu)
	can_cubugu = ProgressBar.new()
	can_cubugu.custom_minimum_size = Vector2(180, 14)
	can_cubugu.show_percentage = false
	can_cubugu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	can_cubugu.max_value = float(oyuncu_veri.hp)
	can_cubugu.value = float(oyuncu_veri.hp)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color("#5a2a26"); bg.border_color = Color("#0b0f0a"); bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#8fd46b")
	can_cubugu.add_theme_stylebox_override("background", bg)
	can_cubugu.add_theme_stylebox_override("fill", fg)
	kutu.add_child(can_cubugu)
	enerji_cubugu = ProgressBar.new()
	enerji_cubugu.custom_minimum_size = Vector2(180, 8)
	enerji_cubugu.show_percentage = false
	enerji_cubugu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	enerji_cubugu.max_value = 100.0
	enerji_cubugu.value = 100.0
	var ebg := StyleBoxFlat.new(); ebg.bg_color = Color("#22301c"); ebg.border_color = Color("#0b0f0a"); ebg.set_border_width_all(2)
	var efg := StyleBoxFlat.new(); efg.bg_color = Color("#9ad05a")
	enerji_cubugu.add_theme_stylebox_override("background", ebg)
	enerji_cubugu.add_theme_stylebox_override("fill", efg)
	enerji_cubugu.tooltip_text = "Enerji"
	kutu.add_child(enerji_cubugu)
	etki_yazi = RichTextLabel.new()
	etki_yazi.bbcode_enabled = true; etki_yazi.fit_content = true; etki_yazi.scroll_active = false
	etki_yazi.custom_minimum_size = Vector2(260, 0)
	etki_yazi.add_theme_font_size_override("normal_font_size", 12)
	etki_yazi.add_theme_color_override("font_outline_color", Color("#14100c")); etki_yazi.add_theme_constant_override("outline_size", 4)
	kutu.add_child(etki_yazi)
	silah_yazi = Label.new()
	_golge(silah_yazi)
	kutu.add_child(silah_yazi)
	var yardim := Label.new()
	yardim_yazi = yardim
	yardim_guncelle()
	yardim.add_theme_font_size_override("font_size", 12)
	_golge(yardim)
	yardim.add_theme_font_size_override("font_size", 12)
	kutu.add_child(yardim)
	yardim.position.y -= 4

func _golge(l: Label) -> void:
	l.add_theme_color_override("font_color", Color("#fff6dc"))
	l.add_theme_color_override("font_outline_color", Color("#14100c"))
	l.add_theme_constant_override("outline_size", 4)

func enerji_guncelle(v: float, mx: float, yorgun: bool) -> void:
	enerji_cubugu.max_value = mx
	enerji_cubugu.value = v
	(enerji_cubugu.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("#d8a84a") if yorgun else Color("#9ad05a")

## bir pencere ya da sahne açıkken savaş tuşları işlemez
func sk(id: String) -> bool:
	return yetenekler.has(id)

## oyun tuşları işlemez: ana menü, giriş, uyanış, anı sahnesi ve göstergelerin gizlendiği son yolculuk; bir de konuşmayı kapatan tuşun karesi
func tus_kapali() -> bool:
	return basta or not hud.visible or (cine != null and cine.acik) or (uyanis != null and uyanis.acik) or (ani != null and ani.tam != null and ani.tam.acik) or konusma.az_once()

## kahraman Hikâye yolundaki sandalın içinde mi (kendi gölgesi ve yansıması düşmez)
func sandalda() -> bool:
	return ogr != null and float(ogr.get("sefer") if ogr.get("sefer") != null else -1.0) >= 0.0

func pencere_acik() -> bool:
	return tus_kapali() or (kamp != null and kamp.acik()) or (yemek != null and yemek.acik()) or (gezgin != null and gezgin.acik()) or (ev != null and ev.acik) or (evcil != null and evcil.acik()) or (yan != null and yan.acik()) or (atolye != null and atolye.visible) or (sinan != null and sinan.visible) or (yetenek != null and yetenek.visible) or (karakter != null and karakter.visible) or sahne.acik or konusma.visible or istasyon.pencere.visible or pazar.pencere.visible or menu_acik() or env.canta.visible

func can_guncelle(hp: float, mx: float) -> void:
	can_cubugu.max_value = mx
	can_cubugu.value = hp
	var k := hp / mx
	var fg := can_cubugu.get_theme_stylebox("fill") as StyleBoxFlat
	fg.bg_color = Color("#8fd46b") if k > 0.5 else (Color("#f2b84b") if k > 0.25 else Color("#e8775a"))

func yazi(p: Vector2, metin: String, renk: Color, boy: int = 8) -> void:
	efekt.yazi(p, metin, renk, boy)

func parca(p: Vector2, v: Vector2, omur: float, renk: Color) -> void:
	efekt.parca(p, v, omur, renk)

# ------------------------------------------------------------------ küçük harita (sağ alt): ada, biyom renkleri, oyuncunun yeri
var kh_nokta: ColorRect
var kh_olcek := 0.0
func _kucuk_harita() -> void:
	var bio := Marshalls.base64_to_raw(harita.bio)
	bio_arr = bio
	if ada == 1: _ldepth_kur()
	var BR := [Color("#7fb04a"), Color("#3f7a3a"), Color("#6b7440"), Color("#8a8580"), Color("#5a3a36"), Color("#7a5aa8")]
	if ada == 2:
		BR = []
		for c in yerler2.bcol: BR.append(Color(c).darkened(0.25))
	var img := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	for y in bh:
		for x in bw:
			var i := y * bw + x
			var k := tiles[i]
			var c: Color
			if k == 4: c = Color("#2a6db0")
			elif k == 5 and ada == 2: c = Color("#5a5a66")
			elif k == 3 or k == 5: c = Color("#4a9ad8")
			elif k == 2: c = Color("#e6d39a")
			else: c = BR[mini(int(bio[i]), 5)]
			img.set_pixel(x, y, c)
	var tr := TextureRect.new()
	kh_resim = tr
	tr.texture = ImageTexture.create_from_image(img)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kh_olcek = 220.0 / float(bw)
	tr.custom_minimum_size = Vector2(bw, bh) * kh_olcek
	tr.size = tr.custom_minimum_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	var cer := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.05, 0.07, 0.05, 0.85); st.border_color = Color("#0b0f0a"); st.set_border_width_all(2)
	cer.add_theme_stylebox_override("panel", st)
	cer.add_child(tr)
	hud.add_child(cer)
	cer.grow_horizontal = Control.GROW_DIRECTION_BEGIN; cer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	kh_nokta = ColorRect.new()
	kh_nokta.color = Color("#ffd84a")
	kh_nokta.size = Vector2(4, 4)
	tr.add_child(kh_nokta)

func _process(_d: float) -> void:
	if ada == 1 and not (magara != null and magara.icinde): _kaya_kurtar(_d)
	if kh_nokta and oyuncu:
		if magara != null and magara.icinde:
			kh_nokta.position = magara.harita_nokta() - Vector2(2, 2)
		else:
			kh_nokta.position = oyuncu.position / float(T) * kh_olcek - Vector2(2, 2)

func _agac_yeri(ag, var_: bool) -> void:
	var k := Vector2i(int(ag.position.x) >> 5, int(ag.position.y) >> 5)
	if not agac_izgara.has(k): agac_izgara[k] = []
	if var_: agac_izgara[k].append(ag.position)
	else: agac_izgara[k].erase(ag.position)

## web treeChopped (v65): üç kesimde ağaç devrilir; 200–300 sn sonra aynı biyomda başka bir yerde yenisi büyür
func agac_devrildi(ag) -> void:
	if basarim != null: basarim.agac(str(ag.tur))
	for k in 14:
		parca(ag.position + Vector2(randf_range(-10, 10), -10 - randf() * 20), Vector2(randf_range(-20, 20), -20 - randf() * 30), 0.7, Color("#6a4426") if k % 2 else Color("#4a8a3a"))
	ag.visible = false
	_agac_yeri(ag, false)      # devrilen ağacın yerinde görünmez engel kalmaz
	var bio := Marshalls.base64_to_raw(harita.bio)
	var b0 := int(bio[int(ag.position.y / T) * bw + int(ag.position.x / T)])
	await get_tree().create_timer(rng.randf_range(float(toplama_veri.treeRegrow[0]), float(toplama_veri.treeRegrow[1]))).timeout
	for deneme in 400:
		var x := rng.randi_range(2, bw - 3)
		var y := rng.randi_range(2, bh - 3)
		var i := y * bw + x
		if tiles[i] > 1 or int(bio[i]) != b0:
			continue
		var p := Vector2(x * T + 8, y * T + 8)
		if p.distance_to(oyuncu.position) < 200.0:
			continue
		ag.position = p
		ag.kesim = 0
		ag.visible = true
		_agac_yeri(ag, true)
		return

# ------------------------------------------------------------------ Çayır'ın kişileri, kazan ve örsler
func _kisiler() -> void:
	kusanma = _json("res://data/kusanma.json")
	for y in kusanma.yuvalar: kusam[y[0]] = null
	kisi_veri = _json("res://data/kisiler_orman.json")
	kademe = kisi_veri.tier
	for r in kisi_veri.zirh: zirh_set[r] = true
	var tum: Array = toplama_veri.kisiler.duplicate()
	tum.append_array(kisi_veri.kisiler)
	for bf in ["bataklik", "kayalik", "kul", "kristal"]:
		var kb: Dictionary = _json("res://data/kisiler_%s.json" % bf)
		tum.append_array(kb.kisiler)
		kisi_veri.istasyonlar.append_array(kb.istasyonlar)
	tum.append(_json("res://data/evcil.json").davut)
	var PZ: Dictionary = _json("res://data/poyraz.json").koy
	tum.append({k = "trader", ad = "Gemici Poyraz", x = PZ.x, y = PZ.y, rol = "pz", resim = {f = "res://art/kisiler2x/kisi_trader_f.png", q = "res://art/kisiler2x/kisi_trader_q.png"}, portre = "res://art/kisiler2x/portre_trader.png"})
	for yq in _json("res://data/yan.json").yan:
		if yq.id == "ekin1": tum.append({k = "k_ekin", ad = yq.name, x = yq.x, y = yq.y, rol = "ek", resim = {f = yq.resim_f, q = yq.resim_q}, portre = yq.portre})
	if halat == null:
		halat = preload("res://scripts/halat.gd").new()
		add_child(halat)
		halat.kur(self)
	if ada == 1: tum.append(halat.tuncay_kisi())
	if ada == 2:
		# ikinci adada birinci adanın kişileri, kazanı ve örsleri yoktur (web v76 away); Barbaros indirdiği kıyıda gemisinin başında bekler
		var dz: Dictionary = {}
		for k in tum:
			if k.k == "denizci": dz = k.duplicate(true)
		var B: Dictionary = yerler2.barbaros
		dz.x = B.x; dz.y = B.y
		dz.enkaz = {x = B.bx, y = B.by}
		dz.tekne = {x = B.bx, y = B.by}
		tum = [dz]
		kisi_veri.istasyonlar = []
		for a in ["kazan", "ors", "ors2"]: toplama_veri.istasyon[a] = {x = -100000, y = -100000}
		# web v76/v77: Gökbilimci Yıldız Yüzen Kayalar'ın yüksek kayasında; ACT 2'de tarifler onun yanındaki kazanda öğrenilir
		act2 = preload("res://scripts/act2.gd").new()
		add_child(act2)
		act2.kur(self)
		tum.append_array(act2.kisiler())
		var Y: Dictionary = act2.usta("gok")
		toplama_veri.istasyon.kazan = {x = int(Y.x) + 42, y = int(Y.y) + 8}
	for st in kisi_veri.istasyonlar:
		if st.tur == "ates": continue
		istasyonlar.append(st)
		var o := Node2D.new()
		o.position = Vector2(st.x, st.y)
		o.draw.connect(_istasyon2_ciz.bind(o, st))
		nesneler.add_child(o)
	for k in tum:
		if k.has("enkaz"):
			var ek := Node2D.new()
			ek.position = Vector2(k.enkaz.x, k.enkaz.y)
			if k.has("tekne"): ek.set_meta("tekne", Vector2(k.tekne.x, k.tekne.y))
			ek.draw.connect(func(): kuzen.enkaz_ciz(ek))
			nesneler.add_child(ek)
			enkaz = ek
		if k.has("kulube"):
			var hk := Node2D.new()
			hk.position = Vector2(k.kulube.x, k.kulube.y)
			hk.draw.connect(_kulube_ciz.bind(hk))
			nesneler.add_child(hk)
		var n := preload("res://scripts/kisi.gd").new()
		n.kur(self, k)
		nesneler.add_child(n)
		kisiler.append(n)
		if act2 != null: act2.kisi_kuruldu(n)
	var I: Dictionary = toplama_veri.istasyon
	for a in [["kazan", I.kazan], ["ors", I.ors], ["ors", I.ors2]]:
		var o := Node2D.new()
		o.position = Vector2(a[1].x, a[1].y)
		o.set_meta("tur", a[0])
		o.draw.connect(_istasyon_ciz.bind(o))
		nesneler.add_child(o)
	for y in YAN_ESYA:
		for k in tum:
			if k.k != y[0]: continue
			var o := Node2D.new()
			o.position = Vector2(k.x, k.y) + y[2]
			o.set_meta("tur", y[1])
			o.draw.connect(_istasyon_ciz.bind(o))
			nesneler.add_child(o)
			esya_engel.append([o.position, y[3]])

## Avcı Doğan'ın saz damlı kulübesi ve kurutma ipi (web v425esya)
func _kulube_ciz(o: Node2D) -> void:
	_esya_ciz(o, "kulube", 9.0, 19.0)
	for r in [[20, -14, 1, 10, "#4a3018"], [20, -14, 8, 1, "#4a3018"], [22, -13, 2, 4, "#a8b8c0"], [25, -13, 2, 4, "#98a8b0"]]:
		o.draw_rect(Rect2(r[0], r[1], r[2], r[3]), Color(r[4]))

## kişinin eşyası: gölgesi ve ComfyUI çizimi (belge Sistemler › Kişilerin eşyaları); alt: çizimin tabanı, g: gölgenin yarı eni
func _esya_ciz(o: Node2D, ad: String, alt: float, g: float, renk := "") -> void:
	o.draw_set_transform(Vector2(0, alt - 2.0), 0.0, Vector2(1.0, 2.5 / g))
	o.draw_circle(Vector2.ZERO, g, Color(0, 0, 0, 0.25))
	o.draw_set_transform(Vector2.ZERO)
	if not _esya_resim.has(ad): _esya_resim[ad] = load("res://art/kisi_esya/%s.png" % ad)     # tutulmazsa bellekten atılır, beyaz çizilir
	var t: Texture2D = _esya_resim[ad] if renk == "" else _renkli_kazan(renk)
	o.draw_texture(t, Vector2(-floorf(t.get_width() / 2.0), alt - t.get_height()))

## kuzen cadıların kazanı: aynı çizim, iksiri kendi renginde
var _esya_resim := {}
var _kazanlar := {}
func _renkli_kazan(renk: String) -> Texture2D:
	if not _kazanlar.has(renk):
		var im: Image = (load("res://art/kisi_esya/kazan.png") as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var c := Color(renk)
		for y in im.get_height():
			for x in im.get_width():
				var q := im.get_pixel(x, y)
				if q.a > 0.0 and q.g > 0.47 and q.g > q.r + 0.157 and q.g > q.b + 0.078:
					var k := q.g / 0.863
					im.set_pixel(x, y, Color(minf(1.0, c.r * k), minf(1.0, c.g * k), minf(1.0, c.b * k), q.a))
		_kazanlar[renk] = ImageTexture.create_from_image(im)
	return _kazanlar[renk]

## kişilerin yanındaki eşyalar (tür: KISI_ESYA)
func _istasyon_ciz(o: Node2D) -> void:
	var E: Array = KISI_ESYA[o.get_meta("tur")]
	_esya_ciz(o, o.get_meta("tur"), E[0], E[1])

## çizimin tabanı, gölgesinin yarı eni
const KISI_ESYA := {"kazan": [9.0, 10.0], "ors": [4.0, 9.0], "ocak": [4.0, 11.0], "aski": [3.0, 5.0], "tezgah": [6.0, 15.0], "kukla": [4.0, 6.0], "tezgah2": [4.0, 10.0], "kereste": [4.0, 10.0]}
## kişinin yanında duran ve geçilmeyen eşya: kişi, çizim, kişiye göre yeri, engelin yarı eni ve yarı boyu (web)
const YAN_ESYA := [["market", "tezgah", Vector2(-16, -2), Vector2(11, 4)], ["smith", "ocak", Vector2(-20, -2), Vector2(7, 5)], ["durmus", "aski", Vector2(26, -1), Vector2(3, 3)],
	["alp", "kukla", Vector2(17, 0), Vector2(3, 3)], ["usta", "tezgah2", Vector2(18, 2), Vector2(10, 4)], ["usta", "kereste", Vector2(-20, -2), Vector2(10, 6)]]
var esya_engel: Array = []     # [yer, yarı boyut]

## web'in kuzen istasyonları (kazandan başkası kodla çizilmiş): ocak, örs, silah rafı, manken, tenteli tezgâh
func _istasyon2_ciz(o: Node2D, st: Dictionary) -> void:
	match str(st.tur):
		"kazan": _esya_ciz(o, "kazan", 9.0, 10.0, str(st.get("renk", "#7a4ad8")))
		"ocak": _esya_ciz(o, "ocak", 4.0, 11.0)
		"ors": _esya_ciz(o, "ors", 4.0, 9.0)
		"raf": _esya_ciz(o, "raf", 4.0, 10.0)
		"manken": _esya_ciz(o, "aski", 3.0, 5.0)
		"tezgah": _esya_ciz(o, _tente(str(st.get("renk", "#3f9a3a"))), 6.0, 15.0)

## bölge pazarcılarının tezgâhı: aynı çizim, tentesi kendi renginde
func _tente(renk: String) -> String:
	var ad := "tezgah" + renk
	if not _esya_resim.has(ad):
		var im: Image = (load("res://art/kisi_esya/tezgah.png") as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var c := Color(renk)
		for y in im.get_height() * 5 / 8:
			for x in im.get_width():
				var q := im.get_pixel(x, y)
				if q.a > 0.0 and q.r > 0.45 and q.g < 0.3 and q.b < 0.3:
					var k := q.r / 0.85
					im.set_pixel(x, y, Color(minf(1.0, c.r * k), minf(1.0, c.g * k), minf(1.0, c.b * k), q.a))
		_esya_resim[ad] = ImageTexture.create_from_image(im)
	return ad

# ------------------------------------------------------------------ özellikler, seviye puanları, kuşanma (web SPS, sv, ptsAt, capAt, EQUIP, armorMul)
const DUZ := {"hp": true, "st": true, "mana": true, "zirh": true}
## Kupa panosuna asılan mağara boss tılsımlarının kalıcı etkisi (belge Tarifler › İşe yarayan eşyalar)
const TILSIM := {"Kraliçe tılsımı": {dmg = 4.0}, "Çamur Ana muskası": {hpRe = 25.0}, "Dev yüreği tılsımı": {hp = 35.0},
	"Kor tacı tılsımı": {dmg = 6.0, zirh = 4.0}, "Işık Yutan kalbi tılsımı": {mana = 40.0, luck = 3.0}}
const TILSIM_R := {"Kraliçe tılsımı": "#b87aff", "Çamur Ana muskası": "#6a8a3a", "Dev yüreği tılsımı": "#c8c0b0", "Kor tacı tılsımı": "#ff7a2a", "Işık Yutan kalbi tılsımı": "#e8d8ff"}
var tilsimlar := {}          # panoya asılmış tılsımlar
func _taki(k: String) -> float:
	var t := 0.0
	for s in ["kolye", "yuzuk"]:
		var n = kusam.get(s, null)
		if n != null and kusanma.esya.has(n) and kusanma.esya[n].fx != null and kusanma.esya[n].fx.has(k): t += float(kusanma.esya[n].fx[k])
	for n in tilsimlar:
		if TILSIM.has(n) and TILSIM[n].has(k): t += float(TILSIM[n][k])
	return t

## r < 0: şimdiki puanla ve takıların etkisiyle; r ≥ 0: o puanla (önizleme, takısız)
func stat(k: String, r: int = -1) -> float:
	var v0 := _stat(k, r)
	if r < 0 and yemek != null: v0 *= yemek.kat(k)
	if k == "move" and r < 0 and kusam.get("govde", null) == "Meka zırh": v0 *= 1.12   # web v79: Meka zırh adımı %12 hızlandırır
	return v0

func _stat(k: String, r: int = -1) -> float:
	var S: Array = kusanma.sps[k]
	var v: float = float(S[0]) + float(S[1]) * float(r if r >= 0 else int(puan.get(k, 0)))
	if r >= 0: return v
	var p := _taki(k)
	if p == 0.0: return v
	if DUZ.has(k): return v + p
	if k == "luck": return v + p / 100.0
	return v * (1.0 + p / 100.0)

static func _ptl(L: int) -> int:
	return 0 if L <= 1 else (2 if L <= 10 else (3 if L <= 30 else 4))

func puan_toplam() -> int:
	var n := 0
	for i in range(2, env.sv + 1): n += _ptl(i)
	return n

func puan_bos() -> int:
	var t := 0
	for k in kusanma.spk: t += mini(int(kusanma.rmax), int(puan.get(k, 0)))
	return maxi(0, puan_toplam() - t)

func puan_tavan() -> int:
	return mini(int(kusanma.rmax), 1 + env.sv / 3)

func puan_ver(k: String) -> void:
	var r := int(puan.get(k, 0))
	if puan_bos() <= 0 or r >= int(kusanma.rmax) or r >= puan_tavan(): return
	puan[k] = r + 1
	if puan_ders < 2: puan_ders = 2
	oyuncu.yetenek_uygula()
	env._sv_ciz()

func savunma() -> int:
	var t := 0
	for s in kusam:
		var n = kusam[s]
		if n != null and kusanma.esya.has(n): t += int(kusanma.esya[n].def)
	if kesif != null:
		if kesif.usta("Giyim"): t += 5
		if kesif.usta("Zırh"): t += 5
	if bolge != null and oyuncu != null: t += bolge.savunma_ek()
	return t

func zirh_deger(r: int = -1) -> int:
	return int(round(stat("zirh", r))) + (30 if sk("D10") else (20 if sk("D7") else (12 if sk("D5") else (5 if sk("D2") else 0))))

## fiziksel hasar çarpanı: K / (K + savunma + zırh), K = 25 + 5 × bölge seviyesi (belge Sistemler › Savunma); ikinci adada K = 25
const BOLGE_SV := [1, 10, 18, 21, 34, 42]
func zirh_k() -> float:
	if ada == 2: return 25.0
	var b: int = int(magara.M.b) if magara != null and magara.icinde else bio_at(oyuncu.position)
	return 25.0 + 5.0 * float(BOLGE_SV[clampi(b, 0, 5)])

func zirh_carpan() -> float:
	var k := zirh_k()
	return k / (k + savunma() + zirh_deger())

func direnc(k: String) -> float:
	var t := 0.0
	for s in kusam:
		var n = kusam[s]
		if n != null and kusanma.esya.has(n) and kusanma.esya[n].res != null: t += float(kusanma.esya[n].res.get(k, 0.0))
	return minf(0.85, t)

func yuva_of(n: String) -> String:
	if kusanma.esya.has(n): return str(kusanma.esya[n].s)
	if kusanma.silah.has(n): return "silah"
	return ""

const FXL := {"hp": ["can", "+"], "st": ["enerji", "+"], "mana": ["mana", "+"], "zirh": ["zırh", "+"], "hpRe": ["can yenilenmesi", "+%"], "stRe": ["enerji yenilenmesi", "+%"], "dmg": ["hasar", "+%"], "move": ["hız", "+%"], "gather": ["toplama hızı", "+%"], "trade": ["satış fiyatı", "+%"], "luck": ["şans", "+%"]}
func esya_yazi(n) -> String:
	if n == null: return ""
	if kusanma.silah.has(n): return "%d hasar" % int(kusanma.silah[n].dmg)
	if not kusanma.esya.has(n): return ""
	var e: Dictionary = kusanma.esya[n]
	var P := []
	if int(e.def) > 0: P.append("+%d savunma" % int(e.def))
	if e.fx != null:
		for k in e.fx:
			if FXL.has(k): P.append("%s%s %s" % [FXL[k][1], str(e.fx[k]), FXL[k][0]])
	if e.res != null:
		for k in e.res: P.append("%s direnci %%%d" % [k, int(round(float(e.res[k]) * 100.0))])
	if int(e.mud) == 1: P.append("çamurda yavaşlamaz")
	var KR := {"Gaz maskesi": "bataklık gazını süzer", "Kürk yelek": "yüksek yamaçta üşütmez, Kayalık Dağ'da +10 savunma", "Serin pelerin": "kızgın zemin yakmaz"}
	if KR.has(n): P.append(KR[n])
	if int(e.lamp) == 1: P.append("ışık")
	return " · ".join(P) if not P.is_empty() else "+0 savunma"

func giy(n: String) -> void:
	var s := yuva_of(n)
	if s == "" or env.adet(n) <= 0: return
	if kusam.get(s, null) != null: cikar(s, true)
	env.eksilt(n)
	var i: int = env.kemer.find(n)
	if i >= 0 and env.adet(n) <= 0:
		env.kemer[i] = null
		env.kemer_ciz()
	kusam[s] = n
	env.mesaj("%s giyildi" % n)
	oyuncu.yetenek_uygula()

func cikar(s: String, sessiz := false) -> void:
	var n = kusam.get(s, null)
	if n == null: return
	kusam[s] = null
	env.ekle(n)
	if not sessiz: env.mesaj("%s çıkarıldı" % n)
	oyuncu.yetenek_uygula()

## örs kipinin ustası: {rol, b, ad} (web roleOf, tierW)
func usta_bilgi(k: String) -> Dictionary:
	if k == "smith": return {rol = "s", b = 0, ad = "Demirci Dursun"}
	if k == "durmus": return {rol = "a", b = 0, ad = "Zırhçı Durmuş"}
	for n in kisiler:
		if n.K.k == k and n.K.has("kuzen"): return {rol = n.K.rol, b = int(n.K.kuzen.b), ad = n.K.ad}
	return {}

## o kademeyi dövebilen en alttaki usta (web lowestFor)
func usta_adi(rol: String, t: int) -> String:
	if t <= 0: return "Zırhçı Durmuş" if rol == "a" else "Demirci Dursun"
	for u in kisi_veri.get("ustalar", []):
		if u.rol == rol and int(u.b) == mini(5, t): return "%s (%s)" % [u.ad, kisi_veri.biyomlar[int(u.b)]]
	return "?"

## Türkçe iyelik: Durdu'nun, Duran'ın, Yakut'un, Dursun'un
static func iyelik(ad: String) -> String:
	var sesli := ""
	for i in range(ad.length() - 1, -1, -1):
		if "aeıioöuü".contains(ad[i]):
			sesli = ad[i]
			break
	var ek: String = {"a": "ın", "ı": "ın", "e": "in", "i": "in", "o": "un", "u": "un", "ö": "ün", "ü": "ün"}.get(sesli, "in")
	if "aeıioöuü".contains(ad[ad.length() - 1]): ek = "n" + ek
	return ad + "'" + ek

## F: toplanacak bir şey yoksa yakındaki kişi (görev işi varsa önce o), kazan, örs ya da kişinin kendi hizmeti (web target sırası)
func konus_ya_da_istasyon() -> bool:
	if gemi_sav.f(): return true
	var p: Vector2 = oyuncu.position
	var yakin = null
	for n in kisiler:
		if n.visible and p.distance_to(n.position) < 30.0 and (yakin == null or p.distance_to(n.position) < p.distance_to(yakin.position)):
			yakin = n
	if iz.f():
		return true
	if gezgin.f():
		return true
	if isikci.f():
		return true
	if yan.f():
		return true
	if yakin != null and ogr.konus(yakin.K.k):
		return true
	if yakin != null and gorev.konus(gorev.g_of(yakin.K.k), _hizmet(yakin.K.k)):
		return true
	var I: Dictionary = toplama_veri.istasyon
	if p.distance_to(Vector2(I.kazan.x, I.kazan.y)) < 26.0:
		istasyon.ac("kazan")
		return true
	for st in istasyonlar:
		var r := 22.0 if st.tur == "kazan" else 18.0
		if p.distance_to(Vector2(st.x, st.y)) < r and st.has("sahip"):
			for n in kisiler:
				if n.K.k == st.sahip:
					return kuzen.konus(n, st.tur == "kazan")
	if p.distance_to(Vector2(I.ors.x, I.ors.y)) < 20.0:
		istasyon.ac("smith")
		return true
	if p.distance_to(Vector2(I.ors2.x, I.ors2.y)) < 18.0:
		istasyon.ac("durmus")
		return true
	if yakin != null:
		_konus(yakin)
		return true
	if kamp != null and kamp.f():
		return true
	if gecit.f():
		return true
	if halat != null and halat.f():
		return true
	if kuzen.enkaz_f():
		return true
	if kopru.f():
		return true
	if evcil.f():
		return true
	if insa.onar():
		return true
	if insa.yakit_koy():
		return true
	if yapi.kullan():
		return true
	return false

func _hizmet(k: String) -> Dictionary:
	match k:
		"witch": return {t = "Kazana bak", f = func(): istasyon.ac("kazan")}
		"smith": return {t = "Örse bak", f = func(): istasyon.ac("smith")}
		"durmus": return {t = "Örse bak", f = func(): istasyon.ac("durmus")}
		"market": return {t = "Pazara bak", f = func(): pazar.ac()}
	return {}

const SELAM := {"ekin": "Ateş sıcak, çay demde. Otur biraz evlat.", "market": "Hoş geldin! Tezgâhım yakında açılacak; satacak bir şeyin olursa unutma beni.", "alp": "Kılıcını hep elinin altında tut. Bu adada her çalının ardında bir diş vardır."}

func _konus(n) -> void:
	var K: Dictionary = n.K
	if kuzen.konus(n): return
	var por = load(K.portre) if K.portre != null else null
	match K.k:
		"witch":
			var ws := [{t = "Kazana bak", pri = true, f = func(): istasyon.ac("kazan")}]
			ws.append(kesif.secenek(K, por))
			var mk = ani.kiymik_secenegi()
			if mk != null: ws.append(mk)
			ws.append({t = "Sonra", kapat = true})
			konusma.ac(K.ad, por, "Kazanım hep kaynar evlat. Yeni bir şey bulduğunda gel; malzemelerini kazana atarsın, tarifi öğrenirsin.", ws)
		"smith":
			var ss := [{t = "Örse bak", pri = true, f = func(): istasyon.ac("smith")}]
			var bl := bileme()
			if not bl.is_empty(): ss.append({t = "Aşınan aletleri bile (%d Vio)" % int(bl.ucret), f = func(): bile(K, por)})
			ss.append({t = "Sonra", kapat = true})
			konusma.ac(K.ad, por, "Tarifini bildiğin aleti ve silahı örsümde döverim; malzemeyi sen getir, işçiliğimi ödersin.", ss)
		"durmus":
			konusma.ac(K.ad, por, "Zırh benim işim. Tarifini bildiğin zırhı malzemesi ve işçiliğiyle döverim.", [{t = "Örse bak", pri = true, f = func(): istasyon.ac("durmus")}, {t = "Sonra", kapat = true}])
		"market":
			konusma.ac(K.ad, por, "Hoş geldin! Silah, zırh, takı ve aletler dışında her şeyi alırım; eline geçmiş doğal malzemeleri ve tarifini bildiğin eşyaları da satarım.", [{t = "Pazara bak", pri = true, f = func(): pazar.ac()}, {t = "Sonra", kapat = true}])
		"alp":
			_konus_alp(K, por)
		_:      # Kemal: veda seçeneği olmadan hikâye seçeneği eklenmez (hikaye.gd ekle)
			konusma.ac(K.ad, por, SELAM.get(K.k, "Merhaba!"), [{t = "Hoşça kal", kapat = true}])

## bileme (belge Aletler › dayanıklılık): Dursun körelmiş aletleri yeniler; her biri değerinin onda biri (web GT.sharp ≈ satış değeri × 2,2 / 10)
func bileme() -> Dictionary:
	var L := []
	var u := 0
	for n in env.inv:
		if env.adet(n) <= 0 or not env.G.tools.has(n) or not env.dayan.has(n): continue
		if str(env.G.tools[n].kind) in ["staff", "gun"]: continue
		if int(env.dayan[n]) < int(env.G.tools[n].dur):
			L.append(n)
			u += maxi(1, int(round(pazar.taban(n) * 0.22)))
	return {} if L.is_empty() else {liste = L, ucret = u}

func bile(K: Dictionary, por) -> void:
	var b := bileme()
	if b.is_empty(): return
	if env.vio < int(b.ucret):
		konusma.ac(K.ad, por, "Bilemek %d Vio tutar evlat; sende %d var." % [int(b.ucret), env.vio], [{t = "Tamam", pri = true, kapat = true}])
		return
	env.vio_ekle(-int(b.ucret))
	for n in b.liste: env.dayan[n] = int(env.G.tools[n].dur)
	gorev.qc_ekle("sharp", b.liste.size())
	env.kemer_ciz()
	konusma.ac(K.ad, por, "[i](bileği taşında kıvılcımlar)[/i] İşte, hepsi ilk günkü gibi keskin: %s." % ", ".join(b.liste), [{t = "Teşekkürler", pri = true, kapat = true}])

## web talkAlp + v181: öğretici yokken atılma ve savuşturma dersleri Börü'den, ücretsiz
func _konus_alp(K: Dictionary, por) -> void:
	if ders.agac_bekliyor():
		ders.agac_iste()
		konusma.ac(K.ad, por, "Önce [b]yetenek ağacını[/b] aç evlat! [b]Y[/b]'ye bas.", [{t = "Tamam", pri = true, kapat = true}])
		return
	if ders.acik:
		konusma.ac(K.ad, por, "Kerevite odaklan evlat! Atıldığında, değmeden hemen önce [b]savuştur[/b]." if ders.mod == "parry" else "Kerevite odaklan evlat! Üstünde kırmızı [b]![/b] görünce yana [b]atıl[/b].", [{t = "Tamam", pri = true, kapat = true}])
		return
	if not yetenekler.has("S1"):
		konusma.ac(K.ad, por, "Hey evlat, sen hâlâ [b]atılmayı[/b] bilmiyorsun! Saldırının içinden yana kaçamayan bu adada uzun yaşamaz. Gel, kısa bir ders; benden, ücretsiz.", [{t = "Öğret", pri = true, f = func(): ders.basla("dodge")}, {t = "Sonra", kapat = true}])
		return
	if not yetenekler.has("P0"):
		konusma.ac(K.ad, por, "Kaçmayı biliyorsun ama [b]savuşturmayı[/b] bilmiyorsun evlat! Gel, kısa bir ders; benden, ücretsiz.", [{t = "Öğret", pri = true, f = func(): ders.basla("parry")}, {t = "Sonra", kapat = true}])
		return
	var L := ["Kılıcın keskin, nefesin derin olsun.", "Nötr hayvana bulaşırsan karşılık verir; zararsız olan kaçar, saldırgan olan seni arar.", "Zırhın varsa yaralar daha az acıtır. Postlardan giysi diktir."]
	var ch := [{t = "Kılıç nasıl yapılır?", f = func(): _alp_kilic(K, por)}]
	if ada == 1 and not kuzen.act2 and not ogr.acik(): ch.append(dovus.secenek(alp_dugum()))
	var gs = guc.secenek(K, por)
	if gs != null: ch.append(gs)
	if puan_toplam() > puan_bos(): ch.append({t = "Puanlarımı sıfırla", f = func(): _puan_sifirla_sor(K, por)})
	ch.append({t = "Hoşça kal", pri = true, kapat = true})
	konusma.ac(K.ad, por, L[randi() % L.size()], ch)

## verilen seviye puanları Vio karşılığı geri alınır: seviye × 50 (belge Sistemler › Seviye puanları)
func puan_sifir_ucret() -> int:
	return env.sv * 50

func _puan_sifirla_sor(K: Dictionary, por) -> void:
	var u := puan_sifir_ucret()
	if env.vio < u:
		konusma.ac(K.ad, por, "Bildiğini unutup baştan çalışmak emek ister evlat. Bu iş [b]%d Vio[/b]; sende %d var." % [u, env.vio], [{t = "Tamam", pri = true, kapat = true}])
		return
	konusma.ac(K.ad, por, "Verdiğin [b]%d puanın[/b] hepsini geri alırım, sen yeniden dağıtırsın. Yeteneklerin sende kalır. Ücreti [b]%d Vio[/b]." % [puan_toplam() - puan_bos(), u], [
		{t = "Sıfırla · %d Vio" % u, pri = true, f = func(): _puan_sifirla(K, por, u)},
		{t = "Vazgeç", kapat = true}])

func _puan_sifirla(K: Dictionary, por, u: int) -> void:
	if env.vio < u: return
	env.vio_ekle(-u)
	puan.clear()
	oyuncu.yetenek_uygula()
	env._sv_ciz()
	konusma.ac(K.ad, por, "Oldu. [b]%d puanın[/b] boşta; Karakter penceresinden ([b]C[/b]) yeniden ver." % puan_bos(), [{t = "Sağ ol", pri = true, kapat = true}])

func _alp_kilic(K: Dictionary, por) -> void:
	el_yapimi.bilinen["Taş kılıç"] = true
	konusma.ac(K.ad, por, "Bir sopa, dört keskin taş, iki ip ve bir çakmaktaşı. Tarifini kitabına yazdım; [b]Dursun[/b] örsünde döver. Kılıcı kemerine koyup eline alırsın.", [{t = "Anladım", pri = true, f = func(): _konus_alp(K, por)}])

func alp_dugum():
	for n in kisiler:
		if n.K.k == "alp": return n
	return null

func kamera_sinir() -> void:
	kamera.limit_left = bx0 * T; kamera.limit_top = by0 * T
	kamera.limit_right = (bx0 + bw) * T; kamera.limit_bottom = (by0 + bh) * T

## dünyanın rengi: mağaranın karanlığı × sahnenin tonu (sepya, gece)
func renk_guncelle() -> void:
	ortam.color = taban_renk * sahne_renk * (grafik.renk if grafik != null else Color.WHITE)

func sahne_rengi(c: Color) -> void:
	sahne_renk = c
	renk_guncelle()

## hikâye modu: açlık, hasar, karanlık ve saldırı yok (belge: Oyun akışı › Hikâye modu)
func sakin() -> bool:
	return zorluk == "hikaye"

## tehlike ayarı: alınan hasar ve açlık çarpanı (belge Sistemler › Zorluk)
func hasar_kat() -> float:
	return [0.6, 1.0, 1.4][tehlike]

func aclik_kat() -> float:
	return [0.7, 1.0, 1.2][tehlike]

func menu_acik() -> bool:
	return kayit != null and kayit.ic.visible

## karakterin kısa sözü başının üstünde (web bubble)
func balon(t: String, sure: float) -> void:
	balon_yazi.text = t
	balon_yazi.visible = true
	balon_yazi.reset_size()
	balon_t = sure

func _physics_process(dt: float) -> void:
	_dogur(dt)
	if balon_t > 0.0:
		balon_t -= dt
		var s: Vector2 = ev.bas_ustu() if ev != null and ev.acik else get_viewport().get_canvas_transform() * (oyuncu.position + Vector2(0, -40))
		balon_yazi.position = (s - Vector2(balon_yazi.size.x / 2.0, balon_yazi.size.y + 6.0)).round()
		if balon_t <= 0.0: balon_yazi.visible = false
	# çantanın üstüne yürüyünce her şey geri gelir
	for m in mezarlar.duplicate():
		if m.p.distance_to(oyuncu.position) < 14.0 and not oyuncu.bayildi:
			var n := 0
			for k in m.inv:
				env.ekle(k, int(m.inv[k])); n += int(m.inv[k])
			env.vio_ekle(int(m.vio))
			for i in 16: parca(m.p + Vector2(0, -4), Vector2(randf_range(-25, 25), -20 - randf() * 40), 0.7, Color("#c9a0ff") if i % 2 else Color.WHITE)
			env.mesaj("Eşyalarını geri aldın: %d malzeme%s" % [n, (", %d Vio" % int(m.vio)) if int(m.vio) > 0 else ""])
			m.dugum.queue_free()
			mezarlar.erase(m)

# ------------------------------------------------------------------ bayılma (web faint, deathDrop, deathTalk; belge: Hayatta kalma › Bayılma)
## taşıdığın her yığının (aletler ve kurulabilir yapılar hariç) %20'si ve Vio'nun %20'si gider (ilk gece hiçbir şey gitmez);
## kalanı düştüğün yerde bir çantada kalır (kurukafa). Kumsalda can %50 ile uyanırsın; Kemal seni bulduğunu anlatır.
const KEMAL_ALAY := ["Gece karanlıktır evlat, öğreneceksin bunları! Sabah seni burada, yüzüstü buldum.", "Yine mi? Gece karanlıktır evlat! Ateşin ya da meşalen yoksa karanlıkta durmayacaksın.", "Hah, bizim gece kuşu uyanmış! Karanlıkta ışıksız gezilmez evlat, kaç kere söyleyeceğim?", "Seni yine taşıdım buraya. Gece karanlıktır, karanlık da açtır. Meşalesiz çıkma!"]
var ilk_gece_bayilma := true
func bayil(sebep: String) -> void:
	if oyuncu.bayildi: return
	if Hile.tanri and sebep != "gece":
		oyuncu.hp = oyuncu.hp_max
		return
	if sahne.acik: sahne._bitir()   # yarım kalan sahnenin kamerası ve bantları bayılınca asılı kalmaz
	if basarim != null: basarim.bayildi()
	if soguk != null: soguk.sifirla()
	guc.bayildi(); bolge.sifirla()
	if kopek != null: kopek.ekle("karanlik" if sebep == "gece" else "bayil", "mor ışık" if sebep == "gece" else (sebep if sebep != "" else "bilinmiyor"))
	get_tree().create_timer(2.5).timeout.connect(func(): ani.olay("faint"))
	if reis != null: reis.bayildi()   # web v318: bayılınca %60 bir anı
	oyuncu.bayildi = true
	oyuncu.etkiler.clear(); etki_yazi.text = ""; oyuncu.itme = Vector2.ZERO      # zehir, yanık ve kanama uyanınca sürmez
	oyuncu.rotation = PI / 2
	var gece := sebep == "gece"
	var kayip := 0.0 if zaman.ilk_gece() else (0.1 if env.adet("Deri çanta") > 0 else (0.15 if env.adet("Kenevir torba") > 0 else 0.2))   # Deri çanta %10, Kenevir torba %15
	var torba := "Deri çantan" if env.adet("Deri çanta") > 0 else ("Kenevir torban" if env.adet("Kenevir torba") > 0 else "")
	var yer: Vector2 = oyuncu.position
	if magara.icinde: yer = Vector2(magara.M.kapi.x, float(magara.M.kapi.y) + 30.0)
	var m := {p = yer, inv = {}, vio = 0}
	var gitti := 0
	for n in env.inv.keys():
		var q: int = env.adet(n)
		if q <= 0 or toplama_veri.tools.has(n) or n == "Taş kılıç" or (el_yapimi.R.has(n) and el_yapimi.R[n].place) or n == "Kaba meşale" or n == "Meşale":
			continue
		var l := int(round(q * kayip))
		gitti += l
		if q - l > 0: m.inv[n] = q - l
		env.eksilt(n, q)
	var lv := int(round(env.vio * kayip))
	m.vio = env.vio - lv
	env.vio_ekle(-env.vio)
	var cantali: bool = not m.inv.is_empty() or int(m.vio) > 0
	if cantali:
		var d := Node2D.new()
		d.position = yer
		d.draw.connect(_mezar_ciz.bind(d))
		nesneler.add_child(d)
		m.dugum = d
		mezarlar.append(m)
	await get_tree().create_timer(1.2).timeout
	if magara.icinde: magara._cik(true, true)
	for c in canlilari_ver(): c.queue_free()
	oyuncu.rotation = 0
	oyuncu.position = Vector2(harita.spawn.x, harita.spawn.y)
	oyuncu.hp = round(oyuncu.hp_max * 0.5)
	can_guncelle(oyuncu.hp, oyuncu.hp_max)
	env.tokluk = maxf(env.tokluk, 30.0)
	kamera.reset_smoothing()
	oyuncu.bayildi = false
	await get_tree().create_timer(1.6).timeout
	var ne := ""
	if gece:
		ne = "Gece karanlıktır evlat, öğreneceksin bunları! Sabah seni kıyıda baygın buldum. Mor bir ışık mı? …Karanlıkta bir şey var, ışıktan korkar. Ya bir ateşin yanında kal ya da meşalen elinde olsun." if ilk_gece_bayilma else KEMAL_ALAY.pick_random()
		ilk_gece_bayilma = false
	else:
		ne = "Kıyıda baygın yatıyordun evlat, dalgalar seni yine bana getirdi."
	if cantali:
		ne += " Çantan ve Vio'ların [b]düştüğün yerde[/b] kaldı; git, kalanını geri al."
		if gitti > 0 or lv > 0:
			var pay := "%%%d%s" % [roundi(kayip * 100.0), (", %d Vio" % lv) if lv > 0 else ""]
			ne += (" %s sağlam çıkmış, az şey gitmiş (%s)." % [torba, pay]) if torba != "" else (" Bir kısmı çoktan gitmiş (%s)." % pay)
	if kayip == 0.0: ne += " Neyse ki çantana kimse dokunmamış; ama bir dahaki gece bu kadar şanslı olmayabilirsin."
	var K: Dictionary = toplama_veri.kisiler[0]
	konusma.ac(K.ad, load(K.portre), ne, [{t = ("Öğrendim, öğrendim…" if gece and not ilk_gece_bayilma else ("Gidip alacağım" if cantali else "Anladım")), pri = true, kapat = true}])

func _mezar_ciz(d: Node2D) -> void:
	var px := func(x: float, y: float, w: float, h: float, c: Color): d.draw_rect(Rect2(x, y, w, h), c)
	d.draw_set_transform(Vector2(0, 3), 0, Vector2(8, 2.5)); d.draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.25)); d.draw_set_transform(Vector2.ZERO)
	px.call(-7, 0, 6, 2, Color("#e8e0d0")); px.call(1, 1, 6, 2, Color("#d8d0c0")); px.call(-8, -1, 2, 4, Color("#f4ecdc")); px.call(6, 0, 2, 4, Color("#f4ecdc"))
	px.call(-3, -8, 7, 6, Color("#f4ecdc")); px.call(-2, -9, 5, 1, Color("#f4ecdc")); px.call(-2, -6, 2, 2, Color("#2a1f2a")); px.call(1, -6, 2, 2, Color("#2a1f2a"))
	px.call(0, -3, 1, 1, Color("#2a1f2a")); px.call(-2, -2, 5, 1, Color("#d8d0c0"))

# ------------------------------------------------------------------ kayıt: oyunun durumu
func _durum_al() -> Dictionary:
	var p: Vector2 = oyuncu.position
	if magara.icinde: p = Vector2(magara.M.kapi.x, float(magara.M.kapi.y) + 24.0)
	var G = gorev
	var ak = null
	if G.aktif != null: ak = G.aktif if G.aktif.has("filler") else G.aktif.id
	if kamp != null: kamp.hepsini_pisir()
	var mz := []
	for m in mezarlar: mz.append({x = m.p.x, y = m.p.y, inv = m.inv, vio = m.vio})
	return {
		oyuncu = {x = p.x, y = p.y, hp = oyuncu.hp},
		env = {inv = env.inv, kemer = env.kemer, el = env.el, tokluk = env.tokluk, dayan = env.dayan, gorulen = env.gorulen.keys(), vio = env.vio, xp = env.xp, sv = env.sv, aclik_dedi = env.aclik_dedi},
		tarifler = el_yapimi.bilinen.keys(), verilen = el_yapimi.verilen.keys(), ogretici = ogr.kayit(),
		gorev = {aktif = ak, b = G.b, bitenler = G.bitenler, kills = G.kills, qc = G.qc, biyomlar = G.biyomlar.keys(), dovulen = G.dovulen.keys(), dersler = G.gorulen_dersler},
		mesale = {ts = mesale.ts, yaniyor = mesale.yaniyor, yanma = mesale.yanma},
		magara = magara.kayit(), magaralar = magara.kayit2(),
		zaman_oyun = {dk = zaman.dk, gun = zaman.gun, mesale_verildi = zaman.mesale_verildi, ilk_bayilma = ilk_gece_bayilma},
		yetenekler = ders.kayit_yetenek(), dl_agac = dl_agac, kuzen = kuzen.tanis.keys(), kusam = kusam, puan = puan, puan_ders = puan_ders, yapi = yapi.kayit(), insa = insa.kayit(), evcil = evcil.kayit(), kopru = kopru.kayit(), gecit = gecit.kayit(), kesif = harita_k.kayit(), buyu = buyu.kayit(), ys = ys.kayit(), alm = almanak.kayit(), bsr = basarim.kayit(), kdef = kesif.kayit(), gizli = gizli.kayit(), isler = isler.kayit(), ist = ist.kayit(), hava = hava.kayit(), usume = soguk.kayit(), guc = guc.kayit(), bolge = bolge.kayit(), ozk = ozel_kaynak.kayit(), yemek = yemek.kayit(), kamp = kamp.kayit(), sise = sise.kayit(), v330dev = yazilimci.kayit(), dlog = kopek.kayit(), v322 = kademe_k.kayit(), halat = halat.kayit(), tlsm = tilsimlar.keys(), isr = isaret.kayit(), ani = ani.kayit(), reis = reis.kayit(), dovus = dovus.kayit(), balik = balik.kayit(), ciftlik = ciftlik.kayit(), poyraz = poyraz.kayit(), gezgin = gezgin.kayit(), isikci = isikci.kayit(), hikaye = hikaye.kayit(), izler = iz.kayit(), yan = yan.kayit(), camur_dedi = camur_dedi,
		mezarlar = mz, kahraman = gorunus, sevgili = sevgili, zorluk = zorluk, tehlike = tehlike, adlar = {kahraman = ad_kahraman, sevgili = ad_sevgili}}

## iki ada: kaydın üst düzeyi hep Yıldızsız Ada'nın yerel durumudur, ikinci adanınki "ada2"de durur (web: d.i2); ada = şu an nerede
func durum_al() -> Dictionary:
	var d := _durum_al()
	var yerel := {x = d.oyuncu.x, y = d.oyuncu.y}
	for k in ADA_YEREL: yerel[k] = d[k]
	if ada == 2:
		d.ada2 = yerel
		d.oyuncu.x = ada_diger.get("x", harita.spawn.x); d.oyuncu.y = ada_diger.get("y", harita.spawn.y)
		for k in ADA_YEREL:
			if ada_diger.has(k): d[k] = ada_diger[k]
			else: d.erase(k)
	elif not ada_diger.is_empty():
		d.ada2 = ada_diger
	d.ada = ada
	return d

## adalar arası geçiş (web travel): kaydet, sahneyi öbür adayla yeniden kur
var gecis_ekrani: Control
func seyahat(to: int, how: String) -> void:
	if to == ada: return
	var d := durum_al()
	d.ada = to
	d.varis = how
	d.zaman = Time.get_unix_time_from_system()
	d.surum = SURUM
	var f := FileAccess.open(Kayit.yol("oto"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d)); f.close()
	var k := CanvasLayer.new(); k.layer = 20; add_child(k)
	var r := ColorRect.new(); r.color = Color("#07060c"); r.set_anchors_preset(Control.PRESET_FULL_RECT); k.add_child(r)
	var l := Label.new(); l.text = ("Yüzen Kayalar" if to == 2 else "Yıldızsız Ada") + " · yükleniyor…"; l.set_anchors_preset(Control.PRESET_CENTER)
	l.add_theme_font_size_override("font_size", 20); l.add_theme_color_override("font_color", Color("#e0d0ff")); l.position = Vector2(-120, -12); k.add_child(l)
	Kayit.bekleyen = d
	Kayit.dogrudan = true
	get_tree().paused = false
	(func(): get_tree().reload_current_scene()).call_deferred()

func gorunus_uygula(L: Dictionary) -> void:
	gorunus = L
	oyuncu.spr.texture = Karakter.sayfa(L)

func durum_yukle(d: Dictionary) -> void:
	if d.has("kahraman"): gorunus_uygula(d.kahraman)
	if d.has("sevgili"): sevgili = d.sevgili
	zorluk = str(d.get("zorluk", "normal"))
	tehlike = clampi(int(d.get("tehlike", 1)), 0, 2)
	var ad: Dictionary = d.get("adlar", {})
	ad_kahraman = str(ad.get("kahraman", "")); ad_sevgili = str(ad.get("sevgili", ""))
	if d.get("yeni", false): return
	var dd: Dictionary = d.get("ada2", {})
	if ada == 2:
		ada_diger = {x = d.get("oyuncu", {}).get("x", 0.0), y = d.get("oyuncu", {}).get("y", 0.0)}
		for k in ADA_YEREL:
			if d.has(k): ada_diger[k] = d[k]
		d = d.duplicate()
		d.oyuncu = d.get("oyuncu", {}).duplicate()
		d.oyuncu.x = dd.get("x", harita.spawn.x); d.oyuncu.y = dd.get("y", harita.spawn.y)
		for k in ADA_YEREL:
			if dd.has(k): d[k] = dd[k]
			else: d.erase(k)
	else:
		ada_diger = dd
	var o: Dictionary = d.get("oyuncu", {})
	if o.has("x"): oyuncu.position = Vector2(o.x, o.y)
	var e: Dictionary = d.get("env", {})
	env.inv = {}
	for k in e.get("inv", {}): env.inv[k] = int(e.inv[k])
	var km: Array = e.get("kemer", [])
	env.kemer.resize(clampi(km.size(), 5, 12)); env.kemer.fill(null)     # boyunu yetenekler yüklenince kemer_boyu düzeltir
	for i in mini(env.kemer.size(), km.size()): env.kemer[i] = km[i]
	env.el = int(e.get("el", -1))
	env.tokluk = float(e.get("tokluk", env.tokluk)); env.aclik_dedi = bool(e.get("aclik_dedi", false))
	env.dayan = {}
	for k in e.get("dayan", {}): env.dayan[k] = float(e.dayan[k])
	env.gorulen = {}
	for k in e.get("gorulen", []): env.gorulen[k] = true
	env.sv = int(e.get("sv", 1)); env.xp = int(e.get("xp", 0))
	env.vio = 0; env.vio_ekle(int(e.get("vio", 0)))
	env._sv_ciz()
	env.kemer_ciz()
	el_yapimi.bilinen = {}
	for k in d.get("tarifler", []): el_yapimi.bilinen[k] = true
	el_yapimi.verilen = {}
	for k in d.get("verilen", []): el_yapimi.verilen[k] = true
	ogr.yukle(d.get("ogretici", {}))
	var g: Dictionary = d.get("gorev", {})
	var G = gorev
	G.bitenler = g.get("bitenler", [])
	G.kills = {}
	for k in g.get("kills", {}): G.kills[k] = int(g.kills[k])
	G.qc = {}
	for k in g.get("qc", {}): G.qc[k] = int(g.qc[k])
	G.biyomlar = {}
	for k in g.get("biyomlar", [0]): G.biyomlar[int(k)] = true
	G.dovulen = {}
	for k in g.get("dovulen", []): G.dovulen[k] = true
	G.gorulen_dersler = g.get("dersler", [])
	G.b = g.get("b", {})
	var ak = g.get("aktif", null)
	if ak is Dictionary: G.aktif = ak
	elif ak is String and G.QI.has(ak): G.aktif = G.QI[ak]
	else: G.aktif = null
	G.yenile()
	var ms: Dictionary = d.get("mesale", {})
	mesale.ts = ms.get("ts", null)
	mesale.yaniyor = bool(ms.get("yaniyor", false))
	mesale.yanma = ms.get("yanma", {})
	var mg: Dictionary = d.get("magara", {})
	magara.yukle(mg, d.get("magaralar", {}))
	var z: Dictionary = d.get("zaman_oyun", {})
	zaman.dk = float(z.get("dk", 360.0)); zaman.gun = int(z.get("gun", 1))
	zaman.mesale_verildi = bool(z.get("mesale_verildi", false))
	ilk_gece_bayilma = bool(z.get("ilk_bayilma", true))
	for m in d.get("mezarlar", []):
		var dg := Node2D.new()
		dg.position = Vector2(m.x, m.y)
		dg.draw.connect(_mezar_ciz.bind(dg))
		nesneler.add_child(dg)
		mezarlar.append({p = dg.position, inv = m.inv, vio = int(m.vio), dugum = dg})
	yetenekler = {}
	for k in d.get("yetenekler", []): yetenekler[k] = true
	dl_agac = bool(d.get("dl_agac", false))
	kuzen.tanis = {}
	for k in d.get("kuzen", []): kuzen.tanis[k] = true
	var ks: Dictionary = d.get("kusam", {})
	for s in kusam: kusam[s] = ks.get(s, null)
	puan = {}
	var pd: Dictionary = d.get("puan", {})
	for k in pd: puan[k] = int(pd[k])
	puan_ders = int(d.get("puan_ders", 2 if env.sv > 1 else 0))
	yapi.yukle(d.get("yapi", {}))
	evcil.yukle(d.get("evcil", {}))
	kopru.yukle(d.get("kopru", []))
	gecit.yukle(d.get("gecit", false))
	harita_k.yukle(d.get("kesif", ""))
	buyu.yukle(d.get("buyu", {}))
	ys.yukle(d.get("ys", {}))
	hava.yukle(d.get("hava", {}))
	soguk.yukle(d.get("usume", 0))
	guc.yukle(d.get("guc", {}))
	bolge.yukle(d.get("bolge", {}))
	ozel_kaynak.yukle(d.get("ozk", {}))
	yemek.yukle(d.get("yemek", {}))
	kamp.yukle(d.get("kamp", []))
	sise.yukle(d.get("sise", {}))
	yazilimci.yukle(d.get("v330dev", 0))
	kopek.yukle(d.get("dlog", {}))
	kademe_k.yukle(d.get("v322", {}))
	halat.yukle(d.get("halat", []))
	almanak.yukle(d.get("alm", {}))
	basarim.yukle(d.get("bsr", {}))
	kesif.yukle(d.get("kdef", {}))
	gizli.yukle(d.get("gizli", {}))
	isaret.yukle(d.get("isr", []))
	tilsimlar = {}
	for n in d.get("tlsm", []): tilsimlar[str(n)] = true
	if d.has("ist"): ist.yukle(d.ist)
	else: ist.yukle({a = float(d.get("sure", 0))})   # eski kayıt: aktif süre eski oyun süresiyle başlar, menü süresi 0
	ani.yukle(d.get("ani", {}))
	reis.yukle(d.get("reis", {}))
	dovus.yukle(d.get("dovus", {}))
	balik.yukle(d.get("balik", {}))
	ciftlik.yukle(d.get("ciftlik", {}), kuzen.tanis.has("ekin_gitti"))
	poyraz.yukle(d.get("poyraz", {}))
	gezgin.yukle(d.get("gezgin", {}))
	isikci.yukle(d.get("isikci", {}))
	hikaye.yukle(d.get("hikaye", {}))
	iz.yukle(d.get("izler", []))
	yan.yukle(d.get("yan", {}))
	isler.yukle(d.get("isler", {}))
	camur_dedi = bool(d.get("camur_dedi", false))
	insa.yukle(d.get("insa", {}))
	oyuncu.yetenek_uygula()
	oyuncu.hp = float(o.get("hp", oyuncu.hp_max))
	can_guncelle(oyuncu.hp, oyuncu.hp_max)
	kamera.reset_smoothing()

## ?sestest: Bataklık'a, sonra Kül Diyarı'na götürür; müzik ve ortam sesini yazar
func _ses_test() -> void:
	for b in [2, 4]:
		await get_tree().create_timer(4.0).timeout
		for i in range(0, bio_arr.size(), 97):
			if int(bio_arr[i]) == b and tile_at(Vector2((i % bw + bx0) * T + 8, (i / bw + by0) * T + 8)) <= 1:
				oyuncu.position = Vector2((i % bw + bx0) * T + 8, (i / bw + by0) * T + 8)
				break
		await get_tree().create_timer(3.0).timeout
		var on := []
		for k in ses.amb:
			if ses.amb[k].playing: on.append("%s %.0f dB" % [k, ses.amb[k].volume_db])
		print("SES biyom ", b, " müzik ", ses.muz_ad, " ortam ", on)

## ?havatest=yagmur|kar|sis|kul: havayı kurar, sıcaklık ve durumu yazar
func _hava_test(q: String) -> void:
	await get_tree().create_timer(2.0).timeout
	if q.contains("kar"):
		zaman.gun = 24; zaman.dk = 300.0; hava.k = "fırtına"; hava.kar = 0.7
		if q.contains("usu"): soguk.cold = 70.0
	elif q.contains("sis"):
		hava.k = "sis"
	elif q.contains("kul"):
		hava.k = "yağmur"
		for i in range(0, bio_arr.size(), 53):
			if int(bio_arr[i]) == 4 and tile_at(Vector2((i % bw + bx0) * T + 8, (i / bw + by0) * T + 8)) <= 1:
				oyuncu.position = Vector2((i % bw + bx0) * T + 8, (i / bw + by0) * T + 8); break
	elif q.contains("bahar"):
		zaman.gun = 3; hava.k = "açık"
	else:
		zaman.gun = 16; hava.k = "fırtına"
	hava.t = 999.0
	await get_tree().create_timer(2.5).timeout
	if q.contains("iz"):
		for i in 30:
			oyuncu.position.x += 6.0; oyuncu.adim += 0.35
			await get_tree().process_frame
	print("HAVA usume ", soguk.cold, " iz ", soguk.izler.size(), " ", hava.ad(), " mevsim ", hava.mevsim(), " sıcaklık ", hava.sicaklik_yazi(), " kar ", hava.kar, " gece_sn ", hava.gece_sn(), " saat ", zaman.saat_yazi.text)

## ?halattest: T6 biter, 10.000 Vio, Tuncay'ın yanına gider, Giriş halatını alır ve ocak ucundan kayar
func _halat_test() -> void:
	await get_tree().create_timer(2.0).timeout
	if not gorev.bitenler.has("T6"): gorev.bitenler.append("T6")
	env.vio_ekle(10000)
	oyuncu.position = Vector2(halat.V.tuncay.x, halat.V.tuncay.y + 20)
	await get_tree().create_timer(1.0).timeout
	print("HALAT tuncay görünür ", halat.tuncay_gorunur())
	halat._al(0)
	print("HALAT kurulu ", halat.on, " vio ", env.vio)
	oyuncu.position = halat._uc(0, 1) + Vector2(0, 4)
	print("HALAT f ", halat.f())
	await get_tree().create_timer(1.5).timeout
	print("HALAT kayıyor ", halat.kayiyor(), " yer ", oyuncu.position)

## ?muziktest: Kor zurnası ve Gümüş çan eline gelir, beş nota çalınır
func _muzik_test() -> void:
	await get_tree().create_timer(2.0).timeout
	env.ekle("Kor zurnası")
	env.ekle("Gümüş çan")
	env.el = env.kemer.find("Kor zurnası")
	for i in 60:
		oyuncu.vur(Vector2.ZERO)
		await get_tree().create_timer(0.3).timeout
	print("MUZIK elde ", env.elde(), " kemer ", env.kemer, " nota ", ses._nota)

## ?yemektest: birkaç yiyecek, Mantar çorbası ve Kurt eti yenir, etkiler yazılır, liste açılır
func _yemek_test() -> void:
	await get_tree().create_timer(2.0).timeout
	for n in ["Böğürtlen", "Elma", "Mantar çorbası", "Kurt eti", "Közlenmiş tavşan eti", "Sinek mantarı"]: env.ekle(n, 2)
	var hp0: float = oyuncu.hp_max
	yemek.ye("Mantar çorbası")
	yemek.ye("Kurt eti")
	await get_tree().create_timer(1.0).timeout
	print("YEMEK etkiler ", yemek.pb, " can ", hp0, " → ", oyuncu.hp_max, " dmg ", stat("dmg"), " hpRe ", stat("hpRe"))
	yemek.ac()

## ?kamptest: kamp ateşi yakılır, Et şişi öğrenilir, tavşan eti közlenir ve şiş pişer
func _kamp_test() -> void:
	await get_tree().create_timer(2.0).timeout
	env.ekle("Kamp ateşi"); env.ekle("Tavşan eti", 6); env.ekle("Sopa", 2); env.ekle("Su", 4); env.ekle("Yaprak", 2); env.ekle("Dal", 4)
	el_yapimi.bilinen["Et şişi"] = true
	env.el = env.kemer.find("Kamp ateşi")
	oyuncu.position += Vector2(40, 0)
	oyuncu.vur(Vector2.ZERO)
	await get_tree().create_timer(0.5).timeout
	print("KAMP ateş ", kamp.camps.size(), " güvende ", zaman.kampta(oyuncu.position))
	var F: Dictionary = kamp.camps[0]
	oyuncu.position = F.p + Vector2(0, 8)
	kamp.ac(F)
	kamp._sira(F, "koz", "Tavşan eti", 2)
	kamp._sira(F, "rec", "Et şişi", 1)
	await get_tree().create_timer(7.0).timeout
	print("KAMP sıra ", F.cq.size(), " közlenmiş ", env.adet("Közlenmiş tavşan eti"), " şiş ", env.adet("Et şişi"), " yakıt ", F.t)
	kamp._menu_ciz()

## ?islevtest: kurt çağrılır, Duman fişeği atılır; meşale reçineyle tazelenir; Golem feneri yuvaya girer
func _islev_test() -> void:
	await get_tree().create_timer(2.0).timeout
	var c = _canli_yeni("Kurt", oyuncu.position + Vector2(50, 0), 0)
	env.ekle("Duman fişeği"); env.ekle("Kaba meşale"); env.ekle("Çam reçinesi")
	env.el = env.kemer.find("Duman fişeği")
	oyuncu.vur(Vector2.ZERO)
	print("ISLEV kurt sersem ", c.sersem, " fişek kaldı ", env.adet("Duman fişeği"))
	c.vuruldu(5, Vector2.RIGHT); c.vuruldu(999, Vector2.RIGHT)
	print("ISLEV ses tampon ", ses.tampon.keys().filter(func(k): return str(k).begins_with("canli/")))
	mesale.ts = "Kaba meşale"; mesale.yaniyor = true; mesale.yanma["Kaba meşale"] = 50.0
	mesale.recine()
	print("ISLEV kaba meşale ", mesale.yanma["Kaba meşale"], " reçine ", env.adet("Çam reçinesi"))
	env.el = -1
	print("ISLEV meşale silahı ", oyuncu.silah_v())
	env.ekle("Golem feneri")
	await get_tree().create_timer(0.3).timeout
	print("ISLEV yuva ", mesale.en_iyi())

## ?sisetest: fırtına diner, şişe kıyıya vurur, alınır ve mektup okunur
func _sise_test() -> void:
	await get_tree().create_timer(2.0).timeout
	hava.k = "fırtına"; sise.onceki = "fırtına"; hava.k = "açık"
	sise._vur()
	print("SISE yerde ", toplama.dusenler.filter(func(d): return d.has("sise")).size())
	env.ekle("Şişedeki mektup")
	await get_tree().create_timer(1.0).timeout
	print("SISE bulunan ", sise.bulunan.keys(), " çantada ", env.adet("Şişedeki mektup"))

## ?devtest: Boğaç oyuncunun yanında belirir (gerçek saat sınırı atlanır)
func _dev_test() -> void:
	await get_tree().create_timer(2.0).timeout
	yazilimci.acik = true; yazilimci.spr.position = oyuncu.position + Vector2(40, 0); yazilimci.kalan = 15.0; yazilimci.yas = 0.0
	await get_tree().create_timer(1.0).timeout
	print("DEV görünür ", yazilimci.spr.visible, " gözlük pikseli ", yazilimci.gozluk.size())
	oyuncu.position = yazilimci.spr.position + Vector2(-10, 0)
	await get_tree().create_timer(0.5).timeout
	print("DEV konuştu ", yazilimci.konustu)

## ?rozettest: silah ve zırh çantaya gelir, envanter açılır, miğfer seçilir
func _rozet_test() -> void:
	await get_tree().create_timer(2.0).timeout
	env.ekle("Çakmaktaşı mızrak"); env.ekle("Kemik miğfer"); env.ekle("Böğürtlen", 3); env.ekle("Taş balta")
	env.canta.ac()
	env.canta.secili = "Kemik miğfer"
	env.canta.ciz()
	env.canta.eline_al("Çakmaktaşı mızrak")
	print("CANTA elde ", env.elde(), " kemer ", env.kemer)

## ?istemtest: Kemal'in yanında, sonra bir düğümün dibinde eylem ipucu
func _istem_test() -> void:
	await get_tree().create_timer(2.5).timeout
	print("ISTEM ilk ", istem._hesapla())
	for d in dugumler:
		if d.canli and not toplama.G.nodes.get(d.ad, {}).get("mine", false):
			oyuncu.position = d.position + Vector2(0, 6)
			break
	await get_tree().create_timer(0.5).timeout
	print("ISTEM düğüm ", istem._hesapla(), " görünür ", istem.yazi.visible)

## ?tiklatest: 60 px ötedeki bir düğüme tıklanır; yürüyüp toplaması beklenir
func _tikla_test() -> void:
	await get_tree().create_timer(2.5).timeout
	var hd = null
	for d in dugumler:
		if d.canli and not toplama.G.nodes.get(d.ad, {}).get("mine", false):
			hd = d
			break
	oyuncu.position = hd.position + Vector2(70, 10)
	await get_tree().create_timer(0.3).timeout
	var n0: int = env.adet(hd.ad)
	print("TIKLA ", hd.ad, " hedef ", kontrol.tikla(hd.position + Vector2(0, -4)))
	await get_tree().create_timer(5.0).timeout
	print("TIKLA uzaklık ", int(oyuncu.position.distance_to(hd.position)), " yerde ", toplama.dusenler.map(func(d): return d.n), " düğüm canlı ", hd.canli)

