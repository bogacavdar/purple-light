## Karakter yaratma (belge: Oyun akışı › Açılış 2–3): iki adım ("Karakterini yarat", "Sevdiğin kişi"), isim yazılmaz; sonra zorluk.
## Satırlar: Cinsiyet, Ten, Yüz, Göz rengi, Saç, Saç rengi, (kadında) Kıyafet, Tişört/Elbise rengi, Pantolon. Önizleme NPC boyunda tam boy,
## her seçim hemen görünür. Döndür, Rastgele; Geri, Devam. Şapka, gözlük, sakal, buff ve toka şimdilik gizli (sonra çizilecek).
extends Control

var kayit
var adim := 1            # 1 karakterin · 2 sevdiğin kişi · 3 zorluk
var secim := {}
var kahraman := {}
var sevgili := {}
var yon := 0
var on: TextureRect
var satirlar: VBoxContainer
var baslik: Label
var not_: Label
var alt: HBoxContainer
var od: HBoxContainer
const YONLER := [0, 2, 4, 6]     # S, E, N, W (web cDraw sırası)
const YUZ := [[0, "Sakin"], [1, "Güler yüzlü"], [2, "Çilli"], [3, "Ciddi"]]

func kur(k) -> void:
	kayit = k
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.03, 0.1, 0.94); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30; h.offset_top = 20; h.offset_right = -30; h.offset_bottom = -20
	h.add_theme_constant_override("separation", 24)
	add_child(h)
	var sol := VBoxContainer.new(); sol.custom_minimum_size = Vector2(260, 0); sol.alignment = BoxContainer.ALIGNMENT_CENTER
	baslik = Label.new(); baslik.add_theme_font_size_override("font_size", 26); baslik.add_theme_color_override("font_color", Color("#CFA6F6"))
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	on = TextureRect.new(); on.custom_minimum_size = Vector2(26 * 6, 40 * 6); on.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	od = HBoxContainer.new(); od.alignment = BoxContainer.ALIGNMENT_CENTER
	od.add_child(_dugme("Döndür", _dondur))
	od.add_child(_dugme("Rastgele", _rastgele))
	not_ = Label.new(); not_.autowrap_mode = TextServer.AUTOWRAP_WORD; not_.add_theme_color_override("font_color", Color("#b9aed6"))
	not_.custom_minimum_size = Vector2(260, 0); not_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sol.add_child(baslik); sol.add_child(on); sol.add_child(od); sol.add_child(not_)
	h.add_child(sol)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	satirlar = VBoxContainer.new(); satirlar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	satirlar.add_theme_constant_override("separation", 8)
	sc.add_child(satirlar)
	alt = HBoxContainer.new(); alt.alignment = BoxContainer.ALIGNMENT_END
	alt.add_theme_constant_override("separation", 10)
	sag.add_child(sc); sag.add_child(alt)
	h.add_child(sag)
	visible = false

func ac() -> void:
	adim = 1
	secim = Karakter.varsayilan("e")
	yon = 0
	visible = true
	kayit.ana.yazilar(false)
	_kur()

# ------------------------------------------------------------------ klavye: ilk ok, Tab ya da Enter "Devam"ı (son adımda "Hikâye"yi) seçer, oklar gezdirir
var tusla := false
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton: tusla = false
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed: return
	tusla = true
	if get_viewport().gui_get_focus_owner() != null: return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right", "ui_focus_next", "ui_accept"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			_odak_ilk()
			return

func _odak_ilk() -> void:
	(satirlar if adim == 3 else alt).get_child(0 if adim == 3 else 1).grab_focus()

## satırlar her seçimde yeniden kurulur: klavyeyle seçilen düğme aynı yerde seçili kalır
func _odak_yeri() -> Array:
	var o = get_viewport().gui_get_focus_owner()
	if not tusla or o == null or not is_ancestor_of(o): return []
	if o.get_parent() == alt: return [-1, o.get_index()]
	if o.get_parent() is HFlowContainer: return [o.get_parent().get_parent().get_index(), o.get_index()]
	return []

func _odak_don(y: Array, a: int) -> void:
	if y.is_empty() or a != adim:
		if tusla: _odak_ilk()
		return
	var k: Node = alt if y[0] < 0 else (satirlar.get_child(y[0]).get_child(1) if y[0] < satirlar.get_child_count() else null)
	if k != null and y[1] < k.get_child_count(): k.get_child(y[1]).grab_focus()

func _dugme(t: String, f: Callable, dolu := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 15)
	for s in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#6a3aa8") if (dolu or s == "hover") else Color(0.2, 0.1, 0.3, 0.8)
		st.border_color = Color("#CFA6F6"); st.set_border_width_all(2); st.set_corner_radius_all(6)
		st.content_margin_left = 10; st.content_margin_right = 10
		b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("focus", _halka(8))
	b.pressed.connect(f)
	return b

## klavyeyle seçilen düğmenin çevresindeki sarı halka
func _halka(kose: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.border_color = Color("#ffe27a"); st.set_border_width_all(3); st.set_corner_radius_all(kose); st.set_expand_margin_all(3)
	return st

## zorluk ekranının büyük seçeneği: adı ve altında açıklaması
func _kart(ad: String, acik: String, zorluk: String, dolu := false) -> Button:
	var b := _dugme("", _basla.bind(zorluk), dolu)
	b.custom_minimum_size = Vector2(0, 88)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for y in [[ad, 22, "#ffffff"], [acik, 15, "#e6d8f8"]]:
		var l := Label.new(); l.text = y[0]; l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_font_size_override("font_size", y[1]); l.add_theme_color_override("font_color", Color(y[2]))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	b.add_child(v)
	return b

func _renk(c: String, sec: bool, f: Callable) -> Button:
	var b := Button.new()
	b.set_meta("tema_yok", true)      # koyu renkler ahşap düğmeye dönmesin
	b.custom_minimum_size = Vector2(30, 30)
	for s in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new(); st.bg_color = Color(c); st.set_corner_radius_all(15)
		st.border_color = Color.WHITE if sec else (Color("#CFA6F6") if s == "hover" else Color(0, 0, 0, 0.5)); st.set_border_width_all(3 if sec else 2)
		b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("focus", _halka(17))
	b.pressed.connect(f)
	return b

func _satir(ad: String, ogeler: Array) -> void:
	var r := HBoxContainer.new()
	var l := Label.new(); l.text = ad; l.custom_minimum_size = Vector2(120, 0); l.add_theme_color_override("font_color", Color("#f0e0ff"))
	r.add_child(l)
	var f := HFlowContainer.new(); f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for o in ogeler: f.add_child(o)
	r.add_child(f)
	satirlar.add_child(r)

func _sec(k: String, v) -> void:
	secim[k] = v
	_kur()

var _son_adim := 0
func _kur() -> void:
	var y := _odak_yeri()
	var a := _son_adim
	_son_adim = adim
	for k in [satirlar, alt]:
		for c in k.get_children():
			k.remove_child(c); c.queue_free()
	_doldur()
	_odak_don(y, a)

func _doldur() -> void:
	var V := Karakter.veri()
	if adim == 3:
		baslik.text = "Nasıl oynayacaksın?"
		on.visible = false
		od.visible = false
		not_.text = ""
		satirlar.add_child(_kart("Hikâye", "Kısa ve tehlikesiz bir yol. Anılar sırayla gelir.", "hikaye", true))
		satirlar.add_child(_kart("Normal", "Uzun oyun. Tarifler, malzemelerini gördükçe açılır.", "normal"))
		satirlar.add_child(_kart("Zor", "Uzun oyun. Tarifler kapalıdır, kazanda deneyerek bulunur.", "zor"))
		alt.add_child(_dugme("Geri", _zorluktan_geri))
		return
	on.visible = true
	od.visible = true
	baslik.text = "Karakterini yarat" if adim == 1 else "Sevdiğin kişi"
	var g: String = secim.g
	_satir("Cinsiyet", [_dugme("Erkek", _cins.bind("e"), g == "e"), _dugme("Kadın", _cins.bind("k"), g == "k")])
	var ten := []
	for i in V.CC.skin.size(): ten.append(_renk(V.CC.skin[i][0], int(secim.skin) == i, _sec.bind("skin", i)))
	_satir("Ten", ten)
	var yz := []
	for y in YUZ: yz.append(_dugme(y[1], _sec.bind("face", y[0]), int(secim.face) == int(y[0])))
	_satir("Yüz", yz)
	var gz := []
	for i in V.EYES.size(): gz.append(_renk(V.EYES[i][0], int(secim.eye) == i, _sec.bind("eye", i)))
	_satir("Göz rengi", gz)
	var hs := []
	for h in (V.HS_E if g == "e" else V.HS_K): hs.append(_dugme(h[1], _sec.bind("hs", h[0]), secim.hs == h[0]))
	hs.append(_dugme("Kel", _sec.bind("hs", "kel"), secim.hs == "kel"))
	_satir("Saç", hs)
	var sr := []
	for i in V.CC.hair.size(): sr.append(_renk(V.CC.hair[i][0], int(secim.hair) == i, _sec.bind("hair", i)))
	_satir("Saç rengi", sr)
	if g == "k":
		_satir("Kıyafet", [_dugme("Tişört", _sec.bind("dress", false), not secim.dress), _dugme("Elbise", _sec.bind("dress", true), bool(secim.dress))])
	var ts := []
	for i in V.CC.shirt.size(): ts.append(_renk(V.CC.shirt[i], int(secim.shirt) == i, _sec.bind("shirt", i)))
	_satir("Elbise rengi" if (g == "k" and secim.dress) else "Tişört rengi", ts)
	if not (g == "k" and secim.dress):
		var pn := []
		for i in V.CC.pants.size(): pn.append(_renk(V.CC.pants[i], int(secim.pants) == i, _sec.bind("pants", i)))
		_satir("Pantolon", pn)
	alt.add_child(_dugme("Geri", _geri))
	alt.add_child(_dugme("Devam", _devam, true))
	not_.text = "Seçtiğin görünüş bütün oyunda, anılarda ve sahnelerde kullanılır." if adim == 1 else "Giriş sahnesinde kaybedeceğin kişi. Kadın ya da erkek, istediğin gibi seç."
	_ciz()

func _ciz() -> void:
	var tx := Karakter.sayfa(Karakter.gorunus(secim))
	var at := AtlasTexture.new()
	at.atlas = tx
	at.region = Rect2(0, YONLER[yon] * 40, 26, 40)
	on.texture = at

func _rastgele() -> void:
	var V := Karakter.veri()
	var g := "e" if randf() < 0.5 else "k"
	secim = Karakter.varsayilan(g)
	var HS: Array = V.HS_E if g == "e" else V.HS_K
	secim.skin = randi() % V.CC.skin.size(); secim.hair = randi() % V.CC.hair.size(); secim.shirt = randi() % V.CC.shirt.size()
	secim.pants = randi() % V.CC.pants.size(); secim.hs = HS[randi() % HS.size()][0]; secim.face = randi() % 4; secim.eye = randi() % V.EYES.size()
	if g == "k": secim.dress = randf() < 0.5
	_kur()

func _geri() -> void:
	if adim == 1:
		visible = false
		kayit.ana.yazilar(true)
		kayit.ana_dugmeler()
		return
	adim = 1
	secim = kahraman.get("_s", Karakter.varsayilan("e"))
	_kur()

func _devam() -> void:
	if adim == 1:
		kahraman = Karakter.gorunus(secim); kahraman._s = secim.duplicate()
		adim = 2
		secim = sevgili.get("_s", Karakter.varsayilan("k" if secim.g == "e" else "e"))
		_kur()
	else:
		sevgili = Karakter.gorunus(secim); sevgili._s = secim.duplicate()
		adim = 3
		_kur()

func _basla(zorluk: String) -> void:
	var k := kahraman.duplicate(); k.erase("_s")
	var s := sevgili.duplicate(); s.erase("_s")
	Kayit.bekleyen = {yeni = true, kahraman = k, sevgili = s, zorluk = zorluk}
	Kayit.dogrudan = true
	get_tree().reload_current_scene()

func _cins(g: String) -> void:
	secim = Karakter.varsayilan(g)
	_kur()

func _dondur() -> void:
	yon = (yon + 1) % 4
	_ciz()

func _zorluktan_geri() -> void:
	adim = 2
	secim = sevgili.get("_s", Karakter.varsayilan("k"))
	on.visible = true
	_kur()
