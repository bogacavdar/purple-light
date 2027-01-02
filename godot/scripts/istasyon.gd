## Zümrüt'ün kazanı ve örsler (web brew): kazan yalnızca öğretir: malzemeler kazana gider, tarif kitaba yazılır (+12 XP), bir şey çıkmaz.
## Örste (Dursun: alet ve silah, Durmuş: zırh) öğrenilmiş bir tarif malzemeler ve işçilik (Vio) karşılığı dövülür.
## Kazanda görünen tarifler (web isOpen, Normal): bütün malzemelerini (ve aletlerini) en az bir kez görmüş olduğun, henüz öğrenmediğin tarifler.
extends Node

var oyun
var env
var ey                 # el_yapimi.gd (tarif tablosu ve bilinenler)
var pencere: PanelContainer
var sag_pen: Control
var liste: VBoxContainer
var ayrinti: VBoxContainer
var baslik: Label
var kip := "kazan"     # "kazan" · "smith" · "durmus"
var secili := ""

func kur(o) -> void:
	oyun = o
	env = o.env
	ey = o.el_yapimi
	_arayuz()

var kazan_sahibi := ""   # kuzen cadının kazanında açıldıysa onun kısa adı

func ac(k: String, sahip := "") -> void:
	kip = k
	kazan_sahibi = sahip
	secili = ""
	suz_malz = ""; suz_hazir = false; ara.text = ""
	pencere.visible = true
	ciz()
	liste.get_meta("kayan").scroll_vertical = 0

func _process(_d: float) -> void:
	if pencere.visible and (Input.is_action_just_pressed("ui_cancel") or oyun.oyuncu.yuruyor):
		pencere.visible = false

## pencerenin dışına basmak kapatır (Boğaç, 3 Kasım 2026)
func _input(e: InputEvent) -> void:
	if pencere.visible and e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and not pencere.get_global_rect().has_point(e.position):
		pencere.visible = false
		get_viewport().set_input_as_handled()

func sec(r: String) -> void:
	secili = r
	ciz()

func _acik(r: String) -> bool:
	if ey.verilen.has(r): return true
	var x: Dictionary = ey.R[r]
	for p in x.i:
		if not env.gorulen.has(str(p[0])) and not ey.bilinen.has(str(p[0])):
			return false
	for t in x.t:
		if not env.gorulen.has(str(t)) and not ey.bilinen.has(str(t)):
			return false
	return true

func _adlar() -> Array:
	var out := []
	for r in ey.R:
		if kip == "kazan":
			if not ey.bilinen.has(r) and _acik(r):
				out.append(r)
		else:
			if ey.R[r].forged and ey.bilinen.has(r) and _dover(kip, r):
				out.append(r)
	out.sort_custom(func(a, b): return [ey.kat_sira[ey.R[a].c], a] < [ey.kat_sira[ey.R[b].c], b])
	return out

## web tierOf/smithOf: silahçı silah ve aleti, zırhçı zırhı; kendi kademesine kadar döver
func _dover(k: String, r: String) -> bool:
	var u: Dictionary = oyun.usta_bilgi(k)
	if u.is_empty(): return false
	var zirh: bool = oyun.zirh_set.has(r)
	if zirh != (u.rol == "a"): return false
	return int(oyun.kademe.get(r, 0)) <= int(u.b)

## dövemediği bilinen tarifler ve kimin dövebileceği (web fnote184)
func _dovemez_notu() -> String:
	var u: Dictionary = oyun.usta_bilgi(kip)
	if u.is_empty(): return ""
	var by := {}
	for r in ey.R:
		if not ey.R[r].forged or not ey.bilinen.has(r): continue
		if oyun.zirh_set.has(r) != (u.rol == "a"): continue
		var t := int(oyun.kademe.get(r, 0))
		if t <= int(u.b): continue
		var kim: String = oyun.usta_adi(u.rol, t)
		if not by.has(kim): by[kim] = []
		by[kim].append(r)
	if by.is_empty(): return ""
	var a := []
	for kim in by: a.append("%s → [b]%s[/b]" % [", ".join(by[kim]), kim])
	return "[b]%s[/b] bunları dövemez: %s" % [u.ad, " · ".join(a)]

## öğreticinin baltasından işçilik alınmaz: o ana kadar yalnız 3 Vio kazanılmıştır (belge ACT 1 › Yeni mekanik dersleri)
func iscilik(r: String) -> int:
	if oyun.ogr.tz == 13 and r == "Taş balta": return 0
	return int(ceil(float(env.G.iscilik.get(r, 0)) * (0.7 if oyun.sk("Z6") else (0.85 if oyun.sk("Z4") else 1.0))))      # Değerli işçilik I/II

func _islem() -> void:
	var r := secili
	var m: String = ey.eksik(r)
	if m != "":
		env.mesaj("Eksik: " + m, true)
		return
	if kip == "kazan":
		if r != "Gemi":      # geminin malzemesi yalnız enkazda harcanır (belge ACT 1 › L5)
			for p in ey.R[r].i:
				env.eksilt(str(p[0]), int(p[1]))
		ey.bilinen[r] = true
		if oyun.ses != null: oyun.ses.cal("found")
		env.xp_ekle(int(env.G.ogrenXP) + (10 if oyun.sk("Z8") else 0))
		oyun.ogr.ogrendi(r)
		var x: Dictionary = ey.R[r]
		var nerde := "Malzemeler sende kaldı; gemi kurulurken lazım olacak, sakla." if r == "Gemi" else "Malzemelerini topla, Usta Sinan kurar." if x.place else ("Malzemelerini topla, örste dövülür." if x.forged else ("Malzemelerini topla, bir ateşin başında (F) pişirirsin." if oyun.kamp != null and oyun.kamp.ates_mi(r) else "Malzemelerin olduğunda Tab ile yaparsın."))
		if oyun.duyuru != null: oyun.duyuru.duyur(r, "Yeni tarif öğrendin")
		env.mesaj(nerde)
	else:
		var fee := iscilik(r)
		if env.vio < fee:
			env.mesaj("İşçilik %d Vio; %d Vio eksik." % [fee, fee - env.vio], true)
			return
		for p in ey.R[r].i:
			env.eksilt(str(p[0]), int(p[1]))
		env.vio_ekle(-fee)
		env.ekle(r)
		if oyun.ist != null: oyun.ist.yapilan += 1
		if oyun.ses != null: oyun.ses.cal("clank")
		oyun.gorev.dovulen[r] = true
		oyun.ogr.dovuldu(r)
		var geri: String = ey.tutumlu(ey.R[r].i)
		env.mesaj("Dövüldü: %s · işçilik %d Vio%s" % [r, fee, " · 1 %s geri geldi" % geri if geri != "" else ""])
	secili = ""
	ciz()

# ------------------------------------------------------------------ arayüz (ortak kalıp: pencere.gd)
var C := {}
var canta: HBoxContainer      # kazanda: çantandaki malzemeler
var canta_k: VBoxContainer
var ara: LineEdit
var hazir_d: Button
var ayrinti_alt: VBoxContainer
var suz_hazir := false
var suz_malz := ""            # yalnızca bu malzemeyi kullanan tarifler
var satirlar := {}

func _kapat() -> void:
	pencere.visible = false

func _arayuz() -> void:
	pencere = PanelContainer.new()
	pencere.visible = false
	oyun.hud.add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "kazan", "", _kapat, Vector2(940, 600))
	Pencere.perde(pencere, oyun)
	baslik = C.baslik
	var v: VBoxContainer = C.v
	var S := Pencere.iki_sutun(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	ara = Pencere.arama(func(_t): _liste(), "Tarif ara…")
	h.add_child(ara)
	hazir_d = Pencere.dugme("", func(): suz_hazir = not suz_hazir; _liste())
	h.add_child(hazir_d)
	S[0].add_child(h)
	liste = Pencere.kayan(S[0])
	ayrinti = Pencere.kayan(S[1], 6)
	sag_pen = S[2]
	ayrinti_alt = VBoxContainer.new()
	S[1].add_child(ayrinti_alt)
	canta_k = VBoxContainer.new()
	canta_k.add_theme_constant_override("separation", 2)
	if not Pencere.tel: canta_k.add_child(Pencere.etiket("Çantandaki malzemeler · birine bas, onu kullanan tarifler kalsın", 14, Pencere.SOLUK))
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canta = HBoxContainer.new()
	canta.add_theme_constant_override("separation", 4)
	sc.add_child(canta)
	canta_k.add_child(sc)
	v.add_child(canta_k)

func _canta_ciz() -> void:
	Pencere.temizle(canta)
	var L := []
	if kip == "kazan" and kazan_sahibi == "" and oyun.ada == 1:
		for n in env.inv:
			if int(env.inv[n]) <= 0 or oyun.kusanma.esya.has(n) or oyun.kusanma.silah.has(n) or oyun.toplama_veri.tools.has(n): continue
			L.append(n)
	canta_k.visible = not L.is_empty()
	L.sort()
	var boy := Pencere.k(44, 36)
	for n in L:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s ×%d" % [n, int(env.inv[n])]
		b.custom_minimum_size = Vector2(boy, boy)
		Pencere.satir_sec(b, n == suz_malz)
		var i := Pencere.ikon(env.ikon_al(n), boy - 14.0)
		b.add_child(i)
		i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		var a := Pencere.etiket(str(int(env.inv[n])), Pencere.k(12, 10))
		a.add_theme_color_override("font_outline_color", Color.BLACK)
		a.add_theme_constant_override("outline_size", 4)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(a)
		a.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 3)
		a.grow_horizontal = Control.GROW_DIRECTION_BEGIN; a.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.pressed.connect(_malzeme_bas.bind(n))
		canta.add_child(b)

func _malzeme_bas(ad: String) -> void:
	if oyun.gizli.copluk(ad):
		oyun.gizli.cop_at(ad)
		if pencere.visible: ciz()
		return
	suz_malz = "" if suz_malz == ad else ad
	_liste()
	_canta_ciz()

func ciz() -> void:
	if kip == "kazan":
		baslik.text = (oyun.iyelik(kazan_sahibi) + " kazanı") if kazan_sahibi != "" else ("Yıldız'ın kazanı" if oyun.ada == 2 else "Zümrüt'ün kazanı")
	else:
		baslik.text = oyun.iyelik(oyun.usta_bilgi(kip).ad) + " örsü"
	if suz_malz != "" and env.adet(suz_malz) <= 0: suz_malz = ""
	_liste()
	_canta_ciz()

func _liste() -> void:
	Pencere.liste_bos(liste)
	satirlar = {}
	var hepsi := _adlar()
	var hazir := {}
	for r in hepsi:
		if ey.eksik(r) == "": hazir[r] = true
	var isim := "öğren" if kip == "kazan" else "döv"
	C.sayac.text = "" if hepsi.is_empty() else ("%d tarif · %d tanesini şimdi %sebilirsin" % [hepsi.size(), hazir.size(), isim] if not hazir.is_empty() else "%d tarif" % hepsi.size())
	ara.get_parent().visible = not hepsi.is_empty()
	hazir_d.text = ("✓ " if suz_hazir else "") + "Hazır %d" % hazir.size()
	hazir_d.tooltip_text = "Yalnızca malzemesi tamam olanlar"
	Pencere.secim(hazir_d, suz_hazir)
	var L: Array = hepsi.filter(func(r): return (not suz_hazir or hazir.has(r)) and Pencere.uyar(r, ara.text) and (suz_malz == "" or ey.R[r].i.any(func(p): return str(p[0]) == suz_malz)))
	L.sort_custom(func(a, b): return [0 if hazir.has(a) else 1, ey.kat_sira[ey.R[a].c], a] < [0 if hazir.has(b) else 1, ey.kat_sira[ey.R[b].c], b])
	if hepsi.is_empty():
		liste.add_child(Pencere.bos(env.ikon_al("Taş balta"), "Öğrenilecek yeni tarif yok.\nYeni malzemeler buldukça tarifler burada açılır." if kip == "kazan" else "Burada dövülecek bir tarif bilmiyorsun.\nTarifler Zümrüt'ün kazanında öğrenilir."))
	elif L.is_empty():
		liste.add_child(Pencere.bos(null, ("%s kullanan, öğrenmediğin bir tarif yok." % suz_malz) if suz_malz != "" and ara.text == "" and not suz_hazir else "Uyan tarif yok."))
	if not L.has(secili): secili = L[0] if not L.is_empty() else ""
	sag_pen.visible = not hepsi.is_empty()
	var parca := []
	var son := "-"
	for r in L:
		var bb := ("Şimdi %sebilirsin" % isim) if hazir.has(r) else str(ey.R[r].c)
		if bb != son:
			son = bb
			parca.append("#" + bb)
		parca.append(r)
	if kip != "kazan" and _dovemez_notu() != "": parca.append("!")
	Pencere.parcali(liste, parca, _satir.bind(hazir))
	_ayrinti()

func _satir(r: String, hazir: Dictionary) -> Control:
	if r.begins_with("#"): return Pencere.bolum(r.substr(1))
	if r == "!": return Pencere.zengin("[color=#d7bea0]%s[/color]" % _dovemez_notu(), Pencere.k(15, 13))
	var b: Button = Pencere.satir(env.ikon_al(r), r, "", [Pencere.sayi("✓", Ayarlar.tamam())] if hazir.has(r) else [], func(): _tarif_sec(r), r == secili)
	satirlar[r] = b
	return b

func _tarif_sec(r: String) -> void:
	for x in satirlar:
		if is_instance_valid(satirlar[x]): Pencere.satir_sec(satirlar[x], x == r)
	secili = r
	_ayrinti()

func _ayrinti() -> void:
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	if secili == "" or not ey.R.has(secili): return
	ey.tarif_karti(ayrinti, secili)
	var tamam: bool = ey.eksik(secili) == ""
	var fee := iscilik(secili)
	var para: bool = kip == "kazan" or env.vio >= fee
	var b := Pencere.dugme("", _islem, "ana")
	b.custom_minimum_size.y = Pencere.k(50, 40)
	b.size_flags_vertical = Control.SIZE_FILL
	b.add_theme_font_size_override("font_size", int(Pencere.k(20, 16)))
	b.disabled = not tamam or not para
	if not tamam: b.text = "Malzeme eksik"
	elif not para: b.text = "%d Vio eksik" % (fee - env.vio)
	else: b.text = "Öğren" if kip == "kazan" else "Döv"
	var t := ""
	if kip == "kazan": t = "Malzemeler %s · +%d XP" % ["sende kalır" if secili == "Gemi" else "kazana gider", int(env.G.ogrenXP) + (10 if oyun.sk("Z8") else 0)]
	else: t = ("İşçilik %d Vio · sende %s Vio" % [fee, Pencere.binlik(env.vio)]) if fee > 0 else "İşçilik ücretsiz"
	var l := Pencere.etiket(t, Pencere.k(15, 13), Pencere.SOLUK if para else Ayarlar.eksik())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayrinti_alt.add_child(l)
	ayrinti_alt.add_child(b)
