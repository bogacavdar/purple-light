## Mağaraların kendine özgü işi (belge Mağaralar › Her mağaranın kendi işi, 2 Ocak 2027, Boğaç: "Hepsini kodla"). Boss'lar değişmez.
## Yankı: üç taşın sesini sırayla tekrarla · Kök: üç kökü kes · Batık: yükselip alçalan su · Rüzgâr: iten rüzgâr, kaya arkası ·
## Kor: üç ocağı 45 saniyede yak · Ayna: ışığı üç aynayla ulaştır. Yankı, Kök, Kor ve Ayna bitmeden boss çağrılmaz; biten iş kayda geçer.
extends Node

const AD := {"c0": "Yankı taşları", "c1": "Yol kesen kökler", "c4": "Sönmüş ocaklar", "c5": "Kör aynalar"}
const SOZ := {
	"c0": "Bu taşlar yankı saklıyor. F ile birini dinle, üç sesi aynı sırayla tekrarla.",
	"c1": "Kalın kökler geçidi sarmış. Yanında F'yi basılı tut, üçünü de kes. Gürültüye gelen olur.",
	"c2": "Su nefes alır gibi yükselip alçalıyor. Yükselirken açık renkli tümseklere çık; suda ağırlaşırsın.",
	"c3": "Rüzgâr esmeden önce uğuldar. Esince sırtını rüzgârın geldiği yandaki kayaya ver, yoksa sürükler.",
	"c4": "Üç ocak da sönmüş. Meşalenle birini yakınca 45 saniyen var; üçü birlikte yanmalı.",
	"c5": "Işık yolunu kaybetmiş. Aynaları F ile çevir; ışığı uçtaki kristale ulaştır."}
const SES := [0.72, 1.0, 1.36]
const SES_RENK := [Color("#7fb4ff"), Color("#9fe0c0"), Color("#ffd08a")]
const KES := 2.4
const OCAK_T := 45.0
const SU := 24.0          # suyun bir nefesi: 11 sn alçak, 3 yükselir, 7 yüksek, 3 alçalır

var oyun
var mag
var nes: Array = []       # {n: Node2D, p, …}
var t := 0.0
var bekle := 0.0
var dizi: Array = []      # Yankı: çalınacak sıra
var calan := -1           # sırada çalan ses
var girdi := 0
var ocak_t := 0.0
var su_k := 0.0           # 0 alçak, 1 yüksek
var su_bol := PackedByteArray()
var su_ciz: Node2D
var esinti := 0.0         # kalan esinti (sn)
var esme_t := 6.0
var esme_y := Vector2.RIGHT
var isin: Node2D
var kes_i := -1
var _ses_t := 0.0

func kur(o) -> void:
	oyun = o
	mag = o.magara

func var_() -> bool:
	return AD.has(mag.M.id)

func bitti() -> bool:
	return oyun.sakin() or not var_() or bool(mag.cur.get("mek", false)) or int(mag.cur.durum) >= 2 or bool(mag.cur.denedi) or bool(mag.cur.boss)

func sayi() -> int:
	return nes.filter(func(x): return bool(x.get("ok", false))).size()

func satir() -> String:
	return "%s: %d/3" % [AD[mag.M.id], sayi()] if mag.M.id != "c0" else "Yankı taşlarının sesini tekrarla"

# ------------------------------------------------------------------ yer bulma: girişten yürünerek ulaşılan, çevresi açık hücreler
func _yol() -> PackedInt32Array:
	var N: int = mag.N
	var D := PackedInt32Array(); D.resize(N * N); D.fill(-1)
	var b: int = (int(mag.M.ag.y) - 2) * N + int(mag.M.ag.x)
	if mag.G[b] == 0: return D
	D[b] = 0
	var q := PackedInt32Array([b])
	var i := 0
	while i < q.size():
		var c := q[i]; i += 1
		for k in [1, -1, N, -N]:
			var d: int = c + k
			if d >= 0 and d < N * N and mag.G[d] != 0 and D[d] < 0:
				D[d] = D[c] + 1; q.append(d)
	return D

func _acik(i: int, r: int) -> bool:
	var N: int = mag.N
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := i + y * N + x
			if k < 0 or k >= N * N or mag.G[k] == 0: return false
	return true

func _dunya(i: int) -> Vector2:
	return Vector2(mag.PX + (i % mag.N) * 16 + 8, mag.PY + int(i / mag.N) * 16 + 8) + mag.OFS

## yolun şu kadarında bir yer; her mağarada hep aynı yer çıkar
func _yer(D: PackedInt32Array, f: float, r: RandomNumberGenerator, uzak: Array) -> int:
	var son: int = D[int(mag.M.en_dip.y) * mag.N + int(mag.M.en_dip.x)]
	if son <= 0: return -1
	for genis in [3, 7, 14]:
		var L := []
		for i in D.size():
			if absi(D[i] - int(son * f)) <= genis and D[i] > 8 and _acik(i, 1): L.append(i)
		for g in 60:
			if L.is_empty(): break
			var i: int = L[r.randi() % L.size()]
			var p := _dunya(i)
			if p.distance_to(mag.kaya.position) > 90.0 and not uzak.any(func(u): return _dunya(u).distance_to(p) < 110.0): return i
	return -1

func _nesne(p: Vector2, resim: String, olc: float, renk := Color.WHITE) -> Dictionary:
	var n := Node2D.new()
	n.position = p
	var s := Sprite2D.new()
	s.texture = load("res://art/doga/%s.png" % resim)
	s.centered = false
	s.scale = Vector2.ONE * olc
	s.offset = Vector2(-roundf(s.texture.get_width() / 2.0), 6.0 - s.texture.get_height())
	s.modulate = renk
	n.add_child(s)
	oyun.nesneler.add_child(n)
	var x := {n = n, s = s, p = p, ok = false, i = nes.size()}
	n.draw.connect(_nesne_ciz.bind(x))
	nes.append(x)
	return x

func gir() -> void:
	temizle()
	if oyun.sakin(): return
	var id: String = mag.M.id
	if not mag.cur.get("mek_soz", false):
		mag.cur.mek_soz = true
		if not bitti() or id in ["c2", "c3"]: get_tree().create_timer(3.5).timeout.connect(func(): if mag.icinde: oyun.env.mesaj(str(SOZ[id])))
	if id == "c2": _su_kur(); return
	if id == "c3": esme_t = 7.0; return
	if bitti(): return
	var D := _yol()
	var r := RandomNumberGenerator.new(); r.seed = 7000 + int(mag.M.lv)
	match id:
		"c0":
			var o := _yer(D, 0.55, r, [])
			if o >= 0:
				for k in [[-2, 0], [0, -1], [2, 0]]:
					var p: Vector2 = _dunya(o) + Vector2(k[0], k[1]) * 15.0
					if not mag.zemin(p): p = _dunya(o) + Vector2(k[0], k[1]) * 8.0
					_nesne(p, "cayir_tas", 0.2, Color(0.72, 0.8, 0.95))
				for k in 3: dizi.append(r.randi() % 3)
				if dizi[0] == dizi[1] and dizi[1] == dizi[2]: dizi[1] = (int(dizi[1]) + 1) % 3
				calan = -1
		"c1", "c4":
			var L := []
			for f in ([0.35, 0.55, 0.78] if id == "c1" else [0.42, 0.56, 0.72]):
				var i := _yer(D, f, r, L)
				if i < 0: break
				L.append(i)
			if L.size() == 3:
				for i in L: _nesne(_dunya(i), "bataklik_kok" if id == "c1" else "kul_baca", 0.5)
		"c5": _ayna_kur(D, r)
	if nes.size() < 3: _bitir(true)      # yer bulunamazsa iş kimsenin yolunu kesmez

func temizle() -> void:
	for x in nes:
		if is_instance_valid(x.n): x.n.queue_free()
	nes = []; dizi = []; calan = -1; girdi = 0; ocak_t = 0.0; su_k = 0.0; esinti = 0.0; kes_i = -1; bekle = 0.0; t = 0.0
	for n in [su_ciz, isin]:
		if n != null and is_instance_valid(n): n.queue_free()
	su_ciz = null; isin = null

func _yakin(r: float) -> int:
	var en := -1
	var bd := r
	for i in nes.size():
		var d: float = (nes[i].p as Vector2).distance_to(oyun.oyuncu.position)
		if d < bd: bd = d; en = i
	return en

## F: yakındaki taş, ocak, ayna (kök basılı tutularak kesilir)
func f() -> bool:
	if nes.is_empty() or bitti(): return false
	var i := _yakin(26.0)
	if i < 0: return false
	match str(mag.M.id):
		"c0":
			if calan >= 0 or bekle > 0.0: return true
			if not nes[0].has("dinle"):
				_dinlet()
				return true
			_taslas(i)
		"c1": pass
		"c4":
			if bool(nes[i].ok): return true
			if oyun.mesale.elde() == null: oyun.env.mesaj("Ocağı yakacak ateşin yok.", true); return true
			nes[i].ok = true
			nes[i].isik = mag._isik(nes[i].p + Vector2(0, -12), 95.0, Color(1.0, 0.62, 0.28), 0.9)
			if oyun.ses != null: oyun.ses.cal("magic", 0.5, 0.8)
			if ocak_t <= 0.0: ocak_t = OCAK_T
			if sayi() == 3: _bitir()
		"c5":
			if i >= 3: return true
			nes[i].a = int(nes[i].a + 1) % 6
			if oyun.ses != null: oyun.ses.cal("clank", 0.25, 1.3)
			_isin_bak()
	return true

# ------------------------------------------------------------------ Yankı
func _dinlet() -> void:
	nes[0].dinle = true
	calan = 0; bekle = 0.5; girdi = 0

func _cal(i: int) -> void:
	nes[i].par = 0.5
	if oyun.ses != null: oyun.ses.cal("damla", 1.0, SES[i])

func _taslas(i: int) -> void:
	_cal(i)
	if i == int(dizi[girdi]):
		girdi += 1
		if girdi >= 3: _bitir()
		return
	girdi = 0
	oyun.yazi(oyun.oyuncu.position + Vector2(0, -32), "Yankı bozuldu", Color("#c9a0ff"), 9)
	_gurultu(260.0)
	calan = 0; bekle = 1.4

func _gurultu(r: float) -> void:
	for c in oyun.canlilari_ver():
		if c.olu < 0.0 and not c.boss and c.position.distance_to(oyun.oyuncu.position) < r and str(c.D.temper) == "saldırgan":
			c.mad = true; c.st = "chase"

# ------------------------------------------------------------------ Batık: su
func _su_kur() -> void:
	var N: int = mag.N
	su_bol.resize(N * N); su_bol.fill(0)
	var n := FastNoiseLite.new(); n.seed = 42; n.frequency = 0.07
	for i in N * N:
		if mag.G[i] == 0: continue
		var c := Vector2(i % N, int(i / N))
		if c.distance_to(Vector2(mag.M.ag.x, mag.M.ag.y)) < 9.0 or c.distance_to(Vector2(mag.M.en_dip.x, mag.M.en_dip.y)) < 10.0: continue
		if n.get_noise_2d(c.x, c.y) > -0.02: su_bol[i] = 1
	su_ciz = Node2D.new(); su_ciz.z_index = -7
	su_ciz.draw.connect(_su_draw)
	oyun.add_child(su_ciz)

func suda(p: Vector2) -> bool:
	if su_bol.is_empty() or su_k < 0.5 or mag.M.id != "c2": return false
	var c: Vector2i = mag.hucre(p)
	return c.x >= 0 and c.y >= 0 and c.x < mag.N and c.y < mag.N and su_bol[c.y * mag.N + c.x] == 1

func _su_draw() -> void:
	var c: Vector2i = mag.hucre(oyun.oyuncu.position)
	var a := 0.1 + 0.42 * su_k
	for y in range(maxi(0, c.y - 16), mini(mag.N, c.y + 17)):
		for x in range(maxi(0, c.x - 26), mini(mag.N, c.x + 27)):
			if su_bol[y * mag.N + x] == 0: continue
			var p: Vector2 = Vector2(mag.PX + x * 16, mag.PY + y * 16) + mag.OFS
			su_ciz.draw_rect(Rect2(p, Vector2(16, 16)), Color(0.16, 0.42, 0.62, a))
			if su_k > 0.2 and (x * 7 + y * 13 + int(t * 2.0)) % 9 == 0: su_ciz.draw_rect(Rect2(p + Vector2(3, 6), Vector2(9, 1)), Color(0.75, 0.93, 1.0, a * 0.8))

# ------------------------------------------------------------------ Rüzgâr
func siperde() -> bool:
	var p: Vector2 = oyun.oyuncu.position
	for d in [12.0, 20.0, 28.0, 36.0]:
		if not mag.zemin(p - esme_y * d): return true
	return false

# ------------------------------------------------------------------ Ayna
func _gorur(a: Vector2, b: Vector2) -> bool:
	return not mag.duvar_arada(a + Vector2(0, 4), b + Vector2(0, 4))

func _ayna_kur(D: PackedInt32Array, r: RandomNumberGenerator) -> void:
	for dene in 80:
		var i0 := _yer(D, r.randf_range(0.4, 0.7), r, [])
		if i0 < 0: return
		var L: Array = [_dunya(i0)]
		for k in 4:      # kaynak, üç ayna, hedef kristal
			var bul := false
			for g in 60:
				var q: Vector2 = L[-1] + Vector2.from_angle(r.randf() * TAU) * r.randf_range(60.0, 130.0)
				var c: Vector2i = mag.hucre(q)
				if c.x < 2 or c.y < 2 or c.x >= mag.N - 2 or c.y >= mag.N - 2 or not _acik(c.y * mag.N + c.x, 1): continue
				if not _gorur(L[-1], q) or q.distance_to(mag.kaya.position) < 90.0: continue
				if L.any(func(u): return u.distance_to(q) < 55.0): continue
				L.append(q); bul = true
				break
			if not bul: break
		if L.size() < 5: continue
		for k in [1, 2, 3, 4, 0]:
			var x := _nesne(L[k], "kristal_a", 0.24, Color(0.75, 0.85, 1.0) if k in [1, 2, 3] else (Color(1.0, 0.9, 0.55) if k == 0 else Color(0.55, 0.4, 0.75)))
			if k in [1, 2, 3]:
				x.dogru = (L[k + 1] - L[k]).angle()
				x.a = 1 + r.randi() % 5
		nes[3].ok = false
		nes[4].isik = mag._isik(L[0] + Vector2(0, -10), 80.0, Color(1.0, 0.92, 0.65), 0.8)
		isin = Node2D.new(); isin.z_index = 15
		isin.draw.connect(_isin_ciz)
		oyun.add_child(isin)
		_isin_bak()
		return

func _isin_bak() -> void:
	var yanik := true
	for k in 3:
		nes[k].isikli = yanik
		nes[k].ok = yanik and int(nes[k].a) == 0
		yanik = nes[k].ok
	if yanik: _bitir()

func _isin_ciz() -> void:
	if nes.size() < 5: return
	var y := Vector2(0, -12)
	var c := Color(1.0, 0.93, 0.66, 0.5 + 0.12 * sin(t * 5.0))
	var cz := func(a: Vector2, b: Vector2):
		isin.draw_line(a + y, b + y, Color(c, c.a * 0.35), 5.0); isin.draw_line(a + y, b + y, c, 1.5)
	cz.call(nes[4].p, nes[0].p)
	for k in 3:
		var yon := Vector2.from_angle(float(nes[k].dogru) + int(nes[k].a) * TAU / 6.0)
		if bool(nes[k].isikli):
			var L := 130.0
			if int(nes[k].a) == 0: L = (nes[k].p as Vector2).distance_to(nes[k + 1].p)
			else:
				var s := 8.0
				while s < L and mag.zemin(nes[k].p + yon * s): s += 6.0
				L = s
			cz.call(nes[k].p, nes[k].p + yon * L)
		else: isin.draw_line(nes[k].p + y, nes[k].p + y + yon * 14.0, Color(0.8, 0.85, 1.0, 0.7), 1.5)

# ------------------------------------------------------------------ ortak
func _bitir(sessiz := false) -> void:
	mag.cur.mek = true
	if sessiz: temizle(); return
	var Y: Dictionary = mag.M.kaya.yan
	oyun.env.xp_ekle(int(int(Y.x) * 0.3))
	if oyun.ses != null: oyun.ses.cal("found")
	oyun.env.mesaj("%s tamam! Mağaranın dibine yol açıldı." % AD[mag.M.id])
	for x in nes:
		for k in 8: oyun.parca(x.p + Vector2(0, -8), Vector2(randf_range(-30, 30), -20 - randf() * 30), 0.7, Color("#ffe7a0") if k % 2 else Color("#bfe8ff"))
	if mag.M.id == "c1":
		for x in nes: x.s.visible = false

func hiz() -> float:
	return 0.55 if mag.icinde and suda(oyun.oyuncu.position) else 1.0

func yazilar() -> Array:
	if not mag.icinde: return []
	if ocak_t > 0.0 and not bitti(): return ["[color=#ffb060]Ocaklar %d/3 · %d sn[/color]" % [sayi(), ceili(ocak_t)]]
	if mag.M.id == "c2" and su_k > 0.5: return ["[color=#8ad0f0]Su yüksek[/color]"]
	if esinti > 0.0: return ["[color=#d8e8f0]%s[/color]" % ("Kaya arkasındasın" if siperde() else "Rüzgâr sürüklüyor")]
	return []

func _process(dt: float) -> void:
	if oyun == null or not mag.icinde or oyun.zaman.durdu() or oyun.sahne.acik or oyun.oyuncu.bayildi: return
	t += dt
	var P = oyun.oyuncu
	match str(mag.M.id):
		"c0":
			if calan < 0 and girdi == 0 and not nes.is_empty() and P.position.distance_to(nes[1].p) > 130.0: nes[0].erase("dinle")      # uzaklaşıp dönen yeniden dinler
			if calan >= 0 and not nes.is_empty():
				bekle -= dt
				if bekle <= 0.0:
					if calan >= 3: calan = -1; bekle = 0.0
					else:
						_cal(int(dizi[calan])); calan += 1; bekle = 0.75
		"c1":
			kes_i = -1
			if not bitti() and Input.is_action_pressed("topla") and not P.kilit and not oyun.pencere_acik():
				var i := _yakin(28.0)
				if i >= 0 and not bool(nes[i].ok):
					kes_i = i
					nes[i].kes = float(nes[i].get("kes", 0.0)) + dt
					_ses_t -= dt
					if _ses_t <= 0.0:
						_ses_t = 0.45
						if oyun.ses != null: oyun.ses.cal("hit", 0.5, 0.7)
						for k in 4: oyun.parca(nes[i].p + Vector2(randf_range(-10, 10), -8), Vector2(randf_range(-25, 25), -25), 0.4, Color("#8a6038"))
					if float(nes[i].kes) >= KES:
						nes[i].ok = true
						nes[i].s.visible = false
						_gurultu(320.0)
						if sayi() == 3: _bitir()
						else: oyun.env.mesaj("Kök koptu (%d/3)" % sayi())
		"c2":
			var e := fmod(t, SU)
			var once := su_k
			su_k = 0.0 if e < 11.0 else (smoothstep(11.0, 14.0, e) if e < 14.0 else (1.0 if e < 21.0 else 1.0 - smoothstep(21.0, 24.0, e)))
			if once == 0.0 and su_k > 0.0:
				oyun.yazi(P.position + Vector2(0, -34), "Su yükseliyor!", Color("#8ad0f0"), 10)
				if oyun.ses != null: oyun.ses.cal("damla", 1.0, 0.5)
			if suda(P.position): P.st = maxf(0.0, P.st - 7.0 * dt); P.st_dinlen = 0.0
			su_ciz.queue_redraw()
		"c3":
			if esinti > 0.0:
				esinti -= dt
				if not siperde() and P.atilma <= 0.0: P._kay(esme_y * 46.0 * dt)
				for k in 2: oyun.parca(P.position + Vector2(randf_range(-160, 160), randf_range(-90, 90)), esme_y * 170.0, 0.5, Color(0.85, 0.92, 1.0, 0.7))
			else:
				var o2 := esme_t
				esme_t -= dt
				if o2 > 1.3 and esme_t <= 1.3:
					esme_y = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP][randi() % 4]
					oyun.yazi(P.position - esme_y * 26.0 + Vector2(0, -26), "Rüzgâr geliyor!", Color("#d8e8f0"), 10)
				if esme_t <= 1.3: oyun.parca(P.position - esme_y * 60.0 + Vector2(randf_range(-20, 20), randf_range(-20, 20)), esme_y * 60.0, 0.5, Color(0.85, 0.92, 1.0, 0.5))
				if esme_t <= 0.0: esinti = 3.2; esme_t = randf_range(7.0, 10.0)
		"c4":
			if ocak_t > 0.0 and not bitti():
				ocak_t -= dt
				if ocak_t <= 0.0:
					for x in nes:
						x.ok = false
						if x.has("isik") and is_instance_valid(x.isik): mag.isiklar.erase(x.isik); x.isik.queue_free()
						x.erase("isik")
					oyun.env.mesaj("Ocaklar yeniden söndü. Üçünü 45 saniye içinde yak.", true)
	for x in nes:
		x.par = maxf(0.0, float(x.get("par", 0.0)) - dt)
		x.n.queue_redraw()
	if isin != null: isin.queue_redraw()

func _nesne_ciz(x: Dictionary) -> void:
	var o: Node2D = x.n
	var id: String = mag.M.id
	if id == "c0":
		var c: Color = SES_RENK[int(x.i) % 3]
		o.draw_circle(Vector2(0, -10), 9.0 + 14.0 * float(x.get("par", 0.0)), Color(c, 0.12 + 0.9 * float(x.get("par", 0.0))))
	elif id == "c4" and bool(x.ok):
		for k in 3:
			var y := -14.0 - 6.0 * k - 2.0 * sin(t * 9.0 + k)
			o.draw_circle(Vector2(sin(t * 7.0 + k * 2.0) * 2.0, y), 6.0 - 1.7 * k, [Color("#ff7a2a"), Color("#ffb040"), Color("#fff0a0")][k])
	elif id == "c1" and float(x.get("kes", 0.0)) > 0.0 and not bool(x.ok):
		o.draw_rect(Rect2(-14, -44, 28, 4), Color(0, 0, 0, 0.6)); o.draw_rect(Rect2(-13, -43, 26.0 * float(x.kes) / KES, 2), Color("#ffd040"))
	if not bitti() and not bool(x.ok) and (id != "c5" or int(x.i) < 3) and (x.p as Vector2).distance_to(oyun.oyuncu.position) < 26.0:
		o.draw_string(Tema.dunya, Vector2(-3, -48), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ffe7a0"))
