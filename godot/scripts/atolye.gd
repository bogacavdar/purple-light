## Atölye (web openWorkshop, renderWorkshop, wsPut, tickWorkshops): bir tarifi kendi kendine, 25 sn'de bir üretir.
extends CanvasLayer

const SURE := 25.0
var oyun
var env
var o = null        # açık atölye (yapi.kurulu öğesi)
var pencere: PanelContainer
var liste: VBoxContainer
var ara: LineEdit
var cubuk: ProgressBar
var C := {}
var sol: VBoxContainer
var ayrinti: VBoxContainer
var ayrinti_alt: HBoxContainer
var secili := ""
var satirlar := {}

func kur(oy) -> void:
	oyun = oy
	env = oy.env
	layer = 6
	var arka := ColorRect.new(); arka.color = Color(0, 0, 0, 0.45)
	add_child(arka); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arka.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE: visible = false)
	pencere = PanelContainer.new()
	add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "atolye", "Atölye", func(): visible = false, Vector2(940, 600))
	var S := Pencere.iki_sutun(C.v)
	sol = S[0]
	ara = Pencere.arama(func(_t): _tarifler(), "Tarif ara…")
	sol.add_child(ara)
	liste = Pencere.kayan(sol)
	ayrinti = Pencere.kayan(S[1], 6)
	ayrinti_alt = HBoxContainer.new()
	ayrinti_alt.add_theme_constant_override("separation", 8)
	S[1].add_child(ayrinti_alt)
	visible = false

static func yeni() -> Dictionary:
	return {r = null, store = [], out = 0, t = 0.0}

func ac(x) -> void:
	o = x
	visible = true
	ciz()

func _ana(t: String, f: Callable, ok: bool, tur := "ana") -> void:
	var b := Pencere.dugme(t, f, tur)
	b.custom_minimum_size.y = Pencere.k(50, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not ok
	ayrinti_alt.add_child(b)

func ciz() -> void:
	cubuk = null
	var ws: Dictionary = o.ws
	sol.visible = ws.r == null
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	if ws.r == null:
		C.sayac.text = "Seçtiğin tarifi kendi kendine, %d saniyede bir üretir" % int(SURE)
		_tarifler()
		return
	var x: Dictionary = oyun.el_yapimi.R[ws.r]
	C.sayac.text = "Çalışıyor" if hazir(ws) else ("Çıkış dolu: ürünleri al" if int(ws.out) >= 50 else "Malzeme bekliyor")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Pencere.ikon(env.ikon_al(ws.r), Pencere.k(68, 44)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Pencere.etiket(str(ws.r), Pencere.k(22, 17)))
	v.add_child(Pencere.etiket("%d ürün hazır · en çok 50 birikir" % int(ws.out), Pencere.k(15, 13), Pencere.SOLUK))
	cubuk = Pencere.cubuk(float(ws.t), SURE)
	v.add_child(cubuk)
	h.add_child(v)
	ayrinti.add_child(h)
	ayrinti.add_child(Pencere.bolum("İçindeki malzemeler"))
	for i in x.i.size():
		var n := str(x.i[i][0])
		var ic := _var(ws, i)
		var ok := ic >= int(x.i[i][1])
		var b := Pencere.dugme("Koy", _koy_tek.bind(i), "", Pencere.k(76, 60))
		b.disabled = env.adet(n) <= 0
		ayrinti.add_child(Pencere.satir(env.ikon_al(n), n, "Ürün başına %d · sende %d" % [int(x.i[i][1]), env.adet(n)], [Pencere.sayi("%d içeride %s" % [ic, "✓" if ok else "✗"], Ayarlar.tamam() if ok else Ayarlar.eksik()), b]))
	_ana("Tarifi değiştir", _degistir, true, "")
	_ana("10 ürünlük koy", _hepsi, true, "")
	_ana("%d ürünü al" % int(ws.out), _al, int(ws.out) > 0)

func _tarifler() -> void:
	var ey = oyun.el_yapimi
	Pencere.liste_bos(liste)
	satirlar = {}
	var adlar: Array = ey.R.keys().filter(func(r): return not ey.R[r].forged and not oyun.yapi.yapi_mi(r) and (ey.bilinen.has(r) or oyun.istasyon._acik(r)) and Pencere.uyar(r, ara.text))
	adlar.sort()
	if not adlar.has(secili): secili = adlar[0] if not adlar.is_empty() else ""
	if adlar.is_empty(): liste.add_child(Pencere.bos(null, "Uyan tarif yok."))
	Pencere.parcali(liste, adlar, func(r):
		var b: Button = Pencere.satir(env.ikon_al(r), r, "", [], func(): _tarif(r), r == secili)
		satirlar[r] = b
		return b)
	_kart()

func _tarif(r: String) -> void:
	secili = r
	for x in satirlar: Pencere.satir_sec(satirlar[x], x == r)
	_kart()

func _kart() -> void:
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	if secili == "": return
	oyun.el_yapimi.tarif_karti(ayrinti, secili)
	ayrinti.add_child(Pencere.not_("Atölyede alet gerekmez. Sen uzaktayken de çalışır."))
	_ana("Bunu üret", _sec.bind(secili), true)

static func _var(ws: Dictionary, i: int) -> int:
	if i >= ws.store.size() or ws.store[i] == null: return 0
	var t := 0
	for k in ws.store[i]: t += int(ws.store[i][k])
	return t

func hazir(ws: Dictionary) -> bool:
	if ws.r == null or int(ws.out) >= 50: return false
	var x: Dictionary = oyun.el_yapimi.R[ws.r]
	for i in x.i.size():
		if _var(ws, i) < int(x.i[i][1]): return false
	return true

func _koy(ws: Dictionary, i: int, kac: int) -> int:
	var p: Array = oyun.el_yapimi.R[ws.r].i[i]
	var n := str(p[0])
	var ist: int = int(p[1]) * kac - _var(ws, i)
	var a: int = mini(maxi(0, ist), env.adet(n))
	if a <= 0: return 0
	while ws.store.size() <= i: ws.store.append({})
	if ws.store[i] == null: ws.store[i] = {}
	env.eksilt(n, a)
	ws.store[i][n] = int(ws.store[i].get(n, 0)) + a
	return a

func _koy_tek(i: int) -> void:
	_koy(o.ws, i, 10)
	ciz()

func _hepsi() -> void:
	var k := 0
	for i in oyun.el_yapimi.R[o.ws.r].i.size(): k += _koy(o.ws, i, 10)
	if k > 0: env.mesaj("%d malzeme atölyeye kondu" % k)
	ciz()

func _al() -> void:
	var ws: Dictionary = o.ws
	var n := int(ws.out)
	if n <= 0: return
	env.ekle(str(ws.r), n)
	env.mesaj("%d %s alındı" % [n, ws.r])
	env.xp_ekle(mini(20, n))
	ws.out = 0
	ciz()

func _geri(ws: Dictionary) -> void:
	for s in ws.store:
		if s == null: continue
		for m in s: env.ekle(str(m), int(s[m]))
	ws.store = []
	if int(ws.out) > 0: env.ekle(str(ws.r), int(ws.out))
	ws.out = 0

func _degistir() -> void:
	_geri(o.ws)
	o.ws.r = null
	o.ws.t = 0.0
	ciz()

func _sec(r: String) -> void:
	o.ws.r = r; o.ws.store = []; o.ws.t = 0.0
	ciz()

## bütün atölyeler, pencere kapalıyken ve uzaktayken de çalışır
func isle(dt: float) -> void:
	for x in oyun.yapi.kurulu:
		if not x.has("ws") or x.ws == null: continue
		var ws: Dictionary = x.ws
		if not hazir(ws):
			ws.t = 0.0
			continue
		ws.t = float(ws.t) + dt
		if ws.t >= SURE:
			ws.t = 0.0
			var R: Array = oyun.el_yapimi.R[ws.r].i
			for i in R.size():
				var need: int = int(R[i][1])
				for k in ws.store[i].keys():
					var a: int = mini(need, int(ws.store[i][k]))
					ws.store[i][k] = int(ws.store[i][k]) - a
					need -= a
					if int(ws.store[i][k]) <= 0: ws.store[i].erase(k)
					if need <= 0: break
			ws.out = int(ws.out) + 1
			if visible and o == x: ciz()
		if x.get("dugum", null) != null and is_instance_valid(x.dugum): x.dugum.queue_redraw()
	if visible and cubuk != null and o != null and o.ws.r != null: cubuk.value = float(o.ws.t)

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()
