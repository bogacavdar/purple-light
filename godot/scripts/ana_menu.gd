## Ana menü: web'in ana menüsünün aynısı (belge: Oyun akışı › Açılış › Ana menü görünümü; Platformlar › Ana menü web'deki gibi).
## Arkada üç boyutlu gece sahnesi (menu_3b.gd; telefonda iki boyutlu menu_sahne.gd), üstte piksel logo ve neon parıltısı, solda mor düğme sütunu, sağ üstte simgeler.
## Ortak ahşap temanın dışındadır: düğmeleri "tema_yok" işaretlidir. Yerleşim web'in CSS ölçüleriyle (_yerlestir).
extends Control

const BELGE := "https://bogacavdar.github.io/purple-light/belge.html"
const SIMGE := {
	"basarim": [[3,0,3,6,"#c84a3a"],[10,0,3,6,"#3a6ab0"],[6,0,4,5,"#e8e0d0"],[5,6,6,1,"#a87a1a"],[4,7,8,7,"#f2c84b"],[5,14,6,1,"#a87a1a"],[3,8,1,5,"#a87a1a"],[12,8,1,5,"#a87a1a"],[6,9,4,3,"#ffe7a0"],[7,8,2,5,"#ffe7a0"],[5,7,2,1,"#fff3c8"]],
	"ayar": [[6,1,4,3,"#b9a9d8"],[6,12,4,3,"#b9a9d8"],[1,6,3,4,"#b9a9d8"],[12,6,3,4,"#b9a9d8"],[2,2,3,3,"#9a8ac0"],[11,2,3,3,"#9a8ac0"],[2,11,3,3,"#9a8ac0"],[11,11,3,3,"#9a8ac0"],[3,3,10,10,"#8a7ab0"],[4,3,8,1,"#d8ccf0"],[6,6,4,4,"#140c26"]],
	"cikis": [[1,1,9,14,"#3a2a4a"],[2,2,7,13,"#6a4426"],[3,3,5,5,"#8a5a30"],[3,9,5,5,"#8a5a30"],[7,8,1,1,"#f2b84b"],[10,7,5,2,"#d8b0ff"],[12,5,1,6,"#d8b0ff"],[13,6,1,4,"#d8b0ff"]],
}
var kayit
var oyun
var sahne
var logo: TextureRect
var kenar: TextureRect
var parilti: TextureRect
var sutun: VBoxContainer       # ana düğmeler
var yuva_pan: PanelContainer   # Yükle listesi
var yuvalar: VBoxContainer
var simgeler: BoxContainer
var rozet: Label
var bilgi: Label
var kalin: FontVariation
var pen: ColorRect = null      # açık pencere (Hakkında, notlar, kapandı)
var pen_kapat := Callable()
var olcu := {yazi = 24, boy = 62.0, dikey = 14.0, yatay = 24.0, kose = 16}
var rozet_t := 0.0
var uc_boyut := false         # arkada üç boyutlu sahne var
var geldi := true             # giriş bitti, menü basılabilir
var gorunus: Button

func kur(k) -> void:
	kayit = k
	oyun = k.oyun
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kalin = FontVariation.new()
	kalin.base_font = ThemeDB.fallback_font
	kalin.variation_embolden = 0.7
	uc_boyut = true
	sahne = (load("res://scripts/menu_3b.gd") if uc_boyut else load("res://scripts/menu_sahne.gd")).new()
	add_child(sahne)
	sahne.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parilti = _logo_kat("logo_parilti", false)
	kenar = _logo_kat("logo_kenar", false)
	logo = _logo_kat("logo", true)
	sutun = VBoxContainer.new()
	sutun.anchor_top = 1.0; sutun.anchor_bottom = 1.0
	sutun.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(sutun)
	yuva_pan = PanelContainer.new()
	yuva_pan.set_meta("tema_yok", true)
	var st := _kutu(Color(0.055, 0.039, 0.118, 0.88), Color(0.745, 0.588, 1, 0.45), 0)
	st.set_content_margin_all(12); st.shadow_size = 0
	yuva_pan.add_theme_stylebox_override("panel", st)
	yuva_pan.anchor_top = 1.0; yuva_pan.anchor_bottom = 1.0
	yuva_pan.grow_vertical = Control.GROW_DIRECTION_BEGIN
	yuvalar = VBoxContainer.new()
	yuvalar.add_theme_constant_override("separation", 8)
	yuva_pan.add_child(yuvalar)
	add_child(yuva_pan)
	simgeler = BoxContainer.new()
	simgeler.anchor_left = 1.0; simgeler.anchor_right = 1.0
	simgeler.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(simgeler)
	_rozet_kur(_simge("basarim", "Başarımlar", func(): oyun.basarim.ac()))
	_simge("ayar", "Ayarlar", func(): oyun.ayarlar.ac())
	_simge("cikis", "Çıkış", _cikis)
	bilgi = Label.new()
	bilgi.add_theme_color_override("font_color", Color("#f0e0ff"))
	bilgi.anchor_left = 0.5; bilgi.anchor_right = 0.5; bilgi.anchor_top = 1.0; bilgi.anchor_bottom = 1.0
	bilgi.offset_top = -40
	bilgi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bilgi.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(bilgi)
	if uc_boyut: _giris_kur()
	resized.connect(_yerlestir)
	_yerlestir()
	dugmeler()

## üç boyutlu sahnenin girişi: ilk ışık inince logo yanar, sonra menü bir kerede gelir; bir tuş girişi geçer
func _giris_kur() -> void:
	geldi = false
	for c in [logo, kenar, parilti, sutun, simgeler]: c.modulate.a = 0.0
	sahne.baslik.connect(func():
		var tw := create_tween().set_parallel()
		for c in [logo, kenar, parilti]: tw.tween_property(c, "modulate:a", 1.0, 0.8))
	sahne.menu_gelsin.connect(func():
		geldi = true
		var tw := create_tween().set_parallel()
		for c in [sutun, simgeler, gorunus]: tw.tween_property(c, "modulate:a", 1.0, 0.35))
	sahne.vurdu.connect(func(g: float):
		if oyun.ses != null: oyun.ses.cal("magic", 0.22 * g, randf_range(0.8, 1.1)))
	gorunus = _dugme("", func(): pass, false, true, true)
	gorunus.alignment = HORIZONTAL_ALIGNMENT_CENTER
	gorunus.pressed.connect(func():
		sahne.piksel = not sahne.piksel
		sahne.boyut_yenile()
		_gorunus_yaz())
	gorunus.modulate.a = 0.0
	gorunus.anchor_left = 1.0; gorunus.anchor_right = 1.0; gorunus.anchor_top = 1.0; gorunus.anchor_bottom = 1.0
	gorunus.offset_left = -210; gorunus.offset_right = -18; gorunus.offset_top = -62; gorunus.offset_bottom = -18
	gorunus.visible = not DisplayServer.is_touchscreen_available()
	add_child(gorunus)
	_gorunus_yaz()

func _gorunus_yaz() -> void:
	gorunus.text = "Görünüş: " + ("Piksel" if sahne.piksel else "Yumuşak")

func _logo_kat(ad: String, keskin: bool) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://art/ui/%s.png" % ad)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if keskin else CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

## yeni başarım sayısı: madalyanın sağ alt köşesinde sarı rozet
func _rozet_kur(b: Button) -> void:
	rozet = Label.new()
	rozet.add_theme_font_override("font", kalin)
	rozet.add_theme_font_size_override("font_size", 12)
	rozet.add_theme_color_override("font_color", Color("#2a2008"))
	var st := _kutu(Color("#f2c84b"), Color.TRANSPARENT, 9)
	st.set_border_width_all(0)
	st.content_margin_left = 6; st.content_margin_right = 6; st.content_margin_top = 1; st.content_margin_bottom = 1
	rozet.add_theme_stylebox_override("normal", st)
	rozet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rozet.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rozet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rozet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rozet.offset_left = 6; rozet.offset_right = 6; rozet.offset_top = 6; rozet.offset_bottom = 6
	b.add_child(rozet)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var v := Color(Ayarlar.vurgu)
	sahne.vurgu(v)
	parilti.modulate = Color(v, parilti.modulate.a)
	rozet_t -= dt
	if rozet_t <= 0.0:
		rozet_t = 0.5
		var n := 0
		for A in oyun.basarim.ACH:
			if oyun.basarim._yeni(A[0]): n += 1
		rozet.text = str(n)
		rozet.visible = n > 0

## web'in CSS ölçüleri: geniş ekran, dar ekran, alçak ekran (≤ 640 px; düğmeler küçülür, logo onların sağına ortalanır)
func _yerlestir() -> void:
	var W := size.x
	var H := size.y
	if W < 2.0 or H < 2.0: return
	var sol := maxf(24.0, W * 0.04)
	var genis := W >= 900.0
	var alcak := H <= 640.0
	var sw := minf(340.0, W * (0.26 if genis else 0.34))
	var alt := maxf(H * (0.05 if genis else 0.18), 22.0)
	var ara := 12.0
	var lw := minf(W - 260.0, 1500.0) if genis else minf(W * 0.82, W - 40.0)
	if genis and H <= 820.0: lw = minf(W - 300.0, 1100.0)
	var lx := W / 2.0
	var ly := H * 0.1
	olcu = {yazi = 24, boy = 62.0, dikey = 14.0, yatay = 24.0, kose = 16}
	if uc_boyut:     # ada görünsün: sütun biraz küçük
		olcu = {yazi = 20, boy = 52.0, dikey = 9.0, yatay = 22.0, kose = 14}
		sw = clampf(W * 0.22, minf(230.0, W * 0.4), 330.0)
		ara = 9.0
		ly = H * 0.075
		if genis: lw = minf(W - 300.0, minf(1280.0, minf(W * 0.66, H * 1.12)))
	if alcak:
		sw = minf(300.0, W * 0.3)
		alt = clampf(H * 0.03, 10.0, 22.0)
		ara = clampf(H * 0.016, 6.0, 12.0)
		var bos := W - sol - sw - (90.0 if genis else 0.0)     # dikey simge sütunu (72 + 18) logonun üstüne binmez; dar ekranda simgeler logonun üstünde, yatay
		lw = maxf(120.0, minf(bos - 48.0, 640.0))
		lx = sol + sw + bos / 2.0
		ly = maxf(70.0, H * 0.16)
		olcu = {yazi = int(clampf(H * 0.034, 12.0, 19.0)), boy = clampf(H * 0.095, 34.0, 52.0), dikey = clampf(H * 0.012, 4.0, 8.0), yatay = 18.0, kose = 12}
	var lt := logo.texture.get_size()
	var lk := lw / lt.x
	logo.position = Vector2(lx - lw / 2.0, ly).round()
	logo.size = Vector2(lw, lt.y * lk)
	var pay := 10.0 * lk     # parıltı resimleri logonun çevresinde 10 logo pikseli taşar (tools/menu_logo.py)
	for r in [parilti, kenar]:
		r.position = logo.position - Vector2(pay, pay)
		r.size = logo.size + Vector2(pay, pay) * 2.0
	sutun.add_theme_constant_override("separation", int(ara))
	sutun.offset_left = sol + 4; sutun.offset_right = sol + sw - 4
	sutun.offset_top = -alt - 4; sutun.offset_bottom = -alt - 4
	yuva_pan.offset_left = sol; yuva_pan.offset_right = sol + minf(380.0, W * 0.48)
	yuva_pan.offset_bottom = -maxf(H * 0.08, 14.0); yuva_pan.offset_top = yuva_pan.offset_bottom
	simgeler.vertical = genis
	simgeler.add_theme_constant_override("separation", 12 if genis else 10)
	var sb := 72.0 if genis else 56.0
	if uc_boyut: sb = 56.0
	var sk := 18.0 if genis else 14.0
	simgeler.offset_right = -sk; simgeler.offset_left = -sk; simgeler.offset_top = sk; simgeler.offset_bottom = sk
	for b in simgeler.get_children(): b.custom_minimum_size = Vector2.ONE * sb
	for b in sutun.get_children():
		if b is Button: _giydir(b)

# ------------------------------------------------------------------ düğmeler
static func _kutu(bg: Color, kn: Color, kose: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = kn
	s.set_border_width_all(2); s.set_corner_radius_all(kose)
	s.shadow_color = Color(0.02, 0.016, 0.055, 0.55); s.shadow_size = 2
	return s

## ölçüye göre görünüş; üstüne gelince ya da klavyeyle seçilince soldan ince ışık çubuğu çıkar, yazı kayar
func _giydir(b: Button) -> void:
	var dolu: bool = b.get_meta("dolu", false)
	var kucuk: bool = b.get_meta("kucuk", false)
	var orta: bool = b.get_meta("orta", false)
	var kose: int = 12 if kucuk else olcu.kose
	var zemin := Color(0.431, 0.235, 0.784, 0.72) if dolu else Color(0.063, 0.039, 0.133, 0.62)
	var normal := _kutu(zemin, Color("#d8b0ff") if dolu else Color(0.745, 0.588, 1, 0.38), kose)
	var uste := _kutu(Color(0.235, 0.118, 0.431, 0.78), Color("#c9a0ff"), kose)
	for s in [normal, uste]:
		s.content_margin_left = 16.0 if kucuk else olcu.yatay
		s.content_margin_right = s.content_margin_left
		s.content_margin_top = 4.0 if kucuk else olcu.dikey
		s.content_margin_bottom = s.content_margin_top
	if not orta: uste.content_margin_left += 16.0
	var secili: bool = not b.disabled and b.has_focus(true)
	b.add_theme_stylebox_override("normal", uste if secili else normal)
	for k in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(k, uste)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 16 if kucuk else olcu.yazi)
	var boy: float = 44.0 if kucuk else olcu.boy
	if b.get_meta("kilitli", false): boy = maxf(boy, olcu.yazi * 1.55 + 22.0 + olcu.dikey * 2.0)     # kilit yazısı ikinci satır
	if b.has_meta("ic"):     # iki satırlı düğme (Devam et): yazı da ışık çubuğuna yer açar
		var ic: VBoxContainer = b.get_meta("ic")
		ic.offset_left = uste.content_margin_left if secili or b.is_hovered() else normal.content_margin_left
		boy = maxf(boy, olcu.yazi * 1.4 + 23.0 + olcu.dikey)
	b.custom_minimum_size = Vector2(0, boy)

func _isik_cubugu(b: Button) -> void:
	if b.disabled or b.get_meta("orta", false) or not (b.is_hovered() or b.has_focus(true)): return
	var x: float = 16.0 if b.get_meta("kucuk", false) else olcu.yatay
	b.draw_rect(Rect2(x - 3, b.size.y / 2.0 - 8, 12, 16), Color(0.69, 0.478, 1, 0.25))
	b.draw_rect(Rect2(x, b.size.y / 2.0 - 5, 6, 10), Color("#d8b0ff"))

func _dugme(yazi: String, f: Callable, dolu := false, kucuk := false, orta := false) -> Button:
	var b := Button.new()
	b.set_meta("tema_yok", true)
	b.set_meta("dolu", dolu); b.set_meta("kucuk", kucuk); b.set_meta("orta", orta)
	b.text = yazi
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", kalin)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color("#efe6ff"))
	b.focus_entered.connect(_giydir.bind(b))
	b.focus_exited.connect(_giydir.bind(b))
	b.draw.connect(_isik_cubugu.bind(b))
	if uc_boyut:
		b.mouse_entered.connect(_odak.bind(b)); b.focus_entered.connect(_odak.bind(b))
		b.mouse_exited.connect(_odak.bind(null)); b.focus_exited.connect(_odak.bind(null))
	b.pressed.connect(func():
		b.release_focus()     # açılan pencerenin arkasında Enter bu düğmeye basmasın
		f.call())
	_giydir(b)
	return b

## kamera, üzerine gelinen düğmeye göre hafifçe döner
func _odak(b) -> void:
	sahne.odakla(b.get_meta("odak", "") if b != null else "")

func _odakli(b: Button, ad: String) -> Button:
	b.set_meta("odak", ad)
	return b

## Devam et: büyük yazı, altında küçük yazıyla seviye ve gün
func _iki_satir(b: Button, ust: String, alt: String) -> void:
	var k := VBoxContainer.new()
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_theme_constant_override("separation", -3)
	b.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in [[ust, olcu.yazi + 1, 1.0], [alt, 15, 0.92]]:
		var l := Label.new()
		l.text = s[0]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.add_theme_font_override("font", kalin)
		l.add_theme_font_size_override("font_size", s[1])
		l.add_theme_color_override("font_color", Color(Color("#fbf3ff"), s[2]))
		k.add_child(l)
	b.set_meta("ic", k)
	b.mouse_entered.connect(_giydir.bind(b)); b.mouse_exited.connect(_giydir.bind(b))
	_giydir(b)

func _simge(ad: String, ipucu: String, f: Callable) -> Button:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for r in SIMGE[ad]: im.fill_rect(Rect2i(r[0], r[1], r[2], r[3]), Color(r[4]))
	var b := Button.new()
	b.set_meta("tema_yok", true)
	b.icon = ImageTexture.create_from_image(im)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.tooltip_text = ipucu
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var n := _kutu(Color(0.063, 0.039, 0.133, 0.62), Color(0.745, 0.588, 1, 0.38), 16)
	var u := _kutu(Color(0.235, 0.118, 0.431, 0.78), Color("#c9a0ff"), 16)
	var o := _kutu(Color.TRANSPARENT, Color("#c9a0ff"), 16)
	o.draw_center = false; o.shadow_size = 0
	for s in [n, u]: s.set_content_margin_all(13)
	b.add_theme_stylebox_override("normal", n)
	for k in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(k, u)
	b.add_theme_stylebox_override("focus", o)
	b.pressed.connect(func():
		b.release_focus()
		f.call())
	simgeler.add_child(b)
	return b

static func _bosalt(k: Node) -> void:
	for c in k.get_children():
		k.remove_child(c)
		c.queue_free()

func dugmeler() -> void:
	_bosalt(sutun)
	yuva_pan.visible = false
	sutun.visible = true
	var son: String = kayit.en_yeni()
	if son != "":
		var ky: Dictionary = Kayit.oku(son)
		var gir := func():
			Kayit.devam = true
			kayit.yukle(kayit.en_yeni())
		if uc_boyut:
			var dv := _odakli(_dugme("", _dal.bind(gir), true), "devam")
			_iki_satir(dv, "Devam et", "Seviye %d · %d. gün" % [int(ky.env.sv), int(ky.zaman_oyun.gun)])
			sutun.add_child(dv)
		else: sutun.add_child(_dugme("Devam et · Seviye %d" % int(ky.env.sv), gir, true))
	sutun.add_child(_odakli(_dugme("Yeni oyun", func(): kayit.yaratici.ac()), "yeni"))
	var yk := _odakli(_dugme("Yükle", _yukle_listesi), "yukle")
	if son == "": _soldur(yk)
	sutun.add_child(yk)
	sutun.add_child(_odakli(_arena(), "arena"))
	if not WebKayit.oku().is_empty(): sutun.add_child(_dugme("Web oyunundaki kaydı aç", _web_listesi))
	sutun.add_child(_odakli(_dugme("Hakkında", _hakkinda), "hakkinda"))
	var alt := VBoxContainer.new()
	alt.add_theme_constant_override("separation", 10)
	var v := Label.new()
	v.text = "Versiyon " + str(oyun.SURUM).get_slice("· ", 1)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 14 if uc_boyut else 12)
	v.add_theme_color_override("font_color", Color(0.953, 0.925, 0.847, 0.85 if uc_boyut else 0.6))
	alt.add_child(v)
	var n := LinkButton.new()
	n.text = "Güncelleme notları"
	n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	n.add_theme_font_size_override("font_size", 15 if uc_boyut else 13)
	if uc_boyut:     # denizin üstünde okunsun
		for y in [v, n]:
			y.add_theme_constant_override("outline_size", 5)
			y.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12, 0.7))
	n.add_theme_color_override("font_color", Color("#dcc2ff") if uc_boyut else Color(Color("#c9a0ff"), 0.9))
	n.add_theme_color_override("font_hover_color", Color("#e2c8ff"))
	n.pressed.connect(_notlar)
	alt.add_child(n)
	sutun.add_child(alt)

## Devam et: menü söner, kamera adaya dalar, ekran kararınca oyun açılır
func _dal(f: Callable) -> void:
	if not geldi: return
	geldi = false
	var tw := create_tween().set_parallel()
	for c in [logo, kenar, parilti, sutun, simgeler, gorunus]: tw.tween_property(c, "modulate:a", 0.0, 0.35)
	sahne.dal(f)

## karakter yaratma açıkken menünün yazıları ve düğmeleri arkadan görünmesin
func yazilar(ac: bool) -> void:
	for c in [logo, kenar, parilti, sutun, simgeler, bilgi]: c.visible = ac
	if gorunus != null: gorunus.visible = ac
	if not ac: yuva_pan.visible = false

func _soldur(b: Button) -> void:
	b.disabled = true
	b.modulate.a = 0.45
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW

# Arena: iyi ya da kötü son başarımı kazanılınca ya da hile modu açıkken açılır
func _arena_acik() -> bool:
	return Hile.mod or oyun.basarim.got.has("iyison") or oyun.basarim.got.has("kotuson")

func _arena_gir() -> void:
	if not _arena_acik():
		oyun.ses.cal("bad")
		bilgi.text = "Arena kilitli: oyunu bitirince ya da hile modu açıkken açılır."
		return
	Kayit.bekleyen = {arena = true}
	get_tree().reload_current_scene()

func _arena() -> Button:
	var acik := _arena_acik()
	var b := _dugme("", _arena_gir, false, false, true)
	b.set_meta("kilitli", not acik)
	_giydir(b)
	if acik: b.tooltip_text = "Dövüş mekaniklerini dene"     # kilitliyken neden kapalı olduğu düğmenin içinde yazar
	var k := VBoxContainer.new()
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_theme_constant_override("separation", -2)
	b.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var satir := [["⚔ Arena", olcu.yazi, 1.0]]
	if not acik: satir.append(["Kilitli · oyunu bitir ya da hile modunu aç", 13 if uc_boyut else 11, 0.92])
	for s in satir:
		var l := Label.new()
		l.text = s[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.add_theme_font_override("font", kalin)
		l.add_theme_font_size_override("font_size", s[1])
		l.add_theme_color_override("font_color", Color(Color("#efe6ff"), s[2]))
		k.add_child(l)
	return b

func _liste_ac() -> void:
	_bosalt(yuvalar)
	sutun.visible = false
	yuva_pan.visible = true

func _yukle_listesi() -> void:
	_liste_ac()
	for y in Kayit.YUVALAR:
		var d: Dictionary = Kayit.oku(y)
		var ad := "Otomatik kayıt" if y == "oto" else "Kayıt %s" % y
		var b := _dugme(ad + (" · boş" if d.is_empty() else " · Sv %d · Gün %d" % [int(d.env.sv), int(d.zaman_oyun.gun)]), kayit.yukle.bind(y), false, true)
		if d.is_empty(): _soldur(b)
		yuvalar.add_child(b)
	yuvalar.add_child(_dugme("Geri", dugmeler, false, true))

## web oyununun kayıtları (aynı tarayıcıda); seçilen Godot kaydına çevrilip açılır, web kaydı değişmez
func _web_listesi() -> void:
	_liste_ac()
	var W := WebKayit.oku()
	for y in WebKayit.YUVALAR:
		if not W.has(y[0]): continue
		var v: Dictionary = W[y[0]]
		var dt: Dictionary = v.data
		var b := _dugme("%s · Sv %d · %d Vio · Gün %d" % [y[1], int(v.get("lvl", 1)), int(v.get("coins", 0)), int(dt.get("dy", 1))], kayit._web_ac.bind(dt), false, true)
		b.tooltip_text = WebKayit.tarih(float(v.get("t", 0)))
		yuvalar.add_child(b)
	yuvalar.add_child(_dugme("Geri", dugmeler, false, true))

# ------------------------------------------------------------------ pencereler (dışına basmak, Esc ve düğme aynı)
func _pencere(genislik: float, dugme: String, kapaninca := Callable()) -> VBoxContainer:
	_kapat()
	pen_kapat = kapaninca
	pen = ColorRect.new()
	pen.color = Color(0.02, 0.016, 0.055, 0.72)
	pen.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE: _kapat())
	var orta := CenterContainer.new()
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.custom_minimum_size.x = minf(genislik, size.x - 32.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	var ic := VBoxContainer.new()
	ic.add_theme_constant_override("separation", 10)
	var b := Button.new()
	b.text = dugme
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(_kapat)
	v.add_child(ic); v.add_child(b)
	p.add_child(v); orta.add_child(p); pen.add_child(orta); add_child(pen)
	pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.grab_focus.call_deferred()
	return ic

func _kapat() -> void:
	if pen == null: return
	pen.queue_free()
	pen = null
	if pen_kapat.is_valid(): pen_kapat.call()

## klavye: hiçbir şey seçili değilken ok, Tab ya da Enter ilk düğmeyi seçer
func _klavye(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or pen != null or kayit.yaratici.visible or oyun.ayarlar.acik() or oyun.basarim.acik(): return
	if get_viewport().gui_get_focus_owner() != null: return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right", "ui_focus_next", "ui_accept"]:
		if not e.is_action_pressed(a): continue
		for b in (yuvalar if yuva_pan.visible else sutun).get_children():
			if b is Button and not b.disabled:
				get_viewport().set_input_as_handled()
				b.grab_focus()
				return

func _input(e: InputEvent) -> void:
	if not geldi and is_visible_in_tree():     # giriş sürerken: basış girişi geçer, düğmelere gitmez
		if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
			sahne.gec()
			get_viewport().set_input_as_handled()
		return
	if is_visible_in_tree(): _klavye(e)
	if pen != null and is_visible_in_tree() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_kapat()

func _yazi(k: Node, bb: String, boy: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.text = bb
	for f in ["normal_font_size", "bold_font_size"]: r.add_theme_font_size_override(f, boy)
	r.add_theme_font_override("bold_font", kalin)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.meta_clicked.connect(func(m): OS.shell_open(str(m)))
	k.add_child(r)
	return r

func _hakkinda() -> void:
	var k := _pencere(460.0, "Tamam")
	_yazi(k, "[center][color=#c070ff][b]Purple Light[/b][/color][/center]", 40)
	_yazi(k, "[center]Bir [color=#f2c84b][b]“Boğaçhan Çavdar”[/b][/color] oyunu.[/center]", 18)
	_yazi(k, "[center]Tasarım belgesine [color=#c9a0ff][b][url=%s]buradan ulaşabilirsiniz[/url][/b][/color].[/center]" % BELGE, 15)

## yalnız son sürümün notu (data/surum_notu.json; yayında tools/surum_notu.py yazar)
func _notlar() -> void:
	var k := _pencere(640.0, "Tamam")
	_yazi(k, "[center][color=#c070ff][b]Güncelleme notları[/b][/color][/center]", 26)
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = minf(size.y * 0.55, 460.0)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.add_child(s)
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/surum_notu.json"))
	_yazi(s, str(d.bb) if d is Dictionary else "", 15)

func _cikis() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()
		return
	AudioServer.set_bus_mute(0, true)     # tarayıcı sekmesi kapatılamaz: web'deki gibi kapandı ekranı
	var k := _pencere(440.0, "Ana menüye dön", func(): AudioServer.set_bus_mute(0, false))
	pen.color = Color("#05061a")
	_yazi(k, "[center][b]Purple Light kapandı.[/b][/center]", 22)
	_yazi(k, "[center]Oyunun kaydedildi.[/center]", 15)
