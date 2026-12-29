## Yerdeki toplanabilir (web nodes): toplanınca kaybolur, respawn saniye sonra yine çıkar; böğürtlen çalısı ve maden kayası birkaç kez verir.
extends Sprite2D

var ad := ""
var canli := true
var kalan := 1
var bekle := 0.0
var bas_kalan := 1
var isilti: Node2D      # Keskin göz alınınca çakmaktaşı ve böğürtlenin arkasındaki sıcak hale
var yildiz: Node2D      # ve üstünde göz kırpan küçük ışık

## web H5: hale eşyanın arkasında durur, kendi rengi kapanmaz (a: −1…1, toplama.gd sallar)
func isilda(a: float) -> void:
	if isilti == null:
		var g := get_rect()
		var R: float = maxf(g.size.x * absf(scale.x), g.size.y * absf(scale.y)) * 0.5 + 5.0
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		isilti = Node2D.new()
		isilti.show_behind_parent = true
		isilti.draw.connect(func():
			for i in 7: isilti.draw_circle(Vector2.ZERO, R * (1.0 - i * 0.12), Color(1.0, 0.78, 0.34, 0.1)))
		yildiz = Node2D.new()
		yildiz.draw.connect(func():
			for b in [Rect2(-0.5, -3.5, 1, 7), Rect2(-3.5, -0.5, 7, 1), Rect2(-1, -1, 2, 2)]: yildiz.draw_rect(b, Color(1.0, 0.95, 0.72)))
		for c in [isilti, yildiz]:
			c.material = m
			c.scale = Vector2.ONE / scale
			c.position = g.get_center()
			add_child(c)
		yildiz.position += Vector2(R * 0.35, -R * 0.4) / scale
	isilti.visible = true
	isilti.modulate.a = 0.7 + 0.3 * a
	yildiz.visible = a > 0.2
	yildiz.modulate.a = clampf((a - 0.2) * 1.6, 0.0, 1.0)

func sonuk() -> void:
	if isilti == null: return
	isilti.visible = false
	yildiz.visible = false

func oldur(sure: float) -> void:
	canli = false
	visible = false
	bekle = sure
	set_process(true)

func _process(dt: float) -> void:
	if canli:
		set_process(false)
		return
	bekle -= dt
	if bekle <= 0.0:
		canli = true
		visible = true
		kalan = bas_kalan
