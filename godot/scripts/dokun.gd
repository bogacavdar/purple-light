extends Node
## Dokunmatik (web v132-dokun, v50-mob; belge Sistemler › Kontroller, Telefonda sütunu). Yalnızca dokunmatik ekranda:
## - Ekranın boş yerinde parmağı sürüklemek görünmez joystick'tir (yürür); çift dokunup sürüklemek koşturur.
## - Kısa dokunuş (12 px'ten az oynamış, 0,5 sn'den kısa): bir kişiye, çalıya, eşyaya dokunmak oraya yürütüp işini yaptırır;
##   boş bir yere dokunmak oraya yürütür.
## - Sağ altta dövüş düğmeleri: Vur (yürüdüğün yöne; yakında canavar varsa ona), Atıl, Savuş (yuvarlak; basılı tutmak gard),
##   Ulti (yalnızca çubuk doluyken görünür). Eylem ipucuna dokunmak F'nin işini yapar.
## - Ayarlar › Kontroller'deki düğme boyu (%60–200) uygulanır.

var oyun
var etkin := false
var kat: Control
var dugme := {}        # ad → Control
var kol: Control       # yürüme çemberi
var tutan := {}        # düğme → basan parmak
var joy_id := -1
var joy_bas := Vector2.ZERO
var joy_v := Vector2.ZERO
var dok := {}           # parmak → {p, t}
var son_dok := -10.0
var kos := false
var tam := Vector2.INF  # dokunulan boş yere yürüyüş

static var boy := 1.0

func kur(o) -> void:
	oyun = o
	etkin = DisplayServer.is_touchscreen_available()
	if not etkin: return
	kat = Control.new()
	kat.set_anchors_preset(Control.PRESET_FULL_RECT)
	kat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oyun.hud.add_child(kat)
	kol = Control.new()
	kol.set_anchors_preset(Control.PRESET_FULL_RECT)
	kol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kol.draw.connect(_kol_ciz)
	kat.add_child(kol)
	# küçük haritanın solunda, alet kemerinin üstünde: sağ başparmağın altı
	for d in [["vur", "Vur", Vector2(-240, -106), 44], ["topla", "Topla", Vector2(-340, -96), 40], ["savus", "Savuş", Vector2(-328, -186), 32], ["atil", "Atıl", Vector2(-246, -196), 32], ["kopek", "Ulti", Vector2(-410, -166), 30]]:
		dugme[d[0]] = _dugme(d[0], d[1], d[2], d[3])
	# eylem ipucu dokunulabilir
	oyun.istem.yazi.mouse_filter = Control.MOUSE_FILTER_STOP
	oyun.istem.yazi.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: oyun.toplama.f_bas())

## yürüme çemberi: boşta sol altta soluk durur, parmak sürüklenince parmağın altına gelir
func _kol_ciz() -> void:
	var V: Vector2 = kol.size
	var acik := joy_id >= 0
	var m := joy_bas if acik else Vector2(120, V.y - 120)
	kol.draw_circle(m, 62.0, Color(0.05, 0.04, 0.09, 0.34 if acik else 0.22))
	kol.draw_arc(m, 62.0, 0, TAU, 48, Color(0.86, 0.74, 1, 0.75 if acik else 0.4), 2.5, true)
	kol.draw_circle(m + joy_v.limit_length(44.0), 26.0, Color(0.86, 0.74, 1, 0.6 if acik else 0.3))

## düğmeye basmak o işin tuşuna basmaktır; olay olarak gider ki pencereler ve hikâye adımları da duysun
func _bas(eylem: String, basili: bool) -> void:
	if Input.is_action_pressed(eylem) == basili: return
	var e := InputEventAction.new()
	e.action = eylem; e.pressed = basili
	Input.parse_input_event(e)

func _dugme(eylem: String, yazi: String, yer: Vector2, r: float) -> Control:
	var b := Control.new()
	b.set_meta("yer", yer)
	b.set_meta("r", r)
	b.set_meta("yazi", yazi)
	b.set_meta("hazir", false)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.draw.connect(func():
		var R: float = b.size.x / 2.0
		if R < 4.0: return
		var basili: bool = tutan.has(eylem)
		var parlak: bool = b.get_meta("hazir")
		b.draw_circle(Vector2(R, R), R, Color(0.32, 0.18, 0.5, 0.92) if basili else Color(0.07, 0.05, 0.11, 0.78))
		b.draw_arc(Vector2(R, R), R - 2.0, 0, TAU, 48, Color("#f2c94c") if basili or parlak else Color(0.86, 0.74, 1, 0.8), 3.0, true)
		var f := ThemeDB.fallback_font
		var t: String = b.get_meta("yazi")
		var fs := int(R * 0.46)
		while fs > 9 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > R * 1.7: fs -= 1
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		b.draw_string(f, Vector2(R - w / 2.0, R + fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.96)))
	b.gui_input.connect(func(e):
		if not (e is InputEventScreenTouch or e is InputEventMouseButton): return
		if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION:
			b.accept_event(); return      # aynı dokunuşun fare kopyası
		if e.pressed:
			tutan[eylem] = e.index if e is InputEventScreenTouch else -1
			_bas(eylem, true)
		else:
			tutan.erase(eylem)
			_bas(eylem, false)
		b.queue_redraw()
		b.accept_event())
	kat.add_child(b)
	return b

## Topla düğmesinde yapılacak iş yazar: Al, Konuş, Kes, Kaz… (istem.gd'nin bulduğu iş)
func _is_adi() -> String:
	var y: Label = oyun.istem.yazi
	if not y.visible: return ""
	var t: String = str(oyun.istem.is_adi).to_lower()
	if t == "": return ""
	for k in [["konuş", "Konuş"], ["al:", "Al"], ["silkele", "Silkele"], [" kes", "Kes"], ["kaz ", "Kaz"], ["oltayı", "Çek"], ["balık", "Balık"], ["çık", "Çık"], ["mağara", "Gir"], ["pişir", "Pişir"], ["ver", "Ver"]]:
		if t.contains(k[0]): return k[1]
	return "Topla"

## eğitim yazılarındaki klavye tuşları telefonda ekrandaki düğmenin adıyla görünür
static func yazi(t: String) -> String:
	if not DisplayServer.is_touchscreen_available(): return t
	for k in [["[b]X[/b] tuşuna bas", "[b]Yemek[/b] düğmesine dokun"], ["[b]Tab[/b] tuşuna bas", "[b]El yapımı[/b] düğmesine dokun"], ["[b]Y[/b] tuşuna bas", "[b]Yetenekler[/b] düğmesine dokun"],
			["Yemek için [b]X[/b]", "Yemek için [b]Yemek[/b] düğmesi"], ["[b]Boşluk[/b]", "[b]Atıl[/b] düğmesi"], ["[b]WASD[/b] ya da oklarla", "sol alttaki çemberle"],
			["[b]sol tık[/b]: tıkladığın yöne", "[b]Vur[/b] düğmesi: baktığın yöne"], ["[b]sağ tık[/b] ya da [b]E[/b]", "[b]Savuş[/b] düğmesi"], ["[b]F[/b]'ye bas", "[b]Topla[/b] düğmesine bas"], ["[b]F[/b]", "[b]Topla[/b] düğmesi"]]:
		t = t.replace(k[0], k[1])
	var r := RegEx.create_from_string("\\[b\\](\\d+)\\[/b\\] tuşuna bas")
	return r.sub(t, "alttaki [b]$1[/b] numaralı kutuya dokun", true)

func _process(_dt: float) -> void:
	if not etkin: return
	var V: Vector2 = kat.get_viewport_rect().size
	var acik: bool = not oyun.basta and not oyun.hud_menu.kapli() and not oyun.konusma.visible and not oyun.sahne.acik
	kat.visible = acik
	if not acik:
		for k in tutan.keys(): _bas(k, false)
		tutan.clear()
		joy_id = -1; joy_v = Vector2.ZERO
	kol.queue_redraw()
	var dik := V.x < V.y
	var is_adi := _is_adi()
	var top: Control = dugme.topla
	if top.get_meta("hazir") != (is_adi != "") or (is_adi != "" and top.get_meta("yazi") != is_adi):
		top.set_meta("hazir", is_adi != ""); top.set_meta("yazi", is_adi if is_adi != "" else "Topla")
		top.queue_redraw()
	for k in dugme:
		var b: Control = dugme[k]
		var r: float = float(b.get_meta("r")) * boy
		b.size = Vector2(r * 2.0, r * 2.0)
		var y: Vector2 = b.get_meta("yer") * boy
		if dik: y += Vector2(150, -190) * boy      # dikey ekranda düğmeler küçük haritanın üstünde
		b.position = V + y - Vector2(r, r)
		if dik and oyun.kh_resim != null: b.position.y += oyun.kh_resim.get_parent().offset_bottom + 10.0      # dikey ekranda harita yukarı çıkınca düğmeler de çıkar
		if k == "kopek": b.visible = oyun.dovus != null and oyun.dovus.ulti_hazir()
		if k == "atil": b.visible = oyun.oyuncu.bilir("S1") or (oyun.ders != null and oyun.ders.acik)
		if k == "vur" or k == "savus": b.visible = not oyun.ogr.sade() or (k == "vur" and oyun.istem.vur_isi)     # hikâye yolunda dövüş yok; vuruş isteyen iş varsa Vur çıkar
	# boş yere dokununca yürüyüş
	if tam != Vector2.INF:
		if joy_id >= 0 or oyun.oyuncu.position.distance_to(tam) < 6.0 or oyun.oyuncu.kilit: tam = Vector2.INF

## oyuncu.gd klavye yönü yokken okur
func yon() -> Vector2:
	if not etkin: return Vector2.ZERO
	if joy_id >= 0 and joy_v.length() > 6.0:
		oyun.oyuncu.kosu_kol = kos
		return joy_v.limit_length(60.0) / 60.0
	if tam != Vector2.INF: return (tam - oyun.oyuncu.position).normalized()
	return Vector2.ZERO

func _input(e: InputEvent) -> void:
	if not etkin or oyun.basta: return
	if e is InputEventScreenTouch:
		if e.pressed:
			dok[e.index] = {p = e.position, t = Time.get_ticks_msec() / 1000.0}
		else:
			var d = dok.get(e.index, null)
			dok.erase(e.index)
			if e.index == joy_id:
				joy_id = -1; joy_v = Vector2.ZERO; kos = false
			for k in tutan.keys():      # parmak düğmenin dışında kalksa da bırakılır
				if tutan[k] == e.index:
					tutan.erase(k); _bas(k, false); dugme[k].queue_redraw()
			if d != null and e.position.distance_to(d.p) < 12.0 and Time.get_ticks_msec() / 1000.0 - float(d.t) < 0.5 and not _ui_ustunde(e.position, e.index):
				_dokunus(e.position)
	elif e is InputEventScreenDrag:
		var d = dok.get(e.index, null)
		if d == null: return
		if joy_id != e.index and _ui_ustunde(d.p, e.index): return
		if joy_id < 0 and e.position.distance_to(d.p) >= 12.0 and not oyun.pencere_acik():
			joy_id = e.index
			joy_bas = d.p
			var simdi := Time.get_ticks_msec() / 1000.0
			kos = simdi - son_dok < 0.35   # çift dokunup sürükle: koş
			tam = Vector2.INF
			oyun.kontrol.hedef = null
		if e.index == joy_id: joy_v = e.position - joy_bas

func _ui_ustunde(p: Vector2, parmak := 0) -> bool:
	# fare yalnız ilk parmağı izler; öbür parmaklarda düğmelere yerinden bakılır
	if parmak == 0 and tutan.is_empty():
		var c = oyun.get_viewport().gui_get_hovered_control()
		if c != null and c != kat: return true
	for k in dugme:
		if dugme[k].visible and dugme[k].get_global_rect().has_point(p): return true
	return false

func _dokunus(p: Vector2) -> void:
	son_dok = Time.get_ticks_msec() / 1000.0
	if oyun.pencere_acik() or oyun.konusma.visible: return
	var w: Vector2 = oyun.get_viewport().get_canvas_transform().affine_inverse() * p
	if oyun.kontrol.tikla(w): return
	tam = w
