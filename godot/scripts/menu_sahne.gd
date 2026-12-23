## Ana menünün gece sahnesi: web v48-b5'in (drawTitle, buildIsland, hdIsland) karşılığı; hep gece (T5.p = 0,6, n = 1).
## Belge: Oyun akışı › Açılış › Ana menü görünümü; Platformlar › Ana menü web'deki gibi.
## Sahne 180 birim yüksek, iki kat incelikte (360 px) küçük bir görüntüye çizilir, ekrana piksel piksel büyütülür.
## Üç katman: alt (gök, deniz, ada), isik (toplamalı mor ışık), ust (zerreler, sis, gözler, ateş böcekleri, kenar karartma).
extends TextureRect

const HC := 180.0
const HZ := 96.0
const WL := 130
const GOK := ["#0C0720", "#1C0F38", "#4A2266", "#93477F", "#C26A92"]
const DENIZ := ["#3B2A5E", "#22204A", "#0B0A1F"]
const TON := Color("#9a90c0")
const CIM := ["#143723", "#1D4A2C", "#275E35", "#347640", "#4F954B", "#76B85E"]
const KAYA := ["#33283F", "#4A3C5C", "#63537A", "#8371A0", "#A796C4"]
const KUM := ["#9C7556", "#C19A74", "#DDB98F"]

var vp: SubViewport
var alt: Node2D
var isik: Node2D
var ust: Node2D
var Wc := 0                 # sahnenin genişliği (birim; 240–420)
var acc := Color("#B57BFF")
var t := 0.0
var cizim_t := 0.0
var bekle_t := 0.0
# ada
var im: Image
var cx := 0
var R := 0
var surf := {}
var ates = null
var kayik := Vector2i.ZERO
var rs := 1
# hazır resimler
var T_ada: Texture2D
var T_kenar: Texture2D
var T_sis: Texture2D
var T_aurora: Texture2D
var T_gok: Texture2D
var T_deniz: Texture2D
var T_hale: Texture2D
var T_isin: Texture2D
var T_carp: Texture2D
var T_kose: Texture2D
var T_ay: Texture2D
# yaşayanlar
var yildizlar := []
var bocekler := []
var bulutlar := []
var cicekler := []
var kayan = null
var isinlar := []
var zerreler := []
var gozler := []
var sonraki_isin := 0.0
var sonraki_goz := 0.0

static func _yv(v: float) -> int:     # JS Math.round
	return floori(v + 0.5)

static func _yum(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)

func _r5() -> float:
	rs = (rs * 16807) % 2147483647
	return rs / 2147483647.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.disable_3d = true
	add_child(vp)
	alt = Node2D.new(); isik = Node2D.new(); ust = Node2D.new()
	for n in [alt, isik, ust]:
		n.scale = Vector2(2, 2)
		vp.add_child(n)
	var top := CanvasItemMaterial.new()
	top.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	isik.material = top
	alt.draw.connect(_alt_ciz)
	isik.draw.connect(_isik_ciz)
	ust.draw.connect(_ust_ciz)
	texture = vp.get_texture()
	T_hale = _yuvar([0.0, 1.0], [Color.WHITE, Color(1, 1, 1, 0)])
	T_carp = _yuvar([0.0, 0.35, 1.0], [Color(0.882, 0.706, 1.0, 0.7), Color(0.588, 0.314, 1.0, 0.28), Color(0.471, 0.235, 1.0, 0.0)])
	T_isin = _serit([0.0, 0.5, 1.0], [Color(0.549, 0.235, 1.0, 0.0), Color(0.647, 0.373, 1.0, 0.42), Color(0.549, 0.235, 1.0, 0.0)], false)
	var g := []
	for c in GOK: g.append(Color(c))
	T_gok = _serit([0.0, 0.25, 0.5, 0.75, 1.0], g, true)
	T_deniz = _serit([0.0, 0.25, 1.0], [Color(DENIZ[0]), Color(DENIZ[1]), Color(DENIZ[2])], true)
	T_ay = _ay_yap()

func vurgu(c: Color) -> void:
	if c == acc: return
	acc = c
	if Wc > 0: _vurgulu()

func _process(dt: float) -> void:
	if not is_visible_in_tree() or size.y < 2.0: return
	dt = minf(0.1, dt)
	t += dt; cizim_t += dt; bekle_t += dt
	var w := clampi(_yv(HC * size.x / size.y), 240, 420)
	if w != Wc and (Wc == 0 or bekle_t > 0.25):     # pencere sürüklenirken ada her karede yeniden kurulmaz
		bekle_t = 0.0
		_kur(w)
	if cizim_t < 0.03: return
	_yasat(minf(0.1, cizim_t))
	cizim_t = 0.0
	alt.queue_redraw(); isik.queue_redraw(); ust.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

# ------------------------------------------------------------------ hazırlık
func _gr(o: Array, c: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(o)
	g.colors = PackedColorArray(c)
	return g

func _yuvar(o: Array, c: Array) -> GradientTexture2D:
	var x := GradientTexture2D.new()
	x.width = 256; x.height = 256
	x.fill = GradientTexture2D.FILL_RADIAL
	x.fill_from = Vector2(0.5, 0.5); x.fill_to = Vector2(1.0, 0.5)
	x.gradient = _gr(o, c)
	return x

func _serit(o: Array, c: Array, dikey: bool) -> GradientTexture2D:
	var x := GradientTexture2D.new()
	x.width = 4 if dikey else 128
	x.height = 256 if dikey else 4
	x.fill_from = Vector2.ZERO
	x.fill_to = Vector2(0, 1) if dikey else Vector2(1, 0)
	x.gradient = _gr(o, c)
	return x

func _ay_yap() -> Texture2D:
	var a := Image.create(21, 21, false, Image.FORMAT_RGBA8)
	for j in 21:
		for i in 21:
			var dx := i * 0.5 - 5.0
			var dy := j * 0.5 - 5.0
			if dx * dx + dy * dy > 25.0: continue
			var golge := dx + dy * 0.6 > 1.8
			var krater := (dx - 1.5) * (dx - 1.5) + (dy + 1.5) * (dy + 1.5) < 2.0 or (dx + 2) * (dx + 2) + (dy - 2) * (dy - 2) < 1.3
			a.set_pixel(i, j, Color("#C9BFE0") if golge else (Color("#DAD2EC") if krater else Color("#EFEAF8")))
	return ImageTexture.create_from_image(a)

func _kur(w: int) -> void:
	Wc = w
	vp.size = Vector2i(Wc * 2, int(HC) * 2)
	_ada_kur()
	_ada_incelt()
	_sis_kur()
	_vurgulu()
	T_kose = _yuvar([0.0, 54.0 / (Wc * 0.75), 1.0], [Color(0.016, 0.008, 0.047, 0), Color(0.016, 0.008, 0.047, 0), Color(0.016, 0.008, 0.047, 0.6)])
	rs = 99
	yildizlar = []; bocekler = []; bulutlar = []
	for i in 110:
		var y := {x = _r5() * Wc}
		y.y = _r5() * 92.0; y.b = 0.3 + _r5() * 0.7; y.ph = _r5() * 6.0; y.buyuk = _r5() < 0.08
		yildizlar.append(y)
	for i in 11:
		var f := {x = cx + (_r5() * 2.0 - 1.0) * R * 0.8}
		f.y = WL - 4 - _r5() * 30.0; f.ph = _r5() * 6.0; f.sp = 0.3 + _r5() * 0.5
		bocekler.append(f)
	for i in 6:
		var c := {x = Wc * (0.3 + i * 0.08) + _r5() * Wc * 0.05}
		c.y = 46.0 + _r5() * 30.0; c.w = 18.0 + floorf(_r5() * 26.0); c.v = 0.15 + _r5() * 0.3
		bulutlar.append(c)
	isinlar = []; zerreler = []; gozler = []; kayan = null
	sonraki_isin = t + 0.5 + randf() * 1.2
	sonraki_goz = t + 1.0

func _p(x: int, y: int, c: String) -> void:
	if x >= 0 and y >= 0 and x < Wc and y < int(HC): im.set_pixel(x, y, Color(c))

func _yuk(u: float) -> float:
	if u < -1.0 or u > 0.88: return 0.0
	var v := 24.0 * pow(maxf(0.0, 1.0 - u * u), 0.8) + 30.0 * exp(-pow((u + 0.14) / 0.2, 2.0)) + 9.0 * exp(-pow((u - 0.42) / 0.13, 2.0))
	if u > 0.58:
		var k := (u - 0.66) / 0.22
		var b := clampf((u - 0.58) / 0.12, 0.0, 1.0)
		v = lerpf(v, maxf(v, lerpf(22.0, 19.0, maxf(0.0, k))), b * b * (3.0 - 2.0 * b))
		if k > 0.5: v *= maxf(0.0, 1.0 - pow((k - 0.5) / 0.5, 2.0))
	return v

static func _n2(x: float, y: float) -> float:
	var v := sin(x * 12.9898 + y * 78.233) * 43758.5453
	return v - floorf(v)

func _yamac_rengi(x: int, y: int, top: int, hh: float, sl: float, u: float) -> String:
	var d := y - top
	var taban := WL - y
	var yar := u > 0.66
	if yar and u > 0.84: return "#5a5466" if y % 3 == 0 else "#6e6878"
	if taban <= 2 and not yar: return "#c8a868" if taban == 0 else "#e8d090"
	if taban <= 1 and yar: return "#4a4456"
	if hh > 44.0 and d < 10:
		if d == 0 and hh <= 50.0: return "#a49eb2"
		if hh > 50.0 and d < 2: return "#eeecf4"
		var r := _n2(x, y)
		if hh > 51.0 and d < 4 and r < 0.5: return "#dcdae6"
		return "#5e586a" if r < 0.22 else ("#7c7686" if r < 0.6 else "#8e88a0")
	if sl > 1.3 and d > 1:
		var r := _n2(x, y)
		return "#5a6a4a" if r < 0.2 else ("#6a7464" if r < 0.45 else ("#7a7486" if r < 0.6 else "#5e7048"))
	if d == 0: return "#7ac04e"
	if d < 3: return "#5aa040"
	if taban < 6 and not yar: return "#4a8a36"
	var q := _n2(floorf(x / 2.0), floorf(y / 2.0))
	return "#3e7a30" if q < 0.08 else ("#4c903c" if q < 0.14 else "#468a38")

static func _kalk(i: int) -> int:
	return _yv(pow(absf(i / 21.0 - 0.5) * 2.0, 2.0) * -2.0)

func _ada_kur() -> void:
	rs = 7
	im = Image.create(Wc, int(HC), false, Image.FORMAT_RGBA8)
	cx = _yv(Wc * 0.58)
	R = _yv(minf(Wc * 0.35, 150.0))
	surf = {}
	# ufuktaki uzak adacıklar
	for a in [[Wc * 0.05, 22, 4.0], [Wc * 0.12, 10, 2.0], [Wc * 0.94, 16, 3.0]]:
		for i in int(a[1]):
			var k := sin(float(i) / a[1] * PI)
			var y0 := _yv(97.0 - a[2] * k)
			for j in ceili(a[2] * k) + 1: _p(_yv(a[0] + i), y0 + j, "#3a5a6a")
	for x in range(cx - R - 2, cx + R + 1):
		var u := float(x - cx) / R
		var hh := _yuk(u)
		if hh <= 0.0: continue
		var top := _yv(WL - hh)
		surf[x] = top
		var sl := absf(_yuk(u + 1.0 / R) - _yuk(u - 1.0 / R)) / 2.0
		for y in range(top, WL + 1): _p(x, y, _yamac_rengi(x, y, top, hh, sl, u))
		if u > 0.80 and u <= 0.88:
			for y in range(top + 3, WL): _p(x, y, "#4a4456" if y % 4 == 0 else "#5e5868")
	# ağaçlar: yamaçlarda küçük çamlar ve yuvarlak ağaçlar
	var ax := cx - R + 8
	while ax < cx + R * 0.8:
		_agac(ax)
		ax += 3 + int(_r5() * 5.0)
	# kumsaldaki kayık: kırık direk, yırtık yelken, kumda kürek
	var bx := _yv(cx + R * 0.36)
	kayik = Vector2i(bx, WL - 1)
	for i in 22:
		var dr := _yv(4.0 * sin(PI * i / 21.0))
		for j in dr + 1:
			_p(bx + i, WL - 5 + j + _kalk(i), "#8a5a32" if j == 0 else ("#3a2414" if j == dr else ("#4a2e18" if i % 5 == 0 else "#6a4426")))
	for i in range(1, 21): _p(bx + i, WL - 6 + _kalk(i), "#b07a46")
	for k in 13: _p(bx + 9, WL - 7 - k, "#5a3a1e")
	for k in 4: _p(bx + 10 + k, WL - 17 + k * 2, "#5a3a1e")
	for k in 7:
		for j in 5 - int(k * 0.6): _p(bx + 10 + j, WL - 18 + k + int(j * 0.4), "#e0d6bc" if (j + k) % 3 != 0 else "#c4b896")
	for k in 6: _p(bx - 2 - k, WL - 1, "#7a5a3a" if k % 2 == 1 else "#5a3a22")
	# Kemal'in kampı (ateşin kendisi her karede çizilir)
	var fx := _yv(cx - R * 0.47)
	ates = null
	if surf.has(fx):
		var ty: int = surf[fx]
		ates = Vector2i(fx, ty)
		for i in 6: _p(fx - 7 + i, ty - 1 - floori(i / 2.0), "#8a6a3a")
		_p(fx - 8, ty, "#6a4a26")
	for a in [[cx + R * 0.93, 4, 3], [cx + R * 1.0, 2, 2], [cx + R * 0.97, 3, 1]]:
		for i in int(a[1]):
			for j in int(a[2]): _p(_yv(a[0] + i), WL + 2 - j, "#7a7486" if j == a[2] - 1 else "#4a4456")

func _agac(x: int) -> void:
	if not surf.has(x): return
	var top: int = surf[x]
	var u := float(x - cx) / R
	if WL - top < 6 or WL - top > 44: return
	if _r5() < 0.18: return
	if u > -0.9 and u < -0.52: return     # kumsal açık kalır
	var cam := _r5() < 0.55
	var th := 7 + int(_r5() * 5.0) if cam else 5 + int(_r5() * 3.0)
	var y0 := top + 1
	if cam:
		for k in th + 1:
			var kat := k % 3
			var w := maxi(0, int(k * 0.45 + kat * 0.4))
			for dx in range(-w, w + 1): _p(x + dx, y0 - th + k, "#1a4e2c" if kat == 2 else ("#2f7a44" if dx < 0 else "#1f6034"))
		_p(x, y0 - th - 1, "#3c8c52")
		_p(x, y0 + 1, "#4a2e18")
	else:
		var r := maxi(3, _yv(th / 2.0))
		for dy in range(-r, r + 1):
			for dx in range(-r - 1, r + 2):
				var q := float(dx * dx) / ((r + 1) * (r + 1)) + float(dy * dy) / (r * r)
				if q > 1.0: continue
				_p(x + dx, y0 - r - 2 + dy, "#72b84c" if dx < 0 and dy < 0 else ("#2e6a28" if q > 0.6 and dy > 0 else "#4a963a"))
		_p(x, y0 - 1, "#6a4426")
		_p(x, y0, "#5a3a1e")

static func _yakin(L: Array, c: Color) -> Color:
	var b := Color.BLACK
	var bd := 1e9
	for h in L:
		var q := Color(h)
		var d := (q.r - c.r) * (q.r - c.r) + (q.g - c.g) * (q.g - c.g) + (q.b - c.b) * (q.b - c.b)
		if d < bd:
			bd = d
			b = q
	return b

static func _palet(c: Color, y: int) -> Color:
	var lum := 0.3 * c.r8 + 0.59 * c.g8 + 0.11 * c.b8
	if c.g8 > c.r8 + 8: return _yakin(CIM, c)
	if y >= WL - 2 and c.r8 > 150 and c.g8 > 120 and c.b8 < 150: return _yakin(KUM, c)
	if c.r8 > c.b8 + 25 and c.r8 > c.g8: return c     # gövde, kayık, kürek
	if lum > 200.0: return c                           # yelken, kar
	return _yakin(KAYA, c)

func _dolu(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < Wc and y < int(HC) and im.get_pixel(x, y).a > 0.0

## adayı iki kat inceltir: palet tonları, çimde ince doku, kenar ışığı katmanı, parlayan çiçekler (gece tonu içine işlenir)
func _ada_incelt() -> void:
	var o := Image.create(Wc * 2, int(HC) * 2, false, Image.FORMAT_RGBA8)
	var k2 := Image.create(Wc * 2, int(HC) * 2, false, Image.FORMAT_RGBA8)
	cicekler = []
	rs = 11
	for y in int(HC):
		for x in Wc:
			var c := im.get_pixel(x, y)
			if c.a <= 0.0: continue
			var yesil := c.g8 > c.r8 + 8
			var tepe := not _dolu(x, y - 1)
			var sag := not _dolu(x + 1, y)
			var alcak := y > WL - 3
			var pc := _palet(c, y)
			for k in 4:
				var qx := x * 2 + (k & 1)
				var qy := y * 2 + (k >> 1)
				var m := 1.0
				var l := 0.0
				if yesil and not alcak:
					if k == 3 and (x + y) % 2 == 1: m = 0.86
					if _r5() < 0.03: l = 20.0 / 255.0
				o.set_pixel(qx, qy, Color(minf(1.0, pc.r * m + l * 0.7) * TON.r, minf(1.0, pc.g * m + l) * TON.g, minf(1.0, pc.b * m + l * 0.4) * TON.b))
				if tepe and not alcak: k2.set_pixel(qx, qy, Color8(255, 255, 255, 235 if k < 2 else 110))
				elif sag and k % 2 == 1 and y < WL - 5: k2.set_pixel(qx, qy, Color8(255, 255, 255, 90))
			if yesil and not alcak and not tepe and _dolu(x, y - 2) and _r5() < 0.012 and cicekler.size() < 18:
				cicekler.append({x = x + 0.5, y = y + 0.5, ph = _r5() * 6.0})
	T_ada = ImageTexture.create_from_image(o)
	T_kenar = ImageTexture.create_from_image(k2)

func _sis_kur() -> void:
	var w := Wc * 2
	var a := Image.create(w, 26, false, Image.FORMAT_RGBA8)
	var th := TAU / w
	var k1 := maxi(1, _yv(0.045 / th))
	var k2 := maxi(1, _yv(0.013 / th))
	var k3 := maxi(1, _yv(0.02 / th))
	for y in 26:
		var v := sin(PI * y / 26.0)
		for x in w:
			var q := 0.5 + 0.5 * sin(x * th * k1 + sin(x * th * k2) * 3.0) * cos(y * 0.3 + x * th * k3)
			a.set_pixel(x, y, Color(0.886, 0.886, 0.941, v * v * clampf(q, 0.0, 1.0) * 0.55))
	T_sis = ImageTexture.create_from_image(a)

## menü vurgusuna bağlı resim: kuzey ışığının iki şeridi (biri vurgu renginde, biri soluk yeşil)
func _vurgulu() -> void:
	var w := Wc * 2
	var a := Image.create(w * 2, 120, false, Image.FORMAT_RGBA8)
	var th := TAU / w
	for b in 2:
		var c := Color(0.549, 0.902, 0.745) if b == 1 else acc
		for x in w:
			var yy := 26.0 + b * 24.0 + sin(x * th * 2 + b * 2) * 14.0 + sin(x * th * 7 + b) * 4.0
			var boy := 24.0 + sin(x * th * 3 + b * 3) * 9.0
			var guc := 0.5 + 0.5 * sin(x * th * 5 + b)
			for k in ceili(boy):
				if k > boy * 0.55 and (x + k) % 2 == 1: continue
				var y := _yv(yy + k)
				if y < 0 or y >= 120: continue
				var n := a.get_pixel(x, y).blend(Color(c, (1.0 - k / boy) * (0.13 if b == 1 else 0.22) * guc))
				a.set_pixel(x, y, n)
				a.set_pixel(x + w, y, n)
	T_aurora = ImageTexture.create_from_image(a)

# ------------------------------------------------------------------ yaşayan şeyler
func _yasat(dt: float) -> void:
	if kayan == null and randf() < dt * 0.1: kayan = {x = Wc * (0.3 + randf() * 0.6), y = 4.0 + randf() * 26.0, t = 0.0}
	if kayan != null:
		kayan.t += dt
		if kayan.t > 1.1: kayan = null
	for c in bulutlar:
		c.x += c.v * dt * 0.8
		if c.x > Wc + c.w: c.x = -c.w
	if t > sonraki_isin and isinlar.size() < 2:
		_isin_yeni()
		sonraki_isin = t + 2.2 + randf() * 6.5
	for i in range(isinlar.size() - 1, -1, -1):
		if not _isin_yasat(isinlar[i], dt): isinlar.remove_at(i)
	for i in range(zerreler.size() - 1, -1, -1):
		var m: Dictionary = zerreler[i]
		m.a += dt; m.x += m.vx * dt; m.y += m.vy * dt
		if m.a > m.l or m.y > m.ym: zerreler.remove_at(i)
	if t > sonraki_goz and gozler.size() < 3:
		_goz_yeni()
		sonraki_goz = t + 1.4 + randf() * 4.2
	for i in range(gozler.size() - 1, -1, -1):
		var e: Dictionary = gozler[i]
		var yas: float = t - e.t0
		if yas < e.fi: e.al = _yum(yas / e.fi)
		elif yas < e.fi + e.st: e.al = 1.0
		else: e.al = 1.0 - _yum(clampf((yas - e.fi - e.st) / e.fo, 0.0, 1.0))
		if e.kapan > 0.0: e.al *= 1.0 - clampf((t - e.kapan) / 0.35, 0.0, 1.0)
		if e.al <= 0.0 and yas > 0.1:
			gozler.remove_at(i)
			continue
		if t > e.nb:
			e.bt = t
			e.nb = t + 1.4 + randf() * 3.6
			if randf() < 0.35: e.dx = 0 if e.dx != 0 else (-1 if randf() < 0.5 else 1)

## bir mor ışığın o anki gücü, ucu ve zerreleri; bitince false
func _isin_yasat(s: Dictionary, dt: float) -> bool:
	var yas: float = t - s.t0
	if yas > s.hd + s.hold + s.out: return false
	var inis: bool = yas < s.hd
	var hp := _yum(clampf(yas / s.hd, 0.0, 1.0))
	var omur := 1.0
	var kir := 1.0
	if inis:
		omur = 0.6 + 0.4 * hp
		kir = 0.4 if randf() < 0.3 else 1.0
	else:
		if yas >= s.hd + s.hold: omur = 1.0 - _yum(clampf((yas - s.hd - s.hold) / s.out, 0.0, 1.0))
		kir = 0.86 + 0.09 * sin(t * 3.3 + s.sd) + 0.05 * sin(t * 12.7 + s.sd * 2.0)
	s.A = omur * kir
	s.im = 0.0 if inis else maxf(0.0, 1.0 - (yas - s.hd) / 0.6)
	s.inis = inis
	s.yas = yas
	s.yh = lerpf(-14.0, s.y, hp)
	if not inis and not s.vurdu:     # yakındaki gözler kapanır
		s.vurdu = true
		for e in gozler:
			if e.kapan == 0.0 and absf(e.x - s.x) < 34.0: e.kapan = t
	if zerreler.size() < 60 and randf() < dt * 20.0 * s.A:
		var ca := cos(s.a)
		var sa := sin(s.a)
		var d: float = (s.y - s.yh) / ca + randf() * (s.yh + 14.0) / ca
		if randf() < 0.55 or inis:
			zerreler.append({x = s.x + d * sa + (randf() - 0.5) * 5.0, y = s.y - d * ca, vx = -sa * 12.0, vy = ca * 12.0, l = 1.5 + randf() * 2.0, a = 0.0, ym = float(s.y)})
		else:
			zerreler.append({x = s.x + (randf() - 0.5) * 10.0, y = float(s.y), vx = (randf() - 0.5) * 6.0, vy = -4.0 - randf() * 7.0 - s.im * 8.0, l = 1.5 + randf() * 2.5, a = 0.0, ym = s.y + 3.0})
	return true

## mor ışık: adanın ya da (üçte bir) denizin rastgele bir yerine, rastgele eğimle
func _isin_yeni() -> void:
	var bx: int = surf.keys().pick_random()
	for k in 20:
		var xx := _yv(cx + (randf() * 1.78 - 0.95) * R)
		if surf.has(xx) and isinlar.all(func(s): return absi(s.x - xx) > 24):
			bx = xx
			break
	var by: int = surf[bx]
	var deniz := randf() < 0.35
	if deniz:
		bx = _yv(randf() * Wc)
		by = _yv(WL + 6 + randf() * (HC - WL - 16))
	var a := (randf() * 2.0 - 1.0) * 0.8
	if absf(a) < 0.08: a = -0.12 if a < 0.0 else 0.12
	isinlar.append({x = bx, y = by, a = a, ta = tan(a), t0 = t, hd = 0.28 + randf() * 0.32, hold = 1.4 + randf() * 3.4, out = 0.9 + randf() * 1.4, sd = randf() * 9.0,
		vurdu = false, deniz = deniz, A = 0.0, im = 0.0, inis = true, yas = 0.0, yh = -14.0})

## karanlıkta gözler: ağaç altında, kayıkta, kumsalda
func _goz_yeni() -> void:
	var r := randf()
	for k in 10:
		var x := 0
		var y := 0
		if r < 0.5:
			x = _yv(cx + (randf() * 1.25 - 0.45) * R)
			if not surf.has(x) or WL - surf[x] < 9: continue
			y = surf[x] + 3 + int(randf() * 4.0)
		elif r < 0.75:
			var i := 2 + int(randf() * 10.0)
			x = kayik.x + i
			y = kayik.y - 2 - _yv(i * 0.18)
		else:
			x = _yv(cx - R * (0.97 - randf() * 0.42))
			if not surf.has(x): continue
			y = mini(WL - 2, surf[x] + 1)
		if ates != null and absi(x - ates.x) < 12: continue
		if not gozler.all(func(e): return absi(e.x - x) + absi(e.y - y) > 10): continue
		gozler.append({x = x, y = y, t0 = t, fi = 1.3 + randf() * 1.6, st = 3.0 + randf() * 6.0, fo = 1.1 + randf() * 1.3, ara = 3 if randf() < 0.3 else 2,
			buyuk = randf() < 0.14, pt = 1.0 + randf() * 3.0 if randf() < 0.35 else 99.0, nb = t + 1.0 + randf() * 2.0, bt = -9.0, dx = 0, kapan = 0.0, al = 0.0})
		return

# ------------------------------------------------------------------ çizim (1 birim = 2 piksel)
static func _d(c: CanvasItem, x: float, y: float, w: float, h: float, r: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), r)

func _hale(c: CanvasItem, x: float, y: float, r: float, renk: Color) -> void:
	c.draw_texture_rect(T_hale, Rect2(x - r, y - r, r * 2.0, r * 2.0), false, renk)

func _alt_ciz() -> void:
	if Wc == 0: return
	var c := alt
	_gok_ciz(c)
	_deniz_ciz(c)
	# adanın sudaki yansıması, ada, kenar ışığı
	c.draw_set_transform(Vector2(0, WL * 2 + 1), 0.0, Vector2(1, -1))
	c.draw_texture_rect_region(T_ada, Rect2(0, WL - 24, Wc, 24), Rect2(0, (WL - 24) * 2, Wc * 2, 48), Color(1, 1, 1, 0.22))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_texture_rect(T_ada, Rect2(0, 0, Wc, HC), false)
	c.draw_texture_rect(T_kenar, Rect2(0, 0, Wc, HC), false, Color(Color.WHITE.lerp(acc.lerp(Color.WHITE, 0.25), 0.7), 0.85))
	for f in cicekler:
		var b: float = 0.6 + 0.4 * sin(t * 1.3 + f.ph)
		_d(c, f.x - 1, f.y - 1, 2.5, 2.5, Color(acc, 0.22 * b))
		_d(c, f.x, f.y, 0.5, 0.5, Color(acc.lerp(Color.WHITE, 0.6), b))
	# kıyı köpüğü
	var kp := 0.5 + 0.5 * sin(t * 1.3)
	var kr := Color(0.941, 0.973, 1, 0.35 + 0.35 * kp)
	for x in range(cx - R - 2, ceili(cx + R * 0.84)):
		if (x + int(t * 3.0)) % 7 < 4: _d(c, x, WL + 1 + (1 if x % 9 == 0 else 0), 1, 1, kr)
	for rx in [cx + R * 0.93, cx + R * 1.0]: _d(c, _yv(rx) - 1 + _yv(kp * 2.0), WL + 3, 4, 1, kr)
	# kamp ateşi
	if ates != null:
		var fl := randf()
		var fx: int = ates.x
		var fy: int = ates.y - 1
		_d(c, fx, fy - 1, 2, 2, Color("#E8562A").lerp(Color("#FF9A3C"), fl))
		_d(c, fx + (1 if fl > 0.5 else 0), fy - 2, 1, 1, Color("#FFD36B"))
		_hale(c, fx + 1, fy, 14, Color(1, 0.588, 0.235, 0.35))

func _gok_ciz(c: CanvasItem) -> void:
	c.draw_texture_rect(T_gok, Rect2(0, 0, Wc, HZ + 1), false)
	var gr := Wc * 0.5
	c.draw_texture_rect_region(T_hale, Rect2(cx - 0.14 * R - gr, HZ - gr, gr * 2.0, gr + 1.0), Rect2(0, 0, 256, 128.0 * (gr + 1.0) / gr), Color(0.471, 0.235, 0.784, 0.22))
	for s in yildizlar:
		var a: float = s.b * (0.55 + 0.45 * sin(t * 1.7 + s.ph))
		if a < 0.04: continue
		var sx := _yv(s.x)
		var sy := _yv(s.y)
		_d(c, sx, sy, 1, 1, Color(1, 0.98, 0.92, a))
		if s.buyuk and a > 0.5:
			var q := Color(0.863, 0.784, 1, a * 0.4)
			_d(c, sx - 1, sy, 3, 1, q)
			_d(c, sx, sy - 1, 1, 3, q)
	if kayan != null:
		var f := sin(PI * minf(1.0, kayan.t / 1.1))
		var kx: float = kayan.x - kayan.t * 90.0
		var ky: float = kayan.y + kayan.t * 34.0
		for k in 30: _d(c, kx + k * 1.5, ky - k * 0.57, 1, 0.5, Color(1, 0.973, 1, (1.0 - k / 30.0) * f))
		_d(c, kx - 0.5, ky - 0.5, 1.5, 1.5, Color(1, 1, 1, f))
		_d(c, kx - 1.5, ky - 1, 3.5, 2.5, Color(acc.lerp(Color.WHITE, 0.4), 0.35 * f))
	c.draw_texture_rect(T_aurora, Rect2(-fmod(t * 1.6, Wc), 0, Wc * 2, 60), false, Color(1, 1, 1, 0.75 + 0.25 * sin(t * 0.4)))
	# ay
	var mp := (0.6 - 0.47) / 0.47
	var ax := lerpf(Wc * 0.86, Wc * 0.16, mp)
	var ay := HZ - 8.0 - sin(mp * PI) * 36.0
	_hale(c, ax, ay, 22, Color(0.902, 0.882, 1, 0.25))
	c.draw_texture_rect(T_ay, Rect2(_yv(ax) - 5, _yv(ay) - 5, 10.5, 10.5), false)
	for b in bulutlar:
		var bx := _yv(b.x)
		var by := _yv(b.y)
		var q := Color(0.157, 0.125, 0.275, 0.3)
		_d(c, bx, by, b.w, 3, q)
		_d(c, bx + 3, by - 2, b.w - 8, 2, q)
		_d(c, bx + 6, by - 4, maxf(4.0, b.w - 16.0), 2, q)
		_d(c, bx + 2, by + 3, b.w - 4, 1, Color(q.darkened(0.15), 0.3))

func _deniz_ciz(c: CanvasItem) -> void:
	c.draw_texture_rect(T_deniz, Rect2(0, HZ, Wc, HC - HZ), false)
	_d(c, 0, HZ, Wc, 1, Color(Color("#c26a92").lerp(Color.WHITE, 0.3), 0.5))
	var dalga := Color(Color("#3b2a5e").lerp(Color.WHITE, 0.25), 0.55)
	var y := int(HZ) + 3
	var j := 0
	while y < int(HC):
		var ara := 14.0 + j * 3.0
		var x := fmod(t * (1.0 if j % 2 == 1 else -1.0) * (4.0 + j * 0.6) + j * 37.0, ara) - ara
		while x < Wc:
			_d(c, _yv(x), y, 2 + floori(j / 3.0), 1, dalga)
			x += ara
		y += 3 + floori(j / 2.0)
		j += 1

func _isik_ciz() -> void:
	if Wc == 0: return
	var c := isik
	var carpma := 0.0
	for s in isinlar:
		var A: float = s.A
		var ca := cos(s.a)
		carpma = maxf(carpma, s.im)
		var bw: float = 8.0 + s.im * 7.0 + sin(t * 1.7 + s.sd) * 1.5
		c.draw_set_transform(Vector2(s.x, s.y), s.a)
		c.draw_texture_rect(T_isin, Rect2(-bw, -(s.y + 14.0) / ca, bw * 2.0, (s.yh + 14.0) / ca), false, Color(1, 1, 1, A))
		c.draw_set_transform(Vector2.ZERO)
		for y in range(0, mini(floori(s.yh), s.y) + 1):
			var bx := _yv(s.x + (s.y - y) * s.ta)
			var sh: float = 0.8 + 0.2 * sin(y * 0.21 - t * 7.0 + s.sd)
			_d(c, bx - 1, y, 3, 1, Color(0.745, 0.529, 1, 0.7 * A * sh))
			_d(c, bx, y, 1, 1, Color(1, 0.941, 1, 0.8 * A * sh))
		if s.inis:     # gökten inen uç
			_d(c, _yv(s.x + (s.y - s.yh) * s.ta) - 1, _yv(s.yh) - 1, 3, 3, Color(1, 0.922, 1, 0.9))
			continue
		var r: float = 24.0 + s.im * 16.0
		c.draw_texture_rect(T_carp, Rect2(s.x - r, s.y - r, r * 2.0, r * 2.0), false, Color(1, 1, 1, A))
		if s.deniz: _halkalar(c, s)
		else: _yere_vurus(c, s)
	if carpma > 0.05: _d(c, 0, 0, Wc, HC, Color(0.471, 0.275, 0.902, 0.09 * carpma * carpma))

func _halkalar(c: CanvasItem, s: Dictionary) -> void:
	for h in 4:
		var ph := minf(1.0, (s.yas - s.hd) / (1.6 + h * 0.5))
		if ph >= 1.0: continue
		var rr := 2.0 + ph * (10.0 + h * 9.0)
		var nk := PackedVector2Array()
		for i in 49: nk.append(Vector2(s.x + cos(i * TAU / 48.0) * rr, s.y + sin(i * TAU / 48.0) * rr * 0.22))
		c.draw_polyline(nk, Color(0.863, 0.706, 1, 0.6 * s.A * (1.0 - ph)), 0.5)

## ışık düştüğü yerden zemin boyunca yayılır; sudaki dalgalı yansıması
func _yere_vurus(c: CanvasItem, s: Dictionary) -> void:
	if s.im > 0.0:
		var d := _yv((1.0 - s.im) * 28.0)
		for yn in [-1, 1]:
			var gx: int = s.x + yn * d
			if surf.has(gx): _d(c, gx - 1, surf[gx] - 1, 3, 2, Color(0.902, 0.745, 1, 0.85 * s.im))
	for y in range(WL + 2, int(HC), 2):
		var k := (y - WL) / (HC - WL)
		var w := 1 + _yv(k * 3.0)
		var rx: int = _yv(s.x + (s.y - 2 * WL + y) * s.ta) + _yv(sin(y * 0.9 + t * 2.4 + s.sd) * (1.0 + k * 3.0))
		_d(c, rx - w, y, w * 2, 1, Color(0.745, 0.471, 1, 0.38 * s.A * (1.0 - k * 0.75)))

func _ust_ciz() -> void:
	if Wc == 0: return
	var c := ust
	for m in zerreler:
		var a := maxf(0.0, sin(PI * m.a / m.l))
		_d(c, _yv(m.x), _yv(m.y), 1, 1, Color(1, 0.863, 1, a) if m.vy < 0.0 else Color(0.902, 0.784, 1, a))
	# sis: iki yavaş şerit, bir de ufukta
	var o1 := fmod(t * 2.2, Wc * 2.0)
	var o2 := fmod(t * 1.3 + Wc * 0.7, Wc * 2.0)
	for k in 2:
		c.draw_texture_rect(T_sis, Rect2(k * Wc * 2 - o1, WL - 20, Wc * 2, 26), false, Color(1, 1, 1, 0.7))
		c.draw_texture_rect(T_sis, Rect2(k * Wc * 2 - o2, WL - 8, Wc * 2, 18), false, Color(1, 1, 1, 0.42))
	c.draw_texture_rect(T_sis, Rect2(-o2 * 0.5, HZ - 10, Wc * 2, 14), false, Color(1, 1, 1, 0.245))
	_d(c, 0, 0, Wc, HC, Color(0.039, 0.024, 0.118, 0.18))
	for e in gozler:
		if t - e.bt < 0.14 or e.al < 0.02: continue
		var pk := _yum(clampf((t - e.t0 - e.fi - e.pt) / 1.6, 0.0, 1.0))
		var ex: int = e.x + e.dx
		var w := 2 if e.buyuk else 1
		if pk > 0.0: _hale(c, ex + e.ara / 2.0 + 0.5, e.y + 0.5, 6, Color(0.667, 0.392, 1, 0.4 * e.al * pk))
		var q := Color(Color8(236, 232, 168).lerp(Color8(214, 160, 255), pk), 0.85 * e.al)
		_d(c, ex, e.y, w, 1, q)
		_d(c, ex + e.ara + w - 1, e.y, w, 1, q)
	for f in bocekler:
		var b := maxf(0.0, sin(t * 2.0 * f.sp + f.ph * 3.0))
		if b < 0.05: continue
		var bx := _yv(f.x + sin(t * f.sp + f.ph) * 7.0)
		var by := _yv(f.y + cos(t * f.sp * 1.3 + f.ph) * 3.0)
		_d(c, bx - 1, by - 1, 3, 3, Color(0.937, 1, 0.722, b * 0.25))
		_d(c, bx, by, 1, 1, Color(0.937, 1, 0.722, b))
	var kr := Wc * 0.75
	c.draw_texture_rect(T_kose, Rect2(Wc / 2.0 - kr, HC * 0.55 - kr, kr * 2.0, kr * 2.0), false)
