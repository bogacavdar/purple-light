## Bir canlı: web tickAnimals / drawAnimal (ART yolu). Tavşan (zararsız) yaklaşınca kaçar; Kurt (saldırgan) görünce kovalar,
## önünde durur, "!" ile hazırlanıp atılır ve ısırır. Resim v436cayir'den: kare 0 duruş, 1–4 yürüyüş, 5 hamle; sağa bakar, sola giderken aynalanır.
extends Node2D

var oyun
var tur := ""
var D: Dictionary
var spr: Sprite2D
var mat: ShaderMaterial

var hp := 1.0
var st := "wander"
var t := 0.0
var dir := Vector2.ZERO
var step := 0.0
var face := 1
var mad := false
var flash := 0.0
var dondu := 0.0       # darbe donması
var ezil := 0.0        # vurulunca ezilip esneme (1 → 0)
var ezil_yon := 1.0
var hp_g := -1.0       # can çubuğunda geriden eriyen pay
var tozlandi := false
var atk := 0.0
var wind := 0.0          # saldırıya hazırlığın kalanı
var wind_s := 0.3        # hazırlığın bütün süresi (işaret buna göre dolar)
var lunge := {}
var kb := {}
var hedef := Vector2.ZERO
var olu := -1.0

var tur_k := ""        # mağara canlıları: "w" önden yarasa, "t" üstten kertenkele/örümcek (web v436cayir)
var boss := false
var cvb := false        # mağaranın boss'u (yan görev çağırır)
var sef = null           # boss'un kendi dövüşü (sef_kralice.gd)
var etkiler := {}        # silah ve ok etkileri: yanık, zehir, kanama (web weapon fx) → {t, n, dps, kat}
var imza := {}          # imza hamlesi (belge İmza hamleleri ve sürü taktiği): {tip, faz, t, ...}
var imza_t := 3.0
# hayvanların tutumu (belge Sistemler › Hayvanların tutumu, 13 Kasım 2026, Boğaç)
var fark := -1.0        # "?" ile durup bakıyor
var uyari := -1.0       # nötrün "!" uyarısı
var kacis := -1.0       # yaralıyken kaçış süresi
var kacis_g := 0.0
var kac_sans := -1      # -1 belirlenmedi, 0 kaçmaz, 1 kaçar, 2 kaçtı
var son_vur := -100.0   # son vurulduğu an (güçlüden çekinme 20 sn bozulur)
var av = null           # avcı: kovaladığı av
var av_t := 0.0
var av_ara := 0.0
var yeme_t := 0.0
var avci = null         # av: peşindeki avcı
var yavas := 0.0        # Bola: %35 hızla yürür
var donuk := 0.0        # Buz asası: donmuşken kıpırdamaz (web a.frz)
var sersem := 0.0       # savuşturulunca sersemler (web a.stun)
var renk := "n"         # saldırının rengi: n beyaz, y sarı (×1,4), r kırmızı (×1,7, savuşturulamaz)
var ders := false       # Börü'nün ders kereviti: dersi ders.gd yürütür, hasar almaz
var ders_yuru := false
var ogr := false        # öğreticide Börü'nün yumruk kereviti: saldırmaz, kaçmaz
const MUL := {"n": 1.0, "y": 1.4, "r": 1.7}
const RENK := {"n": Color("#ffffff"), "y": Color("#ffd028"), "r": Color("#ff3a2a")}
const AGIR := ["Timsah", "Yaban öküzü", "Kara ejder", "Mağara ayısı", "Hurda devi", "Büyük golem", "Lav golemi", "Kızıl ejder", "Gölge muhafız", "Gök bekçisi", "Kristal golem", "Kristal golemcik", "Devriye robotu", "Yavru ejder", "Bataklık kurdu", "Kül kurdu", "Gölge kurdu", "Kristal geyik"]

## web v110 roll: saldırının rengi
func _zar() -> String:
	if D.get("ranged", false): return "n"
	var r := randf()
	if ders: return "y" if r < 0.25 else "n"
	if boss: return "r" if r < 0.3 else ("y" if r < 0.65 else "n")
	if AGIR.has(tur) or float(D.hp) >= 300.0: return "r" if r < 0.2 else ("y" if r < 0.5 else "n")
	if float(D.dmg) >= 8.0 and float(D.hp) >= 35.0: return "y" if r < 0.3 else "n"
	return "n"

## savuşturuldu: sersemler, geri savrulur (web parried)
func savusturuldu(yon: Vector2) -> void:
	sersem = 1.1 if boss else 1.6
	set_meta("pc", true)   # web v3.11: savuşturmayla sersemleyen canlıya ilk vuruş her zaman kritik
	wind = 0.0
	lunge = {}; zincir = 0
	flash = 0.08
	mad = true
	if not ders:
		kb = {v = yon * (90.0 if boss else 170.0), t = 0.16, s = 0.16}
	if sef != null: sef.savusturuldu()

var kt := 1.0            # resmin piksel sıklığı (canli_resim.gd): yeni çizimde 2
var nefes := 0.0         # nefesin kendi saati: sürü aynı anda nefes almaz
var topla_t := 0.0       # hamleden sonra toplanma karesi

func _ready() -> void:
	hp = float(D.hp)
	tur_k = str(D.get("kind", "")) if CanliResim.kat(D) < 2.0 else ""      # yeni çizimde mağara canlıları da ötekiler gibi yürür
	boss = bool(D.get("boss", false))
	spr = Sprite2D.new()
	spr.texture = D.tex if D.has("tex") else load(D.file)
	spr.hframes = int(D.frames)
	if tur_k == "ys":
		spr.vframes = 2
		var gl := Sprite2D.new()
		gl.name = "parilti"
		gl.texture = D.parilti
		gl.hframes = int(D.frames); gl.vframes = 2
		gl.centered = false
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		gl.material = cm
		spr.add_child(gl)
	elif tur_k != "":
		spr.vframes = 3
	spr.centered = false
	kt = CanliResim.kat(D)
	nefes = randf() * 10.0
	spr.scale = Vector2.ONE / kt
	spr.offset = Vector2(-float(D.ox), -float(D.oy) - float(D.get("hav", 0))) * kt
	mat = ShaderMaterial.new()
	mat.shader = oyun.parlama_shader
	spr.material = mat
	add_child(spr)

func _draw() -> void:
	_imza_ciz()
	if tur_k == "ys" and olu < 0.0:
		var pl := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0 + position.x * 0.2)
		var R := maxf(float(D.fw), float(D.fh)) * 0.8
		var cy := -float(D.fh) / 2.0 + 2.0 + (-6.0 if tur == "Yıldızsız gözcü" else 0.0)
		for i in 5:
			var k := 1.0 - i / 5.0
			draw_circle(Vector2(0, cy), R * k, Color(0.75, 0.3, 1.0, (0.08 + 0.05 * pl) * (1.0 - k * 0.6)))
	if boss and olu < 0.0 and sef == null:
		var pp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0 + position.x)
		for r in [16.0, 11.0, 6.0]:
			draw_circle(Vector2(0, -8), r, Color(0.7, 0.29, 1.0, (0.1 + 0.06 * pp) * (1.0 - r / 20.0)))
	if olu >= 0.0:
		return
	if sef != null: sef.golge_ciz()
	else:
		var sh := float(D.shadow)
		draw_set_transform(Vector2(0, 1.5), 0, Vector2(sh * 0.5, maxf(1.5, sh * 0.12)))
		draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO)
	var top := -float(D.top)
	if sersem > 0.0:
		# sersem: başının üstünde dönen yıldızlar
		var tm := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var a := tm * 5.0 + i * 2.094
			var c := Color("#ffe070") if i % 2 else Color("#fff8c8")
			draw_rect(Rect2(cos(a) * 7.0 - 1.0, top - 6.0 + sin(a) * 2.5 - 1.0, 3, 3), c)
			draw_rect(Rect2(cos(a) * 7.0, top - 6.0 + sin(a) * 2.5, 1, 1), Color.WHITE)
	elif mad and D.temper != "zararsız" and isaret().is_empty() and (sef == null or not sef.gizli()):
		var b := roundf(sin(Time.get_ticks_msec() / 125.0))
		draw_rect(Rect2(-1, top - 9 + b, 2, 5), Color("#ff4a2a"))
		draw_rect(Rect2(-1, top - 3 + b, 2, 1), Color("#ff4a2a"))
	if hp < float(D.hp) and (sef == null or not sef.gizli()):
		# web hpBar: boş kısmı görünen can çubuğu
		var w := roundf(maxf(14.0, minf(32.0, float(D.fw) * 0.7)))
		var k := clampf(hp / float(D.hp), 0.0, 1.0)
		var x := roundf(-w / 2.0)
		var y := roundf(top - 5.0)
		draw_rect(Rect2(x - 1, y - 1, w + 2, 4), Color("#0b0f0a"))
		draw_rect(Rect2(x, y, w, 2), Color("#5a2a26"))
		var f := roundf(w * k)
		var fg := roundf(w * clampf(hp_g / float(D.hp), 0.0, 1.0))
		if fg > f: draw_rect(Rect2(x + f, y, fg - f, 2), Color("#fff0c8"))
		if f > 0:
			draw_rect(Rect2(x, y, f, 2), Color("#8fd46b") if k > 0.5 else (Color("#f2b84b") if k > 0.25 else Color("#e8775a")))

func _git(v: Vector2, dt: float) -> void:
	var land: Array = D.get("landTiles", [0.0, 1.0, 2.0])
	if oyun.insa.dal_cit(position): v *= 0.35
	if yavas > 0.0 and kb.is_empty(): v *= 0.35
	var nx := position + Vector2(v.x * dt, 0)
	var takildi := false
	if not oyun.engel(nx, 5.0, true) and land.has(float(oyun.tile_at(nx))):
		position.x = nx.x
	else:
		t = 0.0
		takildi = v.x != 0.0
	var ny := position + Vector2(0, v.y * dt)
	if not oyun.engel(ny, 5.0, true) and land.has(float(oyun.tile_at(ny))):
		position.y = ny.y
	else:
		t = 0.0
		takildi = takildi or v.y != 0.0
	if takildi and mad: oyun.insa.carpti(self, v)
	if v.x != 0.0:
		face = 1 if v.x > 0 else -1

func _process(dt: float) -> void:
	if oyun.ev.acik: return
	if soluk and imza.is_empty() and olu < 0.0:      # solmuşken sersemlediyse yeniden görünür
		soluk = false; modulate.a = 1.0
	if has_meta("yem"):
		if oyun.evcil.yem_hedefi(self) and olu < 0.0: return
		remove_meta("yem")
	if dondu > 0.0:
		dondu -= dt
		spr.position = poz_yer + (Vector2(randf_range(-1.0, 1.0), 0.0) if dondu > 0.0 else Vector2.ZERO)
		return
	_poz(dt)
	if sef != null: sef.poz()
	if hp_g > hp: hp_g = maxf(hp, hp_g - float(D.hp) * 0.9 * dt)
	if olu < 0.0 and not etkiler.is_empty(): _etki_isle(dt)
	if yavas > 0.0: yavas -= dt
	if olu >= 0.0:
		if olu == 0.0: queue_redraw()   # can çubuğu, "!" ve ayaktaki gölge leşte kalmaz (belge: Ölüm pozu)
		olu += dt
		flash -= dt; mat.set_shader_parameter("flash", _parla())   # son vuruşun beyazı söner, leş kendi rengiyle görünür
		if tur_k == "ys":
			# Yıldızsız: mor ışıkla göğe çekilir gibi solar
			modulate.a = clampf(1.0 - olu * 2.0, 0.0, 1.0)
			if olu > 0.6: queue_free()
			return
		if tur_k != "":
			# mağara canlıları yuvarlanmaz: yarasa gölgesinin üstüne süzülür, kertenkele ve örümcek durduğu gibi yatar, gözleri söner
			_kare(dt, false)
			modulate.a = clampf(3.0 - olu * 1.2, 0.0, 1.0)
			if olu > 2.5:
				queue_free()
			return
		# ölünce geriye savrulup yana devrilir ve söner
		if not kb.is_empty(): _it(dt)
		if olu >= 0.25 and not tozlandi:
			tozlandi = true
			oyun.vurus.toz(position, float(D.r) + 3.0)
		rotation = minf(1.0, olu / 0.25) * PI / 2 * face
		modulate.a = clampf(1.6 - olu * 1.6, 0.0, 1.0)
		if olu > 1.0:
			queue_free()
		return
	if sef != null and sef.isle(dt): return
	if oyun.sahne != null and oyun.sahne.acik and not ders:
		# sahne oynarken oyuncu kıpırdayamaz: canlılar durup bekler, sahne bitince 0,8 sn sonra saldırabilir
		wind = 0.0; lunge = {}; imza = {}; atk = maxf(atk, 0.8)
		flash -= dt
		_gorun(false)
		return
	if donuk > 0.0:
		donuk -= dt
		flash -= dt
		wind = 0.0; lunge = {}
		return
	if ders:
		_gorun(ders_yuru)
		sersem = maxf(0.0, sersem - dt)
		flash -= dt
		return
	if sersem > 0.0:
		sersem -= dt
		if sersem <= 0.0 and has_meta("pc"): remove_meta("pc")
		wind = 0.0; lunge = {}; atk = maxf(atk, 0.4); imza = {}
		flash -= dt
		if not kb.is_empty():
			_it(dt)
		_gorun(false)
		return
	var P: Node2D = oyun.oyuncu
	if has_meta("dnc") and oyun.gizli.dansta():
		# dansı izleyen hayvan: yerinde durur, sana bakar
		st = "wander"; mad = false
		_gorun(false)
		return
	var dv: Vector2 = P.position - position
	var d := maxf(dv.length(), 1.0)
	var aggro := float(D.aggro)
	if oyun.gizli != null and oyun.gizli.gorunmez():
		# görünmezken canlılar seni görmez: kovalayan bırakır, saldırmaz, atmaz
		aggro = 0.0
		mad = false; wind = 0.0; lunge = {}; imza = {}; fark = -1.0
	var tut := _tutum_var()
	var cek := tut and _cekiniyor()
	var saldirgan: bool = (D.temper == "saldırgan" or (D.temper == "nötr" and mad)) and not ogr and not cek and not oyun.sakin()
	if not saldirgan and imza.is_empty(): wind = 0.0; lunge = {}
	if D.temper == "nötr" and mad and d > 200.0:
		mad = false
	if tut:
		# fark etme: dururken alanın %55'i, yürürken %80'i, koşarken tamamı; önce "?" ile durup bakar
		var ak: float = aggro * [0.55, 0.8, 1.0][int(P.hiz_kip)] * (oyun.hava.fark_kat() if oyun.hava != null else 1.0)
		if saldirgan and not mad and not P.bayildi and not P.kilit and not oyun.zaman.kampta(P.position):
			if fark < 0.0 and d < ak:
				fark = 0.35 if (oyun.ada == 2 or oyun.bio_at(position) == 5) else 0.7
				oyun.yazi(position + Vector2(0, -float(D.r) - 16.0), "?", Color("#ffd23a"), 14)
				_birak_av()
			elif fark >= 0.0:
				if d > ak * 1.15: fark = -1.0
				else:
					fark -= dt
					face = 1 if dv.x > 0 else -1
					if fark <= 0.0:
						fark = -1.0; mad = true
						_suru_fark()
					_gorun(false)
					flash -= dt
					return
		# nötr: dibinde kalırsan önce turuncu "!" ile uyarır, 1,5 sn sonra saldırır
		if D.temper == "nötr" and not mad and tur != "Kerevit" and not P.bayildi and not oyun.zaman.kampta(position):
			if d < float(D.r) + 40.0:
				if uyari < 0.0:
					uyari = 1.5
					oyun.yazi(position + Vector2(0, -float(D.r) - 16.0), "!", Color("#ff9a2a"), 14)
				uyari -= dt
				spr.rotation = sin(Time.get_ticks_msec() / 60.0) * 0.12
				face = 1 if dv.x > 0 else -1
				if uyari <= 0.0:
					uyari = -1.0; mad = true; spr.rotation = 0.0
			elif uyari >= 0.0:
				uyari = -1.0; spr.rotation = 0.0
		# yaralanınca kaçma: canı %20'nin altında, %60 ihtimal, 4 sn
		if kacis > 0.0:
			kacis -= dt
			kacis_g += dt
			var ky := -dv / d
			var once := position
			_git(ky * float(D.spd) * 1.25, dt)
			if randf() < dt * 8.0: oyun.parca(position + Vector2(randf_range(-3, 3), -2), Vector2.ZERO, 1.2, Color("#9a1a1a"))
			face = 1 if ky.x > 0 else -1
			if (kacis_g > 1.0 and d < float(D.r) + 14.0) or (kacis_g > 0.3 and position.distance_to(once) < 0.2): kacis = 0.0
			if kacis <= 0.0: kacis = -1.0
			flash -= dt
			_gorun(true)
			return
		if cek and d < 70.0:
			st = "wander"
			_git(-dv / d * float(D.spd) * 0.6, dt)
			flash -= dt
			_gorun(true)
			return
	if saldirgan and not mad and d < aggro and not P.bayildi and not P.kilit and not tut:
		mad = true
	if tut and avci != null and is_instance_valid(avci) and avci.olu < 0.0 and avci.av == self:
		var hv: Vector2 = position - avci.position
		_git(hv.normalized() * float(D.spd), dt)
		face = 1 if hv.x > 0 else -1
		flash -= dt
		_gorun(true)
		return
	if tut and not mad and _avlan(dt):
		flash -= dt
		return
	flash -= dt
	atk -= dt
	step += dt
	var moving := false
	imza_t -= dt
	if not imza.is_empty() and kb.is_empty():
		_gorun(_imza_isle(dt, P))
		return
	if not kb.is_empty():
		if wind > 0.0: wind = maxf(0.001, wind - dt * 0.4)   # hazırlanırken vurulursa hazırlığı geri kayarken yavaşlar, baştan başlamaz
		_it(dt)
	else:
		if D.temper == "saldırgan" and mad and not boss and (d > aggro * 2.0 or P.bayildi or P.kilit) and lunge.is_empty() and wind <= 0.0:
			mad = false
		if boss and (P.bayildi or P.kilit): mad = false
		var angry: bool = saldirgan and (mad or d < aggro) and not P.bayildi and not P.kilit
		var kd: float = [35.0, 55.0, 100.0][int(P.hiz_kip)] if tut else 70.0
		if D.temper == "zararsız" and (d < kd or mad):
			st = "flee"
			_git(-dv / d * float(D.spd), dt)
			moving = true
			mad = d <= 200.0
		elif angry:
			st = "chase"
			var R = D.get("ranged", null)
			if R != null:
				# web ranged: menzilin %80'inden uzaksa yaklaşır, %40'ından yakınsa geri çekilir; menzildeyken 0,6 sn hazırlanıp atar
				if wind > 0.0:
					wind -= dt
					if wind <= 0.0:
						oyun.atis.at(self)
						if _imzalar().has("vurkac"): imza = {tip = "geri", t = 0.35, v = -dv / d * 200.0}
				elif imza_t <= 0.0 and not _sira_dolu() and _imza_basla(P, dv, d): pass
				else:
					var rg := float(R.range)
					if d > rg * 0.8:
						_git(dv / d * float(D.spd), dt); moving = true
					elif d < rg * 0.4:
						_git(-dv / d * float(D.spd) * 0.8, dt); moving = true
					if d < rg and atk <= 0.0:
						wind = 0.6; wind_s = 0.6
						atk = float(R.cd)
						renk = "n"
						hedef = P.position + Vector2(0, -4)
						face = 1 if dv.x > 0 else -1
			elif not lunge.is_empty():
				lunge.t -= dt
				_git(lunge.v, dt)
				moving = true
				if P.position.distance_to(position) < float(D.r) + 9.0:
					if not lunge.hit and not oyun.insa.arada(position, P.position):
						lunge.hit = true
						P.isirildi(int(round(float(D.dmg) * float(MUL[renk]))), position, self, renk)
						if D.get("fx", null) != null and P.hp > 0.0 and P.dokunulmaz > 0.5: P.etki_ekle(str(D.fx[0]), float(D.fx[1]), float(D.fx[2]))
						if _imzalar().has("vurkac"): imza = {tip = "geri", t = 0.35, v = -dv / d * 200.0}
					_atilis_bitti()
				elif lunge.t <= 0:
					_atilis_bitti()
			elif wind > 0.0:
				_hazirlan(P, dv, d, dt)
			else:
				var cs: float = float(D.cs) if D.cs != null else float(D.spd)
				var hn := _suru_yeri(P)
				if hn != Vector2.INF and hn.distance_to(position) > 10.0:
					var hv := hn - position
					_git(hv.normalized() * cs, dt)
					moving = true
				elif d > maxf(14.0, float(D.r) + 10.0):
					_git(dv / d * cs, dt)
					moving = true
				if imza_t <= 0.0 and not _sira_dolu() and _imza_basla(P, dv, d): pass
				elif d < float(D.reach) and atk <= 0.0 and not _sira_dolu():
					wind_s = UYARI_IRI if (boss or has_meta("reis") or _iri()) else UYARI
					wind = wind_s
					zincir = 0
					hedef = P.position
					renk = _zar()
					atk = float(D.wind) + 0.9
					face = 1 if dv.x > 0 else -1
		else:
			st = "wander"
			wind = 0.0; lunge = {}
			t -= dt
			if t <= 0.0:
				t = 1.5 + randf() * 2.5
				var an := randf() * TAU
				dir = Vector2(cos(an), sin(an)) if randf() < 0.6 else Vector2.ZERO
			if dir != Vector2.ZERO:
				_git(dir * float(D.spd) * 0.3, dt)
				moving = true
	_gorun(moving)

## geri kayma: hızlı başlar, yavaşlayarak durur (toplam yol v × t)
func _it(dt: float) -> void:
	var a: float = kb.t
	kb.t = maxf(0.0, a - dt)
	var s: float = kb.s
	var f := face
	_git(kb.v * ((a * a - kb.t * kb.t) / s / maxf(dt, 0.0001)), dt)
	face = f
	if kb.t <= 0.0: kb = {}

# ------------------------------------------------------------------ saldırı: önce uyarır, sonra atılır (belge Sistemler › Canavarlar nasıl savaşır, 27 Aralık 2026, Boğaç)
const UYARI := 0.3       # sıradan canlının hazırlığı (sn)
const UYARI_IRI := 0.5   # Reisler, boss'lar, iri türler
const GERI := 8.0        # hazırlanırken çekildiği adım (px)
const KILIT := 0.1       # atılmadan bu kadar önce nişanı sabitler: "!" görününce atılan takla yetişsin
const KILIT_IRI := 0.16

## hazırlık: küçük bir adım geri çekilir, sana bakar, sonra nişan aldığı yere atılır ve çizgisini korur
func _hazirlan(P: Node2D, dv: Vector2, d: float, dt: float) -> void:
	var a := 1.0 - clampf((wind_s - wind) / 0.18, 0.0, 1.0)
	wind -= dt
	var b := 1.0 - clampf((wind_s - wind) / 0.18, 0.0, 1.0)
	if a > b: _git(-dv / d * (GERI * (a * a - b * b) / maxf(dt, 0.0001)), dt)
	if absf(dv.x) > 3.0: face = 1 if dv.x > 0 else -1
	if wind > (KILIT_IRI if wind_s >= UYARI_IRI else KILIT): hedef = P.position
	if wind > 0.0: return
	var e := hedef - position
	var el := maxf(e.length(), 1.0)
	lunge = {v = e / el * minf(300.0, (el + 12.0) / 0.3), t = 0.3, hit = false}
	for i in 5: oyun.parca(position + Vector2(randf_range(-4, 4), 0), -lunge.v * randf_range(0.1, 0.25) + Vector2(0, -12), 0.3, Color("#c8b898"))

## başının üstündeki işaret: [doluluk 0–1, renk, başlayalı kaç sn]; saldırmıyorsa boş. Dolduğu an atılır ya da vurur
func isaret() -> Array:
	if olu >= 0.0 or sersem > 0.0 or donuk > 0.0: return []
	if sef != null and not sef.isaret().is_empty(): return sef.isaret()
	if not imza.is_empty():
		var s := float(imza.get("s", 0.0))
		if s <= 0.0 or (int(imza.get("faz", 1)) != 0 and not ["pence", "gomul"].has(str(imza.tip))): return []
		return [clampf(1.0 - float(imza.t) / s, 0.0, 1.0), str(imza.get("renk", "y")), s - float(imza.t)]
	if wind > 0.0: return [clampf(1.0 - wind / wind_s, 0.0, 1.0), renk, wind_s - wind]
	if not lunge.is_empty(): return [1.0, renk, wind_s]
	return []

# gövdenin duruşu: hazırlanırken çömelip başını geri çeker, atılırken uzar, başını sana çevirir, vurulunca esner
var vur_t := 0.0         # imza hamlesinin vurduğu an: kısacık hamle karesi
var cok := 0.0           # çömelme (0 → 1)
var uza := 0.0           # uzama (0 → 1)
var don := 0.0           # başını sana çeviren dönüş (radyan)
var poz_yer := Vector2.ZERO

func _poz(dt: float) -> void:
	vur_t = maxf(0.0, vur_t - dt)
	ezil = maxf(0.0, ezil - dt / 0.22)
	var e := ezil * cos((1.0 - ezil) * 7.0)
	var haz: bool = wind > 0.0 and olu < 0.0
	var at: bool = (not lunge.is_empty() or vur_t > 0.0) and olu < 0.0
	cok = move_toward(cok, 1.0 if haz else 0.0, dt / (0.1 if haz else 0.05))
	uza = move_toward(uza, 1.0 if at else 0.0, dt / (0.04 if at else 0.12))
	var duz: bool = boss or tur_k != "" or has_meta("reis")   # önden ya da üstten çizilenler ve Reisler dönmez
	if not duz and kb.is_empty():
		var y := _bas_yonu()
		if absf(y.x) > 3.0: face = 1 if y.x > 0.0 else -1
		var h := 0.0 if y == Vector2.ZERO else clampf((y * face).angle(), -0.8 / (1.6 * kt - 0.6), 0.8 / (1.6 * kt - 0.6))      # en çok ~45°: başı sana bakar ama hayvan dikine dönmez
		don = move_toward(don, h, dt * (60.0 if not lunge.is_empty() else (14.0 if y != Vector2.ZERO else 8.0)))
	var p := Vector2(0, -maxf(3.0, float(D.r) * 0.9))
	poz_yer = p - p.rotated(don)
	spr.position = poz_yer
	spr.rotation = don + 0.22 * e * ezil_yon - (0.0 if duz else 0.22 * cok * face)
	var az := 0.5 if kt > 1.0 else 1.0      # yeni çizimin gerilme ve atılma kareleri var: esneme yarıya iner
	spr.scale = Vector2(1.0 + 0.24 * e + (0.07 * cok + 0.12 * uza) * az, 1.0 - 0.2 * e - (0.11 * cok + 0.08 * uza) * az) / kt

## başının bakacağı yön; saldırı menziline girince sana, atılırken gittiği yere (belge: önce başını çevirir)
func _bas_yonu() -> Vector2:
	if olu >= 0.0 or sersem > 0.0 or donuk > 0.0 or not imza.is_empty(): return Vector2.ZERO
	if lunge.has("v"): return lunge.v
	var y: Vector2 = oyun.oyuncu.position - position
	if wind > 0.0 or not lunge.is_empty(): return y
	if (ders or st == "chase") and D.temper != "zararsız" and D.get("ranged", null) == null and av == null and y.length() < float(D.reach) + 24.0: return y
	return Vector2.ZERO

func _parla() -> float:
	return clampf(flash / 0.08, 0.0, 1.0) * 0.75

func _gorun(moving: bool) -> void:
	if tur_k == "ys":
		_ys_kare()
		mat.set_shader_parameter("flash", _parla())
		queue_redraw()
		return
	if tur_k != "":
		_kare(0.0, moving)
		mat.set_shader_parameter("flash", _parla())
		queue_redraw()
		return
	# kare seçimi: hamlede 5, yürürken 1–4, dururken 0
	var fr := 0
	if not lunge.is_empty() or vur_t > 0.0:
		fr = 5
	elif wind > 0.0:
		fr = 0
	elif moving:
		var hz := 10.0 if st == "wander" else 18.0
		fr = 1 + (int(floor(step * hz / PI)) % 4)
	if kt > 1.0:
		nefes += get_process_delta_time()
		if fr == 5: topla_t = 0.16
		elif topla_t > 0.0: topla_t -= get_process_delta_time()
		var yerde: bool = sef != null and sef.dusuk
		if fr == 5: fr = CanliResim.hamle(D)
		elif wind > 0.0 or (sef != null and sef.get("gerili") == true): fr = CanliResim.gerilme(D)
		elif topla_t > 0.0 and not moving: fr = CanliResim.toplan(D)
		elif yerde: fr = 0
		elif moving: fr = CanliResim.yuru(D, step, 1.0 if st == "wander" else 1.8)
		else: fr = CanliResim.dur(D, nefes)
		spr.frame = mini(fr, int(D.frames) - 1)
		CanliResim.yon(spr, D, face, 0.0 if yerde or olu >= 0.0 else 1.0)
		mat.set_shader_parameter("flash", _parla())
		queue_redraw()
		return
	spr.frame = mini(fr, int(D.frames) - 1)
	spr.flip_h = face < 0
	spr.offset.x = (-float(D.ox)) if face > 0 else (float(D.ox) - float(D.fw))
	mat.set_shader_parameter("flash", _parla())
	queue_redraw()

## Yıldızsız: dev hamlede kollarını kaldırır (3. kare), sürüngenin bacakları, ötekiler kıpırdar; gözcü havada süzülür; kovalarken gözler kırmızı
func _ys_kare() -> void:
	var tm := Time.get_ticks_msec() / 1000.0 + position.x * 0.05
	var fr := 0
	if tur == "Yıldızsız dev": fr = 2 if (wind > 0.0 or not lunge.is_empty()) else (1 if sin(step * 10.0) > 0.0 else 0)
	elif tur == "Yıldızsız sürüngen": fr = 1 if sin(step * 16.0) > 0.0 else 0
	else: fr = 1 if sin(tm * 5.0) > 0.0 else 0
	var row := 1 if ((st == "chase" or mad) and olu < 0.0) else 0
	spr.frame = row * int(D.frames) + fr
	spr.flip_h = face < 0
	var bob := roundf(sin(tm * 4.0) * 1.5) - 6.0 if tur == "Yıldızsız gözcü" else 0.0
	spr.offset = Vector2(-floorf(float(D.fw) / 2.0), -float(D.fh) + 2.0 + bob)
	var gl: Sprite2D = spr.get_node("parilti")
	gl.frame = spr.frame; gl.flip_h = spr.flip_h; gl.offset = spr.offset
	gl.modulate.a = 0.6 + 0.4 * (0.5 + 0.5 * sin(tm * 4.0))

## web v436cayir: yarasa kanadını üç kareyle çırpar (yukarı, düz, aşağı), leşi 6. kare; kertenkele/örümcek iki adım, leşi 'd' satırı;
## kovalarken gözler kırmızı ('r' satırı)
func _kare(_dt: float, moving: bool) -> void:
	var fw := float(D.fw); var fh := float(D.fh)
	var tm := Time.get_ticks_msec() / 1000.0
	var row := 0
	var fr := 0
	var top := 0.0
	var kovala: bool = (st == "chase" or mad) and olu < 0.0
	if tur_k == "w":
		var ph := sin(tm * 14.0 + position.x * 0.37)
		if olu >= 0.0:
			fr = 6
			if sef != null: row = 2   # tacı düşmüş leş
			top = -fh + 4.0 - (1.0 - minf(1.0, olu / 0.4)) * 12.0
		elif sef != null and sef.dusuk:
			fr = 6
			top = -fh + 4.0
		else:
			fr = 1 if ph > 0.45 else (3 if ph < -0.45 else 2)
			top = -fh - (6.0 if fh > 40.0 else 8.0) + sin(tm * 3.0 + position.x * 0.1) * 2.0
			row = 1 if kovala else 0
	else:
		var l := sin(step * (10.0 if st == "wander" else 18.0)) if moving else 0.0
		if olu >= 0.0:
			fr = 0; row = 2
		else:
			fr = 2 if l > 0.0 else 1
			row = 1 if kovala else 0
		top = -fh * 0.72
	spr.frame = row * int(D.frames) + fr
	spr.flip_h = face < 0
	spr.offset = Vector2(-floorf(fw / 2.0), roundf(top))

# ------------------------------------------------------------------ imza hamleleri ve sürü taktiği (13 Kasım 2026, Boğaç)
const IMZA := {"tekme": ["Geyik", "Karaca", "Yaban atı", "Kristal geyik", "Yaban kazı", "Turna kuşu", "Muflon"], "vurkac": ["Engerek", "Kunduz", "Su samuru", "Işık tilkisi", "Işık engereği"],
	"hucum": ["Yaban domuzu", "Muflon", "Dağ keçisi", "Yaban öküzü", "Geyik", "Kristal geyik"], "pence": ["Mağara ayısı", "Porsuk", "Ateş akrebi"], "dalis": ["Kartal", "Kor yarasası", "Kaya yarasası", "Kristal yarasa"], "gomul": ["Timsah"],
	"yuvarlan": ["Dikenli kirpi", "Oklu kirpi", "Kül böceği"], "kuyruk": ["Lav kertenkelesi", "Kara ejder", "Kristal örümcek", "Timsah", "Mağara ayısı", "Batak semenderi", "Gölge semenderi"], "igne": ["Ateş akrebi"],
	"yan": ["Kerevit", "Porsuk", "Kör kertenkele", "Batak semenderi", "Lav yılanı"],
	"ikili": ["Kurt", "Bataklık kurdu", "Kül kurdu", "Gölge kurdu", "Yaban domuzu", "Vaşak", "Mağara kurdu", "Mağara vaşağı"],
	"sicra": ["Zehirli kurbağa", "Engerek", "Vaşak", "Kristal örümcek", "Taş örümceği", "Mağara sülüğü", "Tavan örümceği", "Mağara vaşağı"],
	"golge": ["Kül cini", "Işık tilkisi", "Duman cini", "Ayna örümceği", "Gölge semenderi"],
	"zigzag": ["Kartal", "Mağara yarasası", "Kaya yarasası", "Kristal yarasa"],
	"yarik": ["Kristal golem", "Lav kertenkelesi", "Kök böceği"],
	"halka": ["Zehirli kurbağa", "Balçık kurbağası", "Duman cini", "Ayna örümceği"],
	"patla": ["Kül cini", "Kül böceği", "Kristal golem", "Kor böceği"],
	"uzan": ["Kök yılanı", "Lav yılanı"]}
const YARIK_ADIM := 20.0      # yerden çıkanların arası (px)
const YARIK_R := 12.0
const KURT := ["Kurt", "Bataklık kurdu", "Kül kurdu", "Gölge kurdu", "Gök tazısı"]

## türün hamleleri; boss'un, Reis'in ve ders canlısının imza hamlesi yoktur
static var _hamleler := {}
func _imzalar() -> Array:
	if boss or ders or has_meta("reis") or has_meta("ders"): return []
	if not _hamleler.has(tur):
		var L := []
		for k in IMZA:
			if IMZA[k].has(tur): L.append(k)
		_hamleler[tur] = L
	return _hamleler[tur]

var soluk := false
var zincir := 0          # ikili atılış: kalan atılış
var imza_son := ""       # aynı hamle üst üste gelmesin

## atılış bitti; ikili atılışta ikincisine hazırlanır
func _atilis_bitti() -> void:
	lunge = {}
	if zincir <= 0: return
	zincir -= 1
	wind_s = UYARI_IRI if _iri() else 0.36
	wind = wind_s
	hedef = oyun.oyuncu.position
	renk = "y"

## sürü: sana en yakın kurt önünden oyalar, öbürleri öndekinin karşı tarafına (46 px + gövde) dolaşır; tek kurt tam arkana,
## daha çoğu yelpaze gibi iki yana açılır (web flank: en çok 0,9 radyan). Yer, duruş sırasına göre verilir, kurtlar yer değiştirip durmaz.
func _suru_yeri(P: Node2D) -> Vector2:
	if not KURT.has(tur): return Vector2.INF
	var suru := []
	var on = null
	var bd := 1e9
	for c in oyun.canlilari_ver():
		if not KURT.has(c.tur) or c.olu >= 0.0 or c.has_meta("evcil") or not (c.mad or c.st == "chase"): continue
		suru.append(c)
		var dd: float = c.position.distance_to(P.position)
		if dd < bd:
			bd = dd; on = c
	if on == null or on == self: return Vector2.INF
	var eks: float = (P.position - on.position).angle()
	var ben := angle_difference(eks, (position - P.position).angle())
	var n := 0
	var sira := 0
	for c in suru:
		if c == on: continue
		n += 1
		if c != self and angle_difference(eks, (c.position - P.position).angle()) < ben: sira += 1
	var ac := 0.0 if n < 2 else lerpf(-0.9, 0.9, float(sira) / (n - 1))
	return P.position + Vector2.from_angle(eks + ac) * (46.0 + float(D.r))

## sürü sırayla saldırır: 6. seviyeden önce aynı anda 1, sonra 2 (web packBusy); imza hamlesi de saldırıdır, geri çekilme değildir
func _sira_dolu() -> bool:
	if boss or cvb: return false
	var pk := int(get_meta("pk", 0))
	var n := 0
	var hep := 0      # sürüsü ne olursa olsun aynı anda en çok 2 (ilk 5 seviye), sonra 3 saldırgan
	for c in oyun.canlilari_ver():
		if c == self or c.olu >= 0.0 or c.boss or c.cvb or c.has_meta("evcil"): continue
		if c.wind > 0.0 or not c.lunge.is_empty() or str(c.imza.get("tip", "geri")) != "geri": hep += 1
		if pk != 0 and int(c.get_meta("pk", 0)) == pk and (c.wind > 0.0 or not c.lunge.is_empty() or str(c.imza.get("tip", "geri")) != "geri"): n += 1
	return hep >= (2 if oyun.env.sv < 6 else 3) or n >= (1 if oyun.env.sv < 6 else 2)

## kovalayan canlılar birbirinin üstüne binmez: yan yana gövde genişliği, alt alta onun yarısı kadar açılırlar
func _aralan(P: Node2D, dt: float) -> void:
	if st != "chase" or position.distance_squared_to(P.position) > 22500.0: return
	for c in oyun.canlilari_ver():
		if c == self or c.st != "chase" or c.olu >= 0.0 or not c.lunge.is_empty() or not c.imza.is_empty() or c.has_meta("evcil"): continue
		var m: float = (float(D.fw) * scale.x + float(c.D.fw) * c.scale.x) * 0.4
		var f: Vector2 = position - c.position
		var dv := Vector2(f.x, f.y * 2.0)
		var d := dv.length()
		if d >= m: continue
		if d < 0.5: dv = Vector2.from_angle(randf() * TAU)
		var it: Vector2 = dv.normalized() * (m - d) * 0.5 * minf(1.0, dt * 14.0)
		var q := position + Vector2(it.x, it.y * 0.5)
		if not oyun.engel(q, 5.0, true): position = q

func _imza_basla(P: Node2D, dv: Vector2, d: float) -> bool:
	# her hamle kendi mesafesinde başlar: yakın hamleler gövde+40 içinde, hücum/dalış/gömülme/yuvarlanma 130 px'e kadar
	var r0 := float(D.r)
	var L := []
	for h in _imzalar():
		if h == "vurkac": continue
		var men: float = r0 + 40.0
		match str(h):
			"hucum", "dalis", "gomul", "yuvarlan", "zigzag", "golge": men = 130.0
			"igne", "uzan": men = r0 + 50.0
			"sicra": men = 120.0
			"yarik": men = r0 + 5.0 * YARIK_ADIM
			"yan", "ikili": men = float(D.reach) + 20.0
			"halka": men = float(D.ranged.range) * 0.8 if D.get("ranged", null) != null else 110.0
		if d <= men: L.append(h)
	if L.size() > 1: L.erase(imza_son)
	if has_meta("hamle"): L = [get_meta("hamle")]      # yalnız deneme adresinde
	if L.is_empty(): return false
	var k: String = L[randi() % L.size()]
	imza_son = k
	var zor: bool = oyun.ada == 2 or oyun.bio_at(position) >= 3
	imza_t = (3.0 + randf() * 1.5) if zor else (4.0 + randf() * 2.0)
	var y := dv / d
	face = 1 if dv.x > 0 else -1
	match k:
		"tekme": imza = {tip = k, faz = 0, t = 0.45, renk = "y"}
		"hucum": imza = {tip = k, faz = 0, t = 0.5, renk = "r" if tur == "Yaban öküzü" else "y", y = y}
		"pence": imza = {tip = k, faz = 0, t = 0.6, renk = "y", y = y}
		"dalis": imza = {tip = k, faz = 0, t = 0.5, renk = "r", p = P.position}
		"gomul": imza = {tip = k, faz = 0, t = 1.2, renk = "r"}
		"yuvarlan": imza = {tip = k, faz = 0, t = 0.4, renk = "y", y = y}
		"kuyruk": imza = {tip = k, faz = 0, t = 0.55, renk = "y"}
		"igne": imza = {tip = k, faz = 0, t = 0.5, renk = "r", y = y}
		"uzan": imza = {tip = k, faz = 0, t = 0.45, renk = "y", y = y}
		"yan": imza = {tip = k, faz = 2, t = 0.4, v = y.orthogonal() * (1.0 if randf() < 0.5 else -1.0) * 110.0}
		"sicra":
			imza = {tip = k, faz = 0, t = 0.5, renk = "y", p = P.position, h = 64.0 if tur == "Tavan örümceği" else 26.0}
			if d < 42.0: imza.merge({faz = 2, t = 0.2, v = -y * 170.0}, true)      # dibindeyse önce geri sıçrar
		"golge": imza = {tip = k, faz = 2, t = 0.35}
		"zigzag": imza = {tip = k, faz = 0, t = 0.4, renk = "y"}
		"yarik": imza = {tip = k, faz = 0, t = 0.6, renk = "y", y = y}
		"halka": imza = {tip = k, faz = 0, t = 0.7, renk = "n"}
		"patla": imza = {tip = k, faz = 0, t = 0.8, renk = "r"}
		"ikili":
			zincir = 1
			wind_s = UYARI_IRI if _iri() else UYARI
			wind = wind_s; hedef = P.position; renk = "n"
			atk = float(D.wind) + 1.6
			return true
	imza.s = imza.t
	if int(imza.faz) == 2: imza.s = 0.0
	return true

func _yuz(y: Vector2) -> void:
	if absf(y.x) > 0.05: face = 1 if y.x > 0.0 else -1

func _vur_oyuncu(P: Node2D, m: float, rk: String, it: float = 0.0, fx = null) -> void:
	if oyun.insa.arada(position, P.position): return
	P.isirildi(int(round(float(D.dmg) * m)), position, self, rk)
	if it > 0.0 and P.dokunulmaz > 0.5: P.itme = (P.position - position).normalized() * it
	if fx != null and P.dokunulmaz > 0.5: P.etki_ekle(str(fx[0]), float(fx[1]), float(fx[2]))

func _imza_isle(dt: float, P: Node2D) -> bool:
	var I: Dictionary = imza
	I.t -= dt
	var dv: Vector2 = P.position - position
	var d := maxf(1.0, dv.length())
	var r := float(D.r)
	var hareket := false
	var f0 := int(I.get("faz", 1))
	wind = 0.1 if f0 == 0 else 0.0
	if ["gomul", "golge"].has(str(I.tip)): soluk = true
	match str(I.tip):
		"geri":
			_git(I.v, dt); hareket = true
			if I.t <= 0.0: imza = {}
		"tekme":
			if I.faz == 0 and I.t <= 0.0:
				if d <= r + 30.0: _vur_oyuncu(P, 1.1, "y", 30.0)
				I.faz = 1; I.t = 0.25; I.v = -dv / d * 200.0
			elif I.faz == 1:
				_git(I.v, dt); hareket = true
				_yuz(dv)
				if I.t <= 0.0: imza = {}
		"hucum":
			if I.faz == 0:
				_git(-I.y * 30.0, dt); hareket = true
				_yuz(I.y)   # geri adımda sırtını dönmez
				if randf() < dt * 20.0: oyun.parca(position + Vector2(randf_range(-4, 4), 0), Vector2(randf_range(-20, 20), -10), 0.3, Color("#b8a888"))
				if I.t > 0.12: I.y = dv / d      # çizgi son ana kadar izler, sonra kilitlenir: yana kaçan kurtulur
				if I.t <= 0.0: I.faz = 1; I.t = 1.0
			else:
				_git(I.y * float(D.spd) * 2.4, dt); hareket = true
				if not I.get("vurdu", false) and d < r + 10.0:
					I.vurdu = true; _vur_oyuncu(P, 1.3, str(I.renk), 60.0)
				if I.t <= 0.0: imza = {}
		"pence":
			if I.faz == 0 and I.t <= 0.0:
				if d <= r + 34.0 and dv.normalized().dot(I.y) > 0.2: _vur_oyuncu(P, 1.0, "y")
				I.faz = 1; I.t = 0.4; I.s = 0.4; I.renk = "r"
			elif I.faz == 1 and I.t <= 0.0:
				if d <= r + 34.0 and dv.normalized().dot(I.y) > 0.2: _vur_oyuncu(P, 1.4, "r")
				imza = {}
		"dalis":
			if I.faz == 0:
				if I.t <= 0.0: I.faz = 1; I.t = 0.3
			elif I.faz == 1:
				position = position.lerp(I.p, minf(1.0, dt * 8.0)); hareket = true
				if I.t <= 0.0:
					if P.position.distance_to(I.p) <= 24.0: _vur_oyuncu(P, 1.5, "r")
					for k in 10: oyun.parca(I.p + Vector2(randf_range(-20, 20), 0), Vector2(randf_range(-30, 30), -20), 0.3, Color("#c8b898"))
					I.faz = 2; I.t = 0.4; I.v = -dv / d * 160.0
			else:
				_git(I.v, dt); hareket = true
				if I.t <= 0.0: imza = {}
		"gomul":
			modulate.a = 0.3 if I.faz == 0 else 1.0
			if I.faz == 0:
				_git(dv / d * float(D.spd) * 1.4, dt); hareket = true
				if I.t <= 0.0 or d < 20.0:
					I.faz = 1; I.t = 0.3; I.s = 0.3; I.p = P.position
			elif I.t <= 0.0:
				if P.position.distance_to(I.p) <= r + 18.0: _vur_oyuncu(P, 1.5, "r")
				modulate.a = 1.0
				imza = {}
		"yuvarlan":
			if I.faz == 0 and I.t > 0.12: I.y = dv / d
			if I.faz == 0 and I.t <= 0.0: I.faz = 1; I.t = 0.7
			elif I.faz == 1:
				_git(I.y * float(D.spd) * 2.6, dt); hareket = true
				if not I.get("vurdu", false) and d < r + 10.0:
					I.vurdu = true; _vur_oyuncu(P, 1.2, "y", 0.0, ["kanama", 2.0, 4.0])
				if I.t <= 0.0: imza = {}
		"kuyruk":
			if I.t <= 0.0:
				if d <= r + 30.0: _vur_oyuncu(P, 1.2, "y")
				for k in 16:
					var a := k / 16.0 * TAU
					oyun.parca(position + Vector2(cos(a) * (r + 30.0), sin(a) * (r + 30.0) * 0.5), Vector2.ZERO, 0.25, Color("#ffd23a"))
				imza = {}
		"igne":
			if I.t <= 0.0:
				var q: Vector2 = P.position - position
				var tt := q.dot(I.y)
				if tt > -4.0 and tt < r + 50.0 and absf(q.cross(I.y)) < 10.0: _vur_oyuncu(P, 1.4, "r", 0.0, D.get("fx", ["zehir", 3.0, 5.0]))
				imza = {}
		"uzan":
			# yılan boylu boyunca uzanıp kapar: dar ve uzun
			if I.t > 0.12: I.y = dv / d; _yuz(I.y)
			if I.t <= 0.0:
				var q: Vector2 = P.position - position
				var tt := q.dot(I.y)
				if tt > -4.0 and tt < r + 50.0 and absf(q.cross(I.y)) < 10.0: _vur_oyuncu(P, 1.2, "y", 0.0, D.get("fx", null))
				for k in 7: oyun.parca(position + I.y * (r + k * 7.0) + Vector2(0, -5), I.y * 30.0, 0.2, Color("#f4e6b0"))
				imza = {}
		"yan":
			# yan yan dolanır, sonra başka bir açıdan atılır
			_git(I.v, dt); hareket = true
			_yuz(dv)
			if I.t <= 0.0:
				imza = {}
				wind_s = UYARI_IRI if _iri() else UYARI
				hedef = P.position; renk = "n"; atk = float(D.wind) + 0.9
				_w_sonra = wind_s
		"sicra":
			if I.faz == 2:
				_git(I.v, dt); hareket = true
				_yuz(dv)
				if I.t <= 0.0: I.faz = 0; I.t = 0.5; I.s = 0.5
			elif I.faz == 0:
				if I.t > 0.14: I.p = P.position
				_yuz(dv)
				if I.t <= 0.0: I.faz = 1; I.t = 0.34; I.p0 = position
			else:
				var k := clampf(1.0 - I.t / 0.34, 0.0, 1.0)
				var q: Vector2 = (I.p0 as Vector2).lerp(I.p, k)
				if not oyun.engel(q, 5.0, true): position = q
				spr.position.y -= sin(k * PI) * float(I.h) / scale.y
				hareket = true
				if I.t <= 0.0:
					if P.position.distance_to(position) <= 22.0: _vur_oyuncu(P, 1.1, "y", 12.0, D.get("fx", null))
					oyun.vurus.toz(position, 16.0)
					imza = {}
		"golge":
			if I.faz == 2:
				modulate.a = clampf(I.t / 0.35, 0.0, 1.0)
				if randf() < dt * 40.0: oyun.parca(position + Vector2(randf_range(-8, 8), -randf() * 16), Vector2(0, -14), 0.4, _iz_rengi())
				if I.t <= 0.0:
					# arkanda belirir; orası kapalıysa yanlarını dener
					var b: Vector2 = -P.bakis.normalized()
					for a in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
						var q: Vector2 = P.position + b.rotated(a) * (r + 22.0)
						if oyun.engel(q, 6.0, true) or not D.get("landTiles", [0.0, 1.0, 2.0]).has(float(oyun.tile_at(q))) or (oyun.magara.icinde and oyun.magara.duvar_arada(P.position, q)): continue
						position = q
						break
					dv = P.position - position
					d = maxf(1.0, dv.length())
					_yuz(dv)
					for k in 10: oyun.parca(position + Vector2(randf_range(-10, 10), -randf() * 18), Vector2(randf_range(-20, 20), -12), 0.4, _iz_rengi())
					I.faz = 0; I.t = 0.55; I.s = 0.55; I.renk = "y"
			else:
				modulate.a = clampf((0.55 - I.t) / 0.2, 0.0, 1.0)
				_yuz(dv)
				if I.t <= 0.0:
					if d <= r + 30.0: _vur_oyuncu(P, 1.2, "y", 0.0, D.get("fx", null))
					imza = {}
		"zigzag":
			if I.faz == 0:
				_yuz(dv)
				if I.t <= 0.0:
					I.faz = 1; I.t = 0.85; I.y = dv / d; I.hz = minf(190.0, (d + 46.0) / 0.85); I.tf = 1.0 if randf() < 0.5 else -1.0
			else:
				var k: float = 1.0 - I.t / 0.85
				_git(I.y * float(I.hz) + I.y.orthogonal() * cos(k * TAU * 1.5) * 190.0 * float(I.tf), dt); hareket = true
				_yuz(I.y)
				if not I.get("vurdu", false) and d < r + 11.0:
					I.vurdu = true; vur_t = 0.18; _vur_oyuncu(P, 1.0, "y")
				if I.t <= 0.0: imza = {}
		"yarik":
			if I.faz == 0:
				if I.t > 0.2: I.y = dv / d
				_yuz(I.y)
				if I.t <= 0.0: I.faz = 1; I.t = 0.5; I.k = 0
			else:
				# art arda beş yerden çıkar; ayağının altındaki vurur
				while int(I.k) < 5 and I.t <= 0.5 - int(I.k) * 0.09:
					I.k = int(I.k) + 1
					var q: Vector2 = position + I.y * (r + int(I.k) * YARIK_ADIM)
					if oyun.magara.icinde and not oyun.magara.zemin(q): I.k = 5; break
					_yerden(q)
					if not I.get("vurdu", false) and P.position.distance_to(q) <= YARIK_R + 3.0:
						I.vurdu = true; _vur_oyuncu(P, 1.2, "y", 0.0, D.get("fx", null))
				if I.t <= 0.0: imza = {}
		"halka":
			if I.t <= 0.0:
				oyun.atis.halka(self, 9)
				atk = maxf(atk, 1.0)
				imza = {}
		"patla":
			if randf() < dt * 30.0:
				var y2 := Vector2.from_angle(randf() * TAU)
				oyun.parca(position + y2 * (r + 34.0) * Vector2(1, 0.7), -y2 * 60.0, 0.4, _iz_rengi())
			if I.t <= 0.0:
				if d <= r + 34.0: _vur_oyuncu(P, 1.3, "r", 20.0, D.get("fx", null))
				for k in 22:
					var y3 := Vector2.from_angle(k / 22.0 * TAU)
					oyun.parca(position + y3 * r, y3 * (r + 34.0) * 2.4, 0.4, _iz_rengi() if k % 3 else Color.WHITE)
				oyun.vurus.toz(position, r + 24.0)
				if oyun.ses != null: oyun.ses.cal("crash", 0.35, 1.3)
				imza = {}
	if (f0 == 0 and (imza.is_empty() or int(I.get("faz", 1)) != 0)) or (f0 == 1 and imza.is_empty() and ["pence", "gomul"].has(str(I.tip))): vur_t = 0.18
	if imza.is_empty():
		wind = _w_sonra; _w_sonra = 0.0; modulate.a = 1.0
	queue_redraw()
	return hareket

var _w_sonra := 0.0      # yan adım bitince başlayan atılış hazırlığı

## hamlenin izi canlının kendi malzemesinin rengindedir
func _iz_rengi() -> Color:
	var k := tur.to_lower()
	if k.contains("kor ") or k.contains("kül") or k.contains("lav"): return Color("#ff9a3a")
	if k.contains("duman"): return Color("#a8a8b4")
	if k.contains("kök"): return Color("#8a5a34")
	return Color("#b8a0ff")

## yerden kök, kristal ya da kor fışkırır
func _yerden(q: Vector2) -> void:
	oyun.vurus.diken(q, _iz_rengi())
	for k in 6: oyun.parca(q + Vector2(randf_range(-6, 6), 0), Vector2(randf_range(-25, 25), -30 - randf() * 30), 0.4, _iz_rengi() if k % 2 else Color("#c8b898"))

## imza hamlesinin uyarısı: halka ya da çizgi (rengi hamlenin rengi)
func _imza_ciz() -> void:
	if imza.is_empty() or olu >= 0.0: return
	var c: Color = RENK.get(str(imza.get("renk", "y")), Color.WHITE)
	var r := float(D.r)
	match str(imza.tip):
		"tekme", "kuyruk":
			if int(imza.faz) == 0: draw_arc(Vector2.ZERO, (r + 30.0) / scale.x, 0, TAU, 28, Color(c.r, c.g, c.b, 0.6), 1.5)
		"dalis", "gomul":
			if imza.has("p"):
				var p: Vector2 = (imza.p - position) / scale.x
				draw_arc(p, (r + 18.0 if str(imza.tip) == "gomul" else 24.0) / scale.x, 0, TAU, 24, Color(1, 0.2, 0.15, 0.8), 2.0)
			elif str(imza.tip) == "dalis":
				var P: Vector2 = (oyun.oyuncu.position - position) / scale.x
				draw_arc(P, 24.0, 0, TAU, 24, Color(1, 0.2, 0.15, 0.5), 1.5)
		"sicra":
			var p2: Vector2 = (imza.p - position) / scale.x
			draw_circle(p2, 22.0, Color(c.r, c.g, c.b, 0.14))
			draw_arc(p2, 22.0, 0, TAU, 24, Color(c.r, c.g, c.b, 0.85), 1.5)
		"golge":
			if int(imza.faz) == 0: draw_arc(Vector2.ZERO, (r + 30.0) / scale.x, 0, TAU, 28, Color(c.r, c.g, c.b, 0.6), 1.5)
		"patla":
			var k := clampf(1.0 - float(imza.t) / float(imza.s), 0.0, 1.0)
			draw_circle(Vector2.ZERO, (r + 34.0) * k / scale.x, Color(c.r, c.g, c.b, 0.14))
			draw_arc(Vector2.ZERO, (r + 34.0) / scale.x, 0, TAU, 32, Color(c.r, c.g, c.b, 0.85), 1.5)
		"yarik":
			for k in 5:
				if k < int(imza.get("k", 0)): continue
				var q: Vector2 = imza.y * (r + (k + 1) * YARIK_ADIM) / scale.x
				draw_arc(q, YARIK_R, 0, TAU, 16, Color(c.r, c.g, c.b, 0.7), 1.5)
		"pence":
			if float(imza.t) > 0.0 and imza.has("y"):      # pençenin önündeki yay, vuran alanın kendisi
				var a0: float = imza.y.angle()
				var R0 := (r + 34.0) / scale.x
				draw_arc(Vector2.ZERO, R0, a0 - 1.37, a0 + 1.37, 20, Color(c.r, c.g, c.b, 0.7), 1.5)
				for s in [-1.37, 1.37]: draw_line(Vector2.ZERO, Vector2.from_angle(a0 + s) * R0, Color(c.r, c.g, c.b, 0.35), 1.0)
		"uzan":
			draw_line(Vector2.ZERO, imza.y * (r + 50.0) / scale.x, Color(c.r, c.g, c.b, 0.5), 2.0)
		"hucum", "igne", "yuvarlan":
			if int(imza.faz) == 0 and imza.has("y"):
				draw_line(Vector2.ZERO, imza.y * 80.0, Color(c.r, c.g, c.b, 0.5), 2.0)

# ------------------------------------------------------------------ hayvanların tutumu
const VARIS := [1, 10, 18, 21, 34, 42]
const AVLAR := {"Kurt": ["Tavşan", "Keklik", "Bıldırcın", "Sincap"], "Bataklık kurdu": ["Ördek"], "Timsah": ["Ördek"], "Vaşak": ["Ur kekliği"], "Kartal": ["Ur kekliği"], "Gölge kurdu": ["Mor güve"]}

## Reisler, boss'lar, Yıldızsızlar, ders/öğretici canavarları, yan görev canavarları ve evciller bu davranışların dışında
func _tutum_var() -> bool:
	return not (boss or ders or ogr or tur_k == "ys" or has_meta("reis") or has_meta("ys") or has_meta("ders") or has_meta("sq") or has_meta("isg") or has_meta("evcil"))

func _iri() -> bool:
	var k := tur.to_lower()
	return ["Timsah", "Yaban öküzü", "Mağara ayısı"].has(tur) or k.contains("ejder") or k.contains("golem") or float(D.r) >= 10.0

## ACT 1'de sen biyomun varış seviyesinden 15 yüksekken saldırgan sana kendiliğinden saldırmaz; vurursan 20 sn normal dövüşür
func _cekiniyor() -> bool:
	if oyun.ada != 1 or D.temper != "saldırgan" or has_meta("gemi"): return false      # gemiye gelen kimseden çekinmez
	if Time.get_ticks_msec() / 1000.0 - son_vur < 20.0: return false
	var b: int = oyun.bio_at(position)
	if b < 0 or b >= VARIS.size(): return false
	return int(oyun.env.sv) >= int(VARIS[b]) + 15

func _suru_fark() -> void:
	if D.get("pack", null) == null: return
	for c in oyun.canlilari_ver():
		if c != self and c.tur == tur and c.olu < 0.0 and not c.mad and c.position.distance_to(position) < 160.0:
			c.mad = true; c.fark = -1.0

func _birak_av() -> void:
	if av != null and is_instance_valid(av) and av.avci == self: av.avci = null
	av = null

## ACT 1'de yırtıcı, seni kovalamıyorken 160 px içindeki küçük hayvanı avlar; yakalarsa leşin başında 6 sn yer
func _avlan(dt: float) -> bool:
	if oyun.ada != 1 or not AVLAR.has(tur): return false
	if yeme_t > 0.0:
		yeme_t -= dt
		st = "wander"
		_gorun(false)
		return true
	if av != null and (not is_instance_valid(av) or av.olu >= 0.0): av = null
	if av == null:
		av_ara -= dt
		if av_ara > 0.0: return false
		av_ara = 1.0
		var L: Array = AVLAR[tur]
		var bd := 160.0
		for c in oyun.canlilari_ver():
			if L.has(c.tur) and c.olu < 0.0 and c.avci == null:
				var dd: float = c.position.distance_to(position)
				if dd < bd: bd = dd; av = c
		if av == null: return false
		av.avci = self
		av_t = 8.0
	av_t -= dt
	if av_t <= 0.0:
		_birak_av()
		return false
	st = "chase"
	var v: Vector2 = av.position - position
	var cs: float = float(D.cs) if D.cs != null else float(D.spd)
	_git(v.normalized() * cs, dt)
	face = 1 if v.x > 0 else -1
	if v.length() < float(D.r) + float(av.D.r) + 4.0:
		av.av_ol()
		av = null
		yeme_t = 6.0
	_gorun(true)
	return true

## av yakalandı: eti avcı yemiştir, deri/tüy/yumurta leşin içinde kalır (XP yok, av sayısına ve Reis sayacına girmez)
func av_ol() -> void:
	if olu >= 0.0: return
	hp = 0.0
	olu = 0.0
	avci = null
	for k in 8:
		oyun.parca(position + Vector2(0, -4), Vector2(randf_range(-25, 25), -15 - randf() * 30), 0.6, Color("#c84a3a"))
	for dr in D.get("drops", []):
		if str(dr.n).ends_with(" eti"): continue
		if randf() < float(dr.p):
			oyun.toplama.dusur(str(dr.n), position, randi_range(int(dr.min), int(dr.max)))

## silahın ya da okun etkisi (belge Aletler › Alevli, zehirli, keskin silahlar): taban = silahın tablo hasarı (okta yay × ok)
const ETKI_C := {"yanık": [3.0, 0.2, "#ffa040"], "zehir": [6.0, 0.1, "#9ad84a"], "kanama": [4.0, 0.15, "#ff5a4a"]}
func etki_ver(k: String, taban: float) -> void:
	if ders or olu >= 0.0 or not ETKI_C.has(k) or has_meta("evcil"): return
	var fx = D.get("fx", null)
	if k == "yanık" and ((fx != null and str(fx[0]) == "yanık") or tur.contains("ejder") or tur.begins_with("Kor ") or tur.begins_with("Lav ") or tur.begins_with("Kül ")): return
	if k == "zehir" and fx != null and str(fx[0]) == "zehir": return
	if k == "kanama":
		var t2 := tur.to_lower()
		for w in ["golem", "robot", "dron", "taş kaplumbağası", "hurda", "kristal", "muhafız", "bekçi"]:
			if t2.contains(w): return
	var C: Array = ETKI_C[k]
	var e: Dictionary = etkiler.get(k, {kat = 0, n = 1.0})
	e.kat = mini(3, int(e.kat) + 1) if k == "zehir" else 1
	e.t = float(C[0]) * (0.5 if boss else 1.0)
	e.dps = taban * float(C[1]) * int(e.kat)
	etkiler[k] = e

func _etki_isle(dt: float) -> void:
	for k in etkiler.keys():
		var e: Dictionary = etkiler[k]
		e.t -= dt; e.n -= dt
		if randf() < dt * 6.0: oyun.parca(position + Vector2(randf_range(-5, 5), -6 - randf() * 8), Vector2(0, -14), 0.4, Color(ETKI_C[k][2]))
		if e.n <= 0.0:
			e.n = 1.0
			var d := maxi(1, int(round(float(e.dps))))
			if e.has("acc"):   # meşale yanığı: kesirli hasar birikir (Kaba meşale ~1,5 sn'de 1)
				e.acc = float(e.acc) + float(e.dps)
				d = int(floor(float(e.acc)))
				e.acc = float(e.acc) - d
				if d <= 0:
					if e.t <= 0.0: etkiler.erase(k)
					continue
			hp -= d
			oyun.yazi(position + Vector2(0, -16), "-%d" % d, Color(ETKI_C[k][2]), 9)
			if hp <= 0.0:
				hp = 1.0
				etkiler = {}
				vuruldu(1, Vector2.ZERO)
				return
		if e.t <= 0.0: etkiler.erase(k)

func vuruldu(dm: int, yon: Vector2) -> void:
	if olu >= 0.0:
		return
	if sef != null and not sef.vurulur(): return
	if oyun.ses != null:
		oyun.ses.cal("hit", 0.5, randf_range(0.9, 1.1))
		oyun.ses.canli(self, "hurt")
	var krt := has_meta("krt")
	if krt: remove_meta("krt")
	var son: bool = not ders and hp - dm <= 0.0
	dondu = oyun.vurus.darbe(self, dm, yon, krt, son)
	oyun.oyuncu.savrulus_dur = maxf(oyun.oyuncu.savrulus_dur, dondu) if oyun.oyuncu.savrulus >= 0.0 else 0.0
	ezil = 1.0; ezil_yon = 1.0 if yon.x >= 0.0 else -1.0
	mat.set_shader_parameter("flash", 1.0)
	if ders:
		flash = 0.08
		return
	if Hile.tek: dm = maxi(dm, int(ceil(hp)))
	if oyun.arena != null and oyun.arena.serbest(self):
		oyun.arena.verdi(dm)
		dondu = minf(dondu, 0.05)
		hp += dm   # arena: kimsenin canı gitmez, hasar ölçülür
	hp_g = maxf(hp_g, hp)
	hp -= dm
	flash = 0.08
	mad = true
	fark = -1.0; uyari = -1.0
	son_vur = Time.get_ticks_msec() / 1000.0
	_birak_av()
	if kac_sans == -1 and hp > 0.0 and hp < float(D.hp) * 0.2 and _tutum_var():
		kac_sans = 1 if (randf() < 0.6 and not _iri()) else 0
		if kac_sans == 1:
			kac_sans = 2; kacis = 4.0; kacis_g = 0.0; lunge = {}; wind = 0.0; imza = {}
	kb = {} if (boss or _iri()) else {v = yon * 140.0, t = 0.12, s = 0.12}   # iri türler ve Reisler geri itilmez
	if not lunge.is_empty(): zincir = 0
	lunge = {}
	if krt: oyun.efekt.hasar(position + Vector2(0, -16), "KRİTİK! -%d" % dm, Color("#ff5a3a"), 12)
	else: oyun.efekt.hasar(position + Vector2(0, -14), "-%d" % dm, Color.WHITE, 9 if float(dm) < float(D.hp) * 0.25 else 11)
	if hp <= 0.0:
		hp = 0.0
		olu = 0.0
		if not (boss or _iri()): kb = {v = yon * 170.0, t = 0.2, s = 0.2}
		if oyun.ses != null: oyun.ses.canli(self, "die")
		oyun.yazi(position + Vector2(0, -26), tur + " avlandı", Color("#fff2b0"), 9)
		# web killAnimal: düşenler ve XP
		var tilt: float = 0.1 if (oyun.kesif != null and oyun.kesif.usta("Av ve hayvan")) else 0.0
		var bk := 0.0
		for kb in [["Bazalt bıçak", 0.35], ["Obsidyen bıçak", 0.3], ["Kuvars bıçak", 0.25], ["Çakmaktaşı bıçak", 0.2], ["Taş bıçak", 0.15]]:
			if oyun.env.adet(str(kb[0])) > 0:
				bk = float(kb[1])
				break
		for dr in D.get("drops", []):
			var ilk_cek: bool = str(dr.n) == "Golem çekirdeği" and not oyun.env.gorulen.has("Golem çekirdeği")      # sisi delen fener için ilki kesin düşer
			if ilk_cek or randf() < float(dr.p) + (tilt if float(dr.p) < 1.0 else 0.0):
				var dn := str(dr.n)
				var adet := randi_range(int(dr.min), int(dr.max))
				if bk > 0.0 and (dn.ends_with("derisi") or dn.ends_with("postu") or dn.ends_with("kürkü") or dn.ends_with(" eti") or dn == "Deri parçası") and randf() < bk: adet += 1   # bıçak avda yüzer
				oyun.toplama.dusur(dn, position, adet)
		if int(D.get("xp", 0)) > 0:
			oyun.env.xp_ekle(int(D.xp))
		oyun.canli_oldu(tur, self)
	if sef != null: sef.vuruldu()

## meşalenin kendisiyle vurulan canavar tutuşur (web v228-mesale): 4 sn, Kaba meşale ~1,5 sn'de 1, Meşale saniyede 1; Golem feneri tutuşturmaz
func mesale_yak(t: String) -> void:
	if t == "Golem feneri" or ders or olu >= 0.0 or has_meta("evcil"): return
	var fx = D.get("fx", null)
	if fx != null and str(fx[0]) == "yanık": return
	var was := etkiler.has("yanık")
	etkiler["yanık"] = {kat = 1, t = 4.0, dps = (0.67 if t == "Kaba meşale" else 1.0), n = 1.0, acc = 0.0}
	if not was:
		for k in 8: oyun.parca(position + Vector2(randf_range(-5, 5), -6), Vector2(randf_range(-15, 15), -20 - randf() * 25), 0.5, Color("#ffb040") if k % 2 else Color("#ff6a1a"))

## bir canavar asla oyuncunun içinde durmaz, kendi boyu kadar dışarı itilir (web v404ara; zararsızlar, atılanlar, dersler hariç)
var _w0 := 0.0
func _physics_process(dt: float) -> void:
	if wind > 0.0 and _w0 <= 0.0 and olu < 0.0 and oyun.ses != null: oyun.ses.canli(self, "atk")
	_w0 = wind
	_sinir()
	if olu >= 0.0 or ders or ogr or not lunge.is_empty() or not imza.is_empty() or str(D.get("temper", "")) == "zararsız" or has_meta("evcil"): return
	if sef != null and (sef.havada() or sersem > 0.0): return
	var P = oyun.oyuncu
	if P == null: return
	_aralan(P, dt)
	var m: float = float(D.r) * scale.x + 6.0
	var dv: Vector2 = position - P.position
	var d := dv.length()
	if d >= m: return
	var u: Vector2 = dv / d if d > 0.01 else Vector2(-1.0 if spr_sol() else 1.0, 0.0)
	var q: Vector2 = P.position + u * m
	if not oyun.engel(q): position = q

func spr_sol() -> bool:
	return randf() < 0.5

# ------------------------------------------------------------------ çizimin kapladığı kutu (belge Sistemler › Canlının her yeri sayılır)
## silah canlının neresine değerse değsin vurur: ölçü ayağının dairesi değil, o anki resminin dolu kısmıdır (baş, boynuz, kuyruk dahil)
static var _kutular := {}

## o anki karenin dolu kısmı, resmin kendi düzleminde; her tür bir kez ölçülür, ölçülemezse boş döner
func _kutu() -> Rect2:
	if spr.texture == null: return Rect2()
	var fw: int = spr.texture.get_width() / spr.hframes
	var fh: int = spr.texture.get_height() / spr.vframes
	if not _kutular.has(tur):
		var L := []
		var im: Image = spr.texture.get_image()
		if im != null and im.is_compressed(): im.decompress()
		for i in spr.hframes * spr.vframes:
			L.append(Rect2() if im == null else Rect2(im.get_region(Rect2i((i % spr.hframes) * fw, (i / spr.hframes) * fh, fw, fh)).get_used_rect()))
		_kutular[tur] = L
	var k: Rect2 = _kutular[tur][spr.frame]
	if k.size.x <= 0.0: return k
	if spr.flip_h: k.position.x = fw - k.end.x
	k.position += spr.offset
	return k

## p noktasına çizimin en yakın yeri
func en_yakin(p: Vector2) -> Vector2:
	var k := _kutu()
	if k.size.x <= 0.0:
		var m := position + Vector2(0, -minf(8.0, float(D.r)))
		return m + (p - m).limit_length(float(D.r) * scale.x)
	var T := transform * spr.transform
	return T * (T.affine_inverse() * p).clamp(k.position, k.end)

## çizimin ortası
func govde() -> Vector2:
	var k := _kutu()
	if k.size.x <= 0.0: return position + Vector2(0, -minf(8.0, float(D.r)))
	return transform * spr.transform * k.get_center()

## C'den f yönüne açılan yay (iki yanına `yarim` radyan, `R` menzil) çizimin herhangi bir yerine değiyor mu (web v4.04)
func yay_deger(C: Vector2, f: Vector2, yarim: float, R: float) -> bool:
	var e := en_yakin(C) - C
	if e.length() > R: return false
	if absf(f.angle_to(e)) <= yarim: return true
	var k := _kutu()
	if k.size.x <= 0.0: return false
	k = k.grow(2.0 * kt)
	var T := (transform * spr.transform).affine_inverse()
	var c := T * C
	for i in 19:
		var u := T.basis_xform(f.rotated(lerpf(-yarim, yarim, i / 18.0)))
		var rr := 4.0
		while rr <= R:
			if k.has_point(c + u * rr): return true
			rr += 3.0
	return false

## C'den f yönüne `L` boyunda, iki yanına `en` kalınlığında çizgi değiyor mu
func cizgi_deger(C: Vector2, f: Vector2, en: float, L: float) -> bool:
	var rr := 0.0
	while rr <= L:
		var p := C + f * rr
		if en_yakin(p).distance_to(p) <= en: return true
		rr += 4.0
	return false

## her canlı kendi biyomunda kalır (web v283): ilk durduğu biyom; sınırı geçecek adım geri alınır, kovalama sınırda biter.
## Mağarada, arenada, derslerde, Yıldızsızlarda ve evcillerde yok.
var hb := -9
var _son := Vector2.INF
func _sinir() -> void:
	if olu >= 0.0 or ders or ogr or tur_k == "ys" or has_meta("evcil") or oyun.arena != null or oyun.magara.icinde:
		_son = Vector2.INF
		return
	var b: int = oyun.bio_at(position)
	if hb == -9: hb = b
	if b == hb or hb < 0:
		_son = position
		return
	if _son != Vector2.INF:
		position = _son
		lunge = {}; kb = {}; hedef = position
		if mad and not boss:
			mad = false
			st = "wander"

