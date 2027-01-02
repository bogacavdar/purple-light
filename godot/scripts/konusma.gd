## Konuşma penceresi (web say): konuşanın resmi, adı, yazı ve seçenekler.
## Boğaç'ın kuralı (3 Kasım 2026): pencerenin dışına basmak, Esc ya da X "Anladım" sayılır: yalnız kapatan seçenek → tek seçenek → ana (pri) seçenek.
extends Control

var telefon := DisplayServer.is_touchscreen_available()
var oyun
var kutu: PanelContainer
var portre: TextureRect
var ad: Label
var yazi: RichTextLabel
var secenekler: VBoxContainer      # seçenek sıraları; çoğu konuşmada tek sıra
var liste: Array = []   # [{t, f, pri}]
# onay kutusu (web confirmBox #q2cf): ortada krem kâğıt kutu, arkası hafif karartılı; Enter = evet, Esc ve dışına basmak = Vazgeç
var onay_kat: ColorRect
var onay_kutu: PanelContainer
var onay_yazi: RichTextLabel
var onay_evet: Button
var onay_hayir: Button
var onay_f := Callable()

func kur(o) -> void:
	oyun = o
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	kutu = PanelContainer.new()
	kutu.set_meta("tema_yok", true)      # dünyadaki yazılarla aynı aile (belge Dünyadaki yazılar)
	var st := Tema.soz_kutu(18, 14)
	st.bg_color.a = 0.97
	kutu.add_theme_stylebox_override("panel", st)
	kutu.custom_minimum_size = Vector2(660, 0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	portre = TextureRect.new()
	portre.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portre.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portre.custom_minimum_size = Vector2(92, 100) if telefon else Vector2(144, 152)      # bilgisayar ve televizyonda koltuktan okunsun
	h.add_child(portre)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	ad = Label.new(); Tema.soz_yazi(ad, 17 if telefon else 23); ad.add_theme_color_override("font_color", Color("#d9b8ff"))
	yazi = RichTextLabel.new(); yazi.bbcode_enabled = true; yazi.fit_content = true; yazi.scroll_active = false; yazi.custom_minimum_size = Vector2(516, 0)
	yazi.add_theme_color_override("default_color", Tema.SOZ_YAZI)
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]: yazi.add_theme_font_size_override(k, 16 if telefon else 22)
	secenekler = VBoxContainer.new()
	secenekler.add_theme_constant_override("separation", 8)
	v.add_child(ad); v.add_child(yazi); v.add_child(secenekler)
	h.add_child(v)
	kutu.add_child(h)
	add_child(kutu)
	kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 70)
	kutu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	gui_input.connect(_dis)
	onay_kat = ColorRect.new()
	onay_kat.color = Color(0, 0, 0, 0.35)
	onay_kat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	onay_kat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	onay_kat.visible = false
	add_child(onay_kat)
	onay_kutu = PanelContainer.new()
	var ks := StyleBoxFlat.new(); ks.bg_color = Tema.SOZ_ZEMIN; ks.border_color = Tema.SOZ_KENAR; ks.set_border_width_all(2); ks.set_corner_radius_all(8)
	ks.content_margin_left = 16; ks.content_margin_right = 16; ks.content_margin_top = 14; ks.content_margin_bottom = 14
	ks.shadow_color = Color(0, 0, 0, 0.5); ks.shadow_size = 12; ks.shadow_offset = Vector2(0, 10)
	onay_kutu.add_theme_stylebox_override("panel", ks)
	onay_kutu.set_meta("tema_yok", true)
	onay_kutu.custom_minimum_size = Vector2(400 if telefon else 520, 0)
	var ov := VBoxContainer.new(); ov.add_theme_constant_override("separation", 12)
	onay_yazi = RichTextLabel.new(); onay_yazi.bbcode_enabled = true; onay_yazi.fit_content = true; onay_yazi.scroll_active = false
	onay_yazi.custom_minimum_size = Vector2(368 if telefon else 488, 0)
	onay_yazi.add_theme_color_override("default_color", Tema.SOZ_YAZI)
	for k in ["normal_font_size", "bold_font_size"]: onay_yazi.add_theme_font_size_override(k, 16 if telefon else 21)
	var oh := HBoxContainer.new(); oh.add_theme_constant_override("separation", 8)
	onay_evet = _onay_tus(true); onay_hayir = _onay_tus(false)
	onay_evet.pressed.connect(_onay_kapat.bind(true)); onay_hayir.pressed.connect(_onay_kapat.bind(false))
	oh.add_child(onay_evet); oh.add_child(onay_hayir)
	ov.add_child(onay_yazi); ov.add_child(oh)
	onay_kutu.add_child(ov)
	onay_kutu.visible = false
	add_child(onay_kutu)

func _onay_tus(pri: bool) -> Button:
	var b := Button.new()
	_tus_giydir(b, pri)
	return b

## konuşma düğmesi: asıl seçenek dolu mor, öbürleri koyu mor
func _tus_giydir(b: Button, pri: bool) -> void:
	b.set_meta("tema_yok", true)
	b.set_meta("pri", pri)
	b.add_theme_font_size_override("font_size", 15 if telefon else 20)
	b.custom_minimum_size = Vector2(0, 36 if telefon else 46)
	for d in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := Tema.soz_kutu(16, 5)
		sb.shadow_size = 0
		sb.bg_color = Color("#7a3fc4") if pri else Color("#2a1b45")
		if d == "hover": sb.bg_color = sb.bg_color.lightened(0.14)
		elif d == "pressed": sb.bg_color = sb.bg_color.darkened(0.2)
		if pri or d == "hover": sb.border_color = Color("#c9a0ff")
		if d == "focus": sb.border_color = Color("#ffe27a")
		b.add_theme_stylebox_override(d, sb)
	var yc := Color.WHITE if pri else Tema.SOZ_YAZI
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, yc)

## evet/vazgeç sorusu (web confirmBox): f yalnızca evet denince çalışır
func onay(metin: String, f: Callable, evet := "Evet", hayir := "Vazgeç") -> void:
	onay_f = f
	onay_yazi.text = metin.replace("<b>", "[b]").replace("</b>", "[/b]").replace("<br>", "\n")
	onay_evet.text = evet; onay_hayir.text = hayir
	kutu.visible = false
	onay_kat.visible = true; onay_kutu.visible = true
	onay_kat.position = Vector2.ZERO; onay_kat.size = get_viewport_rect().size
	liste = []
	visible = true
	onay_kutu.reset_size()
	onay_kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	onay_evet.grab_focus.call_deferred()

func _onay_kapat(ok: bool) -> void:
	if not onay_kutu.visible: return
	onay_kutu.visible = false; onay_kat.visible = false; kutu.visible = true
	visible = false
	var f := onay_f
	onay_f = Callable()
	if ok and f.is_valid(): f.call()

## secs: [{t: "Anladım", f: Callable, pri: true, kapat: true}]
func ac(kim: String, por, metin: String, secs: Array = []) -> void:
	if oyun.gizli != null and kim == "Yaşlı Kemal": metin = oyun.gizli.kemal_saat(metin)
	if secs.is_empty():
		secs = [{t = "Anladım", kapat = true}]
	if oyun.hikaye != null: secs = oyun.hikaye.ekle(kim, por, secs)
	liste = secs
	onay_kutu.visible = false; onay_kat.visible = false; kutu.visible = true
	ad.text = kim
	ad.visible = kim != ""
	portre.texture = por
	portre.visible = por != null
	yazi.text = Kol.metin(metin.replace("<b>", "[b]").replace("</b>", "[/b]").replace("<i>", "[i]").replace("</i>", "[/i]").replace("<br>", "\n"))
	for c in secenekler.get_children():
		c.queue_free()
	var sira: HBoxContainer = null
	var en := 0.0
	var sinir := maxf(516.0, get_viewport_rect().size.x - 180.0)
	for s in secs:
		var b := Button.new()
		b.text = s.t
		_tus_giydir(b, s.get("pri", false) or secs.size() == 1)
		b.pressed.connect(_sec.bind(s))
		if s.get("soluk", false):
			b.disabled = true
			b.modulate.a = 0.45
			b.tooltip_text = "Vio yetmiyor"
		if sira == null: sira = _sira()
		sira.add_child(b)
		var bw := b.get_combined_minimum_size().x + 8.0
		if en > 0.0 and en + bw > sinir:
			sira.remove_child(b)
			sira = _sira(); en = 0.0
			sira.add_child(b)
		en += bw
	visible = true
	acildi = Time.get_ticks_msec()
	if not telefon:      # ekranın yarısından biraz geniş
		var w := clampf(get_viewport_rect().size.x * 0.54, 780.0, 1080.0)
		kutu.custom_minimum_size.x = w
		yazi.custom_minimum_size.x = w - 198.0
	if telefon:      # telefonda kutu geniş, alçak ve en altta: konuşan karakterler görünür kalır
		var genis := clampf(get_viewport_rect().size.x - 120.0, 340.0, 860.0)
		kutu.custom_minimum_size.x = genis
		yazi.custom_minimum_size.x = genis - 120.0
	kutu.reset_size()
	kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6 if telefon else 70)
	_otur()

func _sira() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	secenekler.add_child(h)
	return h

func _sec(s) -> void:
	visible = false
	kapandi = Engine.get_process_frames()
	if s.has("f"):
		s.f.call()

## dışına basmak = "Anladım" (web dlgOut)
func _cik() -> void:
	if onay_kutu.visible:
		_onay_kapat(false)
		return
	var s = null
	for x in liste:
		if x.get("kapat", false):
			s = x
	if s == null and liste.size() == 1:
		s = liste[0]
	if s == null:
		for x in liste:
			if x.get("pri", false):
				s = x
	if s == null:
		s = liste[0]
	_sec(s)

func _dis(e: InputEvent) -> void:
	var k: Control = onay_kutu if onay_kutu.visible else kutu
	if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and not k.get_global_rect().has_point(e.position):
		_cik()

## konuşmayı kapatan tuş aynı karede oyuna da geçmesin (F yeniden konuşturmasın, Boşluk atılmasın, sayı kemeri değiştirmesin)
var kapandi := -9
var acildi := 0
func az_once() -> bool:
	return Engine.get_process_frames() - kapandi <= 1

## klavyeyle ilerleme: tek seçenek, sarı seçenek, "Anladım"; hiçbiri yoksa ilk açık seçenek
func _ilk() -> Variant:
	var L := liste.filter(func(x): return not x.get("soluk", false))
	if L.is_empty(): return null
	for k in ["pri", "kapat"]:
		for x in L:
			if x.get(k, false): return x
	return L[0]

## F (kolda A), Enter ve Boşluk ilerletir, sayı tuşları sıradaki seçeneği seçer (belge Sistemler › Konuşma penceresi)
func _input(e: InputEvent) -> void:
	if not visible or onay_kutu.visible or not is_visible_in_tree() or e.is_echo() or not e.is_pressed(): return
	if e is InputEventKey and (e.alt_pressed or e.ctrl_pressed or e.meta_pressed): return
	var s = null
	if e.is_action_pressed("topla") or (e is InputEventKey and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
		if Time.get_ticks_msec() - acildi > 150: s = _ilk()
	elif e is InputEventKey:
		var n := int(e.physical_keycode) - KEY_1
		if n < 0 or n > 8: n = int(e.physical_keycode) - KEY_KP_1
		if n < 0 or n > 8: return
		if n < liste.size() and not liste[n].get("soluk", false): s = liste[n]
	else: return
	get_viewport().set_input_as_handled()
	if s != null: _sec(s)

func _unhandled_input(e: InputEvent) -> void:
	if visible and onay_kutu.visible and e is InputEventKey and e.pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		_onay_kapat(true)
		return
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cik()

## yazının satır sayısı ancak çizilince belli olur: kutu sonraki karelerde içeriğine oturur, altında boşluk kalmaz
func _otur() -> void:
	for i in 2:
		await get_tree().process_frame
		if not kutu.is_visible_in_tree(): return
		kutu.reset_size()
		kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6 if telefon else 70)
