## Sudaki yansımalar (belge Godot › Grafik-4): kıyıdaki ağaçların, kişilerin, canlıların ve kahramanın suda soluk, mavimsi ters
## yansıması (yalnız su karolarına düşen kısmı). Suyun kendisi, köpük ve parıltılar zemin.gdshader'da.
extends Node2D

var oyun

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var vs: Vector2 = get_viewport_rect().size / oyun.kamera.zoom
	_yansima(Rect2(oyun.kamera.get_screen_center_position() - vs / 2.0, vs).grow(8.0))

# ------------------------------------------------------------------ yansıma
var _agac_kova := {}
var _kova_n := -1
const YANSI := Color(0.62, 0.78, 1.0, 0.26)

func _sulu(p: Vector2) -> bool:
	var k: int = oyun.tile_at(p)
	return k >= 3 and k != 5

## bir resmin (bölgesi src, dünyada sol üstü at, ölçek sc, ayağı foot) ayak çizgisine göre ters yansımasını yalnız su karolarına çizer
func _ters(tex: Texture2D, src: Rect2, at: Vector2, sc: float, foot: float, renk: Color, flip: bool) -> void:
	var T: int = oyun.T
	var ws := src.size * sc
	var y_alt := foot + (foot - at.y)
	var r0 := Rect2(at.x, foot, ws.x, y_alt - foot)
	if r0.size.y <= 0.0: return
	var cx0 := int(floor(r0.position.x / T)); var cx1 := int(floor(r0.end.x / T))
	var cy0 := int(floor(r0.position.y / T)); var cy1 := int(floor(r0.end.y / T))
	for cy in range(cy0, cy1 + 1):
		for cx in range(cx0, cx1 + 1):
			var cell := Rect2(cx * T, cy * T, T, T)
			if not _sulu(cell.get_center()): continue
			var q := cell.intersection(r0)
			if q.size.x <= 0.0 or q.size.y <= 0.0: continue
			var oy0 := foot - (q.end.y - foot)      # q'nun aynadaki üst ucu (dünya)
			var sx := q.position.x - at.x
			if flip: sx = ws.x - (sx + q.size.x)
			var sr := Rect2(src.position.x + sx / sc, src.position.y + (oy0 - at.y) / sc, q.size.x / sc, q.size.y / sc)
			if sr.position.y < src.position.y:
				var cut := src.position.y - sr.position.y
				if cut * sc >= q.size.y: continue
				sr.position.y += cut; sr.size.y -= cut; q.size.y -= cut * sc
			draw_set_transform(Vector2(0, q.position.y + q.end.y), 0.0, Vector2(1, -1))
			var dst := Rect2(q.position.x, q.position.y, q.size.x, q.size.y)
			if flip: dst = Rect2(q.end.x, q.position.y, -q.size.x, q.size.y)
			draw_texture_rect_region(tex, dst, sr, renk)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## bir Sprite2D'nin yansıması (çerçeveli ya da ölçekli olabilir); ayak = düğümün konumu + ayak_dy
func _spr(sp: Sprite2D, ayak_dy: float, renk: Color) -> void:
	if sp == null or not sp.is_visible_in_tree() or sp.texture == null: return
	var tx: Texture2D = sp.texture
	var fw: float = tx.get_width() / float(sp.hframes); var fh: float = tx.get_height() / float(sp.vframes)
	var src := Rect2((sp.frame % sp.hframes) * fw, (sp.frame / sp.hframes) * fh, fw, fh)
	var sc: float = absf(sp.global_scale.x)
	var o := sp.offset
	if sp.centered: o -= Vector2(fw, fh) / 2.0
	var gp: Vector2 = sp.global_position
	var at := gp + o * sc
	if sp.flip_h and sp.centered: at.x = gp.x - (o.x + fw) * sc
	_ters(tx, src, at, sc, gp.y + ayak_dy, renk, sp.flip_h)

var _dug_kova := {}
var _dug_n := -1
func _kova(L: Array, kova: Dictionary) -> void:
	kova.clear()
	for a in L:
		if not is_instance_valid(a): continue
		var k := Vector2i(int(floor(a.position.x / 128.0)), int(floor(a.position.y / 128.0)))
		if not kova.has(k): kova[k] = []
		kova[k].append(a)

func _yakin_su(p: Vector2, boy: float) -> bool:
	var dy := 4.0
	while dy <= boy:
		if _sulu(Vector2(p.x, p.y + dy)): return true
		dy += 10.0
	return false

func _yansima(vr: Rect2) -> void:
	if oyun.magara != null and oyun.magara.icinde: return
	if _kova_n != oyun.agaclar.size():
		_kova_n = oyun.agaclar.size(); _kova(oyun.agaclar, _agac_kova)
	if _dug_n != oyun.dugumler.size():
		_dug_n = oyun.dugumler.size(); _kova(oyun.dugumler, _dug_kova)
	var renk := YANSI
	renk.a *= 1.0 - 0.6 * (oyun.zaman.karanlik() if oyun.zaman != null else 0.0)
	var vx0 := int(floor(vr.position.x / 128.0)) - 1; var vy0 := int(floor(vr.position.y / 128.0)) - 1
	for ky in range(vy0, int(floor(vr.end.y / 128.0)) + 1):
		for kx in range(vx0, int(floor(vr.end.x / 128.0)) + 1):
			var kk := Vector2i(kx, ky)
			for a in _agac_kova.get(kk, []):
				if is_instance_valid(a) and a.visible and a.spr != null and _yakin_su(a.position + Vector2(0, 6), 40.0): _spr(a.spr, 6.0 - a.spr.position.y, renk)
			for d in _dug_kova.get(kk, []):
				if is_instance_valid(d) and d.canli and d.visible and _yakin_su(d.position, 14.0): _spr(d, 0.0, renk)
	# kahraman, kişiler ve canlılar
	var o = oyun.oyuncu
	if oyun.ogr != null and oyun.ogr.get("sandal") != null and oyun.ogr.sandal.visible: _spr(oyun.ogr.sandal, -3.0, renk)
	if o != null and not oyun.sandalda() and _yakin_su(o.position + Vector2(0, 5), 20.0): _spr(o.spr, 5.0, renk)
	for n in oyun.kisiler:
		if is_instance_valid(n) and n.visible and vr.has_point(n.position) and _yakin_su(n.position, 20.0):
			for c in n.get_children(): if c is Sprite2D: _spr(c, 0.0, renk); break
	for c in oyun.canlilari_ver():
		if is_instance_valid(c) and c.visible and vr.has_point(c.position) and c.spr != null and _yakin_su(c.position, 16.0): _spr(c.spr, c.position.y - c.spr.global_position.y, renk)
