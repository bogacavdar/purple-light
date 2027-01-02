class_name Boyut
extends RefCounted
## Pencereler kenarından büyütülür (belge Sistemler › Arayüz › Pencerelerin boyutu): farenin olduğu bilgisayarda açılır pencereler
## sol, sağ ve alt kenarından (ve alt köşelerinden) çekilerek büyür ya da küçülür; kenara gelince imleç çift ok olur. Pencere ekranın
## ortasında kalır, iki yana eşit büyür. Yazılar ve düğmeler büyümez, yalnız pencere genişler. En küçük 360 × 260, en büyük ekran kadar.
## Her pencere türünün boyutu oyun açık kaldığı sürece hatırlanır. Dokunmatik ekranda yoktur.

const KENAR := 7.0
static var hafiza := {}
static var olcekli := false
static var yenile := func(): pass      # televizyon seçeneği değişince ölçeği yeniden kurar
const TEL := 480.0      # telefonda kısa kenar kaç birim sayılır
const KAPAT_EN := 56.0  # telefonda pencerenin sağında ✕ için kalan yer

## arayüz ölçeği (belge Telefonda boyut ve kapatma, Yazıların netliği): telefonda kısa kenar 480 birim, tablette ekran yoğunluğu,
## bilgisayarda ekran yoğunluğu ya da büyük pencerede yükseklik / 860; pencere en az 960 × 600 birim kalır
static func olcek_kur(w: Window) -> void:
	if olcekli: return
	olcekli = true
	var dok := DisplayServer.is_touchscreen_available()
	var f := func():
		var kisa := float(mini(w.size.x, w.size.y))
		var yogun := maxf(1.0, DisplayServer.screen_get_scale())
		var k := kisa / TEL if kisa / yogun < TEL else yogun
		if not dok: k = maxf(1.0, minf(snappedf(maxf(yogun, w.size.y / (650.0 if Ayarlar.tv else 860.0)) - 0.12, 0.25), minf(w.size.x / 960.0, w.size.y / 600.0)))
		if kisa > 0.0 and not is_equal_approx(k, w.content_scale_factor): w.content_scale_factor = k
	yenile = f
	Ayarlar.yukle()
	w.size_changed.connect(f)
	f.call()
	w.get_tree().node_added.connect(_kaydir)

## kayan listelerin içindeki düğmeler dokunuşu ve fare tekerleğini listeye de geçirir: parmak ya da fare düğmenin üstündeyken de liste kayar
static func _kaydir(n: Node) -> void:
	if n is ScrollContainer: n.scroll_deadzone = 10
	elif n is Control and n.mouse_filter == Control.MOUSE_FILTER_STOP and not (n is Range or n is LineEdit or n is ColorRect):
		var u := n.get_parent()
		while u is Control:
			if u is ScrollContainer:
				n.mouse_filter = Control.MOUSE_FILTER_PASS
				return
			u = u.get_parent()

## sabit boyutlu pencere telefonda sığmıyorsa oranı bozulmadan küçülür
static func sigdir(p: Control) -> void:
	if not DisplayServer.is_touchscreen_available(): return
	var f := func():
		if not p.is_visible_in_tree(): return
		var V: Vector2 = p.get_viewport_rect().size
		var s := minf(1.0, minf((V.x - 2.0 * KAPAT_EN) / p.size.x, (V.y - 12.0) / p.size.y))
		p.pivot_offset = p.size / 2.0
		p.scale = Vector2(s, s)
		p.global_position = (V - p.size * s) / 2.0
	p.visibility_changed.connect(func(): f.call_deferred())
	p.resized.connect(func(): f.call_deferred())

## pencereyi büyütülebilir yap; ad: hatırlama anahtarı
static func bagla(p: Control, ad: String) -> void:
	if DisplayServer.is_touchscreen_available():
		# telefonda ve tablette pencere bütün ekranı kaplar, içerik kendi içinde kayar (belge Telefonda bütün pencereler)
		p.visibility_changed.connect(func():
			if not p.visible: return
			var V: Vector2 = p.get_viewport_rect().size
			p.custom_minimum_size = V - Vector2(8.0 + KAPAT_EN, float(p.env.kemer_kutu.size.y) + 22.0 if ad == "canta" else 8.0)     # envanterin altında alet kemeri görünür kalır
			p.size = p.custom_minimum_size
			p.position = Vector2(4, 4)
			(func(): p.position = Vector2(4, 4)).call_deferred())
		return
	var D := {tut = "", bas = Vector2.ZERO, boy0 = Vector2.ZERO}
	if hafiza.has(ad): p.custom_minimum_size = hafiza[ad]
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion:
			if D.tut != "":
				var d: Vector2 = e.global_position - D.bas
				var y: Vector2 = D.boy0
				var V: Vector2 = p.get_viewport_rect().size
				if D.tut.contains("s"): y.x = D.boy0.x - 2.0 * d.x
				if D.tut.contains("r"): y.x = D.boy0.x + 2.0 * d.x
				if D.tut.contains("b"): y.y = D.boy0.y + d.y
				y = y.clamp(Vector2(360, 260), V - Vector2(8, 8))
				p.custom_minimum_size = y
				p.size = y
				p.position = Vector2(((V.x - y.x) / 2.0), clampf(p.position.y, 4.0, V.y - y.y - 4.0)).floor()
				hafiza[ad] = y
				p.accept_event()
			else:
				p.mouse_default_cursor_shape = _imlec(_kenar(p, e.position))
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				var k := _kenar(p, e.position)
				if k != "":
					D.tut = k; D.bas = e.global_position; D.boy0 = p.size
					p.accept_event()
			elif D.tut != "":
				D.tut = ""
				p.accept_event())

static func _kenar(p: Control, at: Vector2) -> String:
	var k := ""
	if at.y > p.size.y - KENAR: k += "b"
	if at.x < KENAR: k += "s"
	elif at.x > p.size.x - KENAR: k += "r"
	return k

static func _imlec(k: String) -> Control.CursorShape:
	if k == "": return Control.CURSOR_ARROW
	if k == "b": return Control.CURSOR_VSIZE
	if k == "s" or k == "r": return Control.CURSOR_HSIZE
	return Control.CURSOR_FDIAGSIZE if k == "br" else Control.CURSOR_BDIAGSIZE
