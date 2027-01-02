extends Node2D
## Zemin (belge Godot › Grafik-6): karo haritası ekran kartına bir resim olarak verilir, zemin.gdshader çizer. Karo karo döşenmez;
## kıyılar ve çim sınırları kıvrılır, su derinleştikçe koyulaşır, köpük kıyıyı izler. 32 karoluk parçalar halinde durur ki her
## parça yalnız kendi yakınındaki ışıkları alsın (bir çizimin alabildiği ışık sayısı sınırlıdır).

const SU := [3, 4, 5, 10]
const PARCA := 32

var oyun
var mat := ShaderMaterial.new()
var _parca: Array[RID] = []

func kur(o) -> void:
	oyun = o
	mat.shader = preload("res://scripts/zemin.gdshader")
	material = mat
	var ada2: bool = o.ada == 2
	mat.set_shader_parameter("boy", Vector2i(o.bw, o.bh))
	mat.set_shader_parameter("kose", Vector2(o.bx0, o.by0) * o.T)
	mat.set_shader_parameter("ayrintili", not ada2)
	mat.set_shader_parameter("eski", _esit(load("res://art/ada2/karolar.png" if ada2 else "res://art/karolar.png")))
	var n := FastNoiseLite.new()
	n.seed = 7; n.frequency = 0.02; n.fractal_octaves = 3
	var gi := n.get_seamless_image(256, 256)
	mat.set_shader_parameter("gurultu", ImageTexture.create_from_image(gi))
	if not ada2: mat.set_shader_parameter("doku", _dokular())
	yenile()
	for y in range(0, o.bh, PARCA):
		for x in range(0, o.bw, PARCA):
			var c := RenderingServer.canvas_item_create()
			RenderingServer.canvas_item_set_parent(c, get_canvas_item())
			RenderingServer.canvas_item_set_use_parent_material(c, true)
			RenderingServer.canvas_item_add_rect(c, Rect2(Vector2(o.bx0 + x, o.by0 + y) * o.T, Vector2(mini(PARCA, o.bw - x), mini(PARCA, o.bh - y)) * o.T), Color.WHITE)
			_parca.append(c)

func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE:
		for c in _parca: RenderingServer.free_rid(c)

## karonun ortanca rengi: üstündeki taş, çiçek ya da su birikintisi tonu bozmaz
static func ortanca(im: Image, x: int, y: int) -> Color:
	var L := []
	for j in range(1, 16, 3):
		for i in range(1, 16, 3): L.append(im.get_pixel(x * 16 + i, y * 16 + j))
	L.sort_custom(func(a: Color, b: Color): return a.get_luminance() < b.get_luminance())
	return L[12]

## karo setinde bir türün sekiz çeşidi aynı ortalama tona getirilir (yan yana gelince dama tahtası gibi görünmesin)
func _esit(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height() / 16:
		var o := Color(0, 0, 0)
		var T: Array[Color] = []
		for x in 8:
			T.append(ortanca(im, x, y))
			o += T[x] / 8.0
		for x in 8:
			var f := o - T[x]
			for j in 16:
				for i in 16:
					var c := im.get_pixel(x * 16 + i, y * 16 + j)
					im.set_pixel(x * 16 + i, y * 16 + j, Color(c.r + f.r, c.g + f.g, c.b + f.b, 1.0))
	return ImageTexture.create_from_image(im)

func _dokular() -> Texture2DArray:
	var L: Array[Image] = []
	var bayrak := 0
	for k in 20:
		var yol := "res://art/zemin2x_%d.png" % k
		if k >= 6 and not ResourceLoader.exists(yol):
			L.append(L[0]); continue
		bayrak |= 1 << k
		var im: Image = (load(yol if ResourceLoader.exists(yol) else "res://art/zemin_%d.png" % k) as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		if im.get_width() != 256: im.resize(256, 256, Image.INTERPOLATE_NEAREST)
		L.append(im)
	var t := Texture2DArray.new()
	t.create_from_images(L)
	mat.set_shader_parameter("dokulu", bayrak)
	return t

## karolar değişince (sıradağ çökünce) haritayı yeniden verir
func yenile() -> void:
	var tv: PackedByteArray = oyun.tvar
	mat.set_shader_parameter("harita", ImageTexture.create_from_image(Image.create_from_data(oyun.bw, oyun.bh, false, Image.FORMAT_R8, tv)))
	var tablo := PackedByteArray(); tablo.resize(256)
	for i in 256: tablo[i] = 0 if (i >> 3) in SU else 255
	var m := PackedByteArray(); m.resize(tv.size())
	for i in tv.size(): m[i] = tablo[tv[i]]
	var im := Image.create_from_data(oyun.bw, oyun.bh, false, Image.FORMAT_R8, m)
	im.generate_mipmaps()
	mat.set_shader_parameter("kara", ImageTexture.create_from_image(im))

func _process(_d: float) -> void:
	if oyun.zaman == null: return
	var g: float = oyun.zaman.altin()
	var k: float = oyun.zaman.karanlik()
	mat.set_shader_parameter("pirilti", Vector3(1, 1, 1).lerp(Vector3(1.0, 0.82, 0.5), g).lerp(Vector3(0.8, 0.9, 1.0), k))
	mat.set_shader_parameter("pirilti_esik", 0.90 - 0.13 * k - 0.05 * g)
	mat.set_shader_parameter("pirilti_ok", 0.75 + 0.25 * maxf(g, k))
