extends RefCounted
## Kül Diyarı'nın ve Mor Kristal Vadisi'nin elle yapılan görevlerinin adım türleri (belge ACT 1 › Elle yapılan işler, 29 Aralık 2026; yol haritası PL-46).
## Ortak kurallar is_adim.gd'de, yardımcılar is_adim2.gd'dedir; isler.gd bir adımı önce burada arar.

const A2 := preload("res://scripts/is_adim2.gd")

static func yeni(tur: String):
	match tur:
		"kor": return Kor.new()
		"sap": return Sap.new()
		"vur": return Vur.new()
		"uyan": return Uyan.new()
		"yem": return Yem.new()
		"fener": return Fener.new()
		"guveler": return Guveler.new()
		"bas": return Bas.new()
		"yatik": return Yatik.new()
		"bulus": return Bulus.new()
		"karanlik": return Karanlik.new()
		"suru": return Suru.new()
		"gecis": return Gecis.new()
		"yelken": return Yelken.new()
	return null

# ------------------------------------------------------------------ ortak yardımcılar
class Adim3 extends "res://scripts/is_adim2.gd".Adim2:
	func kosuyor() -> bool: return (oyun.oyuncu.hiz_kip == 2 and oyun.oyuncu.yuruyor) or oyun.oyuncu.atilma > 0.0
	## TU7: görev sürerken alınan kemik ve pul, taşlara vururken de sayılır
	func alindi(n: String) -> void:
		if D.has("sayar") and I.tanim().get("iste", []).has(n): say_ekle(n)
		else: super(n)
	func duruyor() -> bool: return not oyun.oyuncu.yuruyor and oyun.oyuncu.atilma <= 0.0 and oyun.oyuncu.savrulus < 0.0
	## elinin ucu: baktığı yanda
	func el_ucu() -> Vector2: return P() + Vector2(-11.0 if oyun.oyuncu.bakis.x < -0.1 else 11.0, -12.0)
	## ayağının altında küçük çubuk
	func cubuk(n: Node2D, k: float, c: Color) -> void:
		var b := P() + Vector2(-15, 7)
		n.draw_rect(Rect2(b.x - 1, b.y - 1, 32, 5), Color(0.06, 0.05, 0.04, 0.8)); n.draw_rect(Rect2(b.x, b.y, 30.0 * clampf(k, 0.0, 1.0), 3), c)
	func _sec(b: Vector2, r0: float, r1: float, yon: Vector2) -> Vector2:
		for j in 90:
			var ac := yon.angle() + randf_range(-0.9, 0.9) * (1.0 if j < 45 else 2.6)
			var c := b + Vector2.from_angle(ac) * randf_range(r0, r1)
			if oyun.tile_at(c) > 2 or oyun.bio_at(c) != int(D.bio) or oyun.engel(c, 12.0) or iz_yakin(c, 40.0): continue
			if j < 70 and not I._yol_acik(b, c): continue
			return c.round()
		return Vector2.INF
	## m'den başlayan, aynı biyomda kalan "kac" duraklı bir yol
	func yol_sec(m: Vector2, kac: int, r0: float, r1: float) -> Array:
		var en: Array = []
		for tur in 14:
			var yon := Vector2.from_angle(randf() * TAU)
			var L: Array = []
			var son := m
			for k in kac:
				var c := _sec(son, r0, r1, yon)
				if c == Vector2.INF: break
				yon = (c - son).normalized()
				L.append(c)
				son = c
			if L.size() > en.size(): en = L
			if en.size() == kac: break
		return en
	func _daire(p: Vector2, r := 190.0) -> Dictionary: return {daire = p, r = r, ad = str(D.yer)}
	## küçük güve: gerçek güvenin karelerinden
	func guve_ciz(n: Node2D, p: Vector2, i: int, olc := 0.5) -> void:
		var tx: Texture2D = I.doku("res://art/canli_mor_guve.png")
		var fr := int(t * 10.0 + i * 2.3) % 6
		var w := 32.0 * olc
		var h := 39.0 * olc
		n.draw_circle(p, 4.0, Color(0.78, 0.55, 1.0, 0.14))
		n.draw_texture_rect_region(tx, Rect2(p.x - w / 2.0, p.y - h / 2.0, w, h), Rect2(fr * 32, 0, 32, 39))

# ------------------------------------------------------------------ kor (ME6): lavdan kazanın altına üç kor; koşarsan söner
class Kor extends Adim3:
	var el := false
	var kos := 0.0
	func lav() -> Vector2: return I.yer_of(D.lav)
	func noktalar() -> Array: return [yer()] if el else [lav()]
	func hedef() -> Dictionary: return {nokta = yer(), ad = str(D.yer)} if el else {nokta = lav(), ad = "Lav yarığı"}
	func kart() -> String: return "%s · %d/%d" % ["Koru kazanın altına götür, koşma" if el else "Lavın kenarından kor al", say_("kor"), int(D.adet)]
	func istem() -> Array:
		if el: return ["Koru kazanın altına bırak", false] if uzak() < 20.0 else ["", false]
		return ["Maşayla kor al", false] if lav().distance_to(P()) < 22.0 else ["", false]
	func f() -> bool:
		if el:
			if uzak() >= 20.0: return false
			el = false
			var i := say_("kor")
			say_ekle("kor")
			ses()
			I.fx("kivilcim", I.yer_of(D.h))
			if i < D.soz.size(): I.soyle(I.veren(), str(D.soz[i]))
			if i + 1 >= int(D.adet): bitti = true
			return true
		if lav().distance_to(P()) >= 22.0: return false
		I.is_baslat("Kor maşaya geliyor", 0.8, _aldi, lav() + Vector2(20, -8))
		return true
	func _aldi() -> void:
		el = true
		kos = 0.0
		oyun.ses.cal("clank", 0.4, 1.4)
		I.fx("kivilcim", el_ucu())
		oyun.gorev._kart()
	func tik(dt: float) -> void:
		super(dt)
		if not el: return
		if oyun.oyuncu.hiz_kip == 2 and oyun.oyuncu.yuruyor: kos += dt
		else: kos = maxf(0.0, kos - dt * 2.0)
		if randf() < dt * 9.0: oyun.parca(el_ucu(), Vector2(randf_range(-6, 6), -12.0), 0.35, Color("#ffb060"))
		if kos > 0.4 or oyun.oyuncu.atilma > 0.0:
			el = false
			oyun.yazi(P() + Vector2(0, -28), "Söndü", Color("#b0a8a0"), 10)
			I.kisa("wind", 0.4, 2.4, 0.5)
			for i in 4: I.fx("duman", el_ucu())
			oyun.gorev._kart()
	func ust_ciz(n: Node2D) -> void:
		if not el: return
		var u := el_ucu()
		var y := 1.0 if u.x >= P().x else -1.0
		var k := (1.0 - clampf(kos / 0.4, 0.0, 1.0)) * (0.85 + 0.15 * sin(t * 13.0))
		n.draw_line(u + Vector2(-8 * y, 4), u + Vector2(2 * y, 0), Color("#4a4a52"), 1.6)
		n.draw_circle(u + Vector2(4 * y, -1), 9.0, Color(1.0, 0.5, 0.15, 0.22 * k))
		n.draw_rect(Rect2(u.x + 4 * y - 3, u.y - 4, 6, 6), Color("#2a1410"))
		n.draw_rect(Rect2(u.x + 4 * y - 2, u.y - 3, 4, 4), Color("#5a3a34").lerp(Color("#ff7a2a"), k)); n.draw_rect(Rect2(u.x + 4 * y - 1, u.y - 3, 2, 2), Color("#6a4a40").lerp(Color("#ffe08a"), k))

# ------------------------------------------------------------------ sap (TU6): lavın kenarına tut, ne olduğunu gör
class Sap extends Adim3:
	var son := -1.0
	func noktalar() -> Array: return [yer()] if son < 0.0 else []
	func istem() -> Array: return [str(D.f), false] if son < 0.0 and yakin() else ["", false]
	func f() -> bool:
		if son >= 0.0: return uzak() < 40.0
		if not yakin(): return false
		I.is_baslat(str(D.cubuk), 1.8, _oldu, yer() + Vector2(20, -10))
		return true
	func _oldu() -> void:
		son = 1.9
		ses()
		oyun.yazi(P() + Vector2(18, -30), str(D.sonuc), Color(str(D.renk)), 11)
		I.sus()
		sozler()
	func tik(dt: float) -> void:
		super(dt)
		if son < 0.0: return
		son -= dt
		if str(D.hal) == "yanar" and randf() < dt * 12.0: I.fx("kara", _uc())
		elif str(D.hal) == "tuter" and randf() < dt * 14.0: I.fx("duman", _uc())
		if son <= 0.0: bitti = true
	func _uc() -> Vector2: return P() + Vector2(23, -8)
	func ust_ciz(n: Node2D) -> void:
		var g := 0.0
		if son >= 0.0: g = 1.0
		elif I.job != null: g = clampf(float(I.job.t) / 1.8, 0.0, 1.0)
		if g <= 0.0: return
		var a := P() + Vector2(8, -13)
		var b := _uc()
		var c := Color(str(D.odun))
		n.draw_line(a, b, Color("#20140c"), 4.0); n.draw_line(a, b, c, 2.4)
		var uc := a.lerp(b, 0.62)
		match str(D.hal):
			"yanar":
				n.draw_line(uc, b, c.lerp(Color("#1a1210"), g), 2.6)
				if g > 0.55:
					for i in 4:
						var fl := roundf(sin(t * 14.0 + i * 1.9) * 1.5)
						var p := uc.lerp(b, i / 3.0)
						n.draw_rect(Rect2(p.x - 2, p.y - 6 + fl, 4, 6), Color("#e8502a")); n.draw_rect(Rect2(p.x - 1, p.y - 4 + fl, 2, 4), Color("#ffd23a"))
			"tuter": n.draw_line(uc, b, c.lerp(Color("#3a2c24"), g * 0.7), 2.6)
			_:
				n.draw_line(uc, b, c.lerp(Color("#ff9a5a"), 0.35 * g), 2.6)
				if son > 0.0 and fmod(t, 0.7) < 0.35: I._yildiz(n, b + Vector2(-3, -3), 0.8, Color("#fff0c0"))

# ------------------------------------------------------------------ vur (TU7, KU8, L8): taşa ya da çana bir kez vur, uzaktan gelen karşılığı dinle
class Vur extends Adim3:
	var sn := -1.0
	var halka := -1.0
	func noktalar() -> Array: return [yer()] if sn < 0.0 else []
	func istem() -> Array: return [str(D.f), false] if sn < 0.0 and yakin() else ["", false]
	func f() -> bool:
		if sn >= 0.0: return uzak() < 40.0
		if not yakin(): return false
		sn = 0.0
		var y: Vector2 = (I.yer_of(D.h) + Vector2(0, -8) - P()).normalized()
		oyun.oyuncu.bak(y)
		if D.has("alet"): oyun.oyuncu._savur({kind = "sword", mace = "gurz", reach = 22.0, cd = 0.7, n = str(D.alet)}, y)
		return true
	func tik(dt: float) -> void:
		super(dt)
		if D.has("alet"): oyun.oyuncu.odunc = str(D.alet) if uzak() < 70.0 else ""
		if halka >= 0.0: halka += dt
		if sn < 0.0: return
		var o := sn
		sn += dt
		if o < 0.13 and sn >= 0.13:
			var p: Vector2 = I.yer_of(D.h) + Vector2(0, -10)
			halka = 0.0
			ses()
			if D.has("alet"): oyun.vurus.yildizlar.append({p = p, a = -PI / 2.0, r = 13.0, t = 0.0, sure = 0.18, c = Color("#fff0c0")})
			I.fx(str(D.get("fx", "kivilcim")), p)
		var yn: float = float(D.get("yanit_sn", 1.1))
		if o < yn and sn >= yn:
			cal(D.yanit, float(D.yanit_guc))
			var yon := Vector2(float(D.yanit_yon[0]), float(D.yanit_yon[1])).normalized()
			oyun.yazi(P() + Vector2(0, -14) + yon * 58.0, str(D.yanit_yazi), Color(str(D.get("renk", "#ffe6a0"))), 12)
			if D.has("lav"): I.lav_kab = float(D.lav)
			if D.has("ben"): oyun.balon(str(D.ben), 2.4)
			I.sus()
			sozler()
		if sn >= yn + float(D.get("son_sn", 1.6)): bitti = true
	func ust_ciz(n: Node2D) -> void:
		if halka < 0.0 or halka > 0.9: return
		var p: Vector2 = I.yer_of(D.h) + Vector2(0, -8)
		for i in 3:
			var k := halka / 0.9 - i * 0.16
			if k <= 0.0: continue
			n.draw_arc(p, 6.0 + 62.0 * k, 0, TAU, 40, Color(1.0, 0.92, 0.7, 0.5 * (1.0 - k)), 1.4)
	func temizle() -> void:
		super()
		oyun.oyuncu.odunc = ""

# ------------------------------------------------------------------ uyan (TU7): lav gölünden Kara ejder kalkar
class Uyan extends Adim3:
	var ts := 0.0
	var c = null
	var bos := 0.0
	var kaynar := false
	func eksik(n: String) -> int: return maxi(0, int(D.gerekli[n]) - say_(n))
	func kart() -> String:
		var L: Array = []
		for n in D.gerekli: L.append("%s %d/%d" % ["kemik" if str(n) == "Ejder kemiği" else "pul", mini(say_(n), int(D.gerekli[n])), int(D.gerekli[n])])
		return "%s · %s" % [D.yaz, ", ".join(L)]
	func hedef() -> Dictionary: return {nokta = c.position, ad = str(D.k)} if c != null and is_instance_valid(c) else {nokta = yer(), ad = str(D.yer)}
	func tik(dt: float) -> void:
		super(dt)
		var tam := true
		for n in D.gerekli: if eksik(n) > 0: tam = false
		if tam:
			sozler()
			bitti = true
			return
		if c != null and (not is_instance_valid(c) or c.olu >= 0.0): c = null
		if c != null:
			bos = 0.0
			if not oyun.sakin(): c.mad = true
			if yer().distance_to(P()) > 500.0:      # peşini bırakır, lava döner
				oyun.vurus.toz(c.position, 10.0)
				c.queue_free()
				c = null
				ts = 0.0
				kaynar = false
			return
		for y in oyun.toplama.dusenler: if D.gerekli.has(str(y.n)): return      # düşen yerde duruyor
		if yer().distance_to(P()) > 220.0: return
		ts += dt
		I.lav_kab = 1.0
		if not kaynar:
			kaynar = true
			oyun.yazi(yer() + Vector2(0, -34), "GRRROOOAR!", Color("#ff8a4a"), 15)
			oyun.ses.dosya("canli/atk_kara_ejder", 0.95, 0.75)
			if D.has("ben"): oyun.balon(str(D.ben), 1.8)
		if ts < 1.4: return
		c = I.canavar(str(D.k), yer() + Vector2(0, 26), 10.0, 90.0)
		ts = 0.0
		if c == null: return
		for dr in c.D.drops:      # ne eksikse hepsini bırakır: iş takılmaz
			var n := str(dr.n)
			if D.gerekli.has(n): dr.p = 1.0; dr.min = maxi(1, eksik(n)); dr.max = dr.min
		for i in 16: oyun.parca(yer() + Vector2(randf_range(-30, 30), -12), Vector2(randf_range(-30, 30), -30.0 - randf() * 40.0), 0.8, Color("#ff9a3a") if i % 2 else Color("#ffe08a"))
	func temizle() -> void:
		super()
		I.canavar_sil()

# ------------------------------------------------------------------ yem (TF2): kertenkele yer, sürtünür, pulu kayada kalır
class Yem extends Adim3:
	var L: Array = []          # [{p, st, t, h, gel, al}]   st: 0 boş, 1 yem var, 2 geliyor, 3 yiyor, 4 sürtünüyor, 5 gidiyor, 6 kaçtı
	func kur() -> void:
		for i in int(D.gerek) - mini(int(D.gerek), say_(str(D.yerden))):
			var p := yer_sec(I.yer_of(D.m), 95.0, 250.0, 13.0, int(D.bio), L, 105.0)
			if p == Vector2.INF: continue
			var x := {p = p, st = 0, t = 0.0, h = null, gel = Vector2.ZERO, pul = false, al = false, n = null}
			L.append(x)
			x.n = dugum(p, _kaya_ciz.bind(x))
	func _kaya_ciz(n: Node2D, x: Dictionary) -> void:
		I._golge(n, 13.0)
		I._r(n, -12, -5, 24, 7, "#1c1618"); I._r(n, -11, -7, 21, 7, "#4a3c3c"); I._r(n, -10, -7, 18, 2, "#7a6258"); I._r(n, 5, -4, 5, 3, "#34282a"); I._r(n, -8, -3, 6, 1, "#2a2022")
		if x.st >= 1 and x.st <= 3: I._r(n, -4, -9, 5, 3, "#8a2f2a"); I._r(n, -4, -9, 5, 1, "#c85a4a"); I._r(n, 1, -8, 2, 1, "#f0e4d0")
		if x.pul and not x.al:
			var tx: Texture2D = oyun.env.ikon_al("Lav pulu")
			if tx != null: n.draw_texture_rect(tx, Rect2(1, -14, 9, 9), false)
			if fmod(t, 1.1) < 0.3: I._yildiz(n, Vector2(8, -13), 0.8, Color("#ffd08a"))
	func _en():
		var en = null
		for x in L: if not x.al and (en == null or x.p.distance_to(P()) < en.p.distance_to(P())): en = x
		return en
	func tik(dt: float) -> void:
		super(dt)
		if say_(str(D.yerden)) >= int(D.gerek) or _en() == null:
			sozler()
			bitti = true
			return
		for x in L:
			x.n.queue_redraw()
			x.t += dt
			var d: float = x.p.distance_to(P())
			if x.h != null and x.st >= 2 and x.st <= 4 and x.h.usulca(dt):
				x.st = 6; x.t = 0.0
				oyun.ses.dosya("canli/atk_lav_kertenkelesi", 0.35, 1.3)
			match int(x.st):
				1:
					if d > 74.0 and x.t > 1.2:
						x.st = 2; x.t = 0.0
						if x.h == null:
							x.gel = x.p + Vector2(110, 14)
							for k in 24:
								var g: Vector2 = x.p + Vector2.from_angle(randf() * TAU) * 115.0
								if g.distance_to(P()) > 90.0 and not oyun.engel(g, 8.0) and oyun.tile_at(g) < 3 and I._yol_acik(g, x.p + (g - x.p).normalized() * 20.0):
									x.gel = g
									break
							x.h = hayvan("lav_kertenkelesi", x.gel, 46.0, 14.0)
							x.h.n.modulate.a = 0.0
				2:
					x.h.n.modulate.a = minf(1.0, x.h.n.modulate.a + dt * 2.0)
					if x.h.yuru(x.p + Vector2(-16.0 if x.gel.x < x.p.x else 16.0, 4), 46.0, dt):
						x.st = 3; x.t = 0.0
						x.h.bak(x.p.x - x.h.p.x)
				3:
					x.h.r.frame = int(t * 6.0) % 2
					if fmod(x.t, 0.6) < dt: oyun.ses.cal("pick", 0.2, 0.7)
					if x.t > 2.2: x.st = 4; x.t = 0.0
				4:
					x.h.r.position.x = sin(t * 11.0) * 2.5
					if fmod(x.t, 0.4) < dt:
						I.kisa("wind", 0.3, 3.0, 0.25)
						oyun.yazi(x.p + Vector2(randf_range(-6, 6), -20), "hışt", Color("#ffcf9a"), 8)
					if x.t > 1.7:
						x.st = 5; x.t = 0.0; x.pul = true
						x.h.r.position.x = 0.0
						oyun.ses.cal("coin", 0.35, 1.3)
				5, 6:
					if x.h != null:
						x.h.yuru(x.gel, 120.0 if x.st == 6 else 52.0, dt)
						if x.st == 6: x.h.usulca(dt)
						x.h.n.modulate.a = move_toward(x.h.n.modulate.a, 0.0, dt * (0.9 if x.st == 6 else 0.5))
					if x.st == 6 and x.t > 3.5: x.st = 1; x.t = 1.2; x.h.dolu = 0.0; x.h.urktu = 0.0
	func noktalar() -> Array:
		var en = _en()
		return [en.p + Vector2(0, 7)] if en != null and (en.st == 0 or en.pul) and en.p.distance_to(P()) < 60.0 else []
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = 290.0, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, mini(say_(str(D.yerden)), int(D.gerek)), int(D.gerek)]
	func istem() -> Array:
		var en = _en()
		if en == null: return ["", false]
		var d: float = en.p.distance_to(P())
		if d < 24.0 and en.pul: return ["Pulu al", false]
		if d < 24.0 and en.st == 0: return ["Kayaya yem bırak", false]
		if en.st == 1 and d < 74.0: return ["Geri çekil, bekle", false, false]
		if en.st == 6 and d < 130.0: return ["Ürktü · uzaklaş, yine gelir", true, false]
		if en.st >= 2 and en.st <= 4 and d < 110.0: return ["Kıpırdama", false, false]
		return ["", false]
	func f() -> bool:
		var en = _en()
		if en == null or en.p.distance_to(P()) >= 24.0: return false
		if en.pul:
			en.al = true
			ver_("Lav pulu", 1, P() + Vector2(0, -26))
			oyun.ses.cal("found", 0.6)
			var i := mini(say_("pul_soz"), D.benler.size() - 1)
			I.say["pul_soz"] = i + 1
			oyun.balon(str(D.benler[i]), 2.2)
			return true
		if en.st != 0: return false
		I.is_baslat("Yem kayaya konuyor", 0.8, func():
			if en.st == 0: en.st = 1; en.t = 0.0; oyun.ses.cal("pick", 0.5, 0.8), en.p)
		return true

# ------------------------------------------------------------------ fener (TF5): gece üç yere dik, güveler toplanır, tozu dökülür
class Fener extends Adim3:
	var L: Array = []          # [{p, t, al, n, l}]
	func _dikilen() -> int: return say_("fener")
	func m() -> Vector2: return I.yer_of(D.m)
	func aday() -> Vector2:
		var b: Vector2 = oyun.oyuncu.bakis
		return (P() + Vector2(b.x * 17.0, b.y * 13.0)).round()
	func uygun() -> String:
		var p := aday()
		if p.distance_to(m()) > I.DAIRE or oyun.bio_at(p) != int(D.bio): return "uzak"
		if oyun.engel(p, 5.0) or oyun.tile_at(p) > 2: return "dolu"
		for x in L: if x.p.distance_to(p) < 110.0: return "yakın"
		return ""
	func bekleyen():      # tozu alınmamış en yakın fener
		var en = null
		for x in L: if not x.al and (en == null or x.p.distance_to(P()) < en.p.distance_to(P())): en = x
		return en
	func korur() -> bool:
		for x in L: if x.p.distance_to(P()) < 90.0: return true
		return false
	func tik(dt: float) -> void:
		super(dt)
		if say_(str(D.yerden)) >= int(D.gerek):
			sozler()
			bitti = true
			return
		for x in L:
			var o: float = x.t
			x.t += dt
			x.n.queue_redraw()
			x.l.energy = 0.8 * oyun.zaman.isik_gucu() * (0.94 + 0.06 * sin(t * 6.0 + x.p.x))
			if o < 1.2 and x.t >= 1.2: I.kisa("hum", 0.35, 1.9, 1.8)
			if o < 5.0 and x.t >= 5.0:
				oyun.ses.cal("magic", 0.35, 1.7)
				oyun.yazi(x.p + Vector2(0, -44), "pır pır", Color("#e0c0ff"), 9)
			if x.t > 3.0 and not x.al and randf() < dt * 7.0: oyun.parca(x.p + Vector2(randf_range(-14, 14), -30), Vector2(randf_range(-3, 3), 12.0), 1.6, Color("#e8c8ff"))
	func _fener_ciz(n: Node2D, x: Dictionary) -> void:
		I._golge(n, 5.0)
		if x.t > 5.0 and not x.al:      # yere dökülen toz
			for i in 11: I._r(n, -12 + (i * 7) % 24, 1 + (i * 5) % 7 - 2, 1.4, 1.4, Color(0.92, 0.78, 1.0, 0.55 + 0.45 * sin(t * 4.0 + i)))
		I._r(n, -1, -26, 2, 26, "#5a3d22"); I._r(n, -1, -26, 1, 26, "#7a5632"); I._r(n, -1, -27, 7, 2, "#5a3d22")
		n.draw_circle(Vector2(5, -20), 9.0, Color(1.0, 0.82, 0.45, 0.16))
		I._r(n, 2, -25, 7, 9, "#2a2018"); I._r(n, 3, -23, 5, 6, "#ffd88a"); I._r(n, 4, -22, 3, 4, "#fff6d0")
		var kac := clampf((x.t - 0.8) / 3.0, 0.0, 1.0)
		var git := 0.0
		if x.al: git = clampf(x.t - x.alt, 0.0, 3.0)
		for i in 6:
			var ac := t * (1.5 + 0.17 * i) + i * TAU / 6.0
			var r := lerpf(120.0, 13.0 + 3.0 * (i % 3), kac) + git * 60.0
			var a := kac * (1.0 - git / 2.0)
			if a > 0.02:
				n.draw_set_transform(Vector2.ZERO)
				guve_ciz(n, Vector2(5.0 + cos(ac) * r, -24.0 + sin(ac * 1.3) * r * 0.5 - git * 30.0), i, 0.42)
	func noktalar() -> Array:
		var en = bekleyen()
		return [en.p + Vector2(0, 6)] if en != null and en.t > 5.0 else []
	func hedef() -> Dictionary:
		var en = bekleyen()
		if en != null: return {nokta = en.p, ad = "Fener"}
		return {daire = m(), r = I.DAIRE, ad = str(D.yer)} if vakit() else {}
	func kart() -> String:
		var en = bekleyen()
		if en != null: return "%s · %d/3" % ["Güvelerin dökülen tozunu al" if en.t > 5.0 else "Güveler ışığa geliyor, bekle", _dikilen()]
		return "%s · %d/3" % [D.yaz, _dikilen()] if vakit() else str(D.gunduz)
	func istem() -> Array:
		var en = bekleyen()
		if en != null:
			var d: float = en.p.distance_to(P())
			if d < 26.0 and en.t > 5.0: return ["Dökülen tozu al", false]
			return ["Güveler geliyor · bekle", false, false] if d < 90.0 else ["", false]
		if not vakit() or m().distance_to(P()) > I.DAIRE + 20.0: return ["", false]
		match uygun():
			"": return [str(D.f), false]
			"yakın": return ["Öbür fenere çok yakın · biraz uzaklaş", true, false]
			"dolu": return ["Buraya dikilmez", true, false]
		return ["", false]
	func f() -> bool:
		var en = bekleyen()
		if en != null:
			if en.p.distance_to(P()) >= 26.0 or en.t <= 5.0: return false
			en.al = true
			en.alt = en.t
			ver_("Güve tozu", 2, P() + Vector2(0, -26))
			oyun.ses.cal("found", 0.6)
			var i := clampi(_dikilen() - 1, 0, D.benler.size() - 1)
			oyun.balon(str(D.benler[i]), 2.4)
			return true
		if not vakit() or uygun() != "" or m().distance_to(P()) > I.DAIRE + 20.0: return false
		var p := aday()
		I.is_baslat(str(D.f), 0.8, _dikti.bind(p), p)
		return true
	func _dikti(p: Vector2) -> void:
		var x := {p = p, t = 0.0, al = false, alt = 0.0, n = null, l = null}
		x.n = dugum(p, _fener_ciz.bind(x))
		x.l = isik(p + Vector2(5, -20), 78.0, Color(1.0, 0.82, 0.55), 0.8)
		L.append(x)
		say_ekle("fener")
		ses()
		I.fx("toz", p)
		if say_("fener") > 3: I.say["fener"] = 3

# ------------------------------------------------------------------ güveler (IN2): aralarında koşmadan dur, omzuna konsunlar
class Guveler extends Adim3:
	var L: Array = []          # [{p, kac, kon, t, n, alan}]
	var omuz := 0
	func kur() -> void:
		omuz = say_("omuz")
		for i in int(D.adet):
			if say_("b%d" % i) > 0: continue
			var p := yer_sec(I.yer_of(D.m), 120.0, 370.0, 10.0, int(D.bio), L, 130.0)
			if p == Vector2.INF: continue
			var x := {i = i, p = p, kac = 0.0, kon = 0, t = 0.0, n = null, bit = -1.0}
			L.append(x)
			x.n = dugum(p, _ciz.bind(x))
			x.l = isik(p + Vector2(0, -16), 58.0, Color(0.78, 0.6, 1.0), 0.0)
	func _ciz(n: Node2D, x: Dictionary) -> void:
		n.draw_circle(Vector2(0, -14), 26.0, Color(0.7, 0.45, 1.0, 0.05))
		for i in 6 - int(x.kon):
			var ac := t * (0.9 + 0.13 * i) + i * TAU / 6.0
			var r := 15.0 + 5.0 * (i % 3)
			if x.kac > 0.0: r += 80.0 * minf(1.0, minf((4.0 - x.kac) * 2.5, x.kac))
			if x.bit >= 0.0: r += x.bit * 50.0
			guve_ciz(n, Vector2(cos(ac) * r, -18.0 + sin(ac * 1.4) * r * 0.55), i)
	func _en():
		var en = null
		for x in L: if x.bit < 0.0 and (en == null or x.p.distance_to(P()) < en.p.distance_to(P())): en = x
		return en
	func tik(dt: float) -> void:
		super(dt)
		for x in L:
			x.n.queue_redraw()
			if x.bit >= 0.0:
				x.bit += dt
				x.n.modulate.a = clampf(1.0 - x.bit / 2.0, 0.0, 1.0)
			x.l.energy = 0.75 * oyun.zaman.isik_gucu() * x.n.modulate.a
		var en = _en()
		if en == null or say_(str(D.yerden)) >= int(D.gerek):
			sozler()
			oyun.balon(str(D.ben), 2.6)
			bitti = true
			return
		var d: float = en.p.distance_to(P())
		if en.kac > 0.0:
			en.kac -= dt
			return
		if d < 90.0 and kosuyor():
			en.kac = 4.0; en.t = 0.0
			oyun.yazi(en.p + Vector2(0, -36), "Dağıldılar!", Color("#ff9ad0"), 10)
			I.kisa("wind", 0.35, 2.6, 0.5)
			return
		if d > 26.0: return
		en.t += dt
		if randf() < dt * 6.0: oyun.parca(P() + Vector2(randf_range(-10, 10), -26), Vector2(randf_range(-3, 3), 10.0), 1.0, Color("#e8c8ff"))
		if en.t < 1.3: return
		en.t = 0.0
		en.kon += 1
		omuz += 1
		I.say["omuz"] = omuz
		oyun.ses.cal("magic", 0.35, 1.5 + 0.12 * omuz)
		ver_("Güve tozu", 1, P() + Vector2(0, -30))
		if en.kon >= 2:
			en.bit = 0.0
			I.say["b%d" % en.i] = 1
			var S: Array = D.get("bulundu", [])
			var k := omuz / 2 - 1
			if k >= 0 and k < S.size(): oyun.balon(str(S[k]), 2.4)
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, mini(say_(str(D.yerden)), int(D.gerek)), int(D.gerek)]
	func istem() -> Array:
		var en = _en()
		if en == null: return ["", false]
		var d: float = en.p.distance_to(P())
		if en.kac > 0.0: return ["Dağıldılar · bekle, dönerler", true, false] if d < 130.0 else ["", false]
		if d < 26.0: return ["Dur · omzuna konuyorlar", false, false]
		return ["Aralarına gir, koşma", false, false] if d < 90.0 else ["", false]
	func ust_ciz(n: Node2D) -> void:
		for i in omuz:      # omzundaki güveler işin sonuna kadar kalır
			guve_ciz(n, P() + [Vector2(-7, -19), Vector2(7, -18), Vector2(-9, -13), Vector2(8, -12), Vector2(-1, -31), Vector2(5, -26)][i % 6], i * 3, 0.26)

# ------------------------------------------------------------------ bas (TF6): üç kızgın taşın üstünde kıpırdamadan dur
class Bas extends Adim3:
	var L: Array = []          # [{p, g, al, n, i}]
	func kur() -> void:
		for i in 3:
			if say_("b%d" % i) > 0: continue
			var p := yer_sec(I.yer_of(D.m), 70.0, 190.0, 11.0, int(D.bio), L, 60.0)
			if p == Vector2.INF: continue
			var x := {i = i, p = p, g = 0.0, al = false, n = null}
			L.append(x)
			x.n = dugum(p + Vector2(0, -6), _ciz.bind(x))      # kahramanın ayağının altında kalsın
	func _ciz(n: Node2D, x: Dictionary) -> void:
		n.draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.5))
		var k := 0.5 + 0.5 * sin(t * 2.6 + x.i)
		n.draw_circle(Vector2.ZERO, 21.0, Color(1.0, 0.35, 0.1, 0.10 + 0.06 * k))
		n.draw_circle(Vector2(0, 3), 15.0, Color("#1a1012")); n.draw_circle(Vector2.ZERO, 14.5, Color("#54302a").lerp(Color("#a8401e"), 0.35 + 0.35 * k)); n.draw_circle(Vector2(-2, -2), 10.0, Color("#8a4028").lerp(Color("#e0662a"), 0.4 + 0.4 * k))
		n.draw_set_transform(Vector2.ZERO)
		for i in 3: I._r(n, -8 + i * 6, 3 + (i % 2) * 3, 4, 1, Color("#ffb04a"))
		if x.al: I._r(n, -5, 4, 3, 5, "#2a1614"); I._r(n, 2, 4, 3, 5, "#2a1614")      # taban izi kalır
	func _en():
		var en = null
		for x in L: if not x.al and (en == null or x.p.distance_to(P()) < en.p.distance_to(P())): en = x
		return en
	func ustunde(x) -> bool: return absf(P().x - x.p.x) < 11.0 and absf(P().y - x.p.y) < 8.0
	func tik(dt: float) -> void:
		super(dt)
		for x in L:
			x.n.queue_redraw()
			if randf() < dt * 2.0: oyun.parca(x.p + Vector2(randf_range(-9, 9), -2), Vector2(0, -10), 0.7, Color(1.0, 0.7, 0.45, 0.45))
		var en = _en()
		if en == null:
			sozler()
			bitti = true
			return
		if not ustunde(en):
			en.g = maxf(0.0, en.g - dt * 2.0)
			return
		if not duruyor(): return
		en.g += dt
		if en.g < 2.0: return
		en.al = true
		var i := 0
		for k in 3: i += mini(1, say_("b%d" % k))
		I.say["b%d" % en.i] = 1
		oyun.ses.cal("found", 0.5)
		oyun.balon(str(D.benler[mini(i, 2)]), 2.2)
		oyun.gorev._kart()
	func noktalar() -> Array: return []
	func hedef() -> Dictionary:
		var en = _en()
		return {nokta = en.p, ad = "Kızgın taş"} if en != null else {}
	func kart() -> String: return "%s · %d/3" % [D.yaz, mini(1, say_("b0")) + mini(1, say_("b1")) + mini(1, say_("b2"))]
	func istem() -> Array:
		var en = _en()
		if en == null: return ["", false]
		if ustunde(en): return ["Kıpırdama", false, false]
		return ["Taşın üstüne bas, dur", false, false] if en.p.distance_to(P()) < 60.0 else ["", false]
	func ust_ciz(n: Node2D) -> void:
		var en = _en()
		if en != null and en.g > 0.0: cubuk(n, en.g / 2.0, Color("#ffb04a"))

# ------------------------------------------------------------------ yatık duman (ME8): yerden akar, eski ocak taşına götürür
class Yatik extends Adim3:
	var N: Array = []
	var u := 0.0               # dumanın başı, yol boyunca piksel
	var top := 0.0
	var sil := -1.0
	var tas: Node2D
	func kur() -> void:
		N = [yer()]
		N.append_array(yol_sec(yer(), int(D.durak), 130.0, 190.0))
		if N.size() < 2: N.append(yer() + Vector2(-90, 40))
		for i in N.size() - 1: top += N[i].distance_to(N[i + 1])
		tas = dugum(N[-1], _tas_ciz)
	func nokta(k: float) -> Vector2:
		for i in N.size() - 1:
			var d: float = N[i].distance_to(N[i + 1])
			if k <= d: return N[i].lerp(N[i + 1], k / d) + (N[i + 1] - N[i]).normalized().orthogonal() * sin(k * 0.045) * 9.0 * minf(1.0, minf(k, d - k) / 20.0)
			k -= d
		return N[-1]
	func vardi() -> bool: return u >= top - 24.0
	func korur() -> bool: return true
	func _tas_ciz(n: Node2D) -> void:
		I._golge(n, 15.0)
		for i in 5: I._r(n, -17 + i * 8, 1 + (i % 2), 6, 4, "#3a3236")
		I._r(n, -13, -15, 26, 17, "#1c181c"); I._r(n, -12, -14, 24, 15, "#5c5258"); I._r(n, -12, -14, 24, 2, "#82767c"); I._r(n, 7, -12, 5, 12, "#463e44")
		if sil < 0.0:
			I._r(n, -11, -15, 22, 5, "#8a8486"); I._r(n, -8, -10, 14, 3, "#777174"); I._r(n, -9, -16, 12, 1, "#a8a2a4")
			return
		var g := 0.6 + 0.4 * sin(t * 3.0)      # elmas mühür
		n.draw_circle(Vector2(0, -7), 9.0, Color(1.0, 0.62, 0.5, 0.18 * g))
		n.draw_colored_polygon(PackedVector2Array([Vector2(0, -13), Vector2(6, -8), Vector2(0, -1), Vector2(-6, -8)]), Color("#2a2024"))
		n.draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(5, -8), Vector2(0, -2), Vector2(-5, -8)]), Color("#ff9a86").lerp(Color("#d8b0ff"), 0.5 + 0.5 * sin(t * 1.4)))
		n.draw_line(Vector2(-5, -8), Vector2(5, -8), Color("#fff0ea"), 0.8)
	func tik(dt: float) -> void:
		super(dt)
		tas.queue_redraw()
		if not vakit() and u < 1.0: return
		if sil >= 0.0:
			sil += dt
			if sil > 3.0:
				sozler()
				bitti = true
			return
		if not vardi():
			if nokta(u).distance_to(P()) < 110.0: u += 74.0 * dt
			if vardi(): oyun.gorev._kart()
			if fmod(t, 2.4) < dt: I.kisa("wind", 0.25, 0.6, 1.8)
	func noktalar() -> Array: return [N[-1] + Vector2(-20, 5)] if vardi() and sil < 0.0 else []
	func hedef() -> Dictionary:
		var b := nokta(u)
		return {nokta = b, ad = str(D.yer)} if b.distance_to(P()) > 120.0 else {}
	func kart() -> String: return "Eski taşın külünü sil" if vardi() else str(D.yaz)
	func istem() -> Array: return ["Külü sil", false] if vardi() and sil < 0.0 and N[-1].distance_to(P()) < 30.0 else ["", false]
	func f() -> bool:
		if not vardi() or sil >= 0.0 or N[-1].distance_to(P()) >= 30.0: return false
		I.is_baslat("Kül siliniyor", 1.4, _sildi, N[-1])
		return true
	func _sildi() -> void:
		sil = 0.0
		oyun.ses.cal("magic", 0.6, 0.8)
		I.fx("toz", N[-1] + Vector2(0, -4))
		oyun.balon(str(D.ben), 3.2)
	func yerde_ciz(n: Node2D) -> void:
		var k := 0.0
		var i := 0
		while k < u:
			var p := nokta(k)
			if absf(p.x - P().x) < 250.0 and absf(p.y - P().y) < 160.0:
				var yas := clampf((u - k) / 420.0, 0.0, 1.0)
				var c := Color(1.0, 0.52, 0.42) if i % 2 == 0 else Color(0.72, 0.5, 1.0)
				c.a = 0.34 * (1.0 - 0.65 * yas) * minf(1.0, (u - k) / 14.0 + 0.3)
				n.draw_set_transform(p + Vector2(sin(t * 1.1 + i) * 3.0, sin(t * 0.8 + i * 1.7) * 1.5), 0.0, Vector2(1.0, 0.45))
				n.draw_circle(Vector2.ZERO, 11.0 + 2.5 * sin(t * 1.6 + i * 0.9), c)
			k += 9.0
			i += 1
		n.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ bulus (IN7, KV2, NL2, L7): saatine ya da uykusuna göre aranan şeyler
class Bulus extends "res://scripts/is_adim2.gd".Bul:
	var kayan := 0.0
	func _kur(x: Dictionary) -> void:
		var p: Vector2 = x.p
		match cesit():
			"yildiz":
				x.n = dugum(p, _ot_ciz.bind(x))
				x.h = isik(p + Vector2(0, -9), 44.0, Color(0.78, 0.86, 1.0), 0.0)      # gece karanlığı yıldızları karartmasın
			"kehribar":
				bitki("Bazalt", p, 1.0, int(x.i) % 2 == 1)
				x.n = dugum(p + Vector2(0, 0.6), _damar_ciz.bind(x))
				x.h = isik(p + Vector2(0, -8), 46.0, Color(1.0, 0.62, 0.2), 0.0)
			"gomlek":
				bitki("Kristal", p + Vector2(0, -3), 1.05, int(x.i) % 2 == 1)
				x.n = dugum(p, _gomlek_ciz.bind(x))
				if int(x.i) % 2 == 1:
					x.h = hayvan("isik_engeregi", p + Vector2(-26, 3), 31.0, 30.0)
					x.h.r.frame = 0
					x.h.ek = func(n: Node2D):
						if x.hal == 0 and fmod(t + x.i, 2.4) < 1.5: n.draw_string(Tema.dunya, Vector2(4, -25 - fmod(t + x.i, 2.4) * 5.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.9, 0.94, 1.0, 0.8))
			"sizinti": x.n = dugum(p + Vector2(0, 40), _sizinti_ciz.bind(x))
	func _ot_ciz(n: Node2D, x: Dictionary) -> void:
		for i in 7:
			var a := -0.9 + i * 0.3 + sin(t * 1.4 + i + x.p.x) * 0.06
			var u := Vector2(sin(a), -cos(a)) * (9.0 + (i * 5) % 6)
			n.draw_line(Vector2(-4.0 + i * 1.4, 0), Vector2(-4.0 + i * 1.4, 0) + u, Color("#2c2450"), 2.2); n.draw_line(Vector2(-4.0 + i * 1.4, 0), Vector2(-4.0 + i * 1.4, 0) + u, Color("#6a5aa8") if i % 2 else Color("#54488c"), 1.2)
		if x.al or not vakit(): return
		var d: float = x.p.distance_to(P())
		var g := clampf((190.0 - d) / 60.0, 0.0, 1.0)
		if g <= 0.0: return
		n.draw_circle(Vector2(0, -8), 12.0, Color(0.8, 0.85, 1.0, 0.10 * g))
		for i in 6:
			var k := 0.5 + 0.5 * sin(t * (2.0 + 0.3 * i) + i * 2.1)
			I._yildiz(n, Vector2(-8 + (i * 7) % 17, -4.0 - (i * 5) % 14), 0.75 * k, Color(0.92, 0.95, 1.0, 1.0) * Color(1, 1, 1, g))
	func _damar_ciz(n: Node2D, x: Dictionary) -> void:
		var v: bool = vakit() and not x.al
		var k := 0.75 + 0.25 * sin(t * 2.2 + x.i)
		var c := Color("#5a4028") if not v else Color("#ff9a2a").lerp(Color("#ffe08a"), k)
		if x.al: c = Color("#1c1618")
		if v: n.draw_circle(Vector2(0, -9), 15.0, Color(1.0, 0.62, 0.2, 0.14 * k))
		n.draw_polyline(PackedVector2Array([Vector2(-7, -5), Vector2(-3, -10), Vector2(1, -8), Vector2(5, -14)]), c, 2.6)
		n.draw_line(Vector2(1, -8), Vector2(6, -5), c, 2.0)
		if v and fmod(t + x.i, 1.4) < 0.4: I._yildiz(n, Vector2(3, -13), 1.0, Color("#fff0c0"))
	func _gomlek_ciz(n: Node2D, x: Dictionary) -> void:
		if x.al: return
		var g := 0.65 + 0.35 * sin(t * 2.0 + x.i)
		var L2 := PackedVector2Array()
		for i in 12: L2.append(Vector2(-13.0 + i * 2.4, 2.0 + sin(i * 0.95) * 3.0))
		n.draw_polyline(L2, Color(0.72, 0.6, 1.0, 0.25 * g), 7.0)
		n.draw_polyline(L2, Color("#4a3a78"), 4.4); n.draw_polyline(L2, Color("#e6dcff").lerp(Color("#b8f0ff"), g * 0.5), 3.0)
		for i in 5: I._r(n, -11 + i * 5, 0.6 + sin((1 + i * 2) * 0.95) * 3.0, 1.4, 1.4, "#a890e0")
	func _sizinti_ciz(n: Node2D, x: Dictionary) -> void:
		# geminin bordasında: x.of yerine tanımdaki "delik"; su damlar, tıkanınca yosun kalır
		var o: Vector2 = Vector2(float(D.delik[x.i][0]), float(D.delik[x.i][1])) - x.p - Vector2(0, 40)
		if x.al:
			I._r(n, o.x - 4, o.y - 1, 8, 3, "#3a2a5a"); I._r(n, o.x - 3, o.y - 1, 6, 1, "#8a68c0")
			return
		var g := clampf((70.0 - x.p.distance_to(P())) / 26.0, 0.0, 1.0)
		if g <= 0.0: return
		I._r(n, o.x - 3, o.y, 6, 1.4, Color(0.05, 0.03, 0.02, g))
		for i in 3:
			var k := fmod(t * 1.5 + i * 0.33, 1.0)
			I._r(n, o.x - 2 + i * 1.6, o.y + 1 + k * 9.0, 1.4, 3, Color(0.62, 0.86, 1.0, g * (1.0 - k * 0.6)))
	func _hal(x: Dictionary, d: float, dt: float) -> void:
		x.ht += dt
		x.n.queue_redraw()
		if cesit() == "yildiz": x.h.energy = clampf((190.0 - d) / 60.0, 0.0, 1.0) * (0.9 + 0.18 * sin(t * 2.6 + x.i)) if vakit() and not x.al else 0.0
		if cesit() == "kehribar": x.h.energy = (0.75 + 0.1 * sin(t * 2.2 + x.i)) if vakit() and not x.al else 0.0
		if cesit() != "gomlek" or x.h == null or x.hal != 0: return
		x.h.r.scale.y = 0.80 + 0.04 * sin(t * 2.0 + x.i)      # kıvrılmış uyuyor
		if not x.h.usulca(dt): return
		x.hal = 1
		I.is_dur()
		x.h.n.visible = false
		oyun.ses.dosya("canli/atk_isik_engeregi", 0.7, 1.0)
		oyun.yazi(x.h.p + Vector2(0, -36), "Tısss! Uyandı", Color("#ff9ad0"), 11)
		var c = I.canavar("Işık engereği", x.h.p, 0.0, 14.0, "Işık pulu")
		if c == null: c = I.canavar("Işık engereği", x.h.p, 14.0, 60.0, "Işık pulu")
	func _alinir(x: Dictionary) -> bool: return not x.al and vakit()
	func tik(dt: float) -> void:
		if not vakit():
			t += dt
			for x in L: _hal(x, x.p.distance_to(P()), dt)
			if _tamam():
				sozler()
				bitti = true
			return
		if cesit() == "yildiz":
			kayan -= dt
			if kayan <= 0.0:      # arada bir yıldız kayar
				kayan = 7.0 + randf() * 5.0
				var b := P() + Vector2(randf_range(-120, 60), -112)
				for i in 14: oyun.parca(b + Vector2(i * 5.0, i * 2.2), Vector2(24, 10), 0.35 + i * 0.05, Color(0.92, 0.95, 1.0, 0.9))
		super(dt)
	func hedef() -> Dictionary:
		if not vakit(): return {}
		if D.has("ok"): return {nokta = yer(), ad = str(D.yer)}
		return super()
	func kart() -> String: return super() if vakit() else str(D.gunduz)
	func istem() -> Array:
		if not vakit(): return ["", false]
		var r: Array = super()
		var en = _en()
		if r[0] == "" and cesit() == "gomlek" and en != null and en.h != null and en.hal == 0 and en.p.distance_to(P()) < 100.0: return ["Usulca · yürü, dur, yürü", false, false]
		return r
	func f() -> bool: return super() if vakit() else false
	func temizle() -> void:
		super()
		if cesit() == "gomlek": I.canavar_sil()

# ------------------------------------------------------------------ karanlık (KU7): iki gölge kurdunun yalnız gözleri görünür
class Karanlik extends Adim3:
	var L: Array = []
	var olen := 0
	var gec := {}
	var bas := 0.0
	func silah() -> String: return str(D.silah) if vakit() or not L.is_empty() else ""
	func korur() -> bool: return true
	func hedef() -> Dictionary: return {nokta = yer(), ad = str(D.yer)} if vakit() and uzak() > 220.0 else {}
	func kart() -> String:
		if L.is_empty() and not vakit(): return str(D.gunduz)
		return "%s · %d/2" % [D.yaz, olen]
	func tik(dt: float) -> void:
		oyun.oyuncu.odunc = silah()
		if L.is_empty() and not vakit(): return
		super(dt)
		for k in range(L.size() - 1, -1, -1): if not is_instance_valid(L[k]) or L[k].olu >= 0.0: L.remove_at(k)
		if olen >= 2:
			sozler()
			bitti = true
			return
		if uzak() > 260.0: return
		bas += dt
		if bas < 1.6: return
		I.takilan(L, gec, dt)
		I.yaklas(L, P())
		while L.size() + olen < 2:
			var c = I.canavar(str(D.k), P(), 150.0, 210.0)
			if c == null: break
			L.append(c)
			oyun.ses.dosya("canli/atk_golge_kurdu", 0.5, 0.8)
		for c in L:
			if not oyun.sakin(): c.mad = true
			var a := clampf((56.0 - c.position.distance_to(P())) / 30.0, 0.0, 1.0)      # dibine girince gövdesi seçilir
			c.modulate = Color(0.03, 0.03, 0.08).lerp(Color(0.5, 0.45, 0.65), a)
			c.modulate.a = 0.35 + 0.65 * a
	func oldu(c) -> void:
		if not L.has(c): return
		c.modulate = Color.WHITE
		olen += 1
		I.sus()
		if olen <= D.vurdu.size(): I.soyle(I.veren(), str(D.vurdu[olen - 1]))
		oyun.gorev._kart()
	func ust_ciz(n: Node2D) -> void:
		for c in L:
			if not is_instance_valid(c) or c.olu >= 0.0: continue
			if fmod(t + c.get_instance_id() % 7, 3.4) < 0.14: continue
			var y := 1.0 if P().x >= c.position.x else -1.0
			var p: Vector2 = c.position + Vector2(13.0 * y, -24.0)
			n.draw_circle(p, 7.0, Color(0.75, 0.4, 1.0, 0.16))
			for k in 2: n.draw_rect(Rect2(p.x - 3.0 + k * 5.0, p.y, 2, 2), Color("#e8b0ff")); n.draw_rect(Rect2(p.x - 3.0 + k * 5.0, p.y, 1, 1), Color.WHITE)
	func temizle() -> void:
		super()
		oyun.oyuncu.odunc = ""
		I.canavar_sil()

# ------------------------------------------------------------------ sürü (KV7): üç durak ürkütmeden izle
class Suru extends Adim3:
	var N: Array = []
	var i := 0
	var G: Array = []          # üç geyik
	var goz := 0.0
	var kacti := 0.0
	var gider := -1.0
	const YER := [Vector2(-24, 2), Vector2(6, -14), Vector2(30, 6)]
	func kur() -> void:
		N = yol_sec(I.yer_of(D.m), 4, 130.0, 190.0)
		while N.size() < 4: N.append((N[-1] if not N.is_empty() else I.yer_of(D.m)) + Vector2(90, -20))
		i = clampi(say_("durak"), 0, 2)
		for k in 3:
			var h = hayvan("kristal_geyik", N[i] + YER[k], 38.0, 47.0)
			h.bak(1.0 if k != 2 else -1.0)
			G.append(h)
	func tik(dt: float) -> void:
		super(dt)
		if gider >= 0.0:
			gider += dt
			for k in 3:
				G[k].yuru(N[3] + YER[k] + (N[3] - N[2]).normalized() * 120.0, 86.0, dt)
				G[k].n.modulate.a = clampf(2.6 - gider, 0.0, 1.0)
			if gider > 2.6:
				sozler()
				bitti = true
			return
		var d: float = N[i].distance_to(P())
		if kacti > 0.0:
			kacti -= dt
			for k in 3:
				var kac: Vector2 = N[i] + (N[i] - P()).normalized() * 120.0 + YER[k]
				if kacti > 1.5: G[k].yuru(kac, 170.0, dt)
				G[k].n.modulate.a = move_toward(G[k].n.modulate.a, 0.0 if kacti > 0.6 else 1.0, dt * 1.4)
			if kacti <= 0.0:
				for k in 3: G[k].p = N[i] + YER[k] + Vector2(40, -30)
			return
		var yolda := false
		for k in 3:
			var h = G[k]
			h.n.modulate.a = move_toward(h.n.modulate.a, 1.0, dt * 2.0)
			if h.p.distance_to(N[i] + YER[k]) > 2.0:
				yolda = true
				h.yuru(N[i] + YER[k], 92.0, dt)
			else: h.r.frame = 0 if fmod(t + k * 1.7, 4.0) < 2.8 else 1
		if d < 52.0 or (d < 150.0 and kosuyor()):
			kacti = 3.0; goz = 0.0
			oyun.yazi(N[i] + Vector2(0, -56), "Ürktüler!", Color("#ff9a7a"), 11)
			oyun.ses.dosya("canli/atk_kristal_geyik", 0.35, 1.3)
			return
		if yolda: return
		if d < 130.0 and duruyor():
			goz += dt
			if goz >= 3.0:
				goz = 0.0
				oyun.balon(str(D.benler[i]), 2.6)
				oyun.ses.cal("magic", 0.35, 1.2 + 0.2 * i)
				I.say["durak"] = i + 1
				if i >= 2: gider = 0.0
				else: i += 1
				oyun.gorev._kart()
		else: goz = maxf(0.0, goz - dt * 0.7)
	func hedef() -> Dictionary: return _daire(N[i] + Vector2(40, -20))
	func kart() -> String: return "%s · %d/3" % [D.yaz, mini(3, say_("durak"))]
	func istem() -> Array:
		var d: float = N[i].distance_to(P())
		if gider >= 0.0 or d > 190.0: return ["", false]
		if kacti > 0.0: return ["Ürktüler · bekle, dönerler", true, false]
		return ["Kıpırdama · basışlarına bak", false, false] if d < 130.0 else ["Usulca yaklaş, koşma", false, false]
	func ust_ciz(n: Node2D) -> void:
		if goz > 0.0: cubuk(n, goz / 3.0, Color("#9ae0d8"))

# ------------------------------------------------------------------ geçiş (KV8): engerek yuvasının içinden; zehir zırhtan akar
class Gecis extends Adim3:
	var L: Array = []          # engerekler [{h, t}]
	var Z: Array = []          # uçan zehir [{b, t}]
	var ilk := false
	var damla := 0.0
	var isabet := 0
	func bas() -> Vector2: return I.yer_of(D.n)
	func son() -> Vector2: return I.yer_of(D.son)
	func kur() -> void:
		var o := bas().lerp(son(), 0.5)
		for k in 4:
			var h = hayvan("isik_engeregi", o + [Vector2(-78, -24), Vector2(-26, 26), Vector2(28, -26), Vector2(80, 24)][k], 31.0, 30.0)
			L.append({h = h, t = 0.4 * k})
		for k in 5: bitki("Kristal", o + [Vector2(-104, -20), Vector2(-52, -30), Vector2(2, 34), Vector2(54, 33), Vector2(106, -22)][k], 0.8, k % 2 == 0)
	func hedef() -> Dictionary: return {nokta = son() if ilk else bas(), ad = str(D.yer)}
	func noktalar() -> Array: return [son()] if ilk else [bas()]
	func oran() -> float:
		var v := son() - bas()
		return clampf((P() - bas()).dot(v) / v.length_squared(), 0.0, 1.0)
	func kart() -> String: return "Yuvanın öbür ucuna yürü" if ilk else str(D.yaz)
	func tik(dt: float) -> void:
		super(dt)
		damla = maxf(0.0, damla - dt)
		for x in L: x.h.bak(P().x - x.h.p.x)
		for z in Z.duplicate():
			z.t += dt * 2.6
			if z.t >= 1.0:
				Z.erase(z)
				damla = 1.1
				isabet += 1
				oyun.ses.cal("splash", 0.3, 1.5)
				oyun.yazi(P() + Vector2(randf_range(-8, 8), -30), "tıss", Color("#d8a0ff"), 9)
				for i in 6: oyun.parca(P() + Vector2(randf_range(-6, 6), -14), Vector2(randf_range(-14, 14), 6.0 + randf() * 10.0), 0.6, Color("#b070f0"))
				if isabet == 1: oyun.balon(str(D.ben), 2.0)
		if not ilk:
			if bas().distance_to(P()) < 20.0:
				ilk = true
				I.sus()
				sozler("basla")
				oyun.gorev._kart()
			return
		var v := (son() - bas()).normalized()
		if absf((P() - bas()).dot(v.orthogonal())) > 74.0:
			ilk = false
			oyun.yazi(P() + Vector2(0, -30), "Kenarından değil, içinden", Color("#ffcf8a"), 10)
			oyun.gorev._kart()
			return
		for x in L:
			x.t -= dt
			var d: float = x.h.p.distance_to(P())
			if d > 86.0 or x.t > 0.0: continue
			x.t = 1.5 + randf() * 0.5
			x.h.r.frame = 3
			oyun.ses.dosya("canli/atk_isik_engeregi", 0.35, 1.0 + randf() * 0.2)
			Z.append({b = x.h.p + Vector2(0, -20), t = 0.0})
		if son().distance_to(P()) < 20.0:
			I.sus()
			sozler()
			bitti = true
	func ust_ciz(n: Node2D) -> void:
		for z in Z:
			var p: Vector2 = z.b.lerp(P() + Vector2(0, -14), z.t) + Vector2(0, -sin(z.t * PI) * 12.0)
			n.draw_circle(p, 3.6, Color("#4a1a70")); n.draw_circle(p, 2.6, Color("#b468ff")); n.draw_rect(Rect2(p.x - 1, p.y - 2, 1, 1), Color.WHITE)
		if damla > 0.0:      # zehir zırhtan süzülür
			for i in 4: n.draw_rect(Rect2(P().x - 6 + i * 3.6, P().y - 17.0 + (1.1 - damla) * 14.0 + (i % 2) * 2.0, 1.4, 3), Color(0.72, 0.42, 1.0, damla))
		if ilk: cubuk(n, oran(), Color("#c79aff"))

# ------------------------------------------------------------------ yelken (L4): rüzgâr dolar, gemi ilk kez kıpırdar
class Yelken extends Adim3:
	var g := 0.0
	func hedef() -> Dictionary: return {nokta = yer(), ad = str(D.yer)} if uzak() > 200.0 else {}
	func kart() -> String: return str(D.yaz)
	func tik(dt: float) -> void:
		super(dt)
		if uzak() > 220.0: return
		var o := g
		g += dt
		var k := clampf((g - 0.6) / 1.6, 0.0, 1.0)
		I.yel_dolu = k
		if o == 0.0 or fmod(g, 1.6) < dt: I.kisa("wind", 0.6, 0.9, 2.2)
		if randf() < dt * 12.0: oyun.parca(P() + Vector2(-190, randf_range(-80, 40)), Vector2(randf_range(130, 190), randf_range(-8, 8)), 1.4, Color(0.92, 0.96, 1.0, 0.6))
		if oyun.enkaz != null and not oyun.kuzen.gemi: oyun.enkaz.rotation = sin(g * 2.1) * 0.05 * k
		if o < 2.0 and g >= 2.0:
			oyun.ses.cal("creak", 0.8, 0.7)
			oyun.yazi(yer() + Vector2(0, -44), "gııırç", Color("#ffe6b0"), 11)
			for i in 10: oyun.parca(oyun.enkaz.position + Vector2(randf_range(-26, 26), 4), Vector2(randf_range(-20, 20), -12.0 - randf() * 12.0), 0.6, Color("#bfe6ff"))
			sozler()
		if g > 5.0: bitti = true
	func temizle() -> void:
		super()
		if oyun.enkaz != null: oyun.enkaz.rotation = 0.0
