## Oyuncu: web frameBody'deki yürüme, koşu, atılma ve attack() vuruşu; resim v428kahraman'dan (8 yön × duruş + 4 adım).
extends Node2D

var oyun
var V: Dictionary  # data/oyuncu.json
var spr: Sprite2D

const YONLER := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
var yon := 0              # satır: 0 S … 7 SW
var bakis := Vector2(0, 1)  # vuruşun ve atılmanın yönü (8 yön)
var adim := 0.0           # web player.step
var yuruyor := false
var hiz_kip := 0           # 0 duruyor, 1 yürüyor, 2 koşuyor (hayvanların fark etme uzaklığı buna bağlı)
var kosu_kol := false     # L3 ile açılan koşu (çubuk bırakılınca kapanır)

var hp := 100.0
var hp_max := 100.0
var atk_cd := 0.0
var bekleyen_vurus := -1.0  # vuruş tamponu: bekleme bitince son basılan yöne vurulur (en çok 0,8 sn)
var bekleyen_yon := Vector2.ZERO
var atil_bek := -1.0         # takla tamponu: bekleme bitmeden basılan takla 0,22 sn hatırlanır
var atil_yon := Vector2.ZERO
var itme := Vector2.ZERO     # güçlü darbenin itmesi: ışınlamaz, kaydırır
var savrulus := -1.0        # kavisin ilerlemesi (0..0,16 sn)
var savrulus_yon := Vector2(0, 1)
var savrulus_r := 16.0
var savrulus_dur := 0.0    # isabette silahın kısacık durması
var savrulus_s := 0.2      # savuruşun süresi (ağır silahta uzun)
var savrulus_ters := 1.0   # bir soldan, bir sağdan
var savrulus_tip := ""     # yay, saplama, yumruk
var savrulus_b := "yay"   # düz vuruşun biçimi: yay, genis, capraz, tepe, durt, uzun, yumruk, kanca
var duz_i := 0            # art arda düz vuruş sayacı: her silahın üç hareketi sırayla gelir
var duz_t := 0.0          # bu süre bitmeden vurulmazsa sıra başa döner
var savrulus_ac := Vector2(-1.45, 1.25)   # yayın başı ve sonu (radyan, nişan yönüne göre)
var geri_v := Vector2.ZERO # vurulunca kayarak itilme
var geri_t := 0.0
var yara := 0.0            # vurulunca ekran kenarındaki kırmızı (1 → 0, yarım saniye)
var dokunulmaz := 0.0       # web pInv
var atilma := 0.0
var atilma_v := Vector2.ZERO
var atilma_cd := 0.0
var atilma_dur := 0.0       # sıyrılınca takla kısacık donar
var siyrilma_cd := 0.0      # sıyrılma ödülü yarım saniyede bir
var kirmizi := 0.0
var bayildi := false
var kilit := false          # görev sahnesi sürerken kontrol oyuncuda değil
var oto := Vector2.ZERO      # sahnede karakterin kendi yürüyüşü
# enerji (web st, maxSt, stRegen, runDrain; belge 1f-3b-2)
var st := 100.0
var st_max := 100.0
var yorgun := false
var st_dinlen := 0.0
var vurus_uyari := false
# savuşturma ve gard (web v110-parry: PR)
var pr_t := 0.0
var pr_cd := 0.0
var pr_flash := 0.0
var pr_n := 0
var pr_brk := 0.0
var kalkan := false
var kalkan_t0 := 0.0
var blok_fx := 0.0
var sersem := 0.0
var son_atilma := -100.0
var uyari_t := -100.0
var kosu_uyari := -100.0
# etkiler (web pfx, addFx, tickFx): zehir, kanama, yanık bir süre can yakar
var etkiler := {}             # ad → {t, dps, acc}
var etki_gorulen := {}
const ETKI := {"zehir": ["Zehir", "#9ad84a", "☠"], "kanama": ["Kanama", "#ff5a4a", "✚"], "yanık": ["Yanık", "#ffa040", "✹"]}
const BLK := {"n": 0.35, "y": 0.45, "r": 0.7}

func _ready() -> void:
	V = oyun.oyuncu_veri
	hp_max = float(V.hp)
	hp = hp_max
	spr = Sprite2D.new()
	spr.texture = Karakter.sayfa(Karakter.gorunus(Karakter.varsayilan("e")))
	spr.hframes = Karakter.KARE
	spr.vframes = 8
	spr.centered = false
	spr.scale = Vector2(0.5, 0.5)      # iki kat ayrıntılı çizim dünyada aynı boyda durur
	spr.material = Karakter.denge()
	spr.offset = Karakter.OFS
	add_child(spr)

## yetenekler: en yüksek enerji ve can (web maxSt, maxHP); alınınca ve kayıt açılınca yeniden hesaplanır
func yetenek_uygula() -> void:
	st_max = enerji_max()
	hp_max = can_max()
	st = minf(st, st_max); hp = minf(hp, hp_max)
	oyun.can_guncelle(hp, hp_max)
	if oyun.env != null and oyun.env.kemer_kutu != null: oyun.env.kemer_boyu()

## web maxHP, maxSt, stRegen (seviye puanı + yetenek + takı)
func can_max(r: int = -1) -> float:
	var S = oyun
	return roundf((S.stat("hp", r) + (100.0 if S.sk("C10") else (80.0 if S.sk("C8") else (60.0 if S.sk("C5") else (40.0 if S.sk("C3") else (20.0 if S.sk("D1") else 0.0)))))) * (1.25 if r < 0 and S.kusam.get("govde", null) == "Meka zırh" else 1.0))   # web v79: Meka zırh canı %25 artırır

func enerji_max(r: int = -1) -> float:
	var S = oyun
	return roundf(S.stat("st", r) * (1.0 + (0.75 if S.sk("K7") else (0.5 if S.sk("K5") else (0.25 if S.sk("K2") else 0.0)))))

func enerji_dolma(r: int = -1) -> float:
	var S = oyun
	return S.stat("stRe", r) * (2.0 if S.sk("K8") else (1.5 if S.sk("K3") else 1.0)) * (S.guc.enerji_kat() * S.bolge.enerji_kat() if r < 0 and S.guc != null and S.bolge != null else 1.0)

func _hp_yenile(r: int = -1) -> float:
	var S = oyun
	var tk: float = S.env.tokluk
	return S.stat("hpRe", r) * (5.0 if S.sk("C11") else (4.0 if S.sk("C9") else (3.0 if S.sk("C6") else (2.0 if S.sk("C2") else 1.0)))) * (1.5 if tk > 70.0 else (0.0 if tk <= 0.0 else 1.0)) * (1.5 if S.kesif != null and S.kesif.usta("Şifa") else 1.0)

## Kalın deri I–III: zırhın tutmadığı anlık zarar (çiğ et) ×0,6 / 0,45 / 0,3 (web hurt, phys değilse)
func deri_carpani() -> float:
	return 0.3 if oyun.sk("C13") else (0.45 if oyun.sk("C12") else (0.6 if oyun.sk("C4") else 1.0))

## web weapon(): eldeki silah; elde balta ya da kazma 8 hasar; elin boşsa silah yuvasındaki; yoksa yumruk
func silah_v() -> Dictionary:
	if oyun.env == null: return V.fist
	var K: Dictionary = oyun.kusanma
	var h: String = oyun.env.elde()
	if oyun.isler != null and oyun.isler.silah() != "": h = oyun.isler.silah()      # KU7: Kudret'in mızrağı
	if not K.silah.has(h):
		var t: String = oyun.env.elde_tur()
		if t == "axe" or t == "pick": return {dmg = 8, reach = 20, cd = 0.5, kind = "axe"}
		h = str(oyun.kusam.get("silah", "")) if oyun.kusam.get("silah", null) != null else ""
	if h == "" or not K.silah.has(h):
		# silah yoksa meşalenin kendisi vurur (web weapon: 7 hasar, 19 menzil)
		if oyun.mesale != null and oyun.mesale.elde() != null: return {dmg = 7, reach = 19, cd = 0.48, kind = "", torch = true}
		return V.fist
	var w: Dictionary = K.silah[h]
	if w.kind == "hunt": return {dmg = w.dmg, reach = 30, cd = 0.45, kind = "hunt", n = h}
	if h == "Işın kılıcı": return {dmg = w.dmg, reach = 32, cd = 0.3, kind = "sword", n = h}   # web v80: plazma kılıç hızlı vurur, uzağa uzanır
	if w.mace == "gurz": return {dmg = w.dmg, reach = 24, cd = 0.55, kind = "sword", n = h, mace = "gurz"}
	if w.mace != null: return {dmg = w.dmg, reach = 20, cd = 0.4, kind = "sword", n = h, mace = "topuz"}
	return {dmg = w.dmg, reach = 22, cd = 0.42, kind = "sword", n = h}

func _silah_yaz() -> void:
	var w := silah_v()
	var h: String = oyun.env.elde() if oyun.env else ""
	oyun.silah_yazi.text = "Elinde: " + (h if h != "" else "boş el") + "  (vuruş %d · menzil %d)" % [int(w.dmg), int(w.reach)]

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(7, 2.5))
	if not oyun.sandalda(): draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)
	if pr_flash > 0.0:
		# savuşturma tuttu: oyuncunun çevresinde açılan ışık halkası
		var k := pr_flash / 0.25
		var rr := 14.0 + (1.0 - k) * 10.0
		draw_set_transform(Vector2(0, -6), 0, Vector2(1, 0.8))
		draw_arc(Vector2.ZERO, rr, 0, TAU, 24, Color(1, 0.94, 0.67, 0.35 + 0.6 * k), 2.0 / 0.9)
		draw_set_transform(Vector2.ZERO)

func _unhandled_input(e: InputEvent) -> void:
	# sol tık her zaman tıklanan yöne vurur (çaprazlar dahil)
	if kilit:
		return
	if oyun.yapi.yerlestiriyor(): return
	if oyun.dokun != null and oyun.dokun.etkin and e is InputEventMouseButton: return   # dokunmatikte vuruş düğmelerle
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed:
			if oyun.pencere_acik(): return
			savustur(); kalkan_kaldir()
		else:
			kalkan = false
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var d: Vector2 = get_global_mouse_position() - (position + Vector2(0, -6))
		var y := d.normalized() if d.length() > 0.5 else bakis
		if not e.pressed:
			if oyun.ozel != null: oyun.ozel.birak(y)
			return
		if oyun.kontrol != null and not oyun.pencere_acik() and not _kavgada(get_global_mouse_position()) and oyun.kontrol.tikla(get_global_mouse_position()): return
		if oyun.ozel != null: oyun.ozel.bas(y)
		else: vur(y)

## kavgadayken sol tık hep vuruştur: imlecin altında canlı ya da 90 px içinde saldırgan varsa yerdeki ot, eşya seçilmez
func _kavgada(w: Vector2) -> bool:
	for a in oyun.canlilari_ver():
		if a.olu >= 0.0 or a.has_meta("evcil"): continue
		if a.position.distance_to(w + Vector2(0, 6)) < float(a.D.r) + 8.0: return true
		if str(a.D.temper) == "saldırgan" and a.position.distance_to(position) < 90.0: return true
	return false

func _process(dt: float) -> void:
	if not sirada.is_empty(): _sirayla(dt)
	if not oyun.gorunus.is_empty() and not is_same(takla_g, oyun.gorunus):      # ilk taklada takılmasın diye sayfası oyun açılırken boyanır
		takla_g = oyun.gorunus; Karakter.takla(takla_g)
	if kombo_t > 0.0:
		kombo_t -= dt
		if kombo_t <= 0.0: kombo = 0
	if bayildi:
		return
	atk_cd -= dt
	duz_t -= dt
	dokunulmaz -= dt
	atilma_cd -= dt
	siyrilma_cd -= dt
	pr_t = maxf(0.0, pr_t - dt); pr_cd = maxf(0.0, pr_cd - dt); pr_brk = maxf(0.0, pr_brk - dt)
	blok_fx = maxf(0.0, blok_fx - dt)
	if pr_flash > 0.0:
		pr_flash = maxf(0.0, pr_flash - dt)
		queue_redraw()
	if not kilit and not oyun.pencere_acik():
		if Input.is_action_just_pressed("savus") and not oyun.balik.e_tutar():
			savustur(); kalkan_kaldir()
	if Input.is_action_just_released("savus"):
		kalkan = false
	if kalkan and not bilir("P0"): kalkan = false
	kirmizi = maxf(0.0, kirmizi - dt)
	yara = maxf(0.0, yara - dt * 2.0)
	if geri_t > 0.0:
		var gt := minf(dt, geri_t)
		geri_t -= dt
		_kay(geri_v * gt)
	var g := Input.get_vector("sol", "sag", "yukari", "asagi", 0.3)
	if g == Vector2.ZERO and oyun.kontrol != null: g = oyun.kontrol.yon()   # tıklanan yere yürüyüş
	if g == Vector2.ZERO and oyun.dokun != null: g = oyun.dokun.yon()   # dokunmatik joystick
	if kilit:
		g = oto
	if Input.is_action_just_pressed("kos_kol"):
		kosu_kol = not kosu_kol
	if g == Vector2.ZERO:
		kosu_kol = false
	if sersem > 0.0:
		sersem -= dt
		g = Vector2.ZERO
	_silah_yaz()
	var tus: bool = not kilit and not oyun.konusma.visible and not oyun.tus_kapali()
	if Input.is_action_just_pressed("vur") and tus:
		if oyun.ozel != null: oyun.ozel.bas(bakis)
		else: vur(bakis)
	if Input.is_action_just_released("vur") and oyun.ozel != null: oyun.ozel.birak()
	if Input.is_action_just_pressed("atil") and tus and not oyun.balik.aktif():
		_atil(g)
	if atil_bek > 0.0:
		atil_bek -= dt
		if atilma <= 0.0 and atilma_cd <= 0.0:
			atil_bek = -1.0
			_atil(atil_yon)
	if bekleyen_vurus > 0.0:
		bekleyen_vurus -= dt
		if atk_cd <= 0.0:
			bekleyen_vurus = -1.0
			vur(bekleyen_yon)
	if atilma > 0.0 and atilma_dur > 0.0:
		atilma_dur -= dt
		g = Vector2.ZERO
	elif atilma > 0.0:
		# atılma: hep aynı mesafe; içindeyken hiçbir şey dokunmaz
		# hız çarpanı 1,7 − 1,4k; kare hızından bağımsız olsun diye yol kesin integralle (F(k) = 1,7k − 0,7k²)
		var k0 := clampf(1.0 - atilma / TAKLA_T, 0.0, 1.0)
		atilma -= dt
		var k1 := clampf(1.0 - atilma / TAKLA_T, 0.0, 1.0)
		_kay(atilma_v * TAKLA_T * ((1.7 * k1 - 0.7 * k1 * k1) - (1.7 * k0 - 0.7 * k0 * k0)))
		if randf() < 0.8:
			oyun.parca(position + Vector2(randf_range(-3, 3), 0), Vector2(-atilma_v.x * 0.08 + randf_range(-5, 5), -6 - randf() * 6), 0.3, Color("#c8b898") if randf() < 0.5 else Color("#a89878"))
		g = Vector2.ZERO
	yuruyor = g != Vector2.ZERO
	var kos_ister: bool = (Input.is_action_pressed("kos") or kosu_kol) and yuruyor and not kilit
	var kos: bool = kos_ister and bilir("K1") and not yorgun and not kalkan and oyun.evcil.binilen == null
	if kos_ister and not bilir("K1"):
		var nw := Time.get_ticks_msec() / 1000.0
		if nw - kosu_uyari > 9.0:
			kosu_uyari = nw
			oyun.env.mesaj("Koşmak için yetenek ağacından Koşu'yu al (kırmızı Savaş ağacının ilk yeteneği, 100 Vio)", true)
	elif kos_ister and yorgun:
		var nw2 := Time.get_ticks_msec() / 1000.0
		if nw2 - kosu_uyari > 2.5:
			kosu_uyari = nw2
			oyun.yazi(position + Vector2(0, -28), "Soluklanıyorsun…", Color("#e8c860"), 9)
	# enerji: koşarken saniyede 18 gider; durunca 0,6 sn sonra dolar (yürürken %60'ı); bitince %30'a dolana kadar yorgun
	if kos and yuruyor:
		st -= 18.0 * (0.5 if oyun.sk("K9") else (0.7 if oyun.sk("K6") else 1.0)) * dt; st_dinlen = 0.0
		if st <= 0.0:
			st = 0.0; yorgun = true; kos = false
			oyun.yazi(position + Vector2(0, -28), "Yoruldun!", Color("#e8c860"), 9)
	else:
		st_dinlen += dt
		if st_dinlen > 0.6:
			st = minf(st_max, st + enerji_dolma() * (0.6 if yuruyor else 1.0) * dt)
	hiz_kip = 0 if not yuruyor else (2 if kos else 1)
	if not bayildi and not oyun.sahne.acik: _etkiler(dt)
	if hp < hp_max and not bayildi and oyun.bolge.doluluk < 1.0:      # gaz ya da sıcak doluyken yara kapanmaz
		hp = minf(hp_max, hp + _hp_yenile() * dt)
		oyun.can_guncelle(hp, hp_max)
	if itme != Vector2.ZERO:
		var iq := itme * minf(1.0, dt * 16.0)
		_kay(iq)
		itme = Vector2.ZERO if itme.length() < 0.5 else itme - iq
	if yorgun and st >= st_max * 0.3: yorgun = false
	oyun.enerji_guncelle(st, st_max, yorgun)
	if yuruyor:
		var n := g.normalized()
		var sp: float = float(V.speed) * oyun.stat("move") * (1.15 if oyun.insa.yolda(position) else 1.0) * minf(1.0, g.length() * 1.15) * (float(V.runMult) if kos else 1.0) * (0.45 if kalkan else 1.0) * (0.6 if atk_cd > 0.2 and str(silah_v().get("mace", "")) == "gurz" else 1.0) * oyun.evcil.hiz() * _camur() * (1.0 + (0.4 if oyun.sk("H7") else (0.3 if oyun.sk("H3") else (0.2 if oyun.sk("H2") else (0.1 if oyun.sk("H1") else 0.0)))))
		_kay(n * sp * dt)
		if savrulus < 0.0: _yon_sec(n)      # savuruş bitene kadar yüz vurduğu yönde kalır
	if oyun.kol != null and oyun.kol.nisan != Vector2.ZERO and not kilit: _yon_sec(oyun.kol.nisan.normalized())      # sağ çubuk: yürürken başka yöne bakar
	if yuruyor:
		var n := g.normalized()
		adim += dt * (1.7 if kos else 1.0)
		if kos and randf() < dt * 14.0:
			var c := Color("#e8d4a0") if oyun.tile_at(position) == 2 else Color("#c8d8a8")
			oyun.parca(position + Vector2(-n.x * 5 + randf_range(-2, 2), 1), Vector2(-n.x * 14, -10 - randf() * 8), 0.35, c)
	# kare: duruş 0; yürürken adımın evresine göre 1–8
	spr.frame = yon * Karakter.KARE + (adim_kare(adim) if yuruyor else 0)
	var a := 1.0
	_takla_ciz()
	_elde_ciz()
	spr.offset = Karakter.OFS + _yaslan() * 2.0
	# gard: çömelir, genişler, darbelere yaslanır (web v124)
	if kalkan and atilma <= 0.0:
		var up := minf(1.0, (Time.get_ticks_msec() / 1000.0 - kalkan_t0) / 0.08)
		spr.scale = Vector2(1.0 + 0.06 * up, 1.0 - 0.12 * up) * 0.5
		spr.position.x = -bakis.x * (1.5 * up + (blok_fx / 0.15) * 2.0)
	else:
		spr.scale = Vector2(0.5, 0.5); spr.position.x = 0.0
	if oyun.gizli != null and oyun.gizli.gorunmez(): a *= 0.18   # Görünmezlik iksiri
	spr.modulate = Color(1, 1 - kirmizi * 2.5, 1 - kirmizi * 2.5, a)
	if savrulus >= 0.0:
		if savrulus_dur > 0.0: savrulus_dur -= dt
		else: savrulus += dt
		if savrulus > savrulus_s: savrulus = -1.0

## yürüyüşün karesi: bir tam adım (iki ayak) 0,5 sn
func adim_kare(a: float) -> int:
	return 1 + int(fposmod(a * 2.0, 1.0) * 8.0) % 8

## web: x ve y ayrı ayrı denenir, engel varsa o eksende durur
func _kay(d: Vector2) -> void:
	var adet_ := ceili(maxf(absf(d.x), absf(d.y)) / 4.0)
	if adet_ > 1:      # uzun itmeler ve atılmalar duvarın, çitin içinden geçmez
		for i in adet_: _kay(d / adet_)
		return
	var h: float = float(V.halfBox)
	if not oyun.engel(Vector2(position.x + d.x, position.y), h):
		position.x += d.x
	if not oyun.engel(Vector2(position.x, position.y + d.y), h):
		position.y += d.y

## 8 yön: çapraz tutulurken çapraz poz; bir eksen açıkça baskın olunca düz poz
func _yon_sec(n: Vector2) -> void:
	var k := int(round(atan2(n.y, n.x) / (PI / 4.0)))  # -4..4; 0 = sağ (E), +y aşağı
	yon = _yon_no(k)
	bakis = Vector2(cos(k * PI / 4.0), sin(k * PI / 4.0))

func _yon_no(k: int) -> int:
	return {0: 2, 1: 1, 2: 0, 3: 7, 4: 6, -4: 6, -3: 5, -2: 4, -1: 3}[k]

## Bataklık çamuru ×0,6 (çizme önler), ayaktan çamur sıçrar
func _camur() -> float:
	if oyun.magara.icinde: return oyun.magara_is.hiz()
	if oyun.evcil.binilen != null or not oyun.camur_mu(position) or oyun.camur_gecmez(): return 1.0
	if randf() < get_process_delta_time() * 8.0: oyun.parca(position + Vector2(randf_range(-3, 3), 1), Vector2(randf_range(-5, 5), -8), 0.3, Color("#4a3a22"))
	if not oyun.camur_dedi:
		oyun.camur_dedi = true
		oyun.env.mesaj("Çamura battın: yavaşlıyorsun. Kamış çizme ya da demir çizme çamurda yavaşlatmaz.")
	return 0.6

func bilir(id: String) -> bool:
	return oyun.yetenekler.has(id) or oyun.ders.gecici(id)

func _uyar(t: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - uyari_t > 4.0:
		uyari_t = now
		oyun.env.mesaj(t, true)

# ------------------------------------------------------------------ eldeki alet (web drawHeld; belge Aletler › Silahların kademe kimliği: yüksek kademe elde daha büyük)
## Kemerden seçilen alet ya da silah sağ elde çizilir (kurulacak yapılar ve yay çizilmez); toplarken o aletle sallanır.
## Kahraman arkasını dönüyorsa alet gövdenin arkasında kalır. Boyu 11 piksel, kademeyle +0/0/1/1/2/3/4.
const ELDE_Z := [0, 0, 1, 1, 2, 3, 4]
var elde_spr: Sprite2D
var _elde_n := ""
var odunc := ""              # görevde ustanın verdiği alet elde görünür (isler.gd: DU6, DU8)

func _elde_ciz() -> void:
	if elde_spr == null:
		elde_spr = Sprite2D.new()
		elde_spr.centered = false
		add_child(elde_spr)
	var h: String = oyun.env.elde()
	var vurur := savrulus >= 0.0 and savrulus_tip != "yumruk"
	if vurur and not oyun.kusanma.silah.has(h): h = str(silah_v().get("n", h))   # yuvadaki silah vururken elde görünür
	if odunc != "": h = odunc
	var gizle: bool = h == "" or atilma > 0.0 or bayildi or oyun.yapi.Y.yapi.has(h) or (oyun.buyu != null and oyun.buyu.YAY.has(h))
	if gizle:
		elde_spr.visible = false
		return
	if h != _elde_n:
		_elde_n = h
		elde_spr.texture = oyun.env.ikon_al(h)
	var tx: Texture2D = elde_spr.texture
	if tx == null:
		elde_spr.visible = false
		return
	var z := 11.0
	if oyun.kademe_k != null:
		var I: Dictionary = oyun.kademe_k.bilgi(h)
		if not I.is_empty(): z += ELDE_Z[int(I.t)]
	var sg := -1.0 if bakis.x < 0.0 else 1.0
	var tk := Time.get_ticks_msec() / 1000.0
	var al: String = str(oyun.toplama.is_.get("alet", "")) if oyun.toplama.is_ is Dictionary else ""
	var sw := sin(tk * 14.0) * 0.9 if str(al) == h else sin(tk * 2.0) * 0.05
	var arka := bakis.y < 0.0 and absf(bakis.x) < 0.01
	elde_spr.show_behind_parent = false
	elde_spr.z_index = -1 if arka else 1
	var k := z / float(tx.get_width())
	elde_spr.position = Vector2(sg * 5.5, -6.0)
	elde_spr.rotation = (-0.5 + sw) * sg
	elde_spr.scale = Vector2(k * sg, k)
	elde_spr.offset = Vector2(-2.0 / k, -float(tx.get_height()))
	if vurur:
		# resimde silahın ucu sağ üsttedir (−45°): ucu savuruşun başını izler
		var k0: float = oyun.vurus.hizli(savrulus / (savrulus_s * 0.6))
		var th := savrulus_yon.angle()
		var ileri := 5.0
		var boy := 1.15
		var yana := Vector2.ZERO
		var g := clampf(savrulus / savrulus_s, 0.0, 1.0)
		match savrulus_b:
			"durt", "uzun":
				ileri = 2.0 + (11.0 if savrulus_b == "durt" else 15.0) * sin(minf(1.0, g + 0.2) * PI)
				if savrulus_b == "durt": yana = savrulus_yon.orthogonal() * 3.5 * savrulus_ters * (1.0 - g)
			"capraz": th += lerpf(-1.1, 1.1, 1.0 - absf(minf(1.0, g * 1.25) * 2.0 - 1.0)) * savrulus_ters
			"tepe":
				# tepeden iner: önce göğe kalkar (sana yaklaşır gibi büyür), sonra önüne çakılır
				th += lerpf(-1.7, 0.1, minf(1.0, g * g * 2.4)) * savrulus_ters
				boy = 1.15 + 0.4 * sin(minf(1.0, g * 1.6) * PI)
			_: th += lerpf(savrulus_ac.x, savrulus_ac.y, k0) * savrulus_ters
		elde_spr.scale = Vector2(k, k) * boy
		elde_spr.rotation = th + PI / 4.0
		elde_spr.position = Vector2(0, -6) + Vector2(cos(th), sin(th) * 0.8) * ileri + yana
		elde_spr.z_index = -1 if sin(th) < -0.5 else 1
	elde_spr.modulate = spr.modulate * (1.0 + 1.6 * oyun.ozel.parilti()) if oyun.ozel != null else spr.modulate
	elde_spr.modulate.a = spr.modulate.a
	elde_spr.visible = spr.visible

# ------------------------------------------------------------------ takla (8 yön × 8 kare, oyuncunun kendi modelinden; Karakter.takla)
const TAKLA_T := 0.46
const TAKLA_D := 50.0
var takla_spr: Sprite2D
var takla_iz: Sprite2D
var takla_yon := 0
var takla_g: Dictionary = {}

func _takla_kur() -> void:
	for i in 2:
		var s := Sprite2D.new()
		s.texture = Karakter.takla(oyun.gorunus)
		s.hframes = Karakter.TKARE; s.vframes = 8
		s.material = Karakter.denge()
		s.centered = false
		s.scale = Vector2(0.5, 0.5)
		s.offset = Vector2(-Karakter.TW / 2.0, Karakter.OFS.y)
		s.visible = false
		add_child(s)
		if i == 0: takla_spr = s
		else: takla_iz = s; s.modulate.a = 0.35; s.show_behind_parent = false
	move_child(takla_iz, spr.get_index())

func _takla_poz(s: Sprite2D, st: int, ofs: Vector2) -> void:
	s.frame = takla_yon * Karakter.TKARE + st
	s.position = ofs
	s.visible = true

func _takla_ciz() -> void:
	if takla_spr == null: _takla_kur()
	if atilma <= 0.0:
		takla_spr.visible = false; takla_iz.visible = false; spr.visible = true
		return
	spr.visible = false
	var st := clampi(int(floor((1.0 - atilma / TAKLA_T) * Karakter.TKARE)), 0, Karakter.TKARE - 1)
	_takla_poz(takla_spr, st, Vector2.ZERO)
	if st > 0: _takla_poz(takla_iz, st - 1, -atilma_v * 0.04)
	else: takla_iz.visible = false
	var g := 0.18 if (oyun.gizli != null and oyun.gizli.gorunmez()) else 1.0
	takla_spr.modulate = Color(1, 1, 1, g)
	takla_iz.modulate = Color(1, 1, 1, 0.35 * g)

func _atil(g: Vector2) -> void:
	if sersem > 0.0 or bayildi: return
	if atilma > 0.0 or atilma_cd > 0.0:
		atil_bek = 0.22; atil_yon = g
		return
	if oyun.ders.atil_engel() or oyun.yapi.yerlestiriyor(): return
	if not bilir("S1"):
		_uyar("Atılmayı henüz bilmiyorsun: Savaşçı Börü ücretsiz öğretir, onunla konuş.")
		return
	var dc := 5.0 if oyun.sk("S4") else (7.0 if oyun.sk("S3") else (9.0 if oyun.sk("S2") else 14.0))
	if str(silah_v().get("mace", "")) == "topuz": dc *= 0.7   # topuz: taklanın enerjisi %30 az
	if st < dc:
		oyun.yazi(position + Vector2(0, -28), "Yorgunsun", Color("#e8c860"), 9)
		return
	st -= dc; st_dinlen = 0.0
	kalkan = false
	var d := g.normalized() if g != Vector2.ZERO else bakis
	if g == Vector2.ZERO and oyun.ders.acik:
		d = oyun.ders.yana_yon(d)
	son_atilma = Time.get_ticks_msec() / 1000.0
	# web v113-roll: takla 0,46 sn, her yöne 50 piksel (Usta takla S5 ×1,25); hız başta 1,7 kat, sonda 0,3 kat
	atilma = TAKLA_T
	takla_yon = _yon_no(int(round(atan2(d.y, d.x) / (PI / 4.0))))
	for s in [takla_spr, takla_iz]:
		if s != null: s.texture = Karakter.takla(oyun.gorunus)      # görünüş değişmiş olabilir
	atilma_v = d * (TAKLA_D / TAKLA_T) * (1.25 if oyun.sk("S5") else 1.0)
	atilma_cd = TAKLA_T + (0.16 if oyun.sk("S4") else (0.2 if oyun.sk("S3") else (0.24 if oyun.sk("S2") else 0.3)))      # bekleme taklanın bitişinden sayılır

func vur(d: Vector2) -> void:
	if bayildi or atilma > 0.0:
		return
	var mz = oyun.env.elde()
	if (str(mz) == "Duman fişeği" or str(mz) == "Duman tütsüsü") and oyun.kamp != null:
		if atk_cd <= 0.0:
			atk_cd = 0.6
			oyun.kamp.duman(str(mz))
		return
	if str(mz) == "Kamp ateşi" and oyun.kamp != null:
		if atk_cd <= 0.0:
			atk_cd = 0.4
			oyun.kamp.yak()
		return
	if oyun.ses != null and oyun.ses.alet_mi(mz):
		if atk_cd <= 0.0:
			atk_cd = oyun.ses.alet_ara(str(mz))
			oyun.ses.alet_cal(str(mz))
		return
	if oyun.evcil.binilen != null:
		oyun.evcil.in_()
		return
	if oyun.buyu != null and oyun.buyu.asa_mi(oyun.env.elde()):
		if not kalkan and sersem <= 0.0:
			if d != Vector2.ZERO: _yon_sec(d); oyun.buyu.nisan_yon = d      # tıklanan yöne atar
			oyun.buyu.at()
		return
	var w := silah_v()
	if oyun.env.elde() == "" and atk_cd <= 0.0 and oyun.gizli != null: oyun.gizli.yumruk()
	if atk_cd > 0.0:
		bekleyen_vurus = 0.8
		bekleyen_yon = d
		return
	if kalkan or sersem > 0.0:
		return
	# her vuruş enerji ister (web P4K: yumruk 4, kılıç 8, mızrak 9, balta ve öteki aletler 10)
	var kt: String = str(w.get("kind", ""))
	var cost := 4.0 if kt == "" else (8.0 if kt == "sword" else (7.0 if kt == "hunt" else 10.0))
	if yorgun or st < cost:
		yorgun = true
		atk_cd = 0.35
		oyun.yazi(position + Vector2(0, -28), "Nefesin kesildi!", Color("#9ad8ff"), 9)
		if not vurus_uyari:
			vurus_uyari = true
			oyun.env.mesaj("Her vuruş enerji (yeşil çubuk) harcar. Biraz geri çekil, nefeslen; enerji dolunca yine vur.")
		return
	st -= cost; st_dinlen = 0.0
	if oyun.ses != null: oyun.ses.cal("swing", 0.6, randf_range(0.94, 1.04) * [1.08, 0.9, 1.0][duz_i])
	if oyun.kademe_k != null: oyun.kademe_k.savur(str(w.get("n", "")))
	atk_cd = float(w.cd) * oyun.guc.hiz()
	if d != Vector2.ZERO:
		_yon_sec(d)
	var f := d.normalized() if d != Vector2.ZERO else bakis   # silah tam nişan alınan yöne savrulur
	duz_i = 0 if duz_t <= 0.0 else (duz_i + 1) % 3
	duz_t = float(w.cd) + 0.7
	_savur(w, f, _bicim(w, duz_i))
	if str(w.get("n", "")) == "Işın kılıcı":
		var a0 := atan2(f.y, f.x)
		for k in 10:
			var a := a0 + (k / 9.0 - 0.5) * 1.6
			oyun.parca(position + Vector2(cos(a) * 22.0, -8.0 + sin(a) * 18.0), Vector2(cos(a), sin(a)) * 30.0, 0.22, Color("#7af0ff") if k % 2 else Color("#e8ffff"))
	if w.get("torch", false): oyun.mesale.asinma()
	var dm := int(round(float(w.dmg) * oyun.stat("dmg") * (1.55 if oyun.sk("W4") else (1.4 if oyun.sk("W3") else (1.25 if oyun.sk("W2") else (1.1 if oyun.sk("W1") else 1.0))))))
	if str(w.get("mace", "")) == "topuz": dm = int(round(dm * (1.0 + 0.1 * mini(kombo, 6))))
	var L := _degenler(w, f)
	if L.is_empty(): return
	oyun.ult_ekle(1.5)
	for i in L.size():
		var x: Dictionary = L[i]
		x.w = w
		x.dm = maxi(1, int(round(dm * float(x.pay))))
		x.t = 0.03 * i
		if i == 0: _carp(x)
		else: sirada.append(x)
	if savrulus_tip == "yumruk" and KIRPI.has(L[0].a.tur): _kirpi_batti()

## savuruşun değdiği canlılar, değiş sırasıyla (belge Sistemler › Vuruş ne zaman değer): ilki nişan alınandır, tam hasar alır.
## Savrulan silahta yayın içindeki öbürleri de %60 alır (27 Aralık 2026, Boğaç); mızrak, topuz ve yumruk yalnız ilkine vurur.
const YAY_YARIM := 1.35   # ~77°
var sirada: Array = []    # silahın birazdan değeceği öbür canlılar

func _degenler(w: Dictionary, f: Vector2) -> Array:
	var C := position + Vector2(0, -6)
	var R := float(w.reach)
	var ilk = null
	var en := 1e9
	var yayda := []
	for a in oyun.canlilari_ver():
		var e: Vector2 = a.en_yakin(C) - C
		var uz := e.length()
		if uz > R + 8.0 or duvarda(a): continue
		var degdi: bool = a.yay_deger(C, f, YAY_YARIM, R + 8.0)
		# yayın dışında kalan ama gövdeye yapışık ya da yanı başındaki canlı da nişan alınabilir
		if not degdi and uz > 6.0 and (uz > R + 3.0 or absf(f.angle_to(e)) > 1.66): continue
		var g: Vector2 = a.govde() - C
		var on := f.dot(g.normalized()) if g.length() > 0.5 else 1.0
		var puan := uz + (0.0 if a.cizgi_deger(C, f, 1.0, R + 8.0) else 4.0 + 40.0 * (1.0 - on))
		if puan < en:
			en = puan; ilk = a
		if degdi and on > -0.1: yayda.append([a, f.angle_to(g) * savrulus_ters])
	if ilk == null: return []
	var L := [{a = ilk, pay = 1.0, cevre = false}]
	var mc: String = str(w.get("mace", ""))
	if savrulus_tip != "yay" or mc == "topuz": return L
	yayda.sort_custom(func(x, y): return x[1] < y[1])
	for x in yayda:
		if x[0] != ilk: L.append({a = x[0], pay = 0.6, cevre = false})
	if mc == "gurz":
		# savaş çekici çarptığı yere de vurur: 36 px içindekiler hasarın yarısını daha alır, en çok tam hasar
		for b in oyun.canlilari_ver():
			if b == ilk or b.position.distance_to(ilk.position) >= 36.0 or duvarda(b): continue
			var v = null
			for x in L:
				if x.a == b: v = x
			if v != null: v.pay = minf(1.0, float(v.pay) + 0.5)
			else: L.append({a = b, pay = 0.5, cevre = true})
	return L

func duvarda(a) -> bool:
	return oyun.magara != null and oyun.magara.duvar_arada(position, a.position)

## darbe bir canlıya iner (cevre: savaş çekicinin çevre hasarı; kritik, etki ve sersemletme sayacı işlemez)
func _carp(x: Dictionary) -> void:
	var a = x.a
	if not is_instance_valid(a) or a.olu >= 0.0: return
	var w: Dictionary = x.w
	var n: String = str(w.get("n", ""))
	var yon: Vector2 = (a.position + Vector2(0, 6.0 - minf(8.0, float(a.D.r))) - position).normalized()
	a.vuruldu(int(x.dm) if x.cevre else int(oyun.kritik(oyun.guc.darbe(int(x.dm)), n, a)), yon)
	if x.cevre: return
	if oyun.kademe_k != null:
		var p: Vector2 = position + Vector2(0, -6) + (a.position - position) * 0.6
		var KI: Dictionary = oyun.kademe_k.bilgi(n)
		if float(x.t) <= 0.0 and float(x.pay) >= 1.0: oyun.kademe_k.isabet(n, p, int(x.dm))
		elif not KI.is_empty(): oyun.kademe_k.patla(int(KI.t), p)
	if w.get("torch", false): a.mesale_yak(str(oyun.mesale.elde()))
	_silah_etki(w, a, 0.0, float(x.pay))
	match str(w.get("mace", "")):
		"gurz": _gurz(a)
		"topuz": _topuz(a, int(x.dm))

func _sirayla(dt: float) -> void:
	for x in sirada: x.t -= dt
	var L := sirada.filter(func(y): return y.t <= 0.0)
	sirada = sirada.filter(func(y): return y.t > 0.0)
	for x in L: _carp(x)

## kirpiye çıplak elle vurmak 3 can yakar (belge Can ve hasar)
const KIRPI := ["Dikenli kirpi", "Oklu kirpi"]

func _kirpi_batti() -> void:
	isirildi(3, position, null, "", 0.0)
	if oyun.kuzen.tanis.has("bildi_kirpi") or oyun.sakin(): return
	oyun.kuzen.tanis["bildi_kirpi"] = true
	oyun.balon("Ah! Dikenleri batıyor!", 3.0)
	oyun.env.mesaj("Kirpiye çıplak elle vurma: eline bir silah ya da alet al.", true)

## Alevli / Zehirli / Keskin silah: yakın isabette (70 px) etkisi (taban: silahın tablo hasarı × (1 + 0,03 × (seviye − 1)))
func _silah_etki(w: Dictionary, a, dist: float, pay: float = 1.0) -> void:
	var n: String = str(w.get("n", ""))
	if dist > 70.0 or n == "": return
	var k := "yanık" if n.begins_with("Alevli ") else ("zehir" if n.begins_with("Zehirli ") else ("kanama" if n.begins_with("Keskin ") else ""))
	if k != "": a.etki_ver(k, float(w.dmg) * (1.0 + 0.03 * (oyun.env.sv - 1)) * pay)

# ------------------------------------------------------------------ savaş çekici ve topuzun kuralları (belge Silahlar › Silahların karakteri)
var kombo := 0
var kombo_t := 0.0
var bildi := {}

func _ilk_bildir(mc: String) -> void:
	if bildi.has(mc) or oyun.kuzen.tanis.has("bildi_" + mc): return
	bildi[mc] = true; oyun.kuzen.tanis["bildi_" + mc] = true
	if mc == "gurz": oyun.env.mesaj("Savaş çekici: çarptığı yerin çevresine de vurur, 3 isabette sersemletir, iki kat iter; savururken yavaş yürürsün ama daha az hasar alırsın.")
	else: oyun.env.mesaj("Topuz: hızlı isabetler kombo yapar (her biri +%10, en çok +%60), her 5. isabette kıvılcım sıçrar; vururken yavaşlamazsın.")

## savaş çekici: 3 sn içinde 3 isabet 1 sn sersemletir (Reis 0,5; her canlının sayacı ayrı); geri itme iki kat. Çevre hasarı _degenler'de
func _gurz(a) -> void:
	_ilk_bildir("gurz")
	if not a.kb.is_empty(): a.kb.v *= 2.0 if not a.boss else 1.0
	for k in 8: oyun.parca(a.position + Vector2(randf_range(-10, 10), 0), Vector2(randf_range(-40, 40), -20 - randf() * 30), 0.4, Color("#8a7a60") if k % 2 else Color("#c8b898"))
	var now := Time.get_ticks_msec() / 1000.0
	var L: Array = a.get_meta("gz", [])
	L = L.filter(func(x): return now - float(x) < 3.0)
	L.append(now)
	if L.size() >= 3:
		a.sersem = maxf(a.sersem, 0.5 if a.boss else 1.0)
		L = []
	a.set_meta("gz", L)

## topuz: kombo sayacı (1,2 sn), her 5. isabette en yakın başka düşmana (120 px) kıvılcım ×0,8; geri itme yarı
func _topuz(a, dm: int) -> void:
	_ilk_bildir("topuz")
	if not a.kb.is_empty(): a.kb.v *= 0.5
	kombo += 1
	kombo_t = 1.2
	if kombo >= 2: oyun.yazi(position + Vector2(0, -36), "Kombo ×%d" % mini(kombo, 6), Color("#ffd060"), 9)
	for k in 6: oyun.parca(a.position + Vector2(0, -6), Vector2(randf_range(-50, 50), randf_range(-50, 20)), 0.25, Color("#fff2b0") if k % 2 else Color("#9ad8ff"))
	if kombo % 5 == 0:
		var en = null
		var bd := 120.0
		for b in oyun.canlilari_ver():
			if b == a or b.olu >= 0.0: continue
			var d: float = b.position.distance_to(a.position)
			if d < bd:
				bd = d; en = b
		if en != null:
			en.vuruldu(maxi(1, int(round(dm * 0.8))), (en.position - a.position).normalized())
			for k in 8: oyun.parca(a.position.lerp(en.position, k / 7.0) + Vector2(0, -6), Vector2.ZERO, 0.25, Color("#bfe8ff"))

## her silahın düz vuruşunun üç hareketi (belge Dövüş › Üç hareket, 1 Ocak 2027, Boğaç); hasar, hız ve değdiği yer aynıdır
const BICIM := {"sword": ["yay", "yay", "capraz"], "axe": ["yay", "tepe", "genis"], "gurz": ["genis", "yay", "tepe"], "topuz": ["yay", "durt", "yay"],
	"spear": ["durt", "durt", "uzun"], "torch": ["yay", "yay", "genis"], "fist": ["yumruk", "yumruk", "kanca"]}
func _bicim(w: Dictionary, i: int) -> String:
	var k := str(w.get("mace", ""))
	if k == "":
		match str(w.get("kind", "")):
			"hunt": k = "spear"
			"sword": k = "sword"
			"": k = "torch" if w.get("torch", false) else "fist"
			_: k = "axe"
	return BICIM[k][i]

## savuruş başlar: silahın izi (kademe renginde) ve hareketi
func _savur(w: Dictionary, f: Vector2, bicim := "") -> void:
	var kt: String = str(w.get("kind", ""))
	var agir: bool = kt == "axe" or str(w.get("mace", "")) == "gurz"
	savrulus = 0.03   # darbe basışla aynı anda değer: silah yolun başını almış olur
	savrulus_yon = f
	savrulus_r = float(w.reach) + 8.0   # iz, vuruşun değdiği yere kadar çizilir
	savrulus_ters = -savrulus_ters
	savrulus_dur = 0.0
	savrulus_tip = "saplama" if kt == "hunt" else ("yumruk" if kt == "" and not w.get("torch", false) else "yay")
	savrulus_s = minf(float(w.cd) * 0.8, 0.28 if agir else (0.16 if savrulus_tip == "yumruk" else 0.21))
	savrulus_ac = Vector2(-0.95, 0.8) if str(w.get("mace", "")) == "topuz" else Vector2(-1.45, 1.25)   # topuz tek hedefe: dar yay
	var renk := Color("#ff9a3a") if w.get("torch", false) else Color("#e8f0ff")
	if str(w.get("n", "")) == "Işın kılıcı": renk = Color("#7af0ff")
	elif oyun.kademe_k != null:
		var I: Dictionary = oyun.kademe_k.bilgi(str(w.get("n", "")))
		if not I.is_empty(): renk = Color(oyun.kademe_k.RGB[int(I.t)])
	var C := position + Vector2(0, -6)
	var a := f.angle()
	savrulus_b = bicim if bicim != "" else {"saplama": "durt", "yumruk": "yumruk"}.get(savrulus_tip, "yay")
	if savrulus_b == "tepe" and absf(f.x) > 0.3: savrulus_ters = 1.0 if f.x > 0.0 else -1.0      # hep yukarıdan iner
	var V = oyun.vurus
	var ts := savrulus_ters
	var kal := 11.0 if agir else 9.0
	match savrulus_b:
		"durt": V.cizgi(C + f * 6.0 + f.orthogonal() * 3.5 * ts, (f * (savrulus_r - 6.0) - f.orthogonal() * 3.5 * ts).normalized(), savrulus_r - 6.0, 5.0, 0.12, renk)
		"uzun":
			V.cizgi(C + f * 4.0, f, savrulus_r - 4.0, 9.0, 0.16, renk)
			for y in [1.0, -1.0]: V.cizgi(C + f * (savrulus_r - 16.0), f.rotated(2.5 * y), 11.0, 3.0, 0.14, renk)
		"yumruk": V.yay(C, a - 0.7 * ts, a + 0.5 * ts, savrulus_r * 0.7, 3.0, 0.08, renk)
		"kanca": V.yay(C, a + 1.3 * ts, a - 0.5 * ts, savrulus_r * 0.8, 6.0, 0.12, renk)
		"capraz":
			savrulus_s *= 1.25
			V.yay(C, a - 1.1 * ts, a + 1.1 * ts, savrulus_r, 6.0, savrulus_s * 0.38, renk)
			V.yay(C, a + 1.1 * ts, a - 1.1 * ts, savrulus_r - 2.0, 6.0, savrulus_s * 0.38, renk, savrulus_s * 0.4)
		"genis":
			savrulus_ac = Vector2(-2.3, 1.35)
			V.yay(C, a + savrulus_ac.x * ts, a + savrulus_ac.y * ts, savrulus_r, kal + 2.0, savrulus_s * 0.6, renk)
		"tepe":
			V.yay(C, a - 1.0 * ts, a + 0.1 * ts, savrulus_r, kal + 5.0, savrulus_s * 0.5, renk)
			V.toz(C + f * (savrulus_r - 4.0) + Vector2(0, 6), 11.0 if str(w.get("mace", "")) == "gurz" else 6.0)
		_: V.yay(C, a + savrulus_ac.x * ts, a + savrulus_ac.y * ts, savrulus_r, kal, savrulus_s * 0.6, renk)

## vuruşa yaslanma: 3 piksel ileri, sonra geri
func _yaslan() -> Vector2:
	if savrulus < 0.0: return Vector2.ZERO
	return savrulus_yon * 3.0 * sin(minf(1.0, savrulus / savrulus_s + 0.12) * PI)

## savuşturma: 0,2 sn'lik pencere açar (web doParry)
func savustur() -> void:
	if bayildi or kilit or sersem > 0.0:
		return
	if not bilir("P0"):
		if not oyun.ders.acik:
			_uyar("Savuşturmayı henüz bilmiyorsun: Savaşçı Börü öğretir, onunla konuş.")
		return
	if pr_cd > 0.0:
		return
	if yorgun or st < 5.0:
		oyun.yazi(position + Vector2(0, -28), "Nefesin kesildi!", Color("#9ad8ff"), 9)
		pr_cd = 0.3
		return
	st -= 5.0; st_dinlen = 0.0
	pr_t = 0.2 * (1.6 if oyun.sk("V2") else (1.3 if oyun.sk("V1") else 1.0)); pr_cd = 0.6

func kalkan_kaldir() -> void:
	if not bilir("P0") or pr_brk > 0.0 or sersem > 0.0 or bayildi or kilit:
		return
	kalkan = true
	kalkan_t0 = Time.get_ticks_msec() / 1000.0

## darbe pencerede geldi: geri çevrilir (web parried)
func savusturdu(a = null) -> void:
	pr_n += 1
	if oyun.ses != null: oyun.ses.cal("clank")
	oyun.ult_ekle(10.0)
	pr_flash = 0.25
	pr_cd = minf(pr_cd, 0.15)
	oyun.guc.savusturdu()
	st = minf(st_max, st + 6.0)
	dokunulmaz = maxf(dokunulmaz, 0.3)
	if a != null and is_instance_valid(a):
		var dv: Vector2 = (a.position - position)
		var dn := dv.normalized() if dv.length() > 0.5 else bakis
		a.savusturuldu(dn)
		var ix := position + Vector2(dn.x * 10.0, -6.0 + dn.y * 8.0)
		for i in 22:
			var an := randf() * TAU
			var sp := 40.0 + randf() * 90.0
			oyun.parca(ix, Vector2(cos(an) * sp, sin(an) * sp - 20.0), 0.25 + randf() * 0.3, Color("#9ad8ff") if i % 3 == 0 else Color("#fff2b0"))
	oyun.yazi(position + Vector2(0, -28), "Savuşturuldu!", Color("#9ad8ff"), 9)
	queue_redraw()

## bir saldırının içinden taklayla geçti (web p4Perfect): yazı, enerji, kısacık donma
func _siyrildi() -> void:
	if siyrilma_cd > 0.0: return
	siyrilma_cd = 0.8
	atilma_dur = 0.04
	st = minf(st_max, st + (8.0 if oyun.sk("V3") else 4.0))
	oyun.yazi(position + Vector2(0, -28), "Sıyrıldın!", Color("#9ad8ff"), 9)
	oyun.guc.siyrildi()

## web biteHit / hurt: atılırken ya da az önce ısırıldıysa dokunmaz; ısırık oyuncuyu 10 px iter.
## renk boş değilse bu bir canlının darbesidir (n beyaz, y sarı, r kırmızı): pencere açıksa savuşturulur, gardda yumuşar.
func isirildi(dmg: int, from: Vector2, a = null, renk: String = "", koru: float = 0.7) -> void:
	if oyun.sahne.acik: return   # sahnede oyuncu kilitlidir, darbe işlemez
	if atilma > 0.0 and renk != "" and not bayildi and not oyun.sakin():
		_siyrildi()
		return
	if atilma > 0.0 or dokunulmaz > 0.0 or bayildi or oyun.sakin():
		return
	oyun.balik.isirik()
	if oyun.isler != null: oyun.isler.darbe()
	if renk != "" and pr_t > 0.0 and renk != "r":
		savusturdu(a)
		return
	if oyun.ses != null: oyun.ses.cal("ouch", 0.8)
	if renk != "" and oyun.evcil.binilen != null:
		oyun.evcil.binek_vuruldu(dmg)
		dokunulmaz = koru
		return
	var n := float(dmg)
	if renk != "" and kalkan and pr_brk <= 0.0:
		n *= float(BLK.get(renk, 0.35))
		blok_fx = 0.15
		var aa := atan2(bakis.y, bakis.x)
		for i in 8:
			var tt := aa + (randf() - 0.5) * 1.6
			var sp := 30.0 + randf() * 50.0
			oyun.parca(position + Vector2(cos(aa) * 9.0, -7.0 + sin(aa) * 6.0), Vector2(cos(tt) * sp, sin(tt) * sp - 10.0), 0.22, Color("#e8e8f0") if i % 2 else Color("#fff2b0"))
		st -= 6.0 + n * 0.4; st_dinlen = 0.0
		if st <= 0.0:
			st = 0.0; kalkan = false; pr_brk = 1.0; sersem = maxf(sersem, 0.5)
			oyun.yazi(position + Vector2(0, -34), "Kalkan düştü!", Color("#ff9a6a"), 9)
	# Son nefes: canın dörtte birinin altındayken fiziksel darbe %25 daha az
	if renk != "" and oyun.sk("D8") and hp < hp_max * 0.25: n *= 0.75
	n *= oyun.hasar_kat() * oyun.guc.korur()
	if renk != "": n *= oyun.zirh_carpan()
	else: n *= deri_carpani()
	if renk != "" and atk_cd > 0.2 and str(silah_v().get("mace", "")) == "gurz": n *= 0.75   # savaş çekici: sağlam duruş
	kombo = 0
	dmg = maxi(1, int(round(n)))
	Ayarlar.titret(float(dmg) / maxf(1.0, hp_max) * 4.0)
	if oyun.arena != null and not oyun.arena.gercek:
		# arena: hasar ölçülür, can gitmez
		oyun.arena.aldi(dmg)
		dokunulmaz = koru
		kirmizi = 0.25
		oyun.yazi(position + Vector2(0, -24), "-%d" % dmg, Color("#ff6a5a"), 9)
		return
	dokunulmaz = koru
	hp = maxf(0.0, hp - dmg)
	oyun.guc.can_dustu()
	kirmizi = 0.25
	oyun.yazi(position + Vector2(0, -24), "-%d" % dmg, Color("#ff6a5a"), 9)
	oyun.can_guncelle(hp, hp_max)
	var it := (position - from).normalized() * 10.0
	geri_v = it / 0.1; geri_t = 0.1
	yara = 1.0
	oyun.vurus.oyuncuya(position, it.normalized())
	if hp <= 0.0:
		_bayil()

func etki_ekle(k: String, dps: float, sure: float) -> void:
	if oyun.sakin(): return
	if not ETKI.has(k): return
	var S = oyun
	var res := 0.4 if S.sk("D14") else (0.6 if (k == "zehir" and S.sk("D3")) or (k == "yanık" and S.sk("D4")) or (k == "kanama" and S.sk("D6")) else 1.0)
	dps *= minf(1.0, oyun.hasar_kat()) * 0.65 * res * (1.0 - oyun.direnc(k)) * (1.0 - (1.0 - oyun.zirh_carpan()) / 2.0)
	if oyun.yemek != null: dps *= (0.0 if k == "zehir" and oyun.yemek.var_mi("panzehir") else 1.0) * (0.3 if k == "yanık" and oyun.yemek.var_mi("ateşsiz") else 1.0) * (0.4 if k == "kanama" and oyun.yemek.var_mi("pıhtı") else 1.0)
	sure *= 1.6 * (0.5 if S.sk("D9") else 1.0)
	if dps <= 0.05: return
	if etkiler.has(k):
		etkiler[k].t = maxf(etkiler[k].t, sure)
		etkiler[k].dps = maxf(etkiler[k].dps, dps)
	else:
		etkiler[k] = {t = sure, dps = dps, acc = 0.0}
	if not etki_gorulen.has(k):
		etki_gorulen[k] = true
		oyun.env.mesaj("Zehirlendin! Bir süre can yakar, sonra geçer. Yemek yiyip canını doldur; kırmızı \"!\" gördüğünde yana atıl ya da uzaklaş." if k == "zehir" else "%s! Bir süre can yakar, sonra geçer." % ETKI[k][0], true)

func _etkiler(dt: float) -> void:
	var yaz: Array = oyun.guc.yazilar() + oyun.bolge.yazilar() + oyun.magara_is.yazilar() + oyun.gemi_sav.yazilar()
	if etkiler.is_empty():
		oyun.etki_yazi.text = "  ".join(yaz)
		return
	for k in etkiler.keys():
		var f: Dictionary = etkiler[k]
		var dm: float = f.dps * dt * oyun.guc.korur()
		hp -= dm
		f.acc += dm
		f.t -= dt
		var c := Color(ETKI[k][1])
		if f.acc >= 2.0:
			oyun.yazi(position + Vector2(randf_range(-4, 4), -20), "-%d" % int(f.acc), c, 8)
			f.acc -= floorf(f.acc)
		if randf() < dt * 6.0: oyun.parca(position + Vector2(randf_range(-4, 4), -8), Vector2(0, -14), 0.4, c)
		if f.t <= 0.0: etkiler.erase(k)
		else: yaz.append("[color=%s]%s %s %d sn[/color]" % [ETKI[k][1], ETKI[k][2], ETKI[k][0], ceili(f.t)])
	oyun.etki_yazi.text = "  ".join(yaz)
	oyun.can_guncelle(hp, hp_max)
	oyun.guc.can_dustu()
	if hp <= 0.0:
		hp = 0.0
		etkiler.clear()
		oyun.etki_yazi.text = ""
		_bayil()

func _bayil() -> void:
	oyun.bayil("")

## sahnede karakter konuştuğu kişiye döner
func bak(d: Vector2) -> void:
	if d.length() > 0.1:
		_yon_sec(d.normalized())
		bakis = d.normalized()
