## Gün, gece ve mor ışık (web tickClock, darkness, lightSources, zifiri karanlık; belge: Sistemler › Gün, gece ve mor ışık).
## Gündüz 06:00–20:00 = 8 dk, gece 20:00–06:00 = 2,5 dk. 19:00'dan kararır, 21:00–04:30 tam karanlık. Bir pencere ya da sahne açıkken
## dünya durur. Gece ışıksız (meşale, ateş, kamp, ocak, kazan yanında değilsen) kalınca sayaç: 3,5 sn "Kim var orada?!", 6,5 sn
## "Bir şey yaklaşıyor…", 8. sn mor ışık iner, bayılırsın (ilk gece 2,5 kat yavaş: 20 sn). İlk kez meşalesiz yakalanınca biri bir Kaba meşale atar.
extends Node

const GECE := Color(0.05, 0.05, 0.13)
const AY := Color(0.24, 0.29, 0.52)     # Hikâye modunda karanlık tehlike değildir: gece ay ışığıyla aydınlıktır
const ZIFIRI := 0.7

var oyun
var A: Dictionary          # ates.json
var dk := 360.0            # günün dakikası (web dayT)
var gun := 1
var karanlik_t := 0.0
var mesale_verildi := false
var isin := {}             # mor ışık: {t, p}
var saat_yazi: Label
var isiklar: Array = []    # [PointLight2D]
var ates_dugum: Node2D
var atesler: Array = []      # kişilerin ateşleri, her biri kendi yerinde
var uyari_gunu := 0

func kur(o) -> void:
	oyun = o
	A = o._json("res://data/ates.json")
	dk = float(A.gunBasi)
	saat_yazi = Label.new()
	oyun._golge(saat_yazi)
	oyun.can_cubugu.get_parent().add_child(saat_yazi)
	oyun.can_cubugu.get_parent().move_child(saat_yazi, 0)
	# ateşler: kişilerin ateşleri, Kemal'in kampı (web drawFireAt) ve gece ışıkları
	ates_dugum = Node2D.new()
	ates_dugum.draw.connect(_ates_ciz)
	ates_dugum.z_index = 1
	oyun.add_child(ates_dugum)
	# her ateş kendi yerinde sıralanır: önünde duran kahramanın üstüne binmez
	_ates_kur(Vector2(float(A.kamp.x) + 16.0, float(A.kamp.y) + 2.0))
	for f in A.ates:
		if float(f.x) > -9000.0: _ates_kur(Vector2(f.x, f.y))
	_isik(Vector2(float(A.kamp.x) + 16.0, float(A.kamp.y) + 2.0), float(A.isik.kamp))
	_isik(Vector2(A.ocak.x, float(A.ocak.y) - 6.0), float(A.isik.ocak))
	_isik(Vector2(A.kazan.x, A.kazan.y), float(A.isik.kazan))
	for f in A.ates:
		if float(f.x) < -9000.0: continue
		_isik(Vector2(f.x, float(f.y) - 3.0), float(A.isik.ates))
	_saat_yaz()

func _isik(p: Vector2, r: float) -> void:
	var l := PointLight2D.new()
	l.texture = oyun.mesale.isik.texture
	l.texture_scale = r / 128.0 * 1.3
	l.color = Color(1.0, 0.75, 0.45)
	l.energy = 0.72
	l.position = p
	l.enabled = false
	oyun.add_child(l)
	isiklar.append(l)

## web darkness(): 0 gündüz … 0,985 tam gece
func karanlik() -> float:
	var m := dk
	var D := 0.985
	if m >= 1140.0 and m < 1260.0: return (m - 1140.0) / 120.0 * D
	if m >= 1260.0 or m < 270.0: return D
	if m < 360.0: return (360.0 - m) / 90.0 * D
	return 0.0

## gece ışıklarının gücü: hava karardıkça artar (aydınlıkta üst üste binip patlamaz); ay ışıklı Hikâye gecesinde daha kısıktır
func isik_gucu() -> float:
	return smoothstep(0.05, 0.9, karanlik()) * (0.62 if oyun.sakin() else 1.0)

## altın saat: gün doğumu 05.30-08.00, gün batımı 17.30-20.10 (en kızıl 19.00)
func altin() -> float:
	return maxf(smoothstep(1050.0, 1135.0, dk) * (1.0 - smoothstep(1160.0, 1210.0, dk)), 0.7 * smoothstep(320.0, 370.0, dk) * (1.0 - smoothstep(390.0, 480.0, dk)))

## üst üste binen ışıkların toplam tavanı: ateşin yanındaki meşale kısılır (belge Godot › Grafik-10)
const ISIK_TAVAN := 0.85

## bir noktaya ateşlerden, kamp ateşlerinden ve direk fenerlerinden gelen ışığın toplamı (oyuncunun meşalesi hariç)
func isik_toplam(p: Vector2) -> float:
	var L: Array = isiklar.duplicate()
	if oyun.kamp != null:
		for c in oyun.kamp.camps: L.append(c.isik)
	if oyun.insa != null:
		for c in oyun.insa.LAMBA: L.append(oyun.insa.LAMBA[c].isik)
	var n := 0.0
	for l in L:
		if l == null or not l.enabled: continue
		var r: float = l.texture.get_width() * 0.5 * l.texture_scale
		n += l.energy * clampf(1.0 - l.position.distance_to(p) / maxf(r, 1.0), 0.0, 1.0)
	return n

func gece_mi() -> bool:
	return dk >= 1200.0 or dk < 360.0

func ilk_gece() -> bool:
	return gun == 1 and gece_mi()

func durdu() -> bool:
	return oyun.konusma.visible or oyun.istasyon.pencere.visible or oyun.pazar.pencere.visible or oyun.el_yapimi.acik_mi() or oyun.sahne.acik or oyun.menu_acik() or oyun.cine.acik or oyun.uyanis.acik

func _process(dt: float) -> void:
	if oyun.basta: return
	var dur := durdu()
	if not dur and not (oyun.sakin() and oyun.ogr.acik()):     # hikâye yolunda saati bölümler getirir
		var b := dk
		dk += ((840.0 / 480.0) if (dk >= 360.0 and dk < 1200.0) else (600.0 / (oyun.hava.gece_sn() if oyun.hava != null else float(A.geceSn)))) * dt
		if dk >= 1440.0: dk -= 1440.0
		if b < 360.0 and dk >= 360.0:
			gun += 1
			if oyun.duyuru != null: oyun.duyuru.gun(gun)
		if gun <= 3 and b < 1050.0 and dk >= 1050.0 and uyari_gunu != gun:
			uyari_gunu = gun
			var aksam := "Hava kararıyor: gece için bir meşale ya da ateş lazım."
			if oyun.env.adet("Kaba meşale") == 1 and oyun.env.adet("Meşale") == 0: aksam = "Hava kararıyor. Tek kaba meşale geceye yetmez, bir tane daha yap."
			oyun.env.mesaj(aksam, true)
	_saat_yaz()
	var k := karanlik()
	if not oyun.magara.icinde:
		oyun.taban_renk = Color.WHITE.lerp(AY if oyun.sakin() else GECE, k / 0.985) * Color.WHITE.lerp(Color(1.0, 0.74, 0.6), altin())
		if Hile.gece: oyun.taban_renk = oyun.taban_renk.lerp(Color.WHITE, 0.6)
		if oyun.ys != null and oyun.ys.ortu.modulate.a > 0.0: oyun.taban_renk = oyun.taban_renk.lerp(Color(0.86, 0.74, 1.0), oyun.ys.ortu.modulate.a * k)
		if oyun.bolge != null and oyun.bolge.karart > 0.0: oyun.taban_renk = oyun.taban_renk * Color.WHITE.lerp(Color(0.3, 0.22, 0.46), oyun.bolge.karart)      # ışık yutan sis
		oyun.renk_guncelle()
	for l in isiklar:
		l.enabled = k > 0.05 and not oyun.magara.icinde
		l.energy = 0.72 * isik_gucu()
	ates_dugum.queue_redraw()
	for n in atesler:
		n.visible = absf(n.position.x - oyun.oyuncu.position.x) < 600.0 and absf(n.position.y - oyun.oyuncu.position.y) < 400.0
		if n.visible: n.queue_redraw()
	if not dur and not oyun.ev.acik and not oyun.sakin(): _zifiri(dt, k)

func _saat_yaz() -> void:
	var m := int(dk)
	saat_yazi.text = "Gün %d · %02d:%02d" % [gun, m / 60, m % 60] + (oyun.hava.saat_ek() if oyun.hava != null else "")

## ışık var mı (web litAt + nearCamp + meşale)
func isikta(p: Vector2) -> bool:
	if Hile.gece: return true
	if oyun.yemek != null and oyun.yemek.var_mi("göz"): return true   # Gece gözü
	if oyun.ys != null and oyun.ys.aktif(): return true   # saldırıda bütün ada mor ışıkla aydınlık
	if oyun.gizli != null and oyun.gizli.yildizli() and not oyun.magara.icinde: return true   # 100. gecede yıldız ışığı
	if oyun.isler != null and oyun.isler.fener_isikta(p): return true      # vadi yolunun ve pruvanın fenerleri (NM2, L8)
	if oyun.isler != null and oyun.isler.korur(): return true   # iksirin açtığı göz (SA7), çakmağın kıvılcımı (KA8)
	if oyun.mesale.elde() != null: return true
	if oyun.isikci != null and oyun.isikci.lamba(): return true
	if oyun.insa.fener_isiginda(p): return true
	if oyun.balik.koruyor(p): return true
	if oyun.ciftlik.adada(p): return true
	if oyun.kamp != null and oyun.kamp.isikta(p): return true
	return kampta(p)

## ateşlerin güvenli yarıçapı (web campFor): saldırganlar orada doğmaz ve saldırmaz
func kampta(p: Vector2) -> bool:
	if oyun.kamp != null and oyun.kamp.guvende(p): return true
	if p.distance_to(Vector2(A.kamp.x, A.kamp.y)) < float(A.guvenli.kamp): return true
	if p.distance_to(Vector2(A.ocak.x, A.ocak.y)) < float(A.guvenli.ocak): return true
	if p.distance_to(Vector2(A.kazan.x, A.kazan.y)) < float(A.guvenli.kazan): return true
	for f in A.ates:
		if p.distance_to(Vector2(f.x, f.y)) < float(A.guvenli.ates): return true
	return false

func _zifiri(dt: float, k: float) -> void:
	var P = oyun.oyuncu
	if not isin.is_empty():
		isin.t += dt
		if isin.t >= 1.5 and not isin.get("bitti", false):
			isin.bitti = true
			oyun.bayil("gece")
		if isin.t > 2.2: isin = {}
		return
	var acik: bool = k >= ZIFIRI and not oyun.magara.icinde and not P.bayildi and not isikta(P.position - Vector2(0, 6))
	if not acik:
		if karanlik_t > 0.0:
			if oyun.mesale.elde() != null and karanlik_t > 1.0: oyun.balon("Işık… iyi ki varsın.", 3.0)
			karanlik_t = 0.0
		return
	if karanlik_t == 0.0 and not oyun.mesale.var_mi() and not mesale_verildi:
		mesale_verildi = true
		oyun.env.ekle("Kaba meşale")
		oyun.balon("Biri bana bir meşale attı!", 3.5)
		oyun.env.mesaj("Karanlıkta bir ateşin başından biri sana bir kaba meşale fırlattı. Bir dahaki gece kendin yap!")
		return
	if karanlik_t == 0.0:
		var var_: bool = oyun.mesale.var_mi()
		oyun.balon("Zifiri karanlık… meşalem!" if var_ else "Ne… ne oluyor? Hiçbir şey göremiyorum!", 3.4)
		if var_: oyun.env.mesaj("Karanlıktasın! Meşaleni hemen yak: \" tuşu. Işıksız kalırsan bir şey gelir…", true)
	var b := karanlik_t
	var yavas := 2.5 if gun == 1 else 1.0
	karanlik_t += dt / yavas
	if b < 3.5 and karanlik_t >= 3.5: oyun.balon("Kim var orada?!", 3.0)
	if b < 6.5 and karanlik_t >= 6.5: oyun.balon("Bir şey yaklaşıyor…", 2.0)
	if karanlik_t >= 8.0:
		karanlik_t = 0.0
		isin = {t = 0.0, p = P.position}
		P.hp = 0.0
		oyun.can_guncelle(0.0, P.hp_max)
		oyun.yazi(P.position + Vector2(0, -26), "-%d" % int(ceil(P.hp_max)), Color("#d07aff"), 14)

func _ates_kur(p: Vector2) -> void:
	var n := Node2D.new()
	n.position = p + Vector2(0, 2)
	var i := atesler.size()
	n.draw.connect(func(): _bir_ates_ciz(n, i))
	oyun.nesneler.add_child(n)
	atesler.append(n)

## sonradan yanan ateş (FI2: yamaç yolunun ocakları): kişilerinki gibi ışık verir, korur, üstünde yemek pişer
func ates_ekle(p: Vector2) -> void:
	for f in A.ates: if Vector2(f.x, f.y).distance_to(p) < 4.0: return
	A.ates.append({x = p.x, y = p.y})
	_ates_kur(p)
	_isik(p + Vector2(0, -3), float(A.isik.ates))
	if oyun.kamp != null: oyun.kamp.kisi_ates.append({p = p, cq = [], ct = 0.0, kisi = true})

func ates_sil(p: Vector2) -> void:
	for f in A.ates.duplicate(): if Vector2(f.x, f.y).distance_to(p) < 4.0: A.ates.erase(f)
	for n in atesler.duplicate():
		if n.position.distance_to(p + Vector2(0, 2)) < 4.0:
			atesler.erase(n)
			n.queue_free()
	for l in isiklar.duplicate():
		if l.position.distance_to(p + Vector2(0, -3)) < 4.0:
			isiklar.erase(l)
			l.queue_free()
	if oyun.kamp != null:
		for F in oyun.kamp.kisi_ates.duplicate(): if F.p.distance_to(p) < 4.0: oyun.kamp.kisi_ates.erase(F)

## bir kişinin ateşi mavi yanar (SA2: Safir'in ateşindeki turba gazı)
func ates_mavi(p: Vector2, v: bool) -> void:
	for n in atesler: if n.position.distance_to(p) < 8.0: n.set_meta("mavi", v)
	for l in isiklar: if l.position.distance_to(p) < 8.0: l.color = Color(0.45, 0.68, 1.0) if v else Color(1.0, 0.75, 0.45)

func _bir_ates_ciz(n: Node2D, i: int) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var px := func(x: float, y: float, w: float, h: float, c: Color): n.draw_rect(Rect2(x, y - 2.0, w, h), c)
	px.call(-6, 1, 12, 3, Color("#5a3d22")); px.call(-5, 0, 3, 2, Color("#7a5430")); px.call(2, 0, 3, 2, Color("#7a5430"))
	for j in 5: px.call(-7 + j * 3, 3, 2, 1, Color("#6a6a70"))
	var fl := roundf(sin(t * 12.0 + i))
	var R := ["#e8502a", "#f2a03a", "#ffe29b"]
	if n.has_meta("mavi") and n.get_meta("mavi"): R = ["#2a56e0", "#5aa2ff", "#e4f4ff"]
	px.call(-2, -5 + fl, 5, 5, Color(R[0])); px.call(-1, -7 + fl, 3, 4, Color(R[1])); px.call(0, -8, 1, 2, Color(R[2]))

func _ates_ciz() -> void:
	# mor ışık iniyor
	if not isin.is_empty():
		var k: float = clampf(isin.t / 0.4, 0.0, 1.0)
		var a: float = clampf(1.0 - (isin.t - 1.5) / 0.7, 0.0, 1.0) if isin.t > 1.5 else 1.0
		var q: Vector2 = isin.p
		ates_dugum.draw_rect(Rect2(q.x - 10, q.y - 400 * k, 20, 400 * k), Color(0.75, 0.45, 1.0, 0.35 * a))
		ates_dugum.draw_rect(Rect2(q.x - 4, q.y - 400 * k, 8, 400 * k), Color(0.95, 0.85, 1.0, 0.7 * a))
		ates_dugum.draw_circle(q, 18.0 * k, Color(0.8, 0.5, 1.0, 0.4 * a))
