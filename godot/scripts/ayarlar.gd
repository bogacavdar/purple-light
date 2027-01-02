extends CanvasLayer
class_name Ayarlar
## Ayarlar ve erişilebilirlik (web settings; belge Sistemler › Kontroller, Arayüz › Erişilebilirlik, Akış › Ana menü › Menü vurgusu).
## Ana menüde "Ayarlar", oyunda O (ya da Esc menüsünde "Ayarlar"). Seçimler bu cihazda hatırlanır (user://ayarlar.json, bütün kayıtlar için ortak).
## Müzik ve efekt sesi, menü vurgusu, kontroller (tuş atama, varsayılana dön), kayıtları dışa/içe aktar (tarayıcıda), renk körü modu,
## kalp atışını ekranda göster, titreşim, tam ekran; hile ayarları görünürse hile modu ve hileler. Başlığa art arda 3 dokunuş hile ayarlarını açar.

const YOL := "user://ayarlar.json"
const VURGU := [["Mor", "#B57BFF"], ["Pembe", "#FF7AD9"], ["Mavi", "#7AC8FF"], ["Altın", "#FFC56B"]]
const ETIKET := {"yukari": "Yukarı", "asagi": "Aşağı", "sol": "Sol", "sag": "Sağ", "kos": "Koş", "vur": "Vur", "atil": "Atıl", "savus": "Savuştur / gard",
	"topla": "Topla / konuş", "ye": "Ye", "canta": "Çanta", "el_yapimi": "El yapımı", "kitap": "Tarif kitabı", "yetenek": "Yetenekler", "karakter": "Karakter",
	"insa": "İnşa", "bin": "Bin / in", "kopek": "Ulti / köpekler", "harita": "Harita", "isaret": "İşaret koy", "almanak": "Almanak", "kamp": "Kamp ateşi yak", "recine": "Reçine sür", "eli_bosalt": "Eli boşalt", "mesale": "Meşale", "kemer1": "Kemer 1",
	"kemer2": "Kemer 2", "kemer3": "Kemer 3", "kemer4": "Kemer 4", "kemer5": "Kemer 5", "kemer6": "Kemer 6", "kemer7": "Kemer 7", "kemer8": "Kemer 8", "kemer9": "Kemer 9", "kemer10": "Kemer 10", "ayarlar": "Ayarlar"}

static var V := {}
static var yuklendi := false
static var rk := false          # renk körü modu
static var kalp := false        # kalp atışını ekranda göster
static var titresim := true
static var tam_ekran := true
static var tv := false          # televizyon: yazılar ve düğmeler büyük
static var muzik := 70
static var efekt := 80
static var vurgu := "#B57BFF"
static var tuslar := {}         # eylem → [fiziksel tuş kodu]
static var ders_kucuk := false # öğretici kartı küçültülmüş (cihazda)
static var butun_sahne := false # ana menüde "love": Kitap › Anılar'da Bütün sahneler (cihazda)

var oyun
var pen: ColorRect
var sekme := "genel"
var sekme_y: HBoxContainer
var ic: VBoxContainer
var baslik: Label
var bekle := ""                 # tuş bekleyen eylem
var dokunus: Array = []
var hile_gorunur := false

static func yukle() -> void:
	if yuklendi: return
	yuklendi = true
	if FileAccess.file_exists(YOL):
		var j = JSON.parse_string(FileAccess.get_file_as_string(YOL))
		if j is Dictionary: V = j
	rk = bool(V.get("rk", false)); kalp = bool(V.get("kalp", false)); titresim = bool(V.get("tit", true)); tam_ekran = bool(V.get("tam", true)); tv = bool(V.get("tv", false))
	butun_sahne = bool(V.get("love", false)); ders_kucuk = bool(V.get("tutmin", false))
	muzik = int(V.get("muzik", 70)); efekt = int(V.get("efekt", 80)); vurgu = str(V.get("vurgu", "#B57BFF")); tuslar = V.get("tuslar", {})

static func kaydet() -> void:
	V = {tutmin = ders_kucuk, love = butun_sahne, rk = rk, kalp = kalp, tit = titresim, tam = tam_ekran, tv = tv, muzik = muzik, efekt = efekt, vurgu = vurgu, tuslar = tuslar}
	var f := FileAccess.open(YOL, FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(V))

# ------------------------------------------------------------------ renk körü modu (Okabe–Ito'dan, koyu zemine göre açılmış)
static func tamam() -> Color:
	return Color("#56B4E9") if rk else Color("#c8f0a0")

static func eksik() -> Color:
	return Color("#E8743A") if rk else Color("#ffb0a0")

static func yapilir() -> Color:
	return Color("#F0E442") if rk else Color("#F2D070")

static func isaret(ok: bool) -> String:
	return ("✓ " if ok else "✗ ") if rk else ""

static func konur(ok: bool, a := 1.0) -> Color:
	var c := (Color("#56B4E9") if ok else Color("#E8743A")) if rk else (Color("#8fe06b") if ok else Color("#ff6a5a"))
	c.a = a
	return c

static func hex(c: Color) -> String:
	return "#" + c.to_html(false)

# ------------------------------------------------------------------ tuşlar
static func tuslari_uygula() -> void:
	yukle()
	for a in tuslar:
		if not InputMap.has_action(a): continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey: InputMap.action_erase_event(a, e)
		for k in tuslar[a]:
			var e := InputEventKey.new()
			e.physical_keycode = int(k)
			InputMap.action_add_event(a, e)

## tuşun klavyede yazan adı. Windows'ta oyuncunun klavye düzeninden okunur; tarayıcıda ve telefonda Türkçe Q sayılır
const TUS := {KEY_SPACE: "Boşluk", KEY_ESCAPE: "Esc", KEY_LEFT: "Sol ok", KEY_RIGHT: "Sağ ok", KEY_UP: "Yukarı ok", KEY_DOWN: "Aşağı ok", KEY_QUOTELEFT: "`", KEY_QUOTEDBL: "\"",
	KEY_COMMA: "Virgül", KEY_PERIOD: "Nokta", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_PLUS: "+", KEY_ASTERISK: "*", KEY_SLASH: "/", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_LESS: "<",
	KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_CAPSLOCK: "Caps Lock", KEY_BACKSPACE: "Geri sil", KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down"}
const TUS_TR := {KEY_QUOTELEFT: "\"", KEY_MINUS: "*", KEY_EQUAL: "-", KEY_BRACKETLEFT: "Ğ", KEY_BRACKETRIGHT: "Ü", KEY_SEMICOLON: "Ş", KEY_APOSTROPHE: "İ", KEY_BACKSLASH: "Virgül", KEY_COMMA: "Ö", KEY_PERIOD: "Ç", KEY_SLASH: "Nokta"}

static func _tus(fiziksel: int, k: int) -> String:
	if fiziksel == 0: return TUS.get(k, OS.get_keycode_string(k))
	if DisplayServer.get_name() == "Windows":
		k = DisplayServer.keyboard_get_label_from_physical(fiziksel)
		return TUS.get(k, OS.get_keycode_string(k))
	return TUS_TR.get(fiziksel, TUS.get(fiziksel, OS.get_keycode_string(fiziksel)))

static func tus_adi(a: String, klavye := false) -> String:
	if Kol.son and not klavye: return Kol.ad(a)
	var L := []
	if not InputMap.has_action(a): return "-"
	for e in InputMap.action_get_events(a):
		if e is InputEventKey: L.append(_tus(e.physical_keycode, e.keycode))
	return ", ".join(L) if L.size() > 0 else "-"

# ------------------------------------------------------------------ titreşim: hasar alınca kol (ve telefon) titrer, hasarla güçlenir
static func titret(guc: float, sure := 0.18) -> void:
	yukle()
	if not titresim: return
	var g := clampf(guc, 0.1, 1.0)
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, g * 0.6, g, sure)
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"): Input.vibrate_handheld(int(sure * 1000.0))

# ------------------------------------------------------------------ pencere
func kur(o) -> void:
	oyun = o
	layer = 34
	process_mode = Node.PROCESS_MODE_ALWAYS
	yukle()
	_ses_uygula()
	if not InputMap.has_action("ayarlar"):
		InputMap.add_action("ayarlar")
		var e := InputEventKey.new(); e.physical_keycode = KEY_O
		InputMap.action_add_event("ayarlar", e)
	tuslari_uygula()
	pen = ColorRect.new()
	pen.color = Color(0.03, 0.02, 0.06, 0.72)
	pen.set_anchors_preset(Control.PRESET_FULL_RECT)
	pen.visible = false
	pen.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: kapat())
	add_child(pen)
	var kutu := PanelContainer.new()
	kutu.gui_input.connect(func(_e): kutu.accept_event())
	pen.add_child(kutu)
	var C := Pencere.cerceve(kutu, oyun, "ayarlar", "Ayarlar", kapat, Vector2(900, 600))
	baslik = C.baslik
	baslik.mouse_filter = Control.MOUSE_FILTER_STOP
	baslik.gui_input.connect(_baslik_dokun)
	sekme_y = Pencere.sekme_yeri(C.v)
	ic = Pencere.kayan(C.v, 6)

## telefonda başlığa art arda 3 dokunuş hile ayarlarını açar (yalnız açar, kapatmaz)
func _baslik_dokun(e: InputEvent) -> void:
	if not ((e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed): return
	var t := Time.get_ticks_msec() / 1000.0
	dokunus.append(t)
	while dokunus.size() > 0 and t - float(dokunus[0]) > 1.2: dokunus.pop_front()
	if dokunus.size() >= 3:
		dokunus = []
		hile_gorunur = true
		if not Hile.mod: oyun.hile._degis(true)
		_ciz()

func acik() -> bool:
	return pen.visible

var durakti := false           # açılmadan önce oyun zaten duraklı mıydı (kapanınca o hale döner)

func ac() -> void:
	if not pen.visible: durakti = get_tree().paused
	pen.visible = true
	get_tree().paused = true
	_ciz()

func kapat() -> void:
	bekle = ""
	if pen.visible: get_tree().paused = durakti
	pen.visible = false

func _bl(t: String) -> Label:
	return Pencere.bolum(t)

func _not(t: String) -> Label:
	return Pencere.not_(t)

## ayar satırı: solda ad ve açıklama, sağda Açık / Kapalı; satırın her yerine basılır
func _anahtar(t: String, on: bool, f: Callable, aciklama := "") -> void:
	var d := Pencere.sayi("Açık" if on else "Kapalı", Pencere.YAZI if on else Pencere.SOLUK, Pencere.k(84, 68))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_stylebox_override("normal", Pencere.kart(Color("#4f7a2e") if on else Pencere.KOYU, Color("#8fd46b") if on else Pencere.CIZGI, 10))
	var b: Button = Pencere.satir(null, t, "", [d], func():
		f.call(not on)
		if pen.visible: _ciz())
	var h: Control = b.get_child(0)
	h.get_child(0).visible = false
	if aciklama != "":
		var l := Pencere.etiket(aciklama, Pencere.k(14, 13), Pencere.SOLUK, true)
		h.get_child(1).add_child(l)
		b.custom_minimum_size.y = Pencere.k(72, 58)
	ic.add_child(b)

func _kaydirici(t: String, d: int, f: Callable) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = Pencere.k(44, 38)
	h.add_theme_constant_override("separation", 14)
	var l := Pencere.etiket(t, Pencere.k(17, 14)); l.custom_minimum_size = Vector2(150, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0; s.max_value = 100; s.step = 5; s.value = d
	s.custom_minimum_size = Vector2(200, 30)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	var yz := Pencere.sayi("%%%d" % d, Pencere.YAZI, 60)
	s.value_changed.connect(func(v):
		yz.text = "%%%d" % int(v)
		f.call(int(v)))
	h.add_child(s); h.add_child(yz)
	ic.add_child(h)

func _ciz() -> void:
	Pencere.temizle(ic)
	var S := [["genel", "Ses ve görüntü"], ["eris", "Erişilebilirlik"], ["tus", "Kontroller"]]
	if OS.has_feature("web"): S.append(["kayit", "Kayıtlar"])
	if hile_gorunur or Hile.mod: S.append(["hile", "Hile"])
	if not S.any(func(a): return a[0] == sekme): sekme = "genel"
	Pencere.sekmeler(sekme_y, S, sekme, func(k):
		sekme = k
		ic.get_meta("kayan").scroll_vertical = 0
		_ciz())
	match sekme:
		"genel": _genel()
		"eris": _eris()
		"tus": _kontroller()
		"kayit": _kayitlar()
		"hile": _hileler()

## Tehlike: yalnız oyun açıkken, Hikâye modunda yok; kayda yazılır
const TEHLIKE := [["Rahat", "Aldığın hasar %40, açlık %30 daha az."], ["Normal", "Adanın kendi dengesi."], ["Zor", "Aldığın hasar %40, açlık %20 daha fazla."]]
func _tehlike() -> void:
	if oyun.basta or oyun.sakin(): return
	ic.add_child(_bl("Tehlike"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for i in TEHLIKE.size():
		var sec: bool = oyun.tehlike == i
		var b := Pencere.dugme(("✓ " if sec else "") + str(TEHLIKE[i][0]), func():
			oyun.tehlike = i; _ciz(), "ana" if sec else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	ic.add_child(h)
	ic.add_child(_not(str(TEHLIKE[oyun.tehlike][1]) + " İstediğin an değiştirebilirsin; bu kayıtta saklanır."))

func _genel() -> void:
	_tehlike()
	ic.add_child(_bl("Ses"))
	_kaydirici("Müzik sesi", muzik, func(v):
		muzik = v; _ses_uygula(); kaydet())
	_kaydirici("Efekt sesi", efekt, func(v):
		efekt = v; _ses_uygula(); kaydet())
	ic.add_child(_bl("Görüntü"))
	_anahtar("Tam ekran", tam_ekran, func(on):
		tam_ekran = on; kaydet(); _tam_ekran_uygula(),
		"Oyun bütün ekranı kaplar.")
	if not DisplayServer.is_touchscreen_available():
		_anahtar("Televizyonda büyük yazı", tv, func(on):
			tv = on; kaydet(); Boyut.yenile.call(),
			"Koltuktan oynarken yazılar, düğmeler ve pencereler büyür.")
	ic.add_child(_bl("Ana menünün vurgu rengi"))
	var vh := HFlowContainer.new()
	vh.add_theme_constant_override("h_separation", 8)
	vh.add_theme_constant_override("v_separation", 8)
	for a in VURGU:
		var hx: String = a[1]
		var b := Pencere.dugme(("✓ " if vurgu == hx else "") + str(a[0]), func():
			vurgu = hx; kaydet(); _ciz()
			if oyun.basta: oyun.kayit.ana_dugmeler())
		b.set_meta("tema_yok", true)
		var stl := Pencere.kart(Color(hx).darkened(0.55), Color(hx) if vurgu == hx else Color(hx, 0.4), 14)
		for d in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(d, stl)
		vh.add_child(b)
	ic.add_child(vh)

func _eris() -> void:
	_anahtar("Renk körü modu", rk, func(on):
		rk = on; kaydet(),
		"\"Var / yok / yapılabilir\" renkleri her renk körlüğü türünde ayırt edilen bir palete geçer (mavi ✓, turuncu ✗, açık sarı +) ve her durumun önüne işaret konur.")
	_anahtar("Kalp atışını ekranda göster", kalp, func(on):
		kalp = on; kaydet(),
		"Gece beliren sevdiğin kişi göründüğü sürece her kalp atışında ekranın kenarları mor bir ışıkla nabız gibi atar.")
	_anahtar("Titreşim", titresim, func(on):
		titresim = on; kaydet(),
		"Açıkken hasar aldığında oyun kolu (ve telefon) titrer.")

func _kayitlar() -> void:
	ic.add_child(_not("Kayıtların bu tarayıcıda durur. Dışa aktarırsan bir dosyaya iner; başka bir cihazda içe aktararak devam edersin."))
	var kh := HBoxContainer.new()
	kh.add_theme_constant_override("separation", 8)
	kh.add_child(Pencere.dugme("Kayıtları dışa aktar", _disa))
	kh.add_child(Pencere.dugme("Kayıtları içe aktar", _ice))
	ic.add_child(kh)

func _kontroller() -> void:
	ic.add_child(_bl("Klavye"))
	ic.add_child(_not("Değiştirmek için düğmeye, sonra yeni tuşa bas. Esc vazgeçer."))
	var g := GridContainer.new(); g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 4)
	for a in ETIKET:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Pencere.etiket(ETIKET[a], Pencere.k(16, 13))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(l)
		var ad: String = a
		var b := Pencere.dugme("Bir tuşa bas…" if bekle == a else tus_adi(a, true), func():
			bekle = ad; _ciz(), "", Pencere.k(150, 110))
		if bekle == a: Pencere.secim(b, true)
		h.add_child(b)
		g.add_child(h)
	ic.add_child(g)
	var vd := Pencere.dugme("Varsayılana dön", Callable())
	vd.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vd.pressed.connect(func():
		tuslar = {}; kaydet()
		Girdi.kur()
		if InputMap.has_action("ayarlar"):
			InputMap.erase_action("ayarlar")
		InputMap.add_action("ayarlar")
		var e := InputEventKey.new(); e.physical_keycode = KEY_O
		InputMap.action_add_event("ayarlar", e)
		oyun.yardim_guncelle()
		_ciz())
	ic.add_child(vd)
	ic.add_child(_bl("Oyun kolu"))
	ic.add_child(_not("Oyun kolu (Xbox / PlayStation): sol çubuk yürür, sağ çubuk nişan alır. A / Çarpı topla ve konuş · X / Kare ya da RT / R2 vur · B / Yuvarlak atıl · Y / Üçgen ye · LT / L2 savuştur · LB, RB / L1, R1 kemer · L3 koş · R3 ulti. Yön tuşları: yukarı el yapımı, aşağı çanta, sol tarif kitabı, sağ meşale. View / Create harita · Menu / Options duraklat ve öbür pencereler."))

func _hileler() -> void:
	_anahtar("Hile modu", Hile.mod, func(on):
		oyun.hile._degis(on)
		_ciz(),
		"Açınca kendiliğinden hiçbir hile gelmez: oyunun içinde hileler tek tek açılır.")
	if Hile.mod and not oyun.basta:
		var hb := Pencere.dugme("Hileler…", Callable())
		hb.pressed.connect(func():
			kapat(); oyun.hile._ac_pen())
		ic.add_child(hb)

func _input(e: InputEvent) -> void:
	if oyun == null: return
	if bekle != "" and e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if e.physical_keycode != KEY_ESCAPE:
			tuslar[bekle] = [int(e.physical_keycode)]
			kaydet()
			tuslari_uygula()
			oyun.yardim_guncelle()
		bekle = ""
		_ciz()
		return
	# ilk tıklamada tam ekran (tarayıcı izin verirse)
	if tam_ekran and e is InputEventMouseButton and e.pressed and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN and not V.has("_tam_denendi"):
		V["_tam_denendi"] = true
		_tam_ekran_uygula()

func _tam_ekran_uygula() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tam_ekran else DisplayServer.WINDOW_MODE_WINDOWED)

func _ses_uygula() -> void:
	for b in [["Muzik", muzik], ["Efekt", efekt]]:
		var i := AudioServer.get_bus_index(b[0])
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, int(b[1]) / 100.0)))

# ------------------------------------------------------------------ kayıtları dışa / içe aktar (tarayıcıda dosya olarak)
func _disa() -> void:
	var d := {}
	for y in ["oto", "1", "2", "3"]:
		var p: String = Kayit.yol(y)
		if FileAccess.file_exists(p): d[y] = FileAccess.get_file_as_string(p)
	var s := JSON.stringify({purple_light = 1, kayitlar = d})
	JavaScriptBridge.download_buffer(s.to_utf8_buffer(), "purple-light-kayitlar.json", "application/json")

var _js_cb = null
func _ice() -> void:
	_js_cb = JavaScriptBridge.create_callback(_ice_geldi)
	var w = JavaScriptBridge.get_interface("window")
	w.__plIce = _js_cb
	JavaScriptBridge.eval("(function(){var i=document.createElement('input');i.type='file';i.accept='.json,application/json';i.onchange=function(){var f=i.files&&i.files[0];if(!f)return;var r=new FileReader();r.onload=function(){window.__plIce(String(r.result))};r.readAsText(f)};i.click()})()")

func _ice_geldi(args) -> void:
	var j = JSON.parse_string(str(args[0]))
	if not (j is Dictionary) or not j.has("kayitlar"):
		oyun.env.mesaj("Bu dosya bir Purple Light kaydı değil", true)
		return
	var n := 0
	for y in j.kayitlar:
		var f := FileAccess.open(Kayit.yol(str(y)), FileAccess.WRITE)
		if f != null:
			f.store_string(str(j.kayitlar[y])); n += 1
	if oyun.basta: oyun.kayit.ana_goster("%d kayıt içe aktarıldı" % n)
	else: oyun.env.mesaj("%d kayıt içe aktarıldı" % n)

func _process(_dt: float) -> void:
	if oyun == null: return
	if Input.is_action_just_pressed("ayarlar") and bekle == "" and not oyun.konusma.visible:
		if acik(): kapat()
		elif not get_tree().paused and not oyun.tus_kapali(): ac()
	elif acik() and bekle == "" and Input.is_action_just_pressed("ui_cancel"): kapat()
