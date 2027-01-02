class_name CanliResim
## Canlı resimlerinin iki düzeni (belge Sistemler › Canlıların yeni çizimi). Eski: 6 kare (0 duruş, 1–4 adım, 5 hamle), dünya boyunda.
## Yeni ("kat": 2): iki kat sık piksel, 15 kare: 0–3 nefes, 4–11 adım, 12 gerilme, 13 hamle, 14 toplanma; uçanlar "hav" kadar yukarıda durur.
## Ölçüler (fw, fh, ox, oy, top) her iki düzende de dünya pikselidir.

static func kat(D: Dictionary) -> float: return float(D.get("kat", 1))

static func kur(s: Sprite2D, D: Dictionary) -> void:
	s.texture = D.tex if D.has("tex") else load(D.file)
	s.hframes = int(D.frames)
	s.centered = false
	s.scale = Vector2.ONE / kat(D)
	yon(s, D, 1)

## sağa (1) ya da sola (-1) bakış; `yuk` 0 ise uçan da yere iner
static func yon(s: Sprite2D, D: Dictionary, face: int, yuk := 1.0) -> void:
	s.flip_h = face < 0
	s.offset = Vector2(-float(D.ox) if face > 0 else float(D.ox) - float(D.fw), -float(D.oy) - float(D.get("hav", 0)) * yuk) * kat(D)

static func dur(D: Dictionary, t: float) -> int:
	if kat(D) < 2.0: return 0
	return int(t * (8.0 if D.has("hav") else 3.2)) % 4

## adim: yürünen süre · hiz: kare/sn çarpanı (gezinme 1, kovalama 1,8)
static func yuru(D: Dictionary, adim: float, hiz := 1.0) -> int:
	if kat(D) < 2.0: return 1 + int(floor(adim * 10.0 * hiz / PI)) % 4
	if D.has("hav"): return 4 + int(adim * 11.0) % 8
	return 4 + int(adim * 8.0 * hiz) % 8

static func hamle(D: Dictionary) -> int: return 5 if kat(D) < 2.0 else 13
static func gerilme(D: Dictionary) -> int: return 0 if kat(D) < 2.0 else 12
static func toplan(D: Dictionary) -> int: return 0 if kat(D) < 2.0 else 14

## duruş karesi, tek resim olarak (almanak, arena)
static func resim(D: Dictionary) -> Texture2D:
	var f: String = str(D.get("file", D.get("png", "")))
	if f == "" or not ResourceLoader.exists(f): return null
	var t: Texture2D = load(f)
	var a := AtlasTexture.new()
	a.atlas = t
	var k := kat(D)
	a.region = Rect2(0, 0, float(D.get("fw", t.get_width())) * k, float(D.get("fh", t.get_height())) * k)
	return a

## adından ölçü (yan işlerin kendi çizdiği tavşan, kartal, güve…); dosya adı "res://art/canli_<ad>.png"
static var _olcu := {}
static func olcu(ad: String) -> Dictionary:
	if _olcu.is_empty():
		for b in ["cayir", "orman", "bataklik", "kayalik", "kristal", "kul"]:
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/canlilar_%s.json" % b)).canlilar
			for k in d: _olcu[str(d[k].file)] = d[k]
	return _olcu.get("res://art/canli_%s.png" % ad, {})

## bir kareyi düğümün içine çizer: `ayak` ayağının yeri, `olc` büyütme
static func ciz(n: CanvasItem, ad: String, ayak: Vector2, kare: int, olc := 1.0, sol := false) -> void:
	var D := olcu(ad)
	if D.is_empty(): return
	var k := kat(D)
	var w := float(D.fw); var h := float(D.fh)
	var q := Rect2(ayak.x - (float(D.ox) if not sol else w - float(D.ox)) * olc, ayak.y - float(D.oy) * olc, w * olc, h * olc)
	if sol: q.size.x = -q.size.x
	n.draw_texture_rect_region(load(D.file), q, Rect2(kare * w * k, 0, w * k, h * k))
