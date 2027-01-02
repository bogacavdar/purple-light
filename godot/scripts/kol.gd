extends CanvasLayer
class_name Kol
## Oyun kolu (belge Sistemler › Oyun kolu). Koldan gelen her şeyi tek yer yönetir:
## - Oyunda tuşlar oyunun işlerine gider (InputEventAction olarak; klavye tuşları değişse de kol etkilenmez).
## - Bir pencere ya da menü açıkken sol çubuk ve yön tuşları düğmeler arasında gezer, A basar, B kapatır, LB / RB sekme değiştirir,
##   LT / RT kaydırır (haritada yakınlaştırır), sağ çubuk serbest imleçtir.
## - Yapı ve ev eşyası yerleştirirken sağ çubuk imleci taşır: A koyar, X kaldırır, Y döndürür, B vazgeçer.
## - Sahne ve anılarda A ilerletir, B geçer.
## Düğmeye basmak, o noktaya fareyle tıklamaktır; bu yüzden fareyle çalışan her pencere kolla da çalışır.

const SAHTE := 77            # kendi gönderdiğimiz tuşların aygıt numarası
const OLU := 0.25
const ADLAR := {topla = ["A", "Çarpı"], vur = ["X", "Kare"], atil = ["B", "Yuvarlak"], ye = ["Y", "Üçgen"], savus = ["LT", "L2"], kos = ["L3", "L3"], kos_kol = ["L3", "L3"],
	kopek = ["R3", "R3"], kemer_sonraki = ["RB", "R1"], el_yapimi = ["Yukarı yön tuşu", "Yukarı yön tuşu"], canta = ["Aşağı yön tuşu", "Aşağı yön tuşu"],
	kitap = ["Sol yön tuşu", "Sol yön tuşu"], mesale = ["Sağ yön tuşu", "Sağ yön tuşu"], harita = ["View", "Create"],
	yukari = ["Sol çubuk", "Sol çubuk"], asagi = ["Sol çubuk", "Sol çubuk"], sol = ["Sol çubuk", "Sol çubuk"], sag = ["Sol çubuk", "Sol çubuk"], menu = ["Menu", "Options"]}
const OYUNDA := {JOY_BUTTON_A: "topla", JOY_BUTTON_B: "atil", JOY_BUTTON_X: "vur", JOY_BUTTON_Y: "ye", JOY_BUTTON_LEFT_STICK: "kos_kol", JOY_BUTTON_RIGHT_STICK: "kopek",
	JOY_BUTTON_DPAD_UP: "el_yapimi", JOY_BUTTON_DPAD_DOWN: "canta", JOY_BUTTON_DPAD_LEFT: "kitap", JOY_BUTTON_DPAD_RIGHT: "mesale", JOY_BUTTON_BACK: "harita"}
## alttan üste: açık olanların en sonuncusu gezilir
const PENCERELER := ["kayit.ana", "kayit.yaratici", "kayit.ana.pen", "env.canta", "el_yapimi.pencere", "istasyon.pencere", "pazar.pencere", "atolye.pencere", "sinan.pencere",
	"yetenek.pencere", "karakter.pencere", "harita_k.pencere", "almanak.pen", "kamp.pen", "yemek.pen", "gezgin.pen", "evcil.pen_kutu", "evcil.ad_kutu", "yan.pen_kutu", "arena.pen",
	"isaret.pen", "poyraz.harita", "ani.kutu", "konusma.kutu", "konusma.onay_kutu", "uyanis.ad_kutu", "kayit.ic", "hile.pen", "kontrol.menu", "basarim.pen", "ayarlar.pen"]

static var son := false      # son kullanılan aygıt kol mu
static var ps := false
static var aygit := 0

var oyun
var nisan := Vector2.ZERO    # sağ çubuk: savaşta bakılan yön
var ciz: Control             # seçim halkası
var el: TextureRect
var serit: Label
var secili: Control
var sec_yer := Vector2.ZERO
var kok_: Control
var mod_ := ""
var tutulan := {}            # kol tuşu → basılı tutulan oyun eylemi
var fare := Vector2.ZERO
var fare_acik := false
var yon_ := Vector2i.ZERO
var tekrar := 0.0
var bosalt := false          # pencereyi açan yön tuşu bırakılana kadar seçim yerinden oynamaz
var kayip := 0               # seçili öğe yeniden çiziliyor: iki kare beklenir
var oturma := 0              # pencere yeni açıldı: listesi çizilene kadar seçim beklenir
var teker_t := 0.0
var lt := false
var rt := false
var sekme_i := {}
var harf: PanelContainer     # ekrandaki harfler
var harf_izgara: GridContainer
var harf_yazi: Label
var harf_hedef: LineEdit
var harf_buyuk := true
var isinma := 0              # imleci taşıyınca gelen fare olayı oyuncunun faresi sayılmasın

static func ad(a: String) -> String:
	return ADLAR.get(a, ADLAR.menu)[1 if ps else 0]

## kolla oynarken başlık ve düğmelerdeki klavye harfi görünmez: "Tarif kitabı (K)" → "Tarif kitabı"
static func sade(t: String) -> String:
	return RegEx.create_from_string(" *\\((K|U|Tab)\\)").sub(t, "", true) if son else t

## eğitim yazılarındaki klavye tuşları kolda kolun tuşuyla görünür
static func yazi(t: String) -> String:
	if not son: return t
	for k in [["[b]WASD[/b] ya da oklarla", "[b]Sol çubukla[/b]"], ["[b]sol tık[/b]: tıkladığın yöne", "[b]%s[/b]: baktığın yöne" % ad("vur")], ["[b]sağ tık[/b] ya da [b]E[/b]", "[b]%s[/b]" % ad("savus")],
			["[b]F[/b]'ye bas", "[b]%s[/b] tuşuna bas" % ad("topla")], ["[b]F[/b]", "[b]%s[/b]" % ad("topla")], ["[b]X[/b]", "[b]%s[/b]" % ad("ye")], ["[b]Boşluk[/b]", "[b]%s[/b]" % ad("atil")],
			["[b]Tab[/b] tuşuna", "[b]%sna[/b]" % ad("el_yapimi")], ["[b]Y[/b] tuşuna bas", "[b]%s[/b] tuşuna bas, [b]Yetenekler[/b]'i seç" % ad("menu")]]:
		t = t.replace(k[0], k[1])
	return RegEx.create_from_string("\\[b\\](\\d+)\\[/b\\] tuşuna bas").sub(t, "[b]%s[/b] ile $1. yuvaya geç" % ("L1 / R1" if ps else "LB / RB"), true)

## konuşma, bildirim ve etiketlerdeki klavye tuşları da kolun tuşuyla görünür (belge: Oyun kolu)
static func metin(t: String) -> String:
	if not son: return t
	var a := ad("topla"); var b := ad("atil"); var yuk := ad("el_yapimi").to_lower()
	for k in [["[b]sağ tık[/b]a (ya da [b]E[/b]'ye) bas", "[b]%s[/b] tuşuna bas" % ad("savus")], ["[b]Tab[/b]'a basarak", "[b]%sna[/b] basarak" % yuk], ["[b]Tab[/b]'a bas", "[b]%sna[/b] bas" % yuk],
			["[b]Y[/b]'ye bas", "[b]%s[/b] tuşuna bas, [b]Yetenekler[/b]'i seç" % ad("menu")], ["[b]1[/b]'in solundaki tuşla", "[b]%syla[/b]" % ad("mesale").to_lower()],
			["Sağ tık'a bas!", ad("savus") + " tuşuna bas!"], ["Boşluk'a bas!", b + " tuşuna bas!"], ["(ya da E) ", ""], ["F'ye (ya da Boşluk'a) bas", a + " tuşuna bas"], ["E / Boşluk!", a + "!"],
			["F ya da Boşluk: ", a + ": "], ["F ile ", a + " ile "], ["Tab ile ", yuk + "yla "], ["(Tab)", "(%s)" % yuk], ["Boşluk ile kaç", b + " ile kaç"], ["F · ", a + " · "],
			["yeşil yere tıkla, Boşluk döndürür, sağ tık vazgeçer", "yeşil yere koy"]]:
		t = t.replace(k[0], k[1])
	return yazi(t)

func kur(o) -> void:
	oyun = o
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	# motorun kendi kol eşlemesi kapalı: aynı basış iki kez işlenmesin
	for a in InputMap.get_actions():
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)
			elif e.device != -1:      # Godot 4.7 klavyeyi 16 numaralı aygıt sayar: kolun ve telefondaki ✕'in yolladığı Esc / Enter eşleşmiyordu
				InputMap.action_erase_event(a, e)
				var h: InputEvent = e.duplicate(); h.device = -1
				InputMap.action_add_event(a, h)
	ciz = Control.new()
	ciz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ciz.set_anchors_preset(Control.PRESET_FULL_RECT)
	ciz.draw.connect(_halka)
	add_child(ciz)
	serit = Label.new()
	Tema.soz_yazi(serit, 22)
	serit.add_theme_stylebox_override("normal", Tema.soz_kutu(16, 7))
	serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	serit.visible = false
	add_child(serit)
	el = TextureRect.new()
	el.mouse_filter = Control.MOUSE_FILTER_IGNORE
	el.texture = oyun.imlec.el_p
	el.visible = false
	add_child(el)
	Input.joy_connection_changed.connect(func(d, var_mi):
		if var_mi or d != aygit or not son: return
		var m := _mod()
		_aygit(false)
		if m == "oyun" and not oyun.pencere_acik(): _tus(KEY_ESCAPE))      # pili bitince ya da kapanınca oyun duraklar

# ------------------------------------------------------------------ hangi aygıt
## tuş adları: Xbox (A B X Y) ya da PlayStation. Kablosuz Xbox kolunun adında da "Wireless Controller" geçer, önce Xbox'a bakılır.
func _marka() -> void:
	var n := Input.get_joy_name(aygit).to_lower()
	ps = false
	if n.contains("xbox") or n.contains("xinput") or n.contains("microsoft") or n.contains("045e"): return
	for k in ["ps3", "ps4", "ps5", "playstation", "dualsense", "dualshock", "sony", "054c", "wireless controller"]:
		if n.contains(k): ps = true

func _kola(d: int) -> void:
	if aygit != d:      # ikinci bir kola geçildi: tuş adları yenilensin
		_aygit(false)
		aygit = d
	_aygit(true)

func _aygit(kol: bool) -> void:
	if kol == son: return
	son = kol
	if kol:
		_marka()
	else:
		_birak(); _yuru(Vector2.ZERO); nisan = Vector2.ZERO; fare_acik = false
	if oyun.ogr != null and oyun.ogr.has_method("ciz"): oyun.ogr.ciz()
	if not DisplayServer.is_touchscreen_available():
		if oyun.hud_menu != null: oyun.hud_menu.kitap_d.text = sade("Tarif kitabı (K)")
		if oyun.almanak != null: oyun.almanak.dugme.text = sade("Almanak (U)")

# ------------------------------------------------------------------ ne açık
func _al(yol: String):
	var n = oyun
	for p in yol.split("."):
		if n == null or not is_instance_valid(n): return null
		n = n.get(p)
	return n if n != null and is_instance_valid(n) else null

func _kok() -> Control:
	if harf != null and harf.visible: return harf
	if oyun.ani != null and oyun.ani.tam != null and oyun.ani.tam.acik: return null
	for i in range(PENCERELER.size() - 1, -1, -1):
		var n = _al(PENCERELER[i])
		if n is Control and n.is_visible_in_tree(): return n
	return null

func _mod() -> String:
	if kok_ != null: return "sahne" if kok_ == oyun.kayit.ana and not oyun.kayit.ana.geldi else "pencere"
	if oyun.basta: return "sahne"
	if oyun.yapi.yerlestiriyor() or oyun.insa.acik or (oyun.ev.acik and oyun.ev.duzen): return "imlec"
	if oyun.sahne.acik or oyun.tus_kapali() or oyun.hikaye.cur != null or oyun.kuzen.yol_t >= 0.0 or oyun.poyraz.denizde or not oyun.roket.faz in ["", "son"]: return "sahne"
	return "oyun"

# ------------------------------------------------------------------ olaylar
func _input(e: InputEvent) -> void:
	if e.device == SAHTE: return
	if e is InputEventMouseMotion:
		if e.relative.length() > 3.0 and Time.get_ticks_msec() > isinma: _aygit(false)
		return
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch:
		_aygit(false)
		return
	if e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5: _kola(e.device)
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventJoypadButton): return
	_kola(e.device)
	if e.pressed and oyun.hile != null:      # hile kodu kendi dizisini izler; son A'yı o yutar
		oyun.hile._input(e)
		if get_viewport().is_input_handled(): return
	get_viewport().set_input_as_handled()
	if e.pressed: _bas(e.button_index)
	else: _kalk(e.button_index)

func _bas(b: int) -> void:
	kok_ = _kok(); mod_ = _mod()
	match mod_:
		"oyun":
			if b == JOY_BUTTON_START: _tus(KEY_ESCAPE)
			elif b == JOY_BUTTON_LEFT_SHOULDER: _kemer(-1)
			elif b == JOY_BUTTON_RIGHT_SHOULDER: _kemer(1)
			elif b == JOY_BUTTON_A and oyun.gorev.ders != null and oyun.gorev.ders_kart.is_visible_in_tree() and not oyun.istem.yazi.visible: oyun.gorev._ders_ileri()
			elif OYUNDA.has(b): _eylem(b, OYUNDA[b])
		"sahne":
			if b == JOY_BUTTON_A: _tus(KEY_ENTER)
			elif b == JOY_BUTTON_B or b == JOY_BUTTON_START: _tus(KEY_ESCAPE)
		"imlec":
			if b == JOY_BUTTON_A: _fare_tus(MOUSE_BUTTON_LEFT, true)
			elif b == JOY_BUTTON_X: _fare_tus(MOUSE_BUTTON_RIGHT, true)
			elif b == JOY_BUTTON_Y: _tus(KEY_R)
			elif b == JOY_BUTTON_B or b == JOY_BUTTON_START: _tus(KEY_ESCAPE)
		"pencere":
			if b == JOY_BUTTON_A: _sec_bas()
			elif b == JOY_BUTTON_B: _geri()
			elif b == JOY_BUTTON_START: _geri()
			elif b == JOY_BUTTON_LEFT_SHOULDER: _sekme(-1)
			elif b == JOY_BUTTON_RIGHT_SHOULDER: _sekme(1)

func _kalk(b: int) -> void:
	if b == JOY_BUTTON_A and tutulan.has(-1): tutulan.erase(-1); _fare_tus(MOUSE_BUTTON_LEFT, false)
	if b == JOY_BUTTON_X and tutulan.has(-2): tutulan.erase(-2); _fare_tus(MOUSE_BUTTON_RIGHT, false)
	if tutulan.has(b):
		_eylem_yolla(tutulan[b], false)
		tutulan.erase(b)

func _birak() -> void:
	for b in tutulan.keys():
		if b == -1: _fare_tus(MOUSE_BUTTON_LEFT, false)
		elif b == -2: _fare_tus(MOUSE_BUTTON_RIGHT, false)
		else: _eylem_yolla(tutulan[b], false)
	tutulan.clear()

func _eylem(b: int, a: String) -> void:
	if a == "vur": _nisan_al()
	tutulan[b] = a
	_eylem_yolla(a, true)

func _eylem_yolla(a: String, basili: bool) -> void:
	var e := InputEventAction.new()
	e.device = SAHTE
	e.action = a; e.pressed = basili
	Input.parse_input_event(e)

func _tus(k: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.device = SAHTE
		e.keycode = k; e.physical_keycode = k; e.pressed = b
		Input.parse_input_event(e)
		if b:      # bırakma sonraki karede: "bu karede basıldı" diye bakanlar kaçırmasın
			await get_tree().process_frame
			await get_tree().process_frame

## pencerenin B'si: harf kutusunu kapatır, ana menünün ilk ekranında bir şey yapmaz
func _geri() -> void:
	if harf != null and harf.visible: _harf_bas("Tamam")
	elif kok_ != oyun.kayit.ana: _tus(KEY_ESCAPE)

# ------------------------------------------------------------------ savaş: nişan yardımı (belge: 1 saldırgan, 2 önündeki canlı, 3 çubuğun yönü)
func _nisan_al() -> void:
	var O = oyun.oyuncu
	var yon: Vector2 = nisan if nisan != Vector2.ZERO else _cubuk(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if yon == Vector2.ZERO: yon = O.bakis
	yon = yon.normalized()
	var uzak: bool = oyun.ozel.grup() in ["bow", "staff", "gun"]
	var en = null
	var bs := 1e9
	for a in oyun.canlilari_ver():
		if a.olu >= 0.0 or a.has_meta("evcil"): continue
		var d: Vector2 = a.position - O.position
		var u := d.length()
		var sal: bool = str(a.D.get("temper", "")) == "saldırgan"
		var on := d.normalized().dot(yon)
		var menzil := 240.0 if uzak else (75.0 if sal else 55.0)
		if u > menzil or u < 1.0: continue
		if on < (0.3 if nisan != Vector2.ZERO else (-1.0 if sal else 0.3)): continue
		var s := u - on * 40.0 - (120.0 if sal else 0.0)
		if s < bs: bs = s; en = a
	O.bak(en.position - O.position if en != null else yon)

## LB / RB: kemerde önceki / sonraki dolu yuva; boş el de bir durak
func _kemer(y: int) -> void:
	if oyun.pencere_acik(): return
	var E = oyun.env
	var n: int = E.kemer.size()
	var i: int = E.el
	for k in n + 1:
		i = wrapi(i + y, -1, n)
		if i == -1 or E.kemer[i] != null: break
	if i == E.el: return
	E.el = i
	E.kemer_ciz()
	E._el_degisti()

# ------------------------------------------------------------------ çubuklar
func _cubuk(x: int, y: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(aygit, x), Input.get_joy_axis(aygit, y))
	var u := v.length()
	return Vector2.ZERO if u < OLU else v / u * minf(1.0, (u - OLU) / (0.95 - OLU))

func _yuru(v: Vector2) -> void:
	for k in [["sol", -v.x], ["sag", v.x], ["yukari", -v.y], ["asagi", v.y]]:
		var g: float = clampf(k[1], 0.0, 1.0)
		if g > 0.01: Input.action_press(k[0], 0.3 + 0.7 * g)
		elif has_meta(k[0]): Input.action_release(k[0])
		if g > 0.01: set_meta(k[0], true)
		elif has_meta(k[0]): remove_meta(k[0])

func _process(dt: float) -> void:
	if oyun == null or oyun.kayit == null or oyun.oyuncu == null: return
	if not son:
		ciz.visible = false; serit.visible = false; el.visible = false
		return
	var onceki := kok_
	kok_ = _kok()
	var m := _mod()
	if m != mod_:
		if mod_ in ["oyun", "imlec"]: _birak()
		mod_ = m
		if m == "imlec":
			fare = get_viewport().get_visible_rect().size / 2.0
			fare_acik = true
			_fare_tasi()
		else: fare_acik = false
	if kok_ != onceki: secili = null; sec_yer = Vector2.ZERO; oturma = 12; bosalt = true; fare_acik = fare_acik and m == "imlec"
	var L := _cubuk(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var R := _cubuk(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var doseme: bool = m == "imlec" and oyun.ev.acik
	_yuru(L if m != "pencere" and not doseme else Vector2.ZERO)
	nisan = R if m == "oyun" and R.length() > 0.35 else Vector2.ZERO
	# serbest imleç
	if m == "pencere" or m == "imlec" or oyun.ev.acik:
		var f := R + (L if doseme else Vector2.ZERO)
		if m == "imlec" and (m != "oyun"): f += _yon_tus() * 0.35
		if f != Vector2.ZERO:
			if not fare_acik:
				fare_acik = true
				fare = _orta(secili) if _saglam(secili) else get_viewport().get_visible_rect().size / 2.0
			fare = (fare + f * f.length() * 900.0 * dt).clamp(Vector2.ZERO, get_viewport().get_visible_rect().size - Vector2(2, 2))
			_fare_tasi()
	_tetik(m, dt)
	if m == "pencere": _gez(dt, L)
	el.visible = fare_acik
	el.position = fare - oyun.imlec.HOT
	ciz.visible = m == "pencere" and not fare_acik and _saglam(secili)
	ciz.queue_redraw()
	_serit_yaz(m)

func _yon_tus() -> Vector2:
	var J := func(b): return 1.0 if Input.is_joy_button_pressed(aygit, b) else 0.0
	return Vector2(J.call(JOY_BUTTON_DPAD_RIGHT) - J.call(JOY_BUTTON_DPAD_LEFT), J.call(JOY_BUTTON_DPAD_DOWN) - J.call(JOY_BUTTON_DPAD_UP))

## LT savuşturur, RT vurur; pencerede ikisi kaydırır (haritada yakınlaştırır)
func _tetik(m: String, dt: float) -> void:
	var a := Input.get_joy_axis(aygit, JOY_AXIS_TRIGGER_LEFT) > 0.45
	var b := Input.get_joy_axis(aygit, JOY_AXIS_TRIGGER_RIGHT) > 0.45
	if m == "oyun":
		if a and not lt: _eylem(-11, "savus")
		if b and not rt: _eylem(-12, "vur")
	if not a and lt: _kalk(-11)
	if not b and rt: _kalk(-12)
	lt = a; rt = b
	teker_t -= dt
	if m == "pencere" and (a or b) and teker_t <= 0.0:
		teker_t = 0.12
		var y := fare if fare_acik else (_orta(secili) if _saglam(secili) else _rect(kok_).get_center())
		var asagi: bool = a if kok_ == oyun.harita_k.pencere else b      # haritada RT yaklaştırır
		_yolla(y, MOUSE_BUTTON_WHEEL_DOWN if asagi else MOUSE_BUTTON_WHEEL_UP)

# ------------------------------------------------------------------ pencerede gezinme
func _saglam(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree()

func _rect(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)

func _orta(c: Control) -> Vector2:
	return _rect(c).get_center()

func _basilir(c: Control) -> bool:
	if c.size.x < 4.0 or c.size.y < 4.0: return false
	if c is BaseButton: return not c.disabled
	if c is Slider: return c.editable
	if c is LineEdit: return c.editable
	if c is RichTextLabel or c is ScrollContainer: return false
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE or c.gui_input.get_connections().is_empty(): return false
	var V := get_viewport().get_visible_rect().size
	return c.size.x * c.size.y < V.x * V.y * 0.12

func _topla(n: Node, L: Array) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is CanvasItem or c is CanvasLayer:
			if not c.visible: continue
		if c is Control and _basilir(c):
			L.append(c)
			if c is BaseButton or c is Range or c is LineEdit: continue
		_topla(c, L)

func _adaylar() -> Array:
	var L := []
	if kok_ != null: _topla(kok_, L)
	return L

func _kayan(c: Node) -> ScrollContainer:
	var u := c.get_parent()
	while u != null and u != kok_:
		if u is ScrollContainer: return u
		u = u.get_parent()
	return null

func _kapatan(c: Control) -> bool:
	return c is Button and c.text in ["X", "✕", "Tamam", "Kapat"]

## pencere açılınca ilk kullanılabilir şey: liste içindeki ilk öğe, yoksa kapatma düğmesi olmayan ilk düğme
func _ilk(L: Array) -> Control:
	if kok_ == oyun.kayit.yaratici:
		var kim: String = "tur_" + oyun.kayit.yaratici.mod_ if oyun.kayit.yaratici.adim == 3 else "devam"
		for c in L:
			if c.get_meta("kim", "") == kim: return c
	if kok_ == oyun.uyanis.ad_kutu or kok_ == oyun.evcil.ad_kutu or kok_ == oyun.isaret.pen:      # ad yazılacak kutu
		for c in L:
			if c is LineEdit: return c
	if kok_ == oyun.konusma.kutu:
		for c in L:
			if c.get_meta("pri", false): return c
	for c in L:
		if _kayan(c) != null and not c is LineEdit: return c
	for c in L:
		if not _kapatan(c) and not c is LineEdit: return c
	return L[0]

func _sec(c: Control) -> void:
	secili = c
	var s := _kayan(c)
	if s != null: s.ensure_control_visible(c)
	var f := get_viewport().gui_get_focus_owner()
	if f != null: f.release_focus()
	_uzerine.call_deferred()

## fare üstündeymiş gibi: düğme parlar, ipucu kutusu çıkar
func _uzerine() -> void:
	if not _saglam(secili): return
	sec_yer = _orta(secili)
	var e := InputEventMouseMotion.new()
	e.device = SAHTE
	e.position = sec_yer; e.global_position = sec_yer; e.relative = Vector2(1, 0)
	get_viewport().push_input(e, true)

func _gez(dt: float, L: Vector2) -> void:
	if oturma > 0:      # pencere ya da sekme yeni açıldı: içeriği yerleşene kadar seçim ilk öğede durur
		oturma = 0 if not bosalt and (_yon_tus() != Vector2.ZERO or L.length() > 0.4) else oturma - 1
		var B := _adaylar()
		var ilk: Control = _ilk(B) if not B.is_empty() else null
		if ilk != null and ilk != secili: _sec(ilk)
	if not _saglam(secili) or (secili is BaseButton and secili.disabled):      # pencere yeniden çizildi: aynı yerdeki öğe seçili kalır
		kayip += 1
		if kayip < 3: return
		var A := _adaylar()
		if A.is_empty(): secili = null; return
		var yeni: Control = null
		if sec_yer == Vector2.ZERO: yeni = _ilk(A)
		else:
			var bd := 1e9
			for c in A:
				var d := _orta(c).distance_to(sec_yer)
				if d < bd: bd = d; yeni = c
		_sec(yeni)
	kayip = 0
	var v := _yon_tus()
	if v == Vector2.ZERO and L.length() > (0.2 if yon_ != Vector2i.ZERO else 0.4): v = L
	var y := Vector2i.ZERO
	if v != Vector2.ZERO: y = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	if y == Vector2i.ZERO:
		yon_ = y
		bosalt = false
		return
	if bosalt: return
	if y == yon_:
		tekrar -= dt
		if tekrar > 0.0: return
		tekrar = 0.11
	else: tekrar = 0.38
	yon_ = y
	fare_acik = false
	if secili is Slider and y.x != 0:
		secili.value += y.x * maxf(secili.step, (secili.max_value - secili.min_value) / 20.0)
		return
	var h := _komsu(Vector2(y))
	if h != null: _sec(h)

## o yöndeki en yakın öğe; aynı satır ve sütun önce gelir
func _komsu(y: Vector2) -> Control:
	var S := _rect(secili)
	var en: Control = null
	var bs := 1e9
	for c in _adaylar():
		if c == secili: continue
		var r := _rect(c)
		var d := r.get_center() - S.get_center()
		var ileri := d.dot(y)
		if ileri < 4.0: continue
		var yan := absf(d.dot(Vector2(y.y, y.x)))
		var bosluk := maxf(0.0, maxf(r.position.x - S.end.x, S.position.x - r.end.x)) if y.x == 0.0 else maxf(0.0, maxf(r.position.y - S.end.y, S.position.y - r.end.y))
		var kenar := (maxf(0.0, r.position.y - S.end.y) if y.y > 0.0 else maxf(0.0, S.position.y - r.end.y)) if y.x == 0.0 else (maxf(0.0, r.position.x - S.end.x) if y.x > 0.0 else maxf(0.0, S.position.x - r.end.x))
		if kenar == 0.0 and bosluk > 0.0: continue      # çaprazda ve o yönde ayrık değil
		var s := kenar + bosluk * 3.0 + yan * 0.12
		if s < bs: bs = s; en = c
	return en

func _sec_bas() -> void:
	if fare_acik: _tikla.call_deferred(fare)
	elif _saglam(secili):
		if secili is LineEdit: _harf_ac(secili)
		elif kok_ == oyun.env.canta and _kayan(secili) != null: _esya_sec()
		else: _tikla.call_deferred(_orta(secili))

## çantada eşyaya A: eşya seçilir, seçim halkası onun düğmelerine geçer (Eline al, Yere kur…); sola basınca listeye döner
func _esya_sec() -> void:
	var C = oyun.env.canta
	var yer := _orta(secili)
	_tikla.call_deferred(yer)
	for i in 3: await get_tree().process_frame
	if kok_ != C or not C.is_visible_in_tree(): return
	if C.secili == "":      # eşya zaten seçiliydi, basış seçimi bıraktı: yeniden seç
		_tikla(yer)
		for i in 3: await get_tree().process_frame
		if kok_ != C or not C.is_visible_in_tree(): return
	for b in C.dugmeler.get_children():
		if b is Button and not b.is_queued_for_deletion() and not b.disabled:
			oturma = 0
			_sec(b)
			return

## LB / RB: pencerenin en üstteki sekme sırasında önceki / sonraki
func _sekmeler() -> Array:
	if kok_ != null and kok_ == oyun.poyraz.harita: return []      # deniz haritasında sekme yok: LB / RB yanlışlıkla bölgeye götürmesin
	var L := _sekme_yeri(kok_) if kok_ != null else []
	if not L.is_empty(): return L
	var S := {}
	for c in _adaylar():
		if not c is Button or _kapatan(c) or _kayan(c) != null: continue
		var p: Node = c.get_parent()
		if not S.has(p): S[p] = []
		S[p].append(c)
	var en: Array = []
	for p in S:
		if S[p].size() < 2 or absf(_orta(S[p][0]).y - _orta(S[p][1]).y) > 12.0: continue
		if en.is_empty() or _orta(S[p][0]).y < _orta(en[0]).y - 4.0: en = S[p]
	return en

## ortak kalıptaki sekme satırı (pencere.gd)
func _sekme_yeri(n: Node) -> Array:
	for c in n.get_children():
		if c is Control and not c.visible: continue
		if c.has_meta("sekmeler"): return c.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())
		var L := _sekme_yeri(c)
		if not L.is_empty(): return L
	return []

func _sekme(y: int) -> void:
	var en := _sekmeler()
	if en.is_empty(): return
	var k := str(kok_.get_path())
	for i in en.size():
		if en[i].get_meta("secili", false): sekme_i[k] = i
	sekme_i[k] = wrapi(int(sekme_i.get(k, 0)) + y, 0, en.size())
	var b: Button = en[sekme_i[k]]
	sec_yer = Vector2.ZERO      # yeni sekmenin ilk öğesi
	secili = null
	oturma = 12
	fare_acik = false
	_tikla.call_deferred(_orta(b))

func _halka() -> void:
	if not _saglam(secili): return
	var r := _rect(secili).grow(4.0)
	var s := _kayan(secili)
	if s != null: r = r.intersection(_rect(s).grow(4.0))
	if r.size.x < 2.0: return
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.border_color = Color("#ffe27a").lerp(Color("#fff6d8"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
	st.set_border_width_all(3); st.set_corner_radius_all(9)
	st.shadow_color = Color(1, 0.85, 0.4, 0.28); st.shadow_size = 5
	ciz.draw_style_box(st, r)

var sekme_kok = null
var sekme_ := false
var sekme_t := 0
func _sekme_var() -> bool:      # her karede bütün pencereyi taramasın
	if kok_ != sekme_kok or Time.get_ticks_msec() > sekme_t:
		sekme_kok = kok_; sekme_t = Time.get_ticks_msec() + 500
		sekme_ = not _sekmeler().is_empty()
	return sekme_

func _serit_yaz(m: String) -> void:
	var t := ""
	var g := "R1" if ps else "RB"
	if m == "pencere" and kok_ != oyun.kayit.ana and kok_ != oyun.harita_k.pencere:      # haritanın kendi alt yazısı var
		t = "%s  Seç     %s  Geri" % [ad("topla"), ad("atil")]
		if not kok_ in [oyun.konusma.kutu, oyun.konusma.onay_kutu, oyun.kayit.yaratici, oyun.kayit.ic, oyun.uyanis.ad_kutu, harf] and _sekme_var(): t += "     %s / %s  Sekme" % [g.replace("R", "L"), g]
	elif m == "imlec": t = "Sağ çubuk  İmleç     %s  Koy     %s  Döndür     %s  Bitir" % [ad("topla"), ad("ye"), ad("atil")]
	serit.visible = t != ""
	if serit.text != t: serit.text = t
	serit.reset_size()
	var V := get_viewport().get_visible_rect().size
	serit.position = Vector2(12.0 if kok_ != oyun.kayit.yaratici else floorf((V.x - serit.size.x) / 2.0), V.y - serit.size.y - 10.0)      # yeni oyun ekranında solda Geri var

# ------------------------------------------------------------------ fare gibi
## pencerelerdeki düğmeye basış: yalnız arayüze gider, imleç yerinden oynamaz
func _yolla(p: Vector2, tus: MouseButton) -> void:
	for b in [true, false]:
		var e := InputEventMouseButton.new()
		e.device = SAHTE
		e.button_index = tus; e.pressed = b; e.factor = 1.0
		e.position = p; e.global_position = p
		if tus == MOUSE_BUTTON_LEFT and b: e.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(e, true)

func _tikla(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = SAHTE
	e.position = p; e.global_position = p; e.relative = Vector2(1, 0)
	get_viewport().push_input(e, true)
	_yolla(p, MOUSE_BUTTON_LEFT)

## yerleştirmede: basılı tutup sürüklemek de olur
func _fare_tus(t: MouseButton, basili: bool) -> void:
	if basili: tutulan[-1 if t == MOUSE_BUTTON_LEFT else -2] = "fare"
	var e := InputEventMouseButton.new()
	e.device = SAHTE
	e.button_index = t; e.pressed = basili
	e.position = fare; e.global_position = fare
	get_viewport().push_input(e, true)

## serbest imleç: dünyadaki yerleştirme gerçek fare konumunu okur, o da taşınır
func _fare_tasi() -> void:
	isinma = Time.get_ticks_msec() + 150
	var p: Vector2 = get_viewport().get_screen_transform() * fare
	if OS.get_name() == "Windows" and get_window().has_focus(): Input.warp_mouse(p)
	var e := InputEventMouseMotion.new()
	e.device = SAHTE
	e.position = p; e.global_position = p; e.relative = Vector2(1, 0)
	Input.parse_input_event(e)

# ------------------------------------------------------------------ ekrandaki harfler (ad vermek ve aramak için)
func _harf_ac(l: LineEdit) -> void:
	harf_hedef = l
	harf_buyuk = l.text == ""
	if harf == null:
		harf = PanelContainer.new()
		harf.set_meta("tema_yok", true)
		harf.add_theme_stylebox_override("panel", Tema.soz_kutu(16, 12))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		harf_yazi = Label.new()
		Tema.soz_yazi(harf_yazi, 28)
		harf_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(harf_yazi)
		harf_izgara = GridContainer.new()
		harf_izgara.columns = 11
		v.add_child(harf_izgara)
		harf.add_child(v)
		add_child(harf)
		move_child(harf, 0)
	harf.visible = true
	_harf_ciz()

func _harf_ciz() -> void:
	harf_yazi.text = harf_hedef.text if harf_hedef.text != "" else harf_hedef.placeholder_text
	harf_yazi.modulate.a = 1.0 if harf_hedef.text != "" else 0.5
	if harf_izgara.get_child_count() == 0:
		for h in "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZQWX".split("") + PackedStringArray(["Boşluk", "Sil", "Tamam"]):
			var b := Button.new()
			b.text = h
			b.set_meta("tema_yok", true)
			b.custom_minimum_size = Vector2(64, 54)
			b.add_theme_font_size_override("font_size", 23 if h.length() == 1 else 17)
			for d in ["normal", "hover", "pressed"]:
				var s := Tema.soz_kutu(6, 4)
				s.shadow_size = 0
				s.bg_color = Color("#7a3fc4") if d != "normal" or h == "Tamam" else Color("#2a1b45")
				b.add_theme_stylebox_override(d, s)
			b.pressed.connect(_harf_bas.bind(h))
			harf_izgara.add_child(b)
	harf.reset_size()
	harf.position = ((get_viewport().get_visible_rect().size - harf.size) / 2.0).floor()

func _harf_bas(h: String) -> void:
	if not is_instance_valid(harf_hedef): harf.visible = false; return
	var t := harf_hedef.text
	if h == "Tamam":      # yazma bitti: seçim pencerenin onay düğmesine geçer
		harf.visible = false
		kok_ = _kok()
		for c in _adaylar():
			if c is Button and c.text in ["Tamam", "Koy"]: _sec(c)
		return
	if h == "Sil": t = t.left(-1)
	else:
		if h == "Boşluk": h = " "
		elif t != "" and not t.ends_with(" "): h = "ı" if h == "I" else ("i" if h == "İ" else h.to_lower())
		t += h
	if harf_hedef.max_length > 0: t = t.left(harf_hedef.max_length)
	harf_hedef.text = t
	harf_hedef.text_changed.emit(t)
	_harf_ciz()
