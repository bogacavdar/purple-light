## Üç boyutlu açılış ekranı (belge: Oyun akışı › Açılış › Üç boyutlu açılış ekranı). Şekiller data/menu_ada.bin içinde,
## taslaktan dökülür (Purple Light Gelistirme/menu3d/godot/dok.sh). Işık ve gölge hesabı kendi gölgelendiricilerindedir.
## Görünür olunca kurulur, gizlenince bütünüyle bırakılır; oyunu yavaşlatmaz.
extends TextureRect

const G := preload("res://scripts/menu_3b_golge.gd")
const AY := Vector3(-0.30, 0.118, -1.0)
const FOV := 33.0
const ODAK := {"devam": [-1.2, .1, 2.0, .955], "yeni": [2.2, -.3, 2.0, .95], "yukle": [-1.8, -.2, 2.0, .955], "arena": [.8, 1.0, -1.0, .95], "hakkinda": [0.0, .3, 0.0, .985]}
static var piksel := true
static var acildi := false      # ilk açılışın girişi bir kez oynar

signal vurdu(guc: float)
signal baslik                   # ilk ışık indi: logo yanar
signal menu_gelsin

var vp: SubViewport
var ayna: SubViewport
var par := []                   # parlama geçişleri (dört küçük görüntü)
var kam: Camera3D
var kam2: Camera3D
var MT := []                    # t, mor, vurgu alan bütün malzemeler
var KT := []                    # katılar (ışıkları ve sisi de alır)
var M := {}
var son: ShaderMaterial
var isinlar := []
var alev: MeshInstance3D
var acc := Color("#B57BFF")
var halka := PackedVector3Array([Vector3(0, 0, -99), Vector3(0, 0, -99), Vector3(0, 0, -99), Vector3(0, 0, -99)])
var sira := 0
var t := 0.0
var sure := 0.0
var iz := 0.0
var mor_ := -1.0
var ac_ := 0.0
var sonraki := 1e9
var kayan := Vector4(0, 0, 0, -1)
var yildiz := 6.0
var yanki := 99.0             # adaya inen ışıktan sonra denize yayılan halka (sn)
var vuruldu := false
var hazir := false
var hizli := false
var logo_t := 1e9
var menu_t := 1e9
var dal_t := -1.0
var dal_f := Callable()
var uzak := 38.0
var kay := 0.115
var dik := false
var fr := Vector2.ZERO
var od := [0.0, 0.0, 0.0, 1.0]
var oh := [0.0, 0.0, 0.0, 1.0]
var ates := Vector3.ZERO
var son_boy := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	visibility_changed.connect(func():
		if not is_visible_in_tree(): _birak())

func vurgu(c: Color) -> void:
	if c == acc: return
	acc = c
	_hepsi("vurgu", _dogrusal(c))

func odakla(ad := "") -> void:
	oh = ODAK.get(ad, [0.0, 0.0, 0.0, 1.0])

static func _dogrusal(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

# ------------------------------------------------------------------ yükseklik (taslaktaki yuk ile aynı)
static func _sm(a: float, b: float, x: float) -> float:
	x = clampf((x - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
static func _hs(x: float, y: float) -> float:
	var s := sin(x * 127.1 + y * 311.7) * 43758.5453
	return s - floorf(s)
static func _vn(x: float, y: float) -> float:
	var i := floorf(x); var j := floorf(y)
	var u := _sm(0, 1, x - i); var v := _sm(0, 1, y - j)
	return lerpf(lerpf(_hs(i, j), _hs(i + 1, j), u), lerpf(_hs(i, j + 1), _hs(i + 1, j + 1), u), v)
static func _fb(x: float, y: float, n := 4) -> float:
	var s := 0.0; var a := 0.5
	for i in n:
		s += a * _vn(x, y); x = x * 2.03 + 17.0; y = y * 2.03 + 9.0; a *= 0.5
	return s
static func yuk(x: float, z: float) -> float:
	var w := (_fb(x * .16 + 40, z * .16 + 12) - .47) * 7.0
	var r := Vector2((x + w * .5) / 1.42, z * 1.12 + w * .35).length()
	var h := 1.25 * _sm(11.2, 7.4, r) + .55 * _sm(12.6, 10.4, r) - .75
	h += _sm(10, 5, r) * (_fb(x * .32, z * .32) * 1.5 - .3)
	var sirt := absf(_fb(x * .42 + 3, z * .42 + 8, 5) - .5) * 2.0
	for d in [[1.6, -2.6, 3.5, 1.55, 8.6, 5.2], [-4.6, -3.0, 3.0, 1.8, 3.6, 2.0], [6.4, -2.4, 2.6, 1.8, 2.7, 1.4]]:
		h += exp(-pow(Vector2(x - d[0], (z - d[1]) * 1.15).length() / d[2], d[3])) * (d[4] - sirt * d[5])
	return h

# ------------------------------------------------------------------ kurma
func _mal(kod: String, onc := 0) -> ShaderMaterial:
	var s := Shader.new(); s.code = kod
	var m := ShaderMaterial.new(); m.shader = s; m.render_priority = onc
	MT.append(m)
	return m

func _hepsi(ad: String, v) -> void:
	for m in MT: m.set_shader_parameter(ad, v)

func _dugum(mesh: Mesh, m: Material, kat := 1) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh; n.material_override = m; n.layers = kat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 500.0
	vp.add_child(n)
	return n

func _kur() -> void:
	var ham := FileAccess.get_file_as_bytes("res://data/menu_ada.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var jn := ham.decode_u32(0)
	var H: Dictionary = JSON.parse_string(ham.slice(4, 4 + jn).get_string_from_utf8())
	var al := func(a) -> PackedByteArray: return ham.slice(4 + jn + int(a[0]), 4 + jn + int(a[0]) + int(a[1]))
	var doku := func(ad: String, bic: int) -> Texture2D:
		var n := int(H.doku[ad].n)
		return ImageTexture.create_from_image(Image.create_from_data(n, n, false, bic, al.call(H.doku[ad].b)))
	var W := World3D.new()
	vp = SubViewport.new(); ayna = SubViewport.new()
	for v in [ayna, vp]:
		v.world_3d = W
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color.BLACK
	kam = Camera3D.new(); kam2 = Camera3D.new()
	for k in [kam, kam2]: k.environment = ev
	kam2.cull_mask = 1
	vp.add_child(kam); ayna.add_child(kam2)
	kam.current = true; kam2.current = true
	# malzemeler
	M.kati = _mal(G.KATI % ""); M.cift = _mal(G.KATI % ",cull_disabled"); M.yelken = _mal(G.KATI % ",cull_disabled")
	KT = [M.kati, M.cift, M.yelken]
	M.yelken.set_shader_parameter("yelken", 1.0)
	M.gok = _mal(G.GOK); M.su = _mal(G.SU); M.alev = _mal((G.TOPLA % "") + G.ALEV, 3)
	var gt: Texture2D = doku.call("golge", Image.FORMAT_RH)
	for m in KT:
		m.set_shader_parameter("golge", gt)
		for i in 3: m.set_shader_parameter(["gx", "gy", "gz"][i], Vector4(H.golgeM[i][0], H.golgeM[i][1], H.golgeM[i][2], H.golgeM[i][3]))
	for m in [M.gok, M.su]: m.set_shader_parameter("ay", AY.normalized())
	M.su.set_shader_parameter("derin", doku.call("derin", Image.FORMAT_R8))
	M.su.set_shader_parameter("yansima", ayna.get_texture())
	ates = Vector3(H.ates[0], H.ates[1], H.ates[2])
	# şekiller
	var gok := SphereMesh.new(); gok.radius = 400; gok.height = 800
	_dugum(gok, M.gok)
	var dz := PlaneMesh.new(); dz.size = Vector2(900, 900)
	_dugum(dz, M.su, 2)
	var cok := {}; var isin_m := []; var sn := 0
	for m in H.mesh:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = al.call(m.p).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = al.call(m.n).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = al.call(m.c).to_color_array()
		a[Mesh.ARRAY_TEX_UV] = al.call(m.u).to_vector2_array()
		var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		match str(m.ad):
			"arazi": _dugum(ms, M.kati)
			"esya": _dugum(ms, M.cift)
			"yelken":
				var e: Array = m.m
				_dugum(ms, M.yelken).transform = Transform3D(Vector3(e[0], e[1], e[2]), Vector3(e[4], e[5], e[6]), Vector3(e[8], e[9], e[10]), Vector3(e[12], e[13], e[14]))
			"alev":
				alev = _dugum(ms, M.alev)
				alev.position = Vector3(m.yer[0], m.yer[1], m.yer[2])
			"sis":
				var sm := _mal(G.SIS, 2); sm.set_shader_parameter("k", float(sn)); sn += 1
				_dugum(ms, sm).position = Vector3(m.yer[0], m.yer[1], m.yer[2])
			"isin": isin_m.append(ms)
			_: cok[m.ad] = ms
	for c in H.cok:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = cok[c.ad]
		mm.instance_count = int(c.n); mm.buffer = al.call(c.b).to_float32_array()
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm; n.material_override = M.cift if c.ot else M.kati; n.extra_cull_margin = 500.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.layers = 4 if c.ot else 1       # çimen yansımaz
		vp.add_child(n)
	# noktalar: çiçek, ateş böceği, zerre, kıvılcım, üç ışığın zerreleri
	var nm := []
	for i in H.nokta.size():
		var N: Dictionary = H.nokta[i]
		var f: PackedFloat32Array = al.call(N.f).to_float32_array()
		var uv := PackedVector2Array(); for x in f: uv.append(Vector2(x, 0))
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = al.call(N.p).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = uv
		var ms := ArrayMesh.new(); ms.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a)
		var m := _mal((G.TOPLA % "") + (G.NOKTA if i < 4 else G.ZERRE), 3)
		if i < 4:
			m.set_shader_parameter("tur", i); m.set_shader_parameter("boy", N.boy); m.set_shader_parameter("yay", N.yay)
			m.set_shader_parameter("renk", Vector3(N.renk[0], N.renk[1], N.renk[2]))
		nm.append([_dugum(ms, m), m])
	M.cicek = nm[0][1]; M.zerre = nm[2][1]; M.noktalar = nm.map(func(x): return x[1])
	# mor ışıklar
	var hq := QuadMesh.new(); hq.size = Vector2(7, 7)
	for i in 3:
		var kok := Node3D.new(); vp.add_child(kok); kok.visible = false
		var mz := []
		for k in 3:
			var m := _mal((G.TOPLA % "") + G.ISIN, 4)
			m.set_shader_parameter("s", [Vector3(1.7, .95, 2.5), Vector3(.38, .10, .90), Vector3(.06, .014, .17)][k])
			m.set_shader_parameter("us", [1.4, 2.2, 2.6][k]); m.set_shader_parameter("f", i * 3.7)
			var n := _dugum(isin_m[k], m); vp.remove_child(n); kok.add_child(n); mz.append(m)
		var hm := _mal((G.TOPLA % ",depth_test_disabled") + G.HALE, 5)
		var hn := _dugum(hq, hm); vp.remove_child(hn); kok.add_child(hn)
		nm[4 + i][0].visible = false
		isinlar.append({kok = kok, mz = mz, hale = hm, pt = nm[4 + i][0], pm = nm[4 + i][1], s = 99.0, kac = 0.0, yer = Vector3.ZERO})
	# parlama: yarım boyda iki geçiş, sekizde bir boyda iki geçiş
	for i in 4:
		var v := SubViewport.new(); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var r := ColorRect.new(); var m := ShaderMaterial.new(); var s := Shader.new(); s.code = G.PARLA; m.shader = s
		m.set_shader_parameter("ilk", 1.0 if i == 0 else 0.0)
		m.set_shader_parameter("k", vp.get_texture() if i == 0 else par[i - 1][0].get_texture())
		r.material = m; v.add_child(r); add_child(v); par.append([v, r, m])
	son = ShaderMaterial.new(); var ss := Shader.new(); ss.code = G.SON; son.shader = ss
	son.set_shader_parameter("p1", par[1][0].get_texture()); son.set_shader_parameter("p2", par[3][0].get_texture())
	material = son
	texture = vp.get_texture()
	var gt2: Texture2D = doku.call("gd", Image.FORMAT_R8)
	_hepsi("gd", gt2); _hepsi("vurgu", _dogrusal(acc))
	son_boy = Vector2.ZERO
	hizli = acildi
	if acildi: ac_ = 0.35

func _birak() -> void:
	if vp == null: return
	texture = null; material = null
	for c in get_children(): c.queue_free()
	vp = null; ayna = null; par = []; MT = []; KT = []; M = {}; isinlar = []; alev = null; son = null
	vuruldu = false; hazir = false; mor_ = -1.0; sure = 0.0; dal_t = -1.0; sonraki = 1e9; ac_ = 0.0

func boyut_yenile() -> void:
	son_boy = Vector2.ZERO

func _boy() -> void:
	son_boy = size
	dik = size.x < size.y * 0.95
	var o := 1.0
	if piksel: o = 1.0 / (2.0 if dik else maxf(1.5, roundf(size.y / 300.0)))
	else: o = minf(1.0, sqrt(2.4e6 / (size.x * size.y)))
	var b := Vector2i(maxi(2, roundi(size.x * o)), maxi(2, roundi(size.y * o)))
	vp.size = b
	ayna.size = b if piksel else Vector2i(b * 0.6)
	for i in 4:
		var k := 2 if i < 2 else 8
		var q := Vector2i(maxi(2, b.x / k), maxi(2, b.y / k))
		par[i][0].size = q; par[i][1].size = q
		var y := Vector2(1.0 / q.x, 0) if i % 2 == 0 else Vector2(0, 1.0 / q.y)
		par[i][2].set_shader_parameter("y", y)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if piksel else CanvasItem.TEXTURE_FILTER_LINEAR
	son.set_shader_parameter("boy", Vector2(b)); son.set_shader_parameter("piksel", 1.0 if piksel else 0.0)
	var as_ := size.x / size.y
	var yari := tan(deg_to_rad(FOV) / 2.0)
	uzak = minf(74.0, 12.4 / (yari * as_)) if dik else clampf(21.2 / (yari * as_), 38.0, 64.0)
	kay = 0.0 if dik else 0.115
	var yn := 2.0 * 0.5 * yari
	var of := Vector2(-kay * yn * as_, -0.195 * yn if dik else 0.0)
	kam.set_frustum(yn, of, 0.5, 900.0)
	kam2.set_frustum(yn, Vector2(of.x, -of.y), 0.5, 900.0)
	for m in M.noktalar: m.set_shader_parameter("px", b.y / (2.0 * yari))

# ------------------------------------------------------------------ mor ışık (nereden geldiği hiç görünmez)
func vur(x: float, z: float, guc := 1.0) -> void:
	if vp == null: return
	var o: Dictionary = isinlar[sira % 3]; sira += 1
	var h := yuk(x, z); var y := maxf(0.0, h)
	o.kok.transform = Transform3D(Basis.from_euler(Vector3(-0.10, 0, (-1.0 if x > 0 else 1.0) * randf_range(0.12, 0.62)), EULER_ORDER_XYZ), Vector3(x, y - 0.1, z))
	o.pt.position = Vector3(x, y, z); o.yer = Vector3(x, y + 2.6, z + 1.6); o.s = 0.0; o.kac = guc
	if h < 0.02:
		halka[sira % 4] = Vector3(x, z, t + 0.3)
		M.su.set_shader_parameter("halka", halka)
	else: yanki = -0.5
	sonraki = sure + randf_range(9.0, 17.0)
	vurdu.emit(guc)

func _gui_input(e: InputEvent) -> void:
	if vp == null or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if not hazir: hizli = true; return
	if dal_t >= 0.0: return
	var p: Vector2 = e.position / size * Vector2(vp.size)
	var b := kam.project_ray_origin(p); var y := kam.project_ray_normal(p)
	# arazinin üstünde yürü, yoksa denize in
	var s := kam.position.z - 14.0
	while s < 70.0:
		var q := b + y * s
		if q.y <= 0.0: break
		if q.y < yuk(q.x, q.z): vur(q.x, q.z, 0.85); return
		s += 0.25
	if y.y > -0.01: return
	var d := b - y * (b.y / y.y)
	if d.z < -40.0 or absf(d.x) > 45.0: return
	vur(d.x, minf(d.z, uzak - 9.0), 0.85)

## Devam et: ışık iner, kamera adaya dalar, ekran kararınca f çağrılır
func dal(f: Callable) -> void:
	if vp == null: f.call(); return
	if dal_t >= 0.0: return
	dal_f = f; dal_t = 0.0
	vur(1.4, 0.5, 1.25)

func gec() -> void:
	hizli = true

func _process(dt: float) -> void:
	if not is_visible_in_tree() or size.y < 2.0: return
	if vp == null: _kur()
	if son_boy != size: _boy()
	dt = minf(0.12, dt)
	t += dt; sure += dt
	if not vuruldu and (sure > 1.5 or hizli):
		vuruldu = true
		if not acildi: vur(1.7, 0.4, 1.15)
		else: sonraki = sure + 5.0
		logo_t = sure + (0.0 if hizli else 0.38); menu_t = sure + (0.0 if hizli else 1.5)
		acildi = true
	if vuruldu and hizli: logo_t = minf(logo_t, sure); menu_t = minf(menu_t, sure)
	if sure >= logo_t: logo_t = 1e9; baslik.emit()
	if sure >= menu_t:
		menu_t = 1e9; hazir = true; menu_gelsin.emit()
	ac_ += ((1.0 if vuruldu else 0.5 * minf(1.0, sure / 1.1)) - ac_) * (1.0 - exp(-dt * (9.0 if hizli else 2.6)))
	if sure > sonraki and dal_t < 0.0:
		if randf() < 0.34: vur(randf_range(-14, 20), randf_range(11, 18), 0.8)
		else: vur(randf_range(-9, 9), randf_range(-3, 5), 0.85)
	# kayan yıldız
	yildiz -= dt
	if kayan.w >= 0.0:
		kayan.w += dt * 1.1
		if kayan.w > 1.25: kayan.w = -1.0
	elif yildiz < 0.0:
		yildiz = randf_range(7, 14); kayan = Vector4(randf_range(-.55, .15), randf_range(.30, .46), randf_range(.25, .60), 0)
	M.gok.set_shader_parameter("kay", kayan)
	_isik(dt)
	_kamera(dt)

func _isik(dt: float) -> void:
	var tp := 0.0
	var nk := [Vector4(ates.x, ates.y, ates.z, 9.0)]; var guc := 9.0 + 1.3 * sin(t * 5.1) + 0.9 * sin(t * 8.3 + 1.0)
	var nr := [_dogrusal(Color("#ff8a3c")) * guc]
	for o in isinlar:
		o.s += dt
		var s: float = o.s
		var on: float = _sm(.22, .55, s) * (1.0 - _sm(1.7, 3.6, s)) * o.kac
		o.kok.visible = s < 5.0; o.pt.visible = s < 5.0
		nk.append(Vector4(o.yer.x, o.yer.y, o.yer.z, 34.0)); nr.append(_dogrusal(Color("#a45cff")) * on * 62.0)
		tp = maxf(tp, on)
		if s >= 5.0: continue
		o.pm.set_shader_parameter("s", s - 0.25)
		var g: float = _sm(0, .1, s) * (1.0 - _sm(1.5, 3.1, s)) * o.kac
		for m in o.mz:
			m.set_shader_parameter("uc", 1.0 - _sm(0, .3, s) * 1.03); m.set_shader_parameter("guc", g)
		o.hale.set_shader_parameter("guc", on * 0.42)
	if yanki < 5.0:
		yanki += dt
		M.su.set_shader_parameter("yanki", yanki if yanki >= 0.0 else 99.0)
	iz = maxf(tp, iz - dt * 0.11)
	_hepsi("t", t)
	if tp != mor_: mor_ = tp; _hepsi("mor", tp)
	M.cicek.set_shader_parameter("guc", 0.8 + iz * 2.2); M.zerre.set_shader_parameter("guc", 1.0 + iz * 1.6)
	for m in KT:
		m.set_shader_parameter("nk", nk); m.set_shader_parameter("nr", nr); m.set_shader_parameter("ns", [1.7, 1.1, 1.1, 1.1])

func _kamera(dt: float) -> void:
	var f := (get_local_mouse_position() / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	fr += (f - fr) * (1.0 - exp(-dt * 2.2))
	for i in 4: od[i] += (oh[i] - od[i]) * (1.0 - exp(-dt * 1.7))
	var g := 1.0 if hizli else 1.0 - pow(1.0 - minf(1.0, sure / 5.2), 3.0)
	var d := 0.0
	if dal_t >= 0.0:
		dal_t += dt
		d = minf(1.0, pow(dal_t / 1.2, 2.2))
		if dal_t > 1.3 and dal_f.is_valid():
			var c := dal_f; dal_f = Callable()
			c.call_deferred()
	var sal := sin(sure * 0.11) * 0.5
	var y := Vector3(fr.x * 1.5 + sal + od[0] * .35, 3.3 + (1.0 - g) * 1.6 - fr.y * .55 + d * 1.6 + od[1] * .2, (uzak + (1.0 - g) * 13.0) * od[3] * (1.0 - d * .62))
	kam.look_at_from_position(y, Vector3(od[0] * .5 + sal * .3, 4.1 + od[1] * .6 + d * .4, od[2]))
	# deniz aynası: kamera su yüzüne göre çevrilir, görüntü düşey ters çıkar (SU geri çevirir)
	var B := kam.basis
	kam2.transform = Transform3D(Vector3(B.x.x, -B.x.y, B.x.z), -Vector3(B.y.x, -B.y.y, B.y.z), Vector3(B.z.x, -B.z.y, B.z.z), Vector3(y.x, -y.y, y.z))
	for m in KT:
		m.set_shader_parameter("sn", y.z - 5.0); m.set_shader_parameter("sf", y.z + 23.0)
	alev.rotation.y = atan2(y.x + 3.1, y.z - 7.0)
	son.set_shader_parameter("acik", ac_)
	son.set_shader_parameter("dal", pow(maxf(0.0, (d - .55) / .45), 1.6))
