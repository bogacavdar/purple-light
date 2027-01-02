## Yaşlı Kök, Çamur Ana, Dağ Devi, Kor Kral ve Işık Yutan'ın dövüşü (belge Mağaralar › Boss'lar nasıl savaşır, 1 Ocak 2027, Boğaç).
## canli.gd'ye takılır (c.sef): hamle sürerken canlıyı bu betik yönetir, hamleler arasında canlı her zamanki gibi yaklaşıp ısırır.
## Her hamlenin vuracağı yer önceden yerde çizilir: sarı savuşturulur, kırmızıdan kaçılır.
extends Node2D

const HAMLE := {
	"Yaşlı Kök": ["kokler", "kol", "simit"],
	"Çamur Ana": ["zipla", "tukuruk", "dil"],
	"Dağ Devi": ["yariklar", "kayalar", "yumruk"],
	"Kor Kral": ["supur", "sutun", "hucum"],
	"Işık Yutan": ["isinlan", "kirik", "yut"]}
const UZAK := ["kokler", "zipla", "tukuruk", "yariklar", "kayalar", "hucum", "isinlan", "kirik", "sutun"]   # 90 pikselden uzaktakine
const ARA := 3.0          # hamleler arası (sn); canı yarıya inince ARA2
const ARA2 := 2.2
const HIZ2 := 0.85        # 2. evrede uyarılar bu kadar kısalır

var oyun
var c
var kat: Node2D           # yerdeki işaretler: karanlıktan etkilenmez
var kaya: Texture2D
var hamle_ad := ""
var faz := ""             # canlının baktığı ad: boş değilse hamle sürüyor
var t := 0.0
var adim := 0
var ara := 1.6
var evre := 1
var son_ad := ""
var bolge: Array = []     # {s, p, r, t, top, dm, renk, ...}: birazdan vurulacak yerler
var im := []              # başının üstündeki işaret: [süre, renk]
var im_t := 0.0
var yon := Vector2.RIGHT
var p0 := Vector2.ZERO
var p1 := Vector2.ZERO
var vurdu := false
var yuk := 0.0
var ucar := false
var gerili := false       # hazırlık karesi
var dusuk := false
var yanki := false

func kur(o, canli) -> void:
	oyun = o; c = canli
	top_level = true
	c.sef = self
	c.add_child(self)
	var l := CanvasLayer.new()
	l.layer = 0
	l.follow_viewport_enabled = true
	add_child(l)
	kat = Node2D.new()
	l.add_child(kat)
	kat.draw.connect(_ciz)
	kaya = load("res://art/dugumler/dugum_tas.png") if ResourceLoader.exists("res://art/dugumler/dugum_tas.png") else null

# ------------------------------------------------------------------ canlının sorduğu şeyler
func havada() -> bool: return ucar
func gizli() -> bool: return false
func vurulur() -> bool: return true

func isaret() -> Array:
	if im.is_empty() or im_t >= float(im[0]): return []
	return [clampf(im_t / float(im[0]), 0.0, 1.0), str(im[1]), im_t]

func isaret_yer() -> Vector2:
	return c.position + Vector2(0, (-float(c.D.top) - 7.0) * c.scale.y)

func golge_ciz() -> void:
	var pp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0 + c.position.x)
	for r in [16.0, 11.0, 6.0]:
		c.draw_circle(Vector2(0, -8), r, Color(0.7, 0.29, 1.0, (0.1 + 0.06 * pp) * (1.0 - r / 20.0)))
	var sh := float(c.D.shadow)
	c.draw_set_transform(Vector2(0, 1.5), 0, Vector2(sh * 0.5, maxf(1.5, sh * 0.12)))
	c.draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2.ZERO)

func poz() -> void:
	c.spr.position.y -= yuk / c.scale.y
	if gerili and not im.is_empty(): c.spr.position.x += randf_range(-0.5, 0.5) * clampf(im_t / float(im[0]), 0.0, 1.0)

func vuruldu() -> void:
	if c.olu >= 0.0:
		_birak()
		bolge = []
		kat.queue_redraw()
	elif evre == 1 and c.hp <= float(c.D.hp) * 0.5:
		evre = 2
		ara = minf(ara, 0.5)
		oyun.vurus.toz(c.position, 40.0)
		for i in 26: oyun.parca(c.govde(), Vector2.from_angle(i * TAU / 26.0) * 100.0, 0.6, Color("#b44aff") if i % 2 else _renk())
		if oyun.ses != null: oyun.ses.cal("growl", 1.0, 0.5)

func savusturuldu() -> void:
	_birak()
	bolge = []

func _birak() -> void:
	hamle_ad = ""; faz = ""; im = []; yuk = 0.0; ucar = false; gerili = false
	c.modulate.a = 1.0
	ara = ARA if evre == 1 else ARA2

# ------------------------------------------------------------------ akış
## true: bu karede canlıyı ben yönettim
func isle(dt: float) -> bool:
	if oyun.sahne.acik: return false
	if c.donuk > 0.0 or c.sersem > 0.0:
		if hamle_ad != "": savusturuldu()
		return false
	c.imza = {}
	var P = oyun.oyuncu
	var v: Vector2 = P.position - c.position
	var d := maxf(1.0, v.length())
	if hamle_ad == "": return _bekle(dt, P, d)
	if P.bayildi:
		savusturuldu()
		return false
	c.flash -= dt
	c.wind = 0.0; c.lunge = {}
	var once := t
	t += dt; im_t += dt
	call("_" + hamle_ad, dt, P, v, d, once)
	c._gorun(false)
	return true

func _bekle(dt: float, P, d: float) -> bool:
	if P.bayildi or P.kilit or oyun.sakin() or (oyun.gizli != null and oyun.gizli.gorunmez()): return false
	c.mad = true
	if c.wind > 0.0 or not c.lunge.is_empty(): return false
	ara -= dt
	if ara > 0.0 or d > 300.0 or oyun.magara.duvar_arada(c.position, P.position): return false
	var L: Array = HAMLE[c.tur].filter(func(h): return h != son_ad and (d < 90.0 or UZAK.has(h)))
	if L.is_empty(): return false
	hamle_ad = L[randi() % L.size()]
	son_ad = hamle_ad
	faz = hamle_ad
	t = 0.0; adim = 0; vurdu = false
	yon = (P.position - c.position).normalized()
	c.face = 1 if yon.x > 0.0 else -1
	if oyun.ses != null: oyun.ses.canli(c, "atk")
	return true

func _h() -> float:
	return 1.0 if evre == 1 else HIZ2

func _isaret(sn: float, renk: String) -> void:
	im = [sn, renk]; im_t = 0.0
	gerili = true

func _vurus_kare() -> void:
	gerili = false
	c.vur_t = 0.22

func _bak(v: Vector2) -> void:
	if absf(v.x) > 3.0: c.face = 1 if v.x > 0.0 else -1

func _renk() -> Color:
	match str(c.tur):
		"Yaşlı Kök": return Color("#9a6a3a")
		"Çamur Ana": return Color("#9ab04a")
		"Dağ Devi": return Color("#b8c4cc")
		"Kor Kral": return Color("#ff8a2a")
	return Color("#c080ff")

# ------------------------------------------------------------------ yerdeki yerler
func _yer(s: String, p: Vector2, r: float, sn: float, dm: float, renk: String, ek := {}) -> void:
	var b := {s = s, p = p, r = r, t = 0.0, top = sn, dm = dm, renk = renk}
	b.merge(ek, true)
	bolge.append(b)

func _icinde(b: Dictionary, q: Vector2) -> bool:
	var v: Vector2 = q - b.p
	match str(b.s):
		"daire": return v.length() <= float(b.r) + 2.0
		"simit": return v.length() <= float(b.r) and v.length() >= float(b.r0)
		"koni": return v.length() <= float(b.r) and absf((b.y as Vector2).angle_to(v)) <= float(b.ac)
		"cizgi":
			var tt := v.dot(b.y)
			return tt > -4.0 and tt <= float(b.r) and absf(v.cross(b.y)) <= float(b.en)
	return false

func _process(dt: float) -> void:
	if oyun == null or oyun.ev.acik or oyun.sahne.acik: return
	if bolge.is_empty(): return
	for i in range(bolge.size() - 1, -1, -1):
		var b: Dictionary = bolge[i]
		b.t += dt
		if b.t < b.top: continue
		bolge.remove_at(i)
		_patla(b)
		if float(b.dm) <= 0.0 or not _icinde(b, oyun.oyuncu.position): continue
		var P = oyun.oyuncu
		var h0: float = P.hp
		# yakından vurduysa savuşturulunca sersemler; uzağa vurduğunda yalnız darbe boşa gider
		P.isirildi(int(round(float(c.D.dmg) * float(b.dm))), b.p, c if b.get("yakin", false) else null, str(b.renk))
		if P.hp >= h0 or P.hp <= 0.0: continue
		if c.D.get("fx", null) != null: P.etki_ekle(str(c.D.fx[0]), float(c.D.fx[1]), float(c.D.fx[2]))
		if b.has("cek"): P._kay((c.position - P.position).limit_length(float(b.cek)))
	kat.queue_redraw()

func _patla(b: Dictionary) -> void:
	var V = oyun.vurus
	var r := _renk()
	match str(b.get("iz", "")):
		"diken":
			V.diken(b.p, r)
			for k in 5: oyun.parca(b.p + Vector2(randf_range(-8, 8), 0), Vector2(randf_range(-25, 25), -40), 0.4, r)
		"simit":
			for k in 14:
				var y := Vector2.from_angle(k * TAU / 14.0)
				V.diken(b.p + y * (float(b.r0) + float(b.r)) * 0.5, r)
		"kaya":
			V.toz(b.p, float(b.r))
			for k in 8: oyun.efekt.kirik(b.p, Vector2(randf_range(-60, 60), -30 - randf() * 40), 0.6, Color("#8d9196") if k % 2 else Color("#5a5e66"), 2, b.p.y + randf_range(-2, 4))
			if oyun.ses != null: oyun.ses.cal("crash", 0.35, 1.2)
		"yay":
			V.yay(b.p + Vector2(0, -8), (b.y as Vector2).angle() - float(b.ac) * float(b.tf), (b.y as Vector2).angle() + float(b.ac) * float(b.tf), float(b.r), 20.0, 0.18, r.lightened(0.2))
			for k in 16:
				var a: float = (b.y as Vector2).angle() + lerpf(-float(b.ac), float(b.ac), k / 15.0)
				oyun.parca(b.p + Vector2.from_angle(a) * float(b.r) * randf_range(0.5, 1.0), Vector2.from_angle(a) * 40.0 + Vector2(0, -14), 0.4, r)
			_vurus_kare()
		"dil":
			V.cizgi(b.p + Vector2(0, -12), b.y, float(b.r), 9.0, 0.2, Color("#ff7a9a"))
			_vurus_kare()
		"cak":
			V.toz(b.p, float(b.r)); V.toz(b.p, float(b.r) * 0.6)
			for k in 20:
				var y := Vector2.from_angle(k * TAU / 20.0)
				oyun.parca(b.p + y * 10.0, y * float(b.r) * 2.2, 0.4, r if k % 3 else Color.WHITE)
			if oyun.ses != null: oyun.ses.cal("crash", 0.5, 0.9)
			_vurus_kare()

func _ciz() -> void:
	for b in bolge:
		var k := clampf(float(b.t) / float(b.top), 0.0, 1.0)
		var col: Color = c.RENK[str(b.renk)]
		var ic := Color(col.r, col.g, col.b, 0.17)
		var dis := Color(col.r, col.g, col.b, 0.5 + 0.45 * k)
		match str(b.s):
			"daire":
				if not oyun.magara.zemin(b.p): continue
				kat.draw_circle(b.p, float(b.r) * k, ic)
				kat.draw_arc(b.p, float(b.r), 0, TAU, 30, dis, 1.5)
				if b.get("iz", "") == "kaya":
					# kaya düşerken gölgesi koyulaşır, kendisi tavandan iner
					kat.draw_circle(b.p, float(b.r) * 0.6 * k, Color(0, 0, 0, 0.35 * k))
					if kaya != null and k > 0.45:
						var n := (k - 0.45) / 0.55
						var s := Vector2(26, 26 * kaya.get_height() / float(kaya.get_width()))
						kat.draw_texture_rect(kaya, Rect2(b.p - Vector2(s.x * 0.5, s.y * 0.8 + 150.0 * (1.0 - n * n)), s), false, Color(1, 1, 1, minf(1.0, n * 3.0)))
			"simit":
				var or_ := (float(b.r) + float(b.r0)) * 0.5
				kat.draw_arc(b.p, or_, 0, TAU, 48, ic, float(b.r) - float(b.r0))
				kat.draw_arc(b.p, float(b.r0), 0, TAU, 40, dis, 1.5)
				kat.draw_arc(b.p, float(b.r), 0, TAU, 48, dis, 1.5)
			"koni", "cizgi":
				var N := PackedVector2Array()
				if b.s == "koni":
					N.append(b.p)
					for i in 15: N.append(b.p + Vector2.from_angle((b.y as Vector2).angle() + lerpf(-float(b.ac), float(b.ac), i / 14.0)) * float(b.r))
				else:
					var o: Vector2 = (b.y as Vector2).orthogonal() * float(b.en)
					var u: Vector2 = b.p + b.y * float(b.r)
					N = PackedVector2Array([b.p + o, u + o, u - o, b.p - o])
				kat.draw_colored_polygon(N, Color(col.r, col.g, col.b, 0.08 + 0.16 * k))
				N.append(N[0])
				kat.draw_polyline(N, dis, 1.5)

# ------------------------------------------------------------------ Yaşlı Kök
## kökler: ayağının altından art arda dört kez (2. evrede altı) fışkırır; yürümeye devam et
func _kokler(_dt, P, v, _d, once) -> void:
	var n := 4 if evre == 1 else 6
	if once == 0.0: _isaret(0.45, "y")
	_bak(v)
	if adim < n and t >= 0.1 + adim * 0.42:
		adim += 1
		_yer("daire", P.position, 19.0, 0.7 * _h(), 1.0, "y", {iz = "diken"})
	if t >= 0.1 + n * 0.42 + 0.5: _birak()

## dal kolu: önündeki geniş koniye savrulur
func _kol(_dt, _P, v, d, once) -> void: _koni(v, d, once, 64.0, 1.15, 0.7, 1.2, 1)

func _koni(v: Vector2, d: float, once: float, uz: float, ac: float, sn: float, dm: float, kac: int) -> void:
	sn *= _h()
	var ara2 := sn + 0.16
	if once == 0.0 or (adim < kac and t >= adim * ara2):
		adim += 1
		yon = v / d
		_bak(v)
		_isaret(sn, "y")
		_yer("koni", c.position, float(c.D.r) + uz, sn, dm, "y", {iz = "yay", y = yon, ac = ac, tf = 1.0 if adim % 2 else -1.0, yakin = true})
	if t >= kac * ara2 + 0.35: _birak()

## kök halkası: dibinde de uzakta da güvendesin, arası tehlikeli; 2. evrede ardından dibi vurur
func _simit(_dt, _P, v, _d, once) -> void:
	var sn := 0.9 * _h()
	var r := float(c.D.r)
	if once == 0.0:
		_isaret(sn, "r")
		_yer("simit", c.position, r + 74.0, sn, 1.2, "r", {iz = "simit", r0 = r + 24.0})
	_bak(v)
	if evre == 2 and adim == 0 and t >= sn:
		adim = 1
		_isaret(0.7, "r")
		_yer("daire", c.position, r + 26.0, 0.7, 1.2, "r", {iz = "cak", yakin = true})
	if t >= sn + (0.3 if evre == 1 else 1.05): _birak()

# ------------------------------------------------------------------ Çamur Ana
## üstüne zıplar; indiği yerden çamur saçılır
func _zipla(_dt, P, v, d, once) -> void:
	var h := 0.55 * _h()
	if once == 0.0: _isaret(h, "r")
	if adim == 0:
		_bak(v)
		if t >= h:
			adim = 1; t = 0.0; ucar = true; gerili = false
			p0 = c.position
			p1 = P.position if d < 170.0 else c.position + v / d * 170.0
			_yer("daire", p1, 34.0, 0.62, 1.3, "r", {iz = "cak"})
	elif adim == 1:
		var k := clampf(t / 0.62, 0.0, 1.0)
		var q := p0.lerp(p1, k)
		if not oyun.engel(q, 5.0, true): c.position = q
		yuk = sin(k * PI) * 74.0
		c.vur_t = 0.1
		if k >= 1.0:
			adim = 2; t = 0.0; ucar = false; yuk = 0.0
			oyun.atis.halka(c, 8 if evre == 1 else 12, randf(), 0.6)
	elif t >= 0.55: _birak()

## balçık tükürür: beşli yelpaze, iki kez (2. evrede üç)
func _tukuruk(_dt, P, v, _d, once) -> void:
	var h := 0.6 * _h()
	var n := 2 if evre == 1 else 3
	if once == 0.0: _isaret(h, "n")
	_bak(v)
	if adim < n and t >= h + adim * 0.45:
		_vurus_kare()
		oyun.atis.yelpaze(c, P.position + Vector2(0, -6), 5 if adim % 2 == 0 else 4, 0.26, 0.7)
		adim += 1
	if t >= h + n * 0.45 + 0.2: _birak()

## dil: uzun ve dar; değerse seni kendine çeker
func _dil(_dt, _P, v, d, once) -> void:
	var sn := 0.6 * _h()
	if once == 0.0:
		yon = v / d
		_isaret(sn, "y")
		_bak(v)
		_yer("cizgi", c.position, 128.0, sn, 1.0, "y", {iz = "dil", y = yon, en = 9.0, cek = 46.0, yakin = true})
	if t >= sn + 0.35: _birak()

# ------------------------------------------------------------------ Dağ Devi
## yeri yarar: üç kola ayrılan taş dikenler; kolların arasına gir
func _yariklar(_dt, _P, v, d, once) -> void:
	var sn := 0.7 * _h()
	if once == 0.0:
		_isaret(sn, "r")
		_bak(v)
		for a in ([-0.5, 0.0, 0.5] if evre == 1 else [-0.9, -0.45, 0.0, 0.45, 0.9]):
			var y: Vector2 = (v / d).rotated(a)
			for k in 7: _yer("daire", c.position + y * (float(c.D.r) + 12.0 + k * 21.0), 11.0, sn + k * 0.07, 1.2, "r", {iz = "diken"})
	if adim == 0 and t >= sn:
		adim = 1
		_vurus_kare()
		if oyun.ses != null: oyun.ses.cal("crash", 0.55, 0.8)
	if t >= sn + 0.85: _birak()

## tavandan kaya yağar: biri hep senin üstüne
func _kayalar(_dt, P, v, _d, once) -> void:
	var n := 7 if evre == 1 else 11
	if once == 0.0: _isaret(0.6, "y")
	_bak(v)
	if adim < n and t >= 0.25 + adim * 0.16:
		var q: Vector2 = P.position
		if adim % 3 != 0: q += Vector2.from_angle(randf() * TAU) * randf_range(26.0, 76.0)
		_yer("daire", q, 16.0, 0.85 * _h(), 1.0, "y", {iz = "kaya"})
		adim += 1
	if t >= 0.25 + n * 0.16 + 0.55: _birak()

## iki yumruk: önce sarı, sonra kırmızı
func _yumruk(_dt, _P, v, d, once) -> void:
	var s1 := 0.65 * _h()
	var s2 := 0.55
	if once == 0.0 or (adim == 1 and t >= s1 + 0.12):
		adim += 1
		var ilk := adim == 1
		yon = v / d
		_bak(v)
		_isaret(s1 if ilk else s2, "y" if ilk else "r")
		_yer("daire", c.position + yon * minf(d, 34.0), 38.0, s1 if ilk else s2, 1.0 if ilk else 1.3, "y" if ilk else "r", {iz = "cak", yakin = true})
	if t >= s1 + 0.12 + s2 + 0.35: _birak()

# ------------------------------------------------------------------ Kor Kral
## asasıyla önünü alevle süpürür; 2. evrede geri de savurur
func _supur(_dt, _P, v, d, once) -> void: _koni(v, d, once, 62.0, 1.25, 0.65, 1.1, evre)

## kor sütunları: önce artı, sonra çarpı
func _sutun(_dt, _P, v, _d, once) -> void:
	var sn := 0.8 * _h()
	_bak(v)
	if once == 0.0 or (adim == 1 and t >= sn * 0.8):
		_isaret(sn, "r")
		for i in 4:
			var y := Vector2.from_angle(i * PI / 2.0 + (PI / 4.0 if adim == 1 else 0.0))
			for k in 6: _yer("daire", c.position + y * (float(c.D.r) + 12.0 + k * 23.0), 12.0, sn + k * 0.05, 1.2, "r", {iz = "diken"})
		adim += 1
	if t >= sn * 1.8 + 0.6: _birak()

## hücum: çizdiği yoldan alev alıp geçer
func _hucum(dt, P, v, d, once) -> void:
	var sn := 0.7 * _h()
	if once == 0.0:
		yon = v / d
		_bak(v)
		_isaret(sn, "y")
		_yer("cizgi", c.position, 180.0, sn, 0.0, "y", {y = yon, en = 17.0})
	if t < sn: return
	if adim == 0:
		adim = 1; ucar = true
		if oyun.ses != null: oyun.ses.cal("swing", 0.8, 0.5)
	if adim == 1:
		c._git(yon * 430.0, dt)
		c.vur_t = 0.1; gerili = false
		for i in 2: oyun.parca(c.position + Vector2(randf_range(-12, 12), randf_range(-20, 0)), Vector2(0, -24), 0.5, _renk())
		if not vurdu and P.position.distance_to(c.position) < float(c.D.r) + 9.0:
			vurdu = true
			P.isirildi(int(round(float(c.D.dmg) * 1.3)), c.position, c, "y")
			if hamle_ad == "": return      # savuşturuldu
		if t >= sn + 0.42: adim = 2; ucar = false
	elif t >= sn + 0.9: _birak()

# ------------------------------------------------------------------ Işık Yutan
## ışığa karışır, arkanda belirir
func _isinlan(_dt, P, v, _d, once) -> void:
	var r := float(c.D.r)
	if once == 0.0: gerili = true
	if adim == 0:
		c.modulate.a = clampf(1.0 - t / 0.4, 0.0, 1.0)
		if randf() < 0.6: oyun.parca(c.govde() + Vector2(randf_range(-20, 20), randf_range(-14, 14)), Vector2(0, -20), 0.5, _renk())
		if t < 0.4: return
		var b: Vector2 = -P.bakis.normalized()
		for a in [0.0, 0.7, -0.7, 1.4, -1.4, PI]:
			var q: Vector2 = P.position + b.rotated(a) * (r + 26.0)
			if oyun.engel(q, 8.0, true) or oyun.magara.duvar_arada(P.position, q): continue
			c.position = q
			break
		adim = 1; t = 0.0
		_bak(P.position - c.position)
		var sn := 0.7 * _h()
		_isaret(sn, "y")
		_yer("daire", c.position, r + 36.0, sn, 1.2, "y", {iz = "cak", yakin = true})
		for k in 18: oyun.parca(c.govde(), Vector2.from_angle(k * TAU / 18.0) * 70.0, 0.5, _renk())
		return
	c.modulate.a = clampf(t / 0.2, 0.0, 1.0)
	if t < 0.5: _bak(v)
	if t >= 0.7 * _h() + 0.35:
		if evre == 2 and adim == 1 and randf() < 0.5: adim = 0; t = 0.0
		else: _birak()

## ayna kırıkları: dört yana halka halka; aralarından geç
func _kirik(_dt, _P, v, _d, once) -> void:
	var h := 0.7 * _h()
	var n := 2 if evre == 1 else 3
	if once == 0.0: _isaret(h, "n")
	_bak(v)
	if adim < n and t >= h + adim * 0.5:
		_vurus_kare()
		oyun.atis.halka(c, 11, adim * PI / 11.0, 0.8)
		adim += 1
	if t >= h + n * 0.5 + 0.2: _birak()

## yutma: seni kendine çeker, sonra ağzını kapar; yürüyerek çık
func _yut(dt, P, v, d, once) -> void:
	var sn := 1.35 * _h()
	var R := float(c.D.r) + 48.0
	if once == 0.0:
		_isaret(sn, "r")
		_yer("daire", c.position, R, sn, 1.4, "r", {iz = "cak", yakin = true})
	_bak(v)
	if t < sn:
		if P.atilma <= 0.0 and d > float(c.D.r) + 12.0 and d < 190.0: P._kay(-v / d * 30.0 * dt)
		for i in 2:
			var y := Vector2.from_angle(randf() * TAU)
			oyun.parca(c.govde() + y * 90.0, -y * 170.0, 0.45, _renk() if randf() < 0.6 else Color.WHITE)
	elif t >= sn + 0.4: _birak()
