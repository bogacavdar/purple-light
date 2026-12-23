extends Node
## Yakınlık (belge Godot › Grafik-9): adadaki binlerce ağaç, ot ve kayadan yalnız oyuncunun çevresindekiler çizilir ve sıralanır.
## Düğümlerin `visible` değeri değişmez (oyun kuralları onu okur); yalnız ekran kartına giden görünürlük kapanır. Uzaktaki ağaçlar uyur.

const KOVA := 256.0
const CEVRE := 4      # oyuncunun kovasının dört yanı: en az 1024 dünya pikseli (en geniş ekranın yarısından çok)

var oyun
var _kova := {}
var _acik := {}       # çizilen kovalar
var _n := Vector2i(-1, -1)
var _yer := Vector2i(999999, 0)
var _t := 0.0

func kur(o) -> void:
	oyun = o
	_yenile()

func _process(dt: float) -> void:
	_t += dt
	var n := Vector2i(oyun.agaclar.size(), oyun.dugumler.size())
	if n != _n: _yenile()
	var y := Vector2i((oyun.oyuncu.position / KOVA).floor())
	if y != _yer: _gec(y)

func _yenile() -> void:
	_n = Vector2i(oyun.agaclar.size(), oyun.dugumler.size())
	_kova.clear()
	for L in [oyun.agaclar, oyun.dugumler]:
		for a in L:
			if not is_instance_valid(a): continue
			var q := Vector2i((a.position / KOVA).floor())
			if not _kova.has(q): _kova[q] = []
			_kova[q].append(a)
	_yer = Vector2i((oyun.oyuncu.position / KOVA).floor())
	_acik.clear()
	for q in _kova:
		var ac := _icinde(q, _yer)
		if ac: _acik[q] = true
		_ayarla(q, ac)

func _icinde(q: Vector2i, y: Vector2i) -> bool:
	return absi(q.x - y.x) <= CEVRE and absi(q.y - y.y) <= CEVRE

func _gec(y: Vector2i) -> void:
	_yer = y
	for q in _acik.keys():
		if not _icinde(q, y):
			_acik.erase(q); _ayarla(q, false)
	for dy in range(-CEVRE, CEVRE + 1):
		for dx in range(-CEVRE, CEVRE + 1):
			var q := y + Vector2i(dx, dy)
			if _kova.has(q) and not _acik.has(q):
				_acik[q] = true; _ayarla(q, true)

func _ayarla(q: Vector2i, ac: bool) -> void:
	for a in _kova[q]:
		if not is_instance_valid(a): continue
		RenderingServer.canvas_item_set_visible(a.get_canvas_item(), ac and a.visible)
		if a.has_method("uyu"): a.uyu(not ac, _t)
