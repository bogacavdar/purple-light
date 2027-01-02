extends PanelContainer
## Envanter penceresi (web v387env, v390el; belge Sistemler › Arayüz › Envanter ve Özellikler penceresi). I ile açılır.
## Solda sekmeli eşya listesi (her satırda resim, ad, adet ya da keskinlik); sağda listeden bağımsız giyim figürü (Baş kafada,
## Gövde göğüste, Eller sol elde, Silah sağ elde, Ayaklar ayakta; Boyun ve Yüzük) ve yanında karakterin kendisi; altında Savunma.
## Seçili eşyanın adı, bilgisi ve düğmeleri (Ye, Giy, Eline al, Yuvaya koy, Yere kur, Ok seç). Listeden figürdeki yuvaya ya da
## alttaki alet kemerine sürükleyince giyilir / yuvaya girer; alet Silah yuvasına sürüklenince eline alınır. Dışına basmak kapatır.

const SEKME := [["hepsi", "Hepsi"], ["yiyecek", "Yiyecekler"], ["malzeme", "Malzemeler"], ["alet", "Aletler"], ["giysi", "Giysi ve silah"]]
# figürdeki yuvalar: figürün sol üstüne göre yeri
const YER := {"bas": Vector2(52, 4), "kolye": Vector2(98, 34), "govde": Vector2(52, 62), "el": Vector2(4, 104), "silah": Vector2(100, 104), "yuzuk": Vector2(4, 148), "ayak": Vector2(52, 196)}
var oyun
var env
var sekme := "hepsi"
var secili := ""
var liste: VBoxContainer
var sekmeler: HBoxContainer
var figur: Control
var kahraman: TextureRect
var savunma: Label
var bilgi: RichTextLabel
var dugmeler: HFlowContainer
var sayac: Label
static var F := Pencere.k(1.2, 0.95)      # figürün büyüklüğü
var _yuva_d := {}

func kur(o, e) -> void:
	oyun = o
	env = e
	var C := Pencere.cerceve(self, oyun, "canta", "Envanter", kapat, Vector2(980, 600))
	Pencere.perde(self, oyun)
	sayac = C.sayac
	sekmeler = Pencere.sekme_yeri(C.v)
	var S := Pencere.iki_sutun(C.v, 1.25, 1.0)
	liste = Pencere.kayan(S[0])
	# sağ: figür, karakter, seçili eşya
	var sag := Pencere.kayan(S[1], 8)
	var ust := HBoxContainer.new()
	ust.alignment = BoxContainer.ALIGNMENT_CENTER
	ust.add_theme_constant_override("separation", 20)
	figur = Control.new()
	figur.custom_minimum_size = Vector2(144, 238) * F
	figur.draw.connect(_figur_ciz)
	ust.add_child(figur)
	var kv := VBoxContainer.new()
	kv.alignment = BoxContainer.ALIGNMENT_CENTER
	kahraman = Pencere.ikon(null, 78)
	kahraman.custom_minimum_size = Vector2(78, 120) * F
	kv.add_child(kahraman)
	savunma = Pencere.etiket("", Pencere.k(15, 13), Pencere.SOLUK)
	savunma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kv.add_child(savunma)
	ust.add_child(kv)
	sag.add_child(ust)
	bilgi = Pencere.zengin("")
	S[1].add_child(bilgi)
	dugmeler = HFlowContainer.new()
	dugmeler.add_theme_constant_override("h_separation", 8)
	S[1].add_child(dugmeler)
	for k in YER:
		var y := _kare(Vector2(42, 42) * F)
		y.position = YER[k] * F
		y.set_drag_forwarding(Callable(), _birakilir_mi.bind(k), _birak.bind(k))
		y.gui_input.connect(_yuva_tik.bind(k))
		figur.add_child(y)
		_yuva_d[k] = y
	visible = false

func _kare(s: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	p.add_theme_stylebox_override("panel", Pencere.kart(Color(Pencere.KOYU, 0.9), Pencere.CIZGI, 4))
	p.custom_minimum_size = s
	p.size = s
	return p

func ac() -> void:
	visible = true
	ciz()

func kapat() -> void:
	visible = false
	secili = ""

func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and not get_global_rect().has_point(e.position) and not env.kemer_kutu.get_global_rect().has_point(e.position):
		kapat()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		kapat()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ sınıflar
func tur(n: String) -> String:
	if oyun.yuva_of(n) != "": return "giysi"
	if env.G.tools.has(n) or oyun.kusanma.silah.has(n) or oyun.yapi.yapi_mi(n) or n == "Kamp ateşi" or oyun.mesale.V.sure.has(n) or (oyun.ses != null and oyun.ses.alet_mi(n)): return "alet"
	if oyun.yemek != null and oyun.yemek.yenir(n): return "yiyecek"
	return "malzeme"

func _tasinir(n: String) -> bool:
	return tur(n) == "alet" and not oyun.mesale.V.sure.has(n)

# ------------------------------------------------------------------ çizim
func ciz() -> void:
	if not visible: return
	Pencere.temizle(liste)
	var say := {"hepsi": 0}
	var adlar: Array = []
	for n in env.inv:
		if env.adet(n) <= 0: continue
		adlar.append(n)
		say.hepsi += 1
		var t := tur(n)
		say[t] = int(say.get(t, 0)) + 1
	adlar.sort()
	if not say.has(sekme): sekme = "hepsi"
	sayac.text = "%s Vio'n var" % Pencere.binlik(env.vio)
	Pencere.sekmeler(sekmeler, SEKME.filter(func(s): return s[0] == "hepsi" or say.has(s[0])).map(func(s): return [s[0], "%s %d" % [s[1], say[s[0]]]]), sekme, func(k):
		sekme = k
		liste.get_meta("kayan").scroll_vertical = 0
		ciz())
	for n in adlar:
		if sekme != "hepsi" and tur(n) != sekme: continue
		liste.add_child(_satir(n))
	if adlar.is_empty(): liste.add_child(Pencere.bos(env.ikon_al("Dal"), "Çantan boş.\nYerden topladıkların buraya gelir."))
	_figur_doldur()
	_secili_yaz()

func _satir(n: String) -> Control:
	var D := []
	var rz: String = env.rozet(n)
	if rz != "": D.append(Pencere.sayi(("Hasar " if rz.begins_with("⚔") else "Savunma ") + rz.substr(1), Color("#ffd0a0") if rz.begins_with("⚔") else Color("#a0d8ff")))
	D.append(Pencere.sayi("%d / %d" % [int(env.dayan[n]), int(env.G.tools[n].dur)] if env.dayan.has(n) and env.G.tools.has(n) else "×%d" % env.adet(n), Pencere.YAZI, Pencere.k(70, 54)))
	var giyili: bool = oyun.kusam.values().has(n)
	var p: PanelContainer = Pencere.satir(env.ikon_al(n), n, "", D)
	p.custom_minimum_size.y = Pencere.k(46, 38)
	if giyili:
		p.get_child(0).get_child(1).get_child(0).add_theme_color_override("font_color", Color("#9fd8ff"))
		p.tooltip_text = "Üstünde"
	if n == secili:
		var st := Pencere.kart(Pencere.SECILI, Pencere.ALTIN); st.border_width_left = 5
		p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			secili = "" if secili == n and not e.double_click else n
			if e.double_click: _varsayilan(n)
			ciz())
	p.set_drag_forwarding(_surukle.bind(n), Callable(), Callable())
	return p

func _surukle(_at: Vector2, n: String):
	var ik := TextureRect.new()
	ik.texture = env.ikon_al(n)
	ik.size = Vector2(32, 32)
	ik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ik.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_drag_preview(ik)
	return {esya = n}

func _birakilir_mi(_at: Vector2, d, k: String) -> bool:
	if typeof(d) != TYPE_DICTIONARY or not d.has("esya"): return false
	var n: String = d.esya
	return oyun.yuva_of(n) == k or (k == "silah" and _tasinir(n))

func _birak(_at: Vector2, d, k: String) -> void:
	var n: String = d.esya
	if oyun.yuva_of(n) == k: oyun.giy(n)
	elif k == "silah": eline_al(n)
	secili = n
	ciz()

## alttaki kemer yuvasına bırakma (envanter.kemer_ciz bağlar)
func kemere_birakilir(d) -> bool:
	return typeof(d) == TYPE_DICTIONARY and d.has("esya") and _tasinir(str(d.esya))

func kemere_birak(d, i: int) -> void:
	var n: String = d.esya
	var j: int = env.kemer.find(n)
	if j >= 0: env.kemer[j] = env.kemer[i]
	env.kemer[i] = n
	if env.G.tools.has(n) and not env.dayan.has(n): env.dayan[n] = int(env.G.tools[n].dur)
	env.kemer_ciz()
	ciz()

## eline al: kemerde yoksa boş yuvaya, hepsi doluysa hangisinin yerine geçeceği sorulur
func eline_al(n: String) -> void:
	var i: int = env.kemer.find(n)
	if i < 0: i = env.kemer.find(null)
	if i < 0:
		var ch: Array = []
		for j in env.kemer.size():
			var jj: int = j
			ch.append({t = "%d: %s" % [j + 1, env.kemer[j]], f = func():
				env.kemer[jj] = n
				_el_sec(jj)})
		ch.append({t = "Vazgeç", kapat = true})
		oyun.konusma.ac("Yuvaların dolu", null, "Hangisinin yerine?", ch)
		return
	env.kemer[i] = n
	_el_sec(i)

func _el_sec(i: int) -> void:
	var n = env.kemer[i]
	if n != null and env.G.tools.has(n) and not env.dayan.has(n): env.dayan[n] = int(env.G.tools[n].dur)
	env.el = i
	env._el_degisti()
	env.kemer_ciz()
	ciz()

func _yuva_tik(e: InputEvent, k: String) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if secili != "" and oyun.yuva_of(secili) == k:
		oyun.giy(secili)
	elif secili != "" and k == "silah" and _tasinir(secili):
		eline_al(secili)
	elif k == "silah" and env.elde() != "":
		env.el = -1
		env._el_degisti()
		env.kemer_ciz()
	elif oyun.kusam.get(k, null) != null:
		oyun.cikar(k)
	ciz()

func _figur_doldur() -> void:
	var tas := ""
	if secili != "": tas = oyun.yuva_of(secili) if oyun.yuva_of(secili) != "" else ("silah" if _tasinir(secili) else "")
	for k in YER:
		var y: PanelContainer = _yuva_d[k]
		for c in y.get_children(): c.queue_free()
		var n = oyun.kusam.get(k, null)
		if k == "silah" and env.elde() != "": n = env.elde()
		y.add_theme_stylebox_override("panel", Pencere.kart(Pencere.SECILI if tas == k else Color(Pencere.KOYU, 0.9), Pencere.ALTIN if tas == k else Pencere.CIZGI, 4))
		var ad := ""
		for Y in oyun.kusanma.yuvalar:
			if Y[0] == k: ad = Y[1]
		y.tooltip_text = ad + ((": " + str(n)) if n != null else " (boş)")
		if n != null:
			var t := TextureRect.new()
			t.texture = env.ikon_al(str(n))
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.custom_minimum_size = Vector2(32, 32)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			y.add_child(t)
		else:
			var l := Label.new()
			l.text = ad
			l.add_theme_font_size_override("font_size", 12 if not Pencere.tel else 10)
			l.add_theme_color_override("font_color", Color(Pencere.SOLUK, 0.8))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			y.add_child(l)
	# karakterin kendisi (oyuncunun o anki resmi, önden)
	kahraman.texture = Karakter.kesit(oyun.gorunus)
	savunma.text = "Savunma %d\nZırh %d" % [int(oyun.savunma()), int(oyun.stat("zirh"))]
	figur.queue_redraw()

## renksiz insan figürü (yuvaların altında)
func _figur_ciz() -> void:
	var c := Color(1, 0.9, 0.7, 0.14)
	figur.draw_set_transform(Vector2.ZERO, 0.0, Vector2(F, F))
	figur.draw_circle(Vector2(72, 30), 22, c)
	figur.draw_rect(Rect2(46, 56, 52, 80), c)
	figur.draw_rect(Rect2(22, 60, 22, 70), c)
	figur.draw_rect(Rect2(100, 60, 22, 70), c)
	figur.draw_rect(Rect2(50, 138, 18, 70), c)
	figur.draw_rect(Rect2(76, 138, 18, 70), c)

func _secili_yaz() -> void:
	Pencere.temizle(dugmeler)
	if secili == "" or env.adet(secili) <= 0:
		secili = ""
		bilgi.text = "" if env.inv.is_empty() else ("[color=#dcc3a5]Bir eşya seç%s.[/color]" % ("" if Pencere.tel or Kol.son else " ya da figüre, aleti alttaki kemere sürükle"))
		return
	var n := secili
	var a: Array = ["[font_size=%d]%s[/font_size]" % [int(Pencere.k(20, 15)), n]]
	var ey: String = oyun.esya_yazi(n) if oyun.yuva_of(n) != "" or oyun.kusanma.silah.has(n) else ""
	if ey != "": a.append(ey)
	if env.G.tools.has(n): a.append(oyun.gorev.tuslu(str(env.G.tools[n].get("use", ""))))
	if oyun.pazar != null and oyun.pazar.taban(n) > 0: a.append("Değeri %d Vio" % int(oyun.pazar.taban(n)))
	bilgi.text = "\n".join(a)
	var t := tur(n)
	if t == "yiyecek": _d("Ye", func(): oyun.yemek.ye(n))
	if oyun.yuva_of(n) != "": _d("Giy", func():
		oyun.giy(n)
		ciz())
	if _tasinir(n):
		_d("Eline al", func(): eline_al(n))
		if env.kemer.find(n) < 0: _d("Yuvaya koy", func():
			var i: int = env.kemer.find(null)
			if i < 0: eline_al(n)
			else:
				env.kemer[i] = n
				env.kemer_ciz()
				ciz())
		else: _d("Yuvadan çıkar", func():
			var i: int = env.kemer.find(n)
			env.kemer[i] = null
			if env.el == i: env.el = -1
			env.kemer_ciz()
			ciz())
	if oyun.yapi.yapi_mi(n): _d("Yere kur", func():
		kapat()
		oyun.yapi.basla(n))
	if oyun.buyu != null and oyun.buyu.ok_mu(n): _d("Ok olarak seç", func():
		oyun.buyu.ok_sec(n)
		ciz())

func _d(t: String, f: Callable) -> void:
	dugmeler.add_child(Pencere.dugme(t, f, "ana" if dugmeler.get_child_count() == 0 else ""))

## çift tıklama: eşyanın asıl işi
func _varsayilan(n: String) -> void:
	if oyun.yapi.yapi_mi(n):
		kapat()
		oyun.yapi.basla(n)
	elif oyun.yuva_of(n) != "": oyun.giy(n)
	elif _tasinir(n): eline_al(n)
	elif oyun.buyu != null and oyun.buyu.ok_mu(n): oyun.buyu.ok_sec(n)
	elif tur(n) == "yiyecek": oyun.yemek.ye(n)
