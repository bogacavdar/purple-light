extends Node2D
## Karolar arası yumuşak geçiş (belge Godot › Grafik yenileme): Çayır'da çimle kumun (ve açık çimle koyu çimin) buluştuğu yerde
## düz karo kenarı yerine çim, komşu karoya düzensiz, dişli bir sacakla taşar (2–5 dünya pikseli, yarım piksellik ayrıntıyla);
## saçağın ucunda bir sıra koyu çim tonu. Desen karonun yerine göre sabittir (her açılışta aynı). Yalnız ekranda görünen
## karolar, kamera kıpırdayınca yeniden çizilir.

var oyun
var sacak := {}       # karo indeksi → [[yön, renk_açık, renk_koyu], …]  (yön: çimin geldiği taraf)
var _son := Vector2.INF

const CIM := [0, 1]   # tvar türü: açık çim, koyu çim
const KUM := 2

func kur(o) -> void:
	oyun = o
	z_index = -9
	var W: int = oyun.bw
	var H: int = oyun.bh
	var tv: PackedByteArray = oyun.tvar
	var renk := {0: [Color("#6ab04a"), Color("#4d8a36")], 1: [Color("#4a9a3c"), Color("#3a7a30")]}
	for k in [0, 1]:
		var yol := "res://art/zemin2x_%d.png" % k
		if ResourceLoader.exists(yol):
			var im: Image = load(yol).get_image()
			var rs := []; var gs := []; var bs := []
			for q in 81:
				var c0 := im.get_pixel((q % 9) * 28 + 3, (q / 9) * 28 + 3)
				rs.append(c0.r); gs.append(c0.g); bs.append(c0.b)
			rs.sort(); gs.sort(); bs.sort()
			var c := Color(rs[40], gs[40], bs[40])   # ortanca: ot öbekleri değil taban rengi
			renk[k] = [c, c.darkened(0.18)]
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			var k := int(tv[i]) >> 3
			if k != KUM and k != 1: continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var kk := int(tv[(y + d.y) * W + x + d.x]) >> 3
				# kuma çim taşar; koyu çime açık çim taşmaz, açık çime koyu çim taşmaz → yalnız kum ve (koyu çime) açık çim
				if (k == KUM and kk in CIM) or (k == 1 and kk == 0):
					if not sacak.has(i): sacak[i] = []
					sacak[i].append([d, renk[kk][0], renk[kk][1]])

func _process(_d: float) -> void:
	var c: Vector2 = oyun.kamera.get_screen_center_position()
	if c.distance_squared_to(_son) > 0.25:
		_son = c
		queue_redraw()

func _h(x: int, y: int, s: int) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 1000) / 1000.0

func _draw() -> void:
	if sacak.is_empty() or (oyun.magara != null and oyun.magara.icinde): return
	var T: int = oyun.T
	var W: int = oyun.bw
	var kam: Camera2D = oyun.kamera
	var vs := get_viewport_rect().size / kam.zoom
	var c := kam.get_screen_center_position()
	var x0 := maxi(0, int(floor((c.x - vs.x / 2) / T)) - oyun.bx0 - 1)
	var y0 := maxi(0, int(floor((c.y - vs.y / 2) / T)) - oyun.by0 - 1)
	var x1 := mini(W, int(ceil((c.x + vs.x / 2) / T)) - oyun.bx0 + 1)
	var y1 := mini(oyun.bh, int(ceil((c.y + vs.y / 2) / T)) - oyun.by0 + 1)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var L = sacak.get(y * W + x)
			if L == null: continue
			var bx := float((x + oyun.bx0) * T); var by := float((y + oyun.by0) * T)
			for e in L:
				var d: Vector2i = e[0]
				var ac: Color = e[1]; var ko: Color = e[2]
				# karonun çime bakan kenarı boyunca 32 yarım-piksel sütun; her sütunda dişli derinlik
				for j in 32:
					var t := j * 0.5
					var gx: int = (x + oyun.bx0) * 32 + j if d.y != 0 else (y + oyun.by0) * 32 + j
					var der: float = 2.0 + floor((sin(gx * 0.55) * 0.5 + 0.5) * 2.0 + _h(gx, d.x * 3 + d.y, 1) * 2.5) * 0.5 + (1.0 if _h(gx, d.x + d.y * 5, 2) > 0.82 else 0.0)
					var r: Rect2; var rk: Rect2
					match d:
						Vector2i(0, -1):   # çim yukarıda
							r = Rect2(bx + t, by, 0.5, der); rk = Rect2(bx + t, by + der, 0.5, 0.5)
						Vector2i(0, 1):
							r = Rect2(bx + t, by + T - der, 0.5, der); rk = Rect2(bx + t, by + T - der - 0.5, 0.5, 0.5)
						Vector2i(-1, 0):
							r = Rect2(bx, by + t, der, 0.5); rk = Rect2(bx + der, by + t, 0.5, 0.5)
						_:
							r = Rect2(bx + T - der, by + t, der, 0.5); rk = Rect2(bx + T - der - 0.5, by + t, 0.5, 0.5)
					draw_rect(r, ac)
					draw_rect(rk, ko)
