extends Node2D
## Elle yapılan işler (belge ACT 1 › Elle yapılan işler, 29 Aralık 2026, Boğaç; yol haritası PL-46): ana görevin ["is", kimlik] koşulu.
## Görev önce malzemesini toplatır, sonra iş oyuncunun eliyle, adım adım yapılır. Adımlar data/isler.json'da, türleri is_adim.gd'dedir.
## Burada: süren iş, harcanan malzeme, kişinin baloncuğu, yerdeki halka, haritadaki sarı daire, görevin eşyaları, kalıcı izler ve kayıt.

const ADIM := preload("res://scripts/is_adim.gd")
const ADIM2 := preload("res://scripts/is_adim2.gd")      # Bataklık ve Kayalık Dağ'ın adım türleri
const ADIM3 := preload("res://scripts/is_adim3.gd")      # Kül Diyarı ve Mor Kristal Vadisi'nin adım türleri
const YAKIN := 20.0          # iş noktasının yarıçapı
const HALKA := 200.0         # altın halka bu uzaklıktan görünür
const DAIRE := 464.0         # sarı daire: 29 karo
const CAN_YER := ["smith", -44, 4]
const EV_YER := ["usta", 64, 4]
const KUMES_YER := ["ciftlik", -12.0, -4.0]
const TAVSAN_YER := ["witch", 46, 14]
const ISARET_YER := ["toygar", 44, 48]      # T8: Doğan'ın işareti, kulübenin önündeki açıklıkta
const SAFIR_ATES := ["k_safir", -26, 12]
const GIYILEN := {"VE6": [5, 6, "Timsah pulu zırh"], "KH7": [1, 2, "Kürk yelek"], "KV8": [2, 3, "Kristal ipek zırh"], "TF6": [1, 2, "Çelik çizme"]}      # bu adımlarda giysi mankende değil, kahramanın üstünde
const OCAKLAR := [Vector2(9708, 4356), Vector2(9772, 4580), Vector2(9740, 4724)]      # FI2: yamaç yolundaki üç ocak

var oyun
var V: Dictionary = {}
var q := ""                  # süren görevin kimliği
var a := 0                   # sıradaki adım
var kul := {}                # işte kullanılan malzeme (istenen adıyla)
var geri := {}               # aynı malzemenin çantadan çıkan gerçek adları (görev bırakılınca döner)
var say := {}                # görev sürerken toplanan
var yer := {}                # iş sırasında belli olan yerler (kovan, korkuluk)
var adim = null
var bitis := 0.0             # son adımdan sonra kısa bir nefes: son söz okunur
var bitis_t := 0.0
var job = null               # süren kısa iş: {ad, sn, t, bit}
var t := 0.0
var baygin := false

var sozler: Array = []       # sıradaki sözler: [{g, t, sn}]
var soz = null
var kutu: PanelContainer
var kutu_yazi: Label
var yerde: Node2D            # halka ve gölgeler: eşyaların altında
var ust: Node2D              # çubuklar: her şeyin üstünde
var esyalar: Array = []      # görevin geçici eşyaları
var iz := {}                 # kalıcı izler: ad → düğüm
var iz_engel := {}
var iz_t := 0.0
var can_sal := 0.0           # çanın salınımı
var cam: Node2D              # taş evin gece yanan camları
var cam_isik: PointLight2D
var tav := {p = Vector2.INF, h = Vector2.ZERO, t = 1.0, z = 0.0}      # merhemli tavşan
var yel := 0.0               # Doğan'ın işaretindeki tüylere vuran rüzgâr (T8)
var yanan := [false, false, false]      # yamaç yolunun üç ocağı (FI2)
var mavi := false            # Safir'in ateşi mavi (SA2)

func kur(o) -> void:
	oyun = o
	V = o._json("res://data/isler.json")
	yerde = Node2D.new()
	yerde.draw.connect(_yerde_ciz)
	oyun.add_child(yerde)
	oyun.move_child(yerde, oyun.nesneler.get_index())
	ust = Node2D.new()
	ust.z_index = 45
	var um := CanvasItemMaterial.new(); um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	ust.material = um
	ust.draw.connect(func():
		if adim != null and calisir() and hazir(): adim.ust_ciz(ust))
	oyun.add_child(ust)
	kutu = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color("#fff6d6"); st.border_color = Color("#7a5a1a"); st.set_border_width_all(2)
	st.set_content_margin_all(6); st.set_corner_radius_all(3)
	kutu.add_theme_stylebox_override("panel", st)
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu_yazi = Label.new()
	kutu_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD
	kutu_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu_yazi.add_theme_color_override("font_color", Color("#2a1e14")); kutu_yazi.add_theme_font_size_override("font_size", 15)
	kutu_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(kutu_yazi)
	kutu.visible = false
	oyun.hud.add_child(kutu)
	oyun.hud.move_child(kutu, 0)
	if oyun.ada == 1: _izler.call_deferred()

# ------------------------------------------------------------------ süren iş
func tanim() -> Dictionary: return V.get(q, {})
func adimlar() -> Array: return tanim().get("adim", [])
func bitti_mi() -> bool: return q != "" and a >= adimlar().size()

## yalnızca Yıldızsız Ada'nın üstünde yürür; mağarada ve denizdeyken bekler
func calisir() -> bool:
	return q != "" and oyun.ada == 1 and not oyun.basta and not oyun.magara.icinde and not (oyun.poyraz != null and oyun.poyraz.denizde) and not oyun.ogr.acik()

func duraklar() -> bool:
	return oyun.zaman.durdu() or oyun.ev.acik

## sıradaki adım yapılabilir mi: "serbest" adımlar hemen, ötekiler bütün malzeme hazır olunca
func hazir() -> bool:
	if adim == null: return false
	if bool(adim.D.get("serbest", false)): return true
	var g = oyun.gorev.aktif
	if g == null or str(g.id) != q: return false
	for p in g.p:
		if p[0] == "b" and not oyun.gorev.yapildi(p): return false
	return true

func veren() -> String:
	return str(oyun.gorev.QI[q].g) if q != "" else ""

func tamam(id: String) -> bool:
	return q == id and bitti_mi() and bitis <= 0.0

## görevin biten adım sayısı (tekne, korkuluk ve ocak buna göre çizilir); görev bittiyse hepsi
func asama(id: String) -> int:
	if oyun.gorev.bitti(id): return 99
	return a if q == id else 0

## akış denetimi (oyun.gd _akis_test): iş yapılmış sayılır
func hizli() -> void:
	_adim_sil()
	a = adimlar().size()
	bitis = 0.0

## "b" satırı: kullanılan malzeme de sayılır; işin kendisinin çıkardığı eşyada yalnızca görev sürerken toplanan
func sayilan(n: String, s: int) -> int:
	var g = oyun.gorev.aktif
	if q == "" or g == null or str(g.id) != q: return s
	if not bitti_mi() and tanim().get("iste", []).has(n): return mini(int(say.get(n, 0)), s + int(kul.get(n, 0)))
	return s + int(kul.get(n, 0))

func kullanilan(id: String, n: String) -> int:
	return int(kul.get(n, 0)) if q == id else 0

func basla(id: String) -> void:
	_sifirla()
	if not V.has(id): return
	q = id
	_adim_kur()
	_esya_kur()
	_iz_yenile()

func _sifirla() -> void:
	_adim_sil()
	_esya_sil()
	sus()
	for k in oyun.kisiler: if k.has_meta("ev") and not donen.has(k): donen.append(k)      # evinden uzakta kalan yürüyerek döner
	q = ""; a = 0; kul = {}; geri = {}; say = {}; bitis = 0.0

## görev bırakıldı: kullanılan malzeme çantaya döner, adımlar silinir
func vazgec() -> void:
	for n in geri: oyun.env.ekle(n, int(geri[n]))
	if int(say.get("çalınan", 0)) > 0: oyun.env.ekle("Ceviz", int(say["çalınan"]))
	_sifirla()
	_iz_yenile()

func bitir() -> void:
	for n in esyalar.duplicate():      # "kalır" eşyalar (köprü başındaki bıçaklar, dağdaki çay demetleri) son hâliyle bir süre durur
		if n.has_meta("kalir"):
			esyalar.erase(n)
			kalan.append(n)
	_sifirla()
	_iz_yenile()

func _adim_kur() -> void:
	var L := adimlar()
	adim = null
	if q == "" or a >= L.size(): return
	adim = ADIM3.yeni(str(L[a].t))
	if adim == null: adim = ADIM2.yeni(str(L[a].t))
	if adim == null: adim = ADIM.yeni(str(L[a].t))
	adim.I = self; adim.oyun = oyun; adim.D = L[a]
	adim.kur()

func _adim_sil() -> void:
	is_dur()
	if adim != null: adim.temizle()
	adim = null

func _sonraki() -> void:
	_adim_sil()
	a += 1
	if bitti_mi():
		bitis = 1.2
		bitis_t = 0.0
		for s in sozler: bitis += float(s.sn)
		if soz != null: bitis += float(soz.sn)
	else: _adim_kur()
	_iz_yenile()
	oyun.gorev._kart()

func _process(dt: float) -> void:
	t += dt
	if oyun == null or oyun.basta or oyun.oyuncu == null: return
	# görev başka bir yoldan değiştiyse (yükleme, yeni oyun) iş de ona uyar
	var g = oyun.gorev.aktif
	var id := str(g.id) if g != null else ""
	if id != q and (q != "" or V.has(id)): basla(id)
	_soz_tik(dt)
	yerde.queue_redraw(); ust.queue_redraw()
	if oyun.ada != 1: return
	_iz_tik(dt)
	if not donen.is_empty(): _don_tik(dt)
	if q == "": return
	# bayılınca yalnızca o adım baştan başlar
	if oyun.oyuncu.bayildi:
		if not baygin:
			baygin = true
			_adim_sil()
			sus()
		return
	if baygin:
		baygin = false
		_adim_kur()
	if not calisir() or duraklar(): return
	if bitis > 0.0:
		bitis -= dt
		bitis_t += dt
	_is_tik(dt)
	if tanim().has("kirilir"): _kir_tik(dt)
	if adim != null and hazir():
		adim.tik(dt)
		if adim != null and adim.bitti: _sonraki()

# ------------------------------------------------------------------ kart, ok, ipucu, F
func kart(id: String) -> String:
	var d: Dictionary = V.get(id, {})
	if d.is_empty(): return ""
	if q == id:
		if bitti_mi(): return str(d.bitti)
		if hazir(): return adim.kart()
	return "Sonra: " + str(d.sonra)

func hedef() -> Dictionary:
	var g = oyun.gorev.aktif
	if q == "" or g == null or str(g.id) != q or not hazir(): return {}
	return adim.hedef()

func istem() -> Array:
	if oyun.ada != 1 or oyun.magara.icinde or job != null: return ["", false]
	if calisir() and hazir():
		var r: Array = adim.istem()
		if r[0] != "": return r
	if _can_yakin(): return ["Çanı çal", false]
	return ["", false]

func etkiles() -> bool:
	if oyun.ada != 1 or oyun.magara.icinde: return false
	if job != null: return true
	if bitis > 0.0 and q != "":      # son söz sürerken F: 1,2 sn sonra beklemeden kişiyle konuşulur
		if bitis_t < 1.2: return true
		bitis = 0.0
	if calisir() and not duraklar() and hazir() and adim.f(): return true
	if _can_yakin():
		can_cal()
		return true
	return false

## vuruş tuşu (yalnızca vurmak gereken adımda, M4)
func vurus(d: Vector2) -> bool:
	return adim != null and calisir() and not duraklar() and hazir() and adim.vurus(d)

func toplandi(d) -> void:
	if adim != null and calisir() and hazir(): adim.toplandi(d)

## yerden bir eşya alındı (toplama.gd)
func alindi(n: String) -> void:
	if adim != null and calisir() and hazir(): adim.alindi(n)

## bu adım oyuncuyu mor ışıktan korur mu (zaman.gd)
func korur() -> bool:
	return adim != null and calisir() and hazir() and adim.korur()

## görev canavarı öldü: almanağa, av sayacına ve Reislere sayılmaz
func oldu(c) -> bool:
	if c == null or not c.has_meta("isg"): return false
	if adim != null: adim.oldu(c)
	return true

# ------------------------------------------------------------------ kısa iş: çubuk dolar, yürürsen boşalır
func is_baslat(ad: String, sn: float, bit: Callable, p := Vector2.INF) -> void:
	oyun.toplama._dur()
	job = {ad = ad, sn = maxf(0.05, sn), t = 0.0, bit = bit}
	if p != Vector2.INF: oyun.oyuncu.bak(p - oyun.oyuncu.position)

func is_dur() -> void:
	if job == null: return
	job = null
	oyun.env.ilerleme_goster("", -1.0)

func _is_tik(dt: float) -> void:
	if job == null: return
	var o = oyun.oyuncu
	if o.yuruyor or o.atilma > 0.0:
		is_dur()
		return
	job.t += dt
	oyun.env.ilerleme_goster(str(job.ad), minf(1.0, float(job.t) / float(job.sn)))
	if float(job.t) >= float(job.sn):
		var b: Callable = job.bit
		is_dur()
		b.call()

## malzemeyi işte kullan; eksikse hiçbir şey olmaz
func harca(K: Dictionary) -> bool:
	for n in K:
		if oyun.gorev.sahip(n) < int(K[n]): return false
	for n in K:
		var kalan := int(K[n])
		for m in oyun.gorev.grup(n):
			var al := mini(kalan, oyun.env.adet(m))
			if al > 0:
				oyun.env.eksilt(m, al)
				geri[m] = int(geri.get(m, 0)) + al
			kalan -= al
			if kalan <= 0: break
		kul[n] = int(kul.get(n, 0)) + int(K[n])
	return true

## kırılgan yük (N7): 1 sn'den uzun koşu ya da darbe bir yumurta kırar; iki kırılma arası en az 2,5 sn
var kir_kos := 0.0
var kir_ara := 0.0
func _kir_tik(dt: float) -> void:
	kir_ara = maxf(0.0, kir_ara - dt)
	if oyun.oyuncu.hiz_kip == 2: kir_kos += dt
	else: kir_kos = 0.0
	if kir_kos > 1.0: _kir()

func _kir() -> void:
	if kir_ara > 0.0 or bitti_mi(): return
	for n in tanim().get("kirilir", []):
		if oyun.env.adet(n) > 0:
			oyun.env.eksilt(n, 1)
			kir_ara = 2.5; kir_kos = 0.0
			var P: Vector2 = oyun.oyuncu.position
			oyun.yazi(P + Vector2(0, -28), "Çıt! Bir yumurta kırıldı", Color("#ffd27a"), 9)
			oyun.ses.cal("hit", 0.35, 1.9)
			for i in 9: oyun.efekt.kirik(P + Vector2(0, -8), Vector2(randf_range(-26, 26), -10.0 - randf() * 26.0), 0.55, Color("#fff4dc") if i % 3 else Color("#f2b430"), 1, P.y + 2.0)
			return

func darbe() -> void:
	if q != "" and calisir() and tanim().has("kirilir"): _kir()

# ------------------------------------------------------------------ yerler
## ["kişi", dx, dy] · ["ciftlik", dx, dy] (karo) · [x, y] · "ad" (yer sözlüğünden)
func yer_of(n) -> Vector2:
	if n is Vector2: return n
	if n is String:
		return Vector2(float(yer[n][0]), float(yer[n][1])) if yer.has(n) else Vector2.INF
	if n is Array and n.size() >= 2:
		if n[0] is String:
			if n[0] == "ciftlik": return oyun.ciftlik.P(float(n[1]), float(n[2]))
			var k = oyun.gorev.kisi(str(n[0]))
			if k == null: return Vector2.INF
			var e: Vector2 = k.get_meta("ev") if k.has_meta("ev") else k.position
			return e + Vector2(float(n[1]), float(n[2]))
		return Vector2(float(n[0]), float(n[1]))
	return Vector2.INF

func korkuluk_yeri(v: Vector2) -> Vector2:
	return yer_of("korkuluk") if yer.has("korkuluk") else v

## boş, kuru bir yer: merkezden r0–r1 uzakta; biyom verilirse o biyomda
func bos_yer(m: Vector2, r0: float, r1: float, yari := 6.0, biyom := -1) -> Vector2:
	for i in 80:
		var p := m + Vector2.from_angle(randf() * TAU) * randf_range(r0, r1)
		if oyun.tile_at(p) > 2 or oyun.engel(p, yari): continue
		if biyom >= 0 and oyun.bio_at(p) != biyom: continue
		var dolu := false
		for k in oyun.kisiler:
			if k.position.distance_to(p) < 26.0: dolu = true
		if not dolu: return p
	return Vector2.INF

# ------------------------------------------------------------------ kişinin baloncuğu (pencere açmaz, oyun durmaz)
func soyle(g: String, metin: String, sn := 0.0) -> void:
	if metin == "": return
	# hızlı çalışırsan önceki adımın sırada kalan sözü düşer; "hepsi" yazan görevde (E6) hiçbiri atlanmaz
	if not tanim().has("hepsi"): sozler = sozler.filter(func(s): return int(s.a) == a)
	sozler.append({g = g, a = a, yas = 0.0, t = metin, sn = sn if sn > 0.0 else clampf(0.9 + metin.length() * 0.045, 1.8, 5.2)})

func sus() -> void:
	sozler.clear()
	soz = null
	if kutu != null: kutu.visible = false

func konusuyor() -> bool:
	return soz != null or not sozler.is_empty()

func _soz_yaz(metin: String) -> void:
	if kutu_yazi.text != metin or not kutu.visible:
		kutu_yazi.text = metin
		var f: Font = kutu_yazi.get_theme_font("font")
		var w := minf(300.0, f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0)
		kutu_yazi.custom_minimum_size.x = w
		kutu_yazi.size = Vector2(w, 0)      # satır sayısı bu genişliğe göre hesaplansın
	kutu.reset_size()

func _soz_tik(dt: float) -> void:
	if soz == null and not sozler.is_empty(): soz = sozler.pop_front()
	if soz == null:
		kutu.visible = false
		return
	var n = oyun.gorev.kisi(str(soz.g))
	if n == null or oyun.ada != 1 or oyun.magara.icinde:
		soz = null
		return
	if oyun.pencere_acik() or oyun.sahne.acik or oyun.konusma.visible:
		kutu.visible = false
		return
	soz.sn -= dt
	soz.yas += dt
	# sonraki adımın sözü sırada: bu söz en az 1,8 sn durduysa yerini ona bırakır
	var gec: bool = not sozler.is_empty() and int(sozler[0].a) != int(soz.a) and float(soz.yas) >= 1.8 and not tanim().has("hepsi")
	if float(soz.sn) <= 0.0 or gec:
		soz = null
		kutu.visible = not sozler.is_empty()
		return
	var tf: Transform2D = oyun.get_viewport().get_canvas_transform()
	var vs := get_viewport_rect().size
	var s: Vector2 = tf * (n.position + Vector2(0, -float(n.boy) - 14.0))
	var dis := s.x < 0.0 or s.x > vs.x or s.y < 0.0 or s.y > vs.y
	_soz_yaz(("%s: %s" % [str(n.K.ad).split(" ")[-1], soz.t]) if dis else str(soz.t))
	kutu.visible = true
	kutu.modulate.a = clampf((float(soz.yas) - 0.02) / 0.12, 0.0, 1.0)      # ilk karede boyu henüz ölçülmemiş olur
	var b := kutu.size
	kutu.position = _kutu_yer(Vector2(clampf(s.x - b.x / 2.0, 8.0, vs.x - b.x - 8.0), clampf(s.y - b.y, 40.0, vs.y - b.y - 110.0)), b, vs)

## balon görev kartının, küçük haritanın ve sol üstteki çubukların altında kalmaz: yana kayar
func _kutu_yer(p: Vector2, b: Vector2, vs: Vector2) -> Vector2:
	var L: Array = []
	var K: Control = oyun.gorev.kart
	if K != null and K.is_visible_in_tree():
		var r := K.get_global_rect()
		L.append(Rect2(r.position, Vector2(vs.x - r.position.x, r.size.y)))
	if oyun.kh_resim != null and oyun.kh_resim.is_visible_in_tree():
		var h: Rect2 = oyun.kh_resim.get_parent().get_global_rect()
		var ad: Button = oyun.almanak.dugme if oyun.almanak != null else null
		if ad != null and ad.is_visible_in_tree() and ad.get_global_rect().position.x > vs.x * 0.5: h = h.merge(ad.get_global_rect())
		L.append(Rect2(h.position, vs - h.position))
	if oyun.can_cubugu.is_visible_in_tree():
		var sag: float = oyun.can_cubugu.get_global_rect().end.x
		var pd: Button = oyun.env.puan_dugme
		if pd != null and pd.is_visible_in_tree(): sag = maxf(sag, pd.get_global_rect().end.x)
		L.append(Rect2(Vector2.ZERO, Vector2(sag, oyun.can_cubugu.get_parent().get_global_rect().end.y)))
	for e: Rect2 in L:
		if e.grow(6.0).intersects(Rect2(p, b)): p.x = e.position.x - b.x - 8.0 if e.get_center().x > vs.x * 0.5 else e.end.x + 8.0
	p.x = clampf(p.x, 8.0, maxf(8.0, vs.x - b.x - 8.0))
	return p

# ------------------------------------------------------------------ çizim: halka, sarı daire, küçük efektler
func _yerde_ciz() -> void:
	if adim == null or not calisir() or not hazir(): return
	adim.yerde_ciz(yerde)
	if job != null: return
	var P: Vector2 = oyun.oyuncu.position
	for p in adim.noktalar():
		if p.distance_to(P) < HALKA: halka_ciz(p)

func halka_ciz(p: Vector2, r := 8.0) -> void:
	var k := 0.5 + 0.5 * sin(t * 4.0)
	yerde.draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
	yerde.draw_circle(Vector2.ZERO, r + 2.0 * k, Color(1.0, 0.8, 0.25, 0.10 + 0.08 * k))
	yerde.draw_arc(Vector2.ZERO, r + 2.0 * k, 0, TAU, 28, Color(1.0, 0.82, 0.28, 0.6 + 0.35 * k), 1.6)
	yerde.draw_set_transform(Vector2.ZERO)

## iki haritada da: aranan şeyin sarı dairesi
func harita_ciz(c: CanvasItem, o: Vector2, s: float) -> void:
	if oyun.ada != 1 or oyun.magara.icinde: return
	var h: Dictionary = oyun.gorev.hedef()
	if not h.has("daire"): return
	var p: Vector2 = o + h.daire / float(oyun.T) * s
	var r: float = float(h.get("r", DAIRE)) / float(oyun.T) * s
	c.draw_circle(p, r, Color(1.0, 0.86, 0.2, 0.18))
	c.draw_arc(p, r, 0, TAU, 48, Color(1.0, 0.82, 0.22, 0.75 + 0.2 * sin(t * 4.0)), 2.0 if s > 1.0 else 1.5)

func fx(ad: String, p: Vector2) -> void:
	match ad:
		"su":
			for i in 8: oyun.parca(p + Vector2(randf_range(-4, 4), -4), Vector2(randf_range(-16, 16), -14.0 - randf() * 16.0), 0.45, Color("#9ad8ff") if i % 2 else Color("#dff2ff"))
		"kivilcim":
			for i in 10: oyun.parca(p + Vector2(0, -4), Vector2(randf_range(-34, 34), -16.0 - randf() * 34.0), 0.35, Color("#ffd27a") if i % 2 else Color("#ff9a3a"))
		"toz": oyun.vurus.toz(p, 6.0)
		"buhar": oyun.parca(p + Vector2(randf_range(-3, 3), -4), Vector2(randf_range(-3, 3), -9.0 - randf() * 5.0), 0.9, Color(1, 1, 1, 0.55))
		"duman": oyun.parca(p + Vector2(randf_range(-3, 3), -4), Vector2(randf_range(-4, 4), -12.0 - randf() * 6.0), 1.1, Color(0.62, 0.62, 0.62, 0.6))
		"kara": oyun.parca(p + Vector2(randf_range(-3, 3), -4), Vector2(randf_range(-5, 5), -14.0 - randf() * 8.0), 1.0, Color(0.14, 0.12, 0.12, 0.75))
		"ot":
			for i in 5: oyun.parca(p + Vector2(randf_range(-7, 7), -3), Vector2(randf_range(-10, 10), -8.0 - randf() * 10.0), 0.4, Color("#6a9a4a") if i % 2 else Color("#4c7a38"))
		"yesil":
			for i in 8: oyun.parca(p + Vector2(0, -5), Vector2(randf_range(-18, 18), -10.0 - randf() * 18.0), 0.5, Color("#8fe0a0") if i % 2 else Color("#d8ffe0"))
		"kopuk":
			for i in 3: oyun.parca(p + Vector2(randf_range(-8, 8), -2), Vector2(randf_range(-12, 12), -8.0 - randf() * 10.0), 0.5, Color("#ff8a8a") if i % 2 else Color("#ffd0d0"))
		"odun":
			for i in 9: oyun.efekt.kirik(p + Vector2(0, -6), Vector2(randf_range(-40, 40), -16.0 - randf() * 34.0), 0.6, Color("#b07a44") if i % 2 else Color("#e0b47a"), 2 if i % 3 == 0 else 1, p.y + 2.0)
		"altin":
			for i in 10: oyun.parca(p + Vector2(0, -8), Vector2.from_angle(i / 10.0 * TAU) * 26.0, 0.5, Color("#ffd84a"))

## duman sütunu: yükseldikçe büyüyüp dağılan piksel pufları (kovan, taş evin bacası, yanan tava)
func duman_ciz(n: Node2D, p: Vector2, adet: int, boy: float, guc := 0.6, c := Color(0.86, 0.86, 0.88)) -> void:
	for i in adet:
		var f := fmod(t * 0.42 + float(i) / float(adet), 1.0)
		var r := 1 + int(f * 4.0)
		var m := (p + Vector2(sin(t * 1.3 + i * 2.4) * (1.0 + f * 3.0) + f * f * 7.0, -f * boy)).round()
		var cc := Color(c.r, c.g, c.b, guc * minf(f * 6.0, 1.0) * (1.0 - f))
		for y in range(-r, r + 1):
			var w := int(sqrt(float(r * r - y * y)) + 0.35)
			n.draw_rect(Rect2(m.x - w, m.y + y, 2 * w + 1, 1), cc)

## uzun bir sesten kısa bir parça, yumuşak girip çıkar: ıslık (yelken), hışırtı (otlar), horultu, vızıltı
var calar: Array = []
func kisa(k: String, vol: float, perde: float, sn: float) -> void:
	if oyun.ses == null or not oyun.ses.tampon.has(k) or vol <= 0.02: return
	if calar.is_empty():
		for i in 3:
			var p := AudioStreamPlayer.new()
			p.bus = "Efekt"
			add_child(p)
			calar.append(p)
	for p in calar:
		if p.playing: continue
		p.stream = oyun.ses.tampon[k]
		p.pitch_scale = perde
		p.volume_db = -40.0
		p.play(randf() * maxf(0.0, p.stream.get_length() - sn * perde - 0.2))
		var tw := create_tween()
		tw.tween_property(p, "volume_db", linear_to_db(vol), sn * 0.35)
		tw.tween_property(p, "volume_db", -46.0, sn * 0.65)
		tw.tween_callback(p.stop)
		return

## malzemenin resmi elinden işin üstüne uçar
func ucur(ad: String, p: Vector2, gec := 0.0) -> void:
	var tx: Texture2D = oyun.env.ikon_al(ad)
	if tx == null: return
	var s := Sprite2D.new()
	s.texture = tx
	s.scale = Vector2.ONE * (10.0 / float(tx.get_width()))
	s.z_index = 40
	var b: Vector2 = oyun.oyuncu.position + Vector2(0, -12)
	s.position = b
	oyun.add_child(s)
	var tw := s.create_tween()
	if gec > 0.0: tw.tween_interval(gec)
	tw.tween_method(func(k: float): s.position = b.lerp(p, k) + Vector2(0, -sin(k * PI) * 12.0), 0.0, 1.0, 0.3)
	tw.tween_callback(s.queue_free)

# ------------------------------------------------------------------ görev canavarları (M7, DU2, DR6): ateşin ışığına da girer
func canavar(k: String, m: Vector2, r0: float, r1: float, kesin := ""):
	var D: Dictionary = oyun.canlilar[k].duplicate(true)
	D.aggro = 420.0      # görev canavarı uzaktan da gelir, yolda vazgeçmez
	if kesin != "":
		for dr in D.drops:
			if str(dr.n) == kesin: dr.p = 1.0; dr.min = 1; dr.max = 1
	for i in 110:
		var yak := 0.6 if i >= 45 and i < 80 else 1.0      # açık yol yoksa biraz daha yakından dene
		var p := m + Vector2.from_angle(randf() * TAU) * randf_range(r0, r1) * yak
		if oyun.tile_at(p) > 1 or oyun.engel(p, 7.0): continue
		if i < 80 and not _yol_acik(p, m): continue      # önü açık yerden gelir, ağaç arkasında takılmaz
		var n := preload("res://scripts/canli.gd").new()
		n.oyun = oyun; n.tur = k; n.D = D; n.position = p
		n.set_meta("isg", q)
		oyun.nesneler.add_child(n)
		n.mad = true; n.st = "chase"
		return n
	return null

func _yol_acik(p: Vector2, m: Vector2) -> bool:
	var n := int(p.distance_to(m) / 12.0)
	for i in range(1, n - 1):
		if oyun.engel(p.lerp(m, float(i) / n), 6.0): return false
	return true

## 10 sn yanına varamayan (ağaca takılan) görev canavarını kaldırır; true dönerse yerine yenisi çağrılır
func takilan(L: Array, gec: Dictionary, dt: float) -> bool:
	if oyun.sakin(): return false
	for c in L.duplicate():
		gec[c] = 0.0 if c.position.distance_to(oyun.oyuncu.position) < 70.0 else float(gec.get(c, 0.0)) + dt
		if float(gec[c]) > 10.0:
			L.erase(c)
			gec.erase(c)
			c.queue_free()
			return true
	return false

## hikâye modunda saldırmazlar ama kokuya, örsün sesine yine gelirler: kişinin yanına kadar yürür, orada dolaşırlar
func yaklas(L: Array, m: Vector2) -> void:
	if not oyun.sakin(): return
	for c in L:
		var v: Vector2 = m - c.position
		if v.length() > 66.0:
			c.dir = v.normalized() * 2.4
			c.t = 0.4

func canavar_sil() -> void:
	for c in oyun.canlilari_ver():
		if c.has_meta("isg"):
			oyun.vurus.toz(c.position, 7.0)
			c.queue_free()

# ------------------------------------------------------------------ işten kalan eşya ve evine dönen kişi
## biten işin eşyası (turnaların sazı, kartal tünekleri…) göz önünde kaybolmaz: oyuncu uzaklaşınca kalkar
var kalan: Array = []
func sonra_sil(L: Array) -> void: kalan.append_array(L)

func _kalan_sil(hepsi: bool) -> void:
	var P: Vector2 = oyun.oyuncu.position if oyun.oyuncu != null else Vector2.INF
	for n in kalan.duplicate():
		if is_instance_valid(n) and not hepsi and absf(n.position.x - P.x) < 300.0 and absf(n.position.y - P.y) < 220.0: continue
		kalan.erase(n)
		if not is_instance_valid(n): continue
		if n.has_method("oldur"): oyun.dugumler.erase(n)      # SA5: rüzgârın gösterdiği kekik kökleri
		n.queue_free()

## yürüyüşten kalan kişi evine yürür; kimse görmüyorsa hemen evindedir
var donen: Array = []
func evde(k) -> void:
	donen.erase(k)
	if not k.has_meta("ev"): return
	k.position = k.get_meta("ev")
	k.spr.position.y = 0.0
	k.remove_meta("ev")

func _don_tik(dt: float) -> void:
	var P: Vector2 = oyun.oyuncu.position
	for k in donen.duplicate():
		if not k.has_meta("ev"):
			donen.erase(k)
			continue
		var ev: Vector2 = k.get_meta("ev")
		if k.position.distance_to(ev) < 3.0 or (k.position.distance_to(P) > 300.0 and ev.distance_to(P) > 300.0):
			evde(k)
			continue
		if oyun.konusma.visible or duraklar(): continue
		if not k.has_meta("donus"):      # geldiği yoldan döner
			var R: Array = []
			for g in V:
				if str(oyun.gorev.QI[g].g) != oyun.gorev.g_of(str(k.K.k)): continue
				for x in V[g].adim:
					if x.has("yol"):
						for n in x.yol: R.push_front(Vector2(float(n[0]), float(n[1])))
			while not R.is_empty() and R[0].distance_to(ev) > k.position.distance_to(ev) - 4.0: R.pop_front()
			R.append(ev)
			k.set_meta("donus", R)
		var Y: Array = k.get_meta("donus")
		var v: Vector2 = Y[0] - k.position
		var gorunur: bool = k.position.distance_to(P) < 330.0
		k.position += v.limit_length((62.0 if gorunur else 380.0) * dt)      # kimse görmezken yolu çabuk alır
		k.spr.position.y = -absf(sin(t * 9.0)) * 2.0
		if v.length() < 3.0: Y.pop_front()
		if Y.is_empty():
			k.remove_meta("donus")
			evde(k)

# ------------------------------------------------------------------ uyuyakalmak (Z8, SA7): yatakta uyumakla aynı
func uyku(yazi: String, son: Callable, p := Vector2.INF, ileti := "") -> void:
	var P = oyun.oyuncu
	var kara := ColorRect.new()
	kara.color = Color(0, 0, 0, 0)
	oyun.hud.add_child(kara)
	kara.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l := Label.new(); l.text = yazi; oyun._golge(l)
	l.add_theme_font_size_override("font_size", 20)
	l.modulate.a = 0.0
	kara.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	P.kilit = true
	var tw := create_tween()
	tw.tween_property(kara, "color:a", 1.0, 1.4)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 1.4)
	await tw.finished
	oyun.zaman.dk = 360.0
	oyun.zaman.gun += 1
	oyun.env.tokluk = maxf(5.0, oyun.env.tokluk - 20.0)
	for c in oyun.canlilari_ver():
		if not c.has_meta("ders"): c.queue_free()
	P.hp = P.hp_max; P.st = P.st_max; P.yorgun = false
	oyun.can_guncelle(P.hp, P.hp_max)
	if p != Vector2.INF:      # uyandığı yer
		P.position = p
		oyun.kamera.reset_smoothing()
	await get_tree().create_timer(1.4).timeout
	var tw2 := create_tween()
	tw2.tween_property(kara, "color:a", 0.0, 1.0)
	tw2.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	await tw2.finished
	kara.queue_free()
	P.kilit = false
	oyun.env.mesaj("Gün %d · %s" % [oyun.zaman.gun, ileti if ileti != "" else "Kazanın başında sabahladın: can ve enerji dolu"])
	son.call()

# ------------------------------------------------------------------ görevin eşyaları: iş sürerken görünür, adıma göre değişir
func _r(n: Node2D, x: float, y: float, w: float, h: float, c) -> void:
	n.draw_rect(Rect2(x, y, w, h), c if c is Color else Color(c))

func _golge(n: Node2D, w: float, y := 1.0) -> void:
	n.draw_set_transform(Vector2(0, y), 0.0, Vector2(1.0, 0.32))
	n.draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.22))
	n.draw_set_transform(Vector2.ZERO)

func esya(p: Vector2, ciz: Callable, z := 0, ana: Node = null) -> Node2D:
	var n := Node2D.new()
	n.position = p
	n.z_index = z
	n.draw.connect(func(): ciz.call(n))
	(ana if ana != null else oyun.nesneler).add_child(n)
	esyalar.append(n)
	return n

func _esya_sil() -> void:
	for n in esyalar:
		if is_instance_valid(n): n.queue_free()
	esyalar.clear()

var _res := {}
func doku(yol: String) -> Texture2D:
	if not _res.has(yol): _res[yol] = load(yol)
	return _res[yol]

func _esya_kur() -> void:
	match q:
		"E6": esya(yer_of(["npc", 16, 5]), _tencere_ciz)
		"M2": esya(yer_of(["durmus", 14, 4]), _kemik_ciz)
		"Z8": esya(yer_of(["witch", 33, 6]), _kepce_ciz)
		"M4":
			var d = oyun.gorev.kisi("durmus")
			if d != null: esya(Vector2(0, -float(d.boy) + 9.0), _migfer_ciz, 0, d)
		"EK7": esya(yer_of(["ciftlik", -8, -3]), _sepet_ciz)
		"G2": esya(yer_of(["trader", -34, 14]), _yelken_ciz, -1)
		"K8": esya(yer_of(EV_YER) + Vector2(-21, 9), _yigin_ciz)
		"Y6": esya(yer_of(["k_yakut", 20, 6]), _kapak_ciz)
		"DU6":
			for i in 3: esya(yer_of(["k_durdu", -44 + i * 26, 34]), _kutuk_ciz.bind(i))
		"DU8": esya(yer_of(["k_durdu", 14, 2]), _kizgin_ciz)
		"NF2": esya(yer_of(["k_fidan", -12, 22]), _tava_ciz)
		"AL6":
			var al = oyun.gorev.kisi("k_ali")
			if al != null: esya(Vector2(0, -13), _sirt_ciz, 0, al).show_behind_parent = true
			esya(yer_of(V.AL6.adim[3].h), _bicaklar_ciz).set_meta("kalir", true)
		"AL8":
			for i in 3: esya(yer_of(["k_ali", -34 + i * 22, 30]), _kova_ciz.bind(i))
		"VE2", "VE6", "VE7":
			esya(yer_of(["k_veli", 31, 0]), _zirh_ciz)
			if q == "VE6": esya(Vector2.ZERO, _giysi_ciz, 0, oyun.oyuncu)
		"FI6":
			for i in 3: esya(yer_of(V.FI6.adim[i].h), _demet_ciz.bind(i)).set_meta("kalir", true)
		"FI7": esya(yer_of(["k_firuze", 20, 5]), _catlak_ciz)
		"FI8": esya(yer_of(V.FI8.adim[1].h), _ikiz_ciz).set_meta("kalir", true)
		"KH2":
			esya(yer_of(["k_kayhan", 48, 17]), _pota_ciz)
			for i in 3: esya(yer_of(V.KH2.adim[2].h) + Vector2(-17 + i * 17, 0), _kalip_ciz.bind(i))
		"KH7":
			esya(yer_of(["k_kayhan", 31, 0]), _yelek_ciz)
			esya(Vector2.ZERO, _giysi_ciz, 0, oyun.oyuncu)
		"NK2": esya(yer_of(["k_kardelen", 24, -1]), _buket_ciz)
		"ME2":
			for i in 3: esya(yer_of(V.ME2.adim[i].h), _baca_ciz.bind(i)).set_meta("kalir", true)
		"ME6": esya(yer_of(["k_mercan", 20, 9]), _korlar_ciz)
		"TU6": esya(yer_of(["k_turan", 14, 1]), _alet_ciz.bind("Demir savaş çekici", 5, 99))
		"TU7":
			for i in 3: _tas_koy("Obsidyen", yer_of(V.TU7.adim[i].h), 0.95, i == 1)
		"TF6": esya(Vector2.ZERO, _giysi_ciz, 0, oyun.oyuncu)
		"TF7": esya(yer_of(["k_tufan", 14, 1]), _pul_ciz)
		"IN4":
			var ic = oyun.gorev.kisi("k_inci")
			if ic != null: esya(Vector2.ZERO, _leke_ciz, 0, ic)
		"IN7": esya(yer_of(["k_inci", 20, 6]), _gok_ciz)
		"KU7": esya(yer_of(["k_kudret", 14, 1]), _alet_ciz.bind("Mor kristal mızrak", 3, 99))
		"KU8":
			esya(yer_of(["k_kudret", 14, 1]), _alet_ciz.bind("Mor kristal savaş çekici", 4, 99))
			for i in 3: _tas_koy("Yankı taşı", yer_of(V.KU8.adim[i + 1].h), 1.25, i == 1)
		"KV7": esya(yer_of(["k_kuvvet", 14, 1]), _alet_ciz.bind("Kristal ipek çizme", 2, 99))
		"KV8":
			esya(yer_of(["k_kuvvet", 31, 0]), _zirh8_ciz)
			esya(Vector2.ZERO, _giysi_ciz, 0, oyun.oyuncu)
		"L8": esya(_pruva() + Vector2(0, 1), _sis_ciz, 44)

func _tencere_ciz(n: Node2D) -> void:
	# tencere ateşin üstünde durur, alev altından yalar
	n.draw_texture(doku("res://art/yan/nes_pot2.png"), Vector2(-6, -19))
	for i in 3:
		var fl := roundf(sin(t * 12.0 + i * 2.1))
		_r(n, -6 + i * 5, -5 + fl, 2, 4, "#e8502a"); _r(n, -6 + i * 5, -3 + fl, 1, 2, "#f2a03a")
	if a >= 4:      # iki kâse: Kemal'inki ve seninki
		for i in (2 if a == 4 else 1):
			var x := -17.0 + i * 9.0
			_r(n, x, 5, 7, 3, "#8a5a34"); _r(n, x + 1, 8, 5, 1, "#6a4226"); _r(n, x + 1, 4, 5, 1, "#e8a860")

func _kepce_ciz(n: Node2D) -> void:
	# Ayşen'in küçük kepçesi: kazana dayalı durur; sabah ucundan su damlar
	n.draw_line(Vector2(-3, -1), Vector2(3, -12), Color("#8a5a34"), 1.5)
	_r(n, -5, -3, 4, 3, "#b98448"); _r(n, -5, -3, 4, 1, "#d8a868")
	if a >= 3:
		_r(n, -4, -3, 2, 1, "#bfe6ff")
		var k := fmod(t, 1.6)
		if k < 0.5: _r(n, -4, -1.0 + k * 8.0, 1, 2, "#9ad8ff")

func _kemik_ciz(n: Node2D) -> void:
	# iki kemik uç uca: bağlanınca düşmez
	var b := int(kul.get("Sinir kirişi", 0))
	var ac := 3.0 if b == 0 else (1.0 if b == 1 else 0.0)
	for s in [-1.0, 1.0]:
		var x: float = s * (5.0 + ac) - 4.0
		_r(n, x, -13 + (1 if s > 0 and b == 0 else 0), 8, 2, "#efe6cf"); _r(n, x - 1, -14, 2, 4, "#fffaf0"); _r(n, x + 7, -14, 2, 4, "#d8ccae")
	if b >= 1: _r(n, -3, -14, 2, 4, "#b0563a")
	if b >= 2: _r(n, 1, -14, 2, 4, "#b0563a")

func _migfer_ciz(n: Node2D) -> void:
	if a < 1: return
	var k := 0.0
	if adim != null and adim.get("titre") != null: k = float(adim.titre)
	n.draw_set_transform(Vector2(sin(t * 60.0) * 1.5 * k, 0), 0.0, Vector2(0.75, 0.75))
	n.draw_texture(doku("res://art/esyalar/esya_tunc_migfer.png"), Vector2(-8, -13))
	n.draw_set_transform(Vector2.ZERO)

func _sepet_ciz(n: Node2D) -> void:
	if a < 1: return
	_golge(n, 9.0)
	n.draw_texture(doku("res://art/esyalar/esya_hasat_sepeti.png"), Vector2(-8, -14))

func _yelken_ciz(n: Node2D) -> void:
	# kumun üstüne serili yelken: bulunan parça kadar büyür, yama vuruldukça delikleri kapanır; sonunda direğe çekilir
	if a >= 5 or q != "G2": return
	var par := int(say.get("yelken", 0)) if a == 0 else 3
	var yama := clampi(a - 1, 0, 3)
	_r(n, -20, -8, 24, 20, "#d8cba8"); _r(n, -20, -8, 24, 18, "#efe6cc")
	if par >= 1: _r(n, 4, -8, 9, 18, "#efe6cc")
	if par >= 2: _r(n, 13, -8, 8, 9, "#efe6cc")
	if par >= 3: _r(n, 13, 1, 8, 9, "#efe6cc")
	_r(n, -20, 0, 33 if par >= 1 else 24, 2, "#3a6ab0")
	for i in 3:
		var x := -15.0 + i * 12.0
		if i < yama:
			_r(n, x - 1, -5, 8, 7, "#c8a86a"); _r(n, x, -4, 6, 5, "#d8bc82")
			for j in 3: _r(n, x + j * 2, -5, 1, 1, "#7a5a2a")
		elif i < 2 or par >= 1: _r(n, x, -4, 5, 5, "#b9a878"); _r(n, x + 1, -3, 3, 3, "#c8b07a")

func _yigin_ciz(n: Node2D) -> void:
	# ocağın malzemesi evin önünde: kullanılan kalkar
	var L := [["Kireçtaşı", 0.0], ["Kum", 11.0], ["Sert odun", 5.0]]
	for i in 3:
		if a > i: continue
		if a == 0 and not hazir(): continue
		var tx: Texture2D = oyun.env.ikon_al(L[i][0])
		if tx == null: continue
		n.draw_texture_rect(tx, Rect2(float(L[i][1]) - 8.0, -11.0 + (5.0 if i == 2 else 0.0), 11, 11), false)

func _kapak_ciz(n: Node2D) -> void:
	# kapak: bağlanana kadar zıplar
	var h := 0.0
	if adim != null and adim.get("yuk") != null: h = float(adim.yuk)
	var y := -16.0 - h * 9.0
	var dn := sin(t * 30.0) * h * 1.5
	_r(n, -10 + dn, y, 20, 3, "#5a5f6a"); _r(n, -8 + dn, y - 1, 16, 1, "#8a909c"); _r(n, -2 + dn, y - 4, 4, 3, "#3a3e48")
	for i in mini(a, 4):      # bağlanan kulplar
		var x := -11.0 + i * 6.5
		_r(n, x, -15, 2, 9, "#4c8d3c"); _r(n, x, -15, 1, 9, "#7ab858")

func _kutuk_ciz(n: Node2D, i: int) -> void:
	var yarik: bool = i == 2 and a >= 5
	var k := 0.0
	if adim != null and adim.get("titre") != null and int(adim.D.get("i", -1)) == i: k = float(adim.titre)
	_golge(n, 10.0)
	var dx := sin(t * 70.0) * 1.5 * k
	if yarik:      # ortadan ikiye ayrılır, içi açık renk
		_pix(n, -12.0, -16.0, KUTUK, KUTUK_RENK, 0, 8)
		_pix(n, -4.0 + 8.0, -16.0, KUTUK, KUTUK_RENK, 8, 16)
		_r(n, -4, -14, 2, 13, "#f0cf96"); _r(n, -2, -13, 1, 12, "#23160e")
		_r(n, 2, -14, 2, 13, "#d9b277"); _r(n, 1, -13, 1, 12, "#23160e")
	else:
		_pix(n, -8.0 + dx, -16.0, KUTUK, KUTUK_RENK, 0, 16)
		if a > i + 2: _r(n, -1 + dx, -15, 2, 6, "#6a4426"); _r(n, dx, -14, 1, 5, "#23160e")      # vurulan kütüğün çentiği

const KUTUK := ["....oooooooo....", "..ooaaaaaaaaoo..", ".oaabbbbbbbbaao.", "oaabbccccccbbaao", "oaabcddddddcbaao", "oaabbccccccbbaao", "ooaabbbbbbbbaaoo",
	"omooaaaaaaaaooko", "onmmoooooooommko", "onmmnmmkmmnmmkko", "onmmnmmkmmnmmkko", "onmmmmmkmmnmmkko", "onmmnmmmmmnmmkko", "oonmnmmkmmnmkkoo", ".ooomnmkmmnkooo.", "...oooooooooo..."]
const KUTUK_RENK := {"o": Color("#23160e"), "a": Color("#c99a62"), "b": Color("#e3bd86"), "c": Color("#c0905a"), "d": Color("#ecce9a"), "m": Color("#7c4f2e"), "n": Color("#96643c"), "k": Color("#5a3820")}
## küçük piksel çizimi: her satır bir piksel sırası, x0…x1 arası sütunlar çizilir
func _pix(n: Node2D, x: float, y: float, satir: Array, renk: Dictionary, x0: int, x1: int) -> void:
	for j in satir.size():
		var i := x0
		while i < x1:
			var h: String = satir[j][i]
			var e := i + 1
			while e < x1 and satir[j][e] == h: e += 1
			if renk.has(h): n.draw_rect(Rect2(x + i - x0, y + j, e - i, 1), renk[h])
			i = e

func _kizgin_ciz(n: Node2D) -> void:
	# örsteki kızgın parça: her vuruşta savaş çekicinin başına benzer
	if a < 1: return
	var v := 0
	var par := 0.5
	if adim != null and adim.get("vuruldu") != null:
		v = int(adim.vuruldu)
		par = 1.0 if adim.faz == "vur" else 0.45
	elif a >= 2: v = 6; par = 0.2
	var c := Color("#8a3a1a").lerp(Color("#ffd27a"), par * (0.8 + 0.2 * sin(t * 16.0)))
	var w := 7.0 + v
	_r(n, -w / 2.0, -14, w, 5, c); _r(n, -w / 2.0, -10, w, 1, c.darkened(0.4))
	for i in mini(3, v / 2):
		_r(n, -w / 2.0 + 1.0 + i * 3.5, -17, 1, 3, c.lightened(0.2)); _r(n, -w / 2.0 + 1.0 + i * 3.5, -9, 1, 2, c.lightened(0.2))

func _tava_ciz(n: Node2D) -> void:
	if a < 1 and not hazir(): return
	_golge(n, 8.0)
	_r(n, -6, -3, 12, 3, "#5a3a22"); _r(n, -4, -5, 8, 2, "#7a4e2a")
	var f := int(t * 8.0) % 3
	_r(n, -3 + f % 2, -8, 5, 4, "#ff8a2a"); _r(n, -1, -9 - f, 2, 4, "#ffd23a")
	if a == 0 or a == 1:
		_r(n, -7, -13, 14, 3, "#3a3a40"); _r(n, -8, -14, 16, 1, "#5a5a64"); _r(n, 7, -13, 9, 2, "#6a4a2a")
		if a == 1:
			var g := 0.0
			if adim != null and adim.get("g") != null: g = float(adim.g)
			var c := Color("#e8c890").lerp(Color("#a8622a"), clampf(g / 6.0, 0.0, 1.0))
			if g > 10.0: c = c.lerp(Color("#2a1a14"), clampf((g - 10.0) / 1.0, 0.0, 1.0))
			for i in 5: _r(n, -6 + i * 2.6, -15 - (1 if sin(t * 14.0 + i * 2.0) > 0.4 else 0), 2, 2, c)

# ------------------------------------------------------------------ Bataklık ve Kayalık Dağ'ın eşyaları
func _bicak(n: Node2D, p: Vector2, aci: float, boy := 10.0, c := "#cfd8e4") -> void:
	n.draw_set_transform(p, aci)
	_r(n, -1.5, -boy, 3, boy, "#20242e"); _r(n, -0.5, -boy, 1.6, boy, c); _r(n, -0.5, -boy, 0.7, boy, "#ffffff")
	_r(n, -2.5, 0, 5, 1.5, "#8a6a3a"); _r(n, -1, 1.5, 2, 4, "#6a4226")
	n.draw_set_transform(Vector2.ZERO)

func _sirt_ciz(n: Node2D) -> void:
	# AL6: Ali'nin sırtında sekiz bıçak, yelpaze gibi
	if a != 2: return
	for i in 8: _bicak(n, Vector2(-7 + i * 2.0, 2), -0.75 + i * 0.215, 13.0, "#cfd8e4" if i % 2 else "#e4ebf4")

func _bicaklar_ciz(n: Node2D) -> void:
	# AL6: köprü başına yan yana dizilen bıçaklar
	if a < 4: return
	_r(n, -25, 1, 50, 3, "#5a3d22"); _r(n, -25, 1, 50, 1, "#7a5632")
	for i in 8: _bicak(n, Vector2(-21 + i * 6.0, -2), 0.0, 10.0, "#cfd8e4" if i % 2 else "#e4ebf4")

func _kova_ciz(n: Node2D, i: int) -> void:
	# AL8: tuzsuz, az tuzlu, tam tuzlu üç kova; suya giren bıçak yanında durur
	_golge(n, 7.0)
	_r(n, -7, -11, 14, 12, "#241710"); _r(n, -6, -10, 12, 10, "#8a5a34"); _r(n, -6, -10, 3, 10, "#a8703f"); _r(n, 3, -10, 3, 10, "#6e4628")
	_r(n, -7, -7, 14, 1.5, "#5a5f6a"); _r(n, -7, -2, 14, 1.5, "#5a5f6a")
	_r(n, -5, -10, 10, 3, "#3a7ab8"); _r(n, -5, -10, 10, 1, "#7ab8e8")
	if a >= 1:      # tuz: bir kovada yok, birinde bir tutam, birinde ağzına kadar
		for j in [0, 3, 9][i]: _r(n, -4.5 + (j * 3.7 - floorf(j * 3.7 / 9.0) * 9.0), -9.5 + (j % 3) * 0.7, 1.2, 1, "#ffffff")
		if i == 2: _r(n, -6, -12, 12, 1.5, "#f4f4f0")
	if a < i + 2: return
	match i:
		0:      # çatladı: iki parça
			_r(n, 9, -3, 2, 4, "#8a929e"); _r(n, 10, -8, 2, 4, "#8a929e"); _r(n, 9, 1, 2, 3, "#6a4226")
		1:      # eğildi
			n.draw_polyline(PackedVector2Array([Vector2(10, 2), Vector2(10, -3), Vector2(12, -7), Vector2(15, -8)]), Color("#20242e"), 3.0)
			n.draw_polyline(PackedVector2Array([Vector2(10, 2), Vector2(10, -3), Vector2(12, -7), Vector2(15, -8)]), Color("#a8b0bc"), 1.6)
		2:
			_bicak(n, Vector2(11, 0), 0.12, 13.0, "#eaf4ff")
			var k := fmod(t * 0.6, 1.0)
			if k < 0.3: _yildiz(n, Vector2(12, -11), 1.0 - k / 0.3)

func _yildiz(n: Node2D, p: Vector2, g: float, c := Color("#ffffff")) -> void:
	var r := 1.0 + 3.0 * g
	n.draw_rect(Rect2(p.x - r, p.y, 2.0 * r + 1.0, 1), Color(c, g)); n.draw_rect(Rect2(p.x, p.y - r, 1, 2.0 * r + 1.0), Color(c, g))

func giyili() -> String:
	var L: Array = GIYILEN.get(q, [])
	return str(L[2]) if not L.is_empty() and a >= int(L[0]) and a <= int(L[1]) else ""

func _giysi_ciz(n: Node2D) -> void:
	# VE6 zırhı, KH7 yeleği: geri verene kadar kahramanın üstünde
	var tx: Texture2D = oyun.env.ikon_al(giyili()) if giyili() != "" and not oyun.oyuncu.bayildi else null
	if tx == null: return
	if q == "TF6":      # yeni tabanlı çizme ayağında
		for x in [-5.0, 1.0]: _r(n, x, -4, 4, 4, "#2a1614"); _r(n, x, -4, 4, 2, "#8a4a34"); _r(n, x - 0.5, -0.6, 5, 1.6, "#e07a3a")
		return
	n.draw_texture_rect(tx, Rect2(-6, -16, 12, 12), false)

func _zirh_ciz(n: Node2D) -> void:
	# Veli'nin mankeninde pullu zırh: VE2 pullar halkalarla bağlanır, VE6 açılan üç yer kille kapanır, VE7 içine dolgu girer
	if giyili() != "": return
	var sira := 4
	if q == "VE2": sira = clampi(a - 1, 0, 4)
	if q == "VE2" and a < 1: return
	_r(n, -6, -19, 12, 15, "#17301f"); _r(n, -5, -18, 10, 13, "#24452c")
	for j in 4:
		for i in 4:
			var x := -5.0 + i * 2.6 + (0.6 if j % 2 else 0.0)
			var y := -18.0 + j * 3.2
			if j < sira:
				_r(n, x, y, 2.2, 2.8, "#4c9a5c"); _r(n, x, y, 2.2, 1, "#8fd89a")
			elif i % 2 == j % 2: _r(n, x + sin(t * 3.0 + i + j) * 0.6, y + 1.0, 2.2, 2.4, "#3a7448")
	for j in sira: if q == "VE2": _r(n, -5.5 + 11.0 * (j % 2), -17.0 + j * 3.2, 1.5, 1.5, "#d8dee8")
	if q == "VE6":
		for i in 3:
			var o: Vector2 = [Vector2(-4, -17), Vector2(1, -13), Vector2(-3, -8)][i]
			_r(n, o.x, o.y, 4, 3, "#0f0d10" if a <= i else "#b06a44")
			if a > i: _r(n, o.x, o.y, 4, 1, "#cf8a60")
		if a >= 4: _r(n, -6, -5, 12, 1.5, "#d8ccae")
	if q == "VE7" and a >= 2: _r(n, -6, -20, 12, 2, "#e8e4da"); _r(n, -6, -5, 12, 1.5, "#e8e4da")

func _demet_ciz(n: Node2D, i: int) -> void:
	# FI6: rüzgâr gediğinde iki sırık arasında ip; asılan demet rüzgârda sallanır
	var s := sin(t * (6.0 - 1.4 * mini(a, 3)) + i) * (2.6 - 0.7 * mini(a, 3))
	_r(n, -12, -23, 2, 24, "#5a3d22"); _r(n, -12, -23, 1, 24, "#7a5632"); _r(n, 10, -23, 2, 24, "#5a3d22"); _r(n, 10, -23, 1, 24, "#7a5632")
	n.draw_polyline(PackedVector2Array([Vector2(-11, -21), Vector2(-3, -19), Vector2(4, -19), Vector2(11, -21)]), Color("#cdb98a"), 1.0)
	if a <= i: return
	for j in 3:
		var p := Vector2(-6.0 + j * 6.0, -19)
		n.draw_set_transform(p, s * 0.09)
		_r(n, -2, 0, 4, 2, "#a8543a"); _r(n, -3, 2, 6, 8, "#4c7a38"); _r(n, -3, 2, 2, 8, "#78a854"); _r(n, 0, 4, 1, 1, "#e8d84a"); _r(n, 2, 7, 1, 1, "#c8a0e8"); _r(n, -2, 10, 1, 2, "#3a5f2c"); _r(n, 1, 10, 1, 2, "#3a5f2c")
		n.draw_set_transform(Vector2.ZERO)

func _catlak_ciz(n: Node2D) -> void:
	# FI7: Firuze'nin kazanındaki çatlak, sonra macunu
	var c := Color("#120c10") if a < 2 else Color("#d8c8a8")
	var L := PackedVector2Array([Vector2(-3, -15), Vector2(-1, -12), Vector2(-4, -9), Vector2(-1, -6)])
	n.draw_polyline(L, c, 1.6 if a < 2 else 2.4)
	if a < 2 and int(t * 2.0) % 3 == 0: _r(n, -1, -6 + fmod(t, 0.5) * 12.0, 1, 2, "#7ae0d8")

func _ikiz_ciz(n: Node2D) -> void:
	# FI8: geçitte yanan karışım; turkuaz ve mercan iki duman birbirine dolanır
	if a < 2: return
	for j in 6: _r(n, -7 + j * 2.6, 0 + (1 if j % 2 else 0), 2.4, 2, "#6a6a70")
	_r(n, -5, -2, 10, 3, "#5a3d22")
	var fl := roundf(sin(t * 12.0))
	_r(n, -2, -7 + fl, 5, 5, "#e8502a"); _r(n, -1, -9 + fl, 3, 4, "#f2a03a")
	for i in 30:
		var f := fmod(t * 0.2 + float(i) / 30.0, 1.0)
		for k in 2:
			var ac := f * 11.0 + t * 1.4 + k * PI
			var r := 1 + int(f * 5.0)
			var p := Vector2(sin(ac) * (3.0 + 11.0 * f), -8.0 - f * 84.0).round()
			var on := 0.62 if cos(ac) > 0.0 else 0.38
			var c := Color(0.27, 0.86, 0.82, on) if k == 0 else Color(1.0, 0.50, 0.42, on)
			c.a *= minf(f * 8.0, 1.0) * (1.0 - f)
			for y in range(-r, r + 1):
				var w := int(sqrt(float(r * r - y * y)) + 0.35)
				n.draw_rect(Rect2(p.x - w, p.y + y, 2 * w + 1, 1), c)

func _pota_ciz(n: Node2D) -> void:
	# KH2: ateşin üstünde pota; gümüş eridikçe parlar, döküldükçe azalır
	if a < 1: return
	_r(n, -7, -15, 14, 9, "#1c1a20"); _r(n, -6, -14, 12, 7, "#4a4650"); _r(n, -6, -14, 3, 7, "#6a6672"); _r(n, 7, -13, 5, 2, "#3a3640")
	var d := 1.0
	if a == 1 and adim != null and adim.get("g") != null: d = clampf(float(adim.g) / 3.0, 0.0, 1.0)
	var c := Color("#8a8f9c").lerp(Color("#f4faff"), d * (0.85 + 0.15 * sin(t * 9.0)))
	if a >= 3: return
	_r(n, -5, -15, 10, 2, c)
	if d > 0.5 and int(t * 3.0) % 2 == 0: _yildiz(n, Vector2(-1, -16), 0.7)

func _kalip_ciz(n: Node2D, i: int) -> void:
	_golge(n, 7.0)
	_r(n, -7, -6, 14, 7, "#2a2018"); _r(n, -6, -5, 12, 5, "#9a7a56"); _r(n, -6, -5, 12, 1, "#c09a70"); _r(n, -4, -4, 8, 3, "#3a2a1e")
	var d := 0.0
	if a >= 3 or i < int(say.get("kalip", 0)): d = 1.0
	elif adim != null and adim.get("dolu") is Array: d = clampf(float(adim.dolu[i]), 0.0, 1.0)
	if d <= 0.02: return
	_r(n, -4, -1.0 - 3.0 * d, 8, 3.0 * d, "#dfeaf6"); _r(n, -4, -1.0 - 3.0 * d, 8, 1, "#ffffff")
	if d >= 1.0 and fmod(t + i * 0.7, 2.1) < 0.3: _yildiz(n, Vector2(-2 + i, -5), 0.9, Color("#eaf4ff"))

func _yelek_ciz(n: Node2D) -> void:
	# KH7: mankende vaşak derisinden yelek
	if a < 1 or giyili() != "": return
	_r(n, -6, -19, 12, 14, "#2a1d14"); _r(n, -5, -18, 4, 12, "#c89a64"); _r(n, 1, -18, 4, 12, "#b98a56"); _r(n, -1, -18, 2, 12, "#6a4a30")
	_r(n, -6, -20, 12, 2, "#f0e4cc"); _r(n, -5, -7, 10, 1.5, "#f0e4cc")
	for p in [Vector2(-4, -15), Vector2(-3, -11), Vector2(2, -14), Vector2(3, -10), Vector2(-4, -8)]: _r(n, p.x, p.y, 1.4, 1.4, "#5a3a22")

func _buket_ciz(n: Node2D) -> void:
	# NK2: tezgâhta kardelen ve lavanta buketi
	if a < 2: return
	for i in 7:
		var x := -4.5 + i * 1.5
		var u := x * 0.9
		n.draw_line(Vector2(0, -14), Vector2(u, -22 - (i % 2) * 2), Color("#4c7a38"), 1.0)
		if i % 2 == 0:
			_r(n, u - 1, -25 - (i % 3), 3, 3, "#ffffff"); _r(n, u, -24 - (i % 3), 1, 1, "#bfe0a0")
		else: _r(n, u - 0.5, -27, 1.6, 4, "#a57ae0"); _r(n, u - 0.5, -27, 0.8, 4, "#c8a6f4")
	_r(n, -2, -16, 4, 2.5, "#c04a5a"); _r(n, -2, -13.5, 4, 3, "#4c7a38")

func _isaret_ciz(n: Node2D) -> void:
	# T8: Doğan'ın işareti: on kamıştan direk, ucunda altı turna tüyü
	_golge(n, 5.0)
	for i in 5:
		var x := -3.0 + i * 1.3
		_r(n, x, -43 + (i * 2) % 5, 1.3, 43 - (i * 2) % 5, ["#8a7a3a", "#c8b45e", "#a8944a", "#d8c878", "#7a6a30"][i])
	for y in [-12, -25, -36]: _r(n, -4, y, 8, 2, "#6a4226"); _r(n, -4, y, 8, 1, "#8a5a34")
	_r(n, -11, -37, 22, 1.5, "#7a5632")
	if not (oyun.gorev.bitti("T8") or (q == "T8" and a >= 3)): return
	var tx: Texture2D = oyun.env.ikon_al("Turna kuşu tüyü")
	if tx == null: return
	for i in 6:
		var x := -10.0 + i * 4.0
		var s := sin(t * (1.6 + 2.6 * yel) + i * 0.8) * (0.12 + 0.35 * yel) - 0.75 * yel
		n.draw_set_transform(Vector2(x, -36), s)
		n.draw_line(Vector2.ZERO, Vector2(0, 3), Color("#cdb98a"), 0.8)
		n.draw_texture_rect(tx, Rect2(-4.5, 2, 9, 10), false)
		n.draw_set_transform(Vector2.ZERO)

func ocak_yandi(i: int) -> bool:
	return oyun.gorev.bitti("FI2") or (q == "FI2" and a >= 3 + i)

func _ocak_ciz(n: Node2D, i: int) -> void:
	# FI2: yamaç yolunun taş ocağı; sönükken kül ve kömür, yanınca alevi zaman.gd çizer
	_golge(n, 11.0, 0.0)
	for j in 10:
		var ac := j / 10.0 * TAU
		var p := Vector2(cos(ac) * 11.0, sin(ac) * 5.0)
		if sin(ac) > 0.1: continue
		_r(n, p.x - 2.5, p.y - 3, 5, 4, "#2c2a30"); _r(n, p.x - 2, p.y - 2.6, 4, 3, "#77747e"); _r(n, p.x - 2, p.y - 2.6, 4, 1, "#a09ca8")
	_r(n, -7, -2, 14, 5, "#3a3638"); _r(n, -5, -1, 10, 3, "#55504f")
	if not yanan[i]:
		_r(n, -5, -2, 9, 2, "#1c1614"); _r(n, -1, -4, 7, 2, "#2a201c"); _r(n, -3, 0, 2, 1, "#8a8684")
	for j in 5:
		var x := -10.0 + j * 5.0
		var y := 3.0 + (1.0 if j in [1, 2, 3] else 0.0)
		_r(n, x - 2.5, y - 2.4, 5, 4.4, "#2c2a30"); _r(n, x - 2, y - 2, 4, 3.4, "#8a8792" if j % 2 else "#7a7782"); _r(n, x - 2, y - 2, 4, 1, "#b4b0bc")

## yanan ocaklar ve mavi ateş oyunun ateş listesiyle eşleşir (görev bırakılınca ya da başka kayıt açılınca geri döner)
func _ates_esle() -> void:
	for i in 3:
		var v := ocak_yandi(i)
		if v == yanan[i]: continue
		yanan[i] = v
		if v: oyun.zaman.ates_ekle(OCAKLAR[i])
		else: oyun.zaman.ates_sil(OCAKLAR[i])
	var mv: bool = oyun.gorev.bitti("SA2") or (q == "SA2" and a >= 2)
	if mv != mavi:
		mavi = mv
		oyun.zaman.ates_mavi(yer_of(SAFIR_ATES), mv)

# ------------------------------------------------------------------ Kül Diyarı'nın ve Mor Kristal Vadisi'nin eşyaları
## bir bitkinin ya da kayanın resmi, görev boyunca durur (TU7, KU8'in taşları)
func _tas_koy(ad: String, p: Vector2, olc := 1.0, ters := false) -> void:
	var y = ADIM2.Adim2.new()
	y.I = self; y.oyun = oyun
	esyalar.append(y.bitki(ad, p, olc, ters))
	y.dugumler = []

func _ikon(n: Node2D, ad: String, x: float, y: float, b: float) -> void:
	var tx: Texture2D = oyun.env.ikon_al(ad)
	if tx != null: n.draw_texture_rect(tx, Rect2(x, y, b, b), false)

const BACA_RENK := [Color(1.0, 0.86, 0.35), Color(0.72, 0.45, 1.0), Color(1.0, 0.45, 0.36)]
func _baca_ciz(n: Node2D, i: int) -> void:
	# ME2: yerden tüten baca; kök düşünce dumanı renk değiştirir
	_golge(n, 13.0)
	_r(n, -12, -5, 24, 7, "#1a1416"); _r(n, -11, -7, 22, 7, "#4a3e40"); _r(n, -8, -12, 16, 7, "#3c3234"); _r(n, -7, -12, 14, 2, "#7a686a"); _r(n, -10, -7, 4, 2, "#75645e"); _r(n, 4, -4, 6, 3, "#2e2628")
	_r(n, -4, -12, 8, 3, "#120c0e"); _r(n, -3, -11, 6, 1, Color(1.0, 0.45, 0.15, 0.6 + 0.3 * sin(t * 3.0 + i)))
	var atildi := a > i
	duman_ciz(n, Vector2(0, -13), 12 if atildi else 6, 62.0 if atildi else 34.0, 0.75 if atildi else 0.42, BACA_RENK[i] if atildi else Color(0.62, 0.60, 0.60))

func _korlar_ciz(n: Node2D) -> void:
	# ME6: kazanın altındaki korlar, sonra kepçenin sapındaki kehribar
	var k := 3 if a >= 1 else int(say.get("kor", 0))
	for i in k:
		var g := 0.75 + 0.25 * sin(t * 5.0 + i * 2.0)
		n.draw_circle(Vector2(-6 + i * 6, 0), 5.0, Color(1.0, 0.45, 0.1, 0.18 * g))
		_r(n, -8 + i * 6, -2 + (i % 2), 5, 4, "#2a1410"); _r(n, -7 + i * 6, -1 + (i % 2), 3, 2, Color("#c8401a").lerp(Color("#ffc060"), g))
	if a >= 3:
		n.draw_line(Vector2(3, -14), Vector2(11, -27), Color("#6a4226"), 2.0)
		_r(n, 6, -22, 3, 3, "#ffb03a"); _r(n, 9, -26, 3, 3, "#ffd07a")

func _pul_ciz(n: Node2D) -> void:
	# TF7: örste dövülen ejder pulu, kızıl ışığıyla
	if a < 1: return
	var g := 0.65 + 0.35 * sin(t * 6.0)
	if a < 3: n.draw_circle(Vector2(0, -12), 17.0, Color(1.0, 0.18, 0.1, 0.16 * g))
	_r(n, -7, -13, 14, 2, "#e8e0d0")
	for i in (1 if a < 3 else 2):
		var x := -5.0 + i * 6.0
		_r(n, x, -17, 5, 5, "#140c10"); _r(n, x + 1, -16, 3, 3, Color("#5a1a1a").lerp(Color("#ff5a3a"), g if a < 3 else 0.25))

func _alet_ciz(n: Node2D, ad: String, bas_a: int, son_a: int) -> void:
	# örste ya da tezgâhta biten eşya
	if a < bas_a or a > son_a: return
	_ikon(n, ad, -7, -19, 14)
	if fmod(t, 1.8) < 0.35: _yildiz(n, Vector2(5, -17), 0.9)

func _leke_ciz(n: Node2D) -> void:
	# IN4: İnci'nin elindeki leke, dalgalar bitince söner
	if q != "IN4" or a >= 2: return
	var g := 0.6 + 0.4 * sin(t * 4.0)
	n.draw_circle(Vector2(7, -9), 10.0, Color(0.72, 0.3, 1.0, 0.16 * g)); _r(n, 6, -10, 3, 3, Color(0.86, 0.55, 1.0, 0.6 + 0.4 * g))

func _gok_ciz(n: Node2D) -> void:
	# IN7: kazanın içinde gökyüzü
	if a < 2: return
	n.draw_set_transform(Vector2(0, -15), 0.0, Vector2(1.0, 0.4))
	n.draw_circle(Vector2.ZERO, 8.0, Color("#0c0a2a"))
	n.draw_set_transform(Vector2.ZERO)
	for i in 6: _r(n, -6 + (i * 5) % 12, -17 + (i * 3) % 5, 1, 1, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)))
	for i in 7:
		var k := fmod(t * 0.35 + i / 7.0, 1.0)
		_yildiz(n, Vector2(sin(i * 2.4 + t) * (5.0 + 8.0 * k), -18.0 - 36.0 * k), 0.6 * (1.0 - k), Color(0.9, 0.94, 1.0, 1.0 - k))

func _zirh8_ciz(n: Node2D) -> void:
	# KV8: mankende ipek zırh; kakmaya sürülen zehir, sonra ametist
	if giyili() != "": return
	_ikon(n, "Kristal ipek zırh", -8, -21, 16)
	if a == 1:
		for i in 3: _r(n, -5 + i * 4, -15 + fmod(t * 3.0 + i * 2.0, 6.0), 1.6, 3, Color(0.72, 0.4, 1.0, 0.9))
	if a >= 4:
		for i in 4: _r(n, -5 + i * 3, -15 + (i % 2) * 4, 2, 2, "#b468ff"); _r(n, -5 + i * 3, -15 + (i % 2) * 4, 1, 1, "#f0dcff")

func _ip_ciz(n: Node2D) -> void:
	# L4: enkazın yelkeni: bağlanan ipler ve dolan yelken (gemi kurulana kadar)
	var b := 2 if oyun.gorev.bitti("L4") else (mini(a, 2) if q == "L4" else 0)
	if b == 0: return
	var k := 1.0 if oyun.gorev.bitti("L4") else yel_dolu
	k *= 0.85 + 0.15 * sin(t * 1.7)
	n.draw_set_transform(Vector2(0, -0.1), -0.18 + (oyun.enkaz.rotation if oyun.enkaz != null else 0.0))
	if q == "L7":      # Barbaros yelkeni toplar: tahtalar görünür
		_r(n, -24, -9, 34, 4, "#e6dcc4"); _r(n, -24, -6, 34, 1, "#b8ae98")
		for i in 4: _r(n, -20 + i * 8, -9, 1, 4, "#8a58d0")
	elif b >= 2:
		var s := PackedVector2Array([Vector2(-6, -29)])
		for i in 7: s.append(Vector2(-6.0 + sin(i / 6.0 * PI) * (6.0 + 13.0 * k) + i * 1.6, -29.0 + i * 3.6))
		s.append(Vector2(-6, -8))
		n.draw_colored_polygon(s, Color("#e6dcc4"))
		n.draw_polyline(s, Color("#5a4a34"), 1.0)
		for i in 2: n.draw_line(Vector2(-5, -22 + i * 7), Vector2(3.0 + 11.0 * k, -21 + i * 7), Color("#c4b594"), 1.0)
	n.draw_line(Vector2(-7, -29), Vector2(-24, -5), Color("#8a58d0"), 1.4)
	if b >= 2 and q != "L7": n.draw_line(Vector2(4, -8), Vector2(13, -4), Color("#8a58d0"), 1.4)
	n.draw_set_transform(Vector2.ZERO)

func _pruva() -> Vector2:
	return (oyun.enkaz.position if oyun.enkaz != null else yer_of(["denizci", 0, 31])) + Vector2(24.0 if oyun.kuzen.gemi else 17.0, 0)

func fener_yanar() -> bool: return oyun.gorev.bitti("L8") or (q == "L8" and a >= 3)
func _pruva_ciz(n: Node2D) -> void:
	# L8: pruvada fener direği ve sis çanı; fener her gece yanar. Önce enkazda, gemi kurulunca (L5) yeni geminin pruvasında
	var b := roundf(sin(Time.get_ticks_msec() / 1000.0 * 1.6) * 1.5) if oyun.kuzen.gemi else -2.0
	var hep: bool = oyun.gorev.bitti("L8")
	if not hep and a < 1: return
	_r(n, -1, -36 + b, 3, 30, "#2e2030"); _r(n, 0, -36 + b, 1, 30, "#8a78b8"); _r(n, -1, -37 + b, 10, 2, "#2e2030")
	_r(n, 4, -35 + b, 7, 9, "#2a2018"); _r(n, 5, -33 + b, 5, 6, "#5a5a6a" if not fener_yanar() else "#ffd88a")
	if fener_yanar():
		_r(n, 6, -32 + b, 3, 4, "#fff6d0")
		if oyun.zaman.karanlik() > 0.25: n.draw_circle(Vector2(7.5, -30 + b), 12.0, Color(1.0, 0.82, 0.45, 0.15 + 0.03 * sin(t * 6.0)))
	if hep or a >= 2:
		_r(n, -7, -28 + b, 7, 1.4, "#2e2030"); _r(n, -8, -26 + b, 5, 2, "#8fd8e0"); _r(n, -9, -24 + b, 7, 4, "#5aa8c0"); _r(n, -10, -20 + b, 9, 1.6, "#a8f0f0")

func _sis_ciz(n: Node2D) -> void:
	# L8: kıyıya inen sis
	var o: Vector2 = oyun.oyuncu.position - n.position
	for i in 16:
		var x := fmod(i * 83.0 + t * (5.0 + i % 4), 560.0) - 280.0
		var y := -110.0 + fmod(i * 47.0, 230.0) + sin(t * 0.4 + i) * 6.0
		n.draw_set_transform(o + Vector2(x, y), 0.0, Vector2(1.0, 0.24))
		for k in 3: n.draw_circle(Vector2.ZERO, 78.0 - k * 20.0, Color(0.80, 0.84, 0.94, 0.045))
	n.draw_set_transform(Vector2.ZERO)

const LAV := [Vector2(10840, 5672), Vector2(10358, 5680)]      # Mercan'ın yarığı, Turan ile Tufan'ın gölü
var lav_isik: Array = [null, null]
var lav_kab := 0.0           # taşa vurulunca göl daha çok kabarır (TU7)
var yel_dolu := 0.0          # L4: yelkendeki rüzgâr
func _lav_ciz(n: Node2D, i: int) -> void:
	# yarı 40×18: kararmış kabuk, içinde ağır ağır akan lav
	var c := Vector2(0, -18)
	var D: Array = []
	for j in 22:
		var ac := j / 22.0 * TAU
		var r := 1.0 + 0.09 * sin(ac * 3.0 + i * 2.0) + 0.06 * sin(ac * 5.0 + i)
		D.append(Vector2(cos(ac) * 40.0 * r, sin(ac) * 17.0 * r))
	for h in [[1.10, "#171012"], [1.0, "#3e2c2c"], [0.86, "#241416"], [0.80, "#a82c14"], [0.68, "#e85a1e"], [0.42, "#ff9a32"]]:
		var p := PackedVector2Array()
		for v in D: p.append(c + v * float(h[0]) + (Vector2(sin(t * 0.7) * 2.0, 0) if float(h[0]) < 0.5 else Vector2.ZERO))
		n.draw_colored_polygon(p, Color(str(h[1])))
	for j in 7:      # yüzen kabuk parçaları
		var x := fmod(j * 13.0 + t * (1.4 + 0.3 * (j % 3)), 56.0) - 28.0
		var y := sin(j * 2.1) * 8.0
		if (x * x) / 900.0 + (y * y) / 121.0 < 0.9: _r(n, c.x + x, c.y + y, 6 - j % 3, 2, "#5a1a12"); _r(n, c.x + x, c.y + y, 4 - j % 3, 1, "#8a2a16")
	for j in 4 + int(6.0 * lav_kab):      # kabarcıklar
		var k := fmod(t * (0.45 + 0.07 * j) * (1.0 + lav_kab) + j * 0.37, 1.0)
		var p := c + Vector2(sin(j * 4.7) * 24.0, cos(j * 3.1) * 8.0)
		if k < 0.7: n.draw_circle(p, 1.0 + 3.4 * k, Color("#ffc860")); n.draw_circle(p, 0.5 + 2.2 * k, Color("#ff8a2a"))
		else: n.draw_arc(p, 3.0 + 6.0 * (k - 0.7), 0, TAU, 12, Color(1.0, 0.85, 0.5, (1.0 - k) * 2.5), 1.0)
	for j in 6:      # kıyıda taşlar
		var v: Vector2 = D[(j * 4 + 1 + i) % 22] * 1.08
		_r(n, c.x + v.x - 3, c.y + v.y - 3, 7, 5, "#1a1416"); _r(n, c.x + v.x - 2, c.y + v.y - 3, 5, 3, "#5e4e4c"); _r(n, c.x + v.x - 2, c.y + v.y - 3, 4, 1, "#8a7468")

const MANTAR := [Vector2(9956, 7744), Vector2(10044, 7752), Vector2(10124, 7736)]      # NM2: Menekşe'den İnci'ye giden yol
var mantar_isik: Array = [null, null, null]
var pruva_isik: PointLight2D
func mantar_var(i: int) -> bool: return oyun.gorev.bitti("NM2") or (q == "NM2" and a >= 2 + i)
func _mantar_ciz(n: Node2D, i: int) -> void:
	_golge(n, 5.0)
	_r(n, -1, -24, 3, 24, "#2c2038"); _r(n, 0, -24, 1, 24, "#6a5290"); _r(n, -1, -25, 8, 2, "#2c2038")
	var g := 0.8 + 0.2 * sin(t * 2.0 + i)
	if oyun.zaman.karanlik() > 0.25: n.draw_circle(Vector2(5, -17), 12.0, Color(0.5, 1.0, 0.86, 0.14 * g))
	_r(n, 5, -23, 1, 3, "#c8b0e8")
	_r(n, 1, -20, 9, 4, "#1c5a5a"); _r(n, 2, -21, 7, 4, Color("#3ac8b0").lerp(Color("#b8fff0"), g * 0.6)); _r(n, 3, -21, 3, 1, "#f0fffa"); _r(n, 4, -17, 3, 4, "#e8f8ea")
	_r(n, 0, -13, 3, 2, "#f0e8ff"); _r(n, 8, -14, 3, 2, "#d8c8ff")

func _isik_yap(ana: Node2D, p: Vector2, r: float, c: Color) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = oyun.mesale.isik.texture
	l.texture_scale = r / 128.0 * 1.3
	l.color = c
	l.position = p
	l.enabled = false
	ana.add_child(l)
	return l

func _isik_ayar(l: PointLight2D, yan: bool, guc: float) -> void:
	l.enabled = yan and oyun.zaman.karanlik() > 0.25
	if l.enabled: l.energy = guc * oyun.zaman.isik_gucu() * (0.95 + 0.05 * sin(t * 4.3 + l.position.x))

## vadi yolunun mantar fenerleri ve pruvadaki fener: 72 px çevrelerinde mor ışık dokunmaz (zaman.gd)
func fener_isikta(p: Vector2) -> bool:
	if oyun.ada != 1 or iz.is_empty(): return false
	for i in 3: if mantar_var(i) and MANTAR[i].distance_to(p) < 72.0: return true
	return fener_yanar() and iz.pruva.visible and iz.pruva.position.distance_to(p) < 72.0

## görevde ustanın verdiği silah (KU7)
func silah() -> String:
	return str(adim.silah()) if adim != null and adim.has_method("silah") and calisir() and hazir() else ""

# ------------------------------------------------------------------ kalıcı izler: görev bitince de durur
func _iz(ad: String, p: Vector2, ciz: Callable) -> void:
	var n := Node2D.new()
	n.position = p
	n.visible = false
	n.draw.connect(func(): ciz.call(n))
	oyun.nesneler.add_child(n)
	iz[ad] = n

func _izler() -> void:
	_iz("can", yer_of(CAN_YER), _can_ciz)
	_iz("ev", yer_of(EV_YER), _ev_ciz)
	# gece ocağın ışığı camlardan vurur: camlar karanlıktan etkilenmez, önüne yumuşak bir ışık düşer
	cam = Node2D.new()
	var um := CanvasItemMaterial.new(); um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	cam.material = um
	cam.draw.connect(func():
		var c := Color(1.0, 0.80, 0.46).lerp(Color(1.0, 0.70, 0.34), 0.5 + 0.5 * sin(t * 5.3) * sin(t * 3.1))
		for x in CAM_X:
			for k in [Vector2(0, 0), Vector2(4, 0), Vector2(0, 4), Vector2(4, 4)]:
				cam.draw_rect(Rect2(-25 + x[0] + k.x, -49 + CAM_Y[0] + k.y, 3, 3 if k.y == 0.0 else 2), c))
	iz.ev.add_child(cam)
	cam_isik = PointLight2D.new()
	cam_isik.texture = oyun.mesale.isik.texture
	cam_isik.texture_scale = 58.0 / 128.0 * 1.3
	cam_isik.color = Color(1.0, 0.72, 0.42)
	cam_isik.position = Vector2(0, -10)
	cam_isik.enabled = false
	iz.ev.add_child(cam_isik)
	_iz("iskelet", yer_of(EV_YER), _iskelet_ciz)
	if not oyun.ciftlik.kapali: _iz("kumes", yer_of(KUMES_YER), _kumes_ciz)
	var tp := yer_of(TAVSAN_YER)
	_iz("tavsan", tp, func(n: Node2D): _golge(n, 6.0))
	var s := Sprite2D.new()
	s.name = "r"
	s.texture = doku("res://art/canli_tavsan.png")
	s.hframes = 6; s.centered = false; s.offset = Vector2(-10, -24)
	iz.tavsan.add_child(s)
	_iz("isaret", yer_of(ISARET_YER), _isaret_ciz)
	for i in 3: _iz("ocak%d" % i, OCAKLAR[i], _ocak_ciz.bind(i))
	for i in 2:
		_iz("lav%d" % i, LAV[i], _lav_ciz.bind(i))
		lav_isik[i] = _isik_yap(iz["lav%d" % i], Vector2(0, -18), 86.0, Color(1.0, 0.45, 0.18))
	for i in 3:
		_iz("mantar%d" % i, MANTAR[i], _mantar_ciz.bind(i))
		mantar_isik[i] = _isik_yap(iz["mantar%d" % i], Vector2(5, -17), 72.0, Color(0.5, 1.0, 0.88))
	if oyun.enkaz != null:
		_iz("yelken", oyun.enkaz.position + Vector2(0, 0.2), _ip_ciz)
		_iz("pruva", _pruva() + Vector2(0, 0.4), _pruva_ciz)
		pruva_isik = _isik_yap(iz.pruva, Vector2(7, -30), 92.0, Color(1.0, 0.82, 0.55))
	_iz_yenile()

func _iz_var(ad: String) -> bool:
	var G = oyun.gorev
	match ad:
		"can": return G.bitti("D7") or q == "D7"
		"ev": return G.bitti("K8") or q == "K8"
		"iskelet": return G.bitti("K6") and not _iz_var("ev")
		"kumes": return G.bitti("EK7") or q == "EK7"
		"tavsan": return G.bitti("Z6") or (q == "Z6" and bitti_mi())
		"isaret": return G.bitti("T8") or (q == "T8" and a >= 2)
		"ocak0", "ocak1", "ocak2": return true      # görevden önce de sönük durur
		"lav0", "lav1": return true
		"mantar0", "mantar1", "mantar2": return mantar_var(int(ad.right(1)))
		"yelken": return oyun.enkaz.visible and not oyun.kuzen.gemi and (G.bitti("L4") or (q == "L4" and a >= 1))
		"pruva": return oyun.enkaz.visible and (G.bitti("L8") or (q == "L8" and a >= 1))
	return false

const IZ_YARI := {"can": Vector2(3, 3), "ev": Vector2(23, 9), "iskelet": Vector2(15, 7), "kumes": Vector2(8, 5), "lav0": Vector2(41, 18), "lav1": Vector2(41, 18)}
func _iz_yenile() -> void:
	if iz.is_empty(): return
	_ates_esle()
	for ad in iz:
		var n: Node2D = iz[ad]
		var v := _iz_var(ad)
		n.visible = v
		if not IZ_YARI.has(ad) or v == iz_engel.has(ad): continue
		if v:
			var y: Vector2 = IZ_YARI[ad]
			iz_engel[ad] = [n.position + Vector2(0, -y.y), y]
			oyun.esya_engel.append(iz_engel[ad])
			# yeni gelen eşyanın içinde kalan oyuncu önüne çıkar
			var o = oyun.oyuncu
			if absf(o.position.x - n.position.x) < y.x + 6.0 and o.position.y > n.position.y - y.y * 2.0 - 5.0 and o.position.y < n.position.y + 6.0:
				o.position.y = n.position.y + 9.0
		else:
			oyun.esya_engel.erase(iz_engel[ad])
			iz_engel.erase(ad)

func _iz_tik(dt: float) -> void:
	iz_t -= dt
	if iz_t <= 0.0:
		iz_t = 0.5
		_iz_yenile()
		if not kalan.is_empty(): _kalan_sil(false)
	can_sal = maxf(0.0, can_sal - dt * 0.45)
	yel = maxf(0.0, yel - dt * 0.6)
	lav_kab = maxf(0.0, lav_kab - dt * 0.3)
	var P: Vector2 = oyun.oyuncu.position
	for ad in iz:
		var n: Node2D = iz[ad]
		if not n.visible or n.position.distance_to(P) > 460.0: continue
		if ad == "ev":
			var kr: float = oyun.zaman.karanlik()
			cam.visible = ocak_yanar() and kr > 0.25
			cam_isik.enabled = cam.visible
			if cam.visible:
				cam.queue_redraw()
				cam_isik.energy = 0.62 * oyun.zaman.isik_gucu() * (0.94 + 0.06 * sin(t * 5.3) * sin(t * 3.1))
		if ad == "tavsan": _tavsan_tik(n, dt)
		if ad.begins_with("lav"): _isik_ayar(lav_isik[int(ad.right(1))], true, 0.7 + 0.3 * lav_kab)
		if ad.begins_with("mantar"): _isik_ayar(mantar_isik[int(ad.right(1))], true, 0.75)
		if ad == "pruva": n.position = _pruva() + Vector2(0, 0.4)      # gemiyle birlikte
		if ad == "pruva": _isik_ayar(pruva_isik, fener_yanar(), 0.85)
		n.queue_redraw()
	for n in esyalar:
		if is_instance_valid(n): n.queue_redraw()

func ocak_yanar() -> bool:
	return oyun.gorev.bitti("K8") or (q == "K8" and a >= 4)

func _can_asili() -> bool:
	return oyun.gorev.bitti("D7") or (q == "D7" and a >= 3)

func _can_yakin() -> bool:
	return iz.has("can") and _can_asili() and iz.can.position.distance_to(oyun.oyuncu.position + Vector2(0, -4)) < YAKIN

## çan: uzaklaştıkça kısılır
func can_cal() -> void:
	if not iz.has("can"): return
	can_sal = 1.0
	var d: float = iz.can.position.distance_to(oyun.oyuncu.position)
	oyun.ses.dosya("muzik/bell_76", clampf(1.0 - d / 820.0, 0.12, 1.0), 0.42)
	if d < 460.0:
		for i in 6: oyun.parca(iz.can.position + Vector2(6, -22), Vector2.from_angle(i / 6.0 * TAU) * 22.0, 0.5, Color("#ffe6a0"))

func _can_ciz(n: Node2D) -> void:
	_golge(n, 7.0)
	_r(n, -2, -34, 4, 34, "#5a3d22"); _r(n, -2, -34, 1, 34, "#7a5632"); _r(n, -3, -2, 6, 3, "#4a3018")
	_r(n, -2, -34, 14, 3, "#6a4828"); _r(n, 8, -31, 1, 3, "#8a8a90")
	if not _can_asili(): return
	var s := sin(t * 7.0) * 0.5 * can_sal
	n.draw_set_transform(Vector2(8.5, -28), s)
	_r(n, -3, 0, 7, 2, "#e8b45a"); _r(n, -4, 2, 9, 7, "#c8843a"); _r(n, -5, 9, 11, 2, "#e8a850"); _r(n, -3, 2, 2, 7, "#f2cc80"); _r(n, 4, 2, 1, 7, "#8a5422"); _r(n, 0, 11, 2, 2, "#5a3a1a")
	n.draw_set_transform(Vector2.ZERO)

func _ev_ciz(n: Node2D) -> void:
	_golge(n, 26.0)
	n.draw_texture(doku("res://art/yapilar/yapi_tas_ev.png"), Vector2(-25, -49))
	if ocak_yanar(): duman_ciz(n, Vector2(15, -51), 7, 26.0, 0.5)
	if cam.visible: return
	var c := Color(0.35, 0.45, 0.6, 0.85) if not oyun.zaman.gece_mi() else Color(0.07, 0.08, 0.14, 0.93)
	for x in CAM_X: n.draw_rect(Rect2(-25 + x[0], -49 + CAM_Y[0], x[1], CAM_Y[1]), c)

const CAM_X := [[8, 7], [35, 7]]       # taş evin camları (resimdeki yeri)
const CAM_Y := [29, 6]

func _iskelet_ciz(n: Node2D) -> void:
	_golge(n, 18.0)
	n.draw_texture(doku("res://art/yapilar/yapi_kulube_iskeleti.png"), Vector2(-17, -33))

func _kumes_ciz(n: Node2D) -> void:
	_golge(n, 9.0)
	n.draw_texture(doku("res://art/yan/nes_coop.png"), Vector2(-8, -18))

## merhemli tavşan kazanın yanında yaşar: arada bir hoplar
func tavsan_gel(p: Vector2) -> void:
	tav.p = p; tav.h = p; tav.t = 1.0; tav.z = 0.1

func _tavsan_tik(n: Node2D, dt: float) -> void:
	var ev := yer_of(TAVSAN_YER)
	if tav.p == Vector2.INF: tavsan_gel(ev)
	var s: Sprite2D = n.get_node("r")
	if float(tav.t) < 1.0:
		tav.t = minf(1.0, float(tav.t) + dt / 0.32)
		n.position = tav.p.lerp(tav.h, tav.t)
		s.position.y = -sin(float(tav.t) * PI) * 5.0
		s.frame = 2 if float(tav.t) < 0.5 else 3
		if float(tav.t) >= 1.0: tav.p = tav.h; tav.z = (0.12 if tav.p.distance_to(ev) > 20.0 else 1.4 + randf() * 3.0)
		return
	s.frame = 0; s.position.y = 0.0
	n.position = tav.p
	tav.z -= dt
	if float(tav.z) > 0.0: return
	var hd: Vector2 = tav.p + (ev - tav.p).limit_length(16.0) if tav.p.distance_to(ev) > 20.0 else ev + Vector2.from_angle(randf() * TAU) * Vector2(14, 8)
	if oyun.engel(hd, 3.0) and tav.p.distance_to(ev) <= 20.0:
		tav.z = 0.4
		return
	tav.h = hd; tav.t = 0.0
	s.flip_h = hd.x < tav.p.x
	s.offset.x = -10.0 if not s.flip_h else -11.0

# ------------------------------------------------------------------ kayıt: adım ve kullanılan malzeme; arama ve bekleme adımları yüklenince baştan başlar
var _ham := {}
## denetim (web derlemesi): ?istest=K8.3 → K8, ilk üç adımı yapılmış ve malzemesi çantada açılır; K8.bitti → bitmiş hâli.
## Sayfa açıkken konsola window.istest = "Y2.0@X,Y,SAAT" yazılırsa oyunu yeniden yüklemeden o göreve, yere ve saate geçer.
func onizle(adres: String) -> void:
	await get_tree().create_timer(4.0).timeout
	var s := adres.get_slice("istest=", 1).get_slice("&", 0)
	while true:
		_onizle_kur(s)
		var y := s
		while y == s or y == "":
			await get_tree().create_timer(0.3).timeout
			y = str(JavaScriptBridge.eval("window.istest || ''"))
		s = y

## olay sahnesi: window.istest = "olay.boss2" (mağara 0–5), "olay.kopru", "olay.dag", "olay.gemi", "olay.teslim"
func _onizle_olay(k: String) -> void:
	var P = oyun.oyuncu
	oyun.konusma.visible = false
	if k.begins_with("boss"):
		var m = oyun.magara
		oyun.env.ekle("Meşale")
		oyun.mesale.ts = "Meşale"; oyun.mesale.yaniyor = true
		m.cur = m.MAGS[int(k.substr(4))]
		m._gir()
		m.kaya_durum = 1
		P.position = m.kaya.position + Vector2(0, 26)
		await get_tree().create_timer(2.0).timeout
		m._boss_cagir()
		return
	if k == "kopru":
		oyun.env.ekle("Odun", 25)
		P.position = Vector2(oyun.kopru.ana().x0 * oyun.T - 14, oyun.kopru.ana().cy)
		await get_tree().create_timer(2.0).timeout
		oyun.kopru._onar(oyun.kopru.ana())
	elif k == "dag":
		oyun.env.ekle("Kaya patlatıcı", 2)
		P.position = Vector2(oyun.gecit.x0 * oyun.T - 14, oyun.gecit.cy)
		await get_tree().create_timer(2.0).timeout
		oyun.gecit._patlat()
	elif k == "gemi":
		oyun.gorev.aktif = oyun.gorev.QI["L5"]
		oyun.el_yapimi.bilinen["Gemi"] = true
		for x in oyun.el_yapimi.R["Gemi"].i: oyun.env.ekle(str(x[0]), int(x[1]))
		P.position = oyun.enkaz.position + Vector2(0, -20)
		await get_tree().create_timer(2.0).timeout
		if oyun.kuzen.enkaz_f(): oyun.konusma._onay_kapat(true)
	elif k == "teslim":
		var g: Dictionary = oyun.gorev.QI["Z4"]
		var n = oyun.gorev.kisi(g.g)
		P.position = n.position + Vector2(14, 22)
		await get_tree().create_timer(2.0).timeout
		oyun.sahne.tesekkur(n, str(g.thx), "+70 Vio, +45 XP")

func _onizle_kur(s: String) -> void:
	if s.begins_with("olay."):
		_onizle_olay(s.substr(5))
		return
	var G = oyun.gorev
	var is_ := s.get_slice("@", 0)
	var id := is_.get_slice(".", 0)
	var g: Dictionary = G.QI[id]
	if G.aktif != null: vazgec()
	G.aktif = null
	basla("")
	if s.contains("@"):
		var L := s.get_slice("@", 1).split(",")
		if float(L[0]) > 99.0: oyun.oyuncu.position = Vector2(float(L[0]), float(L[1]))
		if L.size() > 2: oyun.zaman.dk = float(L[2])
	for x in G.Q:
		if x.g != g.g: continue
		if x.id == id: break
		if not G.bitti(x.id): G.bitenler.append(x.id)
	if id.begins_with("EK"): oyun.ciftlik.st = "home"
	if g.g == "denizci": oyun.el_yapimi.bilinen["Gemi"] = true
	if id.begins_with("G"): oyun.poyraz.ph = maxi(oyun.poyraz.ph, 1)
	if is_.ends_with(".bitti"):
		G.bitenler.append(id)
		_iz_yenile()
		return
	G._baslat(g, g.g, true)
	oyun.konusma.visible = false
	for p in g.p:
		if p[0] == "b":
			var n: String = G.grup(p[1])[0]
			oyun.env.gorulen[n] = true
			oyun.env.inv[n] = int(p[2])
	for x in adimlar(): if x.has("ot"): oyun.env.inv[str(x.ot)] = 5
	for i in (int(is_.get_slice(".", 1)) if is_.contains(".") else 0):
		harca(adimlar()[a].get("kul", {}))
		_adim_sil()
		a += 1
		_adim_kur()
	_iz_yenile()
	G._kart()
	print("ISTEST ", s, " adım ", a)
	var sira := int(float(s.get_slice("@", 1).get_slice(",", 0))) if s.contains("@") else 999
	if sira > 99: return
	# "@0,…": işin en yakın bitkisinin ya da hayvanının yanına; "@1,…", "@2,…": sıradaki
	await get_tree().create_timer(1.0).timeout
	var en := Vector2.INF
	var P: Vector2 = oyun.oyuncu.position
	for n in oyun.balik.gece_dugum + oyun.dugumler:
		if n.ad == str(adim.D.get("k", "")) and n.canli and n.position.distance_to(P) < en.distance_to(P): en = n.position
	if en == Vector2.INF and adim.get("L") is Array and sira < adim.L.size(): en = adim.L[sira].p if adim.L[sira] is Dictionary else adim.L[sira].position
	if en == Vector2.INF and adim.get("N") is Array and sira < adim.N.size(): en = adim.N[sira]
	if en == Vector2.INF and adim.get("ag") is Vector2: en = adim.ag + Vector2(-20, 72)
	if en == Vector2.INF and adim.get("h") != null and adim.h.get("p") is Vector2: en = adim.h.p + Vector2(40, 30)
	if en != Vector2.INF: oyun.oyuncu.position = en + Vector2(26, 6)

func kayit() -> Dictionary:
	if oyun.ada != 1: return _ham
	return {q = q, a = a, kul = kul, geri = geri, say = say, yer = yer}

func yukle(d: Dictionary) -> void:
	_ham = d
	_sifirla()
	_kalan_sil(true)
	for k in donen.duplicate(): evde(k)
	yer = {}
	tav.p = Vector2.INF
	for k in d.get("yer", {}): yer[k] = d.yer[k]
	var g = oyun.gorev.aktif
	if g != null and V.has(str(g.id)):
		q = str(g.id)
		if str(d.get("q", "")) == q:
			a = clampi(int(d.get("a", 0)), 0, adimlar().size())
			for k in d.get("kul", {}): kul[k] = int(d.kul[k])
			for k in d.get("geri", {}): geri[k] = int(d.geri[k])
			for k in d.get("say", {}): say[k] = int(d.say[k])
		if oyun.ada == 1:
			_adim_kur()
			_esya_kur()
	_iz_yenile()
