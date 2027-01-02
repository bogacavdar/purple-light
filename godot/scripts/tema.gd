extends Node
class_name Tema
## Oyunun ortak arayüz görünüşü (belge Godot › Arayüz teması; 5 Aralık 2026, Boğaç: "menü tasarımları ... hepsini düzenle").
## Bütün pencereler koyu ahşap çerçeveli, sıcak koyu deri zeminli; düğmeler ahşap; yazılar krem, başlıklar ve vurgular altın.
## Resimler varsa (art/ui/panel.png, art/ui/dugme.png; ComfyUI) dokulu, yoksa aynı renklerde düz çizilir.
## Kökteki pencereye bir Theme verilir; ayrıca sahneye eklenen her düğüm bir kez elden geçirilir: kendi koyu düz rengini
## veren pencere ve düğmeler ortak görünüşe çevrilir (renkli, anlamı olan düğmelere ve oyun içi işaretlere dokunulmaz).

const ZEMIN := Color("#2b1d14")
const CERCEVE := Color("#8a6a3e")
const ALTIN := Color("#e2b45a")
const YAZI := Color("#f3e6c8")
const SOLUK := Color("#c9b48e")
const DUGME := Color("#5a3d24")
const DUGME_U := Color("#74502f")
const DUGME_B := Color("#3e2a19")

static var tema: Theme
static var panel_sb: StyleBox
static var kart_sb: StyleBox
static var dugme_sb := {}
static var dunya: FontFile     # dünyadaki yazılar: kameranın büyütmesi kadar ayrıntılı çizilir (belge Yazıların netliği)
static var _olcekli := {}

## büyütülmüş sahnede çizilen yazı için, o büyütme kadar ayrıntılı yazı tipi
static func yazi_tipi(k: float) -> FontFile:
	k = snappedf(maxf(1.0, k), 0.05)
	if not _olcekli.has(k):
		if _olcekli.size() > 6: _olcekli.clear()     # pencere sürüklenerek büyütülürken birikmesin
		var f: FontFile = dunya.duplicate()
		f.oversampling = k
		_olcekli[k] = f
	return _olcekli[k]

# ------------------------------------------------------------------ dünyadaki yazılar (kişi adı, düşünce ve konuşma balonu, görev işareti): tek aile
## koyu mor zemin, ince mor çerçeve, krem yazı; ekranda hep aynı boyda (belge Sistemler › Arayüz › Dünyadaki yazılar)
static var SOZ_BOY := 16 if DisplayServer.is_touchscreen_available() else 20      # telefonda yer dar
const SOZ_ZEMIN := Color(0.098, 0.063, 0.169, 0.93)
const SOZ_KENAR := Color("#a47ad0")
const SOZ_YAZI := Color("#fff3dc")
static var _soz_font: FontVariation

static func soz_font() -> Font:
	if _soz_font == null:
		_soz_font = FontVariation.new()
		_soz_font.base_font = ThemeDB.fallback_font
		_soz_font.variation_embolden = 0.35
	return _soz_font

static func soz_kutu(yatay := 12.0, dikey := 6.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = SOZ_ZEMIN; s.border_color = SOZ_KENAR
	s.set_border_width_all(2); s.set_corner_radius_all(8)
	s.content_margin_left = yatay; s.content_margin_right = yatay
	s.content_margin_top = dikey; s.content_margin_bottom = dikey
	s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 4; s.shadow_offset = Vector2(0, 2)
	return s

static func soz_yazi(l: Label, boy := -1) -> void:
	if boy < 0: boy = SOZ_BOY
	l.set_meta("tema_yok", true)
	l.add_theme_font_override("font", soz_font())
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", SOZ_YAZI)

## balonun altındaki küçük ok
static func soz_ok(c: Control) -> void:
	c.draw.connect(func():
		var x := roundf(c.size.x / 2.0)
		var y := c.size.y
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y - 2), Vector2(x + 9, y - 2), Vector2(x, y + 8)]), SOZ_KENAR)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 6.5, y - 2.5), Vector2(x + 6.5, y - 2.5), Vector2(x, y + 4.8)]), Color(SOZ_ZEMIN, 1.0)))

static func _doku(yol: String, kenar: int, ic: int) -> StyleBox:
	if not ResourceLoader.exists(yol): return null
	var s := StyleBoxTexture.new()
	s.texture = load(yol)
	s.texture_margin_left = kenar; s.texture_margin_right = kenar
	s.texture_margin_top = kenar; s.texture_margin_bottom = kenar
	s.content_margin_left = ic; s.content_margin_right = ic
	s.content_margin_top = ic * 0.7; s.content_margin_bottom = ic * 0.7
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return s

static func _duz(bg: Color, kenar: Color, k := 2, r := 6, ic := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = kenar
	s.set_border_width_all(k); s.set_corner_radius_all(r)
	s.content_margin_left = ic; s.content_margin_right = ic
	s.content_margin_top = ic * 0.7; s.content_margin_bottom = ic * 0.7
	s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = 6; s.shadow_offset = Vector2(0, 3)
	return s

static func kur(kok: Window) -> void:
	var d = _doku("res://art/ui/panel.png", 18, 24)
	panel_sb = d if d != null else _duz(Color(ZEMIN, 0.97), CERCEVE, 3, 8, 14)
	kart_sb = _duz(Color(ZEMIN, 0.9), Color(CERCEVE, 0.9), 2, 6, 10)
	var db = _doku("res://art/ui/dugme.png", 12, 12)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s: StyleBox
		if db != null:
			s = db.duplicate()
			s.modulate_color = {"normal": Color.WHITE, "hover": Color(1.18, 1.12, 1.0), "pressed": Color(0.8, 0.75, 0.7), "disabled": Color(0.6, 0.6, 0.6, 0.7), "focus": Color(1.1, 1.05, 0.95)}[k]
		else:
			var bg: Color = {"normal": DUGME, "hover": DUGME_U, "pressed": DUGME_B, "disabled": Color(DUGME, 0.5), "focus": DUGME_U}[k]
			s = _duz(bg, ALTIN if k == "hover" or k == "focus" else Color("#a07a48"), 2, 5, 10)
			s.shadow_size = 2 if k != "pressed" else 0
		dugme_sb[k] = s
	var t := Theme.new()
	t.default_font_size = 14
	t.set_stylebox("panel", "PanelContainer", panel_sb)
	t.set_stylebox("panel", "Panel", panel_sb)
	t.set_stylebox("panel", "TooltipPanel", _duz(Color("#1e140d"), ALTIN, 1, 4, 8))
	t.set_color("font_color", "TooltipLabel", YAZI)
	for k in dugme_sb: t.set_stylebox(k, "Button", dugme_sb[k])
	for c in ["font_color", "font_focus_color"]: t.set_color(c, "Button", YAZI)
	t.set_color("font_hover_color", "Button", Color("#fff6dc"))
	t.set_color("font_pressed_color", "Button", ALTIN)
	t.set_color("font_disabled_color", "Button", Color(SOLUK, 0.6))
	t.set_color("font_color", "Label", YAZI)
	t.set_color("default_color", "RichTextLabel", YAZI)
	t.set_color("font_color", "CheckButton", YAZI)
	t.set_color("font_color", "CheckBox", YAZI)
	t.set_stylebox("normal", "LineEdit", _duz(Color("#1a110b"), CERCEVE, 2, 4, 8))
	t.set_stylebox("focus", "LineEdit", _duz(Color("#1a110b"), ALTIN, 2, 4, 8))
	t.set_color("font_color", "LineEdit", YAZI)
	var ray := _duz(Color("#1a110b"), Color(CERCEVE, 0.0), 0, 3, 0); ray.content_margin_top = 3; ray.content_margin_bottom = 3; ray.shadow_size = 0
	t.set_stylebox("slider", "HSlider", ray)
	var dolu := _duz(ALTIN.darkened(0.2), Color(0, 0, 0, 0), 0, 3, 0); dolu.shadow_size = 0
	t.set_stylebox("grabber_area", "HSlider", dolu)
	t.set_stylebox("grabber_area_highlight", "HSlider", dolu)
	var sc := _duz(Color("#1a110b", 0.6), Color(0, 0, 0, 0), 0, 4, 0); sc.shadow_size = 0
	var sg := _duz(Color("#bc9258"), Color(0, 0, 0, 0), 0, 4, 0); sg.shadow_size = 0
	var sgh := _duz(ALTIN.darkened(0.15), Color(0, 0, 0, 0), 0, 4, 0); sgh.shadow_size = 0
	for z in [sc, sg, sgh]:      # kenar payı çubuğun kalınlığını verir: yoksa çubuk görünmez
		for y in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: z.set_content_margin(y, 4.0)
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, sc); t.set_stylebox("grabber", sb, sg)
		t.set_stylebox("grabber_highlight", sb, sgh); t.set_stylebox("grabber_pressed", sb, sgh)
	t.set_stylebox("tab_selected", "TabBar", _duz(DUGME_U, ALTIN, 2, 4, 10))
	t.set_stylebox("tab_unselected", "TabBar", _duz(DUGME_B, CERCEVE, 1, 4, 10))
	t.set_stylebox("tab_hovered", "TabBar", _duz(DUGME, ALTIN, 1, 4, 10))
	tema = t
	# kök pencereye verilen tema CanvasLayer'lardan geçmiyor: varsayılan temaya katılır, her yere ulaşır
	ThemeDB.get_default_theme().merge_with(t)
	kok.get_tree().node_added.connect(_eklendi)

## küçük kutu (yuva, kart): kendi çerçeve kalınlığı ve rengi anlamlıysa korunur, zemin sıcak koyu ahşaba çevrilir
static func _kart_renk(sb: StyleBoxFlat) -> StyleBoxFlat:
	var y: StyleBoxFlat = sb.duplicate()
	y.bg_color = Color(ZEMIN.lightened(0.04), sb.bg_color.a)
	var bc := sb.border_color
	if bc.get_luminance() < 0.35 and absf(bc.r - bc.b) < 0.2: y.border_color = Color(CERCEVE, bc.a)
	return y

## koyu ve düz renkli kendi zeminini veren pencere/düğmeyi ortak görünüşe çevir (renkli ve anlamlı olanlara dokunma)
static func _koyu(sb) -> bool:
	if not (sb is StyleBoxFlat): return false
	var c: Color = sb.bg_color
	return c.a > 0.55 and c.get_luminance() < 0.22 and absf(c.r - c.b) < 0.18

static func _eklendi(n: Node) -> void:
	if n is Control: _duzelt.call_deferred(n.get_instance_id())     # kare bitmeden silinen düğüm atlanır

static func _duzelt(kimlik: int) -> void:
	var n = instance_from_id(kimlik)
	if n == null: return
	if n is Label and n.is_inside_tree() and n.get_canvas_layer_node() == null and not n.has_theme_font_override("font"):
		n.add_theme_font_override("font", dunya)
	# ara ölçeklerde (1,25, telefon) yarım piksele düşen harfin bir sütunu silinmesin
	if (n is Label or n is BaseButton or n is RichTextLabel or n is LineEdit) and n.texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if n.has_meta("tema_yok"): return
	if n is PanelContainer or n is Panel:
		if n.has_theme_stylebox_override("panel"):
			var sb = n.get_theme_stylebox("panel")
			if _koyu(sb) and (sb as StyleBoxFlat).get_border_width_min() >= 1:
				var cm: Vector2 = n.custom_minimum_size
				var buyuk: bool = cm.x >= 240 or cm.y >= 200 or (cm == Vector2.ZERO and (sb as StyleBoxFlat).get_border_width_min() >= 2)
				var y: StyleBox = (panel_sb if buyuk else _kart_renk(sb)).duplicate()
				# içeriğin yerleşimi bozulmasın: eski iç boşluklar korunur
				for s in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
					y.set_content_margin(s, maxf(sb.get_content_margin(s), y.get_content_margin(s)))
				n.add_theme_stylebox_override("panel", y)
	elif n is Button and not (n is CheckButton) and not (n is CheckBox) and not n.flat:
		if n.has_theme_stylebox_override("normal") and _koyu(n.get_theme_stylebox("normal")):
			for k in dugme_sb:
				n.remove_theme_stylebox_override(k)
