## Usta Sinan (web talkUsta, renderUsta, renderCarp, HOUSES): tanışma hediyesi, yapı ve ev eşyası siparişi, ev ve barınak siparişi.
extends CanvasLayer

var oyun
var env
var pencere: PanelContainer
var baslik: Label
var liste: VBoxContainer
var kip := "siparis"
var C := {}
var sekme_y: HBoxContainer
var ayrinti: VBoxContainer
var ayrinti_alt: VBoxContainer
var secili := ""
var satirlar := {}

func kur(o) -> void:
	oyun = o
	env = o.env
	layer = 6
	var arka := ColorRect.new(); arka.color = Color(0, 0, 0, 0.45)
	add_child(arka); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arka.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE: visible = false)
	pencere = PanelContainer.new()
	add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "sinan", "Usta Sinan", func(): visible = false, Vector2(940, 600))
	baslik = C.baslik
	var v: VBoxContainer = C.v
	sekme_y = Pencere.sekme_yeri(v)
	var S := Pencere.iki_sutun(v)
	liste = Pencere.kayan(S[0])
	ayrinti = Pencere.kayan(S[1], 6)
	ayrinti_alt = VBoxContainer.new()
	S[1].add_child(ayrinti_alt)
	visible = false

func _por():
	for n in oyun.kisiler:
		if n.K.k == "usta": return load(n.K.portre) if n.K.portre != null else null
	return null

## web talkUsta
func konus() -> void:
	if not oyun.kuzen.tanis.has("usta"):
		oyun.kuzen.tanis["usta"] = true
		env.ekle("Hasır yatak")
		oyun.konusma.ac("Usta Sinan", _por(), "Hoş geldin evlat! Ben [b]Sinan[/b], zanaatkârım. Kemal seni gönderdi demek… Al, bu [b]hasır yatak[/b] benden hediye. Çantana koydum; seçip istediğin yere koy, gece olunca üstünde uyursun.\n\nBen ahşap ve taş işinin, [b]yapıların[/b] ve [b]evlerin[/b] ustasıyım: yaprak barınağından konağa evleri Vio’yla yaparım; kulübe, çit, ocak, yatak… Tarifini Zümrüt'ün kazanında öğrendiğin bir yapının malzemelerini getirirsen kurarım; emeğimi ödersin. Bir de [b]Atölye[/b] kurarım: içine malzeme koyarsın, bir tarifi kendi kendine üretir.",
			[{t = "Sipariş vermek istiyorum", pri = true, f = func(): ac("siparis")}, {t = "Ev ve barınak siparişi", f = func(): ac("ev")}, {t = "Teşekkürler", kapat = true}])
		return
	var L := ["Testere hazır, tahta kuru. Ne yapıyoruz?", "Ev dediğin, içinde uyku olan yerdir. Yatağını unutma.", "Gel bakalım! Yatağın rahat mı?"]
	oyun.konusma.ac("Usta Sinan", _por(), L[randi() % L.size()], [{t = "Sipariş ver", pri = true, f = func(): ac("siparis")}, {t = "Ev ve barınak siparişi", f = func(): ac("ev")}, {t = "Hoşça kal", kapat = true}])

func ac(k: String) -> void:
	kip = k
	secili = ""
	visible = true
	ciz()
	liste.get_meta("kayan").scroll_vertical = 0

func ciz() -> void:
	Pencere.temizle(liste)
	satirlar = {}
	C.sayac.text = "%s Vio'n var" % _f(env.vio)
	Pencere.sekmeler(sekme_y, [["siparis", "Yapı ve ev eşyası"], ["ev", "Evler ve barınaklar"]], kip, ac)
	if kip == "siparis": _siparis()
	else: _evler()
	_kart()

func _ekle(n: String, ad: String, alt: String, ok: bool, soluk: bool) -> void:
	var b: Button = Pencere.satir(env.ikon_al(n), ad, alt, [Pencere.sayi("✓", Ayarlar.tamam())] if ok else [], func(): _sec(n), n == secili, soluk)
	satirlar[n] = b
	liste.add_child(b)

func _sec(n: String) -> void:
	secili = n
	for x in satirlar: Pencere.satir_sec(satirlar[x], x == n)
	_kart()

static func _f(v: int) -> String:
	var s := str(v)
	return s if s.length() <= 3 else s.substr(0, s.length() - 3) + "." + s.substr(s.length() - 3)

## web renderUsta: tarifi öğrenilmiş yapılar ve ev eşyaları; malzeme senden, işçilik Sinan'dan
func _siparis() -> void:
	var ey = oyun.el_yapimi
	var adlar := []
	for n in oyun.yapi.Y.yapi:
		if ey.R.has(n) and not (int(oyun.yapi.Y.yapi[n].get("ev", 0)) == 1 and n == "Yaprak barınağı"): adlar.append(n)
	var sira := func(n): return [(0 if _yapi_neden(n) == "" else 1) if ey.bilinen.has(n) else 2, n]
	adlar.sort_custom(func(a, b): return sira.call(a) < sira.call(b))
	if not adlar.has(secili): secili = adlar[0]
	var son := -1
	for n in adlar:
		var g: int = sira.call(n)[0]
		if g != son:
			son = g
			liste.add_child(Pencere.bolum(["Şimdi yaptırabilirsin", "Eksiği olanlar", "Tarifini bilmediklerin"][g]))
		_ekle(n, n if g < 2 else "???", "", g == 0, g == 2)

func _yapi_neden(n: String) -> String:
	var ey = oyun.el_yapimi
	if not ey.bilinen.has(n): return "Tarifini önce Zümrüt'ün kazanında öğren"
	if ey.eksik(n) != "": return "Malzeme eksik"
	var pr := int(oyun.yapi.Y.yapi[n].usta)
	if env.vio < pr: return "%s Vio eksik" % _f(pr - env.vio)
	return ""

func _kart() -> void:
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	var ey = oyun.el_yapimi
	if kip == "siparis":
		if not ey.bilinen.has(secili):
			ayrinti.add_child(Pencere.bos(env.ikon_al(secili), "Bu yapının tarifini henüz bilmiyorsun.\nZümrüt'ün kazanında öğrenince burada sipariş edersin."))
			return
		var y: Dictionary = oyun.yapi.Y.yapi[secili]
		ey.tarif_karti(ayrinti, secili)
		ayrinti.add_child(Pencere.not_("Evin içine konur (Döşe)." if int(y.get("evesya", 0)) == 1 else "Yere konur · %d × %d kare yer ister." % [int(y.foot[0]), int(y.foot[1])]))
		_alt(int(y.usta), "İşçilik", _yapi_neden(secili), _yaptir.bind(secili))
		return
	for H in oyun.yapi.Y.evler:
		if str(H.n) != secili: continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.add_child(Pencere.ikon(env.ikon_al(secili), Pencere.k(68, 44)))
		var own: int = env.adet(secili)
		h.add_child(Pencere.etiket(secili + (" · sende %d" % own if own > 0 else ""), Pencere.k(22, 17), Pencere.YAZI, true))
		ayrinti.add_child(h)
		ayrinti.add_child(Pencere.zengin(str(H.d)))
		ayrinti.add_child(Pencere.bolum("Gerekenler"))
		ayrinti.add_child(Pencere.malzeme(null, "Seviye", env.sv, int(H.lv)))
		if H.mat != null:
			for x in H.mat: ayrinti.add_child(Pencere.malzeme(env.ikon_al(str(x[0])), str(x[0]), env.adet(str(x[0])), int(x[1])))
		_alt(int(H.c), "Fiyat", _ev_neden(H), _ev_al.bind(H))

func _alt(fiyat: int, ad: String, neden: String, f: Callable) -> void:
	var l := Pencere.etiket("%s %s Vio · sende %s Vio" % [ad, _f(fiyat), _f(env.vio)], Pencere.k(15, 13), Pencere.SOLUK if env.vio >= fiyat else Ayarlar.eksik())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayrinti_alt.add_child(l)
	var b := Pencere.dugme("Yaptır" if neden == "" else ("Malzeme eksik" if neden.begins_with("Eksik") else neden), f, "ana")
	b.custom_minimum_size.y = Pencere.k(50, 40)
	b.size_flags_vertical = Control.SIZE_FILL
	b.add_theme_font_size_override("font_size", int(Pencere.k(20, 16)))
	b.disabled = neden != ""
	ayrinti_alt.add_child(b)

func _yaptir(n: String) -> void:
	var ey = oyun.el_yapimi
	var pr := int(oyun.yapi.Y.yapi[n].usta)
	if not ey.bilinen.has(n) or ey.eksik(n) != "" or env.vio < pr: return
	for p in ey.R[n].i: env.eksilt(str(p[0]), int(p[1]))
	env.vio_ekle(-pr)
	env.ekle(n)
	env.xp_ekle(2)
	env.mesaj("%s hazır: %s" % [n, "evine gir, Döşe ile yerleştir" if int(oyun.yapi.Y.yapi[n].get("evesya", 0)) == 1 else "çantanda · seç, yere kur"])
	ciz()

func _ev_neden(H: Dictionary) -> String:
	if env.sv < int(H.lv): return "Seviye %d gerekli" % int(H.lv)
	if env.vio < int(H.c): return "%d Vio eksik" % (int(H.c) - env.vio)
	if H.mat != null:
		var m := []
		for x in H.mat:
			if env.adet(str(x[0])) < int(x[1]): m.append("%d %s" % [int(x[1]) - env.adet(str(x[0])), x[0]])
		if not m.is_empty(): return "Eksik: " + ", ".join(m)
	return ""

## web renderCarp
func _evler() -> void:
	var adlar: Array = oyun.yapi.Y.evler.map(func(H): return str(H.n))
	if not adlar.has(secili): secili = adlar[0]
	for H in oyun.yapi.Y.evler:
		_ekle(str(H.n), str(H.n), "%s Vio%s" % [_f(int(H.c)), " · seviye %d'de açılır" % int(H.lv) if env.sv < int(H.lv) else ""], _ev_neden(H) == "", env.sv < int(H.lv))

func _ev_al(H: Dictionary) -> void:
	if _ev_neden(H) != "": return
	env.vio_ekle(-int(H.c))
	if H.mat != null:
		for x in H.mat: env.eksilt(str(x[0]), int(x[1]))
	env.ekle(str(H.n))
	env.mesaj("%s hazır: çantanda · seç, yere kur" % H.n)
	ciz()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()
