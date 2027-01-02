## Oyuncunun ve sevdiği kişinin çizimi (web v428kahraman sheet(); belge: Sistemler › Oyuncunun karakteri).
## Her cinsiyet ve saç biçimi ComfyUI'de tek parça çizilmiş bir sayfadır (5 yön × 5 kare: duruş + 4 adım); renk maskesi
## (R = bölüm × 30: 1 ten, 2 saç, 3 üst, 4 alt, 6 göz; G = parlaklık × 100) seçilen renkleri boyar. Pembe yanak, dört yüz ve
## elbise piksel düzeyinde eklenir, figürün çevresine koyu kontur çekilir; sağa bakan yönler aynadır. Godot sayfası 8 yön × 5 kare.
##
## Yeni çizim (31 Aralık 2026): her cinsiyet ve saç tek üç boyutlu modelden 8 yönden dökülmüş bir sayfadır (art/kahraman2x,
## karakter3d/yap.py): 8 yön × 9 kare (duruş + 8 adım), hücre 52 × 80, dünyada yarı boyda durur. Sayfanın pikseli renk değil
## bölüm × 8 + tondur; sayfa() seçilen renklerin paletiyle boyar. eski_sayfa() yalnız eski anı sahneleri içindir (ani.gd).
class_name Karakter

const HW := 52
const HH := 80
const KARE := 9                          # 0 duruş, 1–8 adım
const OFS := Vector2(-26, -68)           # hücrenin sol üstü, oyuncunun y'sine göre (doku pikseli; dünyada × 0.5)
const DB := 40                           # eski sayfanın hücresi

const D5 := ["S", "SW", "W", "NW", "N"]
const R5 := {"S": 0, "SW": 1, "W": 2, "NW": 3, "N": 4}
const SRC := {"S": ["S", false], "SE": ["SW", true], "E": ["W", true], "NE": ["NW", true], "N": ["N", false], "NW": ["NW", false], "W": ["W", false], "SW": ["SW", false]}
const D8 := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]

static var _veri := {}
static var _resim := {}
static var _onbellek := {}

static func veri() -> Dictionary:
	if _veri.is_empty():
		var f := FileAccess.open("res://data/kahraman.json", FileAccess.READ)
		_veri = JSON.parse_string(f.get_as_text())
	return _veri

static func _img(yol: String) -> Image:
	if not _resim.has(yol):
		var t: Texture2D = load(yol)
		var im := t.get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		_resim[yol] = im
	return _resim[yol]

static func stil(L: Dictionary) -> String:
	var V := veri()
	var g: String = L.get("gender", "e")
	var s: String = L.get("hs", "short")
	if s == "buzz": s = "kel"
	if not V.stiller[g].has(s): s = "short" if g == "e" else "long"
	return s

## web sheet(L) + yön düzeni: dönen ImageTexture 5 × 8 hücre (her biri CW × CH), satırlar S SE E NE N NW W SW
static func eski_sayfa(L: Dictionary) -> ImageTexture:
	var anahtar := "eski" + JSON.stringify(L)
	if _onbellek.has(anahtar): return _onbellek[anahtar]
	var V := veri()
	var CW := 26; var CH := DB; var NF := 5
	var g: String = L.get("gender", "e")
	var st := stil(L)
	var S: Dictionary = V.stiller[g][st]
	var B := _img(S.c); var BM := _img(S.m)
	var dress: bool = bool(L.get("dress", false)) and g == "k"
	var col := {1: Color(L.skin), 2: Color(L.skin if st == "kel" else L.hair), 3: Color(L.shirt), 4: Color(L.skin if dress else L.get("pants", "#5a6a9a")), 6: Color(L.get("eye", "#2a1f08"))}
	var W := CW * NF; var H := CH * 5
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var lab := PackedByteArray(); lab.resize(W * H)
	for y in H:
		for x in W:
			var a := B.get_pixel(x, y)
			if a.a8 == 0: continue
			var m := BM.get_pixel(x, y)
			var l := int(round(m.r8 / 30.0)) if m.a8 > 0 else 0
			if col.has(l):
				var f := m.g8 / 100.0
				var c: Color = col[l]
				out.set_pixel(x, y, Color(minf(1.0, c.r * f), minf(1.0, c.g * f), minf(1.0, c.b * f), 1.0))
			else:
				out.set_pixel(x, y, Color(a.r, a.g, a.b, 1.0))
			lab[y * W + x] = l
	var at := func(row: int, fr: int, x: int, y: int) -> Vector2i: return Vector2i(fr * CW + x, row * CH + y)
	var put := func(p: Vector2i, c: Color): out.set_pixel(p.x, p.y, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1), 1.0))
	var c3: Color = col[3]
	for d in D5:
		var row: int = R5[d]
		var A: Dictionary = S.A.get(d, {})
		if A.is_empty(): continue
		# elbise: bacakların üst kısmı etek (elbise rengi, eteğin ucunda iki yana birer piksel geniş), altı çıplak bacak
		if dress:
			var hip := int(A.hip)
			var hem := hip + int(round((CH - 3 - hip) * 0.45))
			for fr in NF:
				for y in range(hip, hem + 1):
					for x in CW:
						var p: Vector2i = at.call(row, fr, x, y)
						var i := p.y * W + p.x
						if out.get_pixel(p.x, p.y).a8 == 0: continue
						var yan := x > 0 and x < CW - 1 and (lab[i - 1] == 4 or lab[i + 1] == 4 or lab[i - 1] == 3)
						if lab[i] == 4 or (lab[i] == 0 and yan):
							var f2 := 0.72 if y == hem else 0.95
							put.call(p, Color(c3.r * f2, c3.g * f2, c3.b * f2)); lab[i] = 3
				for y in [hem - 1, hem]:
					var x0 := -1; var x1 := -1
					for x in CW:
						var p: Vector2i = at.call(row, fr, x, y)
						if lab[p.y * W + p.x] == 3:
							if x0 < 0: x0 = x
							x1 = x
					if x0 > 0:
						var p: Vector2i = at.call(row, fr, x0 - 1, y)
						put.call(p, Color(c3.r * 0.8, c3.g * 0.8, c3.b * 0.8)); lab[p.y * W + p.x] = 3
					if x1 >= 0 and x1 < CW - 1:
						var p: Vector2i = at.call(row, fr, x1 + 1, y)
						put.call(p, Color(c3.r * 0.8, c3.g * 0.8, c3.b * 0.8)); lab[p.y * W + p.x] = 3
		# yüzler: her zaman pembe yanak; dört yüz birkaç pikselle ayrılır (ağız, çil, kaş)
		if A.get("er") != null and A.get("ex") != null and (A.ex as Array).size() > 0 and (d == "S" or d == "SW" or d == "W"):
			var er := int(A.er)
			var ex: Array = A.ex
			var skin: Color = col[1]
			var dk := Color(skin.r * 0.62, skin.g * 0.5, skin.b * 0.5)
			var ort := 0.0
			for v in ex: ort += float(v)
			ort /= ex.size()
			var mo: Array = A.mo if A.get("mo") != null else [er + 2, int(ex[0]) if d == "W" else int(round(ort))]
			var face := int(L.get("face", 0))
			var cheeks := [int(ex[0]) + 1] if d == "W" else [int(ex[0]) - 1, int(ex[-1]) + 1]
			var CHK := Color8(236, 150, 150)
			for fr in NF:
				var P := func(x: int, y: int, c: Color):
					if x < 0 or x >= CW or y < 0 or y >= CH: return
					var q: Vector2i = at.call(row, fr, x, y)
					if out.get_pixel(q.x, q.y).a8 > 0 and lab[q.y * W + q.x] == 1: put.call(q, c)
				for cx in cheeks: P.call(cx, er + 1, Color((skin.r + CHK.r) / 2.0, (skin.g + CHK.g) / 2.0, (skin.b + CHK.b) / 2.0))
				var MC := Color8(178, 92, 92)
				var my := int(mo[0]); var mx := int(mo[1])
				if face == 0 or face == 2: P.call(mx, my, MC)
				if face == 1:
					var k := Color8(150, 60, 60)
					P.call(mx - 1, my, k); P.call(mx, my, k); P.call(mx + (0 if d == "W" else 1), my, k); P.call(mx, my + 1, Color8(200, 90, 90))
				elif face == 2:
					for cx in cheeks:
						P.call(cx, er + 2, dk); P.call(cx + (1 if cx < mx else -1), er + 1, dk)
				elif face == 3:
					var hc: Color = col[2]
					var br := Color(hc.r * 0.6, hc.g * 0.6, hc.b * 0.6)
					for x in ex:
						var xi := int(x)
						P.call(xi, er - 1, br); P.call(xi + (-1 if d == "W" else (-1 if xi < mx else 1)), er - 1, br)
					P.call(mx - (0 if d == "W" else 1), my, Color8(110, 60, 60)); P.call(mx, my, Color8(110, 60, 60))
	# her karenin çevresine tek koyu kontur
	var OL := Color8(26, 18, 22)
	var al := PackedByteArray(); al.resize(W * H)
	for y in H:
		for x in W:
			al[y * W + x] = 1 if out.get_pixel(x, y).a8 > 0 else 0
	for y in H:
		for x in W:
			var i := y * W + x
			if al[i]: continue
			var cx := x % CW; var cy := y % CH
			if (cx > 0 and al[i - 1]) or (cx < CW - 1 and al[i + 1]) or (cy > 0 and al[i - W]) or (cy < CH - 1 and al[i + W]):
				out.set_pixel(x, y, OL)
	# Godot sayfası: 8 yön, sağa bakanlar ayna
	var son := Image.create(CW * NF, CH * 8, false, Image.FORMAT_RGBA8)
	for r in 8:
		var s: Array = SRC[D8[r]]
		var sr: int = R5[s[0]]
		for fr in NF:
			var hucre := out.get_region(Rect2i(fr * CW, sr * CH, CW, CH))
			if s[1]: hucre.flip_x()
			son.blit_rect(hucre, Rect2i(0, 0, CW, CH), Vector2i(fr * CW, r * CH))
	var tx := ImageTexture.create_from_image(son)
	_onbellek[anahtar] = tx
	return tx

static func _yol(L: Dictionary) -> String:
	var g: String = L.get("gender", "e")
	return "res://art/kahraman2x/%s_%s%s" % [g, stil(L), "_el" if g == "k" and bool(L.get("dress", false)) else ""]

static func _v(c: Color, f: float, r := 0.0, g := 0.0, b := 0.0) -> Color:
	return Color(clampf(c.r * f + r / 255.0, 0, 1), clampf(c.g * f + g / 255.0, 0, 1), clampf(c.b * f + b / 255.0, 0, 1))

## bölüm × 8 + ton → renk (piksel2.py palet() ile aynı): gölge mora, ışık sarıya kayar
static func _palet(L: Dictionary) -> PackedInt32Array:
	var ten := Color(L.skin); var sac := Color(L.hair)
	var bot := Color("#7a4526")
	var P := {1: ten, 2: sac, 3: Color(L.shirt), 4: Color(L.get("pants", "#5a6a9a")), 5: bot, 7: _v(bot, 0.5), 8: Color("#5c3822")}
	var R := []; R.resize(96); R.fill(Color.BLACK)
	for b in P:
		var c: Color = P[b]
		var a := (c.r + c.g + c.b) * 85.0 / 160.0
		var gl := Vector3(170, 76, 78) if b == 1 else Vector3(96, 70, 130)      # tenin gölgesi sıcak kalır, gri durmaz
		var koyu := _v(c, 0.6 * 0.8, gl.x * 0.2 * a, gl.y * 0.2 * a, gl.z * 0.2 * a)
		R[b * 8] = koyu
		R[b * 8 + 1] = _v(c, 0.8 * 0.9, gl.x * 0.1 * a, gl.y * 0.1 * a, gl.z * 0.1 * a)
		R[b * 8 + 2] = c
		R[b * 8 + 3] = _v(c, 1.12, 10, 7, 0)
		R[b * 8 + 4] = _v(c, 1.25, 26, 20, 8)
		R[b * 8 + 5] = _v(koyu, 0.92 if b == 3 else 0.8)
	var g := Color(L.get("eye", "#2a1f08"))
	R[48] = _v(g, 0.42); R[49] = _v(g, 0.62); R[50] = _v(g, 1.05, 10, 10, 10); R[51] = _v(g, 1.5, 34, 34, 34)
	R[22] = _v(sac, 0.55, ten.r8 * 0.25, ten.g8 * 0.25, ten.b8 * 0.25)
	R[72] = Color8(26, 18, 22); R[73] = Color8(34, 23, 29); R[74] = Color.WHITE
	R[75] = _v(ten, 0.42, 246 * 0.58, 120 * 0.58, 128 * 0.58); R[76] = _v(ten, 0.71, 123 * 0.58, 60 * 0.58, 64 * 0.58)
	R[81] = _v(ten, 0.4, 90, 31, 31); R[82] = _v(ten, 0.2, 112, 35, 40); R[83] = Color8(226, 110, 116)
	R[84] = Color(ten.r * 0.72, ten.g * 0.6, ten.b * 0.56); R[85] = _v(sac, 0.5)
	var o := PackedInt32Array(); o.resize(256)
	for i in 96:
		var c: Color = R[i]
		o[i] = (255 << 24) | (c.b8 << 16) | (c.g8 << 8) | c.r8
	o[0] = 0
	return o

static func _kodlar(yol: String) -> PackedByteArray:
	if not _kod.has(yol):
		var im := _img(yol + ".png").duplicate() as Image
		im.convert(Image.FORMAT_R8)
		_kod[yol] = im.get_data()
	return _kod[yol]

static func _boya(yol: String, P: PackedInt32Array) -> PackedInt32Array:
	var K := _kodlar(yol)
	var o := PackedInt32Array(); o.resize(K.size())
	for i in K.size():
		var k := K[i]
		if k: o[i] = P[k]
	return o

const TW := 64                           # taklanın hücresi daha geniştir (yatık gövde sığar)
const TKARE := 8
## takla: 8 yön × 8 kare
static func takla(L: Dictionary) -> ImageTexture:
	var anahtar := "takla" + JSON.stringify(L)
	if not _onbellek.has(anahtar):
		var im: Image
		if ResourceLoader.exists(_yol(L) + "_t.png"):
			im = Image.create_from_data(TW * TKARE, HH * 8, false, Image.FORMAT_RGBA8, _boya(_yol(L) + "_t", _palet(L)).to_byte_array())
		else:                              # bu saçın takla sayfası yoksa ayakta duruşla kayar, oyun durmaz
			im = Image.create(TW * TKARE, HH * 8, false, Image.FORMAT_RGBA8)
			var s := sayfa(L).get_image()
			for y in 8:
				for k in TKARE: im.blit_rect(s, Rect2i(0, y * HH, HW, HH), Vector2i(k * TW + (TW - HW) / 2, y * HH))
		_onbellek[anahtar] = ImageTexture.create_from_image(im)
	return _onbellek[anahtar]

## İki kat ayrıntılı çizim ekranda 1,5 ya da 2,5 katına düşünce kimi piksel iki, kimi bir ekran pikseli olur ve yüz bozulur.
## Bu boya her çizim pikselini eşit genişlikte tutar, yalnız aradaki kenarı karıştırır; tam katlarda hiçbir şey değişmez.
const DENGE := """shader_type canvas_item;
varying vec4 renk;
void vertex(){ renk = COLOR; }
void fragment(){
	vec2 b = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * b;
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 k = floor(p + 0.5);
	vec2 t = clamp((p - k) / w + 0.5, 0.0, 1.0);
	ivec2 i = ivec2(k);
	ivec2 s = ivec2(b) - 1;
	vec4 A = texelFetch(TEXTURE, clamp(i - 1, ivec2(0), s), 0);
	vec4 B = texelFetch(TEXTURE, clamp(ivec2(i.x, i.y - 1), ivec2(0), s), 0);
	vec4 C = texelFetch(TEXTURE, clamp(ivec2(i.x - 1, i.y), ivec2(0), s), 0);
	vec4 D = texelFetch(TEXTURE, clamp(i, ivec2(0), s), 0);
	A.rgb *= A.a; B.rgb *= B.a; C.rgb *= C.a; D.rgb *= D.a;
	vec4 o = mix(mix(A, B, t.x), mix(C, D, t.x), t.y);
	COLOR = vec4(o.rgb / max(o.a, 0.001), o.a) * renk;
}"""
static var _denge: ShaderMaterial
static func denge() -> ShaderMaterial:
	if _denge == null:
		_denge = ShaderMaterial.new(); _denge.shader = Shader.new(); _denge.shader.code = DENGE
	return _denge

static var _yuzler := {}
## seçilen yüzün pikselleri: [x, y, kod], her karede aynı yerde
static func _yuz(L: Dictionary) -> Array:
	if _yuzler.is_empty():
		_yuzler = JSON.parse_string(FileAccess.open("res://data/kahraman_yuz.json", FileAccess.READ).get_as_text())
	return _yuzler[_yol(L).get_file()][clampi(int(L.get("face", 0)), 0, 3)]
static var _kod := {}
## 8 yön × 9 kare sayfa: satırlar S SE E NE N NW W SW, sütunlar duruş + 8 adım
static func sayfa(L: Dictionary) -> ImageTexture:
	var anahtar := JSON.stringify(L)
	if _onbellek.has(anahtar): return _onbellek[anahtar]
	var yol := _yol(L)
	var W := HW * KARE; var H := HH * 8
	var P := _palet(L)
	var o := _boya(yol, P)
	for y in _yuz(L):
		var s := int(y[1]) * W + int(y[0]); var c := P[80 + int(y[2])]
		for fr in KARE: o[s + fr * HW] = c
	var tx := ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, o.to_byte_array()))
	if _onbellek.size() > 120: _onbellek.clear()      # karakter yaratmada çok renk denenince birikmesin
	_onbellek[anahtar] = tx
	return tx

## önden duruşta iki gözün dikdörtgeni (hücre pikseli): sol, sağ
static func gozler(L: Dictionary) -> Array:
	var K := _kodlar(_yol(L))
	var o := []
	for yari in 2:
		var r := Rect2i()
		for y in HH:
			for x in range(yari * HW / 2, (yari + 1) * HW / 2):
				var k := K[y * HW * KARE + x]
				if (k >= 48 and k < 52) or k == 73 or k == 74: r = Rect2i(x, y, 1, 1) if r.size == Vector2i.ZERO else r.merge(Rect2i(x, y, 1, 1))
		if r.size != Vector2i.ZERO: o.append(r)
	return o

## sayfanın ışık kabartması (grafik.gd)
static func kabartma(L: Dictionary) -> Texture2D:
	return load(_yol(L) + "_n.png")

## bir yöndeki duruş; yuz: yalnız baş (konuşma resmi)
static func kesit(L: Dictionary, yon := 0, yuz := false) -> AtlasTexture:
	var anahtar := "kesit%d" % yon + JSON.stringify(L)
	if not _onbellek.has(anahtar):      # yalnız bu kare boyanır (bütün sayfa 70 kat uzun sürer; karakter yaratmada saç resimleri beklemesin)
		var K := _kodlar(_yol(L)); var P := _palet(L)
		var o := PackedInt32Array(); o.resize(HW * HH)
		for y in HH:
			var s := (yon * HH + y) * HW * KARE
			for x in HW:
				var k := K[s + x]
				if k: o[y * HW + x] = P[k]
		for y in _yuz(L):
			var yy := int(y[1]) - yon * HH
			if yy >= 0 and yy < HH: o[yy * HW + int(y[0])] = P[80 + int(y[2])]
		if _onbellek.size() > 120: _onbellek.clear()
		_onbellek[anahtar] = ImageTexture.create_from_image(Image.create_from_data(HW, HH, false, Image.FORMAT_RGBA8, o.to_byte_array()))
	var at := AtlasTexture.new()
	at.atlas = _onbellek[anahtar]
	at.region = Rect2(0, 6 if yuz else 0, HW, 44 if yuz else HH)
	return at

## bir kareyi dünya boyunda çizer; (x, y): eski 26 × 40 hücrenin sol üstü
static func ciz(c: CanvasItem, tx: Texture2D, x: float, y: float, yon: int, a := 1.0, kare := 0) -> void:
	c.draw_texture_rect_region(tx, Rect2(x, y, HW / 2.0, HH / 2.0), Rect2(kare * HW, yon * HH, HW, HH), Color(1, 1, 1, a))

## web cDefaults + buildLook: yaratıcının seçimlerinden görünüş
static func varsayilan(g: String) -> Dictionary:
	return {g = g, skin = 0, hair = 0, hs = "short", shirt = 0, pants = 0, dress = false, eye = 0, face = 0} if g == "e" else {g = g, skin = 0, hair = 2, hs = "long", shirt = 2, pants = 5, dress = true, eye = 0, face = 0}

static func gorunus(s: Dictionary) -> Dictionary:
	var V := veri()
	var CC: Dictionary = V.CC
	var g: String = s.g
	var sk: Array = CC.skin[int(s.skin)]
	var hr: Array = CC.hair[int(s.hair)]
	var dress: bool = bool(s.dress) and g == "k"
	return {gender = g, hs = s.hs, skin = sk[0], hair = hr[0], shirt = CC.shirt[int(s.shirt)], pants = sk[0] if dress else CC.pants[int(s.pants)], dress = dress, eye = V.EYES[int(s.eye)][0], face = int(s.face)}
