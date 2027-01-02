## Bir kişi (web: npc, witch, smith…): ComfyUI çizimi; oyuncu yakındayken ona döner (yarım yandan, sağa bakınca aynalanır).
extends Node2D

var oyun
var K: Dictionary     # toplama.json → kisiler[i]
var spr: Sprite2D
var ad_yazi: Label
var t := 0.0
var isaret := false
var boy := 0.0      # dünyadaki boyu (piksel)
var unlem := Node2D.new()      # "!" ayrı düğümde: ateşin (z 1) üstünde kalır

func kur(o, k: Dictionary) -> void:
	oyun = o
	K = k
	position = Vector2(k.x, k.y)
	spr = Sprite2D.new()
	spr.centered = false
	add_child(spr)
	ad_yazi = Label.new()
	ad_yazi.text = k.ad
	Tema.soz_yazi(ad_yazi)
	ad_yazi.add_theme_stylebox_override("normal", Tema.soz_kutu(10, 2))
	ad_yazi.z_index = 2
	ad_yazi.visible = false
	add_child(ad_yazi)
	unlem.z_index = 2
	unlem.draw.connect(_unlem_ciz)
	add_child(unlem)
	_resim("f", false)

func _resim(f: String, ayna: bool) -> void:
	var yol: String = K.resim.get(f, K.resim.f)
	var tx: Texture2D = load(yol)
	spr.texture = tx
	spr.flip_h = ayna
	var ol := 0.5 if yol.contains("kisiler2x") else 1.0      # iki kat ayrıntılı çizim dünyada aynı boyda durur
	spr.scale = Vector2(ol, ol)
	boy = tx.get_height() * ol
	spr.offset = Vector2(-floorf(tx.get_width() / 2.0), 4.0 / ol - tx.get_height())
	_ad_yeri()

## adın kutusu ekranda hep aynı boydadır: kameranın büyütmesi geri alınır
var ad_boy := 0.0     # adın dünyadaki yüksekliği
func _ad_yeri() -> void:
	var k := maxf(0.5, get_viewport().get_canvas_transform().get_scale().x) if is_inside_tree() else 3.0
	ad_yazi.scale = Vector2.ONE / k
	var b := ad_yazi.get_combined_minimum_size()
	ad_yazi.size = b
	ad_boy = b.y / k
	ad_yazi.position = Vector2(-b.x / 2.0 / k, 3.0 - boy - ad_boy)

func _draw() -> void:
	if isaret:
		var a := 0.32 + 0.14 * sin(t * 4.0)
		for r in [26.0, 18.0, 10.0]:
			draw_circle(Vector2(0, -10), r, Color(1, 0.86, 0.3, a * (1.0 - r / 30.0)))
	draw_set_transform(Vector2(0, 2), 0, Vector2(7, 2.5))
	draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _unlem_ciz() -> void:
	if isaret:
		var y: float = -boy - 13.0 - (ad_boy if ad_yazi.visible else 0.0) + round(sin(t * 4.0 + position.x) * 2.0)
		# ad ve balonla aynı aile: köşesi kırık koyu mor levha, mor çerçeve, altın "!"
		for r in [[-4, -2, 9, 14, Tema.SOZ_KENAR], [-5, -1, 11, 12, Tema.SOZ_KENAR], [-4, -1, 9, 12, Color("#19102b")], [-1, 1, 3, 5, Color("#ffd23a")], [-1, 7, 3, 3, Color("#ffd23a")], [-1, 1, 1, 4, Color("#fff0a8")]]:
			unlem.draw_rect(Rect2(r[0], y + r[1], r[2], r[3]), r[4])

func _process(dt: float) -> void:
	t += dt
	if K.k == "denizci":
		visible = oyun.kuzen.dz_burada()
		if not visible: return
	if K.k == "trader":
		visible = oyun.poyraz != null and oyun.poyraz.ac()
		if not visible: return
	if K.k == "k_tuncay":
		visible = oyun.halat != null and oyun.halat.tuncay_gorunur()
		if not visible: return
	if K.k == "k_ekin":
		visible = oyun.ciftlik != null and oyun.ciftlik.ekin_gorunur()
		if not visible: return
	var p: Vector2 = oyun.oyuncu.position
	var d := p.distance_to(position)
	ad_yazi.visible = d < 60.0 and not oyun.sahne.acik
	if ad_yazi.visible: _ad_yeri()
	if d < 70.0 and absf(p.x - position.x) > 6.0:
		_resim("q", p.x > position.x)
	else:
		_resim("f", false)
	isaret = oyun.gorev != null and oyun.gorev.isaret(oyun.gorev.g_of(K.k)) and not (oyun.uyanis != null and oyun.uyanis.acik) and not oyun.balon_yazi.visible     # uyanışta ve düşünce balonu varken balonla üst üste binmez
	queue_redraw()
	unlem.queue_redraw()
	spr.position.y = -1.0 if sin(t * 2.3 + position.x) > 0.55 else 0.0
