extends Node2D
## Vuruş hissi (belge Sistemler › Dövüş › Vuruş hissi): savuruşun hilal izi, darbe yıldızı, saçılan parçalar, darbe donması.
## Ekranı oynatmaz, zamanı yavaşlatmaz; yalnızca vuran silah ve vurulan canlı kısacık durur.

var oyun
var izler: Array = []       # {p, a0, a1, r, kal, sure, t, c}
var yildizlar: Array = []   # {p, a, r, t, sure, c}
var tozlar: Array = []      # {p, r, t}
var dikenler: Array = []   # {p, t, c}: yerden fışkıranlar
var toz_kat := Node2D.new()
var yildiz_kat := Node2D.new()
var dur := 0.0              # donma sürerken silahın izi de durur

func kur(o) -> void:
	oyun = o
	z_index = 22
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	toz_kat.z_index = 4
	toz_kat.draw.connect(_toz_ciz)
	o.add_child(toz_kat)
	yildiz_kat.z_index = 23
	yildiz_kat.draw.connect(_yildiz_ciz)
	o.add_child(yildiz_kat)

## yay biçimli iz: baş a0'dan a1'e gider, kuyruk arkasından yetişir
func yay(p: Vector2, a0: float, a1: float, r: float, kal: float, sure: float, c: Color, gec := 0.0) -> void:
	izler.append({p = p, a0 = a0, a1 = a1, r = r, kal = kal, sure = sure, t = sure * 0.22 - gec, c = c})

## düz saplama izi
func cizgi(p: Vector2, yon: Vector2, r: float, kal: float, sure: float, c: Color) -> void:
	izler.append({p = p, yon = yon, r = r, kal = kal, sure = sure, t = 0.0, c = c})

## hızlı başlar, yavaşlar
static func hizli(k: float) -> float:
	k = 1.0 - clampf(k, 0.0, 1.0)
	return 1.0 - k * k * k

static func malzeme(tur: String, tur_k: String) -> String:
	var k := tur.to_lower()
	if tur_k == "ys" or k.contains("gölge muhafız") or k.contains("gök bekçisi"): return "isik"
	if k.contains("kristal"): return "kristal"
	if k.contains("robot") or k.contains("dron") or k.contains("hurda") or k.contains("pas "): return "metal"
	if k.contains("lav ") or k.contains("kor ") or k.contains("cin"): return "kor"
	if k.contains("golem") or k.contains("kaplumbağa"): return "tas"
	return "kan"

const RENK := {"isik": ["#c080ff", "#f0d8ff"], "kristal": ["#9ad8ff", "#ffffff"], "metal": ["#ffd060", "#c8ccd4"], "kor": ["#ff7a2a", "#ffd060"],
	"tas": ["#8d9196", "#5a5e66"], "kan": ["#c02a26", "#7a1614"]}

## bir canlıya darbe değdi; donma süresini döndürür
func darbe(a, dm: int, yon: Vector2, kritik: bool, son: bool) -> float:
	var agir: bool = ["gurz"].has(str(oyun.oyuncu.silah_v().get("mace", ""))) or str(oyun.oyuncu.silah_v().get("kind", "")) == "axe"
	var guc := clampf(float(dm) / maxf(1.0, float(a.D.hp)) * 2.0, 0.0, 1.0)
	var p: Vector2 = a.position + Vector2(0, -clampf(float(a.D.top) * 0.5, 4.0, 14.0)) - yon * float(a.D.r) * 0.5
	var r := 9.0 + guc * 4.0 + (4.0 if kritik else 0.0) + (3.0 if son else 0.0)
	yildizlar.append({p = p, a = yon.angle(), r = r, t = 0.0, sure = 0.16 + (0.05 if kritik or son else 0.0), c = Color("#ff9a4a") if kritik else Color("#fff0c0")})
	var R: Array = RENK[malzeme(a.tur, a.tur_k)]
	var yer: float = a.position.y
	for i in 8 + int(guc * 6.0) + (6 if son else 0):
		var v := yon.rotated(randf_range(-0.8, 0.8)) * randf_range(35.0, 95.0) + Vector2(0, -randf_range(20.0, 60.0))
		oyun.efekt.kirik(p, v, randf_range(0.45, 0.8), Color(R[i % 2]), 2 if i % 3 == 0 else 1, yer + randf_range(-2.0, 4.0))
	var d := 0.12 if son else (0.1 if kritik else (0.08 if agir else 0.05))
	dur = maxf(dur, d)
	return d

## oyuncuya darbe değdi
func oyuncuya(p: Vector2, yon: Vector2) -> void:
	yildizlar.append({p = p + Vector2(0, -8) - yon * 4.0, a = yon.angle(), r = 11.0, t = 0.0, sure = 0.18, c = Color("#ff5a3a")})

## devrilen canavarın altından kalkan toz
func toz(p: Vector2, r: float) -> void:
	tozlar.append({p = p, r = r, t = 0.0})

## yerden fışkıran üç sivri uç: çıkar, durur, geri çekilir
func diken(p: Vector2, c: Color) -> void:
	dikenler.append({p = p, t = 0.0, c = c})

func _process(dt: float) -> void:
	if izler.is_empty() and yildizlar.is_empty() and tozlar.is_empty() and dikenler.is_empty(): return
	for i in range(dikenler.size() - 1, -1, -1):
		dikenler[i].t += dt
		if dikenler[i].t > 0.5: dikenler.remove_at(i)
	dur = maxf(0.0, dur - dt)
	for i in range(izler.size() - 1, -1, -1):
		if dur <= 0.0: izler[i].t += dt
		if izler[i].t > izler[i].sure * 2.0: izler.remove_at(i)
	for i in range(yildizlar.size() - 1, -1, -1):
		yildizlar[i].t += dt
		if yildizlar[i].t > yildizlar[i].sure: yildizlar.remove_at(i)
	for i in range(tozlar.size() - 1, -1, -1):
		tozlar[i].t += dt
		if tozlar[i].t > 0.45: tozlar.remove_at(i)
	queue_redraw(); toz_kat.queue_redraw(); yildiz_kat.queue_redraw()

func _toz_ciz() -> void:
	for z in dikenler:
		var k: float = hizli(z.t / 0.1) * (1.0 - smoothstep(0.3, 0.5, z.t))
		for u in [[-6.0, 9.0, -2.0], [5.0, 11.0, 2.0], [0.0, 17.0, 0.0]]:
			var b: Vector2 = z.p + Vector2(u[0], u[2] * 0.5)
			var tepe := b + Vector2(u[0] * 0.5, -float(u[1]) * k)
			toz_kat.draw_colored_polygon(PackedVector2Array([b + Vector2(-4, 0), tepe + Vector2(0, -2), b + Vector2(4, 0)]), Color("#1c1420"))
			if k > 0.15:
				toz_kat.draw_colored_polygon(PackedVector2Array([b + Vector2(-2.6, -0.5), tepe, b + Vector2(0.4, -0.5)]), (z.c as Color).lightened(0.25))
				toz_kat.draw_colored_polygon(PackedVector2Array([b + Vector2(0.2, -0.5), tepe, b + Vector2(2.6, -0.5)]), (z.c as Color).darkened(0.25))
	for t in tozlar:
		var k: float = t.t / 0.45
		for i in 7:
			var a: float = i / 7.0 * TAU + t.r
			var q: Vector2 = t.p + Vector2(cos(a), sin(a) * 0.4) * (float(t.r) * (0.6 + 0.9 * hizli(k))) + Vector2(0, -3.0 * k)
			toz_kat.draw_circle(q, 2.6 * (1.0 - k * 0.6), Color(0.82, 0.76, 0.62, 0.42 * (1.0 - k)))

const N := 14
func _draw() -> void:
	for z in izler:
		var bas := hizli(z.t / z.sure)
		var kuy := hizli((z.t - z.sure * 0.45) / (z.sure * 1.5))
		var son: float = clampf(2.0 - z.t / z.sure, 0.0, 1.0)
		if z.has("yon"):
			var d: Vector2 = z.yon
			var n := d.orthogonal() * float(z.kal) * 0.5
			var u: Vector2 = z.p + d * z.r * bas
			var g: Vector2 = z.p + d * z.r * kuy
			var c1: Color = z.c; c1.a = son
			var c0: Color = z.c; c0.a = 0.0
			var orta := u.lerp(g, 0.25)
			draw_primitive(PackedVector2Array([g, orta + n, orta - n]), PackedColorArray([c0, c1, c1]), PackedVector2Array())
			draw_primitive(PackedVector2Array([u, orta + n, orta - n]), PackedColorArray([Color(1, 1, 1, son), c1, c1]), PackedVector2Array())
			continue
		var b0 := lerpf(z.a0, z.a1, kuy)
		var b1 := lerpf(z.a0, z.a1, bas)
		if absf(b1 - b0) < 0.02: continue
		for i in N:
			var k0 := float(i) / N
			var k1 := float(i + 1) / N
			var d0 := Vector2.from_angle(lerpf(b0, b1, k0))
			var d1 := Vector2.from_angle(lerpf(b0, b1, k1))
			# hilal: kuyrukta ince, başa doğru kalın, uçta yine sivri
			var h0: float = z.kal * sin(pow(k0, 1.6) * PI * 0.94)
			var h1: float = z.kal * sin(pow(k1, 1.6) * PI * 0.94)
			var c0: Color = z.c; c0.a = k0 * son * 0.9
			var c1: Color = z.c; c1.a = k1 * son * 0.9
			var ic0 := c0; ic0.a *= 0.15
			var ic1 := c1; ic1.a *= 0.15
			draw_primitive(PackedVector2Array([z.p + d0 * z.r, z.p + d1 * z.r, z.p + d1 * (z.r - h1), z.p + d0 * (z.r - h0)]), PackedColorArray([c0, c1, ic1, ic0]), PackedVector2Array())
			draw_line(z.p + d0 * z.r, z.p + d1 * z.r, Color(1, 1, 1, c1.a * 0.8), 1.0)

func _yildiz_ciz() -> void:
	for y in yildizlar:
		var k: float = y.t / y.sure
		var r: float = y.r * (0.55 + 0.45 * hizli(k * 2.0))
		var inc := (1.0 - k) * (1.0 - k)
		var c: Color = y.c; c.a = 1.0 - k * k
		for i in 6:
			# darbe yönündeki ve ters yöndeki kollar uzun, ötekiler kısa
			var a: float = y.a + i * PI / 3.0
			var boy := r * (1.25 if i % 3 == 0 else 0.75)
			var d := Vector2.from_angle(a)
			var n := d.orthogonal() * maxf(0.4, 2.2 * inc)
			# koyu turuncu dış, açık iç: beyaz parlayan canlının üstünde de okunur
			var dc := Color(c.r * 0.85, c.g * 0.42, c.b * 0.12, c.a)
			yildiz_kat.draw_primitive(PackedVector2Array([y.p + d * (boy + 2.0), y.p + n * 1.7, y.p - n * 1.7]), PackedColorArray([dc, dc, dc]), PackedVector2Array())
		for i in 6:
			var a: float = y.a + i * PI / 3.0
			var d := Vector2.from_angle(a)
			var n := d.orthogonal() * maxf(0.4, 2.2 * inc)
			yildiz_kat.draw_primitive(PackedVector2Array([y.p + d * r * (1.25 if i % 3 == 0 else 0.75), y.p + n, y.p - n]), PackedColorArray([c, Color(1, 1, 1, c.a), Color(1, 1, 1, c.a)]), PackedVector2Array())
		yildiz_kat.draw_circle(y.p, r * 0.3 * inc + 0.5, Color(1, 1, 1, c.a))
