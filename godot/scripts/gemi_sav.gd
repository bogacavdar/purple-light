## ACT 1'in finali: gemi kurulunca üç dalga (belge ACT 1 › Gemi savunması, 2 Ocak 2027, Boğaç: "Hepsini kodla"). Hikâye modunda yok.
## Malzeme bir kez verilir; bayılan ya da uzaklaşan, enkazın başında F ile kaldığı dalgadan sürdürür.
extends Node2D

const IS := {
	1: {ad = "Yelken bağı", sn = 6.0, yer = [Vector2(-50, 16), Vector2(50, 16)], soz = "Barbaros: Gölgeler gemiyi istemiyor! İki yelken bağını tut (F basılı), gerisi bende!"},
	2: {ad = "Sızıntı", sn = 5.0, yer = [Vector2(-24, 20), Vector2(26, 20)], soz = "Barbaros: Gövde su alıyor! Sızıntıları önce kapatırsan elim boşalır, zıpkınla yardım ederim."},
	3: {ad = "Fener", sn = 4.0, yer = [Vector2(0, 22)], soz = "Barbaros: Büyüğü geliyor. Onu indir, sonra feneri yak; ışığı gören bir daha yaklaşmaz."}}
const UZAK := 520.0
const GERI := 8.0
const GELEN := [["Gölge kurdu", "Gölge kurdu"], ["Gölge kurdu", "Gölge kurdu", "Kristal örümcek"], ["Gölge kurdu"]]

var oyun
var dalga := 0            # 0 kapalı
var noktalar: Array = []  # {p, k: 0–1, ok}
var dusman: Array = []
var ara := 0.0            # iki dalga arasındaki soluk
var zipkin := 0.0
var geri_t := 0.0         # iş sürerken düşenin yerine gelecek olana kalan süre
var t := 0.0
var sure := 0.0

func kur(o) -> void:
	oyun = o
	z_index = 12

func acik() -> bool:
	return dalga > 0

func basla() -> void:
	if oyun.enkaz == null: return
	var T: Dictionary = oyun.kuzen.tanis
	dalga = 3 if T.has("gemi_d2") else (2 if T.has("gemi_d1") else 1)
	sure = 0.0
	_dalga_kur()

func _uygun(p: Vector2, yaricap := 6.0) -> Vector2:
	for r in range(0, 130, 8):
		for k in (1 if r == 0 else 16):
			var q := p + Vector2.from_angle(k * TAU / 16.0) * r
			if not oyun.engel(q, yaricap): return q
	return p

func _dalga_kur() -> void:
	ara = 0.0; zipkin = 5.0; geri_t = GERI
	noktalar = []; dusman = []
	var E: Vector2 = oyun.enkaz.position
	for y in IS[dalga].yer: noktalar.append({p = _uygun(E + y), k = 0.0, ok = false})
	var a0 := randf() * TAU
	for i in GELEN[dalga - 1].size(): _getir(str(GELEN[dalga - 1][i]), a0 + i * 1.9)
	oyun.env.mesaj(str(IS[dalga].soz), true)
	if oyun.ses != null: oyun.ses.cal("growl", 1.0, 0.8 if dalga < 3 else 0.55)

## yedek: iş bitmeden düşenin yerine gelen; ne deneyim ne ganimet verir (önce öldürüp sonra rahatça tamir edilmesin)
func _getir(ad: String, aci: float, yedek := false) -> void:
	if not oyun.canlilar.has(ad): return
	var yer := Vector2.INF
	for g in 40:
		var q: Vector2 = oyun.oyuncu.position + Vector2.from_angle(aci + g * 0.45) * randf_range(140.0, 200.0)
		if not oyun.engel(q, 9.0) and not oyun.su_mu(oyun.tile_at(q)): yer = q; break
	if yer == Vector2.INF: yer = _uygun(oyun.oyuncu.position + Vector2(0, 90), 9.0)
	var c = oyun._canli_yeni(ad, yer, 900000 + dalga)
	c.set_meta("gemi", true)
	if yedek or dalga == 3: c.D = c.D.duplicate(true)
	if yedek: c.D.xp = 0; c.D.drops = []
	if dalga == 3:
		c.D.hp = float(c.D.hp) * 3.0; c.D.dmg = float(c.D.dmg) * 1.25
		c.hp = float(c.D.hp)
		c.scale = Vector2(1.35, 1.35)
	c.mad = true; c.st = "chase"
	dusman.append(c)

func _sag() -> int:
	var n := 0
	for c in dusman:
		if is_instance_valid(c) and not c.is_queued_for_deletion() and c.olu < 0.0: n += 1
	return n

func dur(soz := "") -> void:
	if dalga == 0: return
	dalga = 0
	for c in dusman:
		if is_instance_valid(c) and c.olu < 0.0: c.queue_free()
	dusman = []; noktalar = []
	queue_redraw()
	if soz != "": oyun.env.mesaj(soz, true)

## F bir noktanın yanındaysa başka işe gitmez
func f() -> bool:
	if dalga == 0: return false
	return noktalar.any(func(n): return not n.ok and n.p.distance_to(oyun.oyuncu.position) < 24.0) or oyun.oyuncu.position.distance_to(oyun.enkaz.position) < 40.0

func yazilar() -> Array:
	if dalga == 0: return []
	var k := noktalar.filter(func(n): return n.ok).size()
	var s := _sag()
	return ["[color=#ffd27a]Dalga %d/3 · %s %d/%d%s[/color]" % [dalga, IS[dalga].ad, k, noktalar.size(), " · %d düşman" % s if s > 0 else ""]]

func _process(dt: float) -> void:
	if oyun == null or dalga == 0: return
	t += dt
	queue_redraw()
	var P = oyun.oyuncu
	if P.bayildi:
		dur("Barbaros: Gemi duruyor, malzemen de. Toparlan, enkazın başında F ile sürdürürüz.")
		return
	if oyun.zaman.durdu() or oyun.sahne.acik: return
	if P.position.distance_to(oyun.enkaz.position) > UZAK:
		dur("Gemiden uzaklaştın. Dönünce enkazın başında F ile kaldığın yerden sürer.")
		return
	sure += dt
	var bas: bool = Input.is_action_pressed("topla") and not P.kilit and not oyun.pencere_acik()
	for n in noktalar:
		if n.ok or not bas or n.p.distance_to(P.position) > 24.0: continue
		if dalga == 3 and _sag() > 0:
			if fmod(t, 1.5) < dt: oyun.yazi(P.position + Vector2(0, -30), "Önce kurdu indir", Color("#ffb060"), 9)
			break
		n.k = minf(1.0, n.k + dt / float(IS[dalga].sn))
		if randf() < dt * 10.0: oyun.parca(n.p + Vector2(randf_range(-6, 6), -4), Vector2(randf_range(-12, 12), -18), 0.5, Color("#ffe29b") if dalga != 2 else Color("#8ad0f0"))
		if n.k >= 1.0:
			n.ok = true
			if oyun.ses != null: oyun.ses.cal("clank", 0.8, 1.1)
			oyun.yazi(n.p + Vector2(0, -20), "%s tamam" % IS[dalga].ad, Color("#ffe7a0"), 9)
		break
	var bitti := noktalar.all(func(n): return n.ok)
	if dalga < 3 and not bitti and _sag() < GELEN[dalga - 1].size():
		geri_t -= dt
		if geri_t <= 0.0:
			geri_t = GERI
			_getir("Gölge kurdu", randf() * TAU, true)
	if dalga == 2 and bitti and _sag() > 0:      # elleri boşalan Barbaros zıpkın atar
		zipkin -= dt
		if zipkin <= 0.0:
			zipkin = 5.0
			for c in dusman:
				if not is_instance_valid(c) or c.olu >= 0.0: continue
				var b: Vector2 = oyun.enkaz.position + Vector2(0, -20)
				var y: Vector2 = (c.position - b).normalized()
				oyun.vurus.cizgi(b, y, b.distance_to(c.position), 3.0, 0.2, Color("#ffe7a0"))
				c.vuruldu(maxi(1, int(float(c.D.hp) * 0.06)), y)
				break
	if bitti and _sag() == 0:
		ara += dt
		if ara >= 2.5:
			if dalga < 3:
				oyun.kuzen.tanis["gemi_d%d" % dalga] = true
				dalga += 1
				_dalga_kur()
			else:
				dalga = 0; noktalar = []; dusman = []
				queue_redraw()
				oyun.kuzen.gemi_bitti()

func _draw() -> void:
	if dalga == 0: return
	for n in noktalar:
		if n.ok: continue
		var p: Vector2 = n.p
		draw_arc(p, 11.0 + sin(t * 4.0), 0, TAU, 24, Color(1, 0.85, 0.25, 0.75), 1.5)
		var u := p + Vector2(0, -26.0 + 2.0 * sin(t * 6.0))
		draw_colored_polygon(PackedVector2Array([u + Vector2(0, 7), u + Vector2(-5, -3), u + Vector2(5, -3)]), Color("#ffd23a"))
		if n.k > 0.0:
			draw_rect(Rect2(p + Vector2(-14, -40), Vector2(28, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(p + Vector2(-13, -39), Vector2(26.0 * n.k, 2)), Color("#ffd040"))
