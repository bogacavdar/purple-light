extends RefCounted
## Elle yapılan işlerin adım türleri (isler.gd yürütür, data/isler.json sıralar; belge ACT 1 › Elle yapılan işler, 29 Aralık 2026).
## Her tür kendi ipucunu (istem), F'sini (f), kart satırını (kart), hedefini (hedef) ve çizimini bilir; bitince "bitti" olur.

static func yeni(tur: String):
	match tur:
		"yap": return Yap.new()
		"bekle": return Bekle.new()
		"topla": return Topla.new()
		"ger": return Ger.new()
		"migfer": return Migfer.new()
		"dalga": return Dalga.new()
		"dik": return Dik.new()
		"tavuk": return Tavuk.new()
		"ara": return Ara.new()
		"dinle": return Dinle.new()
		"urkek": return Urkek.new()
		"kirpi": return Kirpi.new()
		"cicek": return Cicek.new()
		"tutsu": return Tutsu.new()
		"nobet": return Nobet.new()
		"uyku": return Uyku.new()
		"ari": return Ari.new()
		"mantar": return Mantar.new()
		"kapak": return Kapak.new()
		"kutuk": return Kutuk.new()
		"ritim": return Ritim.new()
		"sincap": return Sincap.new()
		"yuru": return Yuru.new()
		"kavur": return Kavur.new()
	push_error("isler: bilinmeyen adım " + tur)
	return Adim.new()

# ------------------------------------------------------------------ ortak
class Adim extends RefCounted:
	var I                      # isler.gd
	var oyun
	var D: Dictionary = {}
	var bitti := false
	var selam := false
	var t := 0.0
	var dugumler: Array = []

	func kur() -> void: pass
	func tik(dt: float) -> void:
		t += dt
		if not selam and vakit(): _selam()
	## adımın ilk sözü: kişi yakındaysa hemen, değilse yanına gelince
	func _selam() -> void:
		if not D.has("soz0"):
			selam = true
			return
		var n = oyun.gorev.kisi(I.veren())
		if n != null and n.position.distance_to(oyun.oyuncu.position) < 240.0:
			selam = true
			for s in D.soz0: I.soyle(I.veren(), str(s))
	func vakit() -> bool:
		if not D.has("saat"): return true
		var dk: float = oyun.zaman.dk
		var b := float(D.saat[0]) * 60.0
		var e := float(D.saat[1]) * 60.0
		return (dk >= b or dk < e) if b > e else (dk >= b and dk < e)
	func yer() -> Vector2: return I.yer_of(D.n) if D.has("n") else Vector2.INF
	func uzak() -> float: return yer().distance_to(oyun.oyuncu.position)
	func yakin() -> bool: return vakit() and uzak() < float(D.get("r", 20.0))
	func kart() -> String: return str(D.get("yaz", D.get("f", ""))) if vakit() else str(D.gunduz)
	func noktalar() -> Array: return []
	func hedef() -> Dictionary:
		if not vakit() or yer() == Vector2.INF: return {}
		return {nokta = yer(), ad = str(D.get("yer", I.tanim().get("yer", "")))}
	func istem() -> Array: return ["", false]
	func f() -> bool: return false
	func vurus(_d: Vector2) -> bool: return false
	func toplandi(_d) -> void: pass
	func alindi(n: String) -> void:      # yerden alınan eşya: "yerden" yazan adım onu sayar
		if str(D.get("yerden", "")) == n: say_ekle(n)
	func korur() -> bool: return false   # adım sürerken mor ışık dokunmaz (SA7, KA8)
	func oldu(_c) -> void: pass
	func yerde_ciz(_n: Node2D) -> void: pass
	func ust_ciz(_n: Node2D) -> void: pass
	func say_ekle(k: String, n := 1) -> void:
		I.say[k] = int(I.say.get(k, 0)) + n
		oyun.gorev._kart()
	func ses(ek := "ses") -> void:
		if not D.has(ek): return
		if str(D[ek][0]).contains("/"): oyun.ses.dosya(str(D[ek][0]), float(D[ek][1]), float(D[ek][2]))
		else: oyun.ses.cal(str(D[ek][0]), float(D[ek][1]), float(D[ek][2]))
	## sesinden aranan şeyin yazısı: uzaktayken sesin geldiği yanda, görününce onun üstünde belirir
	func ses_yazi(k: Vector2, gor: float, metin: String, renk: Color, boy: int) -> void:
		var P: Vector2 = oyun.oyuncu.position
		var y := k + Vector2(randf_range(-3, 5), -21)
		if k.distance_to(P) >= gor: y = P + Vector2(0, -16) + (k - P).normalized() * 36.0 + Vector2(randf_range(-5, 5), randf_range(-4, 4))
		oyun.yazi(y, metin, renk, boy)
	func sozler(ek := "soz") -> void:
		for s in D.get(ek, []): I.soyle(I.veren(), str(s))
	func resim(yol: String, p: Vector2, alt := 0.0) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = I.doku(yol)
		s.centered = false
		s.offset = Vector2(-floorf(s.texture.get_width() / 2.0), alt - s.texture.get_height())
		s.position = p
		oyun.nesneler.add_child(s)
		dugumler.append(s)
		return s
	func temizle() -> void:
		for n in dugumler:
			if is_instance_valid(n): n.queue_free()
		dugumler.clear()

## bir hayvan: 6 kareli sayfadan, gölgesiyle; "usulca" kuralını da o yürütür
class Hayvan extends RefCounted:
	var I
	var oyun
	var n: Node2D
	var r: Sprite2D
	var on: Node2D
	var p := Vector2.ZERO
	var dolu := 0.0           # başındaki "?" (0–1)
	var urktu := 0.0          # yatışmasına kalan süre
	var son := Vector2.INF
	var fw := 21.0
	var ust := 24.0
	var adim_t := 0.0
	var V := {}               # canlının ölçüsü (canli_resim.gd)
	var ek: Callable          # üstüne çizilecek (yara, top…)
	func kur(i, ad: String, pp: Vector2, w: float, oy: float) -> void:
		I = i; oyun = i.oyun; p = pp; fw = w; ust = oy
		n = Node2D.new()
		n.position = p
		n.draw.connect(func(): I._golge(n, fw * 0.32))
		r = Sprite2D.new()
		V = CanliResim.olcu(ad)
		fw = float(V.fw); ust = float(V.top)
		CanliResim.kur(r, V)
		n.add_child(r)
		on = Node2D.new()
		on.draw.connect(_on_ciz)
		n.add_child(on)
		oyun.nesneler.add_child(n)
	## true: tam bu an ürktü. 72 px'den yakında yürüdükçe dolar (40 px), durunca 0,8 sn'de boşalır; koşu, takla, vuruş hemen ürkütür
	func usulca(dt: float) -> bool:
		var P = oyun.oyuncu
		var d := p.distance_to(P.position)
		var yol := 0.0 if son == Vector2.INF else son.distance_to(P.position)
		son = P.position
		on.queue_redraw()
		if urktu > 0.0:
			urktu -= dt
			if urktu <= 0.0: dolu = 0.0
			return false
		if d < 72.0 and (P.hiz_kip == 2 or P.atilma > 0.0 or P.savrulus >= 0.0): dolu = 1.0
		elif d < 72.0 and P.yuruyor: dolu += minf(yol, 6.0) / 40.0
		else: dolu -= dt / 0.8
		dolu = clampf(dolu, 0.0, 1.0)
		if dolu < 1.0: return false
		urktu = 3.5
		return true
	func yuru(h: Vector2, hiz: float, dt: float) -> bool:      # true: vardı
		var v := h - p
		if v.length() <= hiz * dt:
			p = h; n.position = p; r.frame = 0; r.position.y = 0.0
			return true
		p += v.normalized() * hiz * dt
		adim_t += dt
		n.position = p
		bak(v.x)
		r.frame = CanliResim.yuru(V, adim_t, 1.6)
		r.position.y = -absf(sin(adim_t * 11.0)) * (2.0 if CanliResim.kat(V) < 2.0 else 0.5)
		return false
	func bak(x: float) -> void:
		CanliResim.yon(r, V, 1 if x >= 0.0 else -1)
	## eski düzenin karesi (0 duruş, 1–4 adım, 5 hamle); yeni çizimde karşılığı
	func kare(i: int) -> void:
		if CanliResim.kat(V) < 2.0: r.frame = i
		elif i <= 0: r.frame = CanliResim.dur(V, Time.get_ticks_msec() / 1000.0 + p.x)
		elif i >= 5: r.frame = CanliResim.hamle(V)
		else: r.frame = 4 + (i - 1) * 2
	func dur() -> void:
		r.frame = 0; r.position.y = 0.0
	func _on_ciz() -> void:
		if ek.is_valid(): ek.call(on)
		if dolu <= 0.02 and urktu <= 0.0: return
		var c := Vector2(0, -ust - 9.0)
		var fn: Font = Tema.dunya
		if urktu > 0.0:
			on.draw_string_outline(fn, c + Vector2(-3, 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color("#1a1408"))
			on.draw_string(fn, c + Vector2(-3, 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ff7a5a"))
			return
		on.draw_circle(c, 6.5, Color(0.08, 0.07, 0.05, 0.7))
		on.draw_arc(c, 6.5, -PI / 2.0, -PI / 2.0 + TAU * dolu, 24, Color("#ffd23a") if dolu < 0.65 else Color("#ff8a3a"), 2.0)
		on.draw_string(fn, c + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#fff6d8"))

# ------------------------------------------------------------------ yap: yanına git, F, kısa çubuk
class Yap extends Adim:
	func ustu() -> Vector2: return I.yer_of(D.h) if D.has("h") else yer() + Vector2(0, -8)
	func noktalar() -> Array: return [yer()] if vakit() else []
	func istem() -> Array: return [str(D.f), false] if yakin() else ["", false]
	func f() -> bool:
		if not yakin(): return false
		if float(D.get("sn", 0.0)) <= 0.0: _oldu()
		else: I.is_baslat(str(D.get("cubuk", D.f)), float(D.sn), _oldu, yer())
		return true
	func _oldu() -> void:
		if bitti: return
		var K: Dictionary = D.get("kul", {})
		if not I.harca(K):
			oyun.env.mesaj("Malzeme eksik", true)
			return
		var g := 0.0
		for n in K:
			I.ucur(n, ustu(), g)
			g += 0.1
		ses()
		if D.has("fx"): I.fx(str(D.fx), ustu())
		if D.has("tok"):
			oyun.env.tokluk = minf(100.0, oyun.env.tokluk + float(D.tok))
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -26), "+%d tokluk" % int(D.tok), Color("#f2b84b"), 8)
		for n in D.get("ver", {}):
			oyun.env.ekle(n, int(D.ver[n]))
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -26), "+%d %s" % [int(D.ver[n]), n], Color("#ffe6a0"), 8)
			say_ekle(n, int(D.ver[n]))
		if D.has("bosalt"):      # o yerdeki doğal öbek de boşalır (Y2: arının kovanı)
			for d in oyun.dugumler:
				if d.ad == str(D.bosalt) and d.canli and d.position.distance_to(yer()) < 24.0: d.oldur(600.0)
		if D.has("ben"): oyun.balon(str(D.ben), 1.8)
		sozler()
		bitti = true

# ------------------------------------------------------------------ bekle: kaynar, dökülür, yontulur
class Bekle extends Adim:
	var g := 0.0
	func tik(dt: float) -> void:
		super(dt)
		if D.has("r") and uzak() > float(D.r): return
		g += dt
		if D.has("fx") and randf() < dt * 10.0: I.fx(str(D.fx), I.yer_of(D.get("h", D.n)))
		if D.has("ses") and fmod(g, 0.55) < dt: ses()
		if g >= float(D.sn) and not (D.has("dinle") and I.konusuyor()):      # "dinle": kişinin anlattığı bitsin
			sozler()
			bitti = true

## malzemeler hazır olur olmaz geçer (DR1: cevizler tamam)
class Topla extends Adim:
	func tik(dt: float) -> void:
		super(dt)
		bitti = true

# ------------------------------------------------------------------ germe (M2): işaret yeşil bölmedeyken F
class Ger extends Adim:
	var acik := false
	var m := 0.0
	var gt := 0.0
	var ceza := 0.0
	func noktalar() -> Array: return [] if acik else [yer()]
	func tik(dt: float) -> void:
		super(dt)
		ceza = maxf(0.0, ceza - dt)
		if not acik: return
		if oyun.oyuncu.yuruyor or not yakin():
			acik = false
			return
		gt += dt
		m = 0.5 - 0.5 * cos(gt * float(D.get("hiz", 3.0)))
	func istem() -> Array:
		if not yakin(): return ["", false]
		return ["Ger · işaret yeşildeyken bas", false] if acik else [str(D.f), false]
	func f() -> bool:
		if not yakin(): return false
		if not acik:
			acik = true; gt = 0.0; m = 0.0
			oyun.oyuncu.bak(yer() + Vector2(0, -8) - oyun.oyuncu.position)
			return true
		if ceza > 0.0: return true
		if m >= float(D.yesil[0]) and m <= float(D.yesil[1]):
			if not I.harca(D.kul): return true
			ses()
			I.fx("altin", yer() + Vector2(0, -6))
			sozler()
			bitti = true
		else:
			ceza = 0.45
			oyun.ses.cal("hit", 0.3, 1.7)
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -30), "Kaydı!", Color("#ffb08a"), 9)
		return true
	func ust_ciz(n: Node2D) -> void:
		if not acik: return
		var o: Vector2 = (oyun.oyuncu.position + Vector2(-24, 9)).round()      # ayağının altında: adın ve balonun üstüne binmez
		n.draw_rect(Rect2(o - Vector2(1, 1), Vector2(50, 9)), Color("#1a1408"))
		n.draw_rect(Rect2(o, Vector2(48, 7)), Color("#6a4a34"))
		var x0 := roundf(48.0 * float(D.yesil[0])); var x1 := roundf(48.0 * float(D.yesil[1]))
		n.draw_rect(Rect2(o + Vector2(x0, 0), Vector2(x1 - x0, 7)), Color("#7ac85a"))
		n.draw_rect(Rect2(o + Vector2(x0, 0), Vector2(x1 - x0, 2)), Color("#b0f090"))
		var c := Color("#ff8a6a") if ceza > 0.0 else Color("#fff6d8")
		n.draw_rect(Rect2(o + Vector2(roundf(47.0 * m) - 1.0, -2), Vector2(3, 11)), Color("#1a1408"))
		n.draw_rect(Rect2(o + Vector2(roundf(47.0 * m), -1), Vector2(1, 9)), c)

# ------------------------------------------------------------------ miğferi dene (M4): kendi vuruş tuşunla üç kez, hasar yok
class Migfer extends Adim:
	var vurulan := 0
	var titre := 0.0
	var ara := 0.0
	func usta(): return oyun.gorev.kisi(I.veren())
	func noktalar() -> Array: return [usta().position + Vector2(0, 17)]
	func hedef() -> Dictionary: return {kisi = usta(), ad = str(D.yer)}
	func kart() -> String: return "%s · %d/3" % [D.yaz, vurulan]
	func istem() -> Array:
		if usta().position.distance_to(oyun.oyuncu.position) > 38.0 or vurulan >= 3: return ["", false]
		return ["%s · Miğfere vur" % Ayarlar.tus_adi("vur").split(",")[0], false, false]
	func tik(dt: float) -> void:
		super(dt)
		ara = maxf(0.0, ara - dt)
		titre = maxf(0.0, titre - dt * 2.5)
		if vurulan >= 3 and ara <= 0.0: bitti = true
	func vurus(_d: Vector2) -> bool:
		var P = oyun.oyuncu
		var u: Vector2 = usta().position
		if u.distance_to(P.position) > 38.0: return false
		if ara > 0.0 or vurulan >= 3: return true
		ara = 0.7
		var y: Vector2 = (u - P.position).normalized()
		P.bak(y)
		P._savur(P.silah_v(), y)
		oyun.get_tree().create_timer(0.09).timeout.connect(_degdi)
		return true
	func _degdi() -> void:
		if bitti or vurulan >= 3: return
		vurulan += 1
		titre = 1.0
		var b: Vector2 = usta().position + Vector2(0, -float(usta().boy) + 6.0)
		oyun.vurus.yildizlar.append({p = b, a = randf() * TAU, r = 12.0, t = 0.0, sure = 0.18, c = Color("#fff0c0")})
		oyun.ses.cal("clank", 0.9, 0.78 + 0.14 * vurulan)
		I.fx("kivilcim", b + Vector2(0, 4))
		I.sus()
		I.soyle(I.veren(), str(D.soz[vurulan - 1]), 1.3)
		if vurulan >= 3: ara = 1.3
		oyun.gorev._kart()

# ------------------------------------------------------------------ dalga (M7, DU2): kişi çalışırken canavarlar gelir
class Dalga extends Adim:
	var no := -1
	var sure := 0.0
	var olen := 0
	var L: Array = []
	var gec := {}              # canavar → sana ulaşamadan geçen süre
	func kisi(): return oyun.gorev.kisi(I.veren())
	func gerek() -> int:
		var s := 0
		for i in no + 1: s += int(D.say[i])
		return s
	func uzakta() -> bool: return kisi().position.distance_to(oyun.oyuncu.position) > 140.0
	func hedef() -> Dictionary:
		if no < 0 and not vakit(): return {}
		return {kisi = kisi(), ad = str(D.yer)}
	func kart() -> String:
		if no < 0: return str(D.gunduz) if D.has("gunduz") and not vakit() else str(D.yaz)
		if uzakta(): return str(D.don)
		return "%s · dalga\u00a0%d/%d" % [D.yaz, no + 1, D.say.size()]
	func tik(dt: float) -> void:
		if no < 0 and not vakit(): return
		super(dt)
		for i in range(L.size() - 1, -1, -1):
			if not is_instance_valid(L[i]) or L[i].olu >= 0.0: L.remove_at(i)
		var sk: bool = oyun.sakin()
		if not sk:
			for c in L: c.mad = true
		if uzakta(): return
		if no < 0: _dalga(0)
		sure += dt
		I.takilan(L, gec, dt)      # yerine yenisi hemen aşağıda gelir
		I.yaklas(L, kisi().position)
		while L.size() + olen < gerek():
			var c = I.canavar(str(D.k), kisi().position, 180.0, 250.0, str(D.get("dus", "")))
			if c == null: break
			L.append(c)
		var sonuncu: bool = no >= D.say.size() - 1
		if not sonuncu and (sure >= float(D.sn) or olen >= gerek()): _dalga(no + 1)
		elif sonuncu and (olen >= gerek() or (sk and sure >= float(D.sn) and not D.has("dus"))):      # hikâye modunda saldırmazlar; diş gerekiyorsa (DU2) yine sen avlarsın
			I.canavar_sil()
			sozler("son")
			bitti = true
	func _dalga(i: int) -> void:
		no = i
		sure = 0.0
		if i < D.get("soz", []).size(): I.soyle(I.veren(), str(D.soz[i]))
		ses()
		oyun.gorev._kart()
	func oldu(c) -> void:
		if not L.has(c): return
		olen += 1
		if D.has("dus"): say_ekle(str(D.dus))
	func temizle() -> void:
		super()
		I.canavar_sil()

# ------------------------------------------------------------------ korkuluk (EK4): tarlanın çevresinde istediğin yere
class Dik extends Adim:
	var n: Node2D
	var iyi := false
	func tarla() -> Vector2: return (oyun.ciftlik.tarh(5) + oyun.ciftlik.tarh(6)) / 2.0 + Vector2(0, 8)
	func kur() -> void:
		n = Node2D.new()
		n.visible = false
		n.draw.connect(func(): oyun.ciftlik._korkuluk_ciz(n))
		oyun.nesneler.add_child(n)
		dugumler.append(n)
	func hedef() -> Dictionary: return {nokta = tarla(), ad = str(D.yer)}
	func aday() -> Vector2:
		var b: Vector2 = oyun.oyuncu.bakis
		return (oyun.oyuncu.position + Vector2(b.x * 16.0, b.y * 12.0)).round()
	func tik(dt: float) -> void:
		super(dt)
		var p := aday()
		var y: bool = tarla().distance_to(oyun.oyuncu.position) < 150.0
		n.visible = y
		if not y: return
		iyi = tarla().distance_to(p) < 130.0 and not oyun.engel(p, 4.0) and oyun.tile_at(p) < 3
		for k in 16:
			if oyun.ciftlik.tarh_acik(k) and absf(p.x - oyun.ciftlik.tarh(k).x) < 9.0 and absf(p.y - oyun.ciftlik.tarh(k).y) < 8.0: iyi = false
		if I.job == null: n.position = p
		n.modulate = Color(1, 1, 1, 0.5) if iyi else Color(1, 0.45, 0.4, 0.4)
	func istem() -> Array:
		if not n.visible: return ["", false]
		return [str(D.f), false] if iyi else ["Buraya dikilmez · tarlanın kenarına geç", true, false]
	func f() -> bool:
		if not n.visible: return false
		if iyi: I.is_baslat(str(D.f), float(D.sn), _oldu, n.position)
		return true
	func _oldu() -> void:
		if bitti or not I.harca(D.kul): return
		I.yer["korkuluk"] = [n.position.x, n.position.y]
		ses()
		I.fx("toz", n.position)
		sozler()
		bitti = true

# ------------------------------------------------------------------ tavuklar (EK7): sepete dalar, dağılır, yakalanıp kümese konur
class Tavuk extends Adim:
	var L: Array = []          # [{h, st, t, y}]
	var el = null
	var giren := 0
	func sepet() -> Vector2: return I.yer_of(D.sepet)
	func kumes() -> Vector2: return I.yer_of(I.KUMES_YER)
	func kur() -> void:
		if oyun.ciftlik.kapali: return
		for h in oyun.ciftlik.tavuk:
			h.tut = true
			h.n.visible = true
			L.append({h = h, st = "sepet", t = 0.0, y = Vector2.ZERO})
	func noktalar() -> Array: return [kumes() + Vector2(0, 7)] if el != null else []
	func hedef() -> Dictionary:
		if el != null: return {nokta = kumes(), ad = "Kümes"}
		return {nokta = sepet(), ad = str(D.yer)}
	func kart() -> String: return "%s · %d/3" % ["Tavuğu kümese götür" if el != null else str(D.yaz), giren]
	func _git(x: Dictionary, v: Vector2) -> bool:
		var np: Vector2 = x.h.p + v
		x.h.a = 0.0 if v.x >= 0.0 else PI
		if not oyun.ciftlik.adada(np) or oyun.engel(np, 3.0): return false
		x.h.p = np
		return true
	func tik(dt: float) -> void:
		super(dt)
		var P: Vector2 = oyun.oyuncu.position
		for x in L:
			x.t += dt
			var p: Vector2 = x.h.p
			match str(x.st):
				"sepet":
					var v := sepet() - p
					if v.length() > 7.0 and float(x.t) < 5.0: _git(x, v.normalized() * 78.0 * dt)
					else:
						x.st = "ye"; x.t = 0.0
						I.fx("ot", sepet())
				"ye":
					x.h.p = sepet() + Vector2(-4.0 + 4.0 * L.find(x), 1.0 + absf(sin(t * 14.0 + L.find(x))) * -2.0)
					if float(x.t) > 1.1:
						x.st = "kac"; x.t = -0.5
						x.y = Vector2.from_angle(TAU * (L.find(x) / 3.0) + randf() * 0.9)
						if L.find(x) == 0:
							sozler()
							oyun.ses.cal("bad", 0.25, 2.2)
				"kac":
					if not _git(x, x.y * 80.0 * dt): x.y = x.y.rotated(1.7)
					if randf() < dt * 5.0: I.fx("toz", p)
					if float(x.t) > 0.75: x.st = "gez"; x.t = 0.0
				"gez":
					# soluklanır: 0,8 sn kıpırdamaz, sonra yaklaşırsan yine kaçar
					if float(x.t) > 0.8 and p.distance_to(P) < 50.0 and x.h != el:
						x.st = "kac"; x.t = 0.0
						x.y = (p - P).normalized().rotated(randf_range(-0.7, 0.7))
					elif float(x.t) > 0.8 and randf() < dt * 0.6:
						_git(x, Vector2.from_angle(randf() * TAU) * 3.0)
				"el":
					x.h.p = P + Vector2(oyun.oyuncu.bakis.x * 6.0, -7.0)
					x.h.n.z_index = 1
	func _yakin_tavuk():
		for x in L:
			if x.st == "gez" or x.st == "kac":
				if x.h.p.distance_to(oyun.oyuncu.position) < 16.0: return x
		return null
	func istem() -> Array:
		if el != null: return ["Kümese bırak", false] if kumes().distance_to(oyun.oyuncu.position) < 26.0 else ["", false]
		return ["Tavuğu yakala", false] if _yakin_tavuk() != null else ["", false]
	func f() -> bool:
		if el != null:
			if kumes().distance_to(oyun.oyuncu.position) >= 26.0: return false
			el.st = "kumes"
			el.h.n.z_index = 0; el.h.n.visible = false
			el.h.p = kumes() + Vector2(-9.0 + 9.0 * giren, 9)
			el = null
			giren += 1
			ses()
			I.fx("ot", kumes())
			oyun.gorev._kart()
			if giren >= 3:
				sozler("son")
				bitti = true
			return true
		var x = _yakin_tavuk()
		if x == null: return false
		el = x
		x.st = "el"
		oyun.ses.cal("pick", 0.7, 1.3)
		oyun.yazi(oyun.oyuncu.position + Vector2(0, -28), "Yakaladın!", Color("#ffe6a0"), 9)
		oyun.gorev._kart()
		return true
	func temizle() -> void:
		super()
		var H := []
		for x in L: H.append(x.h)
		L.clear()
		el = null
		if H.is_empty(): return
		var bit := func() -> void:
			for h in H:
				h.tut = false
				if is_instance_valid(h.n): h.n.visible = true; h.n.z_index = 0
		if bitti: oyun.get_tree().create_timer(14.0).timeout.connect(bit)      # kümeste biraz dinlenir, sonra yine gezerler
		else: bit.call()

# ------------------------------------------------------------------ ara (G2): sesinden bul
class Ara extends Adim:
	var L: Array = []
	var ses_t := 0.0
	func kur() -> void:
		var Y: Array = D.yerler.duplicate()
		Y.shuffle()
		var kalan := int(D.adet) - int(I.say.get(str(D.k), 0))
		for y in Y:
			if L.size() >= kalan: break
			var p := Vector2(float(y[0]), float(y[1]))
			var olur: bool = not oyun.engel(p, 5.0)
			for x in L: if x.p.distance_to(p) < 60.0: olur = false
			if not olur: continue
			var n := Node2D.new()
			n.position = p
			n.draw.connect(_parca_ciz.bind(n, L.size()))
			oyun.nesneler.add_child(n)
			dugumler.append(n)
			L.append({p = p, n = n})
	func _parca_ciz(n: Node2D, i: int) -> void:
		var s := sin(t * 5.0 + i) * 1.2
		I._r(n, -7, -3, 13, 5, Color(0.55, 0.47, 0.32, 0.4))
		n.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-4 + s, -7), Vector2(3 + s, -6), Vector2(7, -1), Vector2(2, 1)]), Color("#efe6cc"))
		I._r(n, -3, -3, 7, 1, "#3a6ab0")
	func _en():
		var en = null
		for x in L:
			if en == null or x.p.distance_to(oyun.oyuncu.position) < en.p.distance_to(oyun.oyuncu.position): en = x
		return en
	func tik(dt: float) -> void:
		super(dt)
		var en = _en()
		if en == null:
			bitti = true
			return
		var P: Vector2 = oyun.oyuncu.position
		for x in L:
			x.n.modulate.a = clampf((64.0 - x.p.distance_to(P)) / 24.0, 0.0, 1.0)
			x.n.queue_redraw()
		var d: float = en.p.distance_to(P)
		if d > float(D.ses_r): return
		ses_t -= dt
		if ses_t <= 0.0:
			var k := d / float(D.ses_r)
			ses_t = 0.45 + 1.9 * k
			I.kisa(str(D.ses[0]), 0.6 - 0.45 * k, float(D.ses[1]), float(D.ses[2]))
			ses_yazi(en.p, 56.0, str(D.isaret), Color(0.9, 0.95, 1.0, 1.0 - 0.6 * k), 7 + int(4.0 * (1.0 - k)))
	func noktalar() -> Array:
		var en = _en()
		return [en.p] if en != null and en.p.distance_to(oyun.oyuncu.position) < 44.0 else []
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, int(D.adet) - L.size(), int(D.adet)]
	func istem() -> Array:
		var en = _en()
		return [str(D.f), false] if en != null and en.p.distance_to(oyun.oyuncu.position) < 20.0 else ["", false]
	func f() -> bool:
		var en = _en()
		if en == null or en.p.distance_to(oyun.oyuncu.position) >= 20.0: return false
		L.erase(en)
		en.n.queue_free()
		var i := int(I.say.get(str(D.k), 0))
		say_ekle(str(D.k))
		oyun.ses.cal("found", 0.6)
		I.fx("toz", en.p)
		if i < D.get("soz", []).size(): I.soyle(I.veren(), str(D.soz[i]))
		return true

# ------------------------------------------------------------------ dinle (D7): çan uzaktan duyuluyor mu
class Dinle extends Adim:
	var sordu := false
	var calma := 1.5
	func noktalar() -> Array: return [yer()]
	func tik(dt: float) -> void:
		super(dt)
		calma -= dt
		if not sordu and uzak() < 34.0:
			sordu = true
			calma = 0.0
			I.sus()
			sozler("sor")
		if calma <= 0.0:
			calma = 5.0
			I.can_cal()
	func istem() -> Array: return ["“Duydum!” diye bağır", false] if sordu and uzak() < 40.0 else ["", false]
	func f() -> bool:
		if not sordu or uzak() >= 40.0: return false
		oyun.balon("Duydum!", 1.6)
		I.fx("altin", oyun.oyuncu.position)
		I.sus()
		sozler()
		bitti = true
		return true

# ------------------------------------------------------------------ ürkek tavşan (Z6)
class Urkek extends Adim:
	var h: Hayvan
	var kac := Vector2.INF
	func kur() -> void:
		var m := yer()
		var p: Vector2 = I.bos_yer(m, 70.0, 110.0, 6.0)
		if p == Vector2.INF: p = m + Vector2(80, 30)
		h = Hayvan.new()
		h.kur(I, "tavsan", p, 21.0, 24.0)
		h.ek = func(n: Node2D):
			I._r(n, -2 if h.r.flip_h else 0, -20, 3, 3, "#5a2a1a"); I._r(n, -1 if h.r.flip_h else 1, -19, 1, 1, "#ff7a3a")
		dugumler.append(h.n)
	func hedef() -> Dictionary: return {nokta = yer(), ad = str(D.yer)}
	func tik(dt: float) -> void:
		super(dt)
		if h.usulca(dt):
			I.is_dur()
			oyun.ses.cal("pick", 0.35, 1.8)
			var g: Vector2 = I.bos_yer(yer(), 70.0, 110.0, 6.0)
			var P: Vector2 = oyun.oyuncu.position
			for i in 12:
				if g != Vector2.INF and g.distance_to(P) > 60.0: break
				g = I.bos_yer(yer(), 70.0, 110.0, 6.0)
			kac = g
		if kac != Vector2.INF:
			if h.yuru(kac, 120.0, dt): kac = Vector2.INF
		elif h.dolu > 0.25: h.bak(oyun.oyuncu.position.x - h.p.x)
	func _d() -> float: return h.p.distance_to(oyun.oyuncu.position)
	func noktalar() -> Array: return [h.p] if h.urktu <= 0.0 else []
	func istem() -> Array:
		if h.urktu > 0.0: return ["Ürktü · biraz bekle", true, false] if _d() < 130.0 else ["", false]
		if _d() < 20.0: return [str(D.f), false]
		return ["Usulca · yürü, dur, yürü", false, false] if _d() < 90.0 else ["", false]
	func f() -> bool:
		if h.urktu > 0.0 or _d() >= 20.0: return false
		I.is_baslat(str(D.f), float(D.sn), _oldu, h.p)
		return true
	func _oldu() -> void:
		if bitti: return
		ses()
		I.fx("yesil", h.p)
		I.tavsan_gel(h.p)
		sozler()
		bitti = true

# ------------------------------------------------------------------ uyuyan kirpiler (DR2): horultusundan bul, usulca yaklaş
class Kirpi extends Adim:
	var L: Array = []         # [Hayvan]
	var z_t := 0.0
	var bat := 0.0
	func kur() -> void:
		var kalan := int(D.adet) - int(I.say.get(str(D.k), 0)) / int(D.kac)
		for i in kalan:
			var p := Vector2.INF
			for j in 30:
				var c: Vector2 = I.bos_yer(I.yer_of(D.m), 130.0, 420.0, 7.0, 1)
				var olur := c != Vector2.INF
				for x in L: if olur and x.p.distance_to(c) < 120.0: olur = false
				if olur:
					p = c
					break
			if p == Vector2.INF: continue
			var h := Hayvan.new()
			h.kur(I, "dikenli_kirpi", p, 25.0, 22.0)
			h.ek = _ek.bind(h)
			h.kare(1)
			h.r.draw.connect(_goz.bind(h.r))
			h.bak(1.0 if i % 2 == 0 else -1.0)
			dugumler.append(h.n)
			L.append(h)
	## uykuda: gözü kapalı
	func _goz(s: Sprite2D) -> void:
		var x := -4.0 if s.flip_h else 3.0
		s.draw_rect(Rect2(x, -9, 1, 1), Color("#ffffeb"))
		s.draw_rect(Rect2(x - 1.0, -8, 3, 1), Color("#5a4038"))
	func _ek(n: Node2D, h: Hayvan) -> void:
		if h.urktu > 0.0:
			# top olmuş: dikenler dışarı
			n.draw_circle(Vector2(0, -7), 8.0, Color("#4a2c22")); n.draw_circle(Vector2(0, -7), 6.0, Color("#6a4232"))
			for i in 14:
				var y := Vector2.from_angle(i / 14.0 * TAU)
				n.draw_line(Vector2(0, -7) + y * 6.0, Vector2(0, -7) + y * 11.0, Color("#e8d8b8"), 1.0)
	func _en():
		var en = null
		for x in L:
			if en == null or x.p.distance_to(oyun.oyuncu.position) < en.p.distance_to(oyun.oyuncu.position): en = x
		return en
	func tik(dt: float) -> void:
		super(dt)
		bat = maxf(0.0, bat - dt)
		var en = _en()
		if en == null:
			bitti = true
			return
		var P: Vector2 = oyun.oyuncu.position
		for x in L:
			var d: float = x.p.distance_to(P)
			x.n.modulate.a = clampf((120.0 - d) / 40.0, 0.0, 1.0)
			x.r.visible = x.urktu <= 0.0
			x.r.scale.y = (0.84 + 0.05 * sin(t * 2.6 + x.p.x)) * x.r.scale.x      # büzülmüş, soluk alıp veriyor
			if x.usulca(dt):
				I.is_dur()
				oyun.ses.dosya("canli/atk_dikenli_kirpi", 0.45, 1.1)
			if x.urktu > 0.0 and d < 13.0 and bat <= 0.0:
				bat = 1.0
				oyun.oyuncu.isirildi(4, x.p)
		var de: float = en.p.distance_to(P)
		if de > float(D.ses_r) or en.urktu > 0.0: return
		z_t -= dt
		if z_t <= 0.0:
			var k := de / float(D.ses_r)
			z_t = 0.7 + 1.7 * k
			I.kisa("hum", 0.6 - 0.45 * k, 0.5, 0.75)
			ses_yazi(en.p, 100.0, "z" if k > 0.5 else "Z", Color(0.85, 0.9, 1.0, 1.0 - 0.6 * k), 7 + int(5.0 * (1.0 - k)))
	func noktalar() -> Array: return []
	func hedef() -> Dictionary:
		if L.is_empty(): return {}
		return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func kart() -> String: return "%s · %d/%d" % [D.yaz, int(D.adet) - L.size(), int(D.adet)]
	func istem() -> Array:
		var en = _en()
		if en == null: return ["", false]
		var d: float = en.p.distance_to(oyun.oyuncu.position)
		if en.urktu > 0.0: return ["Top oldu, batar · biraz bekle", true, false] if d < 90.0 else ["", false]
		if d < 20.0: return [str(D.f), false]
		return ["Usulca · yürü, dur, yürü", false, false] if d < 90.0 else ["", false]
	func f() -> bool:
		var en = _en()
		if en == null or en.urktu > 0.0 or en.p.distance_to(oyun.oyuncu.position) >= 20.0: return false
		I.is_baslat(str(D.f), float(D.sn), _oldu.bind(en), en.p)
		return true
	func _oldu(h) -> void:
		if not L.has(h): return
		L.erase(h)
		oyun.env.ekle(str(D.k), int(D.kac))
		oyun.yazi(oyun.oyuncu.position + Vector2(0, -26), "+%d %s" % [int(D.kac), D.k], Color("#ffe6a0"), 8)
		say_ekle(str(D.k), int(D.kac))
		ses()
		h.n.queue_free()
		I.fx("ot", h.p)

# ------------------------------------------------------------------ gece sefası (Z4): ışığı görünce kapanır
class Cicek extends Adim:
	func _isik() -> bool:
		return oyun.mesale.elde() != null or (oyun.isikci != null and oyun.isikci.lamba())
	func tik(dt: float) -> void:
		super(dt)
		var P: Vector2 = oyun.oyuncu.position
		var isik := _isik()
		for n in oyun.balik.gece_dugum:
			if n.ad != str(D.k) or not n.canli: continue
			var k: float = float(n.get_meta("kap", 0.0))
			var yk: float = 1.0 if isik and n.position.distance_to(P) < 48.0 else maxf(0.0, k - dt)
			if yk != k:
				n.set_meta("kap", yk)
				if k <= 0.0 and yk > 0.0:
					oyun.ses.cal("damla", 0.3, 0.7)
				elif k > 0.0 and yk <= 0.0:
					oyun.ses.cal("magic", 0.3, 1.5)
					I.fx("yesil", n.position)
		if int(I.say.get(str(D.k), 0)) >= int(D.adet): bitti = true
	func toplandi(d) -> void:
		if str(d.ad) == str(D.k): say_ekle(str(D.k))
	func kart() -> String: return str(D.yaz) if oyun.balik.gece_acik() else str(D.gunduz)
	func hedef() -> Dictionary: return {item = str(D.k), bios = D.bios}
	func istem() -> Array:
		if not oyun.balik.gece_acik(): return ["", false]
		for n in oyun.balik.gece_dugum:
			if n.ad == str(D.k) and n.canli and float(n.get_meta("kap", 0.0)) > 0.0 and n.position.distance_to(oyun.oyuncu.position) < 48.0:
				if _isik():
					if oyun.mesale.elde() == null: return ["Çiçek kapandı · kafa lambanı çıkar", true, false]
					return ["Çiçek kapandı · ışığını söndür (%s)" % Ayarlar.tus_adi("mesale").split(",")[0], true, false]
				return ["Çiçek açılıyor…", false, false]
		return ["", false]
	func temizle() -> void:
		super()
		for n in oyun.balik.gece_dugum: if is_instance_valid(n) and n.has_meta("kap"): n.remove_meta("kap")

# ------------------------------------------------------------------ kovan (N6): önce duman, sonra bal
class Tutsu extends Adim:
	var uyuyan := {}          # kovan düğümü → kalan süre
	var bulut: Array = []     # kovanın dumanı: {n, s}
	var ari = null            # peşindeki arılar: {p, t, v}
	func _kovan():
		var en = null
		for d in oyun.dugumler:
			if d.ad != str(D.k) or not d.canli: continue
			var u: float = d.position.distance_to(oyun.oyuncu.position)
			if u < 30.0 and (en == null or u < en.position.distance_to(oyun.oyuncu.position)): en = d
		return en
	func tik(dt: float) -> void:
		super(dt)
		for d in uyuyan.keys():
			uyuyan[d] = float(uyuyan[d]) - dt
			if float(uyuyan[d]) <= 0.0 or not is_instance_valid(d): uyuyan.erase(d)
		for i in range(bulut.size() - 1, -1, -1):
			var b: Dictionary = bulut[i]
			b.s -= dt
			if float(b.s) <= 0.0:
				if is_instance_valid(b.n): b.n.queue_free()
				bulut.remove_at(i)
				continue
			b.n.modulate.a = clampf(float(b.s) / 2.0, 0.0, 1.0)
			b.n.queue_redraw()
		if ari != null:
			ari.t -= dt
			ari.v = maxf(0.0, float(ari.v) - dt)
			var P: Vector2 = oyun.oyuncu.position + Vector2(0, -8)
			ari.p += (P - ari.p).limit_length(92.0 * dt)
			if ari.p.distance_to(P) < 12.0 and float(ari.v) <= 0.0:
				ari.v = 1.0
				oyun.oyuncu.isirildi(2, ari.p)
			if float(ari.t) <= 0.0: ari = null
		if int(I.say.get(str(D.k), 0)) >= int(D.adet): bitti = true
	func toplandi(d) -> void:
		if str(d.ad) != str(D.k): return
		if not uyuyan.has(d) and not oyun.sakin():
			ari = {p = d.position + Vector2(0, -12), t = 5.0, v = 0.4}
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -30), "Arılar uyandı, kaç!", Color("#ffd23a"), 9)
			oyun.ses.cal("hum", 0.6, 1.9)
		uyuyan.erase(d)
		say_ekle(str(D.k))
	func hedef() -> Dictionary: return {item = str(D.k), bios = D.bios}
	func istem() -> Array:
		var k = _kovan()
		if k == null or uyuyan.has(k): return ["", false]
		if oyun.env.adet(str(D.ot)) > 0: return [str(D.f), false]
		return ["%s topla · arılar uyanık, Kuru ot yaksan uyurlardı" % D.k, true]
	func f() -> bool:
		var k = _kovan()
		if k == null or uyuyan.has(k) or oyun.env.adet(str(D.ot)) <= 0: return false
		I.is_baslat(str(D.f), float(D.sn), _yandi.bind(k), k.position)
		return true
	func _yandi(k) -> void:
		if not is_instance_valid(k) or oyun.env.adet(str(D.ot)) <= 0: return
		oyun.env.eksilt(str(D.ot), 1)
		uyuyan[k] = 20.0
		ses()
		I.fx("kivilcim", k.position + Vector2(0, 4))
		var n := Node2D.new()
		n.position = k.position + Vector2(0, 1)
		n.draw.connect(func(): I.duman_ciz(n, Vector2(0, -3), 9, 34.0, 0.7))
		oyun.nesneler.add_child(n)
		dugumler.append(n)
		bulut.append({n = n, s = 20.0})
	func ust_ciz(n: Node2D) -> void:
		if ari == null: return
		for i in 9:
			var q := t * (5.0 + i * 0.4) + i * 2.1
			var p: Vector2 = ari.p + Vector2(cos(q) * (5.0 + i), sin(q * 1.3) * (4.0 + i * 0.6))
			n.draw_rect(Rect2(p.round(), Vector2(2, 2)), Color("#ffd23a") if i % 2 else Color("#2a1a08"))

# ------------------------------------------------------------------ gece nöbeti (Z8): kazan kaynar, otların arasında biri dolaşır
class Nobet extends Adim:
	var g := 0.0
	var no := 0
	var h = null               # hışırtı: {p, t}
	const AN := [5.0, 13.0, 21.0]
	func kart() -> String:
		if not vakit(): return str(D.gunduz)
		return "%s · %d sn" % [D.yaz, int(ceilf(float(D.sn) - g))] if uzak() <= float(D.r) else str(D.don)
	func tik(dt: float) -> void:
		if not vakit() and g <= 0.0: return
		super(dt)
		var P: Vector2 = oyun.oyuncu.position
		if randf() < dt * 8.0: I.fx("buhar", yer() + Vector2(0, -18))
		if h != null:
			h.t -= dt
			if randf() < dt * 14.0: I.fx("ot", h.p + Vector2(randf_range(-6, 6), 0))
			if fmod(float(h.t), 0.45) < dt: I.kisa("wind", 0.45, 3.2, 0.3)
			h.p += Vector2.from_angle(t * 0.7) * 7.0 * dt
			if h.p.distance_to(P) < 40.0:
				h = null
				oyun.yazi(P + Vector2(0, -30), "…", Color("#d8e0f0"), 12)
			elif float(h.t) <= 0.0: h = null
		if uzak() > float(D.r): return
		g += dt
		if no < 3 and g >= AN[no]:
			var y: Vector2 = I.bos_yer(yer(), 78.0, 110.0, 4.0)
			for i in 10:
				if y != Vector2.INF and y.distance_to(P) > 60.0: break
				y = I.bos_yer(yer(), 78.0, 110.0, 4.0)
			if y != Vector2.INF: h = {p = y, t = 4.5}
			if no < D.soz.size(): I.soyle(I.veren(), str(D.soz[no]))
			no += 1
		if g >= float(D.sn): bitti = true

class Uyku extends Adim:
	var oldu_ := false
	func kart() -> String: return str(D.yaz)
	func tik(dt: float) -> void:
		super(dt)
		if oldu_: return
		oldu_ = true
		I.uyku(str(D.yazi), func(): bitti = true, I.yer_of(D.uyan) if D.has("uyan") else Vector2.INF, str(D.get("ileti", "")))

# ------------------------------------------------------------------ arı (Y2): çiçekten çiçeğe, sonra kovanına
class Ari extends Adim:
	var yol: Array = []        # üç çiçek ve kovan
	var i := -1                # -1: Yakut'un yanında
	var p := Vector2.ZERO
	var ucuyor := false
	func kur() -> void:
		var b: Vector2 = I.yer_of(D.n)
		p = b
		var A := []
		for d in oyun.dugumler:
			var u: float = d.position.distance_to(b)
			if d.ad == str(D.k) and u > 230.0 and u < 620.0: A.append(d.position)
		var kv: Vector2 = A.pick_random() if not A.is_empty() else I.bos_yer(b, 300.0, 420.0)
		I.yer["kovan"] = [kv.x, kv.y]
		var yan := (kv - b).normalized().orthogonal()
		for k in 3:
			var o := b.lerp(kv, (k + 1) / 4.0)
			var c := o
			for d in 24:
				c = o + yan * randf_range(36.0, 84.0) * (1.0 if (k + d / 8) % 2 == 0 else -1.0) + Vector2(randf_range(-14, 14), randf_range(-14, 14))
				if oyun.tile_at(c) <= 2 and not oyun.engel(c, 6.0): break
			yol.append(c)
			resim("res://art/yan/nes_flowers.png", c, 1.0)
		yol.append(kv)
	func noktalar() -> Array: return []
	func hedef() -> Dictionary: return {nokta = p, ad = str(D.yer)}
	func tik(dt: float) -> void:
		super(dt)
		var d: float = p.distance_to(oyun.oyuncu.position)
		if fmod(t, 0.7) < dt and d < 220.0: I.kisa("hum", 0.4 * (1.0 - d / 220.0), 2.3, 0.75)
		if not ucuyor:
			if i >= 3:
				if d < 60.0:
					if D.has("ben"): oyun.balon(str(D.ben), 1.8)
					bitti = true
			elif d < 90.0:
				i += 1
				ucuyor = true
			return
		if d > 260.0: return       # geride kaldın: bekler
		var v: Vector2 = yol[i] - p
		if v.length() < 3.0: ucuyor = false
		else: p += v.normalized() * minf(v.length(), 104.0 * dt)
	func ust_ciz(n: Node2D) -> void:
		var y := p + Vector2(sin(t * 7.0) * 4.0, -15.0 + sin(t * 11.0) * 2.5)
		if not ucuyor: y = p + Vector2(cos(t * 3.2) * 8.0, -10.0 + sin(t * 6.4) * 3.0)
		n.draw_circle(p, 2.0, Color(0, 0, 0, 0.2))
		n.draw_circle(y, 7.0, Color(1.0, 0.85, 0.3, 0.16 + 0.08 * sin(t * 6.0)))
		n.draw_rect(Rect2(y.round() + Vector2(-3, -1), Vector2(6, 4)), Color("#ffce2e"))
		n.draw_rect(Rect2(y.round() + Vector2(-1, -1), Vector2(1, 4)), Color("#2a1a08")); n.draw_rect(Rect2(y.round() + Vector2(1, -1), Vector2(1, 4)), Color("#2a1a08"))
		if int(t * 30.0) % 2 == 0: n.draw_rect(Rect2(y.round() + Vector2(-2, -4), Vector2(4, 3)), Color(1, 1, 1, 0.75))

# ------------------------------------------------------------------ turuncu süt (Y3): kır, bak
class Mantar extends Adim:
	var L: Array = []          # [{p, n, iyi}]
	func kur() -> void:
		var m: Vector2 = I.yer_of(D.m)
		var A := []
		for g in oyun.agaclar:
			if str(g.tur) == str(D.agac) and g.position.distance_to(m) < I.DAIRE - 30.0: A.append(g.position)
		A.shuffle()
		var iyi := int(D.iyi) - int(I.say.get("kırılan", 0))
		var kotu := int(D.adet) - int(D.iyi)
		var S := []
		for i in iyi: S.append(true)
		for i in kotu: S.append(false)
		S.shuffle()
		var k := 0
		for tur in 3:
			for g in A:
				if k >= S.size(): break
				var p: Vector2 = I.bos_yer(g, 12.0, 24.0, 4.0)
				if p == Vector2.INF: continue
				var s := resim("res://art/yan/nes_mush.png", p, 1.0)
				if not S[k]: s.modulate = Color(0.86, 0.80, 0.70)
				L.append({p = p, n = s, iyi = S[k]})
				k += 1
	func _en():
		for x in L: if x.p.distance_to(oyun.oyuncu.position) < 20.0: return x
		return null
	func tik(dt: float) -> void:
		super(dt)
		if int(I.say.get(str(D.k), 0)) >= int(D.gerek): bitti = true
	func toplandi(d) -> void:
		if str(d.ad) == str(D.k): say_ekle(str(D.k))
	func hedef() -> Dictionary: return {daire = I.yer_of(D.m), r = I.DAIRE, ad = str(D.yer)}
	func noktalar() -> Array: return []
	func istem() -> Array: return [str(D.f), false] if _en() != null else ["", false]
	func f() -> bool:
		var x = _en()
		if x == null: return false
		I.is_baslat(str(D.f), float(D.sn), _kir.bind(x), x.p)
		return true
	func _kir(x) -> void:
		if not L.has(x): return
		L.erase(x)
		x.n.queue_free()
		if x.iyi:
			oyun.env.ekle(str(D.k), 1)
			I.say["kırılan"] = int(I.say.get("kırılan", 0)) + 1
			say_ekle(str(D.k))
			ses()
			oyun.yazi(x.p + Vector2(0, -12), "Turuncu süt! +1 %s" % D.k, Color("#ffb05a"), 9)
			for i in 9: oyun.efekt.kirik(x.p + Vector2(0, -4), Vector2(randf_range(-20, 20), -12.0 - randf() * 22.0), 0.6, Color("#ff8a2a") if i % 2 else Color("#ffc070"), 1, x.p.y + 2.0)
		else:
			oyun.ses.cal("hit", 0.25, 1.6)
			oyun.yazi(x.p + Vector2(0, -12), "Süt yok · yalancı", Color("#c8c0b0"), 9)
			I.fx("toz", x.p)
		var kalan := 0
		for y in L: if y.iyi: kalan += 1
		if kalan == 0 and int(I.say.get(str(D.k), 0)) < int(D.gerek):      # olmaz ama takılmasın
			temizle(); L.clear(); I.say["kırılan"] = 0; kur()

# ------------------------------------------------------------------ taşan kazan (Y6): kapak inikken kulbu bağla
class Kapak extends Adim:
	var yuk := 0.0
	var ucta := false
	func noktalar() -> Array: return [yer()]
	func havada() -> bool: return fmod(t, 1.6) > 1.1
	func tik(dt: float) -> void:
		super(dt)
		var u := havada()
		yuk = sin(clampf((fmod(t, 1.6) - 1.1) / 0.5, 0.0, 1.0) * PI) if u else 0.0
		if u and not ucta:
			oyun.ses.cal("hit", 0.45, 0.7)
			for i in 5 - int(D.i): I.fx("kopuk", yer() + Vector2(0, -26))
		ucta = u
	func kart() -> String: return "%s · %d/4" % [D.yaz, int(D.i)]
	func istem() -> Array:
		if not yakin(): return ["", false]
		return ["Kapak havada · inmesini bekle", true, false] if havada() else [str(D.f), false]
	func f() -> bool:
		if not yakin(): return false
		if havada():
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -30), "Sıcak! İnince bağla", Color("#ff9a8a"), 9)
			oyun.ses.cal("splash", 0.3, 1.6)
			return true
		if not I.harca(D.kul): return true
		for n in D.kul: I.ucur(n, yer() + Vector2(0, -24))
		ses()
		sozler()
		bitti = true
		return true

# ------------------------------------------------------------------ kütük (DU6): savaş çekiciyle bir vuruş, sonra Durdu sapı dinler
class Kutuk extends Adim:
	var titre := 0.0
	var dinle := -1.0
	func noktalar() -> Array: return [yer()] if dinle < 0.0 else []
	func kart() -> String: return "%s · %d/3" % [D.yaz, int(D.i)]
	func tik(dt: float) -> void:
		super(dt)
		titre = maxf(0.0, titre - dt * 2.6)
		oyun.oyuncu.odunc = str(D.alet) if uzak() < 70.0 else ""
		if dinle > 0.0:
			dinle -= dt
			if dinle <= 0.0:
				I.sus()
				sozler()
				bitti = true
	func istem() -> Array: return [str(D.f), false] if yakin() and dinle < 0.0 else ["", false]
	func f() -> bool:
		if not yakin(): return false
		if dinle >= 0.0: return true
		dinle = 1.62
		var P = oyun.oyuncu
		var y: Vector2 = (yer() + Vector2(0, -12) - P.position).normalized()
		P.bak(y)
		P._savur({kind = "sword", mace = "gurz", reach = 24.0, cd = 0.7, n = str(D.alet)}, y)
		oyun.get_tree().create_timer(0.12).timeout.connect(_degdi)
		return true
	func _degdi() -> void:
		titre = 1.0
		var p := yer() + Vector2(0, -12)
		oyun.vurus.yildizlar.append({p = p + Vector2(0, -8), a = -PI / 2.0, r = 13.0, t = 0.0, sure = 0.18, c = Color("#fff0c0")})
		I.fx("odun", p)
		ses()
		I.sus()
		I.soyle(I.veren(), str(D.bak), 1.4)
	func temizle() -> void:
		super()
		oyun.oyuncu.odunc = ""

# ------------------------------------------------------------------ örste ritim (DU8): Durdu çevirir, "Vur!" deyince F
class Ritim extends Adim:
	var faz := "cevir"
	var ft := 0.0
	var vuruldu := 0
	func noktalar() -> Array: return [yer()]
	func kart() -> String: return "%s · %d/%d" % [D.yaz, vuruldu, int(D.adet)]
	func tik(dt: float) -> void:
		super(dt)
		oyun.oyuncu.odunc = str(D.alet) if uzak() < 60.0 else ""
		if not yakin():
			faz = "cevir"; ft = 0.0
			return
		ft += dt
		if faz == "cevir" and ft >= float(D.sn):
			faz = "vur"; ft = 0.0
			I.sus()
			I.soyle(I.veren(), str(D.vur) if vuruldu < int(D.adet) - 1 else str(D.sonvur), 3.0)
			oyun.ses.cal("pick", 0.5, 1.9)
		elif faz == "indi" and ft >= 0.35:
			faz = "cevir"; ft = 0.0
			if vuruldu >= int(D.adet):
				I.sus()
				sozler()
				bitti = true
	func istem() -> Array:
		if not yakin(): return ["", false]
		if faz == "vur": return ["Vur!", false]
		return ["Durdu parçayı çeviriyor…", false, false]
	func f() -> bool:
		if not yakin(): return false
		if faz == "indi": return true
		if faz == "cevir":
			ft = minf(ft, float(D.sn) - 0.5)
			I.sus()
			I.soyle(I.veren(), str(D.dur), 0.8)
			return true
		faz = "indi"; ft = 0.0
		vuruldu += 1
		I.sus()
		var P = oyun.oyuncu
		var y: Vector2 = (yer() + Vector2(0, -14) - P.position).normalized()
		P.bak(y)
		P._savur({kind = "sword", mace = "gurz", reach = 22.0, cd = 0.6, n = str(D.alet)}, y)
		var b := yer() + Vector2(0, -24)
		oyun.vurus.yildizlar.append({p = b, a = -PI / 2.0, r = 14.0, t = 0.0, sure = 0.18, c = Color("#ffd27a")})
		I.fx("kivilcim", b)
		oyun.ses.cal("clank", 0.9, 0.86 + 0.06 * vuruldu)
		oyun.gorev._kart()
		return true
	func temizle() -> void:
		super()
		oyun.oyuncu.odunc = ""

# ------------------------------------------------------------------ hırsız sincap (DR1): cevizi kapar, üç ağaç boyunca kaçar
class Sincap extends Adim:
	var h: Hayvan = null
	var faz := "bekle"
	var yol: Array = []
	var i := 0
	var ara := 0.0
	func calinan() -> int: return int(I.say.get("çalınan", 0))
	func _yol_bul() -> bool:
		# üç ağaç: ilki sana 70–190 px, her biri öncekinden 70–210 px uzakta
		yol.clear()
		var o: Vector2 = oyun.oyuncu.position
		if oyun.bio_at(o) != 1: return false
		for k in 3:
			var A := []
			for g in oyun.agaclar:
				if not is_instance_valid(g): continue
				var u: float = g.position.distance_to(o)
				if u < 70.0 or u > (190.0 if k == 0 else 210.0): continue
				var c: Vector2 = g.position + Vector2(0, 9)
				if oyun.tile_at(c) > 2 or oyun.engel(c, 4.0): continue
				var yk := false
				for y in yol: if y.distance_to(c) < 60.0: yk = true
				if not yk: A.append(c)
			if A.is_empty(): return false
			o = A.pick_random()
			yol.append(o)
		return true
	func hedef() -> Dictionary: return {nokta = h.p, ad = str(D.yer)} if h != null and faz != "gel" else {}
	func kart() -> String:
		if h == null or faz == "gel": return str(D.ormanda)
		return "%s · %d ceviz onda" % [D.yaz, calinan()] if calinan() > 0 else str(D.yerde)
	func tik(dt: float) -> void:
		super(dt)
		var P: Vector2 = oyun.oyuncu.position
		match faz:
			"bekle":
				ara -= dt
				if ara > 0.0: return
				ara = 0.6
				if not _yol_bul(): return
				h = Hayvan.new()
				i = 0
				if calinan() > 0:      # yüklenince: cevizler hâlâ onda
					h.kur(I, "sincap", yol[0], 32.0, 28.0)
					i = 3 - ceili(calinan() / 2.0)
					faz = "agac"
				else:
					h.kur(I, "sincap", P + (yol[0] - P).normalized() * -150.0, 32.0, 28.0)
					faz = "gel"
				dugumler.append(h.n)
			"gel":
				if h.yuru(P, 190.0, dt) or h.p.distance_to(P) < 11.0:
					var al := mini(int(D.kapar), oyun.env.adet(str(D.k)))
					oyun.env.eksilt(str(D.k), al)
					I.say["çalınan"] = al
					oyun.yazi(P + Vector2(0, -30), "Sincap %d cevizi kaptı!" % al, Color("#ffd27a"), 9)
					oyun.ses.cal("pick", 0.8, 1.7)
					sozler()
					oyun.balon(str(D.ben), 1.8)
					faz = "kac"
					oyun.gorev._kart()
			"kac":
				if h.yuru(yol[mini(i, 2)], 138.0, dt): faz = "agac"
			"agac":
				h.bak(P.x - h.p.x)
				h.r.position.y = -absf(sin(t * 6.0)) * 2.0
				if h.p.distance_to(P) >= 24.0: return
				var n := mini(2, calinan())
				if n > 0: oyun.toplama.dusur(str(D.k), h.p, n)
				I.say["çalınan"] = calinan() - n
				oyun.ses.cal("pick", 0.6, 1.4)
				I.fx("ot", h.p)
				oyun.gorev._kart()
				i += 1
				if calinan() > 0: faz = "kac"
				else:
					faz = "bit"
					ara = 0.0
			"bit":
				# ağaca tırmanır, kaybolur
				ara += dt
				h.r.position.y = -ara * 46.0
				h.n.modulate.a = 1.0 - ara
				if ara >= 1.0:
					I.say.erase("çalınan")
					sozler("son")
					bitti = true

# ------------------------------------------------------------------ deneme yürüyüşü (DR6): Duran seninle açıklığa gidip döner
class Yuru extends Adim:
	var faz := "git"
	var L: Array = []
	var cikti := false
	var bekleme := 0.0
	var soz_t := 0.0
	var gec := {}
	func kisi(): return oyun.gorev.kisi(I.veren())
	func ev() -> Vector2: return kisi().get_meta("ev") if kisi().has_meta("ev") else kisi().position
	func kur() -> void:
		var k = kisi()
		if k != null and not k.has_meta("ev"): k.set_meta("ev", k.position)
	func hedef() -> Dictionary: return {kisi = kisi(), ad = str(D.yer)}
	func kart() -> String:
		if not L.is_empty(): return "Yaban domuzlarını durdur"
		return str(D.yaz) if faz != "don" else str(D.don)
	func tik(dt: float) -> void:
		super(dt)
		var k = kisi()
		var P: Vector2 = oyun.oyuncu.position
		var acik: Vector2 = I.yer_of(D.m)
		for i in range(L.size() - 1, -1, -1):
			if not is_instance_valid(L[i]) or L[i].olu >= 0.0: L.remove_at(i)
		var sk: bool = oyun.sakin()
		if not L.is_empty():
			if not sk:
				for c in L: c.mad = true
			bekleme += dt
			I.yaklas(L, k.position)
			if I.takilan(L, gec, dt):
				var y = I.canavar(str(D.k), P, 90.0, 150.0)
				if y != null: L.append(y)
			if sk and bekleme > 8.0:
				I.canavar_sil()
				L.clear()
			return
		soz_t = maxf(0.0, soz_t - dt)
		if k.position.distance_to(P) > 160.0:
			if soz_t <= 0.0:
				soz_t = 9.0
				I.soyle(I.veren(), str(D.gel))
			return
		var h: Vector2 = acik if faz == "git" else ev()
		var v: Vector2 = h - k.position
		if faz == "bak":
			bekleme += dt
			if bekleme > 2.2: faz = "don"
			return
		if v.length() < 2.0:
			if faz == "git":
				faz = "bak"
				bekleme = 0.0
				sozler("orta")
			else:
				k.position = ev()
				sozler()
				bitti = true
			return
		k.position += v.normalized() * minf(v.length(), 60.0 * dt)
		k.spr.position.y = -absf(sin(t * 9.0)) * 2.0
		if faz == "git" and not cikti and k.position.distance_to(acik) < ev().distance_to(acik) * 0.52:
			cikti = true
			bekleme = 0.0
			I.soyle(I.veren(), str(D.domuz))
			ses()
			for i in int(D.kac):
				var c = I.canavar(str(D.k), k.position, 130.0, 190.0)
				if c != null: L.append(c)
	func temizle() -> void:
		super()
		I.canavar_sil()
		var k = kisi()
		if k != null and k.has_meta("ev"):
			if k.position.distance_to(k.get_meta("ev")) > 3.0: oyun.vurus.toz(k.position, 8.0)
			k.position = k.get_meta("ev")
			k.remove_meta("ev")

# ------------------------------------------------------------------ kavurma (NF2): kokusu çıkınca al
class Kavur extends Adim:
	var g := 0.0
	var yanik := 0.0          # yanınca tavadan çıkan kara duman
	func noktalar() -> Array: return [yer()]
	func kart() -> String: return str(D.yaz) if g < float(D.koku) else str(D.simdi)
	func tik(dt: float) -> void:
		super(dt)
		yanik = maxf(0.0, yanik - dt)
		if uzak() > 120.0: return
		var o := g
		g += dt
		var b: Vector2 = I.yer_of(D.h)
		if randf() < dt * (4.0 if g < float(D.koku) else 14.0): I.fx("buhar", b)
		if fmod(g, 0.5) < dt: oyun.ses.cal("damla", 0.14, 2.2)
		if o < float(D.koku) and g >= float(D.koku):
			oyun.yazi(b + Vector2(0, -10), "mis gibi kokuyor", Color("#ffd89a"), 9)
			sozler("kokusoz")
			oyun.ses.cal("magic", 0.3, 1.4)
			oyun.gorev._kart()
		if g >= float(D.koku) + float(D.sure):
			g = 0.0
			yanik = 2.6
			oyun.ses.cal("splash", 0.35, 0.6)
			sozler("yandi")
			oyun.gorev._kart()
	func istem() -> Array:
		if not yakin(): return ["", false]
		return [str(D.f), false] if g >= float(D.koku) else ["Kavruluyor · kokusunu bekle", false, false]
	func ust_ciz(n: Node2D) -> void:
		if yanik > 0.0: I.duman_ciz(n, I.yer_of(D.h), 9, 34.0, 0.8 * minf(yanik, 1.0), Color(0.13, 0.11, 0.11))
	func f() -> bool:
		if not yakin(): return false
		if g < float(D.koku):
			g = 0.0
			sozler("cig")
			return true
		ses()
		I.fx("altin", I.yer_of(D.h))
		sozler()
		bitti = true
		return true
