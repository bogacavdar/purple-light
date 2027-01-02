## Nazlı'nın pazarı (web market; belge: Sistemler › Ekonomi, ACT 1 › Pazarcı Nazlı).
## Sat: silah, zırh, takı ve aletler dışında her şey (fiyat sabit, çok satmak düşürmez); miktar kutusu, Sat, Hepsi; tarifte kullanılan
## malzeme satılırken "Emin misin?" (bu oturumda o malzeme için bir daha sorma). Üç toplu satış: hepsini sat · kazandaki açık tariflere
## yeteni bırak · bütün tariflere yeteni bırak (ara parçalar da sayılır). Satın al: eline bir kez geçmiş doğal malzemeler ve tarifini
## öğrendiğin eşyalar, 1'li ya da 10'lu. Yetenekler gelince satış çarpanı (en çok 2,3) eklenecek.
extends Node

var oyun
var env
var ey
var P: Dictionary
var pencere: PanelContainer
var sekme := "sat"
var liste: VBoxContainer
var ust: HBoxContainer
var toplu: HBoxContainer
var C := {}
var vio: Label
var ara: LineEdit
var adetler := {}       # satırdaki − n + sayısı, satıştan sonra da kalır
var sorma := {}

func kur(o) -> void:
	oyun = o
	env = o.env
	ey = o.el_yapimi
	P = o._json("res://data/pazar.json")
	pencere = PanelContainer.new()
	pencere.visible = false
	oyun.hud.add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "pazar", "", func(): pencere.visible = false, Vector2(740, 620))
	Pencere.perde(pencere, oyun)
	var v: VBoxContainer = C.v
	vio = Pencere.etiket("", Pencere.k(18, 15), Color("#d8b0ff"))
	C.arac.add_child(vio)
	ust = Pencere.sekme_yeri(v)
	toplu = HBoxContainer.new()
	toplu.add_theme_constant_override("separation", 8)
	v.add_child(toplu)
	ara = Pencere.arama(func(_t): _liste(), "Eşya ara…")
	v.add_child(ara)
	liste = Pencere.kayan(v)

var baslik_ad := "Pazarcı Nazlı"

func ac(s := "sat", ad := "") -> void:
	sekme = s
	baslik_ad = ad if ad != "" else "Pazarcı Nazlı"
	pencere.visible = true
	ciz()

func _process(_d: float) -> void:
	if pencere.visible and (Input.is_action_just_pressed("ui_cancel") or oyun.oyuncu.yuruyor):
		pencere.visible = false

func _input(e: InputEvent) -> void:
	if pencere.visible and not oyun.konusma.visible and e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and not pencere.get_global_rect().has_point(e.position):
		pencere.visible = false
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ fiyat ve kurallar
func taban(n: String) -> float:
	return float(P.esya[n].f) if P.esya.has(n) else 0.0

## satış bonusu yalnız toplanan ve avlanan eşyaya işler: Usta tüccar I/II (+%50/+%60), "hepsini sat"ta Toptancı +%5; hepsi birlikte en çok 2,3 kat.
## Tarifle yapılan eşya düz fiyatına satılır (belge Sistemler › Ekonomi)
func fiyat(n: String, toplu := false) -> float:
	if ey.R.has(n) and not oyun.sakin(): return taban(n)      # Hikâye modu eskisi gibi
	var m: float = 1.0 + (0.6 if oyun.sk("E2") else (0.5 if oyun.sk("E1") else 0.0)) + (0.05 if toplu and oyun.sk("T4") else 0.0) + (oyun.kesif.satis_ek(n) if oyun.kesif != null else 0.0)
	return taban(n) * minf(2.3, m * oyun.stat("trade"))

## Şanslı müşteri: her satışta %5 (II'de %12) ihtimalle çift ödeme
func _sans(tutar: int) -> int:
	if oyun.sk("T3") and randf() < 0.05 + (0.07 if oyun.sk("T8") else 0.0):
		env.mesaj("Şanslı müşteri: çift ödedi!")
		return tutar * 2
	return tutar

func satilir(n: String) -> bool:
	return P.esya.has(n) and int(P.esya[n].s) == 1 and fiyat(n) > 0.0

func toptan(n: String) -> bool:
	return satilir(n) and int(P.esya[n].t) == 1 and not env.kemer.has(n)

## bu malzemeyi kullanan, bildiğin ya da kazanda açık tarifler
func kullanan(n: String) -> Array:
	var out := []
	for r in ey.R:
		var x: Dictionary = ey.R[r]
		var var_ := false
		for p in x.i:
			if str(p[0]) == n: var_ = true
		if var_ and (ey.bilinen.has(r) or oyun.istasyon._acik(r)): out.append(r)
	return out

# ------------------------------------------------------------------ satış
func sat(n: String, q: int, sor := true) -> void:
	q = mini(q, env.adet(n))
	if q < 1 or not satilir(n): return
	if sor and not sorma.has(n) and not (oyun.ogr.acik() and oyun.ogr.get("tz") == 10 and n == "Keskin taş"):      # dersin istediği satış sorulmaz
		var k := kullanan(n)
		if not k.is_empty():
			oyun.konusma.ac("Pazarcı Nazlı", null, "[b]Emin misin?[/b] %s şu tariflerde kullanılıyor: %s" % [n, ", ".join(k.slice(0, 6)) + ("…" if k.size() > 6 else "")],
				[{t = "Evet, sat", f = func(): sat(n, q, false)}, {t = "Bu malzeme için bir daha sorma", f = func():
					sorma[n] = true
					sat(n, q, false)}, {t = "Vazgeç", pri = true, kapat = true}])
			return
	var tutar := int(round(fiyat(n, q == env.adet(n) and q > 1) * q))
	if not ey.R.has(n): tutar = _sans(tutar)
	env.eksilt(n, q)
	env.vio_ekle(tutar)
	oyun.gorev.qc_ekle("sold", tutar)
	env.mesaj("%d %s satıldı · +%d Vio" % [q, n, tutar])
	oyun.ogr.satti([n])
	ciz()

## üç toplu satış: 0 hepsini · 1 kazandaki açık tariflere yeteni bırak · 2 bütün tariflere yeteni bırak
func _ayrilan(tur: int) -> Dictionary:
	var gerek := {}
	if tur == 0: return gerek
	for r in ey.R:
		if ey.bilinen.has(r): continue
		if tur == 1 and not oyun.istasyon._acik(r): continue
		_ihtiyac(r, 1, gerek, 0)
	return gerek

func _ihtiyac(r: String, kat: int, gerek: Dictionary, d: int) -> void:
	if d > 6 or not ey.R.has(r): return
	for p in ey.R[r].i:
		var m := str(p[0]); var q := int(p[1]) * kat
		gerek[m] = int(gerek.get(m, 0)) + q
		if ey.R.has(m) and not ey.R[m].place:
			var eks := maxi(0, q - env.adet(m))
			if eks > 0: _ihtiyac(m, eks, gerek, d + 1)

func toplu_liste(tur: int) -> Dictionary:
	var g := _ayrilan(tur)
	var out := {}
	for n in env.inv:
		if not toptan(n): continue
		var fazla: int = env.adet(n) - int(g.get(n, 0))
		if fazla > 0: out[n] = fazla
	return out

func toplu_sat(tur: int) -> void:
	var L := toplu_liste(tur)
	if L.is_empty():
		env.mesaj("Tariflerin ihtiyacından fazla satılık bir şeyin yok." if tur > 0 else "Satılık bir şeyin yok.", true)
		return
	var tutar := 0
	var ham := 0      # çift ödeme yalnız toplanan ve avlanan eşyaya işler
	for n in L:
		var t := int(round(fiyat(n, true) * L[n]))
		if ey.R.has(n): tutar += t
		else: ham += t
		env.eksilt(n, L[n])
	if ham > 0: tutar += _sans(ham)
	env.vio_ekle(tutar)
	oyun.gorev.qc_ekle("sold", tutar)
	env.mesaj("%d çeşit%s satıldı · +%d Vio" % [L.size(), "in fazlası" if tur > 0 else "", tutar])
	oyun.ogr.satti(L.keys())
	ciz()

# ------------------------------------------------------------------ satın alma
func alinabilir() -> Array:
	var L := []
	for n in P.esya:
		var e: Dictionary = P.esya[n]
		if int(e.a) <= 0: continue
		if int(e.h) == 1 and (env.gorulen.has(n)): L.append(n)
		elif int(e.y) == 1 and ey.bilinen.has(n): L.append(n)
	L.sort_custom(func(a, b): return [int(P.esya[a].a), a] < [int(P.esya[b].a), b])
	return L

func al(n: String, q: int) -> void:
	var c: int = int(P.esya[n].a) * q
	if env.vio < c:
		env.mesaj("%d Vio daha gerekli" % (c - env.vio), true)
		return
	env.vio_ekle(-c)
	env.ekle(n, q)
	env.mesaj("%d %s satın alındı · %d Vio" % [q, n, c])
	ciz()

# ------------------------------------------------------------------ çizim
const TOPLU := [["Hepsini sat", "Aletler, zırhlar ve eşyalar hariç hepsini satar"], ["Fazlasını sat", "Kazandaki açık tariflere yeteni sende bırakır"], ["Gerekmeyeni sat", "Bütün tariflere yeteni sende bırakır"]]

func ciz() -> void:
	C.baslik.text = baslik_ad
	C.sayac.text = ""
	vio.text = "%s Vio" % Pencere.binlik(env.vio)
	Pencere.sekmeler(ust, [["sat", "Sat"], ["al", "Satın al"]], sekme, func(k): ara.text = ""; ac(k); liste.get_meta("kayan").scroll_vertical = 0)
	Pencere.temizle(toplu)
	toplu.visible = sekme == "sat"
	if sekme == "sat":
		for i in 3:
			var L := toplu_liste(i)
			var tt := 0
			for n in L: tt += int(round(fiyat(n, true) * L[n]))
			var b := Pencere.dugme("%s\n+%s Vio" % [TOPLU[i][0], Pencere.binlik(tt)], toplu_sat.bind(i) if i > 0 else Callable())
			if i == 0:      # bütün malzeme gider: ikinci basışta satar
				var sor := [false]
				var eski := b.text
				b.pressed.connect(func():
					if sor[0] or toplu_liste(0).is_empty(): toplu_sat(0); return
					sor[0] = true
					b.text = "Emin misin?\n" + eski.get_slice("\n", 1)
					Pencere.secim(b, true)
					await get_tree().create_timer(4.0).timeout
					if is_instance_valid(b) and sor[0]: ciz())
			b.tooltip_text = TOPLU[i][1]
			b.disabled = L.is_empty()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y = Pencere.k(56, 42)
			b.add_theme_font_size_override("font_size", int(Pencere.k(15, 13)))
			b.add_theme_constant_override("line_spacing", 0)
			toplu.add_child(b)
	_liste()

func _liste() -> void:
	Pencere.liste_bos(liste)
	var L := []
	if sekme == "sat":
		for n in env.inv:
			if satilir(n) and env.adet(n) > 0: L.append(n)
		L.sort_custom(func(a, b): return [-fiyat(a) * env.adet(a), a] < [-fiyat(b) * env.adet(b), b])
		if oyun.ogr.tz in [9, 10] and L.has("Keskin taş"):      # dersin istediği eşya en üstte
			L.erase("Keskin taş"); L.push_front("Keskin taş")
	else: L = alinabilir()
	ara.visible = L.size() > 8 or ara.text != ""
	if L.is_empty():
		liste.add_child(Pencere.bos(env.ikon_al("Odun"), "Satılık bir şeyin yok.\nTopladığın her malzemeyi burada satabilirsin." if sekme == "sat" else "Burada yalnızca daha önce eline geçmiş doğal malzemeler ve tarifini öğrendiğin eşyalar satılır."))
		return
	var S := L.filter(func(n): return Pencere.uyar(n, ara.text))
	if S.is_empty(): liste.add_child(Pencere.bos(null, "Bu aramaya uyan eşya yok."))
	Pencere.parcali(liste, S, _sat_satir if sekme == "sat" else _al_satir)

func _sat_satir(n: String) -> Control:
	var var_: int = env.adet(n)
	var k := kullanan(n)
	var q := clampi(int(adetler.get(n, 1)), 1, var_)
	var ad := Pencere.adet(var_, func(x): adetler[n] = x, q)
	var h := Pencere.dugme("Hepsi", func(): sat(n, env.adet(n)), "", Pencere.k(76, 58))
	h.tooltip_text = "%d tane · %d Vio" % [var_, int(round(fiyat(n, var_ > 1) * var_))]
	var s := Pencere.dugme("Sat", func(): sat(n, mini(int(ad.get_meta("n")), env.adet(n))), "", Pencere.k(64, 48))
	var r := Pencere.satir(env.ikon_al(n), "%s ×%d" % [n, var_], ("%d tarifte kullanılıyor" % k.size()) if not k.is_empty() else "", [Pencere.sayi(_fy(fiyat(n)), Color("#d8b0ff"), Pencere.k(84, 62)), ad, s, h])
	if not k.is_empty(): r.tooltip_text = ", ".join(k.slice(0, 12)) + ("…" if k.size() > 12 else "")
	return r

func _al_satir(n: String) -> Control:
	var p: int = int(P.esya[n].a)
	var D := [Pencere.sayi("%d Vio" % p, Color("#d8b0ff"), Pencere.k(84, 62))]
	for q in [1, 10]:
		var b := Pencere.dugme("%d al" % q, al.bind(n, q), "", Pencere.k(76, 58))
		b.disabled = env.vio < p * q
		b.tooltip_text = "%d Vio" % (p * q)
		D.append(b)
	return Pencere.satir(env.ikon_al(n), n, "Sende %d" % env.adet(n), D)

func _fy(v: float) -> String:
	return ("%d Vio" % int(v)) if is_equal_approx(v, roundf(v)) else ("%.1f Vio" % v).replace(".", ",")
