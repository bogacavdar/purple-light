class_name Pencere
extends RefCounted
## Bütün açılır pencerelerin ortak kalıbı (belge Sistemler › Arayüz › Ortak pencere kalıbı): aynı çerçeve, başlık satırı, kapatma düğmesi,
## sekme, liste satırı, arama kutusu, malzeme satırı, asıl düğme ve boş sayfa. Pencere açıldığı boyda kalır; uzun içerik yalnızca kendi içinde kayar.
## Ölçüler 1280 × 720 içindir; telefonda (kısa kenar 480 birim) ikinci sayı kullanılır.

const YAZI := Color("#fff0d2")
const SOLUK := Color("#dcc3a5")
const ALTIN := Color("#ffd374")
const SATIR := Color("#50331f")
const SECILI := Color("#77502a")
const KOYU := Color("#1c110b")
const CIZGI := Color("#8a6a3e")

static var tel := DisplayServer.is_touchscreen_available()

static func k(pc: float, t: float) -> float:
	return t if tel else pc

static func temizle(kutu: Node) -> void:
	for c in kutu.get_children():
		kutu.remove_child(c)
		c.queue_free()

## pencerenin içinde yaşar, onunla birlikte silinir (ana menüye dönünce geride iş kalmaz)
class Bekci extends Node:
	var f: Callable
	func _process(_d: float) -> void: f.call()

# ------------------------------------------------------------------ çerçeve
## pencereyi kalıba sokar; döner: v (bütün içerik), baslik, sayac (başlığın yanındaki soluk yazı), arac (başlıkta ✕'ten önceki yer)
static func cerceve(kutu: PanelContainer, oyun, ad: String, baslik: String, kapat: Callable, boy: Vector2) -> Dictionary:
	kutu.set_meta("tema_yok", true)
	var sb: StyleBox = Tema.panel_sb.duplicate()
	for s in [SIDE_LEFT, SIDE_RIGHT]: sb.set_content_margin(s, k(24, 18))
	for s in [SIDE_TOP, SIDE_BOTTOM]: sb.set_content_margin(s, k(20, 14))
	kutu.add_theme_stylebox_override("panel", sb)
	kutu.custom_minimum_size = Vector2.ZERO
	kutu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(k(10, 6)))
	kutu.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.custom_minimum_size.y = k(44, 30)
	var b := etiket(baslik, k(26, 19), ALTIN)
	h.add_child(b)
	var s := etiket("", k(16, 13), SOLUK)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(s)
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 8)
	h.add_child(a)
	var x := dugme("✕", kapat, "", 46.0)
	x.add_theme_font_size_override("font_size", 22)
	x.tooltip_text = "Kapat (Esc)"
	x.visible = not tel      # telefonda sağ üstteki büyük ✕ kapatır
	h.add_child(x)
	v.add_child(h)
	var c := ColorRect.new(); c.color = Color(CIZGI, 0.7); c.custom_minimum_size.y = 2; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	if not tel: Boyut.bagla(kutu, ad)
	var f := func(): _otur(kutu, oyun, ad, boy)
	var son := [null, false]      # son yer · oyun kuruldu mu
	kutu.visibility_changed.connect(func():
		f.call(); f.call_deferred()
		if son[1]: oyun.env.bildir_yer(kutu.is_visible_in_tree()))
	kutu.minimum_size_changed.connect(func(): f.call_deferred())
	# açıkken ekranın boyu, kemer ya da ders kartı değişirse pencere yeniden yerleşir
	var bekci := Bekci.new()
	bekci.process_mode = Node.PROCESS_MODE_ALWAYS
	bekci.f = func():
		son[1] = true
		if not kutu.is_visible_in_tree():
			son[0] = null
			return
		var s2 := [kutu.get_viewport_rect().size, _bos_yer(oyun, kutu)]
		if s2 != son[0]:
			son[0] = s2
			f.call()
	kutu.add_child(bekci)
	return {v = v, baslik = b, sayac = s, arac = a, kapat = x}

## tek listeli pencere: yüksekliği içindekine göre, en çok cerceve'de verilen boy
static func sigdir(kutu: PanelContainer, liste: VBoxContainer) -> void:
	if tel: return
	kutu.set_meta("icerik", liste)
	liste.get_parent().minimum_size_changed.connect(func(): kutu.minimum_size_changed.emit())

## hikâye, iz ve mektup gibi okunan parça: koyu kutuda yazı
static func yazi_karti(bb: String, kenar := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := kart(Color(SATIR, 0.6), Color(0, 0, 0, 0), k(14, 10))
	if kenar.a > 0.0: st.border_color = kenar; st.border_width_left = 5
	p.add_theme_stylebox_override("panel", st)
	p.add_child(zengin(bb))
	return p

## kemerle ders kartının arasındaki boşluk (x üst, y alt)
static func _bos_yer(oyun, kutu: Control) -> Vector2:
	var V := kutu.get_viewport_rect().size
	var alt := V.y - 12.0
	var km = oyun.env.kemer_kutu if oyun.env != null else null
	if km != null and km.is_visible_in_tree(): alt = km.global_position.y - 10.0
	var ust := 14.0
	var dk = oyun.ogr.kart if oyun.ogr != null else null
	if dk != null and dk.is_visible_in_tree(): ust = dk.get_global_rect().end.y + 8.0
	return Vector2(ust if alt - ust > 320.0 else 14.0, alt)

## pencere her açılışta aynı boyda ve yerde: bilgisayarda alet kemerinin üstünde, ders kartı açıksa onun altında; telefonda bütün ekran
static func _otur(kutu: Control, oyun, ad: String, boy: Vector2) -> void:
	if not is_instance_valid(kutu) or not kutu.is_visible_in_tree(): return
	var V := kutu.get_viewport_rect().size
	var km = oyun.env.kemer_kutu if oyun.env != null else null
	if kutu.custom_minimum_size != Vector2.ZERO: kutu.custom_minimum_size = Vector2.ZERO
	if tel:
		kutu.size = V - Vector2(8.0 + Boyut.KAPAT_EN, float(km.size.y) + 22.0 if ad == "canta" else 8.0)
		kutu.global_position = Vector2(4, 4)
		return
	var yer := _bos_yer(oyun, kutu)
	var ust := yer.x
	var alt := yer.y
	var elle: bool = Boyut.hafiza.has(ad)
	var b: Vector2 = Boyut.hafiza.get(ad, boy)
	if not elle and kutu.has_meta("icerik"):      # kısa listede pencere de kısalır, altı boş kalmaz
		var m: Control = kutu.get_meta("icerik").get_parent()
		b.y = clampf(kutu.get_combined_minimum_size().y + m.get_combined_minimum_size().y + 6.0, minf(240.0, b.y), b.y)
	b = Vector2(minf(b.x, V.x - 24.0), minf(b.y, V.y - 16.0 if elle else alt - ust)).floor()
	kutu.size = b
	var y := ust + (alt - ust - kutu.size.y) / 2.0
	if elle: y = clampf(kutu.global_position.y, 4.0, V.y - b.y - 4.0)
	kutu.global_position = Vector2((V.x - kutu.size.x) / 2.0, maxf(4.0, y)).floor()

## ekrandaki oyun bilgilerinin (hud) içinde açılan pencerede arka kararır; düğmeler, kartlar ve küçük harita pencerenin altında kalır
static func perde(kutu: Control, oyun) -> void:
	var p := ColorRect.new()
	p.color = Color(0.04, 0.02, 0.01, 0.55)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	kutu.get_parent().add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kutu.visibility_changed.connect(func():
		p.visible = kutu.is_visible_in_tree()
		if not p.visible or oyun.hud_menu == null: return
		var L := [oyun.hud_menu.sag, oyun.hud_menu.kare, oyun.hud_menu.kitap_d, oyun.almanak.dugme, oyun.kh_resim.get_parent(), oyun.istem.yazi]
		for o in [oyun.gorev, oyun.yan]:
			if o != null: L.append(o.kart)
		if oyun.gorev != null: L.append(oyun.gorev.ders_kart)
		if oyun.magara != null: L.append(oyun.magara.yan_kart)
		L.append(oyun.env.kemer_kutu); L.append(oyun.mesale.yuva)
		L.append(p)
		if kutu == oyun.env.canta: L.append(oyun.env.kemer_kutu); L.append(oyun.mesale.yuva)     # eşya kemere sürüklenir: kemer aydınlık kalır
		L.append(kutu)
		if oyun.ogr != null: L.append(oyun.ogr.kart)
		L.append(oyun.env.bildirim)
		for d in L: _alta(oyun, d))

static func _alta(oyun, d) -> void:
	if d == null or not is_instance_valid(d) or d.get_parent() != oyun.hud: return
	var i: int = oyun.sahne.get_index()
	oyun.hud.move_child(d, i - 1 if d.get_index() < i else i)

# ------------------------------------------------------------------ yazı, resim, düğme
static func etiket(t: String, punto: float, renk := YAZI, sar := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", int(punto))
	l.add_theme_color_override("font_color", renk)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if sar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## gövde yazısı; soluk açıklama için not_()
static func not_(t: String) -> Label:
	return etiket(t, k(15, 13), SOLUK, true)

static func binlik(v: int) -> String:      # 19154 -> 19.154
	var t := str(v)
	var o := ""
	while t.length() > 3:
		o = "." + t.substr(t.length() - 3) + o
		t = t.substr(0, t.length() - 3)
	return t + o

static func bolum(t: String) -> Label:
	var l := etiket(t, k(17, 14), ALTIN)
	l.custom_minimum_size.y = k(30, 22)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l

static func zengin(t: String, punto := 0.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true; r.fit_content = true; r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var p := int(punto if punto > 0.0 else k(16, 13))
	for a in ["normal_font_size", "bold_font_size", "italics_font_size"]: r.add_theme_font_size_override(a, p)
	r.add_theme_color_override("default_color", YAZI)
	r.text = t
	return r

static func ikon(tx: Texture2D, boy: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tx
	t.custom_minimum_size = Vector2(boy, boy)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t

static func kart(bg: Color, kenar := Color(0, 0, 0, 0), ic := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = kenar
	s.set_border_width_all(2 if kenar.a > 0.0 else 0)
	s.set_corner_radius_all(4)
	s.content_margin_left = ic; s.content_margin_right = ic; s.content_margin_top = ic * 0.5; s.content_margin_bottom = ic * 0.5
	return s

## tur: "" ahşap · "ana" penceredeki asıl iş (altın) · en: en az genişlik
static func dugme(t: String, f: Callable, tur := "", en := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(en if en > 0.0 else k(76, 60), k(42, 40))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", int(k(16, 14)))
	b.add_theme_color_override("font_disabled_color", Color(SOLUK, 0.55))
	if f.is_valid(): b.pressed.connect(f)
	if tur == "ana": ana_yap(b)
	return b

static func ana_yap(b: Button) -> void:
	b.set_meta("tema_yok", true)
	for d in {"normal": "#e9b654", "hover": "#f8cd74", "pressed": "#c4923a", "focus": "#e9b654"}.keys():
		var s := kart(Color({"normal": "#e9b654", "hover": "#f8cd74", "pressed": "#c4923a", "focus": "#e9b654"}[d]), Color("#6b431c"), 12)
		s.border_width_bottom = 4 if d != "pressed" else 2
		b.add_theme_stylebox_override(d, s)
	var k0 := kart(Color("#4a3626"), Color("#5e4630"), 12); k0.border_width_bottom = 4
	b.add_theme_stylebox_override("disabled", k0)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, Color("#2a170a"))

# ------------------------------------------------------------------ sekme
## sekmelerin durduğu satır; telefonda yana kayar, kolda LB / RB ile gezilir
static func sekme_yeri(v: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.set_meta("sekmeler", true)
	if tel:
		var s := ScrollContainer.new()
		s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		s.add_child(h)
		v.add_child(s)
	else: v.add_child(h)
	return h

## L: [[kod, yazı], …]; seçili sekme altın çerçeveli ve açık, öbürleri koyu
static func sekmeler(yer: HBoxContainer, L: Array, secili: String, f: Callable) -> void:
	temizle(yer)
	(yer.get_parent() if tel else yer).visible = L.size() > 1
	for a in L:
		var kod: String = a[0]
		var b := dugme(str(a[1]), func(): f.call(kod))
		secim(b, kod == secili)
		if not tel: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yer.add_child(b)

## seçilebilen düğmenin iki hâli (sekme, süzgeç, kategori)
static func secim(b: Button, on: bool) -> void:
	b.set_meta("tema_yok", true)
	b.set_meta("secili", on)
	for d in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := kart(SECILI if on else Color(KOYU, 0.65), ALTIN if on else Color(CIZGI, 0.8), 14)
		if d == "hover": s.bg_color = s.bg_color.lightened(0.1)
		b.add_theme_stylebox_override(d, s)
	b.add_theme_color_override("font_color", ALTIN if on else SOLUK)
	b.add_theme_color_override("font_hover_color", ALTIN if on else YAZI)

# ------------------------------------------------------------------ arama
static var _sakli := {}
static func arama(f: Callable, ipucu := "Ara…") -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = ipucu
	l.clear_button_enabled = true
	l.custom_minimum_size = Vector2(k(200, 120), k(42, 40))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", int(k(16, 14)))
	l.add_theme_color_override("font_placeholder_color", Color(SOLUK, 0.7))
	l.text_changed.connect(f)
	l.text_submitted.connect(func(_t): l.release_focus())
	l.focus_entered.connect(_tus_sus)
	l.focus_exited.connect(_tus_ac)
	l.tree_exiting.connect(_tus_ac)
	return l

## arama kutusuna yazarken harfler oyunun tuşu sayılmaz (K kitabı kapatmaz, W yürütmez)
static func _tus_sus() -> void:
	if not _sakli.is_empty(): return
	for a in InputMap.get_actions():
		if str(a).begins_with("ui_"): continue
		var L := []
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				L.append(e)
				InputMap.action_erase_event(a, e)
		if not L.is_empty():
			_sakli[a] = L
			if Input.is_action_pressed(a): Input.action_release(a)

static func _tus_ac() -> void:
	for a in _sakli:
		if not InputMap.has_action(a): continue
		for e in _sakli[a]:
			if not InputMap.action_has_event(a, e): InputMap.action_add_event(a, e)
	_sakli = {}

## Türkçe büyük harfe duyarsız: "ışık" yazınca "Işık taşı" bulunur
static func uyar(ad: String, aranan: String) -> bool:
	return aranan == "" or _kucuk(ad).contains(_kucuk(aranan))

static func _kucuk(s: String) -> String:
	return s.replace("I", "ı").replace("İ", "i").to_lower().strip_edges()

# ------------------------------------------------------------------ liste
static func kayan(yer: Control, ara := 4) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var m := MarginContainer.new()      # satırlar kaydırma çubuğuna yapışmasın
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", int(k(8, 6)))
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", ara)
	m.add_child(l); s.add_child(m)
	l.set_meta("kayan", s)
	yer.add_child(s)
	return l

## uzun liste parça parça kurulur: önce görünen kısım, aşağı indikçe gerisi
static func parcali(liste: VBoxContainer, L: Array, yap: Callable) -> void:
	var s: ScrollContainer = liste.get_meta("kayan")
	var once := 0 if not liste.has_meta("kurulan") else int(liste.get_meta("kurulan"))
	if s.scroll_vertical == 0: once = 0
	liste.set_meta("kurulan", 0)
	liste.set_meta("kuyruk", [L, yap])
	_parca(liste, maxi(40, once))
	if not liste.has_meta("bagli"):
		liste.set_meta("bagli", true)
		var bar := s.get_v_scroll_bar()
		bar.value_changed.connect(func(x):
			if x + bar.page > bar.max_value - 500.0: _parca(liste, 30))

static func _parca(liste: VBoxContainer, n: int) -> void:
	if not liste.has_meta("kuyruk"): return
	var q: Array = liste.get_meta("kuyruk")
	var i := int(liste.get_meta("kurulan"))
	for j in range(i, mini(i + n, q[0].size())): liste.add_child(q[1].call(q[0][j]))
	liste.set_meta("kurulan", mini(i + n, q[0].size()))

static func liste_bos(liste: VBoxContainer) -> void:
	temizle(liste)
	liste.remove_meta("kuyruk")

## liste satırı: solda resim, ad ve alt yazı; sağda verilen parçalar. f verilirse satırın kendisi seçilir.
static func satir(tx: Texture2D, ad: String, alt: String, sag: Array, f := Callable(), secili := false, soluk := false) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(k(12, 8)))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ikon(tx, k(36, 28)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := etiket(ad, k(17, 14))
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	if alt != "":
		if f.is_valid():
			var a := etiket(alt, k(14, 13), SOLUK)
			a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			v.add_child(a)
		else: v.add_child(zengin("[color=#dcc3a5]%s[/color]" % alt, k(14, 13)))
	h.add_child(v)
	for s in sag: h.add_child(s)
	if soluk: h.modulate.a = 0.6
	if not f.is_valid():
		var p := PanelContainer.new()
		p.set_meta("tema_yok", true)
		p.add_theme_stylebox_override("panel", kart(Color(SATIR, 0.55)))
		p.custom_minimum_size.y = k(54, 46)
		p.add_child(h)
		return p
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = k(54 if alt != "" else 48, 42 if alt != "" else 38)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10; h.offset_right = -10
	satir_sec(b, secili)
	b.pressed.connect(f)
	return b

static func satir_sec(b: Button, on: bool) -> void:
	b.set_meta("tema_yok", true)
	b.set_meta("secili", on)
	for d in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := kart(SECILI if on else Color(SATIR, 0.55), ALTIN if on else Color(0, 0, 0, 0))
		if d == "hover" and not on: s.bg_color = Color(SATIR.lightened(0.12), 0.9)
		if on: s.border_width_left = 5
		b.add_theme_stylebox_override(d, s)

## sağa yaslı sayı ("×12", "3 / 10")
static func sayi(t: String, renk := SOLUK, en := 0.0) -> Label:
	var l := etiket(t, k(16, 13), renk)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = en
	return l

## malzeme satırı: resim, ad, "sende / gerekli" ve ✓ ya da ✗; f verilirse basınca o malzemenin tarifine gidilir
static func malzeme(tx: Texture2D, ad: String, sende: int, gerek: int, f := Callable()) -> Control:
	var ok := sende >= gerek
	var c := Ayarlar.tamam() if ok else Ayarlar.eksik()
	var r := satir(tx, ad + ("  ›" if f.is_valid() else ""), "", [sayi("%d / %d" % [sende, gerek], c), sayi("✓" if ok else "✗", c, 18)], f)
	r.custom_minimum_size.y = k(44, 40)
	r.tooltip_text = "Sende %d, gereken %d%s" % [sende, gerek, " · tarifine bak" if f.is_valid() else ""]
	return r

## boş sayfa: soluk resim ve ne yapılacağını söyleyen tek yazı
static func bos(tx: Texture2D, t: String) -> Control:
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	var u := Control.new(); u.custom_minimum_size.y = k(40, 14); v.add_child(u)
	if tx != null:
		var i := ikon(tx, k(72, 48)); i.modulate.a = 0.55
		v.add_child(i)
	var l := etiket(t, k(17, 14), SOLUK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v

## − sayı + : basılı tutunca hızlanır; f(yeni sayı)
static func adet(en_cok: int, f: Callable, n0 := 1) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.set_meta("n", n0)
	var l := etiket(str(n0), k(16, 14)); l.custom_minimum_size.x = k(40, 32); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var D := []
	for y in [-1, 1]:
		var b := dugme("−" if y < 0 else "+", Callable(), "", k(40, 40))
		b.disabled = en_cok <= 1
		var ver := func(kac: int):
			var n := clampi(int(h.get_meta("n")) + y * kac, 1, en_cok)
			h.set_meta("n", n); l.text = str(n); f.call(n)
		b.button_down.connect(func():
			ver.call(1)
			var i := 0
			await b.get_tree().create_timer(0.35).timeout
			while is_instance_valid(b) and b.is_inside_tree() and b.button_pressed:
				i += 1
				ver.call(1 if i < 12 else 5)
				await b.get_tree().create_timer(0.07).timeout)
		D.append(b)
	h.add_child(D[0]); h.add_child(l); h.add_child(D[1])
	return h

static func cubuk(deger: float, en_cok: float, renk := ALTIN, boy := 10.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = maxf(1.0, en_cok); p.value = deger
	p.custom_minimum_size = Vector2(0, boy)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := StyleBoxFlat.new(); a.bg_color = KOYU; a.set_corner_radius_all(3)
	var d := StyleBoxFlat.new(); d.bg_color = renk; d.set_corner_radius_all(3)
	p.add_theme_stylebox_override("background", a); p.add_theme_stylebox_override("fill", d)
	return p

## iki sütun: solda liste, sağda seçilenin kartı (kendi zemini vardır)
static func iki_sutun(v: VBoxContainer, sol_oran := 1.0, sag_oran := 1.15) -> Array:
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", int(k(16, 10)))
	v.add_child(h)
	var a := VBoxContainer.new()
	a.add_theme_constant_override("separation", int(k(8, 6)))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.size_flags_stretch_ratio = sol_oran
	h.add_child(a)
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	p.add_theme_stylebox_override("panel", kart(Color(KOYU, 0.55), Color(CIZGI, 0.55), k(16, 10)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = sag_oran
	h.add_child(p)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", int(k(8, 5)))
	p.add_child(b)
	return [a, b, p]
