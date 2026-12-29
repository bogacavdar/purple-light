extends CanvasGroup
## Gölgeler (belge Godot › Grafik-7): ağaçların, kişilerin, canlıların, kayaların ve kahramanın kendi biçiminde yere düşen gölgesi.
## Gündüz güneşten: sabah batıya, akşam doğuya uzar, öğlen kısalır; kapalı havada solar. Gece en yakın ateş ya da meşaleden: ışıktan
## kaçar, uzaklaştıkça söner. Hepsi tek kat halinde birleşir, üst üste binen gölgeler iki kat koyulaşmaz.

const KOVA := 128.0

var oyun
var ciz := Node2D.new()
var esya: Array = []      # gölgesi düşen öbür resimler (çadır)
var _kova := {}
var _n := -1
var _isik: Array = []     # gece: [yer, yarıçap]
var _gun := Vector2.ZERO  # gündüz: bir piksellik boyun yere düşen yönü ve uzunluğu

func kur(o) -> void:
	oyun = o
	z_index = -7
	fit_margin = 0.0; clear_margin = 0.0
	ciz.draw.connect(_ciz)
	add_child(ciz)

func _process(_d: float) -> void:
	var ic: bool = oyun.basta or oyun.magara.icinde
	visible = not ic
	if ic: return
	var Z = oyun.zaman
	var k: float = Z.karanlik()
	var gunduz: float = 1.0 - smoothstep(0.15, 0.6, k)
	_isik.clear()
	if gunduz > 0.0:
		var t: float = clampf((Z.dk - 330.0) / 870.0, 0.0, 1.0) * 2.0 - 1.0     # -1 doğuş, 0 öğle, 1 batış
		_gun = Vector2(t * 1.25 + 0.12, -0.42 - 0.12 * absf(t))
		self_modulate.a = 0.34 * gunduz * (1.0 - 0.7 * oyun.hava.kapali())
	else:
		var P: Vector2 = oyun.oyuncu.position
		if oyun.mesale.elde() != null: _isik.append([P + Vector2(4, -2), oyun.mesale.yaricap()])
		for l in Z.isiklar:
			if l.position.distance_squared_to(P) < 360000.0: _isik.append([l.position, l.texture_scale * 98.0])
		var f = oyun.ogr.get("fener")
		if f != null and f.enabled: _isik.append([f.global_position, f.texture_scale * 98.0])
		self_modulate.a = 0.5 * smoothstep(0.6, 0.85, k)
	visible = self_modulate.a > 0.01
	if visible: ciz.queue_redraw()

func _kovala() -> void:
	_n = oyun.agaclar.size() + oyun.dugumler.size() * 7
	_kova.clear()
	for a in oyun.agaclar: _koy(a)
	for d in oyun.dugumler:
		if is_instance_valid(d) and d.get_node_or_null("golge") != null: _koy(d)     # maden kayası ve çalı

func _koy(a) -> void:
	if not is_instance_valid(a): return
	var q := Vector2i((a.position / KOVA).floor())
	if not _kova.has(q): _kova[q] = []
	_kova[q].append(a)

func _ciz() -> void:
	if _n != oyun.agaclar.size() + oyun.dugumler.size() * 7: _kovala()
	var vs: Vector2 = get_viewport_rect().size / oyun.kamera.zoom
	var vr := Rect2(oyun.kamera.get_screen_center_position() - vs / 2.0, vs).grow(96.0)
	var a0 := Vector2i((vr.position / KOVA).floor())
	var a1 := Vector2i((vr.end / KOVA).floor())
	for y in range(a0.y, a1.y + 1):
		for x in range(a0.x, a1.x + 1):
			for a in _kova.get(Vector2i(x, y), []):
				if not is_instance_valid(a) or not a.visible: continue
				if a is Sprite2D:
					if a.canli: _spr(a, 0.0, a.position)
				elif a.spr != null: _spr(a.spr, 4.0, a.position)
	var o = oyun.oyuncu
	if o.visible and not oyun.sandalda(): _spr(o.spr, 3.0, o.position)
	for e in esya:
		if is_instance_valid(e) and e.visible and vr.has_point(e.position): _spr(e, 0.0, e.position)
	for n in oyun.kisiler:
		if is_instance_valid(n) and n.visible and vr.has_point(n.position): _spr(n.spr, 3.0, n.position)
	for c in oyun.canlilari_ver():
		if c.visible and vr.has_point(c.position): _spr(c.spr, 1.0, c.position)
	ciz.draw_set_transform(Vector2.ZERO)

## bir resmi ayağından (ayak + dy) yere yatırır
func _spr(sp: Sprite2D, dy: float, ayak: Vector2) -> void:
	if sp == null or sp.texture == null or not sp.visible: return
	var yer := ayak + Vector2(0, dy)
	if _isik.is_empty():
		if oyun.zaman.karanlik() < 0.6: _yatir(sp, yer, _gun, 1.0)
		return
	for L in _isik:
		var d: Vector2 = yer - L[0]
		var u := d.length()
		if u > L[1] or u < 7.0: continue
		var k: float = u / L[1]
		var y := d / u
		_yatir(sp, yer, Vector2(y.x, y.y * 0.8) * (0.55 + 0.9 * k), 1.0 - k * k)

func _yatir(sp: Sprite2D, yer: Vector2, yon: Vector2, koyu: float) -> void:
	var fw: float = sp.texture.get_width() / float(sp.hframes)
	var fh: float = sp.texture.get_height() / float(sp.vframes)
	var src := Rect2((sp.frame % sp.hframes) * fw, (sp.frame / sp.hframes) * fh, fw, fh)
	var of := sp.offset - (Vector2(fw, fh) / 2.0 if sp.centered else Vector2.ZERO)
	var g := sp.global_transform
	if sp.rotation != 0.0 and sp.get_parent() is Node2D: g = sp.get_parent().global_transform * Transform2D(0.0, sp.scale, 0.0, Vector2.ZERO)
	var sol := g * of - yer
	# resmin yukarısı (−y) gölgenin yönüne döner; eni korunur, yassılmasın diye yatay ışıkta hafifçe açılır
	var en := Vector2(absf(g.get_scale().x), 0.0)
	var by := -yon * absf(g.get_scale().y)
	if absf(by.y) < 0.12: by.y = 0.12 * (1.0 if by.y >= 0.0 else -1.0)
	var bas := yer + Vector2(sol.x, 0.0) - yon * sol.y
	if sp.flip_h:
		bas += en * fw; en = -en
	ciz.draw_set_transform_matrix(Transform2D(en, by, bas))
	ciz.draw_texture_rect_region(sp.texture, Rect2(0, 0, fw, fh), src, Color(0, 0, 0, koyu))
