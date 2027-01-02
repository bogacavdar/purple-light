## Yeni oyun ekranları (belge: Oyun akışı › Açılış 2–3): "Karakterini yarat", "Sevdiğin kişi", "Nasıl oynayacaksın?".
## Üçü de ana menünün mor ailesindedir (tema_yok: ahşap tema binmez): üstte adımlar ve başlık, ortada içerik, altında solda Geri, sağda Devam/Başla.
## İsim yazılmaz. Önizleme tam boy, her seçim hemen görünür. Şapka, gözlük, sakal, buff ve toka şimdilik gizli (sonra çizilecek).
extends Control

var kayit
var adim := 1            # 1 karakterin · 2 sevdiğin kişi · 3 oyun türü
var secim := {}
var kahraman := {}
var sevgili := {}
var mod_ := "hikaye"     # seçili oyun türü
var yon := 0
var on: TextureRect
var satirlar: VBoxContainer
var kaydir: ScrollContainer
var kok: Control         # her seçimde yeniden kurulan içerik
var u := 1.0             # ölçü birimi (1920 × 1080'de 1)
const YONLER := [0, 2, 4, 6]     # S, E, N, W (web cDraw sırası)
const YUZ := [[0, "Sakin"], [1, "Güler yüzlü"], [2, "Çilli"], [3, "Ciddi"]]
const TURLER := [
	["hikaye", "Hikâye", "Adayı ve anıları rahatça yaşa.", ["Kısa oyun", "Tehlikesiz", "Anılar sırayla gelir"], "res://art/esyalar/esya_kamp_atesi.png", "#f2a24b"],
	["normal", "Normal", "Hayatta kal, topla, üret, savaş.", ["Uzun oyun", "Canavarlar ve açlık var", "Tarifler gördükçe açılır"], "res://art/esyalar/esya_deri_cadir.png", "#8fd46b"],
	["zor", "Zor", "Her şeyi kendin keşfet.", ["Uzun oyun", "Canavarlar ve açlık var", "Tarifler deneyerek bulunur"], "res://art/kisi_esya/kazan.png", "#5ff0a0"],
]

func kur(k) -> void:
	kayit = k
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Color(0.04, 0.025, 0.09, 0.58); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	visible = false
	resized.connect(func(): if visible: _kur())

func ac() -> void:
	adim = 1
	secim = Karakter.varsayilan("e")
	kahraman = {}; sevgili = {}
	mod_ = "hikaye"
	yon = 0
	visible = true
	kayit.ana.yazilar(false)
	_kur()

# ------------------------------------------------------------------ klavye: ilk ok, Tab ya da Enter Devam'ı (son adımda seçili kartı) seçer, oklar gezdirir, Esc geri döner
var tusla := false
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton: tusla = false
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed: return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_geri()
		return
	tusla = true
	if get_viewport().gui_get_focus_owner() != null: return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right", "ui_focus_next", "ui_accept"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			_odakla("tur_" + mod_ if adim == 3 else "devam")
			return

func _odakla(kim: String) -> void:
	for b in kok.find_children("*", "Button", true, false):
		if b.get_meta("kim", "") == kim:
			b.grab_focus()
			return

# ------------------------------------------------------------------ parçalar
func _px(x: float, az := 0.0) -> float: return maxf(az, roundf(x * u))

func _yazi(t: String, boy: float, renk := "#ffffff", kalin := false, az := 13.0) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", int(_px(boy, az)))
	l.add_theme_color_override("font_color", Color(renk))
	if kalin: l.add_theme_font_override("font", kayit.ana.kalin)
	return l

func _kutu(bg: Color, kn: Color, kose: float, kalinlik := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = kn
	s.set_border_width_all(kalinlik); s.set_corner_radius_all(int(_px(kose, 7)))
	return s

## klavyeyle seçilen düğmenin çevresindeki sarı halka
func _halka(kose: float) -> StyleBoxFlat:
	var st := _kutu(Color.TRANSPARENT, Color("#ffe27a"), kose, 3)
	st.draw_center = false
	st.set_expand_margin_all(4)
	return st

func _giydir(b: Button, n: StyleBoxFlat, uz: StyleBoxFlat, kose: float) -> void:
	b.set_meta("tema_yok", true)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", n)
	for s in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(s, uz)
	b.add_theme_stylebox_override("focus", _halka(kose + 3))

## seçenek ya da gezinme düğmesi; dolu: seçili / öne çıkan
func _dugme(kim: String, t: String, f: Callable, dolu := false, buyuk := false) -> Button:
	var b := Button.new()
	b.set_meta("kim", kim)
	b.text = t
	var n := _kutu(Color("#7a3fc4") if dolu else Color(0.16, 0.1, 0.27, 0.92), Color("#d8b0ff") if dolu else Color("#604878"), 14 if buyuk else 11)
	var h := _kutu(Color("#8f52de") if dolu else Color("#3a2160"), Color("#e6ccff") if dolu else Color("#c69aff"), 14 if buyuk else 11)
	for s in [n, h]:
		s.content_margin_left = _px(34 if buyuk else 22, 10); s.content_margin_right = s.content_margin_left
	_giydir(b, n, h, 14 if buyuk else 11)
	b.custom_minimum_size = Vector2(_px(264, 120), _px(76, 46)) if buyuk else Vector2(0, _px(58, 38))
	b.add_theme_font_override("font", kayit.ana.kalin)
	b.add_theme_font_size_override("font_size", int(_px(31 if buyuk else 25, 16 if buyuk else 14)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, Color("#ffffff") if dolu else Color("#e2d6f2"))
	b.pressed.connect(f)
	return b

func _renk(kim: String, c: String, sec: bool, f: Callable) -> Button:
	var b := Button.new()
	b.set_meta("kim", kim)
	var boy := _px(56, 34)
	b.custom_minimum_size = Vector2(boy, boy)
	var L := []
	for uz in [false, true]:
		var st := StyleBoxFlat.new(); st.bg_color = Color(c); st.set_corner_radius_all(int(boy / 2)); st.anti_aliasing = true
		st.border_color = Color.WHITE if sec else (Color("#c69aff") if uz else Color(1, 1, 1, 0.22)); st.set_border_width_all(4 if sec else 2)
		if sec: st.shadow_color = Color(0.78, 0.6, 1, 0.55); st.shadow_size = 5
		L.append(st)
	_giydir(b, L[0], L[1], 0)
	var o := _halka(0); o.set_corner_radius_all(int(boy / 2) + 5); b.add_theme_stylebox_override("focus", o)
	b.pressed.connect(f)
	return b

## saç biçimi: adı yerine seçilen renklerle çizilmiş baş. Resimler kare kare hazırlanır (bir karede bir baş), o ana kadar eskisi durur.
var _bas_eski := {}
var _bas_sira := []
func _sac(id: String, ad: String) -> Button:
	var sec: bool = secim.hs == id
	var b := _dugme("sac_" + id, "", _sec.bind("hs", id), sec)
	var boy := _px(80, 54)
	b.custom_minimum_size = Vector2(boy, boy)
	b.tooltip_text = ad
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	r.texture = _bas_eski.get(secim.g + id)
	_bas_sira.append([r, secim.g + id, secim.duplicate()])
	_bas_sira[-1][2].hs = id
	return b

func _process(_dt: float) -> void:
	if not visible or _bas_sira.is_empty(): return
	var s: Array = _bas_sira.pop_front()
	if not is_instance_valid(s[0]): return
	var t := _kare(s[2], 0)
	# yalnız baş: figürün üstünden, karenin beşte ikisi kadar
	var im := (t.atlas as Texture2D).get_image().get_region(Rect2i(t.region))
	var r := Rect2(im.get_used_rect())
	var by := minf(roundf(t.region.size.y * 0.42), r.size.y)
	t.region = Rect2(t.region.position + r.position, Vector2(r.size.x, by))
	s[0].texture = t
	_bas_eski[s[1]] = t

## görünüşün bir yöndeki duruş karesi (sayfa: 8 satır yön, ilk sütun duruş)
func _kare(s: Dictionary, y: int) -> AtlasTexture:
	return Karakter.kesit(Karakter.gorunus(s), y)

func _satir(ad: String, ogeler: Array) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", int(_px(12, 8)))
	var l := _yazi(ad, 26, "#e2d7f2", false, 14)
	l.custom_minimum_size = Vector2(_px(196, 92), 0)
	r.add_child(l)
	var f := HFlowContainer.new(); f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for y in ["h_separation", "v_separation"]: f.add_theme_constant_override(y, int(_px(12, 8)))
	for o in ogeler: f.add_child(o)
	r.add_child(f)
	satirlar.add_child(r)

func _sec(k: String, v) -> void:
	secim[k] = v
	_kur()

# ------------------------------------------------------------------ ekran
var _son_adim := 0
func _kur() -> void:
	var od = get_viewport().gui_get_focus_owner()
	var kim: String = od.get_meta("kim", "") if tusla and od != null and is_ancestor_of(od) else ""
	var kay: int = kaydir.scroll_vertical if is_instance_valid(kaydir) and _son_adim == adim else 0
	if _son_adim != adim: kim = ("tur_" + mod_ if adim == 3 else "devam") if tusla else ""
	_son_adim = adim
	if kok != null:
		remove_child(kok); kok.queue_free()
	_bas_sira.clear()
	u = clampf(minf(size.x / 1920.0, size.y / 1080.0), 0.3, 1.6)
	kok = CenterContainer.new()
	add_child(kok)
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_px(26, 8)))
	kok.add_child(v)
	_ust(v)
	if adim == 3: _turler(v)
	else: _yaratma(v)
	_alt(v)
	if kim != "": _odakla(kim)
	if kay > 0:
		await get_tree().process_frame
		if is_instance_valid(kaydir): kaydir.scroll_vertical = kay

func _ust(v: VBoxContainer) -> void:
	var a := HBoxContainer.new()
	a.alignment = BoxContainer.ALIGNMENT_CENTER
	a.add_theme_constant_override("separation", int(_px(14, 8)))
	var L := ["Karakterin", "Sevdiğin kişi", "Oyun türü"]
	for i in 3:
		var bu := i + 1 == adim
		if i > 0: a.add_child(_yazi("›", 25, "#8a78a8", false, 13))
		a.add_child(_yazi("%d  %s" % [i + 1, L[i]], 25, "#d8b0ff" if bu else ("#b9a9d8" if i + 1 < adim else "#8a78a8"), bu, 13))
	if size.y >= 480.0: v.add_child(a)
	var b := _yazi(["Karakterini yarat", "Sevdiğin kişi", "Nasıl oynayacaksın?"][adim - 1], 46, "#ffffff", true, 22)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("outline_size", int(_px(10, 5)))
	b.add_theme_color_override("font_outline_color", Color(0.1, 0.04, 0.2, 0.85))
	v.add_child(b)

func _alt(v: VBoxContainer) -> void:
	var a := HBoxContainer.new()
	a.add_child(_dugme("geri", "Geri", _geri, false, true))
	var s := Control.new(); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(s)
	a.add_child(_dugme("devam", "Başla" if adim == 3 else "Devam", _devam, true, true))
	v.add_child(a)

# ------------------------------------------------------------------ oyun türü: yan yana üç kart; basınca seçilir, Başla (ya da çift tık) açar
func _turler(v: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(_px(28, 10)))
	v.add_child(h)
	for T in TURLER: h.add_child(_tur(T))

func _tur(T: Array) -> Button:
	var sec: bool = mod_ == T[0]
	var dar := size.y < 480.0
	var b := Button.new()
	b.set_meta("kim", "tur_" + T[0])
	var n := _kutu(Color(0.29, 0.155, 0.44, 0.95) if sec else Color(0.13, 0.086, 0.196, 0.9), Color("#c69aff") if sec else Color("#604878"), 18, 4 if sec else 2)
	var uz := _kutu(Color(0.33, 0.18, 0.5, 0.96) if sec else Color(0.2, 0.125, 0.31, 0.94), Color("#e0c4ff") if sec else Color("#a47ad0"), 18, 4 if sec else 2)
	if sec:
		for s in [n, uz]: s.shadow_color = Color(0.7, 0.42, 1, 0.45); s.shadow_size = int(_px(18, 8))
	_giydir(b, n, uz, 18)
	b.custom_minimum_size = Vector2(minf(_px(478, 210), (size.x - 60.0) / 3.0), _px(570, 190))
	b.pressed.connect(func():
		if tusla: _basla(T[0])
		else: _tur_sec(T[0]))
	b.focus_entered.connect(func(): if tusla: _tur_sec(T[0]))
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.double_click and e.button_index == MOUSE_BUTTON_LEFT: _basla(T[0]))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", int(_px(14, 3)))
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(_px(28, 10)))
	# resim: tam sayı katıyla büyütülür, arkasında kendi renginde yumuşak bir ışık
	var tx: Texture2D = load(T[4])
	var im := tx.get_image()
	if im.is_compressed(): im.decompress()
	var kes := im.get_used_rect()
	var at := AtlasTexture.new(); at.atlas = tx; at.region = kes
	var kat := maxf(1.0, floorf(_px(150, 52) / maxf(kes.size.x, kes.size.y)))
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(0, _px(176, 54))
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.draw.connect(func():
		var o := (r.size / 2.0).round()
		var ren := Color(T[5])
		if not dar:
			for i in 7: r.draw_circle(o, _px(96) * (1.0 - i * 0.12), Color(ren, 0.035 if not sec else 0.055))
		var b2 := Vector2(kes.size) * kat
		r.draw_texture_rect(at, Rect2((o - b2 / 2.0).round(), b2), false, Color.WHITE if sec else Color(0.86, 0.84, 0.92)))
	v.add_child(r)
	var ad := _yazi(T[1], 42, "#ffffff", true, 18); ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ad)
	var ac := _yazi(T[2], 26, "#efe6fb", false, 12); ac.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ac.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ac)
	if not dar:
		var cz := ColorRect.new(); cz.color = Color(0.78, 0.6, 1, 0.28); cz.custom_minimum_size = Vector2(0, 2); cz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(cz)
	for x in T[3]:
		if dar and x == T[3][1]: continue
		var m := _yazi(("" if dar else "•  ") + x, 24, "#d9cdea", false, 12); m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if dar: m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(m)
	return b

func _tur_sec(t: String) -> void:
	if mod_ == t: return
	mod_ = t
	_kur()

# ------------------------------------------------------------------ karakter: ortada tek panel, solda önizleme, sağda seçenekler
func _yaratma(v: VBoxContainer) -> void:
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	var st := _kutu(Color(0.1, 0.065, 0.165, 0.92), Color("#604878"), 20)
	st.set_content_margin_all(_px(28, 10))
	p.add_theme_stylebox_override("panel", st)
	var gen := minf(_px(1520, 700), size.x - 24.0)
	var yuk := minf(_px(760, 150), size.y - _px(344, 118))
	p.custom_minimum_size = Vector2(gen, yuk)
	v.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(_px(34, 12)))
	p.add_child(h)
	var sol := VBoxContainer.new()
	sol.custom_minimum_size = Vector2(gen * 0.29, 0)
	sol.alignment = BoxContainer.ALIGNMENT_CENTER
	sol.add_theme_constant_override("separation", int(_px(14, 5)))
	h.add_child(sol)
	var ic := yuk - st.content_margin_top * 2.0
	var kat := maxf(2.0, floorf((ic - _px(196, 58)) / 80.0) * 2.0)      # hücre 80 piksel: çizim tam sayı katıyla büyür
	var sahne := Control.new()
	sahne.custom_minimum_size = Vector2(0, 40.0 * kat + _px(26, 6))
	sahne.draw.connect(func():     # yerdeki ışık ve gölge
		var o := Vector2(sahne.size.x / 2.0, 39.0 * kat)
		sahne.draw_set_transform(o, 0.0, Vector2(1, 0.24))
		for i in 6: sahne.draw_circle(Vector2.ZERO, kat * (18.0 - i * 2.0), Color(0.62, 0.36, 0.98, 0.07))
		sahne.draw_circle(Vector2.ZERO, kat * 8.0, Color(0.03, 0.01, 0.07, 0.6)))
	on = TextureRect.new()
	on.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sahne.add_child(on)
	on.anchor_right = 1.0; on.offset_bottom = 40.0 * kat
	sol.add_child(sahne)
	var od := HBoxContainer.new(); od.alignment = BoxContainer.ALIGNMENT_CENTER
	od.add_theme_constant_override("separation", int(_px(12, 6)))
	od.add_child(_dugme("dondur", "Döndür", _dondur))
	od.add_child(_dugme("rastgele", "Rastgele", _rastgele))
	sol.add_child(od)
	if size.y >= 480.0:
		var nt := _yazi("Seçtiğin görünüş bütün oyunda, anılarda ve sahnelerde kullanılır." if adim == 1 else "Giriş sahnesinde kaybedeceğin kişi. Kadın ya da erkek, istediğin gibi seç.", 22, "#c9bfe2", false, 13)
		nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sol.add_child(nt)
	var cz := ColorRect.new(); cz.color = Color(0.78, 0.6, 1, 0.2); cz.custom_minimum_size = Vector2(2, 0)
	h.add_child(cz)
	kaydir = ScrollContainer.new()
	kaydir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kaydir.follow_focus = true
	h.add_child(kaydir)
	satirlar = VBoxContainer.new()
	satirlar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	satirlar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	satirlar.alignment = BoxContainer.ALIGNMENT_CENTER
	satirlar.add_theme_constant_override("separation", int(_px(20, 10)))
	kaydir.add_child(satirlar)
	_secenekler()
	_ciz()

func _renkler(ad: String, k: String, L: Array) -> void:
	var o := []
	for i in L.size(): o.append(_renk("%s_%d" % [k, i], L[i][0] if L[i] is Array else L[i], int(secim[k]) == i, _sec.bind(k, i)))
	_satir(ad, o)

func _secenekler() -> void:
	var V := Karakter.veri()
	var g: String = secim.g
	_satir("Cinsiyet", [_dugme("g_e", "Erkek", _cins.bind("e"), g == "e"), _dugme("g_k", "Kadın", _cins.bind("k"), g == "k")])
	_renkler("Ten", "skin", V.CC.skin)
	var yz := []
	for y in YUZ: yz.append(_dugme("yuz_%d" % y[0], y[1], _sec.bind("face", y[0]), int(secim.face) == int(y[0])))
	_satir("Yüz", yz)
	_renkler("Göz rengi", "eye", V.EYES)
	var hs := []
	for h in (V.HS_E if g == "e" else V.HS_K): hs.append(_sac(h[0], h[1]))
	hs.append(_sac("kel", "Kel"))
	_satir("Saç", hs)
	_renkler("Saç rengi", "hair", V.CC.hair)
	if g == "k":
		_satir("Kıyafet", [_dugme("tisort", "Tişört", _sec.bind("dress", false), not secim.dress), _dugme("elbise", "Elbise", _sec.bind("dress", true), bool(secim.dress))])
	_renkler("Elbise rengi" if (g == "k" and secim.dress) else "Tişört rengi", "shirt", V.CC.shirt)
	if not (g == "k" and secim.dress): _renkler("Pantolon", "pants", V.CC.pants)

func _ciz() -> void:
	on.texture = _kare(secim, YONLER[yon])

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
	if adim == 3:
		adim = 2
		secim = sevgili.get("_s", Karakter.varsayilan("k"))
	else:
		sevgili = {_s = secim.duplicate()}     # ikinci adımda seçtiklerin de durur
		adim = 1
		secim = kahraman.get("_s", Karakter.varsayilan("e"))
	_kur()

func _devam() -> void:
	if adim == 1:
		kahraman = Karakter.gorunus(secim); kahraman._s = secim.duplicate()
		adim = 2
		secim = sevgili.get("_s", Karakter.varsayilan("k" if secim.g == "e" else "e"))
		_kur()
	elif adim == 3: _basla(mod_)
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
