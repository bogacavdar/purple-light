extends RefCounted
## Bataklık'ın ve Kayalık Dağ'ın elle yapılan görevlerinin adım türleri (belge ACT 1 › Elle yapılan işler, 29 Aralık 2026; yol haritası PL-46).
## Ortak kurallar, "yap" ve "bekle" is_adim.gd'dedir; isler.gd bir adımı önce burada arar.

const TEMEL := preload("res://scripts/is_adim.gd")

static func yeni(tur: String):
	match tur:
		"bul": return Bul.new()
		"turnalar": return Turnalar.new()
		"turba": return Turba.new()
		"yaprak": return Yaprak.new()
		"mavi": return Mavi.new()
		"yol": return Yol.new()
		"yapu": return YapUzak.new()
		"kova": return Kova.new()
		"camur": return Camur.new()
		"kaz": return Kaz.new()
		"besle": return Besle.new()
		"testi": return Testi.new()
		"damar": return Damar.new()
		"cakmak": return Cakmak.new()
		"dok": return Dok.new()
		"in": return In.new()
		"pati": return Pati.new()
	return null

# ------------------------------------------------------------------ uçan kuşlar: adım bitse de uçuşunu tamamlar
class Kus extends RefCounted:
	## uçan turna (kodla küçük çizim): boyun ileri, bacaklar geride, kanat çırpar
	static func ucan_turna(n: Node2D, p: Vector2, sol: bool, faz: float) -> void:
		n.draw_set_transform(p, 0.0, Vector2(-1.0 if sol else 1.0, 1.0))
		var uc := -13.0 * sin(faz)
		if absf(uc) < 3.0: uc = 3.0 if uc > 0.0 else -3.0
		var a := Vector2(-4, -1); var b := Vector2(5, -1)
		var g := Vector2(-3, uc * 0.85)
		n.draw_colored_polygon(PackedVector2Array([a + Vector2(3, 0), b + Vector2(2, 0), g + Vector2(3, 0)]), Color("#64869a"))
		n.draw_rect(Rect2(-18, 1, 11, 1), Color("#141022"))
		n.draw_rect(Rect2(-10, -2, 4, 3), Color("#10183a"))
		n.draw_rect(Rect2(-7, -3, 14, 5), Color("#1d1a2a"))
		n.draw_rect(Rect2(-6, -2, 12, 3), Color("#93b3c3")); n.draw_rect(Rect2(-6, -2, 12, 1), Color("#b8d0dc"))
		n.draw_rect(Rect2(7, -3, 8, 2), Color("#7d9db0"))
		n.draw_rect(Rect2(14, -4, 4, 3), Color("#3f566a")); n.draw_rect(Rect2(14, -5, 3, 1), Color("#c03a40"))
		n.draw_rect(Rect2(18, -3, 4, 1), Color("#e0c890"))
		var c := Vector2(-2, uc)
		n.draw_colored_polygon(PackedVector2Array([a, b, c]), Color("#a9c6d4"))
		n.draw_colored_polygon(PackedVector2Array([a.lerp(c, 0.62), b.lerp(c, 0.62), c]), Color("#10183a"))
		n.draw_set_transform(Vector2.ZERO)

	## havalanan kuş: "yon" kadar yer değiştirir, yer0'dan yer1 yüksekliğe çıkar. doku verilirse o sayfanın kareleriyle (kartal), yoksa turna
	static func ucur(oyun, bas: Vector2, yon: Vector2, sure: float, yuk0: float, yuk1: float, doku: Texture2D = null, fw := 0.0, soluk := true) -> void:
		var n := Node2D.new()
		n.position = bas
		n.z_index = 42
		var d := {k = 0.0, faz = randf() * TAU}
		n.draw.connect(func():
			var k: float = d.k
			var h := lerpf(yuk0, yuk1, 1.0 - (1.0 - k) * (1.0 - k))
			n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
			n.draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.16 * (1.0 - 0.6 * k)))
			n.draw_set_transform(Vector2.ZERO)
			if doku == null: ucan_turna(n, Vector2(0, -h), yon.x < 0.0, float(d.faz) + k * sure * 9.0)
			else:
				var fr := int(k * sure * 11.0) % 6
				var hh := float(doku.get_height())
				n.draw_set_transform(Vector2(0, -h), 0.0, Vector2(-1.0 if yon.x < 0.0 else 1.0, 1.0))
				n.draw_texture_rect_region(doku, Rect2(-fw / 2.0, -hh / 2.0, fw, hh), Rect2(fr * fw, 0, fw, hh))
				n.draw_set_transform(Vector2.ZERO))
		oyun.add_child(n)
		var tw := n.create_tween()
		tw.tween_method(func(k: float):
			d.k = k
			n.position = bas + yon * k
			n.modulate.a = 1.0 if not soluk else clampf((1.0 - k) * 4.0, 0.0, 1.0)
			n.queue_redraw(), 0.0, 1.0, sure)
		tw.tween_callback(n.queue_free)

# ------------------------------------------------------------------ ortak yardımcılar
class Adim2 extends "res://scripts/is_adim.gd".Adim:
	var hemen: Array = []      # ışık gibi, adım bitince hemen kalkan düğümler
	func P() -> Vector2: return oyun.oyuncu.position
	func dugum(p: Vector2, ciz: Callable) -> Node2D:
		var n := Node2D.new()
		n.position = p
		var sahip = self      # adım bitip eşyası bir süre daha dururken de çizilebilsin
		n.draw.connect(func(): if sahip != null: ciz.call(n))
		oyun.nesneler.add_child(n)
		dugumler.append(n)
		return n
	## haritadaki bir bitkinin ya da kayanın resmi (yalnız görüntü: toplanmaz, engel değildir)
	func bitki(ad: String, p: Vector2, olc := 1.0, ters := false) -> Sprite2D:
		var R: Dictionary = oyun.dunya.dugumResimleri[ad]
		if ters and R.has("b"): R = R.b
		var k := olc / float(oyun.dunya.dugumResimleri[ad].get("k", 1))
		var s := Sprite2D.new()
		s.texture = load(R.file)
		if oyun.grafik != null:      # gerçek bitkilerle aynı kabartma ve rüzgâr
			s.texture = oyun.grafik.kabart(s.texture)
			if not oyun.toplama_veri.nodes.get(ad, {}).get("mine", false): s.material = oyun.grafik.mat_ot
		s.centered = false
		s.offset = Vector2(-float(R.ox), -float(R.oy))
		s.scale = Vector2(k, k)
		s.position = p
		oyun.nesneler.add_child(s)
		dugumler.append(s)
		return s
	func hayvan(ad: String, p: Vector2, fw: float, oy: float):
		var h = TEMEL.Hayvan.new()
		h.kur(I, ad, p, fw, oy)
		h.n.set_meta("sahip", h)      # adım bitince de görüntüsü yaşar
		dugumler.append(h.n)
		return h
	func isik(p: Vector2, r: float, c: Color, guc: float) -> PointLight2D:
		var l := PointLight2D.new()
		l.texture = oyun.mesale.isik.texture
		l.texture_scale = r / 128.0 * 1.3
		l.color = c
		l.energy = guc
		l.position = p
		oyun.add_child(l)
		hemen.append(l)
		return l
	## bir ses: "canli/…" ve "muzik/…" dosyadan, "wind" ve "hum" uzun sesten kısa parça, ötekiler efekt havuzundan
	func cal(s: Array, vol: float) -> void:
		var ad := str(s[0])
		if vol <= 0.02: return
		if ad.contains("/"): oyun.ses.dosya(ad, vol, float(s[1]))
		elif ad == "wind" or ad == "hum": I.kisa(ad, vol, float(s[1]), float(s[2]) if s.size() > 2 else 0.8)
		else: oyun.ses.cal(ad, vol, float(s[1]))
	func ver_(n: String, k: int, p: Vector2) -> void:
		oyun.env.ekle(n, k)
		oyun.yazi(p, "+%d %s" % [k, n], Color("#ffe6a0"), 8)
		say_ekle(n, k)
	func say_(n: String) -> int: return int(I.say.get(n, 0))
	## kişinin çevresinde, biyomunda, boş bir yer; öbürlerinden "ara" kadar uzak
	func yer_sec(m: Vector2, r0: float, r1: float, yari: float, bio: int, L: Array, ara: float, camur = null) -> Vector2:
		for j in 320:
			var ar := ara if j < 180 else ara * 0.6
			var p := m + Vector2.from_angle(randf() * TAU) * randf_range(r0, r1)
			if oyun.tile_at(p) > 2 or oyun.bio_at(p) != bio or oyun.engel(p, yari): continue
			if camur != null and j < 260 and oyun.camur_mu(p) != bool(camur): continue
			var olur := true
			for x in L: if x.p.distance_to(p) < ar: olur = false
			for k in oyun.kisiler: if k.position.distance_to(p) < 44.0: olur = false
			if olur and not iz_yakin(p, 52.0): return p.round()
		return Vector2.INF
	## kalıcı bir izin (taş ocak, işaret direği…) dibi mi
	func iz_yakin(p: Vector2, r: float) -> bool:
		for z in I.iz.values(): if is_instance_valid(z) and z.position.distance_to(p) < r: return true
		return false
	## adım bitince eşyası göz önünde kaybolmaz: oyuncu uzaklaşınca kalkar (isler.gd sonra_sil)
	func temizle() -> void:
		for n in hemen: if is_instance_valid(n): n.queue_free()
		hemen.clear()
		if bitti:
			I.sonra_sil(dugumler)
			dugumler = []
		else: super()

# ------------------------------------------------------------------ bul (T8, SA3, VE2, NN2, FI4, NK2): birkaç yerde duran şey, sesinden ya da izinden
class Bul extends Adim2:
	var L: Array = []          # [{i, p, al, hal, ht, of, n, h}]
	var ses_t := 0.6
	var gidiyor := 0.0         # son turna havalanana kadar adım bitmez
	var kuvvet := 1.0          # NK2: rüzgârın gücü, kuytuda 0
	var yelde := 0.0
	func cesit() -> String: return str(D.cesit)
	func kur() -> void:
		for i in int(D.adet):
			if say_("b%d" % i) > 0: continue
			var p := Vector2.INF
			if D.has("yerler"): p = Vector2(float(D.yerler[i][0]), float(D.yerler[i][1]))
			else: p = yer_sec(I.yer_of(D.m), float(D.r0), float(D.r1), float(D.get("yari", 7.0)), int(D.bio), L, float(D.get("ara", 130.0)), D.get("camur"))
			if p == Vector2.INF: continue
			var x := {i = i, p = p, al = false, hal = 0, ht = 0.0, of = Vector2.from_angle(randf() * TAU) * randf_range(40.0, 110.0), n = null, h = null}
			L.append(x)
			_kur(x)
	func _kur(x: Dictionary) -> void:
		var p: Vector2 = x.p
		match cesit():
			"tuy":
				x.h = hayvan("turna_kusu", p, 35.0, 42.0)
				x.h.bak(1.0 if randf() < 0.5 else -1.0)
				x.n = dugum(p + Vector2(0, 1), _tuy_ciz.bind(x, "Turna kuşu tüyü", 2))
			"tunek":
				bitki("Kireçtaşı", p, 1.12, int(x.i) % 2 == 1)
				var yv := resim("res://art/yan/nes_nest.png", p + Vector2(0, 0.4), -27.0)
				yv.name = "yuva"
				x.h = dugum(p + Vector2(0, 0.6), _kartal_ciz.bind(x))
				x.n = dugum(p + Vector2(0, 9), _tuy_ciz.bind(x, "Kartal tüyü", 1))
			"pul": x.n = dugum(p, _pul_ciz.bind(x))
			"yuva":
				for k in 4: bitki("Kamış", p + [Vector2(-15, -5), Vector2(-7, -8), Vector2(9, -7), Vector2(16, -4)][k], 0.85, k % 2 == 0)
				x.n = dugum(p, _yuva_ciz.bind(x))
				x.h = hayvan("ordek", p + Vector2(15 if int(x.i) % 2 == 0 else -15, 5), 27.0, 24.0)
				x.h.bak(-1.0 if int(x.i) % 2 == 0 else 1.0)
			"kuytu":
				bitki("Kireçtaşı", p + Vector2(-17, -7), 0.95); bitki("Kireçtaşı", p + Vector2(15, -10), 0.8, true)
				x.n = bitki("Kardelen", p + Vector2(0, 1), 1.1)
			"hasta":
				for k in 3: bitki("Kamış", p + [Vector2(-20, -6), Vector2(-9, -11), Vector2(17, -8)][k], 0.9, k % 2 == 0)
				x.h = hayvan("turna_kusu", p, 35.0, 42.0)
				x.h.bak(1.0 if int(x.i) % 2 == 0 else -1.0)
	# ---- çizimler
	func _tuy_ciz(n: Node2D, x: Dictionary, ad: String, kac: int) -> void:
		if x.hal == 0 or x.al: return
		var tx: Texture2D = oyun.env.ikon_al(ad)
		if tx == null: return
		var k := clampf(float(x.ht) / 0.9, 0.0, 1.0)
		for i in kac:
			var y := -26.0 * (1.0 - k) - 1.0
			var p := Vector2(-6.0 + i * 11.0 + sin(k * 7.0 + i * 2.0) * 6.0 * (1.0 - k), y + i * 3.0)
			if kac == 1: p.x += 6.0
			n.draw_set_transform(p, sin(k * 6.0 + i) * 0.5 * (1.0 - k) + i * 0.5, Vector2.ONE)
			n.draw_texture_rect(tx, Rect2(-5, -5, 10, 10), false)
			n.draw_set_transform(Vector2.ZERO)
	func _kartal_ciz(n: Node2D, x: Dictionary) -> void:
		if x.hal > 0: return
		var tx: Texture2D = I.doku("res://art/canli_kartal.png")
		var fr := 2 + int(sin(t * 2.2 + x.i) > 0.2)      # tünekte kanadını toplar, arada silkinir
		if fmod(t + x.i * 1.7, 4.2) < 0.5: fr = int(t * 12.0) % 6
		n.draw_texture_rect_region(tx, Rect2(-18, -70, 36, 47), Rect2(fr * 36, 0, 36, 47))
	func _pul_ciz(n: Node2D, x: Dictionary) -> void:
		if x.al: return
		n.draw_circle(Vector2(0, 0), 6.0, Color(0.16, 0.12, 0.06, 0.35))
		var tx: Texture2D = oyun.env.ikon_al("Kertenkele pulu")
		if tx != null: n.draw_texture_rect(tx, Rect2(-5, -7, 10, 10), false)
		var k := fmod(t * 0.8 + x.i * 0.3, 1.0)
		if k < 0.25: _parla(n, Vector2(3, -6), 1.0 - k * 4.0)
	func _parla(n: Node2D, p: Vector2, g: float, c := Color("#fffbe0")) -> void:
		var r := 1.0 + 3.0 * g
		n.draw_rect(Rect2(p.x - r, p.y, 2.0 * r + 1.0, 1), Color(c, g)); n.draw_rect(Rect2(p.x, p.y - r, 1, 2.0 * r + 1.0), Color(c, g))
	func _yuva_ciz(n: Node2D, x: Dictionary) -> void:
		n.draw_texture(I.doku("res://art/yan/nes_nest.png"), Vector2(-8, -6))
		for i in (3 if not x.al else 2): n.draw_texture_rect(I.doku("res://art/yan/nes_egg.png"), Rect2(-7 + i * 4.4, -9 - (i % 2), 5, 5), false)
		if not x.al:
			var tx: Texture2D = oyun.env.ikon_al("Ördek tüyü")
			if tx != null: n.draw_texture_rect(tx, Rect2(-13, 0, 8, 8), false)
	# ---- hâller
	func _hal(x: Dictionary, d: float, dt: float) -> void:
		x.ht += dt
		match cesit():
			"tuy":
				if x.hal == 0:
					var h = x.h
					h.r.frame = 0 if fmod(t + x.i, 3.0) < 2.2 else 1 + int(t * 5.0) % 3      # arada bir yem arar
					if d < float(D.kac):
						_kalk(x)
						h.n.visible = false
						oyun.ses.dosya("canli/atk_turna_kusu", 0.6, 1.05)
				x.n.queue_redraw()
			"tunek":
				x.h.queue_redraw(); x.n.queue_redraw()
				if x.hal == 0 and d < float(D.kac):
					x.hal = 1; x.ht = 0.0
					oyun.ses.dosya("canli/atk_kartal", 0.65, 1.0)
					var yon := Vector2(signf(x.p.x - P().x + 0.1) * 210.0, -60.0)
					Kus.ucur(oyun, x.p, yon, 2.6, 46.0, 120.0, I.doku("res://art/canli_kartal.png"), 36.0)
			"pul":
				x.n.modulate.a = clampf((float(D.gor) - d) / 22.0, 0.0, 1.0)
				x.n.queue_redraw()
			"yuva":
				x.n.queue_redraw()
				x.h.r.frame = 1 + int(t * 7.0) % 4 if x.al and x.ht < 1.2 else 0
			"kuytu": x.n.modulate.a = 0.0 if x.al else clampf((100.0 - d) / 30.0, 0.0, 1.0)
			"hasta": _hasta(x)
	func _kalk(x: Dictionary) -> void:
		x.hal = 1; x.ht = 0.0
		var v: Vector2 = x.p - P()
		if v.length() < 1.0: v = Vector2.RIGHT
		v = v.normalized()
		Kus.ucur(oyun, x.p, Vector2(signf(v.x + 0.01) * 240.0, v.y * 70.0 - 40.0), 3.0, 8.0, 120.0)
		I.kisa("wind", 0.5, 2.4, 0.5)
		for i in 5: oyun.parca(x.p + Vector2(randf_range(-8, 8), -8), Vector2(randf_range(-18, 18), -10.0 - randf() * 14.0), 0.7, Color("#c8d8e2"))
	func _hasta(x: Dictionary) -> void:
		var h = x.h
		if x.hal == 0:      # yatıyor: boynu yerde, soluk alıp veriyor
			h.r.rotation = (-1.32 if not h.r.flip_h else 1.32)
			h.r.position = Vector2(-9.0 if h.r.flip_h else 9.0, -5.0 + sin(t * 2.4 + x.i) * 0.7)
			h.r.modulate = Color(0.80, 0.86, 0.78)
			return
		if x.hal == 1:      # doğruluyor, iki kez silkiniyor
			var k := clampf(float(x.ht) / 0.9, 0.0, 1.0)
			h.r.rotation = lerpf(-1.32 if not h.r.flip_h else 1.32, 0.0, k)
			h.r.position = Vector2(lerpf(-9.0 if h.r.flip_h else 9.0, 0.0, k), lerpf(-5.0, 0.0, k))
			h.r.modulate = Color(0.80, 0.86, 0.78).lerp(Color.WHITE, k)
			if k >= 1.0: h.r.frame = 1 + int(t * 9.0) % 4
			if x.ht > 2.1:
				h.n.visible = false
				_kalk(x)
				x.hal = 2
				oyun.ses.dosya("canli/atk_turna_kusu", 0.7, 1.0)
	func _alinir(x: Dictionary) -> bool:
		if x.al: return false
		if cesit() == "tuy" or cesit() == "tunek": return x.hal == 1 and x.ht > 0.8
		return true
	func _en():
		var en = null
		for x in L:
			if x.al: continue
			if en == null or x.p.distance_to(P()) < en.p.distance_to(P()): en = x
		return en
	func bulunan() -> int:
		var s := 0
		for i in int(D.adet): s += mini(1, say_("b%d" % i))
		return s
	func _tamam() -> bool:
		if gidiyor > 0.0: return false
		if _en() == null: return true
		if D.has("yerden") and say_(str(D.yerden)) >= int(D.gerek): return true
		if D.has("yeter"):
			for n in D.yeter: if oyun.gorev.sahip(n) < int(D.yeter[n]): return false
			return true
		return false
	func tik(dt: float) -> void:
		super(dt)
		gidiyor = maxf(0.0, gidiyor - dt)
		for x in L: _hal(x, x.p.distance_to(P()), dt)
		if _tamam():
			sozler()
			bitti = true
			return
		var en = _en()
		if en == null: return
		var d: float = en.p.distance_to(P())
		if cesit() == "kuytu": _ruzgar(en, d, dt)
		if not D.has("ses_r") or d > float(D.ses_r) or (en.hal > 0): return
		ses_t -= dt
		if ses_t > 0.0: return
		var k := d / float(D.ses_r)
		var A: Array = D.get("aralik", [0.6, 1.8])
		ses_t = float(A[0]) + float(A[1]) * k
		cal(D.ses, (0.62 - 0.45 * k) * float(D.get("guc", 1.0)))
		ses_yazi(en.p, float(D.get("gor", 100.0)), str(D.isaret), Color(str(D.get("renk", "#e6f2ff")), 1.0 - 0.55 * k), 7 + int(4.0 * (1.0 - k)))
	func _ruzgar(en, d: float, dt: float) -> void:
		kuvvet = move_toward(kuvvet, clampf((d - 46.0) / 170.0, 0.0, 1.0), dt * 1.6)
		yelde += dt * (90.0 + 170.0 * kuvvet)
		ses_t -= dt
		if ses_t <= 0.0:
			ses_t = 1.1
			I.kisa("wind", 0.62 * kuvvet, 0.75 + 0.35 * kuvvet, 1.9)
			if kuvvet > 0.6 and randf() < 0.45: oyun.yazi(P() + Vector2(randf_range(-40, 40), -34), "vuuu", Color(0.86, 0.94, 1.0, 0.8), 8)
		if kuvvet < 0.08 and en.hal == 0:
			en.hal = 1
			oyun.yazi(P() + Vector2(0, -32), "Rüzgâr sustu", Color("#e8f4ff"), 9)
	func ust_ciz(n: Node2D) -> void:
		if cesit() != "kuytu" or kuvvet <= 0.03: return
		# rüzgârın çizgileri: ekranda soldan sağa savrulur, kuytuya yaklaştıkça seyrelir
		var o := P() + Vector2(-230, -125)
		for i in int(26.0 * kuvvet):
			var hiz := 1.0 + fmod(i * 0.37, 0.8)
			var x := fmod(i * 97.3 + yelde * hiz * 1.7, 470.0)
			var y := fmod(i * 61.7, 250.0) + sin(yelde * 0.02 + i) * 6.0
			var b := 12.0 + fmod(i * 13.1, 22.0)
			n.draw_line(o + Vector2(x, y), o + Vector2(x + b, y - 1.5), Color(0.92, 0.97, 1.0, 0.34 * kuvvet), 1.0)
	func noktalar() -> Array:
		var en = _en()
		return [en.p] if en != null and _alinir(en) and en.p.distance_to(P()) < 48.0 else []
	func hedef() -> Dictionary:
		var en = _en()
		if en == null: return {}
		if cesit() == "tunek": return {daire = en.p + en.of, r = 200.0, ad = str(D.yer)}
		return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, bulunan(), int(D.adet)]
	func r_() -> float: return float(D.get("r", 20.0))
	func istem() -> Array:
		var en = _en()
		return [str(D.f), false] if en != null and _alinir(en) and en.p.distance_to(P()) < r_() else ["", false]
	func f() -> bool:
		var en = _en()
		if en == null or not _alinir(en) or en.p.distance_to(P()) >= r_(): return false
		if float(D.get("sn", 0.0)) > 0.0: I.is_baslat(str(D.get("cubuk", D.f)), float(D.sn), _oldu.bind(en), en.p)
		else: _oldu(en)
		return true
	func _oldu(x: Dictionary) -> void:
		if x.al or bitti: return
		if D.has("kul"):
			if not I.harca(D.kul):
				oyun.env.mesaj("Malzeme eksik", true)
				return
			for n in D.kul: I.ucur(n, x.p + Vector2(0, -6))
		x.al = true
		x.ht = 0.0
		var i := bulunan()
		I.say["b%d" % x.i] = 1
		var V = D.get("ver", {})
		if V is Array: V = V[x.i]
		var y := 0
		for n in V:
			ver_(n, int(V[n]), P() + Vector2(0, -26 - y * 9))
			y += 1
		oyun.ses.cal("found", 0.6)
		I.fx(str(D.get("fx", "toz")), x.p)
		if cesit() == "hasta":
			x.hal = 1
			gidiyor = 3.4
		if cesit() == "yuva": oyun.ses.dosya("canli/quack_836_hurt", 0.5, 0.9)
		var S: Array = D.get("bulundu", [])
		if i < S.size(): I.soyle(I.veren(), str(S[i]))
		var B: Array = D.get("benler", [])
		if i < B.size() and str(B[i]) != "": oyun.balon(str(B[i]), 2.4)
		oyun.gorev._kart()

# ------------------------------------------------------------------ turnalar (T8): ilk rüzgârda ikisi işaretin üstünden geçer
class Turnalar extends Adim2:
	var g := 0.0
	var no := 0
	func hedef() -> Dictionary: return {}
	func kart() -> String: return str(D.yaz)
	func tik(dt: float) -> void:
		super(dt)
		if uzak() > 220.0: return
		var o := g
		g += dt
		I.yel = 1.0
		if o == 0.0 or fmod(g, 1.5) < dt: I.kisa("wind", 0.55, 1.1, 2.0)
		if randf() < dt * 16.0: oyun.parca(P() + Vector2(-190, randf_range(-90, 60)), Vector2(randf_range(120, 190), randf_range(-14, 10)), 1.5, [Color("#c8d49a"), Color("#e6e0b8"), Color("#9ab06a")][randi() % 3])
		if no == 0 and g > 1.3:
			no = 1
			oyun.ses.dosya("canli/atk_turna_kusu", 0.55, 1.0)
			Kus.ucur(oyun, yer() + Vector2(-270, 10), Vector2(560, -14), 5.0, 74.0, 78.0, null, 0.0, false)
		if no == 1 and g > 1.95:
			no = 2
			Kus.ucur(oyun, yer() + Vector2(-285, 22), Vector2(570, -10), 5.0, 58.0, 62.0, null, 0.0, false)
		if no == 2 and g > 3.0:
			no = 3
			sozler()
			oyun.ses.dosya("canli/atk_turna_kusu", 0.4, 1.12)
		if no == 3 and g > 5.4:
			no = 4
			if oyun.gorev.bitti("SA3") and D.has("ben"): oyun.balon(str(D.ben), 3.0)
		if g > 6.8: bitti = true

# ------------------------------------------------------------------ turba (SA2): çamurdan kabarcık çıkar, kesince gazı mavi parlar
class Turba extends Adim2:
	var L: Array = []
	var tara := 0.0
	var ses_t := 0.5
	var gaz: Array = []        # [{p, t}]
	var son := 0.0
	func tik(dt: float) -> void:
		super(dt)
		for z in gaz.duplicate():
			z.t += dt
			if z.t > 3.2: gaz.erase(z)
		if say_(str(D.yerden)) >= int(D.gerek):      # son alev de görülsün
			son += dt
			if son > 1.6:
				sozler()
				bitti = true
			return
		tara -= dt
		if tara <= 0.0:
			tara = 0.8
			L = []
			var m: Vector2 = I.yer_of(D.m)
			for d in oyun.dugumler: if d.ad == str(D.yerden) and d.canli and d.position.distance_to(m) < I.DAIRE + 12.0: L.append(d)
		var en = null
		for d in L: if is_instance_valid(d) and d.canli and (en == null or d.position.distance_to(P()) < en.position.distance_to(P())): en = d
		if en == null: return
		var u: float = en.position.distance_to(P())
		if u > float(D.ses_r): return
		ses_t -= dt
		if ses_t > 0.0: return
		var k := u / float(D.ses_r)
		ses_t = 0.7 + 1.5 * k
		cal(["blub", 1.0], 0.6 - 0.42 * k)
		ses_yazi(en.position, 110.0, "blup", Color(0.78, 0.9, 1.0, 1.0 - 0.5 * k), 7 + int(4.0 * (1.0 - k)))
	func toplandi(d) -> void:
		if d.ad != str(D.yerden): return
		gaz.append({p = d.position, t = 0.0})
		oyun.ses.cal("magic", 0.5, 0.6)
		I.kisa("wind", 0.5, 2.0, 0.6)
	func ust_ciz(n: Node2D) -> void:
		for d in L:
			if not is_instance_valid(d) or not d.canli or d.position.distance_to(P()) > 240.0: continue
			for i in 4:      # kabarcık şişer, patlar
				var f := fmod(t * (0.5 + 0.13 * i) + i * 0.31, 1.0)
				var p: Vector2 = d.position + Vector2([-9, 7, -3, 12][i], [3, 4, 7, 0][i])
				var r := 0.8 + 2.4 * f
				if f < 0.86:
					n.draw_circle(p + Vector2(0, -r), r, Color(0.36, 0.40, 0.26, 0.95)); n.draw_arc(p + Vector2(0, -r), r, 0, TAU, 12, Color(0.62, 0.70, 0.46, 0.9), 0.8)
					n.draw_rect(Rect2(p.x - r * 0.5, p.y - r * 1.5, 1, 1), Color(1, 1, 1, 0.8))
				else: n.draw_arc(p + Vector2(0, -3), 4.0, PI, TAU, 10, Color(0.8, 0.9, 0.6, 0.6), 0.8)
		for z in gaz:
			var a := clampf(3.2 - float(z.t), 0.0, 1.0) * clampf(float(z.t) * 5.0, 0.0, 1.0)
			n.draw_circle(z.p + Vector2(0, -6), 20.0 + 3.0 * sin(t * 9.0), Color(0.25, 0.5, 1.0, 0.13 * a))
			for i in 6:
				var h := (9.0 + 7.0 * sin(t * (7.0 + i) + i * 2.0)) * a
				var x := -10.0 + i * 4.0
				n.draw_rect(Rect2(z.p.x + x, z.p.y - h, 3, h), Color(0.22, 0.45, 1.0, 0.75 * a)); n.draw_rect(Rect2(z.p.x + x + 1, z.p.y - h * 0.6, 1, h * 0.6), Color(0.75, 0.92, 1.0, 0.95 * a))
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, mini(say_(str(D.yerden)), int(D.gerek)), int(D.gerek)]

# ------------------------------------------------------------------ yaprak (SA5): Kayalık Dağ'da rüzgârın mor yaprakları kekik tarlasına götürür
class Yaprak extends Adim2:
	var yol: Array = []
	var i := 0
	var p := Vector2.ZERO
	var ucuyor := false
	var vardi := false
	var ara := 1.2
	var kekik: Array = []
	func aktif() -> bool: return not yol.is_empty()
	func kart() -> String:
		if vardi: return "Kekik tarlasını buldun: topla"
		return "Rüzgârın yapraklarını izle" if aktif() else str(D.yaz)
	func hedef() -> Dictionary:
		if aktif(): return {nokta = yol[-1] if vardi else p, ad = "Kekik tarlası" if vardi else str(D.yer)}
		return {item = str(D.yerden), bios = [int(D.bio)]}
	func tik(dt: float) -> void:
		super(dt)
		if say_(str(D.yerden)) >= int(D.gerek):
			sozler()
			bitti = true
			return
		if not aktif():
			if oyun.bio_at(P()) != int(D.bio): return
			ara -= dt
			if ara <= 0.0: _basla()
			return
		var d: float = p.distance_to(P())
		if d > 900.0:      # çok uzaklaştı: rüzgâr onu yeniden bulur
			_topla()
			return
		if vardi: return
		if fmod(t, 0.9) < dt and d < 240.0: I.kisa("wind", 0.4 * (1.0 - d / 260.0), 1.5, 1.2)
		if not ucuyor:
			if i >= yol.size() - 1:
				if d < 90.0:
					vardi = true
					if D.has("ben"): oyun.balon(str(D.ben), 2.6)
					oyun.gorev._kart()
			elif d < 84.0:
				i += 1
				ucuyor = true
			return
		if d > 260.0: return
		var v: Vector2 = yol[i] - p
		if v.length() < 3.0: ucuyor = false
		else: p += v.normalized() * minf(v.length(), 98.0 * dt)
	func _kuru(a: Vector2, b: Vector2) -> bool:      # yolun üstünde su yok
		var n := int(a.distance_to(b) / 14.0) + 1
		for k in n + 1: if oyun.tile_at(a.lerp(b, float(k) / n)) > 2: return false
		return true
	func _basla() -> void:
		ara = 2.0
		var b := P()
		var h := Vector2.INF
		for j in 160:
			var c := b + Vector2.from_angle(randf() * TAU) * randf_range(360.0, 560.0)
			if oyun.bio_at(c) != int(D.bio) or oyun.engel(c, 14.0) or not _kuru(b, c): continue
			var ac := 0
			for k in 8: if not oyun.engel(c + Vector2.from_angle(k / 8.0 * TAU) * 26.0, 5.0): ac += 1
			if ac >= 7:
				h = c
				break
		if h == Vector2.INF: return
		yol = [b + (h - b).normalized() * 46.0]
		var yan := (h - b).normalized().orthogonal()
		for k in 3:
			var o := b.lerp(h, (k + 1) / 4.0)
			var c := o
			for j in 24:
				c = o + yan * randf_range(24.0, 74.0) * (1.0 if (k + j / 8) % 2 == 0 else -1.0)
				if oyun.tile_at(c) <= 2 and not oyun.engel(c, 6.0): break
			yol.append(c)
		yol.append(h)
		p = yol[0]; i = 0; ucuyor = false; vardi = false
		oyun.balon("Mor yapraklar… rüzgâr onları nereden getiriyor?", 3.0)
		I.kisa("wind", 0.6, 1.2, 2.0)
		# tarla: kayaların arasında beş kök kekik
		bitki("Kireçtaşı", h + Vector2(-44, -16), 0.95); bitki("Kireçtaşı", h + Vector2(42, -20), 0.8, true); bitki("Kireçtaşı", h + Vector2(50, 12), 0.55)
		var K: Array = []
		for j in 60:
			if K.size() >= 5: break
			var c := h + Vector2(randf_range(-30, 32), randf_range(-16, 20))
			var olur: bool = not oyun.engel(c, 4.0)
			for q in K: if q.distance_to(c) < 13.0: olur = false
			if olur: K.append(c.round())
		for c in K:
			oyun.dugum_ekle(str(D.yerden), c)
			kekik.append(oyun.dugumler[-1])
		oyun.gorev._kart()
	func _topla() -> void:
		yol = []; vardi = false; i = 0; ara = 2.0
		for n in dugumler: if is_instance_valid(n): n.queue_free()
		dugumler = []
		for n in kekik:
			oyun.dugumler.erase(n)
			if is_instance_valid(n): n.queue_free()
		kekik = []
	func ust_ciz(n: Node2D) -> void:
		if not aktif() or vardi: return
		var R := [Color("#b884e6"), Color("#8e4cc8"), Color("#dcb4ff"), Color("#7a3ab0")]
		for k in 13:
			var f := t * (1.5 + 0.09 * k) + k * 1.9
			var r := 9.0 + 7.0 * sin(t * 0.8 + k * 1.3) + (6.0 if ucuyor else 0.0)
			var y := p + Vector2(cos(f) * r * 1.5, sin(f * 1.2) * r * 0.6 - 13.0)
			var a := f * 2.0
			var u := Vector2.from_angle(a) * 2.6
			var w := u.orthogonal() * 0.55
			n.draw_colored_polygon(PackedVector2Array([y - u, y + w, y + u, y - w]), R[k % 4])
		for k in 3: n.draw_arc(p + Vector2(0, -13), 13.0 + k * 5.0, t * 3.0 + k * 2.0, t * 3.0 + k * 2.0 + 1.6, 10, Color(0.93, 0.88, 1.0, 0.35), 1.0)
	func temizle() -> void:
		if bitti:
			I.sonra_sil(kekik)
			super()
		else: _topla()

# ------------------------------------------------------------------ mavi ışıklar (SA7): iksiri içenin gördüğü üç ışık
class Mavi extends Adim2:
	var L: Array = []          # [{p, l}]
	var durak: Array = []
	var i := 0
	var gidiyor := false
	var son := -1.0
	func korur() -> bool: return true      # iksir gece gözünü açık tutar: mor ışık dokunmaz
	func _isik(p: Vector2) -> void:
		L.append({p = p, l = isik(p + Vector2(0, -8), 74.0, Color(0.42, 0.66, 1.0), 1.0)})
		oyun.ses.dosya("muzik/glass_%d" % [88, 91, 96][mini(L.size() - 1, 2)], 0.5, 0.75)
	func _sec(b: Vector2, r0: float, r1: float) -> Vector2:
		for j in 60:
			var c: Vector2 = I.bos_yer(b, r0, r1, 8.0, int(D.bio))
			if c != Vector2.INF and (j > 40 or I._yol_acik(b, c)): return c
		return b + Vector2(60, 0)
	func kur() -> void:
		durak = [_sec(P(), 78.0, 104.0)]
		durak.append(_sec(durak[0], 170.0, 230.0))
		durak.append(_sec(durak[1], 170.0, 230.0))
		_isik(durak[0])
		if D.has("ben"): oyun.balon(str(D.ben), 3.0)
	func hedef() -> Dictionary: return {nokta = L[0].p, ad = str(D.yer)} if son < 0.0 else {}
	func kart() -> String: return str(D.yaz)
	func tik(dt: float) -> void:
		super(dt)
		if fmod(t, 1.7) < dt: oyun.ses.dosya("muzik/glass_93", 0.13, 0.5)
		if son >= 0.0:      # üçü çevresinde döner, gözleri kapanır
			son += dt
			for k in L.size():
				var h := P() + Vector2.from_angle(son * 1.5 + k * TAU / 3.0) * Vector2(30, 17)
				L[k].p = L[k].p.lerp(h, minf(1.0, dt * 3.0))
			if son > 5.2: bitti = true
		else:
			var d: float = L[0].p.distance_to(P())
			if gidiyor:
				if d < 250.0:
					var v: Vector2 = durak[i] - L[0].p
					if v.length() < 3.0:
						gidiyor = false
						if L.size() < 3: _isik(durak[i] + Vector2(randf_range(-16, 16), -14))
					else: L[0].p += v.normalized() * minf(v.length(), 94.0 * dt)
			elif d < 64.0:
				if i >= 2:
					son = 0.0
					if D.has("sonben"): oyun.balon(str(D.sonben), 3.0)
				else:
					i += 1
					gidiyor = true
			for k in range(1, L.size()):
				var h: Vector2 = L[0].p + Vector2(-16 + 32 * (k - 1), 12) + Vector2(sin(t * 2.0 + k * 2.0) * 7.0, cos(t * 1.7 + k) * 4.0)
				L[k].p = L[k].p.lerp(h, minf(1.0, dt * 2.6))
		for x in L: x.l.position = x.p + Vector2(0, -8)
	func ust_ciz(n: Node2D) -> void:
		for k in L.size():
			var p: Vector2 = L[k].p + Vector2(sin(t * 3.1 + k * 2.0) * 3.0, -13.0 + sin(t * 4.3 + k) * 3.0)
			var g := 0.85 + 0.15 * sin(t * 8.0 + k)
			for j in 4: n.draw_circle(p, 15.0 - j * 3.4, Color(0.30, 0.55, 1.0, 0.09 * g))
			n.draw_circle(p, 3.0, Color(0.62, 0.84, 1.0, 0.95)); n.draw_circle(p, 1.6, Color(0.96, 1.0, 1.0))
			for j in 5: n.draw_rect(Rect2(p.x + sin(t * 5.0 + j * 1.7 + k) * 4.0, p.y + 5.0 + j * 3.0, 1, 1), Color(0.6, 0.8, 1.0, 0.7 - j * 0.13))

# ------------------------------------------------------------------ yol (AL6, KH6): kişiyle birlikte uzun bir yürüyüş
class Yol extends Adim2:
	var faz := "git"           # git · tepe · don
	var R: Array = []          # gidilecek noktalar, sırayla
	var gidilen := 0.0
	var toplam := 1.0
	var laf := 0
	var L: Array = []
	var gec := {}
	var cikti := false
	var bekle := 0.0
	var gel_t := 0.0
	var tt := 0.0              # tepede geçen süre
	var no := 0
	func kisi(): return oyun.gorev.kisi(I.veren())
	func ev() -> Vector2: return kisi().get_meta("ev") if kisi().has_meta("ev") else kisi().position
	func _yol(ters: bool) -> void:
		R = []
		for q in D.yol: R.append(Vector2(float(q[0]), float(q[1])))
		if ters:
			R.reverse()
			R.pop_front()
			R.append(ev())
		var o: Vector2 = kisi().position
		toplam = 0.0
		for q in R:
			toplam += o.distance_to(q)
			o = q
		gidilen = 0.0
	func kur() -> void:
		var k = kisi()
		if k == null: return
		I.evde(k)      # önceki yürüyüşten dönüyorsa hemen yerine
		k.set_meta("ev", k.position)
		_yol(false)
	func hedef() -> Dictionary: return {kisi = kisi(), ad = str(D.yer)}
	func kart() -> String:
		if not L.is_empty(): return str(D.can.yaz)
		return str(D.yaz) if faz != "don" else str(D.don)
	func tik(dt: float) -> void:
		super(dt)
		var k = kisi()
		for i in range(L.size() - 1, -1, -1): if not is_instance_valid(L[i]) or L[i].olu >= 0.0: L.remove_at(i)
		if not L.is_empty():
			_dovus(k, dt)
			return
		if cikti and bekle >= 0.0:      # tehlike geçti
			bekle = -1.0
			if D.can.has("sonra"): I.soyle(I.veren(), str(D.can.sonra))
			oyun.gorev._kart()
		gel_t = maxf(0.0, gel_t - dt)
		if k.position.distance_to(P()) > 160.0:
			k.spr.position.y = 0.0
			if gel_t <= 0.0:
				gel_t = 9.0
				I.soyle(I.veren(), str(D.gel))
			return
		if faz == "tepe":
			_tepe(k, dt)
			return
		if R.is_empty():
			k.spr.position.y = 0.0
			if faz == "git" and D.has("tepe"):
				faz = "tepe"
				tt = 0.0
				return
			sozler()
			bitti = true
			return
		var v: Vector2 = R[0] - k.position
		var adim := float(D.get("hiz", 66.0)) * dt
		if v.length() <= adim:
			k.position = R[0]
			R.pop_front()
			adim = v.length()
		else: k.position += v.normalized() * adim
		gidilen += adim
		k.spr.position.y = -absf(sin(t * 9.0)) * 2.0
		if faz != "git": return
		var kes := gidilen / maxf(1.0, toplam)
		var S: Array = D.get("laf", [])
		if laf < S.size() and kes >= float(S[laf][0]) and not I.konusuyor():
			I.soyle(I.veren(), str(S[laf][1]))
			laf += 1
		if D.has("can") and D.can.has("kesir") and not cikti and kes >= float(D.can.kesir): _cikar(k)
	func _cikar(k) -> void:
		cikti = true
		bekle = 0.0
		I.sus()
		if D.can.has("soz"): I.soyle(I.veren(), str(D.can.soz), 1.6)
		ses()
		for i in int(D.can.kac):
			var c = I.canavar(str(D.can.k), k.position, 120.0, 185.0)
			if c != null: L.append(c)
		oyun.gorev._kart()
	func _dovus(k, dt: float) -> void:
		k.spr.position.y = 0.0
		bekle += dt
		var sk: bool = oyun.sakin()
		if not sk: for c in L: c.mad = true
		I.yaklas(L, k.position)
		if I.takilan(L, gec, dt):
			var y = I.canavar(str(D.can.k), P(), 90.0, 150.0)
			if y != null: L.append(y)
		if sk and bekle > 7.0:      # hikâye modunda saldırmazlar: koklar, giderler
			I.canavar_sil()
			L.clear()
	## doruk (KH6): bağırır, yankısı döner, yankı bir vaşağı uyandırır
	func _tepe(k, dt: float) -> void:
		var T: Dictionary = D.tepe
		tt += dt
		if no == 0 and tt > 0.5:
			no = 1
			I.sus()
			I.soyle(I.veren(), str(T.soz), 2.2)
			oyun.yazi(k.position + Vector2(0, -46), str(T.bagir), Color("#fff2c0"), 14)
			oyun.ses.cal("horn", 0.4, 1.5)
		var Y: Array = T.yanki
		if no >= 1 and no <= Y.size() and tt > 0.9 + no * 1.0:
			oyun.yazi(k.position + Vector2(-60 + (no % 2) * 120, -40 - no * 12), str(Y[no - 1]), Color(1.0, 0.96, 0.82, 0.85 - no * 0.2), 12 - no * 2)
			oyun.ses.cal("horn", 0.22 / no, 1.5 - no * 0.06)
			no += 1
		if no > Y.size() and tt > 1.6 + Y.size() and not cikti: _cikar(k)
		if cikti and L.is_empty() and tt > 3.0 + Y.size():
			faz = "don"
			_yol(true)
			oyun.gorev._kart()
	func temizle() -> void:
		super()
		I.canavar_sil()
		var k = kisi()
		if k == null: return
		k.spr.position.y = 0.0
		if not bitti or D.has("don"): I.evde(k)      # bitince geri dönmüştür; bayılınca hemen evindedir

## kişi evinden uzaktaki işin başındayken yapılan iş (AL6: köprü başı). Kayıttan açılınca kişi yine oradadır
class YapUzak extends "res://scripts/is_adim.gd".Yap:
	func kur() -> void:
		var k = oyun.gorev.kisi(I.veren())
		var y := Vector2(float(D.kisi[0]), float(D.kisi[1]))
		if k == null or k.position.distance_to(y) < 80.0: return
		if not k.has_meta("ev"): k.set_meta("ev", k.position)
		k.position = y

# ------------------------------------------------------------------ kova (AL8): kızgın bıçak üç kovaya sırayla
class Kova extends Adim2:
	var el := -1.0             # maşadaki bıçağın kalan süresi
	var son := 0.0
	func ocak() -> Vector2: return I.yer_of(D.ocak)
	func noktalar() -> Array:
		if son > 0.0: return []
		return [yer()] if el > 0.0 else [ocak()]
	func hedef() -> Dictionary: return {nokta = yer() if el > 0.0 else ocak(), ad = str(D.yer)}
	func kart() -> String: return str(D.yaz) if el > 0.0 else "Kızgın bıçağı ocaktan al"
	func istem() -> Array:
		if son > 0.0: return ["", false]
		if el > 0.0: return [str(D.f), false] if uzak() < 18.0 else ["", false]
		return ["Kızgın bıçağı maşayla al", false] if ocak().distance_to(P()) < 22.0 else ["", false]
	func f() -> bool:
		if son > 0.0: return uzak() < 40.0
		if el > 0.0:
			if uzak() >= 18.0: return false
			el = -1.0
			son = 1.7
			oyun.oyuncu.bak(yer() - P())
			I.kisa("wind", 0.7, 3.0, 0.8)
			oyun.ses.cal("splash", 0.6, 1.3)
			for i in 14: oyun.parca(yer() + Vector2(randf_range(-6, 6), -9), Vector2(randf_range(-9, 9), -20.0 - randf() * 22.0), 1.0, Color(1, 1, 1, 0.65))
			oyun.yazi(yer() + Vector2(0, -26), "Tısss!", Color("#eaf6ff"), 11)
			return true
		if ocak().distance_to(P()) >= 22.0: return false
		I.is_baslat("Bıçak kızarıyor", 0.7, _aldi, ocak())
		return true
	func _aldi() -> void:
		el = float(D.sure)
		oyun.ses.cal("clank", 0.5, 1.2)
		I.fx("kivilcim", ocak() + Vector2(0, -8))
		oyun.gorev._kart()
	func tik(dt: float) -> void:
		super(dt)
		if son > 0.0:
			var o := son
			son -= dt
			if o > 1.0 and son <= 1.0:
				ses()
				oyun.yazi(yer() + Vector2(0, -24), str(D.sonuc), Color(str(D.get("renk", "#ffe6a0"))), 11)
				if D.has("fx"): I.fx(str(D.fx), yer() + Vector2(0, -6))
				I.sus()
				sozler()
				I.say["kova"] = int(D.i) + 1
			if son <= 0.0: bitti = true
			return
		if el > 0.0:
			el -= dt
			if randf() < dt * 14.0: oyun.parca(_uc(), Vector2(randf_range(-8, 8), -12.0), 0.3, Color("#ffb060"))
			if el <= 0.0:
				el = -1.0
				oyun.yazi(P() + Vector2(0, -28), "Karardı", Color("#b0a8a0"), 9)
				I.sus()
				sozler("gec")
				oyun.gorev._kart()
	func _uc() -> Vector2: return P() + Vector2(oyun.oyuncu.bakis.x * 13.0 if absf(oyun.oyuncu.bakis.x) > 0.1 else 9.0, -12.0)
	func ust_ciz(n: Node2D) -> void:
		if el <= 0.0: return
		var k := clampf(el / float(D.sure), 0.0, 1.0)
		var c := Color("#5a4038").lerp(Color("#ffb648"), k)
		var u := _uc()
		var y := 1.0 if u.x >= P().x else -1.0
		n.draw_circle(u + Vector2(4 * y, -2), 9.0, Color(1.0, 0.5, 0.15, 0.22 * k))
		n.draw_line(u + Vector2(-9 * y, 4), u + Vector2(-1 * y, 1), Color("#4a4a52"), 2.0)
		n.draw_line(u + Vector2(-1 * y, 1), u + Vector2(11 * y, -4), Color("#2a1410"), 4.0)
		n.draw_line(u + Vector2(-1 * y, 1), u + Vector2(11 * y, -4), c, 2.4)
		n.draw_line(u + Vector2(1 * y, 0), u + Vector2(9 * y, -4), c.lightened(0.45), 0.8)
		# soğuma çubuğu ayağın altında
		var b := P() + Vector2(-14, 7)
		n.draw_rect(Rect2(b.x - 1, b.y - 1, 30, 5), Color(0.06, 0.05, 0.04, 0.8)); n.draw_rect(Rect2(b.x, b.y, 28.0 * k, 3), c)

# ------------------------------------------------------------------ çamur (VE6): zırhla sessizce yürü
class Camur extends Adim2:
	var m := Vector2.INF
	var yol := 0.0
	var onceki := Vector2.INF
	var sik := 0.0
	var laf := 0
	func kur() -> void:
		var v: Vector2 = I.yer_of([I.veren(), 0, 24])
		for r in range(1, 26):      # Veli'ye en yakın çamur
			var en := Vector2.INF
			for k in 32:
				var q := v + Vector2.from_angle(k / 32.0 * TAU) * r * 14.0
				if oyun.camur_mu(q) and oyun.camur_mu(q + Vector2(18, 0)) and oyun.camur_mu(q + Vector2(-18, 0)) and not oyun.engel(q, 6.0) and (en == Vector2.INF or q.distance_to(P()) < en.distance_to(P())): en = q
			if en != Vector2.INF:
				m = en
				break
	func hedef() -> Dictionary: return {nokta = m, ad = str(D.yer)} if m != Vector2.INF and not oyun.camur_mu(P()) else {}
	func noktalar() -> Array: return [m] if m != Vector2.INF and not oyun.camur_mu(P()) else []
	func kart() -> String: return "%s · %%%d" % [D.yaz, int(yol / float(D.yol) * 10.0) * 10]
	func tik(dt: float) -> void:
		super(dt)
		sik = maxf(0.0, sik - dt)
		var o = oyun.oyuncu
		var d := 0.0 if onceki == Vector2.INF else minf(onceki.distance_to(P()), 6.0)
		onceki = P()
		if m == Vector2.INF: bitti = true      # çamur yoksa iş takılmaz
		if not oyun.camur_mu(P()) or d <= 0.0: return
		if o.hiz_kip == 2 or o.atilma > 0.0:
			if sik <= 0.0:
				sik = 0.7
				oyun.ses.cal("coin", 0.5, 0.6)
				oyun.yazi(P() + Vector2(randf_range(-6, 6), -28), "şıkır", Color("#ffcf8a"), 9)
				if randf() < 0.4: sozler("kostu")
			return
		var on := int(yol / float(D.yol) * 10.0)
		yol += d
		if fmod(yol, 26.0) < d: oyun.ses.cal("blub", 0.16, 0.8)
		if int(yol / float(D.yol) * 10.0) != on: oyun.gorev._kart()
		var S: Array = D.get("laf", [])
		if laf < S.size() and yol >= float(D.yol) * float(S[laf][0]):
			I.soyle(I.veren(), str(S[laf][1]))
			laf += 1
		if yol >= float(D.yol):
			sozler()
			bitti = true
	func ust_ciz(n: Node2D) -> void:
		if not oyun.camur_mu(P()): return
		var b := P() + Vector2(-15, 7)
		n.draw_rect(Rect2(b.x - 1, b.y - 1, 32, 5), Color(0.06, 0.05, 0.04, 0.8)); n.draw_rect(Rect2(b.x, b.y, 30.0 * clampf(yol / float(D.yol), 0.0, 1.0), 3), Color("#9ad07a"))

# ------------------------------------------------------------------ kaz (VE7): üç kez yakala, her seferinde bir avuç tüy
class Kaz extends Adim2:
	var h
	var st := "gez"            # gez · kac · don
	var s := 0.0
	var y := Vector2.RIGHT
	var ev := Vector2.ZERO
	var su := Vector2.ZERO
	func tutulan() -> int: return say_("kaz")
	func kur() -> void:
		su = Vector2(float(D.gol[0]), float(D.gol[1]))
		ev = I.yer_of(D.m)
		var p: Vector2 = I.bos_yer(ev, 0.0, 46.0, 8.0)
		h = hayvan("yaban_kazi", p if p != Vector2.INF else ev, 35.0, 31.0)
	func hedef() -> Dictionary: return {nokta = h.p, ad = str(D.yer)} if st != "don" else {}
	func kart() -> String: return "%s · %d/3" % [D.yaz, tutulan()]
	func _vak(boy := 9) -> void:
		oyun.ses.dosya("canli/atk_yaban_kazi", 0.5, 1.0 + randf() * 0.15)
		oyun.yazi(h.p + Vector2(randf_range(-4, 4), -34), ["Vak!", "Vak vak!", "VAAK!"][randi() % 3], Color("#fff2d0"), boy)
	func _git(v: Vector2) -> bool:
		var q: Vector2 = h.p + v
		if oyun.tile_at(q) > 2 or oyun.engel(q, 5.0) or q.distance_to(ev) > 170.0: return false
		h.p = q
		h.n.position = q
		h.adim_t += v.length() / 90.0
		h.bak(v.x)
		h.r.frame = 1 + int(h.adim_t * 11.0) % 4
		h.r.position.y = -absf(sin(h.adim_t * 11.0)) * 2.5
		return true
	func _kac() -> void:
		st = "kac"; s = 0.0
		y = (h.p - P()).normalized().rotated(randf_range(-0.6, 0.6))
		if h.p.distance_to(ev) > 100.0: y = (y + (ev - h.p).normalized() * 1.1).normalized()      # hep gölün kıyısında döner
		if y.length() < 0.1: y = Vector2.RIGHT
	func tik(dt: float) -> void:
		super(dt)
		s += dt
		var d: float = h.p.distance_to(P())
		match st:
			"gez":
				h.dur()
				if fmod(t, 2.6) < dt and d < 220.0: _vak(8)
				if s > float(D.soluk) and d < 46.0:
					_kac()
					_vak()
			"kac":
				if not _git(y * float(D.hiz) * dt): y = y.rotated([1.3, -1.3, 2.2][randi() % 3])
				if randf() < dt * 7.0: I.fx("toz", h.p)
				if s > 0.85: st = "gez"; s = 0.0
			"don":      # söylene söylene göle
				var v: Vector2 = su - h.p
				if fmod(s, 1.1) < dt: _vak(8)
				h.p += v.normalized() * 58.0 * dt
				h.n.position = h.p
				h.adim_t += dt
				h.bak(v.x)
				h.r.frame = 1 + int(h.adim_t * 9.0) % 4
				var suda: bool = oyun.tile_at(h.p) >= 3
				if suda and h.r.region_enabled == false and int(s * 6.0) % 3 == 0: oyun.parca(h.p + Vector2(randf_range(-8, 8), 0), Vector2(randf_range(-6, 6), -3), 0.5, Color("#d8f0ff"))
				if v.length() < 14.0 or s > 5.0:
					sozler("son")
					bitti = true
		if st != "don" and say_(str(D.yerden)) >= int(D.gerek): _don()
	func _don() -> void:
		st = "don"; s = 0.0
		I.sus()
		if D.has("ben"): oyun.balon(str(D.ben), 2.4)
	func noktalar() -> Array: return []
	func istem() -> Array:
		return [str(D.f), false] if st != "don" and h.p.distance_to(P()) < float(D.get("r", 18.0)) and not (st == "kac" and s < 0.25) else ["", false]
	func f() -> bool:
		if st == "don" or h.p.distance_to(P()) >= float(D.get("r", 18.0)): return false
		if st == "kac" and s < 0.25: return true
		var i := mini(tutulan(), 2)
		I.say["kaz"] = tutulan() + 1
		ver_(str(D.yerden), int(D.tuy[i]), P() + Vector2(0, -28))
		oyun.ses.cal("pick", 0.7, 1.2)
		_vak(12)
		for k in 9: oyun.parca(h.p + Vector2(0, -12), Vector2(randf_range(-34, 34), -12.0 - randf() * 26.0), 0.9, Color("#f4f2ee") if k % 2 else Color("#d8d4cc"))
		var S: Array = D.get("bulundu", [])
		if i < S.size(): I.soyle(I.veren(), str(S[i]))
		_kac()
		s = -0.3
		oyun.gorev._kart()
		return true
	func temizle() -> void:
		if bitti:      # göle girdi: yüzüp uzaklaşır
			var n: Node2D = h.n
			dugumler.erase(n)
			var tw := n.create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 1.4)
			tw.tween_callback(n.queue_free)
		super()

# ------------------------------------------------------------------ besle (FI7): sabaha kadar kazanın ateşi
class Besle extends Adim2:
	var basladi := false
	var alev := 0.0
	var sondu := false
	var don := 0.0             # ateş sönükken zaman durur
	var laf := 0
	var gecen := 0.0
	var sabah := -1.0
	var nota := 0
	func ates() -> Vector2: return I.yer_of(D.h)
	func kart() -> String:
		if sabah >= 0.0: return str(D.sabahyaz)
		if not basladi: return str(D.yaz) if vakit() else str(D.gunduz)
		if uzak() > 110.0: return str(D.donyaz)
		return "Ateş söndü: yeniden yak" if sondu else "%s · %02d.%02d" % [D.yaz, int(oyun.zaman.dk) / 60, int(oyun.zaman.dk) % 60 / 10 * 10]
	func noktalar() -> Array: return [yer()] if (basladi or vakit()) and sabah < 0.0 and alev < 0.75 else []
	func hedef() -> Dictionary: return {nokta = yer(), ad = str(D.yer)} if basladi or vakit() else {}
	func istem() -> Array:
		if sabah >= 0.0 or not (basladi or vakit()) or uzak() > 24.0: return ["", false]
		if not basladi: return ["Ateşi harla, sabahı bekle", false]
		if sondu: return ["Ateşi yeniden yak", false]
		return [str(D.f), false] if alev < 0.85 else ["Alev gür", false, false]
	func f() -> bool:
		if sabah >= 0.0 or not (basladi or vakit()) or uzak() > 24.0: return false
		if alev >= 0.85: return true
		I.is_baslat("Odun atılıyor", 0.45, _at, ates())
		return true
	func _at() -> void:
		if not basladi:
			basladi = true
			sozler()
		if sondu: sondu = false
		alev = minf(1.0, alev + 0.55)
		I.ucur("Odun", ates())
		oyun.ses.cal("hit", 0.4, 0.8)
		I.kisa("wind", 0.4, 1.8, 0.6)
		I.fx("kivilcim", ates())
		oyun.gorev._kart()
	func tik(dt: float) -> void:
		super(dt)
		var Z = oyun.zaman
		if sabah >= 0.0:
			_sabah(dt)
			return
		if not basladi: return
		if Z.dk >= 360.0 and Z.dk < 1200.0:
			sabah = 0.0
			alev = 0.8
			I.sus()
			oyun.gorev._kart()
			return
		if uzak() > 110.0: return
		alev = maxf(0.0, alev - dt / float(D.sn))
		if alev <= 0.0:
			if not sondu:
				sondu = true
				don = Z.dk
				I.kisa("wind", 0.5, 2.6, 0.7)
				for i in 8: I.fx("duman", ates())
				sozler("sondu")
				oyun.gorev._kart()
			Z.dk = don
			return
		var ek := 11.0 * dt
		var e: float = Z.dk
		if e >= 1200.0 or e + ek < 359.3:      # geceyi hızlandır; 06.00'yı oyunun kendi saati geçer
			Z.dk = e + ek
			if Z.dk >= 1440.0: Z.dk -= 1440.0
		if int(e / 30.0) != int(Z.dk / 30.0): oyun.gorev._kart()
		gecen += dt
		var S: Array = D.get("laf", [])
		if laf < S.size() and gecen >= float(S[laf][0]):
			I.soyle(I.veren(), str(S[laf][1]))
			laf += 1
		if gecen > float(D.uyur) and fmod(gecen, 1.8) < dt:
			var k = oyun.gorev.kisi(I.veren())
			oyun.yazi(k.position + Vector2(randf_range(4, 10), -34), ["z", "Z", "zZ"][randi() % 3], Color("#dfe8ff"), 9)
		if randf() < dt * 5.0: I.fx("buhar", ates() + Vector2(0, -16))
	func _sabah(dt: float) -> void:
		sabah += dt
		var N := [67, 72, 74, 76, 72, 67]
		if nota < N.size() and sabah > 0.5 + nota * 0.42:
			oyun.ses.dosya("muzik/ocarina_%d" % N[nota], 0.55, 1.0)
			oyun.yazi(ates() + Vector2(-12 + nota * 5, -22), "♪", Color("#7af0e0"), 11)
			for i in 3: oyun.parca(ates() + Vector2(randf_range(-5, 5), -18), Vector2(randf_range(-8, 8), -16), 0.9, Color("#6fe8dc"))
			nota += 1
			if nota == 3: sozler("son")
		if sabah > 3.6: bitti = true
	func ust_ciz(n: Node2D) -> void:
		var p := ates()
		if alev > 0.0:
			n.draw_circle(p + Vector2(0, -4), 16.0 * alev + 3.0, Color(1.0, 0.55, 0.2, 0.12))
			for i in 7:
				var h := (4.0 + 9.0 * alev) * (0.65 + 0.35 * sin(t * (9.0 + i) + i * 1.8))
				var x := -11.0 + i * 3.4
				n.draw_rect(Rect2(p.x + x, p.y + 2.0 - h, 3, h), Color("#e8502a")); n.draw_rect(Rect2(p.x + x + 1, p.y + 2.0 - h * 0.62, 2, h * 0.62), Color("#f2a03a"))
				if i % 2 == 0: n.draw_rect(Rect2(p.x + x + 1, p.y + 2.0 - h * 0.3, 1, h * 0.3), Color("#ffe29b"))
		if not basladi or sabah >= 0.0 or uzak() > 110.0: return
		var b := p + Vector2(-15, 9)
		var c := Color("#ffb648") if alev > 0.3 else Color("#ff5a3a")
		n.draw_rect(Rect2(b.x - 1, b.y - 1, 32, 5), Color(0.06, 0.05, 0.04, 0.8)); n.draw_rect(Rect2(b.x, b.y, 30.0 * alev, 3), c)

# ------------------------------------------------------------------ testi (KA6): yeni yayla uzaktan üç testi; Iskalarsan Kaya güler
class Testi extends Adim2:
	var T: Array = []          # [{p, kir, k}]
	var cd := 0.0
	var ok: Array = []
	var iska := 0
	var gul := 0.0
	func kur() -> void:
		for i in D.testi.size():
			var p := Vector2(float(D.testi[i][0]), float(D.testi[i][1]))
			bitki("Kireçtaşı", p, 0.72, i % 2 == 1)
			var x := {i = i, p = p, kir = say_("t%d" % i) > 0, n = null}
			x.n = dugum(p + Vector2(0, 0.5), _testi_ciz.bind(x))
			T.append(x)
	func _testi_ciz(n: Node2D, x: Dictionary) -> void:
		if x.kir:
			for i in 3: I._r(n, -5 + i * 4, -21 - i % 2, 3, 2, "#c89a78")
			return
		n.draw_texture(I.doku("res://art/yapilar/yapi_su_testisi.png"), Vector2(-9, -37))
	func orta() -> Vector2: return I.yer_of(D.n)
	func kirik() -> int:
		var s := 0
		for x in T: if x.kir: s += 1
		return s
	func icinde() -> bool: return _en_u() < 330.0
	func _en_u() -> float:
		var u := 1e9
		for x in T: if not x.kir: u = minf(u, x.p.distance_to(P()))
		return u
	func hedef() -> Dictionary: return {nokta = orta(), ad = str(D.yer)}
	func noktalar() -> Array: return [orta()] if uzak() > 26.0 else []
	func kart() -> String: return "%s · %d/%d" % [D.yaz, kirik(), T.size()]
	func istem() -> Array:
		if not icinde(): return ["", false]
		if _en_u() < 110.0: return ["Fazla yakınsın · geri çekil", true, false]
		return ["%s · Testiye ok at" % Ayarlar.tus_adi("vur").split(",")[0], false, false]
	func f() -> bool: return false
	func vurus(d: Vector2) -> bool:
		if not icinde(): return false
		if cd > 0.0: return true
		cd = 0.55
		if _en_u() < 110.0:
			_soyle_gul("yakin")
			return true
		var s := P() + Vector2(0, -10)
		var yon := d.normalized() if d.length() > 0.1 else Vector2(oyun.oyuncu.bakis).normalized()
		var en := 0.2      # küçük bir nişan yardımı: 11 derece
		var h := s + yon * 100.0
		for x in T:
			if x.kir: continue
			var u: Vector2 = x.p + Vector2(0, -28) - s
			var a := absf(angle_difference(u.angle(), d.angle() if d.length() > 0.1 else yon.angle()))
			if a < en:
				en = a
				h = x.p + Vector2(0, -28)
		var B: Dictionary = oyun.buyu.YAY[str(D.yay)]
		oyun.kademe_k.yay_at(str(D.yay), (h - s).angle())
		var S := {c1 = "#e8d8b0", c2 = "#e8d8b0", spd = float(B.spd), range = 300.0, line = true, trail = 0.0, ok = oyun.kademe_k.ok_bilgi("Basit ok")}
		oyun.buyu._ates(S, int(B.dmg), h, s, [], 300.0)
		var o: Dictionary = oyun.buyu.shots[-1]
		o.son = o.p
		ok.append(o)
		return true
	func _soyle_gul(ek: String) -> void:
		if gul > 0.0: return
		gul = 2.6
		I.sus()
		var S: Array = D[ek]
		I.soyle(I.veren(), str(S[iska % S.size()]), 2.0)
	func tik(dt: float) -> void:
		super(dt)
		cd = maxf(0.0, cd - dt); gul = maxf(0.0, gul - dt)
		for x in T: x.n.queue_redraw()
		for o in ok.duplicate():
			var a: Vector2 = o.son
			var b: Vector2 = o.p
			o.son = b
			var v = null
			for x in T:
				if x.kir: continue
				var c: Vector2 = x.p + Vector2(0, -28)
				if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < 11.0: v = x
			if v != null:
				ok.erase(o)
				oyun.buyu.shots.erase(o)
				_kir(v)
			elif not oyun.buyu.shots.has(o):
				ok.erase(o)
				iska += 1
				oyun.yazi(oyun.gorev.kisi(I.veren()).position + Vector2(0, -40), "Ha ha!", Color("#ffe6a0"), 10)
				_soyle_gul("iska")
		if kirik() >= T.size() and bitis_(dt):
			bitti = true
	var bt := 0.0
	func bitis_(dt: float) -> bool:
		bt += dt
		return bt > 1.0
	func _kir(x: Dictionary) -> void:
		x.kir = true
		I.say["t%d" % x.i] = 1
		var c: Vector2 = x.p + Vector2(0, -28)
		oyun.ses.cal("crash", 0.8, 1.5)
		for i in 16: oyun.efekt.kirik(c, Vector2(randf_range(-46, 46), -14.0 - randf() * 44.0), 0.75, [Color("#f2d2ae"), Color("#c89a78"), Color("#28a8f0"), Color("#8a5a44")][i % 4], 2 if i % 3 == 0 else 1, x.p.y + 3.0)
		for i in 8: oyun.parca(c, Vector2(randf_range(-22, 22), -8.0 - randf() * 16.0), 0.5, Color("#9ad8ff"))
		I.sus()
		var S: Array = D.get("vurdu", [])
		var i := kirik() - 1
		if i < S.size(): I.soyle(I.veren(), str(S[i]))
		gul = 1.6
		oyun.gorev._kart()
	func temizle() -> void:
		for o in ok: oyun.buyu.shots.erase(o)
		ok = []
		super()

# ------------------------------------------------------------------ damar (KA7): damar duyulur, dokuz kayadan üçü çınlar
class Damar extends Adim2:
	var L: Array = []          # [{p, s, d (damar mı), al, iz, tt}]
	var cd := 0.0
	func kur() -> void:
		var m: Vector2 = I.yer_of(D.m)
		var kalan := int(D.adet) - say_("damar")
		for i in int(D.kaya) - say_("damar"):
			var p := yer_sec(m, 120.0, 410.0, 12.0, int(D.bio), L, 96.0)
			if p == Vector2.INF: continue
			L.append({p = p, s = bitki("Kireçtaşı", p, 0.86, i % 2 == 1), d = i < kalan, al = false, iz = "", tt = 0.0})
	func _en():
		var en = null
		for x in L: if not x.al and (en == null or x.p.distance_to(P()) < en.p.distance_to(P())): en = x
		return en
	## çantandaki en iyi kazma; yoksa Kaya'nın verdiği
	func _kazma() -> String:
		var ad := str(D.alet)
		var k := 0
		for n in oyun.env.G.tools:
			var A: Dictionary = oyun.env.G.tools[n]
			if str(A.get("kind", "")) == "pick" and int(A.get("tier", 0)) > k and oyun.env.adet(n) > 0:
				k = int(A.tier); ad = n
		return ad
	func _damar_u(p: Vector2) -> float:
		var u := 1e9
		for x in L: if x.d and not x.al: u = minf(u, x.p.distance_to(p))
		return u
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, say_("damar"), int(D.adet)]
	func noktalar() -> Array:
		var en = _en()
		return [en.p + Vector2(0, 2)] if en != null and en.p.distance_to(P()) < 60.0 and en.iz == "" else []
	func istem() -> Array:
		var en = _en()
		return [str(D.f), false] if en != null and en.p.distance_to(P()) < 27.0 else ["", false]
	func f() -> bool:
		var en = _en()
		if en == null or en.p.distance_to(P()) >= 27.0: return false
		if cd > 0.0: return true
		cd = 0.6
		var y: Vector2 = (en.p + Vector2(0, -8) - P()).normalized()
		oyun.oyuncu.bak(y)
		oyun.oyuncu._savur({kind = "sword", mace = "gurz", reach = 20.0, cd = 0.5, n = _kazma()}, y)
		oyun.get_tree().create_timer(0.12).timeout.connect(_vur.bind(en))
		return true
	func _vur(x: Dictionary) -> void:
		if bitti or x.al: return
		var c: Vector2 = x.p + Vector2(0, -24)
		x.tt = 1.0
		I.fx("kivilcim", x.p + Vector2(0, -8))
		if x.d:
			x.al = true
			oyun.ses.dosya("muzik/bell_83", 0.75, 1.5)
			oyun.ses.cal("clank", 0.6, 1.7)
			oyun.yazi(c, "ÇIN!", Color("#ffe27a"), 15)
			for i in 10: oyun.efekt.kirik(x.p + Vector2(0, -12), Vector2(randf_range(-40, 40), -16.0 - randf() * 34.0), 0.7, [Color("#ffd84a"), Color("#e8e4d8"), Color("#a8a498")][i % 3], 2 if i % 3 == 0 else 1, x.p.y + 3.0)
			x.s.visible = false
			bitki("Pirit", x.p, 0.8)
			var i := say_("damar")
			I.say["damar"] = i + 1
			ver_(str(D.yerden), int(D.kac), P() + Vector2(0, -28))
			var S: Array = D.get("benler", [])
			if i < S.size(): oyun.balon(str(S[i]), 2.2)
			return
		var u := _damar_u(x.p)
		if u < 140.0:
			x.iz = "tın"
			oyun.ses.cal("clank", 0.6, 1.25)
			oyun.yazi(c, "tın…", Color("#ffe9b0"), 12)
		elif u < 250.0:
			x.iz = "tık"
			oyun.ses.cal("clank", 0.5, 0.75)
			oyun.yazi(c, "tık", Color("#d8d4c8"), 11)
		else:
			x.iz = "tok"
			oyun.ses.cal("hit", 0.7, 0.45)
			oyun.yazi(c, "tok", Color("#a8a49a"), 11)
	func tik(dt: float) -> void:
		super(dt)
		cd = maxf(0.0, cd - dt)
		var en = _en()
		oyun.oyuncu.odunc = _kazma() if en != null and en.p.distance_to(P()) < 60.0 else ""
		for x in L:
			x.tt = maxf(0.0, x.tt - dt * 3.0)
			x.s.position.x = x.p.x + sin(t * 60.0) * 1.4 * x.tt
		if say_("damar") >= int(D.adet) or say_(str(D.yerden)) >= int(D.gerek):
			sozler()
			bitti = true
	func ust_ciz(n: Node2D) -> void:
		# vurulan kayanın sesi üstünde kalır: aynı kayaya bir daha vurmak gerekmez
		for x in L:
			if x.al or x.iz == "" or x.p.distance_to(P()) > 230.0: continue
			var c: Color = {"tok": Color("#a8a49a"), "tık": Color("#d8d4c8"), "tın": Color("#ffe27a")}[x.iz]
			n.draw_string_outline(Tema.dunya, x.p + Vector2(-8, -30), x.iz, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("#1a1408"))
			n.draw_string(Tema.dunya, x.p + Vector2(-8, -30), x.iz, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
	func temizle() -> void:
		oyun.oyuncu.odunc = ""
		super()

# ------------------------------------------------------------------ çakmak (KA8): karanlıkta her kıvılcım bir an gümüş ışık
class Cakmak extends Adim2:
	var L: Array = []          # [{i, p, k, g, al, gor}]
	var par := 0.0
	var son := 99.0
	var cd := 0.0
	var kis := 1.0             # ateş başında çakmak daha az parlar: iki ışık üst üste binmesin
	var l: PointLight2D
	func kur() -> void:
		var m: Vector2 = I.yer_of(D.m)
		for i in int(D.adet):
			if say_("g%d" % i) > 0: continue
			var p := yer_sec(m, 130.0, 390.0, 13.0, int(D.bio), L, 150.0)
			if p == Vector2.INF: continue
			var k := bitki("Kireçtaşı", p, 0.86, i % 2 == 1)
			var g := bitki("Gümüş cevheri", p + Vector2(0, 0.3), 0.84, i % 2 == 1)
			g.modulate.a = 0.0
			L.append({i = i, p = p, k = k, g = g, al = false, gor = 0.0})
		l = isik(P(), 200.0, Color(0.84, 0.92, 1.0), 0.0)
	func korur() -> bool: return son < 6.0
	func karanlikta() -> bool: return oyun.mesale.elde() == null and not (oyun.isikci != null and oyun.isikci.lamba())
	func icinde() -> bool: return vakit() and I.yer_of(D.m).distance_to(P()) < I.DAIRE + 60.0
	func _en():
		var en = null
		for x in L: if not x.al and x.gor > 0.0 and x.p.distance_to(P()) < 28.0: en = x
		return en
	func bulunan() -> int:
		var s := 0
		for i in int(D.adet): s += mini(1, say_("g%d" % i))
		return s
	func kart() -> String:
		if not vakit(): return str(D.gunduz)
		return "%s · %d/%d" % [D.yaz, bulunan(), int(D.adet)]
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)} if vakit() else {}
	func _kisi_yakin() -> bool:
		for k in oyun.kisiler: if k.position.distance_to(P()) < 30.0: return true
		return false
	func istem() -> Array:
		if not icinde() or _kisi_yakin(): return ["", false]
		if not karanlikta(): return ["Işığını söndür · kıvılcım görünsün", true, false]
		return ["Damarı işaretle", false] if _en() != null else [str(D.f), false]
	func f() -> bool:
		if not icinde() or _kisi_yakin() or not karanlikta(): return false
		var en = _en()
		if en != null:
			I.is_baslat("Damarı işaretle", 0.8, _oldu.bind(en), en.p)
			return true
		if cd > 0.0: return true
		cd = 0.75; par = 1.0; son = 0.0
		var u := 1e9
		for a in oyun.zaman.A.ates: u = minf(u, Vector2(a.x, a.y).distance_to(P()))
		kis = clampf((u - 30.0) / 170.0, 0.35, 1.0)
		oyun.ses.cal("clank", 0.7, 1.9)
		oyun.ses.cal("hit", 0.35, 1.7)
		for i in 16: oyun.parca(P() + Vector2(oyun.oyuncu.bakis.x * 8.0, -11), Vector2.from_angle(randf() * TAU) * randf_range(14.0, 60.0) + Vector2(0, -14), 0.5, Color("#f4f8ff") if i % 2 else Color("#b8c8e8"))
		for x in L:
			if x.al or x.p.distance_to(P()) > float(D.menzil): continue
			if x.gor <= 0.0: oyun.ses.dosya("muzik/glass_96", 0.35, 1.0)
			x.gor = 7.0
		return true
	func _oldu(x: Dictionary) -> void:
		if x.al: return
		x.al = true
		I.say["g%d" % x.i] = 1
		oyun.ses.cal("found", 0.7)
		dugum(x.p + Vector2(0, 1.0), _bayrak_ciz)
		var S: Array = D.get("benler", [])
		if bulunan() - 1 < S.size(): oyun.balon(str(S[bulunan() - 1]), 2.6)
		oyun.gorev._kart()
		if bulunan() >= int(D.adet):
			sozler()
			bitti = true
	func _bayrak_ciz(n: Node2D) -> void:
		I._r(n, 9, -34, 1, 16, "#7a5632"); I._r(n, 10, -34, 7, 5, "#e8eef8"); I._r(n, 10, -34, 7, 1, "#ffffff"); I._r(n, 10, -30, 7, 1, "#a8b4c8")
	func tik(dt: float) -> void:
		super(dt)
		cd = maxf(0.0, cd - dt)
		par = maxf(0.0, par - dt / 1.2)
		son += dt
		l.position = P() + Vector2(0, -10)
		l.energy = 1.7 * par * par * kis
		for x in L:
			x.gor = maxf(0.0, x.gor - dt)
			x.g.modulate.a = 1.0 if x.al else clampf(maxf(par, minf(x.gor, 1.0) * 0.55), 0.0, 1.0) * (1.0 if x.gor > 0.0 else 0.0)
			x.k.modulate.a = 1.0 - x.g.modulate.a * 0.9
	func ust_ciz(n: Node2D) -> void:
		for x in L:
			if x.al or x.gor <= 0.0: continue
			var a := maxf(par, 0.35 * minf(1.0, x.gor))
			for i in 6:
				var k := absf(sin(t * (3.0 + i * 0.7) + i * 1.9)) * a
				var p: Vector2 = x.p + Vector2([-11, -4, 3, 9, -8, 6][i], [-9, -14, -6, -12, -3, -17][i])
				var r := 1.0 + 3.0 * k
				n.draw_rect(Rect2(p.x - r, p.y, 2.0 * r + 1.0, 1), Color(0.95, 0.98, 1.0, k)); n.draw_rect(Rect2(p.x, p.y - r, 1, 2.0 * r + 1.0), Color(0.95, 0.98, 1.0, k))

# ------------------------------------------------------------------ dök (KH2): erimiş gümüş üç kalıba; F başlatır, F durdurur
class Dok extends Adim2:
	const AZ := 0.76
	var dolu := [0.0, 0.0, 0.0]
	var i := 0
	var akar := false
	var tasti := 0.0
	var son := 0.0
	func kur() -> void:
		i = clampi(say_("kalip"), 0, 3)
		for k in i: dolu[k] = 0.92
	func noktalar() -> Array: return [yer()]
	func kart() -> String: return "%s · %d/3" % [D.yaz, i]
	func istem() -> Array:
		if not yakin() or i >= 3: return ["", false]
		if akar: return ["Dur! (çizgide)", false]
		return ["Sürdür" if dolu[i] > 0.02 else str(D.f), false]
	func kalip(k: int) -> Vector2: return I.yer_of(D.h) + Vector2(-17.0 + k * 17.0, 0)
	func f() -> bool:
		if not yakin(): return false
		if i >= 3 or tasti > 0.0: return true
		if not akar:
			akar = true
			oyun.oyuncu.bak(kalip(i) - P())
			oyun.ses.cal("splash", 0.35, 0.7)
			return true
		akar = false
		if dolu[i] >= AZ:
			oyun.ses.dosya("muzik/bell_%d" % [79, 83, 88][i], 0.6, 1.0)
			I.fx("altin", kalip(i))
			I.sus()
			var S: Array = D.dolan
			I.soyle(I.veren(), str(S[i]))
			i += 1
			I.say["kalip"] = i
			oyun.gorev._kart()
		else:
			oyun.yazi(kalip(i) + Vector2(0, -20), "Az kaldı", Color("#cfe0f0"), 9)
			oyun.ses.cal("bad", 0.25, 1.6)
		return true
	func tik(dt: float) -> void:
		super(dt)
		if i >= 3:
			son += dt
			if son > 1.4: bitti = true
			return
		tasti = maxf(0.0, tasti - dt)
		if tasti > 0.0:
			dolu[i] = maxf(0.0, dolu[i] - dt * 1.4)
			if tasti <= 0.0: dolu[i] = 0.0
		if akar and uzak() > 34.0: akar = false
		if not akar: return
		dolu[i] += dt * 0.36
		if randf() < dt * 22.0: oyun.parca(kalip(i) + Vector2(randf_range(-3, 3), -8), Vector2(randf_range(-14, 14), -10.0 - randf() * 12.0), 0.35, Color("#e8f2ff"))
		if fmod(t, 0.34) < dt: oyun.ses.cal("blub", 0.2, 1.3 + dolu[i])
		if dolu[i] > 1.02:
			akar = false
			tasti = 0.8
			oyun.ses.cal("splash", 0.6, 0.9)
			oyun.yazi(kalip(i) + Vector2(0, -20), "Taştı!", Color("#ffb08a"), 11)
			for k in 12: oyun.efekt.kirik(kalip(i) + Vector2(0, -5), Vector2(randf_range(-34, 34), -10.0 - randf() * 20.0), 0.5, Color("#dfeaf6"), 1, kalip(i).y + 4.0)
			I.sus()
			sozler("tasan")
	func ust_ciz(n: Node2D) -> void:
		for k in 3:
			var p := kalip(k)
			if k < i:      # dolan kalıp ay gibi parlar
				for j in 3: n.draw_circle(p + Vector2(0, -3), 11.0 - j * 3.0, Color(0.86, 0.93, 1.0, 0.10 + 0.03 * sin(t * 2.0 + k)))
		if i >= 3 or uzak() > 60.0: return
		var q := kalip(i)
		if akar:      # pota ve akan gümüş
			n.draw_line(q + Vector2(8, -24), q + Vector2(3, -19), Color("#4a4a52"), 5.0)
			n.draw_line(q + Vector2(2, -19), q + Vector2(0, -4), Color("#f2f8ff"), 2.0); n.draw_line(q + Vector2(3, -19), q + Vector2(1, -4), Color("#b8cce0"), 1.0)
		# çubuk: yeşil çizgi doğru doluluk
		var b := q + Vector2(-13, -26)
		n.draw_rect(Rect2(b.x - 1, b.y - 1, 6, 26), Color(0.06, 0.05, 0.04, 0.85))
		n.draw_rect(Rect2(b.x, b.y, 4, 24.0 * (1.0 - AZ)), Color("#4a9a4a"))
		var h := 24.0 * clampf(dolu[i], 0.0, 1.0)
		n.draw_rect(Rect2(b.x, b.y + 24.0 - h, 4, h), Color("#e8f2ff"))
		n.draw_rect(Rect2(b.x - 2, b.y + 24.0 * (1.0 - AZ), 8, 1), Color("#8aff8a"))

# ------------------------------------------------------------------ in (KH3): hırıltısından bul, ağzına varınca iki ayı uyanır
class In extends Adim2:
	var ag := Vector2.INF
	var uyandi := false
	var L: Array = []
	var cikan := 0
	var ses_t := 0.5
	var ts := 0.0
	var bos := 0.0
	var gec := {}
	var n_: Node2D
	func kur() -> void:
		ag = yer_sec(I.yer_of(D.m), 240.0, 400.0, 20.0, int(D.bio), [], 0.0)
		if ag == Vector2.INF: ag = I.yer_of(D.m) + Vector2(300, 60)
		bitki("Kireçtaşı", ag + Vector2(-25, -3), 0.95); bitki("Kireçtaşı", ag + Vector2(26, -5), 0.9, true); bitki("Kireçtaşı", ag + Vector2(2, -16), 1.05)
		n_ = dugum(ag, _in_ciz)
	func _in_ciz(n: Node2D) -> void:
		n.draw_texture(I.doku("res://art/yan/nes_cave.png"), Vector2(-22, -29))
		if not uyandi:      # karanlıkta iki çift göz
			for k in 2:
				if fmod(t + k * 1.3, 3.1) < 0.16: continue
				var x := -6.0 + k * 9.0
				var y := -9.0 - k * 2.0 + sin(t * 1.3 + k) * 0.6
				I._r(n, x, y, 1.4, 1.4, "#ffd23a"); I._r(n, x + 3, y, 1.4, 1.4, "#ffd23a")
		for k in 3: I._r(n, -16 + k * 13, 2 + (k % 2) * 3, 5, 1.6, "#e8e0cc")
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)} if not uyandi else {nokta = ag, ad = "Ayı ini"}
	func kart() -> String: return "%s · %d/%d" % [D.yaz if not uyandi else D.dovus, mini(say_(str(D.yerden)), int(D.gerek)), int(D.gerek)]
	func _ayi(kac: int) -> void:
		var c = I.canavar(str(D.k), ag + Vector2(0, 12), 6.0, 46.0, str(D.yerden))
		if c == null: return
		for dr in c.D.drops: if str(dr.n) == str(D.yerden): dr.min = kac; dr.max = kac
		cikan += 1
		L.append(c)
		oyun.ses.dosya("canli/atk_magara_ayisi", 0.8, 0.95)
		oyun.vurus.toz(c.position, 9.0)
	func tik(dt: float) -> void:
		super(dt)
		n_.queue_redraw()
		for k in range(L.size() - 1, -1, -1): if not is_instance_valid(L[k]) or L[k].olu >= 0.0: L.remove_at(k)
		if say_(str(D.yerden)) >= int(D.gerek):
			sozler("son")
			bitti = true
			return
		var d: float = ag.distance_to(P())
		if not uyandi:
			if d < 62.0:
				uyandi = true
				ts = 0.0
				oyun.yazi(ag + Vector2(0, -40), "GRRAAH!", Color("#ff9a6a"), 14)
				if D.has("ben"): oyun.balon(str(D.ben), 1.8)
				_ayi(2)
				oyun.gorev._kart()
				return
			if d > float(D.ses_r): return
			ses_t -= dt
			if ses_t <= 0.0:
				var k := d / float(D.ses_r)
				ses_t = 0.9 + 1.7 * k
				cal(["growl", 0.62], 0.85 - 0.55 * k)
				ses_yazi(ag, 120.0, "hrrr", Color(1.0, 0.85, 0.7, 1.0 - 0.5 * k), 8 + int(4.0 * (1.0 - k)))
			return
		ts += dt
		if cikan == 1 and (ts > 3.0 or L.is_empty()): _ayi(1)      # ikincisi az sonra uyanır
		if not oyun.sakin(): for c in L: c.mad = true
		I.takilan(L, gec, dt)
		# pençe kaybolduysa ya da bir ayı takılıp kaldıysa inden bir ayı daha çıkar: iş takılmaz
		var yerde_ := 0
		for y in oyun.toplama.dusenler: if str(y.n) == str(D.yerden): yerde_ += 1
		bos = bos + dt if L.is_empty() and cikan >= 2 and yerde_ == 0 else 0.0
		if bos > 3.0:
			bos = 0.0
			_ayi(maxi(1, int(D.gerek) - say_(str(D.yerden))))
	func temizle() -> void:
		super()
		I.canavar_sil()

# ------------------------------------------------------------------ pati (KH7): vaşağın izini sür, koşma, göz göze gel
class Pati extends Adim2:
	var N: Array = []          # iz sürülen noktalar: başlangıç, üç durak, kayanın önü
	var i := 0                 # şu an görünen bacak
	var sil := 0.0
	var kos := 0.0
	var goz := 0.0
	var git := -1.0
	var saklan := 0.0
	var kaya := Vector2.INF
	var v                      # vaşak
	func _sec(b: Vector2, r0: float, r1: float, yon: Vector2) -> Vector2:
		for j in 90:
			var a := yon.angle() + randf_range(-0.9, 0.9) * (1.0 if j < 45 else 2.6)
			var c := b + Vector2.from_angle(a) * randf_range(r0, r1)
			if oyun.tile_at(c) > 2 or oyun.bio_at(c) != int(D.bio) or oyun.engel(c, 12.0) or iz_yakin(c, 40.0): continue
			if j < 70 and not I._yol_acik(b, c): continue
			return c.round()
		return Vector2.INF
	func kur() -> void:
		var m: Vector2 = I.yer_of(D.m)
		for tur in 12:
			var yon := Vector2.from_angle(randf() * TAU)
			N = [_sec(m, 80.0, 130.0, yon)]
			for k in 4:
				if N[-1] == Vector2.INF: break
				var c := _sec(N[-1], 150.0, 200.0, yon if k == 0 else (N[-1] - N[-2]).normalized())
				N.append(c)
			if N.size() == 5 and N[-1] != Vector2.INF: break
		N = N.filter(func(q): return q != Vector2.INF)
		i = clampi(say_("iz"), 0, maxi(0, N.size() - 2))
		kaya = N[-1]
		bitki("Kireçtaşı", kaya, 1.25)
		v = hayvan("vasak", kaya + Vector2(0, 0.6), 34.0, 30.0)
		v.n.visible = false
	func son_() -> bool: return i >= N.size() - 2
	func hedef() -> Dictionary:
		if i == 0 and N[0].distance_to(P()) > 120.0: return {nokta = N[0], ad = "Pati izleri"}
		return {daire = N[i].lerp(N[i + 1], 0.5), r = 190.0, ad = str(D.yer)}
	func kart() -> String:
		if son_() and v.n.visible: return "Kıpırdama: göz göze"
		return "%s · %d/%d" % [D.yaz, i, N.size() - 2]
	func durak() -> Vector2: return N[i + 1]
	func noktalar() -> Array: return [durak()] if not son_() and sil <= 0.0 and durak().distance_to(P()) < 60.0 else []
	func istem() -> Array:
		if sil > 0.0: return ["İz silindi · koşma, bekle", true, false] if N[i].distance_to(P()) < 280.0 else ["", false]
		if son_(): return ["Kıpırdama · göz göze dur", false, false] if v.n.visible and git < 0.0 and kaya.distance_to(P()) < 96.0 else ["", false]
		return ["İze bak", false] if durak().distance_to(P()) < 22.0 else ["", false]
	func f() -> bool:
		if son_() or sil > 0.0 or durak().distance_to(P()) >= 22.0: return false
		I.is_baslat("İze bakıyorsun", 0.8, _bakti, durak())
		return true
	func _bakti() -> void:
		var B: Array = D.get("benler", [])
		if i < B.size(): oyun.balon(str(B[i]), 2.4)
		oyun.ses.cal("pick", 0.5, 0.8)
		i += 1
		I.say["iz"] = i
		oyun.gorev._kart()
	func tik(dt: float) -> void:
		super(dt)
		var o = oyun.oyuncu
		var yakin_iz: bool = minf(N[i].distance_to(P()), N[i + 1].distance_to(P())) < 230.0
		if git >= 0.0:      # vaşak kayadan iner, gider
			git += dt
			var h: Vector2 = kaya + (kaya - P()).normalized() * 220.0
			v.r.position.y = lerpf(-27.0, 0.0, clampf(git / 0.35, 0.0, 1.0))
			if git > 0.35: v.yuru(h, 120.0, dt)
			v.n.modulate.a = clampf(2.6 - git, 0.0, 1.0)
			if git > 2.6:
				sozler()
				bitti = true
			return
		sil = maxf(0.0, sil - dt)
		saklan = maxf(0.0, saklan - dt)
		kos = kos + dt if o.hiz_kip == 2 and o.yuruyor and yakin_iz else 0.0
		if (kos > 0.35 or (o.atilma > 0.0 and yakin_iz)) and sil <= 0.0 and saklan <= 0.0:
			sil = 3.0; saklan = 3.2; goz = 0.0
			oyun.yazi(P() + Vector2(0, -30), "Seni duydu!", Color("#ff9a7a"), 11)
			oyun.ses.cal("bad", 0.4, 1.2)
			I.fx("toz", N[i].lerp(N[i + 1], 0.5))
		if not son_(): return
		var d: float = kaya.distance_to(P())
		var gorun: bool = saklan <= 0.0 and d < 170.0
		if gorun and not v.n.visible:
			v.n.visible = true
			v.n.modulate.a = 0.0
			oyun.gorev._kart()
		v.n.modulate.a = move_toward(v.n.modulate.a, 1.0 if gorun else 0.0, dt * 3.0)
		if not gorun and v.n.modulate.a <= 0.0: v.n.visible = false
		v.r.position.y = -27.0
		v.r.frame = 0
		v.bak(P().x - kaya.x)
		if d < 84.0 and gorun and not o.yuruyor and o.atilma <= 0.0 and o.savrulus < 0.0:
			if goz == 0.0: I.kisa("hum", 0.4, 0.6, 2.4)
			goz += dt
			if goz >= float(D.sn):
				git = 0.0
				oyun.ses.dosya("canli/atk_vasak", 0.35, 0.8)
				if D.has("ben"): oyun.balon(str(D.ben), 3.0)
		else: goz = maxf(0.0, goz - dt * 0.7)
	func _pati(n: Node2D, p: Vector2, a: float, g: float) -> void:
		n.draw_set_transform(p, a + PI / 2.0, Vector2.ONE)
		var c := Color(0.20, 0.15, 0.12, 0.62 * g)
		n.draw_circle(Vector2(0, 1), 1.7, c)
		for k in 4: n.draw_rect(Rect2(-2.6 + k * 1.5, -2.2 - (0.8 if k == 1 or k == 2 else 0.0), 1.1, 1.3), c)
		n.draw_set_transform(Vector2.ZERO)
	func yerde_ciz(n: Node2D) -> void:
		if sil > 0.4: return
		for b in range(0, i + 1):
			if b + 1 >= N.size(): break
			var u: float = N[b].distance_to(N[b + 1])
			var yon: Vector2 = (N[b + 1] - N[b]).normalized()
			var k := 0
			while k * 12.0 < u - (14.0 if b + 1 == N.size() - 1 else 0.0):
				var p: Vector2 = N[b] + yon * k * 12.0 + yon.orthogonal() * (3.4 if k % 2 == 0 else -3.4) + yon.orthogonal() * sin(k * 0.5) * 6.0
				var g := clampf((92.0 - p.distance_to(P())) / 34.0, 0.0, 1.0)
				if g > 0.0: _pati(n, p, yon.angle(), g * (1.0 if b == i else 0.55))
				k += 1
	func ust_ciz(n: Node2D) -> void:
		if not son_() or not v.n.visible or git >= 0.0: return
		var c := kaya + Vector2(0, -66)
		n.draw_circle(c, 7.0, Color(0.08, 0.07, 0.05, 0.7))
		n.draw_arc(c, 7.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(goz / float(D.sn), 0.0, 1.0), 26, Color("#9ae08a"), 2.2)
		# göz
		n.draw_arc(c + Vector2(0, 2.2), 4.6, PI + 0.5, TAU - 0.5, 10, Color("#fff6d8"), 1.0); n.draw_arc(c + Vector2(0, -2.2), 4.6, 0.5, PI - 0.5, 10, Color("#fff6d8"), 1.0)
		n.draw_circle(c, 1.4, Color("#ffd23a"))
