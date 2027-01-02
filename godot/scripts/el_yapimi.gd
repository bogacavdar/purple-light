## El yapımı (Tab) ve tarif kitabı (K) — web: kazanda öğrenilen tarifler (foundSet) el yapımı ekranında yapılır (quickBrew).
## Örste dövülenler (FORGED) ve Usta Sinan'ın kurduğu yapılar (PLACEABLE) burada yapılmaz; kitapta nerede yapıldıkları yazar.
## Tarif verisi web'in DB.R tablosundan (data/toplama.json → recipes).
extends Node

var oyun
var env
var R := {}            # tarif adı → {r, i, t, c, forged, place}
var kat_sira := {}     # kategori → web'deki sırası
var verilen := {}       # web bought: öğretilen (kazanda hemen açık) tarifler
var bilinen := {}      # öğrenilmiş tarifler (web foundSet)
var pencere: PanelContainer
var liste: VBoxContainer
var ayrinti: VBoxContainer
var baslik: Label
var izler := false      # kitabın İzler sayfası (web İzler sekmesi)
var halk := false       # kitabın Ada halkı sayfası (web Kitap › Ada halkı)
var ani := false        # kitabın Anılar sayfası (web Kitap › Anılar)
var defter := false     # kitabın Keşif defteri sayfası
var kip := "el"        # "el": el yapımı (Tab) · "kitap": tarif kitabı (K)
var sayfa: Array = []          # açık sayfa (kip, izler, halk, anı, defter)
var secili := ""

func kur(o) -> void:
	oyun = o
	env = o.env
	for x in env.G.recipes:
		R[x.r] = x
		if not kat_sira.has(x.c):
			kat_sira[x.c] = kat_sira.size()
	_arayuz()

## Börü'nün balta dersi (öğretici 12. adım; belge Akış › 12): sıradaki parça (Keskin taş, Sopa, İp) yapılabiliyorsa yalnızca onun
## düğmesi mavi yanar, öbür her şey soluk ve tıklanamaz; malzeme eksikse ya da iki taş toplanacaksa pencere 0,7 sn sonra kendiliğinden kapanır.
var ders_k := ""        # kilitliyse yapılacak parça
var ders_kapa := -1.0
func _ders_parca() -> String:
	var o = oyun.ogr
	if o == null or o.tz != 12 or kip != "el" or not pencere.visible: return ""
	if o.axe < 0 or o.axe >= o.AXE.size(): return ""
	return str(o.AXE[o.axe][0])

func _ders_bak(dt: float) -> void:
	var r := _ders_parca()
	var k := r if (r != "" and r != "Taş" and bilinen.has(r) and eksik(r) == "") else ""
	if k != ders_k:
		ders_k = k
		if k != "": secili = k
		ciz()
	if r == "" or k != "":
		ders_kapa = -1.0
		return
	if ders_kapa < 0.0: ders_kapa = 0.7
	ders_kapa -= dt
	if ders_kapa <= 0.0:
		ders_kapa = -1.0
		var L: Array = oyun.ogr.gerek()
		pencere.visible = false
		var ad := []
		for n in L: ad.append(str(n).to_lower())
		env.mesaj(("Önce malzemeleri topla: " + ", ".join(ad)) if not L.is_empty() else "Önce eksik parçayı topla", true)
		oyun.ogr.ciz()

func _mavi(b: Button) -> void:
	b.flat = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.2, 0.28)
	sb.border_color = Color("#7fd0ff")
	sb.set_border_width_all(2)
	sb.content_margin_left = 6; sb.content_margin_right = 6
	for d in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(d, sb)
	b.modulate = Color(1, 1, 1, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 286.0))
	b.set_meta("mavi", true)

func _process(dt: float) -> void:
	_ders_bak(dt)
	if ders_k != "":
		for b in liste.get_children() + ayrinti_alt.get_children():
			if b is Button and b.has_meta("mavi"): b.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 286.0)
	var tus: bool = pencere.visible or not (oyun.konusma.visible or oyun.tus_kapali())
	if tus and Input.is_action_just_pressed("el_yapimi"):
		_ac("el")
	if tus and Input.is_action_just_pressed("kitap"):
		_ac("kitap")
	if pencere.visible and Input.is_action_just_pressed("ui_cancel"):
		pencere.visible = false

func _ac(k: String) -> void:
	if pencere.visible and kip == k:
		pencere.visible = false
		return
	kip = k
	pencere.visible = true
	ciz()

func elde_yapilir(r: String) -> bool:
	var x: Dictionary = R[r]
	return not x.forged and not x.place and not (oyun.kamp != null and oyun.kamp.ates_mi(r))

## web missingFor: eksik malzemeler ve aletler
func eksik(r: String) -> String:
	var x: Dictionary = R[r]
	var out := []
	for p in x.i:
		var need: int = int(p[1]) - int(env.adet(str(p[0])))
		if need > 0:
			out.append("%d× %s" % [need, p[0]])
	for t in x.t:
		if env.adet(str(t)) <= 0:
			out.append("alet: " + str(t))
	return ", ".join(out)

## Tutumlu usta I–III (%10/20/30 + şans): kullanılan malzemelerden biri elde kalır; kalanın adını verir (web v47Craft, örste 3637)
func tutumlu(malz: Array) -> String:
	var k: float = 0.3 if oyun.sk("Z5") else (0.2 if oyun.sk("Z2") else (0.1 if oyun.sk("Z1") else 0.0))
	if k <= 0.0 or malz.is_empty() or randf() >= k + float(oyun.stat("luck")): return ""
	var n := str(malz[randi() % malz.size()][0])
	env.ekle(n)
	return n

## elde yapılan ve ateşte pişen: Tutumlu usta, sonra Usta işi I–II (%5/%12 + şans, alet hariç: bir tane daha)
func zanaat(r: String, malz: Array) -> void:
	var g := tutumlu(malz)
	if g != "": env.mesaj("Tutumlu usta: 1 %s elinde kaldı" % g)
	var k: float = 0.12 if oyun.sk("Z7") else (0.05 if oyun.sk("Z3") else 0.0)
	if k > 0.0 and not env.G.tools.has(r) and randf() < k + float(oyun.stat("luck")):
		env.ekle(r)
		env.mesaj("Usta işi: bir %s daha!" % r)

func yap(r: String) -> void:
	if not bilinen.has(r) or not elde_yapilir(r):
		return
	var m := eksik(r)
	if m != "":
		env.mesaj("%s için eksik: %s" % [r, m], true)
		return
	for p in R[r].i:
		env.eksilt(str(p[0]), int(p[1]))
	var yld: int = int({"Toprak yol": 4, "Çakıl yol": 4, "Ahşap parke": 4, "Dal çit": 2, "Çit": 2, "Tabanca mermisi": 10, "Pompalı fişeği": 6}.get(r, int(oyun.buyu.VERIM.get(r, 1)) if oyun.buyu != null else 1))
	env.ekle(r, yld)
	if oyun.ist != null: oyun.ist.yapilan += 1
	if oyun.ses != null: oyun.ses.cal("craft")
	env.mesaj("Yapıldı: " + r + (" ×%d" % yld if yld > 1 else ""))
	zanaat(r, R[r].i)
	oyun.ogr.yapti(r)
	ciz()

# ------------------------------------------------------------------ arayüz (ortak kalıp: pencere.gd)
const SAYFALAR := [["tarif", "Tarifler"], ["defter", "Keşif defteri"], ["ani", "Anılar"], ["halk", "Ada halkı"], ["iz", "İzler"]]
var C := {}              # pencerenin parçaları
var sekme_y: HBoxContainer
var arac: HBoxContainer
var ara: LineEdit
var yapilir_d: Button
var kat_d: Button
var sutun: Control       # tarif sayfası (liste ve seçilen tarif)
var yazi_sayfa: VBoxContainer
var ayrinti_alt: VBoxContainer
var suz_kat := ""        # "" hepsi
var suz_yap := false
var kat_sec := false     # liste yerine kategoriler görünüyor
var satirlar := {}

func _arayuz() -> void:
	pencere = PanelContainer.new()
	pencere.visible = false
	oyun.hud.add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "el", "El yapımı", kapat, Vector2(940, 600))
	Pencere.perde(pencere, oyun)
	baslik = C.baslik
	var v: VBoxContainer = C.v
	sekme_y = Pencere.sekme_yeri(v)
	var S := Pencere.iki_sutun(v)
	sutun = S[0].get_parent()
	arac = HBoxContainer.new()
	arac.add_theme_constant_override("separation", 8)
	ara = Pencere.arama(func(_t): kat_sec = false; _liste(), "Tarif ara…")
	arac.add_child(ara)
	yapilir_d = Pencere.dugme("Yapılabilir", func(): suz_yap = not suz_yap; kat_sec = false; _liste())
	arac.add_child(yapilir_d)
	S[0].add_child(arac)
	kat_d = Pencere.dugme("", func(): kat_sec = not kat_sec; _liste())
	kat_d.alignment = HORIZONTAL_ALIGNMENT_LEFT
	kat_d.clip_text = true
	S[0].add_child(kat_d)
	liste = Pencere.kayan(S[0])
	ayrinti = Pencere.kayan(S[1], 6)
	ayrinti_alt = VBoxContainer.new()
	S[1].add_child(ayrinti_alt)
	yazi_sayfa = Pencere.kayan(v, 10)
	yazi_sayfa.get_meta("kayan").visible = false

func _ikonlu(n: String, yazi: String, renk: Color, boy := 28, punto := 15) -> HBoxContainer:
	var h := HBoxContainer.new()
	var t := TextureRect.new()
	t.texture = env.ikon_al(n)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(boy, boy)
	h.add_child(t)
	var l := Label.new()
	l.text = yazi
	l.add_theme_font_size_override("font_size", punto)
	l.add_theme_color_override("font_color", renk)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_theme_constant_override("separation", 8)
	h.add_child(l)
	return h

func kapat() -> void:
	pencere.visible = false

func _sayfa_ac(k: String) -> void:
	defter = k == "defter"; ani = k == "ani"; halk = k == "halk"; izler = k == "iz"
	ciz()

func ciz() -> void:
	var s := [kip, izler, halk, ani, defter]
	if s != sayfa:     # başka sayfaya geçince liste baştan başlar
		sayfa = s
		liste.get_meta("kayan").scroll_vertical = 0
		yazi_sayfa.get_meta("kayan").scroll_vertical = 0
		suz_kat = ""; kat_sec = false
		if ara.text != "": ara.text = ""
	var kitap := kip != "el"
	var acik := "tarif"
	if kitap: acik = "defter" if defter else ("ani" if ani else ("halk" if halk else ("iz" if izler else "tarif")))
	baslik.text = "Tarif kitabı" if kitap else "El yapımı"
	(sekme_y.get_parent() if Pencere.tel else sekme_y).visible = kitap
	if kitap:
		var say := {ani = " %d" % oyun.ani.sayi(), halk = " %d" % oyun.hikaye.sayi(), iz = " %d / 6" % oyun.iz.sayi()}
		Pencere.sekmeler(sekme_y, SAYFALAR.map(func(a): return [a[0], str(a[1]) + str(say.get(a[0], ""))]), acik, _sayfa_ac)
	sutun.visible = acik == "tarif"
	yazi_sayfa.get_meta("kayan").visible = acik != "tarif"
	Pencere.temizle(yazi_sayfa)
	if acik != "tarif":
		C.sayac.text = ""
		match acik:
			"defter": oyun.kesif.liste_yaz(yazi_sayfa)
			"ani":
				oyun.kesif.bilmece_yaz(yazi_sayfa)
				oyun.ani.liste_yaz(yazi_sayfa)
			"halk": oyun.hikaye.liste_yaz(yazi_sayfa)
			"iz": oyun.iz.liste_yaz(yazi_sayfa)
		return
	_liste()

func _liste() -> void:
	Pencere.liste_bos(liste)
	satirlar = {}
	var kitap := kip != "el"
	var hepsi: Array = R.keys() if kitap else bilinen.keys().filter(func(r): return R.has(r) and elde_yapilir(r))
	var hazir := {}
	for r in hepsi:
		if bilinen.has(r) and elde_yapilir(r) and eksik(r) == "": hazir[r] = true
	C.sayac.text = ("%d / %d tarif biliyorsun" % [bilinen.size(), R.size()]) if kitap else ("" if hepsi.is_empty() else ("%d tarif · %d tanesini şimdi yapabilirsin" % [hepsi.size(), hazir.size()] if not hazir.is_empty() else "%d tarif" % hepsi.size()))
	var kilit := ders_k != ""
	arac.visible = not hepsi.is_empty(); kat_d.visible = arac.visible
	ara.editable = not kilit; yapilir_d.disabled = kilit; kat_d.disabled = kilit
	Pencere.secim(yapilir_d, suz_yap)
	yapilir_d.text = ("✓ " if suz_yap else "") + "Yapılabilir %d" % hazir.size()
	Pencere.secim(kat_d, suz_kat != "" or kat_sec)
	kat_d.text = "Kategori: %s   %s" % [suz_kat if suz_kat != "" else "hepsi", "▴" if kat_sec else "▾"]
	if hepsi.is_empty():
		secili = ""
		liste.add_child(Pencere.bos(env.ikon_al("Taş balta"), "Henüz tarif bilmiyorsun.\nTarifler Zümrüt'ün kazanında öğrenilir: kazanın yanında %s." % oyun.ayarlar.tus_adi("topla")))
		_ayrinti()
		return
	if kat_sec:
		var say := {}
		for r in hepsi: say[R[r].c] = int(say.get(R[r].c, 0)) + 1
		var K := say.keys()
		K.sort_custom(func(a, b): return kat_sira[a] < kat_sira[b])
		for c in [""] + K:
			var b := Pencere.satir(null, c if c != "" else "Hepsi", "", [Pencere.sayi(str(say[c] if c != "" else hepsi.size()))], func(): suz_kat = c; kat_sec = false; _liste(), c == suz_kat)
			b.get_child(0).get_child(0).visible = false
			liste.add_child(b)
		liste.get_meta("kayan").scroll_vertical = 0
		_ayrinti()
		return
	var L: Array = hepsi.filter(func(r): return kilit or ((suz_kat == "" or R[r].c == suz_kat) and (not suz_yap or hazir.has(r)) and Pencere.uyar(r, ara.text)))
	# yapabildiklerin en üstte, kendi başlığıyla; gerisi kategori sırasında
	L.sort_custom(func(a, b): return [0 if hazir.has(a) else 1, kat_sira[R[a].c], a] < [0 if hazir.has(b) else 1, kat_sira[R[b].c], b])
	if L.is_empty():
		liste.add_child(Pencere.bos(null, "Şu an malzemesi tamam olan bir tarif yok." if suz_yap and ara.text == "" else "Bu aramaya uyan tarif yok."))
	if not L.has(secili): secili = L[0] if not L.is_empty() else ""
	var parca := []
	var son := "-"
	for r in L:
		var bb := "Şimdi yapabilirsin" if hazir.has(r) else str(R[r].c)
		if bb != son:
			son = bb
			parca.append("#" + bb)
		parca.append(r)
	Pencere.parcali(liste, parca, _satir.bind(hazir))
	_ayrinti()

func _satir(r: String, hazir: Dictionary) -> Control:
	if r.begins_with("#"): return Pencere.bolum(r.substr(1))
	var bil: bool = bilinen.has(r)
	var b: Button = Pencere.satir(env.ikon_al(r), r, "", [Pencere.sayi("✓", Ayarlar.tamam()) if hazir.has(r) else Pencere.sayi("" if bil else "bilmiyorsun")], func(): _tarif_sec(r), r == secili, not bil)
	satirlar[r] = b
	if ders_k != "":      # dersin parçası dışında her şey soluk ve kapalı
		if r == ders_k: _mavi(b)
		else: b.disabled = true; b.modulate.a = 0.35
	return b

func _tarif_sec(r: String) -> void:
	for x in satirlar:
		if is_instance_valid(satirlar[x]) and not satirlar[x].has_meta("mavi"): Pencere.satir_sec(satirlar[x], x == r)
	secili = r
	_ayrinti()

## malzemeye basınca onun tarifi açılır (bildiğin ve bu listede olan)
func _tarife_git(r: String) -> void:
	suz_kat = ""; suz_yap = false; kat_sec = false; ara.text = ""
	secili = r
	_liste()

## seçilen tarifin kartı: büyük resim, ad, ne işe yaradığı, malzemeler ve aletler (kazan ve örs de bunu kullanır)
func tarif_karti(kutu: VBoxContainer, r: String, git := Callable()) -> void:
	var x: Dictionary = R[r]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Pencere.ikon(env.ikon_al(r), Pencere.k(68, 44)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Pencere.etiket(r, Pencere.k(22, 17), Pencere.YAZI, true))
	var sende: int = env.adet(r)
	v.add_child(Pencere.etiket(str(x.c) + (" · sende %d" % sende if sende > 0 else ""), Pencere.k(15, 13), Pencere.SOLUK))
	h.add_child(v)
	kutu.add_child(h)
	var ne := ""
	if oyun.yuva_of(r) != "" or oyun.kusanma.silah.has(r): ne = str(oyun.esya_yazi(r))
	if ne != "": kutu.add_child(Pencere.zengin(ne, Pencere.k(15, 13)))
	kutu.add_child(Pencere.bolum("Malzemeler"))
	for p in x.i:
		var n := str(p[0])
		kutu.add_child(Pencere.malzeme(env.ikon_al(n), n, env.adet(n), int(p[1]), git.bind(n) if git.is_valid() and R.has(n) and bilinen.has(n) and (kip != "el" or elde_yapilir(n)) else Callable()))
	for t in x.t:
		kutu.add_child(Pencere.malzeme(env.ikon_al(str(t)), str(t) + " (alet, harcanmaz)", mini(1, env.adet(str(t))), 1))

func _ayrinti() -> void:
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	if secili == "" or not R.has(secili):
		ayrinti.add_child(Pencere.bos(null, "Soldan bir tarif seç." if not bilinen.is_empty() else ""))
		return
	var x: Dictionary = R[secili]
	tarif_karti(ayrinti, secili, _tarife_git if ders_k == "" else Callable())
	if bilinen.has(secili) and elde_yapilir(secili):
		var tamam := eksik(secili) == ""
		var yb := Pencere.dugme("Yap" if tamam else "Malzeme eksik", yap.bind(secili), "ana")
		yb.custom_minimum_size.y = Pencere.k(50, 40)
		yb.size_flags_vertical = Control.SIZE_FILL
		yb.add_theme_font_size_override("font_size", int(Pencere.k(20, 16)))
		yb.disabled = not tamam
		if ders_k != "" and secili == ders_k: _mavi(yb); yb.add_theme_color_override("font_color", Color.WHITE)
		ayrinti_alt.add_child(yb)
	else:
		var t := "Tarifi Zümrüt'ün kazanında öğrenilir." if not bilinen.has(secili) else ("Örste dövülür (Demirci)." if x.forged else ("Usta Sinan kurar: malzemeleri ona götür." if x.place else "Kamp ateşinde pişer."))
		ayrinti_alt.add_child(Pencere.etiket(t, Pencere.k(16, 13), Pencere.ALTIN, true))

func acik_mi() -> bool:
	return pencere.visible
