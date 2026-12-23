## ACT 1 anılarının tam ekran sahneleri (belge: Sistemler › Anılar › Tam ekran anılar). ani.gd açar, bitince geri verir.
## Planlar data/ani_sahne.json + art/ani_sahne/*.png (tools/ani_planlar.py, comfy_ciz.py, ani_hazirla.py); *_m.png maskesi olan
## planda saç, üst, elbise ve göz seçilen renklere boyanır. Işık, ateş böcekleri, kar, yağmur, yaprak ve parıltılar her karede üstüne çizilir. Görüntünün kendisi oynamaz.
extends CanvasLayer

const EN := Vector2(1536, 864)
const UST_PAY := 0.15          # yassı ekranda (telefon) taşan boyun üstten kesilen payı: yüzler içeride kalır, alttan kesilir
# ay: [x, y, yarıçap] · su: parıltı alanı · bocek: ateş böceği alanı ve sayısı · yuzuk: ışıltı yeri (resim pikseli) · sure: yazısız planın süresi
# kar / yagmur / yaprak / toz: tane sayısı (kuru: yağmur girmeyen kutu) · isik: [[x, y, yarıçap, renk]] · yazi: resmin üstündeki gerçek yazı (ince: kenarsız)
# pay: UST_PAY yerine (resmin altındaki yazı görünsün diye) · satir: planda sırayla söylenen satırlar; "0a"/"0b": satırın "bol" sözünden öncesi / sonrası
var D: Dictionary = {}          # anı adı → {planlar, bol?}
var P: Array = []
const VARS := {"hair_e": "#7a4a2a", "shirt_e": "#f2b84b", "hair_k": "#c8462a", "shirt_k": "#7ab8e8", "eye_k": "#8a2a20"}
const BOYA := """shader_type canvas_item;
uniform sampler2D maske : filter_nearest;
uniform vec3 renk[5];
uniform float boya[5];
uniform float ort[5];
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	int b = int(floor(texture(maske, UV).r * 255.0 / 50.0 + 0.5)) - 1;
	if (b >= 0 && b < 5 && boya[b] > 0.5) {
		float l = dot(c.rgb, vec3(0.3, 0.59, 0.11)) / max(ort[b], 0.05);
		vec3 k = renk[b] * min(l, 1.0);
		c.rgb = l > 1.0 ? mix(k, vec3(1.0), min((l - 1.0) * 0.45, 0.6)) : k;
	}
	COLOR = c;
}"""

var oyun
var acik := false
var kok: Control
var alt_resim: TextureRect     # giden plan
var resim: TextureRect         # gelen plan
var isik: Control
var ust: Control
var resim_yazi: Control
var karart: ColorRect
var yazi: RichTextLabel
var yazi_kat := 0.031          # yazı boyu / ekran yüksekliği
var dugme: Label
var sira := 0
var t := 0.0                   # planın yaşı
var harf := 0.0
var sozler: Array = []         # plan → söylenecek yazılar
var soz := 0
var bitince := Callable()
var kapaniyor := false
var hale: GradientTexture2D

func kur(o) -> void:
	oyun = o
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	D = oyun._json("res://data/ani_sahne.json")
	kok = Control.new(); kok.set_anchors_preset(Control.PRESET_FULL_RECT); kok.mouse_filter = Control.MOUSE_FILTER_STOP
	kok.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _ileri())
	add_child(kok)
	var z := ColorRect.new(); z.color = Color("#05061a"); z.set_anchors_preset(Control.PRESET_FULL_RECT); z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(z)
	alt_resim = _resim()
	resim = _resim()
	isik = Control.new(); isik.set_anchors_preset(Control.PRESET_FULL_RECT); isik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	isik.material = m
	isik.draw.connect(_isik_ciz)
	kok.add_child(isik)
	resim_yazi = Control.new(); resim_yazi.set_anchors_preset(Control.PRESET_FULL_RECT); resim_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resim_yazi.draw.connect(_yazi_ciz)
	kok.add_child(resim_yazi)
	# yazının altında yumuşak karartı
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 1.0]); g.colors = PackedColorArray([Color(0.01, 0.01, 0.05, 0), Color(0.01, 0.01, 0.05, 0.88)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 4; gt.height = 128; gt.fill_from = Vector2.ZERO; gt.fill_to = Vector2(0, 1)
	var gr := TextureRect.new(); gr.texture = gt; gr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gr.anchor_right = 1.0; gr.anchor_top = 0.72; gr.anchor_bottom = 1.0
	kok.add_child(gr)
	ust = gr
	yazi = RichTextLabel.new(); yazi.bbcode_enabled = true; yazi.scroll_active = false; yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yazi.anchor_left = 0.1; yazi.anchor_right = 0.9; yazi.anchor_top = 0.865; yazi.anchor_bottom = 0.985
	yazi.add_theme_color_override("default_color", Color("#f8f0ff"))
	yazi.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.06, 0.9)); yazi.add_theme_constant_override("outline_size", 6)
	var kalin := FontVariation.new(); kalin.base_font = ThemeDB.fallback_font; kalin.variation_embolden = 0.7
	yazi.add_theme_font_override("bold_font", kalin)
	var dok := DisplayServer.is_touchscreen_available()     # telefonda yazı daha büyük, yeri daha yüksek
	if dok: yazi.anchor_top = 0.8; yazi.anchor_left = 0.06; yazi.anchor_right = 0.94
	yazi_kat = 0.046 if dok else 0.031
	kok.add_child(yazi)
	dugme = Label.new(); dugme.anchor_left = 1.0; dugme.anchor_right = 1.0; dugme.anchor_top = 1.0; dugme.anchor_bottom = 1.0
	dugme.grow_horizontal = Control.GROW_DIRECTION_BEGIN; dugme.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dugme.offset_right = -24; dugme.offset_bottom = -14; dugme.add_theme_color_override("font_color", Color("#d8b0ff"))
	dugme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(dugme)
	karart = ColorRect.new(); karart.color = Color("#05061a"); karart.set_anchors_preset(Control.PRESET_FULL_RECT); karart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(karart)
	var hg := Gradient.new(); hg.offsets = PackedFloat32Array([0.0, 0.35, 1.0]); hg.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	hale = GradientTexture2D.new(); hale.gradient = hg; hale.width = 128; hale.height = 128
	hale.fill = GradientTexture2D.FILL_RADIAL; hale.fill_from = Vector2(0.5, 0.5); hale.fill_to = Vector2(1.0, 0.5)

func _resim() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = boyali()
	kok.add_child(r)
	return r

func boyali() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = BOYA
	return m

## resimler erkek oyuncu + kadın sevgili için; teklifte her zaman erkek diz çöktüğü için orada tersi de olur. Diğer çiftlerde eski pencere oynar.
func uygun(ad: String) -> bool:
	if not D.has(ad): return false
	var h := str(oyun.gorunus.get("gender", "e")); var l := str(oyun.sevgili.get("gender", "k"))
	return h != l and (h == "e" or ad == oyun.ani.PROP)

## L: anının satırları (ani.gd _L); plan listesinde olmayan ek satırlar son plana eklenir
func oyna(ad: String, L: Array, son: Callable) -> void:
	P = D[ad].planlar
	sozler = []
	var en := -1
	for p in P:
		var S: Array = []
		for r in p.satir:
			var n := int(str(r))
			en = maxi(en, n)
			var y := str(L[n][1])
			if str(r).ends_with("a"): y = y.substr(0, y.find(str(D[ad].bol))).strip_edges()
			elif str(r).ends_with("b"): y = y.substr(y.find(str(D[ad].bol)))
			S.append(y)
		sozler.append(S)
	for n in range(en + 1, L.size()): sozler[-1].append(str(L[n][1]))
	bitince = son
	acik = true; kapaniyor = false; visible = true
	get_tree().paused = true
	karart.color.a = 1.0
	alt_resim.texture = null
	_plan(0)

## tek plan, yazısız ve düğmesiz; oyuncu kapatana dek durur. İlk dokunuş "Devam ›" gösterir, ikincisi kapatır.
var bekleme := false
var bekle_t := 0.0             # "Devam ›" görünürken kalan süre
func bekle(ad: String, i: int, son: Callable) -> void:
	P = [D[ad].planlar[i]]
	sozler = [[]]
	bitince = son
	bekleme = true; bekle_t = 0.0
	acik = true; kapaniyor = false; visible = true
	get_tree().paused = true
	karart.color.a = 1.0
	alt_resim.texture = null
	_plan(0)

func _soz_yaz() -> void:
	harf = 0.0
	yazi.visible_characters = 0
	yazi.text = "[center]%s[/center]" % oyun.ani.yazi(sozler[sira][soz]) if soz < sozler[sira].size() else ""
	dugme.text = ""

## anı resimleri 512×288 saklanır; pikselleri eşit kalsın diye tam üç kat büyütülüp gösterilir
func _yukle(ad: String) -> Texture2D:
	var tx: Texture2D = load("res://art/ani_sahne/%s.png" % ad)
	if tx.get_width() >= int(EN.x): return tx
	var im := tx.get_image()
	im.resize(int(EN.x), int(EN.y), Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(im)

## planın saçını, üstünü, elbisesini ve gözünü oyunda seçilen renklere boyayan malzeme ayarı (kitaptaki küçük resimler de kullanır)
func boya(m: ShaderMaterial, p: Dictionary) -> void:
	var E: Dictionary = oyun.gorunus if str(oyun.gorunus.get("gender", "e")) == "e" else oyun.sevgili
	var K: Dictionary = oyun.sevgili if E == oyun.gorunus else oyun.gorunus
	var renk := PackedVector3Array(); var acilan := PackedFloat32Array()
	for q in [["hair", E, "hair_e"], ["shirt", E, "shirt_e"], ["hair", K, "hair_k"], ["shirt", K, "shirt_k"], ["eye", K, "eye_k"]]:
		var c := Color(str(q[1].get(q[0], VARS[q[2]])))
		renk.append(Vector3(c.r, c.g, c.b))
		acilan.append(0.0 if c.is_equal_approx(Color(VARS[q[2]])) else 1.0)     # varsayılan görünüşte resim olduğu gibi kalır
	if p.has("ort"): m.set_shader_parameter("maske", load("res://art/ani_sahne/%s_m.png" % p.ad))
	else: acilan.fill(0.0)
	var ort := PackedFloat32Array(p.get("ort", [0.5, 0.5, 0.5, 0.5, 0.5]))
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("boya", acilan)
	m.set_shader_parameter("ort", ort)

func _plan(i: int) -> void:
	alt_resim.texture = resim.texture if i > 0 else null
	for k in ["maske", "renk", "boya", "ort"]: alt_resim.material.set_shader_parameter(k, resim.material.get_shader_parameter(k))
	sira = i; t = 0.0; soz = 0
	resim.texture = _yukle(P[i].ad)
	resim.modulate.a = 0.0 if i > 0 else 1.0
	boya(resim.material, P[i])
	_soz_yaz()
	ust.visible = not sozler[i].is_empty()
	resim_yazi.queue_redraw()
	if P[i].has("yuzuk"): oyun.ses.cal("magic", 0.35, 1.3)

func _process(dt: float) -> void:
	if not acik: return
	t += minf(dt, 0.1)
	if kapaniyor:
		karart.color.a = minf(1.0, karart.color.a + dt * 1.2)
		if karart.color.a >= 1.0: _kapat()
		return
	karart.color.a = maxf(0.0, karart.color.a - dt * 0.7)
	resim.modulate.a = minf(1.0, resim.modulate.a + dt / 1.1)
	var y := _yer()
	for r in [alt_resim, resim]: r.position = y.position; r.size = y.size
	var b := int(clampf(kok.size.y * yazi_kat, 15.0, 34.0))
	for f in ["normal_font_size", "bold_font_size"]: yazi.add_theme_font_size_override(f, b)
	dugme.add_theme_font_size_override("font_size", int(b * 0.75))
	resim_yazi.modulate.a = resim.modulate.a
	if t > 1.0 and soz < sozler[sira].size():
		harf += dt * 32.0
		yazi.visible_characters = int(harf)
	if bekleme:
		bekle_t = maxf(0.0, bekle_t - dt)
		dugme.text = "Devam ›" if bekle_t > 0.0 else ""
		dugme.modulate.a = 1.0
	elif _hazir():
		dugme.text = "Anıyı sakla" if sira == P.size() - 1 and soz >= sozler[sira].size() - 1 else "Devam ›"
		dugme.modulate.a = 0.65 + 0.35 * sin(t * 2.5)
		if sozler[sira].is_empty() and sira < P.size() - 1: _plan(sira + 1)     # yazısız plan kendi süresinde geçer
	isik.queue_redraw()

func _hazir() -> bool:
	if bekleme: return bekle_t > 0.0
	if soz < sozler[sira].size(): return yazi.get_total_character_count() > 0 and int(harf) >= yazi.get_total_character_count()
	return t >= float(P[sira].get("sure", 4.0))

func _ileri() -> void:
	if kapaniyor or t < 0.5: return
	if bekleme:
		if bekle_t > 0.0: kapaniyor = true
		elif t > 4.0: bekle_t = 5.0
		return
	if soz < sozler[sira].size() and not _hazir():
		harf = 9999.0
		t = maxf(t, 1.01)
		return
	if soz < sozler[sira].size() - 1:
		soz += 1
		_soz_yaz()
	elif sira < P.size() - 1: _plan(sira + 1)
	else: kapaniyor = true

func _kapat() -> void:
	acik = false; bekleme = false
	visible = false
	resim.texture = null; alt_resim.texture = null
	get_tree().paused = false
	if bitince.is_valid(): bitince.call()

func _input(e: InputEvent) -> void:
	if not acik: return
	if e is InputEventMouse: return
	if e.is_action_pressed("ui_cancel") and not bekleme: kapaniyor = true
	elif e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F): _ileri()
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ ışık (toplamalı; resim pikselinden ekrana)
func _h(x: float, y: float, r: float, c: Color) -> void:
	isik.draw_texture_rect(hale, Rect2(x - r, y - r, r * 2.0, r * 2.0), false, c)

static func _rast(i: int, k: float) -> float:
	var v := sin(i * 12.9898 + k * 78.233) * 43758.5453
	return v - floorf(v)

## resmin ekrandaki yeri: ekranı kaplar, taşanı kesilir
func _yer() -> Rect2:
	var b := EN * maxf(kok.size.x / EN.x, kok.size.y / EN.y)
	return Rect2((kok.size - b) * Vector2(0.5, float(P[sira].get("pay", UST_PAY))), b)

func _olcek(c: Control) -> void:
	var y := _yer()
	c.draw_set_transform(y.position, 0.0, y.size / EN)

func _yazi_ciz() -> void:
	if not acik or not P[sira].has("yazi"): return
	_olcek(resim_yazi)
	var font := Tema.yazi_tipi(maxf(kok.size.x / EN.x, kok.size.y / EN.y) * get_window().content_scale_factor)
	for y in P[sira].yazi:
		var w := font.get_string_size(y.t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(y.s)).x
		var p := Vector2(float(y.x) - w / 2.0, float(y.y))
		if not y.has("ince"): resim_yazi.draw_string_outline(font, p, y.t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(y.s), 10, Color(0.05, 0.02, 0.05))
		resim_yazi.draw_string(font, p, y.t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(y.s), Color(str(y.c)))

func _isik_ciz() -> void:
	if not acik: return
	_olcek(isik)
	var g: float = resim.modulate.a
	var F: Dictionary = P[sira]
	if F.has("ay"):
		var A: Array = F.ay
		_h(A[0], A[1], float(A[2]) * (2.3 + 0.12 * sin(t * 0.7)), Color(0.45, 0.5, 1.0, 0.15 * g))
	if F.has("fener"): _h(F.fener[0], F.fener[1], 120.0 + 8.0 * sin(t * 7.0) + 5.0 * sin(t * 11.3), Color(1.0, 0.62, 0.25, 0.34 * g))
	if F.has("su"):     # suyun üstünde yanıp sönen parıltılar
		var R: Array = F.su
		for i in 14:
			var u := t * (0.35 + 0.3 * _rast(i, 1.0)) + _rast(i, 2.0) * 9.0
			var n := int(u)
			var a := sin(PI * (u - n))
			isik.draw_rect(Rect2(float(R[0]) + _rast(i + n * 31, 3.0) * float(R[2]), snappedf(float(R[1]) + _rast(i + n * 31, 4.0) * float(R[3]), 6.0), 18.0 + 24.0 * _rast(i, 5.0), 6), Color(0.75, 0.85, 1.0, 0.5 * a * g))
	var B: Array = F.get("bocek", [])
	if not B.is_empty():
		for i in int(B[4]):
			var x := float(B[0]) + _rast(i, 6.0) * float(B[2]) + sin(t * (0.3 + 0.3 * _rast(i, 7.0)) + i) * 60.0
			var y := float(B[1]) + _rast(i, 8.0) * float(B[3]) + cos(t * (0.4 + 0.3 * _rast(i, 9.0)) + i * 2.0) * 34.0
			var a := maxf(0.0, sin(t * (0.8 + _rast(i, 10.0)) + i * 1.7))
			_h(x, y, 26.0, Color(0.85, 1.0, 0.4, 0.5 * a * g))
			isik.draw_rect(Rect2(snappedf(x, 3.0) - 3, snappedf(y, 3.0) - 3, 6, 6), Color(0.95, 1.0, 0.6, a * g))
	if F.has("yuzuk"):
		var Y := Vector2(F.yuzuk[0], F.yuzuk[1])
		var n := 0.5 + 0.5 * sin(t * 2.1)
		_h(Y.x, Y.y, float(F.yuzuk[2]) * (1.0 + 0.25 * n), Color(1.0, 0.85, 0.6, (0.28 + 0.2 * n) * g))
		for i in 3:     # sırayla parlayan dört uçlu yıldızlar
			var a := pow(maxf(0.0, sin(t * 1.5 + i * 2.1)), 6.0) * g
			var q := Y + Vector2([0.0, -0.28, 0.3][i], [0.0, 0.2, 0.12][i]) * float(F.yuzuk[2])
			var L := float(F.yuzuk[2]) * (0.42 if i == 0 else 0.2) * a
			if L <= 2.0: continue
			for d in [Vector2(L, 0), Vector2(0, L)]:
				isik.draw_colored_polygon(PackedVector2Array([q - d, q + d.orthogonal().normalized() * 5.0, q + d, q - d.orthogonal().normalized() * 5.0]), Color(1, 0.97, 0.9, a))
	for q in F.get("isik", []): _h(q[0], q[1], float(q[2]) * (1.0 + 0.1 * sin(t * 1.7 + float(q[0]))), Color(Color(str(q[3])), (0.22 + 0.1 * sin(t * 2.3 + float(q[1]))) * g))
	# gökten inenler: her tane kendi hızıyla düşer, alttan çıkınca üstten gelir
	for i in int(F.get("kar", 0)):
		var y := fposmod(_rast(i, 1.5) * 900.0 + t * (40.0 + 60.0 * _rast(i, 2.5)), 900.0) - 18.0
		var x := _rast(i, 3.5) * 1536.0 + sin(t * 0.8 + i) * 24.0
		var b := 3.0 + floorf(_rast(i, 4.5) * 3.0) * 2.0
		isik.draw_rect(Rect2(snappedf(x, 2.0), snappedf(y, 2.0), b, b), Color(0.9, 0.95, 1.0, 0.75 * g))
	var kuru: Array = F.get("kuru", [0, 0, 0, 0])
	for i in int(F.get("yagmur", 0)):
		var y := fposmod(_rast(i, 1.5) * 940.0 + t * (900.0 + 400.0 * _rast(i, 2.5)), 940.0) - 40.0
		var x := _rast(i, 3.5) * 1600.0 - y * 0.08
		if Rect2(kuru[0], kuru[1], kuru[2], kuru[3]).has_point(Vector2(x, y + 20.0)): continue
		isik.draw_line(Vector2(x, y), Vector2(x - 4.0, y + 38.0), Color(0.6, 0.75, 1.0, 0.3 * g), 3.0)
	for i in int(F.get("yaprak", 0)):
		var y := fposmod(_rast(i, 1.5) * 900.0 + t * (35.0 + 40.0 * _rast(i, 2.5)), 900.0) - 18.0
		var x := fposmod(_rast(i, 3.5) * 1600.0 + t * 30.0 + sin(t * 1.3 + i) * 50.0, 1600.0) - 30.0
		isik.draw_rect(Rect2(x, y, 5.0 + 7.0 * absf(sin(t * 2.0 + i)), 6.0), Color(Color(str(F.get("renk", "#ffb050"))), 0.8 * g))
	for i in int(F.get("toz", 0)):
		var x := _rast(i, 3.5) * 1536.0 + sin(t * 0.3 + i) * 50.0
		var y := fposmod(_rast(i, 1.5) * 864.0 - t * (6.0 + 10.0 * _rast(i, 2.5)), 864.0)
		_h(x, y, 8.0 + 8.0 * _rast(i, 4.5), Color(1.0, 0.9, 0.6, 0.55 * maxf(0.0, sin(t * 0.7 + i * 1.3)) * g))
