extends Node
## Bölgelerin doğası (belge ACT 1 › Bölgelerin görünüşü): her bölgenin kendi taşları, gövdeleri, çalıları ve uzaktan görünen simge yerleri.
## Yerler data/doga.json'da (üreten: act1_31ara/yerlestir.py). Yalnız çevredekiler sahneye girer. Toplanmaz; bir kısmının içinden geçilmez ("k").
## Üstüne yapı kurulan yerdeki süs kalkar (kayıtlı eski yapılar dahil), oyuncunun hiçbir işi doğa süsüne takılmaz.

const KOVA := 256.0
const CEVRE := 3
const HUCRE := 64.0
const CICEK := ["cicek", "cali", "egrelti", "saz", "mantar_b"]     # yumuşak: hafif salınır, gölgesi yere uzamaz
const PARLAR := {"kul_volkan": ["#ff7a2a", 74.0, -52.0], "kul_kaya_a": ["#ff7a2a", 36.0, -14.0], "kul_baca": ["#ff8a3a", 26.0, -10.0], "kul_govde_a": ["#ff7a2a", 16.0, -16.0],
	"kristal_yer_c": ["#60d0ff", 22.0, 0.0], "kristal_yer_a": ["#60d0ff", 18.0, 0.0],
	"kristal_dev": ["#a860ff", 96.0, -62.0], "kristal_a": ["#a868ff", 44.0, -26.0], "kristal_b": ["#d080ff", 30.0, -12.0],
	"kristal_mantar_a": ["#7ad8ff", 38.0, -40.0], "kristal_mantar_b": ["#7ad8ff", 22.0, -10.0]}

var oyun
var _s: Array = []          # {n, x, y, f, k, sil}
var _kova := {}             # kova → [sıra no]
var _kati := {}             # hücre → [[Rect2, sıra no]]
var _acik := {}             # sıra no → Sprite2D
var _yer := Vector2i(999999, 0)
var _doku := {}
var _mat: ShaderMaterial
var _hale: GradientTexture2D
var _ekle: CanvasItemMaterial
var _isik: Array = []
var _t := 0.0

func kur(o) -> void:
	oyun = o
	if oyun.ada != 1 or not FileAccess.file_exists("res://data/doga.json"): set_process(false); return
	_s = oyun._json("res://data/doga.json").s
	for i in _s.size():
		var d: Dictionary = _s[i]
		var q := Vector2i((Vector2(d.x, d.y) / KOVA).floor())
		if not _kova.has(q): _kova[q] = []
		_kova[q].append(i)
		for k in d.k:
			var r := Rect2(float(k[0]) - float(k[1]), float(d.y) - float(k[2]) * 2.0, float(k[1]) * 2.0, float(k[2]) * 2.0)
			var a := Vector2i((r.position / HUCRE).floor()); var b := Vector2i((r.end / HUCRE).floor())
			for y in range(a.y, b.y + 1):
				for x in range(a.x, b.x + 1):
					var h := Vector2i(x, y)
					if not _kati.has(h): _kati[h] = []
					_kati[h].append([r, i])
	var sh := Shader.new(); sh.code = oyun.grafik.RUZGAR
	_mat = ShaderMaterial.new(); _mat.shader = sh; _mat.set_shader_parameter("taban", 0.0); _mat.set_shader_parameter("guc", 0.7)
	_hale = GradientTexture2D.new(); _hale.width = 64; _hale.height = 64; _hale.fill = GradientTexture2D.FILL_RADIAL
	_hale.fill_from = Vector2(0.5, 0.5); _hale.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.42, 1.0]); _hale.gradient = g
	_ekle = CanvasItemMaterial.new(); _ekle.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _ekle.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

## oyuncu ya da canlı bir kayaya, gövdeye, kristale takılır mı
func engel(p: Vector2, half: float) -> bool:
	for e in _kati.get(Vector2i((p / HUCRE).floor()), []):
		if not _s[e[1]].has("sil") and e[0].grow(half).has_point(p): return true
	if half > 0.0:
		var h := Vector2i((p / HUCRE).floor())
		for d in [Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half)]:
			var q := Vector2i(((p + d) / HUCRE).floor())
			if q == h: continue
			for e in _kati.get(q, []):
				if not _s[e[1]].has("sil") and e[0].grow(half).has_point(p): return true
	return false

## alandaki süsler kalkar (yapı kurulunca, arena açılınca)
func ac(r: Rect2) -> void:
	if _s.is_empty(): return
	var a := Vector2i((r.position / KOVA).floor()) - Vector2i.ONE; var b := Vector2i((r.end / KOVA).floor()) + Vector2i.ONE
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for i in _kova.get(Vector2i(x, y), []):
				var d: Dictionary = _s[i]
				if d.has("sil"): continue
				var de := r.grow(4.0).has_point(Vector2(d.x, d.y))
				for k in d.k:
					if r.intersects(Rect2(float(k[0]) - float(k[1]), float(d.y) - float(k[2]) * 2.0, float(k[1]) * 2.0, float(k[2]) * 2.0)): de = true
				if de:
					d.sil = true
					if _acik.has(i): _kaldir(i)

func _process(dt: float) -> void:
	_t += dt
	var P: Vector2 = oyun.oyuncu.position
	var y := Vector2i((P / KOVA).floor())
	if y != _yer: _gec(y)
	var karan: float = oyun.zaman.karanlik() if oyun.zaman != null else 0.0
	for sp in _isik:
		sp.self_modulate.a = (0.27 + 0.27 * karan) * (0.86 + 0.14 * sin(_t * 1.4 + sp.global_position.x * 0.05))
	for i in _acik:      # arkasında kalınca saydamlaşır (ağaçlar gibi)
		var s: Sprite2D = _acik[i]
		if not s.has_meta("boy"): continue
		var b: Vector2 = s.get_meta("boy")
		var ark := P.y < s.position.y - 1.0 and P.y > s.position.y - b.y + 6.0 and absf(P.x - s.position.x) < b.x * 0.5 - 2.0
		s.modulate.a = move_toward(s.modulate.a, 0.42 if ark else 1.0, dt * 4.0)

func _gec(y: Vector2i) -> void:
	_yer = y
	for i in _acik.keys():
		var q := Vector2i((_acik[i].position / KOVA).floor())
		if absi(q.x - y.x) > CEVRE or absi(q.y - y.y) > CEVRE: _kaldir(i)
	for dy in range(-CEVRE, CEVRE + 1):
		for dx in range(-CEVRE, CEVRE + 1):
			for i in _kova.get(y + Vector2i(dx, dy), []):
				if not _acik.has(i) and not _s[i].has("sil"): _koy(i)

func _kaldir(i: int) -> void:
	var s: Sprite2D = _acik[i]; _acik.erase(i)
	if s.has_meta("isik"): _isik.erase(s.get_meta("isik"))
	oyun.golgeler.esya.erase(s)
	s.queue_free()

func _koy(i: int) -> void:
	var d: Dictionary = _s[i]
	if not _doku.has(d.n): _doku[d.n] = load("res://art/doga/%s.png" % d.n)
	var tx: Texture2D = _doku[d.n]
	if tx == null: d.sil = true; return
	var s := Sprite2D.new()
	s.texture = oyun.grafik.kabart(tx); s.centered = false
	s.offset = Vector2(-roundf(tx.get_width() / 2.0), 3 - tx.get_height())
	s.scale = Vector2(0.5, 0.5); s.flip_h = int(d.f) == 1
	s.position = Vector2(roundf(d.x), roundf(d.y))
	if str(d.n).contains("_yer_"):      # yere serili ayrıntı (yaprak, çakıl, kar öbeği, kor çatlağı): ayağın altında kalır, gölgesi olmaz
		s.offset = -(Vector2(tx.get_size()) / 2.0).round(); s.z_index = -8; s.modulate.a = 0.9
		_parlat(s, d.n); oyun.nesneler.add_child(s); _acik[i] = s
		return
	var yumusak := false
	for c in CICEK: yumusak = yumusak or str(d.n).contains(c)
	if yumusak: s.material = _mat
	else: oyun.golgeler.esya.append(s)
	if tx.get_height() > 84: s.set_meta("boy", Vector2(tx.get_size()) / 2.0)
	_parlat(s, d.n)
	oyun.nesneler.add_child(s)
	_acik[i] = s

func _parlat(s: Sprite2D, n: String) -> void:
	if PARLAR.has(n):
		var R: Array = PARLAR[n]
		var h := Sprite2D.new(); h.texture = _hale; h.material = _ekle; h.modulate = Color(R[0])
		h.position = Vector2(0, float(R[2]) * 2.0); h.scale = Vector2.ONE * float(R[1]) / 16.0
		s.add_child(h); s.set_meta("isik", h); _isik.append(h)
