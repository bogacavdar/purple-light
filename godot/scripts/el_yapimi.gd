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
var iz_dugme: Button
var izler := false      # kitabın İzler sayfası (web İzler sekmesi)
var halk := false       # kitabın Ada halkı sayfası (web Kitap › Ada halkı)
var halk_dugme: Button
var ani := false        # kitabın Anılar sayfası (web Kitap › Anılar)
var ani_dugme: Button
var defter := false     # kitabın Keşif defteri sayfası
var defter_dugme: Button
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
		for b in liste.get_children() + ayrinti.get_children():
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

# ------------------------------------------------------------------ arayüz
func _arayuz() -> void:
	pencere = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.07, 0.09, 0.07, 0.96); st.border_color = Color("#c9a24a"); st.set_border_width_all(2)
	st.set_content_margin_all(10)
	pencere.add_theme_stylebox_override("panel", st)
	pencere.custom_minimum_size = Vector2(620, 380)
	var v := VBoxContainer.new()
	baslik = Label.new(); oyun._golge(baslik)
	var bh := HBoxContainer.new()
	baslik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(baslik)
	iz_dugme = Button.new(); iz_dugme.text = "İzler"; iz_dugme.pressed.connect(_iz_degis)
	bh.add_child(iz_dugme)
	halk_dugme = Button.new(); halk_dugme.text = "Ada halkı"; halk_dugme.pressed.connect(func():
		halk = not halk
		if halk:
			izler = false; ani = false; defter = false
		ciz())
	bh.add_child(halk_dugme)
	ani_dugme = Button.new(); ani_dugme.text = "Anılar"; ani_dugme.pressed.connect(func():
		ani = not ani
		if ani:
			izler = false; halk = false; defter = false
		ciz())
	bh.add_child(ani_dugme)
	defter_dugme = Button.new(); defter_dugme.text = "Keşif defteri"; defter_dugme.pressed.connect(func():
		defter = not defter
		if defter:
			izler = false; halk = false; ani = false
		ciz())
	bh.add_child(defter_dugme)
	v.add_child(bh)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(280, 330)
	liste = VBoxContainer.new()
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(liste)
	h.add_child(sc)
	ayrinti = VBoxContainer.new()
	ayrinti.custom_minimum_size = Vector2(300, 330)
	h.add_child(ayrinti)
	v.add_child(h)
	pencere.add_child(v)
	pencere.visible = false
	oyun.hud.add_child(pencere)
	Boyut.bagla(pencere, "el")
	pencere.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

func _ikonlu(n: String, yazi: String, renk: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	var t := TextureRect.new()
	t.texture = env.ikon_al(n)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(22, 22)
	h.add_child(t)
	var l := Label.new()
	l.text = yazi
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", renk)
	h.add_child(l)
	return h

func _iz_degis() -> void:
	izler = not izler
	if izler:
		halk = false; ani = false; defter = false
	ciz()

func kapat() -> void:
	pencere.visible = false

func ciz() -> void:
	for c in liste.get_children():
		c.queue_free()
	var s := [kip, izler, halk, ani, defter]
	if s != sayfa:     # başka sayfaya geçince liste baştan başlar
		sayfa = s
		liste.get_parent().scroll_vertical = 0
	iz_dugme.visible = kip != "el"
	iz_dugme.text = "Tarifler" if izler else "İzler"
	halk_dugme.visible = kip != "el"
	halk_dugme.text = "Tarifler" if halk else "Ada halkı %d" % oyun.hikaye.sayi()
	ani_dugme.visible = kip != "el"
	ani_dugme.text = "Tarifler" if ani else "Anılar %d" % oyun.ani.sayi()
	defter_dugme.visible = kip != "el"
	defter_dugme.text = "Tarifler" if defter else "Keşif defteri"
	# yazı sayfaları (Keşif defteri, Anılar, Ada halkı, İzler) pencerenin tamamını kullanır
	ayrinti.visible = kip == "el" or not (defter or ani or halk or izler)
	liste.get_parent().custom_minimum_size.x = 280 if ayrinti.visible else 584
	if kip != "el" and defter:
		for c in ayrinti.get_children(): c.queue_free()
		baslik.text = "Tarif kitabı  (K) · Keşif defteri"
		oyun.kesif.liste_yaz(liste)
		return
	if kip != "el" and ani:
		for c in ayrinti.get_children(): c.queue_free()
		baslik.text = "Tarif kitabı  (K) · Anılar"
		oyun.kesif.bilmece_yaz(liste)
		oyun.ani.liste_yaz(liste)
		return
	if kip != "el" and halk:
		for c in ayrinti.get_children(): c.queue_free()
		baslik.text = "Tarif kitabı  (K) · Ada halkı"
		oyun.hikaye.liste_yaz(liste)
		return
	if kip != "el" and izler:
		for c in ayrinti.get_children(): c.queue_free()
		baslik.text = "Tarif kitabı  (K) · İzler %d / 6" % oyun.iz.sayi()
		oyun.iz.liste_yaz(liste)
		return
	var adlar: Array = []
	if kip == "el":
		baslik.text = "El yapımı  (Tab) · bildiğin tarifler"
		for r in bilinen:
			if elde_yapilir(r):
				adlar.append(r)
	else:
		baslik.text = "Tarif kitabı  (K) · %d / %d tarif biliniyor" % [bilinen.size(), R.size()]
		adlar = R.keys()
	adlar.sort_custom(func(a, b): return [kat_sira[R[a].c], a] < [kat_sira[R[b].c], b])
	if adlar.is_empty():
		var l := Label.new()
		l.text = "Henüz tarif bilmiyorsun. Tarifler Zümrüt'ün kazanında öğrenilir (kazanın yanında F)."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		liste.add_child(l)
	var kat := ""
	for r in adlar:
		if R[r].c != kat:
			kat = R[r].c
			var k := Label.new(); k.text = "— " + kat; k.add_theme_color_override("font_color", Color("#c9a24a")); k.add_theme_font_size_override("font_size", 12)
			liste.add_child(k)
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = env.ikon_al(r)
		b.expand_icon = false
		b.text = r if (kip == "el" or bilinen.has(r)) else r + "  (bilinmiyor)"
		b.add_theme_font_size_override("font_size", 12)
		var hazir := kip == "el" and eksik(r) == ""
		if hazir and Ayarlar.rk: b.text = "✓ " + b.text
		b.add_theme_color_override("font_color", Ayarlar.tamam() if hazir else (Color("#e8e2cc") if bilinen.has(r) else Color("#aca899")))
		b.pressed.connect(func(): secili = r; _ayrinti())
		if ders_k != "":
			if r == ders_k: _mavi(b)
			else: b.disabled = true; b.modulate.a = 0.35
		liste.add_child(b)
	if secili == "" and not adlar.is_empty():
		secili = adlar[0]
	_ayrinti()

func _ayrinti() -> void:
	for c in ayrinti.get_children():
		c.queue_free()
	if secili == "" or not R.has(secili):
		return
	var x: Dictionary = R[secili]
	ayrinti.add_child(_ikonlu(secili, secili + "  · " + str(x.c), Color("#fff2c0")))
	for p in x.i:
		var var_: int = env.adet(str(p[0]))
		var yeter: bool = var_ >= int(p[1])
		ayrinti.add_child(_ikonlu(str(p[0]), Ayarlar.isaret(yeter) + "%d× %s  (sende %d)" % [int(p[1]), p[0], var_], Ayarlar.tamam() if yeter else Ayarlar.eksik()))
	for t in x.t:
		ayrinti.add_child(_ikonlu(str(t), "alet: %s %s" % [t, "✓" if env.adet(str(t)) > 0 else "(yok)"], Ayarlar.tamam() if env.adet(str(t)) > 0 else Ayarlar.eksik()))
	var nerede := Label.new()
	nerede.add_theme_font_size_override("font_size", 12)
	if x.forged:
		nerede.text = "Örste dövülür (Demirci)."
	elif x.place:
		nerede.text = "Usta Sinan kurar (malzemeleri ona götür)."
	elif not bilinen.has(secili):
		nerede.text = "Tarifi Zümrüt'ün kazanında öğrenilir."
	else:
		nerede.text = "Kendin yaparsın."
	ayrinti.add_child(nerede)
	if bilinen.has(secili) and elde_yapilir(secili):
		var yb := Button.new()
		yb.text = "Yap"
		yb.disabled = eksik(secili) != ""
		yb.pressed.connect(func(): yap(secili))
		if ders_k != "" and secili == ders_k: _mavi(yb)
		ayrinti.add_child(yb)
		var en := Label.new()
		var e := eksik(secili)
		en.text = "Eksik: " + e if e != "" else ""
		en.add_theme_color_override("font_color", Color("#ffb0a0"))
		en.add_theme_font_size_override("font_size", 12)
		en.autowrap_mode = TextServer.AUTOWRAP_WORD
		ayrinti.add_child(en)

func acik_mi() -> bool:
	return pencere.visible
