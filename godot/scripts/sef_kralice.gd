## Yankı Kraliçesi'nin dövüşü (belge Mağaralar › Yankı Kraliçesi nasıl savaşır, 27 Aralık 2026, Boğaç).
## canli.gd'ye takılır (c.sef): hamle sürerken canlıyı bu betik yönetir, hamleler arasında canlı her zamanki gibi yaklaşıp ısırır.
## Aynı betik yankıları da taşır (yanki = true, ana = gerçeğinin sefi).
extends Node2D

const NEFES := 0.8         # çığlıktan önce nefes (sn)
const HALKA_HIZ := 150.0   # ses halkası (px/sn)
const HALKA_SON := 200.0
const HALKA_KUCUK := 70.0  # dağılan yankının halkası
const IZLE := Vector2(1.1, 2.2)   # gölge en az ve en çok bu kadar izler (sn)
const IZLE_HIZ := 105.0
const KILIT := 0.5         # gölge durduktan sonra (sn)
const DUS := 0.14          # bunun sonunda, aşağı inişi
const CAP := 30.0          # dalışın değdiği yer (px)
const TAVAN := 190.0
const YANKI_SURE := 9.0
const YANKI_ARA := 1.5
const YANKI_UZAK := 66.0
const YANKI_ORTA := Vector2(0, 16)   # gövdeler oyuncuyu ortalasın, gölge altlarında görünsün
const SUZUL := 84.0        # hamleler arasında gövdesi bu uzaklıkta süzülür (gövde, yerdeki noktasının GOVDE kadar üstünde çizilir)
const GOVDE := Vector2(0, -40)
const SUZUL_HIZ := 96.0
const ISIR_ARA := 1.6

var oyun
var c                      # canlı
var yanki := false
var ana = null
var faz := "gel"           # gel, "", nefes, bagir, yuksel, izle, kilit, kalk, yanki
var t := 0.0
var ara := 1.0             # sonraki hamleye kalan
var uzakta := 0.0
var evre := 1
var sira := 0
var sonra := ""            # çığlıktan sonra gelen: "", "yanki", "dalis"
var nefes_t := NEFES
var yuk := TAVAN           # yerden yüksekliği (px)
var dusuk := false         # yerde yatıyor (sersemken)
var savdi := false
var bitti := false
var halkalar: Array = []   # {p, R, son, dm, ulas}
var uyeler: Array = []     # yankılar sürerken üçü: karışık sırada canlılar
var isiran := 0
var isir_t := 0.0
var aci := 0.0
var kat: Node2D            # halkalar ve gölge çemberi: karanlıktan etkilenmez

func kur(o, canli, y := false, a = null) -> void:
	oyun = o; c = canli; yanki = y; ana = a
	top_level = true
	c.sef = self
	c.add_child(self)
	if yanki:
		faz = "yanki"; yuk = 0.0
		return
	var l := CanvasLayer.new()
	l.layer = 0
	l.follow_viewport_enabled = true
	add_child(l)
	kat = Node2D.new()
	l.add_child(kat)
	kat.draw.connect(_ciz)

func havada() -> bool:
	return yuk > 0.0 or ["gel", "yuksel", "izle", "kilit"].has(faz)

func _faz(f: String) -> void:
	faz = f; t = 0.0

# ------------------------------------------------------------------ canlının sorduğu şeyler
## can çubuğu, kızgınlık işareti ve mor ışıltı: havadayken ve yankılar sürerken gizli (gerçeğini ele vermesin)
func gizli() -> bool:
	return yanki or faz == "yanki" or yuk > 20.0

## başının üstündeki işaret (canli.isaret biçiminde)
func isaret() -> Array:
	if faz == "nefes": return [clampf(t / nefes_t, 0.0, 1.0), "r", t]
	if faz == "kilit": return [clampf(t / KILIT, 0.0, 1.0), "y", t]
	return []

func isaret_yer() -> Vector2:
	return c.position + (Vector2(0, -26) if havada() else Vector2(0, (-float(c.D.top) - 7.0) * c.scale.y))

## yerdeki gölge: yalnız gerçeğinin vardır; yükseldikçe büyür
func golge_ciz() -> void:
	if not gizli():      # gövdesinin çevresinde mor ışıltı
		var pp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
		c.draw_texture_rect(oyun.mesale.isik.texture, Rect2(-46, -76, 92, 92), false, Color(0.7, 0.29, 1.0, 0.3 + 0.12 * pp))
	if yanki: return
	var k := clampf(yuk / TAVAN, 0.0, 1.0)
	var s: float = 1.0 + 0.35 * k
	if faz == "gel": s *= clampf(t / 1.0, 0.0, 1.0)
	for i in 3:
		c.draw_set_transform(Vector2(0, 1.5), 0.0, Vector2(16.0, 6.0) * s * (1.0 - i * 0.16))
		c.draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.42))
	c.draw_set_transform(Vector2.ZERO)

## çizimin duruşu: yükseklik, nefes alırken şişme (canli._poz'dan sonra)
func poz() -> void:
	c.spr.position.y -= yuk / c.scale.y
	c.spr.modulate.a = 1.0 - smoothstep(TAVAN * 0.55, TAVAN * 0.95, yuk)
	if faz == "nefes":
		var k := clampf(t / nefes_t, 0.0, 1.0)
		c.spr.scale *= Vector2(1.0 - 0.1 * k, 1.0 + 0.1 * k)
		c.spr.position.x += randf_range(-0.5, 0.5) * k
	elif faz == "bagir":
		var b := 1.0 - clampf(t / 0.35, 0.0, 1.0)
		c.spr.scale *= Vector2(1.0 + 0.22 * b, 1.0 - 0.08 * b)

# ------------------------------------------------------------------ canlının haber verdiği şeyler
## vurulmadan önce: vurulabilir mi (havadayken hayır; yankı vurulunca dağılır)
func vurulur() -> bool:
	if yanki:
		dagil(true)
		return false
	return not havada()

func vuruldu() -> void:
	if c.olu >= 0.0:
		_oldu()
	elif faz == "yanki":
		_bul()
	elif evre == 1 and c.hp <= float(c.D.hp) * 0.5:
		ara = minf(ara, 0.3)

func savusturuldu() -> void:
	if yanki: dagil(true)
	elif faz == "kilit": savdi = true
	elif faz == "yanki": _bul()

# ------------------------------------------------------------------ akış
## true: bu karede canlıyı ben yönettim
func isle(dt: float) -> bool:
	if yanki: return is_instance_valid(ana) and ana._dolan(c, dt)
	var P = oyun.oyuncu
	if havada():
		c.donuk = 0.0; c.sersem = 0.0; c.etkiler = {}
	elif c.donuk > 0.0 or c.sersem > 0.0:
		if faz != "yanki": _faz(""); sonra = ""
		return false
	dusuk = false
	t += dt
	c.imza = {}
	c.flash -= dt
	var d: float = c.position.distance_to(P.position)
	match faz:
		"": 
			c.flash += dt
			return _bekle(dt, P, d)
		"gel":
			# önce gölgesi, sonra kendisi
			var k := clampf((t - 1.0) / 0.9, 0.0, 1.0)
			yuk = TAVAN * (1.0 - k * k)
			if k >= 1.0:
				yuk = 0.0
				_toz(26, Color("#b44aff"))
				_bagirt(0.9)
				_faz("kalk")
		"kalk":
			if t >= 0.6: _faz("")
		"nefes":
			c.face = 1 if P.position.x > c.position.x else -1
			if randf() < dt * 45.0:
				var y := Vector2.from_angle(randf() * TAU)
				var m: Vector2 = c.govde()
				oyun.parca(m + y * 58.0, -y * 120.0, 0.45, Color("#cdb4ff") if randf() < 0.6 else Color.WHITE)
			if t >= nefes_t:
				_halka(c.position, HALKA_SON, 1.2)
				_bagirt(1.0)
				_faz("bagir")
				if sonra == "yanki": oyun.magara.fener_ayar(Color("#5a8cff"), 90.0, 0.12, 0.5)
		"bagir":
			if t >= 0.35:
				var s := sonra
				sonra = ""
				if s == "yanki": _bol()
				elif s == "dalis": _faz("yuksel")
				else: _faz("")
		"yuksel":
			var k := clampf(t / 0.35, 0.0, 1.0)
			yuk = maxf(0.01, TAVAN * k * k)
			if k >= 1.0: _faz("izle")
			elif t - dt <= 0.0 and oyun.ses != null: oyun.ses.cal("swing", 0.7, 0.6)
		"izle":
			var v: Vector2 = P.position - c.position
			c.position += v.limit_length(minf(IZLE_HIZ, 20.0 + v.length() * 6.0) * dt)
			if (t >= IZLE.x and v.length() < 12.0) or t >= IZLE.y:
				if oyun.engel(c.position, 5.0): c.position = P.position
				if oyun.ses != null: oyun.ses.canli(c, "atk")
				savdi = false
				_faz("kilit")
		"kilit":
			yuk = TAVAN * clampf((KILIT - t) / DUS, 0.0, 1.0)
			if t >= KILIT: _cak(P)
		"yanki": return _dolan(c, dt)
	c._gorun(true)
	return true

## hamleler arasında: canlı kendi gibi davranır; süre dolunca sıradaki hamle
func _bekle(dt: float, P, d: float) -> bool:
	if P.bayildi or P.kilit or oyun.sakin() or (oyun.gizli != null and oyun.gizli.gorunmez()): return false
	c.mad = true
	if c.wind > 0.0 or not c.lunge.is_empty(): return false
	ara -= dt
	isir_t -= dt
	if ara > 0.0 or d > 460.0: return _suzul(dt, P, d)
	var oran: float = c.hp / float(c.D.hp)
	ara = 2.8 if evre == 1 else 2.2
	sonra = ""
	if evre == 1 and oran <= 0.5:
		evre = 2; sira = 0; sonra = "yanki"
		_nefes(1.0)
	elif d > 140.0: _faz("yuksel")          # uzaklaşana gölgesiyle gider
	elif evre == 1:
		if sira % 2 == 0: _nefes(NEFES)
		else: _faz("yuksel")
		sira += 1
	elif oran <= 0.25:
		sonra = "dalis"
		_nefes(NEFES)
	else:
		if sira % 3 == 0: _faz("yuksel")
		else:
			if sira % 3 == 2: sonra = "yanki"
			_nefes(NEFES)
		sira += 1
	return true

## vuruşların çoğu boşa gitsin diye çevrende süzülür; yalnız ısırmak için yaklaşır (o zaman canlının kendi saldırısı işler)
var yan := 1.0
func _suzul(dt: float, P, d: float) -> bool:
	if d > 200.0: return false
	if isir_t <= 0.0:
		if d < float(c.D.reach): isir_t = ISIR_ARA + randf() * 0.6
		return false
	c.atk = maxf(c.atk, 0.1)
	var m: Vector2 = c.position + GOVDE - P.position
	var u := maxf(m.length(), 1.0)
	var v := m / u
	var g := v * clampf((SUZUL - u) / 14.0, -1.0, 1.0) + v.orthogonal() * yan * 0.75
	var p0: Vector2 = c.position
	c._git(g.limit_length(1.0) * SUZUL_HIZ, dt)
	if c.position.distance_to(p0) < SUZUL_HIZ * dt * 0.3: yan = -yan if randf() < 0.1 else yan
	c.face = 1 if P.position.x > c.position.x else -1
	c.flash -= dt; c.atk -= dt
	c._gorun(true)
	return true

func _nefes(s: float) -> void:
	nefes_t = s
	c.wind = 0.0; c.lunge = {}
	if oyun.ses != null: oyun.ses.cal("gasp", 0.8, 0.6)
	_faz("nefes")

## dalışın yere değdiği an
func _cak(P) -> void:
	yuk = 0.0
	faz = "kilit"
	var h0: float = P.hp
	if P.position.distance_to(c.position) <= CAP: P.isirildi(int(round(float(c.D.dmg) * 1.5)), c.position, c, "y")
	_toz(18, Color("#c8b898"))
	if oyun.ses != null: oyun.ses.cal("crash", 0.55, 1.2)
	_faz("")
	if savdi: c.sersem = 3.0
	elif P.hp < h0:
		_faz("kalk")
		return
	else: c.sersem = 1.5
	dusuk = true

func _toz(n: int, r: Color) -> void:
	for i in n:
		var a := i / float(n) * TAU
		oyun.parca(c.position + Vector2(cos(a) * 14.0, sin(a) * 6.0), Vector2(cos(a) * 75.0, sin(a) * 32.0 - 22.0), 0.55, r if i % 3 else Color.WHITE)

## çığlık ve mağaradan dönen yankısı
func _bagirt(v: float) -> void:
	var S = oyun.ses
	if S == null: return
	for i in 4:
		var g: float = v * [1.0, 0.4, 0.2, 0.09][i]
		if i == 0: S.dosya("canli/atk_yanki_kralicesi", g, 0.62)
		else: get_tree().create_timer(0.24 * i).timeout.connect(S.dosya.bind("canli/atk_yanki_kralicesi", g, 0.62 - 0.02 * i))
	S.dosya("canli/screech_697_hurt", v * 0.55, 0.6)

# ------------------------------------------------------------------ ses halkaları
const DILIM := 72

func _halka(p: Vector2, son: float, dm: float) -> void:
	# her yönde kayaya kadar: çizilen halka ile değen halka aynıdır
	var u := PackedFloat32Array()
	for i in DILIM:
		var y := Vector2.from_angle((i + 0.5) * TAU / DILIM)
		var r := 6.0
		while r < son and oyun.magara.zemin(p + y * r + Vector2(0, -4)): r += 4.0
		u.append(r)
	halkalar.append({p = p, R = 0.0, son = son, dm = dm, ulas = u})

func _process(dt: float) -> void:
	if yanki or oyun == null or oyun.ev.acik: return
	var P = oyun.oyuncu
	for i in range(halkalar.size() - 1, -1, -1):
		var H: Dictionary = halkalar[i]
		var d: float = P.position.distance_to(H.p)
		var once: float = H.R
		H.R += HALKA_HIZ * dt
		if d > once - 2.0 and d <= H.R and not H.has("gecti"):
			H.gecti = true
			if not oyun.magara.duvar_arada(H.p, P.position):
				P.isirildi(int(round(float(c.D.dmg) * float(H.dm))), H.p, c, "r")
		if H.R >= H.son: halkalar.remove_at(i)
	kat.queue_redraw()

func _ciz() -> void:
	for H in halkalar:
		var s: float = 1.0 - smoothstep(0.7, 1.0, H.R / H.son)
		for i in DILIM:
			if H.R > H.ulas[i]: continue
			var a := i * TAU / DILIM
			var b := a + TAU / DILIM
			kat.draw_arc(H.p, H.R, a, b, 3, Color(1.0, 0.36, 0.5, 0.95 * s), 3.0)
			kat.draw_arc(H.p, maxf(1.0, H.R - 5.0), a, b, 3, Color(0.8, 0.62, 1.0, 0.5 * s), 2.0)
			if H.R > 14.0: kat.draw_arc(H.p, H.R - 11.0, a, b, 3, Color(0.8, 0.62, 1.0, 0.22 * s), 2.0)
	if faz == "izle":
		kat.draw_arc(c.position, CAP, 0, TAU, 36, Color(0.8, 0.62, 1.0, 0.4), 1.5)
	elif faz == "kilit":
		var k := clampf(t / KILIT, 0.0, 1.0)
		kat.draw_circle(c.position, CAP * k, Color(1.0, 0.82, 0.16, 0.16))
		kat.draw_arc(c.position, CAP, 0, TAU, 36, Color(1.0, 0.82, 0.16, 0.95), 2.0)

# ------------------------------------------------------------------ 2. evre: yankılar
func _bol() -> void:
	uyeler = [c]
	for i in 2:
		var e = oyun.magara._canli(c.tur, c.position)
		e.D = c.D.duplicate()
		e.D.dmg = maxf(1.0, round(float(c.D.dmg) * 0.5))
		e.scale = c.scale
		e.mad = true; e.st = "chase"; e.face = c.face
		get_script().new().kur(oyun, e, true, self)
		uyeler.append(e)
	uyeler.shuffle()
	c.etkiler = {}
	isiran = randi() % 3; isir_t = YANKI_ARA
	# üçünün de yere bastığı bir açı seç
	var P: Vector2 = oyun.oyuncu.position
	var en := -1
	for i in 12:
		var n := 0
		for k in 3:
			if not oyun.engel(P + YANKI_ORTA + Vector2.from_angle(i * TAU / 36.0 + k * TAU / 3.0) * YANKI_UZAK, 6.0): n += 1
		if n > en:
			en = n; aci = i * TAU / 36.0
	_faz("yanki")
	for i in 20: oyun.parca(c.govde(), Vector2.from_angle(i * TAU / 20.0) * 90.0, 0.5, Color("#b44aff") if i % 2 else Color("#e0d0ff"))

## üçü de oyuncunun çevresinde döner, sırayla ısırır; x bu karede işlenen üye
func _dolan(x, dt: float) -> bool:
	if faz != "yanki": return true
	var P = oyun.oyuncu
	if x == c:
		aci += dt * 0.35
		isir_t -= dt
		if t >= YANKI_SURE:
			_yanki_bitir()
			_faz("yuksel")
			return true
		if isir_t <= 0.0 and not P.bayildi and not P.kilit:
			isir_t = YANKI_ARA
			for i in 3:
				isiran = (isiran + 1) % 3
				var m = uyeler[isiran]
				if is_instance_valid(m) and m.olu < 0.0:
					m.wind_s = m.UYARI_IRI; m.wind = m.wind_s
					m.hedef = P.position
					m.renk = "y" if randf() < 0.5 else "n"
					break
	x.atk = 1.0; x.mad = true
	if x.wind > 0.0 or not x.lunge.is_empty(): return false
	var y := Vector2.from_angle(aci + uyeler.find(x) * TAU / 3.0)
	var r := YANKI_UZAK
	var o0: Vector2 = P.position + YANKI_ORTA
	while r > 30.0 and oyun.engel(o0 + y * r, 6.0): r -= 8.0
	var v: Vector2 = o0 + y * r - x.position
	x.flash -= dt if x != c else 0.0
	x._git(v.limit_length(1.0) * minf(150.0, v.length() * 4.0), dt)
	x.face = 1 if P.position.x > x.position.x else -1
	x._gorun(true)
	return true

## bir yankı dağılır; vurulduysa yerinde küçük bir halka bırakır
func dagil(halka: bool) -> void:
	if bitti: return
	bitti = true
	for i in 16: oyun.parca(c.govde(), Vector2.from_angle(i * TAU / 16.0) * randf_range(30.0, 80.0), 0.6, Color("#b44aff") if i % 2 else Color("#e0d0ff"))
	if halka and is_instance_valid(ana):
		ana._halka(c.position, HALKA_KUCUK, 0.5)
		if oyun.ses != null: oyun.ses.dosya("canli/screech_1045_hurt", 0.5, 0.8)
	c.olu = 9.0; c.hp = 0.0
	c.visible = false
	c.queue_free()

func _yanki_bitir() -> void:
	for e in uyeler:
		if is_instance_valid(e) and e != c and e.sef != null: e.sef.dagil(false)
	uyeler = []
	c.wind = 0.0; c.lunge = {}
	oyun.magara.fener_ayar(oyun.magara.FENER_MAVI, 250.0, 1.3, 0.6)

## gerçeği bulundu
func _bul() -> void:
	_yanki_bitir()
	c.sersem = maxf(c.sersem, 1.2)
	ara = 1.2
	_faz("")
	if oyun.ses != null: oyun.ses.cal("found", 0.7)

func _oldu() -> void:
	if bitti: return
	bitti = true
	if not uyeler.is_empty(): _yanki_bitir()
	halkalar = []
	faz = ""; yuk = 0.0; dusuk = false
	oyun.magara.kralice_oldu(c)
