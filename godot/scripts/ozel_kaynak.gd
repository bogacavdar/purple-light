## Keşif ödülü: her bölgede yol dışında iki özel kaynak yeri (belge Sistemler › Gizli kaynak yerleri, 2 Ocak 2027, Boğaç: "Hepsini kodla").
## Altı değerli kaynak bir arada durur, iki günde bir yenilenir; ilk bulana deneyim verir. Yerler her kayıtta aynıdır.
extends Node

const NE := [["Bakır cevheri", "Çakmaktaşı"], ["Yabani bal", "Kalay cevheri"], ["Demir cevheri", "Tuz kayası"], ["Gümüş cevheri", "Kuvars"], ["Obsidyen", "Lav camı"], ["Altın cevheri", "Ay taşı"]]
const XP := [30, 110, 170, 265, 450, 645]
const GUN := 2

var oyun
var yerler: Array = []    # {p, b, L: [dugum], gun: toplandığı gün (0: dolu)}
var bulunan := {}
var bekleyen := {}        # kayıttan gelen: no → {gun, alinan: [sıra]}
var _t := 0.0

func kur(o) -> void:
	oyun = o
	if o.ada != 1: return
	_kur.call_deferred()

func _kur() -> void:
	var temiz: Array = []
	for k in oyun.kisiler: temiz.append(k.position)
	for C in oyun.magara.MAGS: temiz.append(Vector2(C.M.kapi.x, C.M.kapi.y))
	for st in oyun.istasyonlar: temiz.append(Vector2(st.x, st.y))
	var r := RandomNumberGenerator.new(); r.seed = 20270102
	for b in 6:
		var n := 0
		for dene in 20000:
			if n >= 2: break
			var x := r.randi() % int(oyun.bw); var y := r.randi() % int(oyun.bh)
			if int(oyun.bio_arr[y * oyun.bw + x]) != b or int(oyun.tiles[y * oyun.bw + x]) >= 3: continue
			var p := Vector2((x + oyun.bx0) * 16.0 + 8.0, (y + oyun.by0) * 16.0 + 8.0)
			var uz := 420.0 if dene < 8000 else (300.0 if dene < 14000 else 180.0)
			if temiz.any(func(q): return q.distance_to(p) < uz) or yerler.any(func(z): return z.p.distance_to(p) < 900.0 if z.b == b else z.p.distance_to(p) < 500.0): continue
			var L: Array = []
			for k in 6:
				var q := p + Vector2.from_angle(k * TAU / 6.0 + 0.4) * Vector2(34.0, 24.0)
				if oyun.engel(q, 7.0) or oyun.bio_at(q) != b or oyun.camur_mu(q): break
				L.append(q)
			if L.size() < 6 or oyun.engel(p, 7.0) or not _ulasilir(p): continue
			_yer_kur(p, b, L)
			n += 1
	for no in bekleyen: _uygula(int(no), bekleyen[no])
	bekleyen = {}

## dört yandan en az birinden 320 piksel boyunca yürünebiliyor mu (kapalı cep olmasın)
func _ulasilir(p: Vector2) -> bool:
	var n := 0
	for k in 12:
		var y := Vector2.from_angle(k * TAU / 12.0)
		var acik := true
		for d in range(40, 330, 12):
			if oyun.engel(p + y * d, 6.0): acik = false; break
		if acik: n += 1
	return n >= 2

func _yer_kur(p: Vector2, b: int, L: Array) -> void:
	var D: Array = []
	for k in 6:
		var ad: String = NE[b][k % 2]
		if not oyun.dunya.dugumResimleri.has(ad) or not oyun.toplama_veri.nodes.has(ad): continue
		oyun.dugum_ekle(ad, L[k])
		var d = oyun.dugumler[-1]
		d.set_meta("ozel", true)
		D.append(d)
	yerler.append({p = p, b = b, L = D, gun = 0})

func _process(dt: float) -> void:
	if oyun == null or yerler.is_empty() or oyun.ada != 1: return
	_t -= dt
	if _t > 0.0: return
	_t = 0.5
	var P: Vector2 = oyun.oyuncu.position
	for i in yerler.size():
		var z: Dictionary = yerler[i]
		var alindi := 0
		for d in z.L:
			if not is_instance_valid(d): continue
			if not d.canli:
				alindi += 1
				if d.bekle < 1e8: d.bekle = 1e9      # saniyeyle değil, günle yenilenir
		if alindi > 0 and int(z.gun) == 0: z.gun = int(oyun.zaman.gun)
		if int(z.gun) > 0 and int(oyun.zaman.gun) >= int(z.gun) + GUN and z.p.distance_to(P) > 260.0:
			z.gun = 0
			for d in z.L:
				if is_instance_valid(d): d.bekle = 0.0; d.set_process(true)
		if z.p.distance_to(P) > 330.0: continue
		if alindi < 6:
			for k in 2: oyun.parca(z.p + Vector2(randf_range(-36, 36), randf_range(-26, 20)), Vector2(0, -14), 1.0, Color("#ffe7a0") if k else Color("#bfe8ff"))
		if z.p.distance_to(P) < 70.0 and not bulunan.has(i) and not oyun.magara.icinde:
			bulunan[i] = true
			if oyun.ses != null: oyun.ses.cal("found")
			if not oyun.sakin(): oyun.env.xp_ekle(XP[z.b])
			oyun.env.mesaj("Gizli bir kaynak yeri buldun (%d/%d). İki günde bir yenilenir." % [bulunan.size(), yerler.size()])

func _uygula(no: int, d: Dictionary) -> void:
	if no < 0 or no >= yerler.size(): return
	yerler[no].gun = int(d.get("gun", 0))
	for k in d.get("alinan", []):
		if int(k) < yerler[no].L.size(): yerler[no].L[int(k)].oldur(1e9)

func kayit() -> Dictionary:
	var o := {}
	for i in yerler.size():
		var A := []
		for k in yerler[i].L.size():
			if is_instance_valid(yerler[i].L[k]) and not yerler[i].L[k].canli: A.append(k)
		if not A.is_empty(): o[str(i)] = {gun = yerler[i].gun, alinan = A}
	return {b = bulunan.keys(), y = o}

func yukle(d) -> void:
	bulunan = {}
	if typeof(d) != TYPE_DICTIONARY: return
	for k in d.get("b", []): bulunan[int(k)] = true
	if yerler.is_empty(): bekleyen = d.get("y", {})
	else:
		for no in d.get("y", {}): _uygula(int(no), d.y[no])
