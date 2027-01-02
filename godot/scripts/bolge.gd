## Bölge tehlikeleri (belge ACT 1 › Bölge tehlikeleri, 2 Ocak 2027, Boğaç: "Hepsini kodla"). Yalnız son dört bölgede, zeminin %35–50'sinde:
## Bataklık'ta gaz, Kayalık Dağ'ın yüksek yamacında soğuk (soguk.gd), Kül Diyarı'nda kızgın zemin, Mor Kristal Vadisi'nde ışığı yutan sis.
## Her birinin kalıcı bir çözümü var: Gaz maskesi, Kürk yelek (ya da yanan meşale), Serin pelerin, Golem feneri. Hikâye modunda yok.
extends Node

const K := 64.0                                        # yama karesi (piksel)
const PAY := {2: 0.35, 3: 0.40, 4: 0.45, 5: 0.50}      # bölge → zeminin tehlikeli payı
const AD := {2: "Gaz", 4: "Kızgın zemin"}
const RENK := {2: Color(0.62, 0.78, 0.25), 3: Color(0.86, 0.94, 1.0), 4: Color(1.0, 0.36, 0.1), 5: Color(0.13, 0.07, 0.24)}
const SAYDAM := {2: 0.2, 3: 0.26, 4: 0.24, 5: 0.34}
const DOL := {2: 10.0, 4: 12.0}                        # kaç saniyede dolar
const COZUM := {2: "Gaz maskesi", 3: "Kürk yelek", 4: "Serin pelerin", 5: "Golem feneri"}
const SOZ := {
	2: "Bataklık gazı! İçinde nefesin geç açılır, uzun kalırsan zehirler. Aklına bir tarif geldi: Gaz maskesi.",
	3: "Yüksek yamaçlar yazın bile buz gibi. Kürk yelek giy ya da yanan bir meşale tut.",
	4: "Zemin kor gibi, uzun basarsan yakar. Aklına bir tarif geldi: Serin pelerin.",
	5: "Bu sis ışığı yutuyor. Golem çekirdeğinden yapılan fener onu deler."}

var oyun
var doluluk := 0.0       # 0–1: gaz ya da sıcak birikimi
var karart := 0.0        # Kristal sisinin karartması (0–0,6)
var simdi := 0           # ayağının altındaki tehlike (bölge no) ya da 0
var gorulen := {}
var alan := PackedFloat32Array()
var gw := 0
var gh := 0
var alt: Node2D
var ust: Node2D
var doku: GradientTexture2D
var _vur := 0.0
var t := 0.0

func kur(o) -> void:
	oyun = o
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 0.55))
	doku = GradientTexture2D.new()
	doku.gradient = g; doku.fill = GradientTexture2D.FILL_RADIAL
	doku.fill_from = Vector2(0.5, 0.5); doku.fill_to = Vector2(1.0, 0.5)
	doku.width = 64; doku.height = 64
	alt = Node2D.new(); alt.z_index = -7; alt.draw.connect(_ciz.bind(alt, [3, 4])); oyun.add_child(alt)
	ust = Node2D.new(); ust.z_index = 20; ust.draw.connect(_ciz.bind(ust, [2, 5])); oyun.add_child(ust)

func _gecerli() -> bool:
	return oyun.ada == 1 and not oyun.sakin() and not oyun.magara.icinde and not oyun.ev.acik and oyun.kuzen.yol_t < 0.0 and oyun.arena == null

## yamalar bir kez hesaplanır: gürültünün her bölgedeki en yüksek %35–50'si; kişilerin, tezgâhların ve mağara ağızlarının çevresi temizdir
func _alan_kur() -> void:
	gw = int(oyun.bw / 4) + 1; gh = int(oyun.bh / 4) + 1
	alan.resize(gw * gh); alan.fill(-1.0)
	var n := FastNoiseLite.new()
	n.seed = 20270102; n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.0022; n.fractal_octaves = 2
	var deg := {2: [], 3: [], 4: [], 5: []}
	var bol := PackedInt32Array(); bol.resize(gw * gh)
	var v := PackedFloat32Array(); v.resize(gw * gh)
	for y in gh:
		for x in gw:
			var p := Vector2((x + 0.5) * K + oyun.bx0 * 16.0, (y + 0.5) * K + oyun.by0 * 16.0)
			var b: int = oyun.bio_at(p)
			if not PAY.has(b) or oyun.su_mu(oyun.tile_at(p)): continue
			var i := y * gw + x
			bol[i] = b; v[i] = n.get_noise_2dv(p)
			deg[b].append(v[i])
	var esik := {}; var tepe := {}
	for b in deg:
		var L: Array = deg[b]
		if L.is_empty(): continue
		L.sort()
		esik[b] = L[clampi(int(L.size() * (1.0 - float(PAY[b]))), 0, L.size() - 1)]
		tepe[b] = maxf(0.02, float(L[-1]) - float(esik[b]))
	for i in v.size():
		var b: int = bol[i]
		if b != 0 and esik.has(b): alan[i] = (v[i] - float(esik[b])) / float(tepe[b])
	var temiz: Array = []
	for k in oyun.kisiler: temiz.append(k.position)
	for s in oyun.istasyonlar: temiz.append(Vector2(s.x, s.y))
	for C in oyun.magara.MAGS: temiz.append(Vector2(C.M.kapi.x, C.M.kapi.y))
	if oyun.enkaz != null: temiz.append(oyun.enkaz.position)
	for p: Vector2 in temiz:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy > 9: continue
				var i := _no(p + Vector2(dx, dy) * K)
				if i >= 0: alan[i] = -1.0

func _no(p: Vector2) -> int:
	var x := int(floor((p.x - oyun.bx0 * 16.0) / K)); var y := int(floor((p.y - oyun.by0 * 16.0) / K))
	return -1 if x < 0 or y < 0 or x >= gw or y >= gh else y * gw + x

## bu noktadaki tehlike (bölge no) ya da 0
func at(p: Vector2) -> int:
	if alan.is_empty(): return 0
	var i := _no(p)
	if i < 0 or alan[i] <= 0.0: return 0
	var b: int = oyun.bio_at(p)
	return b if PAY.has(b) else 0

func giyili(n: String) -> bool:
	return oyun.kusam.values().has(n)

func korunur(b: int) -> bool:
	match b:
		2: return giyili("Gaz maskesi") or (oyun.yemek != null and oyun.yemek.var_mi("panzehir"))
		3: return giyili("Kürk yelek")
		4: return giyili("Serin pelerin") or giyili("Ejder zırhı") or (oyun.yemek != null and oyun.yemek.var_mi("ateşsiz"))
		5: return oyun.mesale.elde() == "Golem feneri"
	return true

## soguk.gd: yüksek yamaçta, yeleksiz
func yamac() -> bool:
	return simdi == 3 and not korunur(3)

## Kürk yelek Kayalık Dağ'da 10 savunma daha verir (8 → 18)
func savunma_ek() -> int:
	return 10 if oyun.ada == 1 and giyili("Kürk yelek") and not oyun.magara.icinde and oyun.bio_at(oyun.oyuncu.position) == 3 else 0

func enerji_kat() -> float:
	return 0.5 if simdi == 2 and not korunur(2) else 1.0

## sis meşalenin halesini %70'e daraltır
func isik_kat() -> float:
	return 1.0 if karart <= 0.01 else lerpf(1.0, 0.7, karart / 0.6)

func sifirla() -> void:
	doluluk = 0.0

func _process(dt: float) -> void:
	if oyun == null or oyun.oyuncu == null: return
	t += dt
	var P = oyun.oyuncu
	var ac := _gecerli()
	if ac and alan.is_empty(): _alan_kur()
	alt.visible = ac; ust.visible = ac
	if ac:
		alt.queue_redraw(); ust.queue_redraw()
	if oyun.zaman.durdu() or P.bayildi or oyun.sahne.acik: return
	simdi = at(P.position) if ac else 0
	var kor := simdi == 0 or korunur(simdi)
	karart = move_toward(karart, 0.6 if simdi == 5 and not kor else 0.0, dt * 0.5)
	if simdi != 0 and not gorulen.has(simdi):
		gorulen[simdi] = true
		var c: String = COZUM[simdi]
		if oyun.el_yapimi.R.has(c) and simdi in [2, 4]: oyun.el_yapimi.bilinen[c] = true
		if not kor: oyun.env.mesaj(str(SOZ[simdi]), true)
	if not kor and DOL.has(simdi): doluluk = minf(1.0, doluluk + dt / float(DOL[simdi]) * oyun.guc.tehlike_kat())
	else: doluluk = maxf(0.0, doluluk - dt / 5.0)
	_vur -= dt
	if doluluk >= 1.0 and _vur <= 0.0:
		_vur = 2.0
		if simdi == 2: P.etki_ekle("zehir", P.hp_max * 0.05, 2.0)
		elif simdi == 4: P.etki_ekle("yanık", P.hp_max * 0.06, 2.0)
	if simdi == 4 and randf() < dt * 6.0: oyun.parca(P.position + Vector2(randf_range(-60, 60), randf_range(-40, 40)), Vector2(randf_range(-4, 4), -22), 0.9, Color("#ffb050"))
	elif simdi == 2 and randf() < dt * 4.0: oyun.parca(P.position + Vector2(randf_range(-70, 70), randf_range(-40, 40)), Vector2(randf_range(-6, 6), -12), 1.1, Color("#b8d860"))
	elif simdi == 3 and randf() < dt * 8.0: oyun.parca(P.position + Vector2(randf_range(-90, 90), randf_range(-60, 30)), Vector2(-26, 14), 1.0, Color("#eaf6ff"))

func yazilar() -> Array:
	if doluluk > 0.02 and AD.has(simdi): return ["[color=#%s]%s %%%d[/color]" % [(RENK[simdi] as Color).lightened(0.25).to_html(false), AD[simdi], int(doluluk * 100.0)]]
	if simdi == 5 and karart > 0.1: return ["[color=#b9a0e8]Işık yutan sis[/color]"]
	if simdi == 3 and not korunur(3): return ["[color=#cfe8ff]Buz gibi yamaç[/color]"]
	return []

func _ciz(o: Node2D, hangi: Array) -> void:
	if alan.is_empty(): return
	var V: Vector2 = oyun.get_viewport_rect().size / oyun.kamera.zoom
	var c: Vector2 = oyun.kamera.get_screen_center_position()
	var a := ((c - V * 0.5 - Vector2(K, K)) / K).floor() * K
	var ox: float = fposmod(oyun.bx0 * 16.0, K); var oy: float = fposmod(oyun.by0 * 16.0, K)
	var y := a.y + oy
	while y < c.y + V.y * 0.5 + K:
		var x := a.x + ox
		while x < c.x + V.x * 0.5 + K:
			var p := Vector2(x + K * 0.5, y + K * 0.5)
			var i := _no(p)
			if i >= 0 and alan[i] > 0.0:
				var b: int = oyun.bio_at(p)
				if b in hangi:
					var f := x * 0.013 + y * 0.017
					var s: float = clampf(0.45 + alan[i] * 1.6, 0.0, 1.0) * float(SAYDAM[b])
					if b == 4: s *= 0.8 + 0.2 * sin(t * 1.6 + f * 3.0)
					var kay := Vector2(sin(t * 0.35 + f), cos(t * 0.28 + f * 1.3)) * (10.0 if b in [2, 5] else 0.0)
					var r: float = K * (1.15 if b in [2, 5] else 0.95)
					o.draw_texture_rect(doku, Rect2(p + kay - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(RENK[b], s))
			x += K
		y += K

func kayit() -> Dictionary:
	return {g = gorulen.keys(), d = doluluk}

func yukle(d) -> void:
	gorulen = {}
	doluluk = 0.0
	if typeof(d) != TYPE_DICTIONARY: return
	for k in d.get("g", []): gorulen[int(k)] = true
	doluluk = clampf(float(d.get("d", 0.0)), 0.0, 1.0)
