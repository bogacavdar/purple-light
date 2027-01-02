## Yetenek ağacı (web v1.83 SKT, renderCraft mode 'skills', skTip, buySkill, explainSkill). Y ile açılır.
## Üç ağaç (Savaş, Ekonomi, Dayanıklılık), her biri 30 yetenek; yerler, dallar, renkler, ikonlar ve fiyatlar web'den (data/yetenek.json).
extends CanvasLayer

var oyun
var Y: Dictionary
var L: Dictionary = {}          # id → yetenek (br eklenmiş)
var ikonlar := {}               # ikon adı → Texture2D (beyaz çizgi)
var sekme := "Savaş"
var pencere: PanelContainer
var baslik: Label
var sekmeler: HBoxContainer
var alan: Control
var kaydir: ScrollContainer
var ayrinti: VBoxContainer       # sağda seçilen yetenek
var ayrinti_alt: VBoxContainer
var dugumler := {}
var not_yazi: RichTextLabel     # Börü'nün notu (ders sonrası)
var secili := ""
var borunun_notu := false
static var ND := Pencere.k(46, 42)

func kur(o) -> void:
	oyun = o
	layer = 6
	Y = JSON.parse_string(FileAccess.get_file_as_string("res://data/yetenek.json"))
	for br in Y.SKT:
		for x in Y.SKT[br]:
			var z: Dictionary = x.duplicate()
			z.br = br
			L[x.id] = z
	_arayuz()
	visible = false

func renk(br: String) -> Color:
	for a in Y.agaclar:
		if a.ad == br: return Color(a.renk)
	return Color.WHITE

func _ikon(k: String) -> Texture2D:
	if ikonlar.has(k): return ikonlar[k]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><path d="%s" fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>' % str(Y.ikon.get(k, ""))
	var im := Image.new()
	var t: Texture2D = null
	if im.load_svg_from_string(svg, 2.0) == OK:
		t = ImageTexture.create_from_image(im)
	ikonlar[k] = t
	return t

func _arayuz() -> void:
	var arka := ColorRect.new()
	arka.color = Color(0, 0, 0, 0.45)
	arka.name = "arka"
	arka.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE: kapat())
	add_child(arka)
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pencere = PanelContainer.new()
	add_child(pencere)
	var C := Pencere.cerceve(pencere, oyun, "yetenek", "Yetenekler", kapat, Vector2(1080, 620))
	baslik = C.sayac
	not_yazi = Pencere.zengin("", Pencere.k(15, 13))
	not_yazi.add_theme_stylebox_override("normal", Pencere.kart(Color("#4a1f1a"), Color("#e0503c"), 10))
	not_yazi.visible = false
	C.v.add_child(not_yazi)
	sekmeler = Pencere.sekme_yeri(C.v)
	var S := Pencere.iki_sutun(C.v, 2.0, 1.0)
	# ağaç kendi içinde kayar: düğümler birbirine girmez
	kaydir = ScrollContainer.new()
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	S[0].add_child(kaydir)
	alan = Control.new()
	alan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	alan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alan.custom_minimum_size = Vector2(0, Pencere.k(640, 560))
	alan.clip_contents = true
	alan.mouse_filter = Control.MOUSE_FILTER_PASS
	alan.draw.connect(_ciz)
	alan.resized.connect(_dugum_yer)
	kaydir.add_child(alan)
	ayrinti = Pencere.kayan(S[1], 8)
	ayrinti_alt = VBoxContainer.new()
	S[1].add_child(ayrinti_alt)

func sk_sayisi(br: String) -> int:
	var n := 0
	for id in L:
		if L[id].br == br and oyun.yetenekler.has(id): n += 1
	return n

func ac(sek: String = "") -> void:
	if sek != "" and sek != sekme: sekme = sek; secili = ""
	visible = true
	ciz()
	await get_tree().process_frame
	kaydir.scroll_vertical = 10000      # ağaç en alttan, kökünden başlar

func kapat() -> void:
	if not visible: return
	visible = false
	if borunun_notu:
		borunun_notu = false
		not_yazi.visible = false
		oyun.ders.agac_kapandi()

func ciz() -> void:
	var benim := 0
	for id in L: if oyun.yetenekler.has(id): benim += 1
	baslik.text = "%s Vio'n var · %d / %d yetenek" % [_sayi(oyun.env.vio), benim, L.size()]
	var S := []
	for a in Y.agaclar:
		var n := 0
		for id in L: if L[id].br == a.ad: n += 1
		S.append([a.ad, "%s %d / %d" % [a.ad, sk_sayisi(a.ad), n]])
	Pencere.sekmeler(sekmeler, S, sekme, func(k): sekme = k; secili = ""; ciz())
	# her düğümün üstünde görünmez bir düğme: fare, parmak ve kolun yön tuşları aynı yere basar
	Pencere.temizle(alan)
	dugumler = {}
	var V := gorunen()
	var G := golgeler(V)
	alan.custom_minimum_size.y = Pencere.k(640, 560)
	if not V.has(secili) and not G.has(secili):
		secili = ""
		for id in V:
			if secili == "" and durum(L[id])[0] != "own": secili = id
		for id in V:
			if durum(L[id])[0] == "buy": secili = id; break
	for id in V.keys() + G.keys():
		var b := Button.new()
		b.set_meta("tema_yok", true)
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(ND + 8.0, ND + 8.0)
		for d in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(d, StyleBoxEmpty.new())
		b.tooltip_text = str(L[id].n)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(_sec.bind(id))
		alan.add_child(b)
		dugumler[id] = b
	_dugum_yer()
	_kart()

func _dugum_yer() -> void:
	for id in dugumler: dugumler[id].position = _yer(L[id]) - dugumler[id].size / 2.0
	alan.queue_redraw()

func _sec(id: String) -> void:
	secili = id
	alan.queue_redraw()
	_kart()

## sağdaki kart: ne işe yaradığı, şartı ve Al düğmesi; alınmışsa nasıl kullanıldığı
func _kart() -> void:
	Pencere.temizle(ayrinti)
	Pencere.temizle(ayrinti_alt)
	if secili == "": return
	var x: Dictionary = L[secili]
	var d := durum(x)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var i := Pencere.ikon(_ikon(str(x.i)), Pencere.k(44, 30))
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	i.modulate = renk(x.br)
	h.add_child(i)
	h.add_child(Pencere.etiket(str(x.n), Pencere.k(21, 16), Pencere.YAZI, true))
	ayrinti.add_child(h)
	ayrinti.add_child(Pencere.zengin(str(x.e)))
	var n := str(Y.nasil.get(secili, ""))
	if n != "":
		ayrinti.add_child(Pencere.bolum("Nasıl kullanılır"))
		ayrinti.add_child(Pencere.zengin("[color=#dcc3a5]%s[/color]" % n, Pencere.k(15, 13)))
	if d[0] == "own":
		var l := Pencere.etiket("✓ Alındı", Pencere.k(18, 14), Ayarlar.tamam())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ayrinti_alt.add_child(l)
		return
	var b := Pencere.dugme({"buy": "Al · %s Vio" % _sayi(int(x.c)), "poor": "%s Vio eksik" % _sayi(int(x.c) - oyun.env.vio), "lvl": "Seviye %d gerekli" % seviye_gerek(x)}.get(d[0], str(d[1])), al.bind(secili), "ana")
	b.custom_minimum_size.y = Pencere.k(50, 40)
	b.size_flags_vertical = Control.SIZE_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", int(Pencere.k(18, 14)))
	b.disabled = d[0] != "buy"
	if d[0] != "buy" and d[0] != "poor":
		var l := Pencere.etiket("Fiyatı %s Vio" % _sayi(int(x.c)), Pencere.k(15, 13), Pencere.SOLUK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ayrinti_alt.add_child(l)
	ayrinti_alt.add_child(b)

## web skVis: kök, alınanların çocukları, alınanlar ve onlara giden yol
func gorunen() -> Dictionary:
	var V := {}
	var S: Dictionary = oyun.yetenekler
	for id in L:
		var x: Dictionary = L[id]
		if x.br != sekme: continue
		if x.p == null or S.has(x.p) or S.has(id): V[id] = true
		if S.has(id):
			var q = x
			while q != null and q.p != null:
				V[q.p] = true
				q = L.get(q.p, null)
	return V

## ağacın henüz ulaşılmayan yetenekleri: soluk siluet ve seviye şartıyla görünür (belge Yetenekler › Kurallar)
func golgeler(V: Dictionary) -> Dictionary:
	var G := {}
	for id in L:
		if L[id].br == sekme and not V.has(id): G[id] = true
	return G

func seviye_gerek(x: Dictionary) -> int:
	if x.get("lv", null) != null: return int(x.lv)
	return int(Y.lvreq.get(str(int(x.c)), 1))

## web skState: own · lock (önce üstündeki) · lvl · buy · poor
func durum(x: Dictionary) -> Array:
	var S: Dictionary = oyun.yetenekler
	if S.has(x.id): return ["own", "Alındı"]
	if x.p != null and not S.has(x.p): return ["lock", "Önce: " + str(L[x.p].n)]
	var lv := seviye_gerek(x)
	if oyun.env.sv < lv: return ["lvl", "Seviye %d gerekli · %s Vio" % [lv, _sayi(int(x.c))]]
	if oyun.env.vio >= int(x.c): return ["buy", "Tıkla, al · %s Vio" % _sayi(int(x.c))]
	return ["poor", "%s Vio gerekli" % _sayi(int(x.c))]

static func _sayi(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

func _yer(x: Dictionary) -> Vector2:
	var r := alan.size
	return Vector2(float(x.x) / 100.0 * r.x, float(x.y) / 100.0 * r.y)

func _dal(a: Vector2, b: Vector2) -> PackedVector2Array:
	var my := (a.y + b.y) / 2.0
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		var u := 1.0 - t
		pts.append(u * u * u * a + 3.0 * u * u * t * Vector2(a.x, my) + 3.0 * u * t * t * Vector2(b.x, my) + t * t * t * b)
	return pts

func _ciz() -> void:
	var c := renk(sekme)
	var r := alan.size
	# arka: ağacın renginde hafif bir ışık
	alan.draw_rect(Rect2(Vector2.ZERO, r), Color(c.r * 0.12, c.g * 0.1, c.b * 0.08))
	var V := gorunen()
	var S: Dictionary = oyun.yetenekler
	var fo := Tema.soz_font()
	var fb := int(Pencere.k(12, 11))
	var G := golgeler(V)
	for id in G:
		var x: Dictionary = L[id]
		if x.p != null: alan.draw_polyline(_dal(_yer(L[x.p]), _yer(x)), Color(0.42, 0.29, 0.16, 0.4), 2.0, true)
	for id in G:
		var x: Dictionary = L[id]
		var p := _yer(x)
		if id == secili: alan.draw_arc(p, ND / 2.0 + 6.0, 0.0, TAU, 40, Color.WHITE, 2.5, true)
		alan.draw_circle(p, ND / 2.0, Color("#4a4438"))
		alan.draw_circle(p, ND / 2.0 - 2.0, Color("#141a12"))
		var tx := _ikon(str(x.i))
		if tx != null: alan.draw_texture_rect(tx, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(0.62, 0.58, 0.5, 0.4))
		alan.draw_string(fo, p + Vector2(-40, ND / 2.0 + fb), "Sv %d" % seviye_gerek(x), HORIZONTAL_ALIGNMENT_CENTER, 80, fb, Color(Pencere.SOLUK, 0.75))
	for id in V:
		var x: Dictionary = L[id]
		if x.p == null or not V.has(x.p): continue
		var P: Dictionary = L[x.p]
		var a := _yer(P); var b := _yer(x)
		var pts := _dal(a, b)
		var w := maxf(2.5, 9.0 - float(x.d))
		alan.draw_polyline(pts, Color(c.r, c.g, c.b, 0.8) if S.has(id) else Color("#6b4a2a"), w, true)
	var zaman := Time.get_ticks_msec() / 1000.0
	for id in V:
		var x: Dictionary = L[id]
		var p := _yer(x)
		var d := durum(x)
		var dolu: bool = d[0] == "own"
		var kenar := Color("#f3ecd8") if dolu else (Color("#ffe27a") if d[0] == "buy" else Color("#8d8676"))
		var soluk: bool = d[0] == "poor" or d[0] == "lock" or d[0] == "lvl"
		if d[0] == "buy":
			alan.draw_circle(p, ND / 2.0 + 6.0, Color(1, 0.89, 0.48, 0.25))
		if id == secili: alan.draw_arc(p, ND / 2.0 + 6.0, 0.0, TAU, 40, Color.WHITE, 2.5, true)
		if borunun_notu and id == "K1":
			alan.draw_circle(p, ND / 2.0 + 8.0 + 3.0 * sin(zaman * 6.0), Color(1, 0.4, 0.3, 0.35))
		alan.draw_circle(p, ND / 2.0, kenar)
		alan.draw_circle(p, ND / 2.0 - 2.0, c if dolu else Color("#141a12"))
		var tex := _ikon(str(x.i))
		if tex != null:
			var ic := Color("#141a12") if dolu else c
			if soluk: ic.a = 0.7
			alan.draw_texture_rect(tex, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, ic)
		for k in int(x.t):
			var ox := (k - (int(x.t) - 1) / 2.0) * 6.0
			alan.draw_circle(p + Vector2(ox, ND / 2.0 + 2.0), 2.5, Color("#0b0f0a"))
			alan.draw_circle(p + Vector2(ox, ND / 2.0 + 2.0), 2.0, c)
	if borunun_notu: alan.queue_redraw()

## web buySkill
func al(id: String) -> void:
	var x: Dictionary = L[id]
	var S: Dictionary = oyun.yetenekler
	if S.has(id): return
	if x.p != null and not S.has(x.p):
		oyun.env.mesaj("Önce %s gerekli" % L[x.p].n, true); return
	if x.get("r", null) != null and not S.has(x.r):
		oyun.env.mesaj("Önce %s gerekli" % L[x.r].n, true); return
	if oyun.env.sv < seviye_gerek(x):
		oyun.env.mesaj("Bu yetenek için seviye %d gerekli" % seviye_gerek(x), true); return
	if oyun.env.vio < int(x.c):
		oyun.env.mesaj("%s Vio daha gerekli" % _sayi(int(x.c) - oyun.env.vio), true); return
	oyun.env.vio_ekle(-int(x.c))
	S[id] = true
	oyun.env.mesaj("Yetenek açıldı: " + str(x.n))
	oyun.oyuncu.yetenek_uygula()
	if id == "K1": oyun.oyuncu.st = oyun.oyuncu.st_max
	secili = id
	ciz()

## Börü'nün dersinden sonra: ağaç Savaş'ta açılır, Koşu yanıp söner, Börü'nün notu üstte
func borunun_gosterisi() -> void:
	borunun_notu = true
	oyun.ders.katman.visible = false
	not_yazi.text = "[b]Börü:[/b] “İşte en alttaki yanıp sönen [b]Koşu[/b]. Ağaçlar aşağıdan yukarı büyür; bir yeteneği alınca üstündekiler açılır. Koşu [b]100 Vio[/b]: Nazlı'nın pazarında bir şeyler sat, [b]100 Vio biriktir[/b] ve ilk işin bunu almak olsun. Kaçmayı bilen savaşçı uzun yaşar!” [i](Kapatınca derse devam.)[/i]"
	not_yazi.visible = true
	ac("Savaş")

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_Y):
		kapat()
		get_viewport().set_input_as_handled()
		return
	if not visible and e.is_action_pressed("yetenek") and not oyun.pencere_acik():
		if oyun.ders.agac_bekliyor(): borunun_gosterisi()
		else: ac()
		get_viewport().set_input_as_handled()
