## Uçan yazılar (-hasar, "!") ve küçük parçacıklar (web floats / parts)
extends Node2D

var yazilar: Array = []
var parcalar: Array = []
var font: Font

func _ready() -> void:
	font = Tema.dunya

func yazi(p: Vector2, metin: String, renk: Color, boy: int = 8) -> void:
	yazilar.append({p = p, t = 0.0, m = metin, c = renk, b = boy, h = 0.0})

## hasar yazısı: büyüyüp yerine oturur, yanlara dağılarak üst üste binmez
var _yan := 1.0
func hasar(p: Vector2, metin: String, renk: Color, boy: int = 9) -> void:
	_yan = -_yan
	yazilar.append({p = p, t = 0.0, m = metin, c = renk, b = boy, h = _yan * randf_range(5.0, 11.0), pat = true})

func parca(p: Vector2, v: Vector2, omur: float, renk: Color) -> void:
	parcalar.append({p = p, v = v, l = omur, c = renk})

## yere düşüp bir kez seken kırık (yer: düşeceği y)
func kirik(p: Vector2, v: Vector2, omur: float, renk: Color, boy: int, yer: float) -> void:
	parcalar.append({p = p, v = v, l = omur, c = renk, b = boy, y = yer})

func _process(dt: float) -> void:
	for i in range(yazilar.size() - 1, -1, -1):
		var y = yazilar[i]
		y.t += dt
		if y.t > 0.9:
			yazilar.remove_at(i)
	for i in range(parcalar.size() - 1, -1, -1):
		var q = parcalar[i]
		q.l -= dt
		q.p += q.v * dt
		q.v.y += (260.0 if q.has("y") else 80.0) * dt
		if q.has("y") and q.v.y > 0.0 and q.p.y >= q.y:
			q.p.y = q.y
			q.v = Vector2(q.v.x * 0.4, -q.v.y * 0.3) if q.v.y > 25.0 else Vector2.ZERO
		if q.l <= 0:
			parcalar.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for q in parcalar:
		var qc: Color = q.c
		var qb: int = q.get("b", 1)
		if q.has("y"): qc.a *= clampf(q.l * 5.0, 0.0, 1.0)
		draw_rect(Rect2(roundf(q.p.x), roundf(q.p.y), qb, qb), qc)
	for y in yazilar:
		var a := clampf(1.5 - y.t * 1.6, 0.0, 1.0)
		var p: Vector2 = y.p + Vector2(y.h * (1.0 - pow(1.0 - minf(y.t / 0.5, 1.0), 2.0)), -y.t * 18.0)
		var s := font.get_string_size(y.m, HORIZONTAL_ALIGNMENT_LEFT, -1, y.b)
		var c: Color = y.c
		c.a = a
		if y.has("pat"):
			var o := 1.0 + 0.7 * pow(1.0 - minf(y.t / 0.14, 1.0), 2.0)
			draw_set_transform(p, 0.0, Vector2(o, o))
			p = Vector2.ZERO
		draw_string_outline(font, p - Vector2(s.x / 2, 0), y.m, HORIZONTAL_ALIGNMENT_LEFT, -1, y.b, 2, Color(0.08, 0.06, 0.05, a))
		draw_string(font, p - Vector2(s.x / 2, 0), y.m, HORIZONTAL_ALIGNMENT_LEFT, -1, y.b, c)
		if y.has("pat"): draw_set_transform(Vector2.ZERO)
