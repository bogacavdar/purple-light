## Ana menü, oyun içi menü, kayıt ve yükleme (belge: Oyun akışı › Açılış 1; Sistemler › Kayıt).
## Otomatik kayıt + 3 elle kayıt yuvası (cihazda, user://). Otomatik kayıt dakikada bir, görev değişince, menüye dönerken ve sayfa
## gizlenirken alınır; sahne, bayılma ve yükleme sırasında alınmaz. Mağaradayken kaydedilirse mağaranın önünde açılır.
## Yeni oyun, Devam et ve Yükle sahneyi baştan kurar (temiz dünya): önceki oyunun kesilen ağaçları, toplananları yeni oyuna geçmez.
class_name Kayit
extends Control

static var bekleyen := {}     # sahne yeniden kurulunca açılacak kayıt ({} ise yeni oyun)
static var devam := false     # Devam et ile girildi (gizli: bir satır)
static var dogrudan := false  # menüyü atla (Yeni oyun / Devam et / Yükle sonrası)

const YUVALAR := ["oto", "1", "2", "3"]
var oyun
var ana
var ic_c := {}
var ic: Control
var ic_liste: VBoxContainer
var oto_t := 60.0
var yaratici
var onceki_pencere := false

func kur(o) -> void:
	oyun = o
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ana_kur()
	_ic_kur()
	yaratici = preload("res://scripts/yaratici.gd").new()
	add_child(yaratici)
	yaratici.kur(self)

## 5.57'ye kadar oyunun adı "Purple Light (Godot deneme)" idi, kayıtlar da o adla duruyordu. İlk açılışta yeni klasöre kopyalanır;
## eskiler silinmez, yeni klasörde olanın üstüne yazılmaz (belge Sistemler › Kayıt)
static func eskiyi_al() -> void:
	if FileAccess.file_exists("user://eski_alindi"): return
	var kok := "/userfs" if OS.has_feature("web") else OS.get_data_dir()
	for g in ["Godot", "godot"]:
		var e := "%s/%s/app_userdata/Purple Light (Godot deneme)" % [kok, g]
		if not DirAccess.dir_exists_absolute(e): continue
		for f in DirAccess.get_files_at(e):
			if f.ends_with(".json") and not FileAccess.file_exists("user://" + f): DirAccess.copy_absolute(e + "/" + f, "user://" + f)
		break
	var i := FileAccess.open("user://eski_alindi", FileAccess.WRITE)
	if i != null: i.store_string("1")

static func yol(y: String) -> String:
	return "user://kayit_%s.json" % y

static func oku(y: String) -> Dictionary:
	if not FileAccess.file_exists(yol(y)): return {}
	var f := FileAccess.open(yol(y), FileAccess.READ)
	if f == null: return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

static func en_yeni() -> String:
	var en := ""
	var t := -1.0
	for y in YUVALAR:
		var d := oku(y)
		if not d.is_empty() and float(d.get("zaman", 0)) > t:
			t = float(d.zaman); en = y
	return en

# ------------------------------------------------------------------ kaydet
func kaydedilebilir() -> bool:
	return oyun.arena == null and not oyun.basta and not oyun.cine.acik and not oyun.uyanis.acik and not oyun.sahne.acik and not oyun.oyuncu.bayildi and not oyun.magara.yukleme.visible and oyun.oyuncu.hp > 0.0

func kaydet(y: String) -> bool:
	if not kaydedilebilir(): return false
	var d: Dictionary = oyun.durum_al()
	d.zaman = Time.get_unix_time_from_system()
	d.surum = oyun.SURUM
	var f := FileAccess.open(yol(y), FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true

func sil(y: String) -> void:
	if FileAccess.file_exists(yol(y)): DirAccess.remove_absolute(yol(y))

var son_kare := 0

func _process(dt: float) -> void:
	if oyun.basta: return
	oto_t -= dt
	if oto_t <= 0.0:
		oto_t = 60.0
		kaydet("oto")
	var acik: bool = _pencere_acik() or oyun.pencere_acik() or oyun.harita_k.acik() or oyun.almanak.acik() or oyun.basarim.acik() or oyun.ayarlar.acik()
	if Engine.get_process_frames() - son_kare > 1: onceki_pencere = true      # harita gibi oyunu durduran pencere yeni kapandı: aynı Esc menüyü açmasın
	son_kare = Engine.get_process_frames()
	if Input.is_action_just_pressed("ui_cancel"):
		if ic.visible:
			ic.visible = false
		elif not acik and not onceki_pencere and oyun.hud.visible:      # son yolculukta ve son gecede menü açılmaz
			ic_ac()
	onceki_pencere = acik

func _pencere_acik() -> bool:
	return oyun.konusma.visible or oyun.istasyon.pencere.visible or oyun.pazar.pencere.visible or oyun.el_yapimi.acik_mi() or oyun.sahne.acik or oyun.env.canta.visible or oyun.magara.yukleme.visible or oyun.cine.acik or oyun.uyanis.ad_kutu.visible or oyun.yetenek.visible or oyun.karakter.visible or oyun.sinan.visible or oyun.atolye.visible

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_WM_CLOSE_REQUEST:
		if oyun != null: kaydet("oto")

# ------------------------------------------------------------------ yeni oyun, yükle: sahne baştan kurulur
func yukle(y: String) -> void:
	var d := oku(y)
	if d.is_empty(): return
	bekleyen = d
	dogrudan = true
	get_tree().reload_current_scene()

# ------------------------------------------------------------------ ana menü (ana_menu.gd: web'deki görünüş)
func _ana_kur() -> void:
	ana = preload("res://scripts/ana_menu.gd").new()
	add_child(ana)
	ana.kur(self)

func ana_dugmeler() -> void:
	ana.dugmeler()

## oyun içi menü düğmesi: ortak ahşap tema (Tema), sıradaki iş (dolu) altın çerçeveli
func _dugme(t: String, f: Callable, dolu := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(300, 44)
	b.add_theme_font_size_override("font_size", 19)
	b.clip_text = true
	if dolu:
		for s in ["normal", "focus"]:
			var st: StyleBox = Tema.dugme_sb.get("hover", null)
			if st != null: b.add_theme_stylebox_override(s, st)
	b.pressed.connect(f)
	return b

func _web_ac(dt: Dictionary) -> void:
	var K: Dictionary = oyun.toplama_veri.kisiler[0]
	bekleyen = WebKayit.cevir(dt, Vector2(K.x, K.y))
	dogrudan = true
	get_tree().reload_current_scene()

func ana_goster(mesaj := "") -> void:
	ana.visible = true
	ic.visible = false
	oyun.basta = true
	oyun.oyuncu.kilit = true
	ana.bilgi.text = mesaj
	ana_dugmeler()

func ana_gizle() -> void:
	ana.visible = false
	oyun.basta = false
	oyun.oyuncu.kilit = false

# ------------------------------------------------------------------ oyun içi menü (Esc)
func _ic_kur() -> void:
	ic = PanelContainer.new()
	ic.visible = false
	add_child(ic)
	ic_c = Pencere.cerceve(ic, oyun, "menu", "", func(): ic.visible = false, Vector2(560, 520))
	ic_liste = Pencere.kayan(ic_c.v, 8)
	Pencere.sigdir(ic, ic_liste)

func ic_ac() -> void:
	ic.visible = true
	_ic_ana()

func _ic_temizle(baslik: String, soru := "") -> void:
	Pencere.temizle(ic_liste)
	ic_c.baslik.text = baslik
	if soru != "": ic_liste.add_child(Pencere.zengin(soru, Pencere.k(18, 14)))

func _ic_ana() -> void:
	_ic_temizle("Duraklatıldı")
	ic_liste.add_child(_dugme("Devam et", func(): ic.visible = false, true))
	ic_liste.add_child(_dugme("Kaydet", _ic_kaydet))
	ic_liste.add_child(_dugme("Kayıttan yükle", _ic_yukle))
	ic_liste.add_child(_dugme("Karakter, yetenek, almanak…", _ic_pencereler))
	ic_liste.add_child(_dugme("Ayarlar", func():
		ic.visible = false
		oyun.ayarlar.ac()))
	ic_liste.add_child(_dugme("Ana menüye dön", func():
		kaydet("oto")
		ic.visible = false
		dogrudan = false
		bekleyen = {}
		get_tree().reload_current_scene()))
	_ic_ortala()

## kolla (ve fareyle) tuşu olmayan bütün pencerelere giden yol
func _ic_pencereler() -> void:
	oyun.kol.secili = null; oyun.kol.sec_yer = Vector2.ZERO      # seçim ilk düğmeden başlasın
	_ic_temizle("Pencereler ve işler")
	var g := GridContainer.new(); g.columns = 2
	g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6)
	for a in [["Görevler", "gorevler"], ["Karakter", "karakter"], ["Yetenekler", "yetenek"], ["Çanta", "canta"], ["El yapımı", "el_yapimi"], ["Tarif kitabı", "kitap"], ["Almanak", "almanak"], ["Harita", "harita"], ["İşaret koy", "isaret"],
			["İnşa et", "insa"], ["Kamp ateşi yak", "kamp"], ["Bin / in", "bin"], ["Robot köpekler", "kopek"], ["Meşaleye reçine sür", "recine"], ["Eli boşalt", "eli_bosalt"]]:
		if a[1] == "kopek" and (oyun.gezgin == null or oyun.gezgin.kopekler.is_empty()): continue      # ilk köpek gelene kadar görünmez
		var b := _dugme(a[0], func():
			ic.visible = false
			if a[1] == "gorevler": oyun.yan.ac.call_deferred()
			else: oyun.hud_menu._tus(a[1]))
		b.custom_minimum_size = Vector2(230, 42)
		b.add_theme_font_size_override("font_size", 16)
		g.add_child(b)
	ic_liste.add_child(g)
	ic_liste.add_child(_dugme("‹ Geri", _ic_ana))
	_ic_ortala()

func _ic_kaydet() -> void:
	_ic_temizle("Kaydet")
	for y in ["1", "2", "3"]:
		var d := oku(y)
		var ad := "Kayıt %s · %s" % [y, "boş" if d.is_empty() else "Sv %d · Gün %d" % [int(d.env.sv), int(d.zaman_oyun.gun)]]
		var h := HBoxContainer.new()
		h.add_child(_dugme(ad, _yuvaya.bind(y)))
		if not d.is_empty():
			var s := _dugme("Sil", _sil_sor.bind(y)); s.custom_minimum_size = Vector2(70, 46)
			h.add_child(s)
		ic_liste.add_child(h)
	ic_liste.add_child(_dugme("Geri", _ic_ana))
	_ic_ortala()

func _yuvaya(y: String) -> void:
	var d := oku(y)
	if d.is_empty():
		_kaydet_bildir(y)
		return
	_ic_temizle("Kaydet", "Bu yuvada bir kayıt var (Seviye %d, Gün %d). Yeni kaydı üzerine yazayım mı?" % [int(d.env.sv), int(d.zaman_oyun.gun)])
	ic_liste.add_child(_dugme("Üzerine yaz", func(): _kaydet_bildir(y), true))
	ic_liste.add_child(_dugme("Vazgeç", _ic_kaydet))
	_ic_ortala()

func _kaydet_bildir(y: String) -> void:
	ic.visible = false
	var ok_: bool = kaydet(y)
	oyun.env.mesaj("Kaydedildi: Kayıt %s" % y if ok_ else "Şu an kaydedilemiyor.", not ok_)

func _sil_sor(y: String) -> void:
	_ic_temizle("Kaydı sil", "Kayıt %s silinecek. Emin misiniz? Bu geri alınamaz." % y)
	ic_liste.add_child(_dugme("Eminim, sil", func():
		sil(y)
		_ic_kaydet()))
	ic_liste.add_child(_dugme("Vazgeç", _ic_kaydet, true))
	_ic_ortala()

func _ic_yukle() -> void:
	_ic_temizle("Kayıttan yükle")
	for y in YUVALAR:
		var d := oku(y)
		var ad := "Otomatik kayıt" if y == "oto" else "Kayıt %s" % y
		var b := _dugme(ad + (" · boş" if d.is_empty() else " · Sv %d · Gün %d" % [int(d.env.sv), int(d.zaman_oyun.gun)]), yukle.bind(y))
		b.disabled = d.is_empty()
		ic_liste.add_child(b)
	ic_liste.add_child(_dugme("Geri", _ic_ana))
	_ic_ortala()

func _ic_ortala() -> void:
	ic_liste.get_meta("kayan").scroll_vertical = 0
