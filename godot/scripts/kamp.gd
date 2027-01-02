extends Node
## Kamp ateşi ve ateşte pişirme (web 2 · campfire, v363fire; belge Sistemler › Işık kaynakları › Kamp ateşi; Yemek › Ateşte pişirme).
## Kamp ateşi alet kemerine girer; elindeyken vur (ya da V) önüne kurar: 330 sn yanar, 2 Dal +95 sn, 1 odun +190, 1 Kav +285, en çok 720;
## yağmurda 1,6 kat hızlı söner, sönünce 120 sn kül kalır. Yanında gece güvendesin (100 px), 64 px içinde can hızlı dolar (1,4/sn, tokken).
## Her ateşte (kamp ateşi ve kişilerin ateşleri) F: pişirme menüsü: çiğ et/balık közleme ve kazanda öğrenilmiş ateş yemekleri (128);
## Ateş ve Duman ateşten gelir; her yemek ~3 sn pişer, sıra ateşte sürer, pişen çantaya gelir; kamp ateşinde her yemek 4 sn yakıt yer.

const COOK := 3.0
var tutsu := 0.0           # Duman tütsüsü: saldırgan canavarlar 2 dk 120 px'ten fazla yaklaşamaz
var oyun
var A: Dictionary          # data/ates_pisir.json
var FIRE_R := {}
var camps: Array = []      # {p, t, ash, cq, ct, isik}
var kisi_ates: Array = []  # kişilerin ateşleri: {p, cq, ct}
var ciz: Node2D
var FO = null              # menüsü açık ateş
var C := {}
var pisen: HBoxContainer
var pen: PanelContainer
var ust: Label
var cubuk: ProgressBar
var liste: VBoxContainer
var odun_d: Button

func kur(o) -> void:
	oyun = o
	A = o._json("res://data/ates_pisir.json")
	for r in A.fire_r: FIRE_R[str(r)] = true
	var Z = o.zaman
	kisi_ates.append({p = Vector2(float(Z.A.kamp.x) + 16.0, float(Z.A.kamp.y) + 2.0), cq = [], ct = 0.0, kisi = true})
	for f in Z.A.ates:
		if float(f.x) < -9000.0: continue
		kisi_ates.append({p = Vector2(f.x, f.y), cq = [], ct = 0.0, kisi = true})
	ciz = Node2D.new()
	ciz.z_index = 1
	ciz.draw.connect(_ciz)
	oyun.add_child(ciz)
	_pencere()

func ates_mi(r: String) -> bool:
	return FIRE_R.has(r)

# ------------------------------------------------------------------ kamp ateşi
func _yer():
	var P = oyun.oyuncu
	var f: Vector2 = P.bakis
	for q in [P.position + Vector2(f.x * 16.0, f.y * 12.0 + (0.0 if f.y != 0.0 else 5.0)), P.position + Vector2(0, 14), P.position + Vector2(16, 4), P.position + Vector2(-16, 4), P.position + Vector2(0, -12)]:
		if oyun.engel(q) or oyun.tile_at(q) >= 3: continue
		var bos := true
		for c in camps:
			if c.p.distance_to(q) < 22.0: bos = false
		for F in kisi_ates:
			if F.p.distance_to(q) < 22.0: bos = false
		if bos: return Vector2(roundf(q.x), roundf(q.y))
	return null

func yak() -> bool:
	var env = oyun.env
	if env.adet("Kamp ateşi") <= 0:
		env.mesaj("Kamp ateşin yok: malzemeleri topla, Tab ile yap." if oyun.istasyon.ey.bilinen.has("Kamp ateşi") else "Kamp ateşi tarifini önce Zümrüt'ün kazanında öğren.", true)
		return false
	if oyun.magara.icinde or oyun.kuzen.yol_t >= 0.0 or oyun.konusma.visible: return false
	var sp = _yer()
	if sp == null:
		env.mesaj("Buraya ateş yakılmaz: açık, kuru bir yer bul (ağaçtan ve sudan uzak).", true)
		return false
	env.eksilt("Kamp ateşi")
	oyun.gorev.qc_ekle("campset")
	var c := {p = sp, t = float(A.yanma), ash = 0.0, cq = [], ct = 0.0, isik = _isik(sp)}
	camps.append(c)
	if oyun.ses != null: oyun.ses.cal("craft")
	for k in 14: oyun.parca(sp + Vector2(randf_range(-3, 3), -4), Vector2(randf_range(-15, 15), -20 - randf() * 30), 0.6, Color("#ffd27a") if k % 2 else Color("#e8502a"))
	get_tree().create_timer(0.3).timeout.connect(func(): env.mesaj("Kamp ateşi yandı! Yanında gece güvendesin ve canın hızlı dolar. F: odun at ya da çiğ et ve balığı pişir."))
	return true

func _isik(p: Vector2) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = oyun.mesale.isik.texture
	l.color = Color(1.0, 0.75, 0.45)
	l.position = p + Vector2(0, -3)
	l.enabled = false
	oyun.add_child(l)
	return l

func odun() -> Array:
	var env = oyun.env
	if env.adet("Dal") >= 2: return ["Dal", 2, 1]
	for n in A.odun:
		if env.adet(n) > 0: return [n, 1, 2]
	if env.adet("Kav") > 0: return ["Kav", 1, 3]
	return []

## gece güvenli alan (web nearCamp: 100 px)
func guvende(p: Vector2) -> bool:
	for c in camps:
		if c.t > 0.0 and c.p.distance_to(p) < 100.0: return true
	return false

## ışık (web lightSources: yarıçap 46 + kalan/6, en çok 76; litAt 0,85)
func isikta(p: Vector2) -> bool:
	for c in camps:
		if c.t > 0.0 and c.p.distance_to(p + Vector2(0, 0)) < minf(76.0, 46.0 + c.t / 6.0) * 0.85: return true
	return false

func sicak(p: Vector2) -> bool:
	for c in camps:
		if c.t > 0.0 and c.p.distance_to(p) < 64.0: return true
	return false

func _process(dt: float) -> void:
	if oyun == null or oyun.oyuncu == null: return
	ciz.queue_redraw()
	if Input.is_action_just_pressed("kamp") and not oyun.pencere_acik(): yak()
	var dur: bool = oyun.zaman.durdu() or get_tree().paused or oyun.basta
	var P = oyun.oyuncu
	var k: float = oyun.zaman.karanlik()
	for i in range(camps.size() - 1, -1, -1):
		var c: Dictionary = camps[i]
		c.isik.enabled = c.t > 0.0 and k > 0.05 and not oyun.magara.icinde
		c.isik.texture_scale = minf(76.0, 46.0 + c.t / 6.0) / 128.0 * 1.3 * (0.94 + 0.06 * sin(Time.get_ticks_msec() * 0.007 + i))
		if dur: continue
		if c.t > 0.0:
			var b: float = c.t
			var yag: bool = oyun.hava != null and oyun.hava.yagiyor() and not oyun.hava.kul_firtinasi()
			c.t -= dt * (1.6 if yag else 1.0)
			if b > 40.0 and c.t <= 40.0 and P.position.distance_to(c.p) < 160.0: oyun.env.mesaj("Kamp ateşi sönmek üzere: odun at (2 dal)!", true)
			if c.t <= 0.0:
				c.t = 0.0
				c.ash = 120.0
				_iade(c)
		else:
			c.ash -= dt
			if c.ash <= 0.0:
				c.isik.queue_free()
				camps.remove_at(i)
	if dur: return
	_tutsu(dt)
	# ateşin yanında can hızlı dolar
	if sicak(P.position) and P.hp < P.hp_max and oyun.env.tokluk > 0.0:
		P.hp = minf(P.hp_max, P.hp + dt * 1.4 * (2.0 if oyun.sk("D11") else 1.0))
	# pişirme sıraları
	for F in camps + kisi_ates:
		if F.cq.is_empty(): continue
		if not F.has("kisi") and F.t <= 0.0: continue
		F.ct += dt
		if F.ct >= COOK:
			var it = _bitir(F)
			if F.cq.is_empty() and it != null: oyun.env.mesaj("%s pişti, çantanda." % it.out)
			if pen.visible and FO == F: _menu_ciz()
	if pen.visible and FO != null: cubuk.value = clampf(FO.ct / COOK, 0.0, 1.0) * 100.0

func _iade(F: Dictionary) -> void:
	var n := 0
	for it in F.cq:
		for u in it.used:
			oyun.env.ekle(str(u[0]), int(u[1]))
			n += int(u[1])
	F.cq = []
	F.ct = 0.0
	if n > 0: oyun.env.mesaj("Ateş söndü: pişmeyen malzemeler çantana döndü.", true)

# ------------------------------------------------------------------ pişirme
func _malz(r: String) -> Array:
	var out: Array = []
	var y = A.tarif.get(r, null)
	if y == null: return out
	for p in y.i:
		if not A.bos.has(str(p[0])): out.append(p)
	return out

func yapilir(r: String) -> int:
	var env = oyun.env
	var y = A.tarif.get(r, null)
	if y == null: return 0
	for t in y.t:
		if env.adet(str(t)) <= 0: return 0
	var n := 999
	for p in _malz(r): n = mini(n, env.adet(str(p[0])) / int(p[1]))
	return mini(n, 99)

func _ates_tarifleri() -> Array:
	var out: Array = []
	for r in A.fire_r:
		if oyun.istasyon.ey.bilinen.has(str(r)): out.append(str(r))
	return out

func _cig() -> Array:
	var out: Array = []
	for n in oyun.env.inv:
		if oyun.env.adet(n) > 0 and A.koz.has(n): out.append(n)
	return out

func _sira(F: Dictionary, tur: String, ad: String, istek: int) -> int:
	var env = oyun.env
	var k := 0
	for i in istek:
		if not F.has("kisi") and F.t - 4.0 * F.cq.size() <= 4.0:
			if k == 0: env.mesaj("Ateş pişirmeye yetmiyor: odun at.", true)
			break
		if tur == "koz":
			if env.adet(ad) <= 0: break
			env.eksilt(ad)
			F.cq.append({out = str(A.koz[ad]), used = [[ad, 1]], tarif = false})
		else:
			if yapilir(ad) < 1: break
			var used := _malz(ad)
			for u in used: env.eksilt(str(u[0]), int(u[1]))
			F.cq.append({out = ad, used = used, tarif = true})
		k += 1
	if k > 0 and oyun.ses != null: oyun.ses.cal("pick")
	if k > 1: env.mesaj("%d yemek ateşte sıraya girdi" % k)
	return k

func _bitir(F: Dictionary):
	if F.cq.is_empty(): return null
	var it: Dictionary = F.cq.pop_front()
	F.ct = 0.0
	var env = oyun.env
	oyun.gorev.qc_ekle("cook")
	var yeni: bool = not env.gorulen.has(it.out)      # eşya çantaya girmeden bakılır: ilk kez pişen yemek 12 tecrübe verir
	env.ekle(it.out)
	if it.tarif:
		env.xp_ekle(12 if yeni else 2)
		if oyun.ist != null: oyun.ist.yapilan += 1
		oyun.el_yapimi.zanaat(str(it.out), it.used)
	else:
		env.xp_ekle(1)
	if not F.has("kisi"): F.t = maxf(0.0, F.t - 4.0)
	for k in 6: oyun.parca(F.p + Vector2(randf_range(-4, 4), -6), Vector2(randf_range(-6, 6), -18 - randf() * 16), 0.8, Color(0.86, 0.86, 0.86, 0.7))
	oyun.yazi(F.p + Vector2(0, -16), "+1 " + str(it.out), Color("#f2d070"), 8)
	if oyun.ses != null: oyun.ses.cal("craft", 0.6)
	return it

## kayıt alınırken ateşte pişenler hemen pişmiş sayılır
func hepsini_pisir() -> void:
	for F in camps + kisi_ates:
		while not F.cq.is_empty(): _bitir(F)

## F: yanındaki ateş (kamp ateşi 22 px, kişilerin ateşi 18 px) → menü
func f() -> bool:
	var p: Vector2 = oyun.oyuncu.position
	for c in camps:
		if c.t > 0.0 and p.distance_to(c.p) < 22.0:
			ac(c)
			return true
	for F in kisi_ates:
		if p.distance_to(F.p) < 18.0 and (not _cig().is_empty() or not _ates_tarifleri().is_empty() or not F.cq.is_empty()):
			ac(F)
			return true
	return false

# ------------------------------------------------------------------ menü
func _pencere() -> void:
	pen = PanelContainer.new()
	pen.visible = false
	oyun.hud.add_child(pen)
	C = Pencere.cerceve(pen, oyun, "ates", "Ateş", kapat, Vector2(780, 600))
	Pencere.perde(pen, oyun)
	ust = C.baslik
	odun_d = Pencere.dugme("", _odun_at)
	C.arac.add_child(odun_d)
	pisen = HBoxContainer.new()
	pisen.add_theme_constant_override("separation", 12)
	pisen.add_child(Pencere.ikon(null, Pencere.k(36, 28)))
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(Pencere.etiket("", Pencere.k(16, 13)))
	cubuk = Pencere.cubuk(0, 100)
	pv.add_child(cubuk)
	pisen.add_child(pv)
	C.v.add_child(pisen)
	liste = Pencere.kayan(C.v)
	Pencere.sigdir(pen, liste)

func ac(F: Dictionary) -> void:
	FO = F
	pen.visible = true
	_menu_ciz()
	liste.get_meta("kayan").scroll_vertical = 0

func kapat() -> void:
	pen.visible = false
	FO = null

func acik() -> bool:
	return pen.visible

func _input(e: InputEvent) -> void:
	if not pen.visible: return
	if (e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and not pen.get_global_rect().has_point(e.position)) or e.is_action_pressed("ui_cancel"):
		kapat()
		get_viewport().set_input_as_handled()

func _odun_at() -> void:
	if FO == null or FO.has("kisi") or FO.t <= 0.0: return
	var w := odun()
	if w.is_empty(): return
	oyun.env.eksilt(str(w[0]), int(w[1]))
	FO.t = minf(float(A.en_cok), FO.t + float(A.odun_s) * float(w[2]))
	if oyun.ses != null: oyun.ses.cal("craft")
	for k in 8: oyun.parca(FO.p + Vector2(0, -5), Vector2(randf_range(-12, 12), -24 - randf() * 20), 0.5, Color("#ffd27a"))
	_menu_ciz()

func _menu_ciz() -> void:
	var F = FO
	if F == null: return
	var env = oyun.env
	var kampm: bool = not F.has("kisi")
	if kampm and F.t <= 0.0:
		kapat()
		return
	ust.text = "Kamp ateşi" if kampm else "Ateş"
	odun_d.visible = false
	if kampm:
		C.sayac.text = "%s dk daha yanar" % str(snappedf(F.t / 60.0, 0.1)).replace(".", ",")
		var w := odun()
		odun_d.visible = not w.is_empty()
		if not w.is_empty(): odun_d.text = "Odun at (%d %s)" % [w[1], w[0]]
	else: C.sayac.text = "Hiç sönmez"
	pisen.visible = not F.cq.is_empty()
	if pisen.visible:
		pisen.get_child(0).texture = env.ikon_al(str(F.cq[0].out))
		pisen.get_child(1).get_child(0).text = "Pişiyor: %s%s · pişen çantana gelir, uzaklaşabilirsin" % [F.cq[0].out, (" · sırada %d yemek daha" % (F.cq.size() - 1)) if F.cq.size() > 1 else ""]
	Pencere.temizle(liste)
	var cig := _cig()
	var tar := _ates_tarifleri()
	if cig.is_empty() and tar.is_empty():
		liste.add_child(Pencere.bos(env.ikon_al("Çiğ et"), "Çiğ et ya da balık getirirsen burada közlersin.\nKazanda öğrendiğin ateş yemekleri de burada pişer."))
		return
	if not cig.is_empty(): liste.add_child(Pencere.bolum("Közle"))
	for n in cig:
		_satir(str(A.koz[n]), "%s%d / 1 %s[/color]" % [_rk(true), env.adet(n), n], "koz", n, env.adet(n))
	if not tar.is_empty(): liste.add_child(Pencere.bolum("Ateş yemekleri"))
	tar.sort_custom(func(a, b):
		var ya := yapilir(a) > 0
		var yb := yapilir(b) > 0
		if ya != yb: return ya
		return a < b)
	for r in tar:
		var parca: Array = []
		for p in A.tarif[r].i:
			var m := str(p[0])
			if A.bos.has(m): parca.append("[color=#f2b84b]%s: ateşten[/color]" % m)
			else: parca.append("%s%s %d / %d[/color]" % [_rk(env.adet(m) >= int(p[1])), m, env.adet(m), int(p[1])])
		for t in A.tarif[r].t: parca.append("%s%s (alet)[/color]" % [_rk(env.adet(str(t)) > 0), t])
		_satir(r, " · ".join(parca), "rec", r, yapilir(r))

func _rk(ok: bool) -> String:
	return "[color=#%s]%s" % [(Ayarlar.tamam() if ok else Ayarlar.eksik()).to_html(false), Ayarlar.isaret(ok)]

func _satir(cikti: String, alt: String, tur: String, ad: String, n: int) -> void:
	var D := []
	for q in [1, 5, maxi(2, n)]:
		var qq: int = q
		var hep: bool = D.size() == 2
		var b := Pencere.dugme("Hepsi" if hep else ("Pişir" if q == 1 else "×5"), func():
			_sira(FO, tur, ad, qq)
			_menu_ciz(), "", Pencere.k(56, 44) if D.size() == 1 else Pencere.k(76, 60))
		b.disabled = n < q
		if hep and n > 1: b.tooltip_text = "%d tane" % n
		D.append(b)
	var sende: int = oyun.env.adet(cikti)
	liste.add_child(Pencere.satir(oyun.env.ikon_al(cikti), cikti + (" · sende %d" % sende if sende > 0 else ""), alt, D, Callable(), false, n <= 0))

# ------------------------------------------------------------------ resim
func _ciz() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var P: Vector2 = oyun.oyuncu.position
	if oyun.magara.icinde: return
	for i in camps.size():
		var c: Dictionary = camps[i]
		var p: Vector2 = c.p
		if absf(p.x - P.x) > 600.0 or absf(p.y - P.y) > 400.0: continue
		var px := func(x: float, y: float, w: float, h: float, col: Color): ciz.draw_rect(Rect2(p.x + x, p.y + y, w, h), col)
		if c.t > 0.0:
			px.call(-6, 1, 12, 3, Color("#5a3d22")); px.call(-5, 0, 3, 2, Color("#7a5430")); px.call(2, 0, 3, 2, Color("#7a5430"))
			for j in 5: px.call(-7 + j * 3, 3, 2, 1, Color("#6a6a70"))
			var fl := roundf(sin(t * 12.0 + i * 2.3 + 0.7))
			px.call(-2, -5 + fl, 5, 5, Color("#e8502a")); px.call(-1, -7 + fl, 3, 4, Color("#f2a03a")); px.call(0, -8, 1, 2, Color("#ffe29b"))
			if P.distance_to(p) < 46.0:
				var k := clampf(c.t / float(A.yanma), 0.0, 1.0)
				px.call(-7, 6, 14, 2, Color("#11170f"))
				px.call(-7, 6, maxf(1.0, roundf(14.0 * minf(1.0, c.t / float(A.en_cok) * 2.0))), 2, Color("#e8775a") if k < 0.2 else Color("#f2b84b"))
		else:
			var a := minf(1.0, c.ash / 30.0)
			px.call(-6, 1, 12, 3, Color(0.29, 0.29, 0.31, a)); px.call(-4, 0, 8, 2, Color(0.42, 0.42, 0.44, a)); px.call(-1, -1, 2, 1, Color(0.78, 0.29, 0.16, a))
	# pişen ateşin üstünde küçük çubuk
	for F in camps + kisi_ates:
		if F.cq.is_empty(): continue
		var q: Vector2 = F.p
		var k2 := minf(1.0, F.ct / COOK)
		ciz.draw_rect(Rect2(q.x - 8, q.y - 20, 16, 3), Color("#11170f"))
		ciz.draw_rect(Rect2(q.x - 7, q.y - 19, maxf(1.0, roundf(14.0 * k2)), 1), Color("#f2b84b"))

## haritalar: yanan kamp ateşi titreşen turuncu bir alev
func harita_ciz(cv: Control, o: Vector2, s: float, buyuk: bool) -> void:
	if oyun.magara.icinde: return
	var T := float(oyun.T)
	var t := Time.get_ticks_msec() / 1000.0
	for c in camps:
		if c.t <= 0.0: continue
		var p: Vector2 = o + c.p / T * s
		var z := 2.0 if buyuk else 1.0
		var fl := 0.8 + 0.2 * sin(t * 9.0 + c.p.x)
		cv.draw_circle(p, 3.0 * z * fl, Color(1.0, 0.55, 0.15, 0.9))
		cv.draw_circle(p + Vector2(0, -0.6 * z), 1.6 * z * fl, Color(1.0, 0.85, 0.4))
		if buyuk and cv.get_local_mouse_position().distance_to(p) < 10.0:
			cv.draw_string(ThemeDB.fallback_font, p + Vector2(8, -6), "Kamp ateşi", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

func kayit() -> Array:
	var out: Array = []
	for c in camps: out.append([roundi(c.p.x), roundi(c.p.y), roundi(c.t), roundi(c.ash)])
	return out

func yukle(d) -> void:
	for c in camps: c.isik.queue_free()
	camps = []
	for F in kisi_ates:
		F.cq = []; F.ct = 0.0
	if typeof(d) != TYPE_ARRAY: return
	for a in d:
		var p := Vector2(float(a[0]), float(a[1]))
		camps.append({p = p, t = float(a[2]), ash = float(a[3]), cq = [], ct = 0.0, isik = _isik(p)})

# ------------------------------------------------------------------ duman (belge Tarifler › İşe yarayan eşyalar)
func _serbest(a) -> bool:
	return not a.boss and not a.ders and not a.has_meta("evcil") and not a.has_meta("arena")

func _puf(n: int, c: Color) -> void:
	var P: Vector2 = oyun.oyuncu.position
	for k in n: oyun.parca(P + Vector2(randf_range(-15, 15), -6 + randf_range(-7, 7)), Vector2(randf_range(-30, 30), -10 - randf() * 30), 1.0 + randf() * 0.6, c if k % 2 else Color(0.59, 0.59, 0.63, 0.7))

## eldeki Duman fişeği atılır (110 px içindekiler 3,5 sn sersemler) ya da Duman tütsüsü yakılır (2 dk)
func duman(n: String) -> void:
	var env = oyun.env
	if env.adet(n) <= 0: return
	var P: Vector2 = oyun.oyuncu.position
	if n == "Duman fişeği":
		var k := 0
		for a in oyun.canlilari_ver():
			if _serbest(a) and a.position.distance_to(P) < 110.0:
				a.sersem = maxf(a.sersem, 3.5)
				a.mad = false
				k += 1
		_puf(40, Color(0.78, 0.78, 0.78, 0.8))
		if oyun.ses != null: oyun.ses.cal("swing")
		oyun.yazi(P + Vector2(0, -26), ("%d canavar sersemledi" % k) if k > 0 else "Duman dağıldı", Color("#d8d8e0"), 9)
	else:
		tutsu = 120.0
		_puf(18, Color(0.75, 0.86, 0.67, 0.7))
		if oyun.ses != null: oyun.ses.cal("craft")
		env.mesaj("Duman tütsüsü yanıyor: saldırgan canavarlar 2 dakika sana yaklaşmaz")
	env.eksilt(n)

func _tutsu(dt: float) -> void:
	if tutsu <= 0.0: return
	tutsu -= dt
	if tutsu <= 0.0:
		tutsu = 0.0
		oyun.env.mesaj("Duman tütsüsü söndü")
		return
	var P: Vector2 = oyun.oyuncu.position
	if randf() < dt * 3.0: oyun.parca(P + Vector2(randf_range(-4, 4), -14), Vector2(randf_range(-4, 4), -14), 1.2, Color(0.75, 0.86, 0.67, 0.55))
	for a in oyun.canlilari_ver():
		if not _serbest(a) or str(a.D.get("temper", "")) != "saldırgan": continue
		var d: Vector2 = a.position - P
		var L := maxf(1.0, d.length())
		if L < 120.0:
			var q: Vector2 = a.position + d / L * 90.0 * dt
			if not oyun.engel(q): a.position = q
			a.mad = false
			a.st = "wander"

