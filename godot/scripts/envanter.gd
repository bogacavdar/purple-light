## Çanta, alet kemeri, tokluk ve kısa bildirimler (web: inv, belt/hand, food, toast).
## Sayılar ve eşya resimleri data/toplama.json'dan (web oyunundan otomatik).
extends Node

var oyun
var G: Dictionary                # data/toplama.json
var inv := {}                    # eşya adı → adet
var kemer: Array = [null, null, null, null, null]   # web belt: başta 5 yuva; Kemer I–IV ile 6, 8, 10, 12 (kemer_boyu)
var el := -1                     # elde tutulan kemer yuvası (-1: el boş)
var tokluk := 100.0
var aclik_hasar := 0.0
var dayan := {}                  # alet adı → kalan dayanıklılık
var gorulen := {}                # web seen: bir kez eline geçmiş her eşya
var vio := 0
var xp := 0
var sv := 1
var vio_yazi: Label
var sv_yazi: Label
var puan_dugme: Button
var xp_cubuk: ProgressBar

var ikon := {}                   # eşya adı → Texture2D
var ust: Control
var tok_cubuk: ProgressBar
var kemer_kutu: GridContainer
var canta   # canta.gd (PanelContainer)
var bildirim: VBoxContainer
var ilerleme: ProgressBar
var ilerleme_yazi: Label

func kur(o) -> void:
	oyun = o
	G = oyun._json("res://data/toplama.json")
	for k in G.items:
		var A: Dictionary = G.items[k]
		if A.has("file"):
			ikon[k] = load(A.file)
	inv = G.start.inv.duplicate()
	for n in inv:
		gorulen[n] = true
	tokluk = float(G.start.food)
	_arayuz()
	kemer_ciz()
	vio_ekle(0)
	_sv_ciz()

func ikon_al(n: String) -> Texture2D:
	return ikon.get(n, null)

func adet(n: String) -> int:
	return int(inv.get(n, 0))

func ekle(n: String, k: int = 1) -> void:
	inv[n] = adet(n) + k
	if oyun.basarim != null: oyun.basarim.esya(n)
	if not gorulen.has(n) and oyun.sk("T6") and oyun.pazar != null and oyun.pazar.P.ham.has(n):
		# İlk keşif ödülü: yeni malzeme ilk bulunduğunda fiyatının 5 katı
		var r := int(round(oyun.pazar.taban(n) * 5.0))
		if r > 0:
			vio_ekle(r)
			mesaj("İlk keşif: %s · +%d Vio" % [n, r])
	if not gorulen.has(n) and oyun.duyuru != null: oyun.duyuru.duyur(n)
	gorulen[n] = true
	if oyun.kademe_k != null: oyun.kademe_k.alindi(n)
	# aletler ve silahlar kemerdeki ilk boş yuvaya kendiliğinden girer (web: hotItem)
	if (G.tools.has(n) or oyun.kusanma.silah.has(n) or oyun.yapi.yapi_mi(n) or n == "Kamp ateşi" or n == "Duman fişeği" or n == "Duman tütsüsü" or (oyun.ses != null and oyun.ses.alet_mi(n))) and kemer.find(n) < 0:
		var i := kemer.find(null)
		if i >= 0:
			kemer[i] = n
			if G.tools.has(n) and not dayan.has(n):
				dayan[n] = int(G.tools[n].dur)
	kemer_ciz()
	if canta.visible:
		canta_ciz()
	if oyun.el_yapimi and oyun.el_yapimi.pencere.visible:
		oyun.el_yapimi.ciz()

func eksilt(n: String, k: int = 1) -> void:
	inv[n] = maxi(0, adet(n) - k)
	if inv[n] == 0:
		inv.erase(n)
		var i := kemer.find(n)
		if i >= 0:
			kemer[i] = null
			if el == i:
				el = -1
	kemer_ciz()
	if canta.visible:
		canta_ciz()

func elde() -> String:
	if el < 0 or el >= kemer.size() or kemer[el] == null:
		return ""
	return kemer[el]

func elde_tur() -> String:
	var h := elde()
	return G.tools[h].kind if G.tools.has(h) else ""

## web aletin aşınması: her kullanımda 1 azalır; 0'da körelir ve iş görmez
func alet_kullan(n: String) -> bool:
	if not dayan.has(n):
		dayan[n] = int(G.tools[n].dur)
	if Hile.dayan: return true
	if dayan[n] <= 0:
		mesaj("%s köreldi! Demirci Dursun'da bilenir." % n, true)
		return false
	# Sağlam aletler: %20/%40/%60 ihtimalle aşınmaz
	if not (oyun.kesif.alet_usta() and randf() < 0.2) and not (randf() < (0.6 if oyun.sk("A7") else (0.4 if oyun.sk("A6") else (0.2 if oyun.sk("A5") else 0.0)))):
		dayan[n] -= 1
	if dayan[n] <= 0:
		mesaj("%s köreldi!" % n, true)
	kemer_ciz()
	return true

## web eat(): tokluk dolar (100'ü geçmez), şifalı yiyecek can da verir
func ye() -> void:
	var sec := ""
	var h := elde()
	if h != "" and _yenir(h):
		sec = h
	else:
		var en := 1e9
		for n in inv:
			if _yenir(n) and float(G.items[n].food) < en:
				en = float(G.items[n].food)
				sec = n
	if sec == "":
		mesaj("Yiyecek bir şeyin yok", true)
		return
	var f := float(G.items[sec].food)
	var hl := float(G.items[sec].heal)
	eksilt(sec)
	if sec == "Mana iksiri" and oyun.buyu != null: oyun.buyu.iksir()
	tokluk = minf(100.0, tokluk + f)
	oyun.ogr.yedi(sec)
	if hl > 0:
		hl *= 1.5 if oyun.sk("D12") else 1.0
		oyun.oyuncu.hp = minf(oyun.oyuncu.hp_max, oyun.oyuncu.hp + hl)
		oyun.can_guncelle(oyun.oyuncu.hp, oyun.oyuncu.hp_max)
	oyun.yazi(oyun.oyuncu.position + Vector2(0, -26), "+%d tokluk" % int(f), Color("#f2b84b"), 8)

## web hungerEarly: öğreticide ve ilk 2 gün ×0,5, 3–4. gün ×0,75, sonra ×1
func aclik_hizi() -> float:
	var g: int = oyun.zaman.gun
	return 0.5 if g <= 2 or oyun.ogr.acik() else (0.75 if g <= 4 else 1.0)

## 35'in altına ilk inişte duyuru ve bildirim, 25'in altında ara ara düşünce balonu (web tickHunger, tickStomach)
const ACIM := ["Açım…", "Midem kazınıyor!", "Bir şeyler yemeliyim.", "Karnım guruldadı…"]
var aclik_dedi := false       # ilk uyarı yapıldı (kayıtta)
var _acim_t := 0.0

func _aclik_uyar(dt: float) -> void:
	if tokluk < 35.0 and not aclik_dedi:
		aclik_dedi = true
		if not (oyun.ogr.acik() and oyun.ogr.tz <= 2):     # öğretici kartı zaten anlatıyor
			oyun.duyuru.duyur("Karnın guruldadı", "Kemal: “Bir şeyler ye evlat”")
			mesaj("%s bir şey ye. Pişmiş yemek böğürtlenden çok daha doyurur." % ("Yemek düğmesiyle" if DisplayServer.is_touchscreen_available() else Ayarlar.tus_adi("ye").split(",")[0] + " ile"), true)
	_acim_t -= dt
	if tokluk < 25.0 and _acim_t <= 0.0:
		_acim_t = 9.0 if tokluk <= 0.0 else (16.0 if tokluk < 12.0 else 26.0)
		oyun.balon("Açlıktan bayılacağım!" if tokluk <= 0.0 else str(ACIM.pick_random()), 2.6)

func _yenir(n: String) -> bool:
	return G.items.has(n) and (float(G.items[n].food) > 0 or float(G.items[n].heal) > 0) and adet(n) > 0

func _process(dt: float) -> void:
	# web tickHunger: bir günde (720 sn) boşalır; ilk günler daha yavaş (aclik_hizi); pencere açıkken durur
	if not oyun.sakin() and not oyun.basta and not oyun.zaman.durdu():
		_aclik_uyar(dt)
		tokluk = maxf(0.0, tokluk - float(G.hunger.perSec) * aclik_hizi() * oyun.aclik_kat() * (0.75 if oyun.sk("D13") else 1.0) * (0.8 if oyun.kesif != null and oyun.kesif.usta("Yiyecek") else 1.0) * (1.25 if oyun.hava != null and oyun.hava.canli() and oyun.hava.mevsim() == 3 else 1.0) * (0.0 if oyun.yemek != null and oyun.yemek.var_mi("doygun") else 1.0) * dt)
	tok_cubuk.value = tokluk
	tok_cubuk.modulate = Color.WHITE.lerp(Color("#ff4a3a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if tokluk < 25.0 else Color.WHITE
	if tokluk <= 0.0 and not oyun.oyuncu.bayildi and not oyun.zaman.durdu():
		aclik_hasar += dt
		if aclik_hasar >= 1.0:
			aclik_hasar = 0.0
			oyun.oyuncu.hp = maxf(0.0, oyun.oyuncu.hp - 1.6)
			oyun.can_guncelle(oyun.oyuncu.hp, oyun.oyuncu.hp_max)
	var tus: bool = not oyun.konusma.visible and not oyun.tus_kapali()      # konuşmada sayılar seçenek seçer
	for i in mini(kemer.size(), 10):     # 11. ve 12. yuvanın tuşu yok
		if tus and Input.is_action_just_pressed("kemer%d" % (i + 1)):
			el = -1 if el == i else i
			kemer_ciz()
			_el_degisti()
	if tus and Input.is_action_just_pressed("kemer_sonraki"):
		el = el + 1 if el < kemer.size() - 1 else -1
		kemer_ciz()
		_el_degisti()
	if Input.is_action_just_pressed("canta"):
		if canta.visible: canta.kapat()
		elif not oyun.pencere_acik(): canta.ac()
	if Girdi.deneme() and Input.is_action_just_pressed("deneme_alet"):
		for n in ["Taş balta", "Taş kazma", "Taş kılıç"]:
			if adet(n) == 0:
				ekle(n)
		vio_ekle(100)
		mesaj("Deneme: Taş balta, Taş kazma, Taş kılıç ve 100 Vio verildi")

# ------------------------------------------------------------------ arayüz
func _arayuz() -> void:
	var hud: CanvasLayer = oyun.hud
	tok_cubuk = ProgressBar.new()
	tok_cubuk.custom_minimum_size = Vector2(180, 10)
	tok_cubuk.show_percentage = false
	tok_cubuk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tok_cubuk.max_value = 100.0
	var bg := StyleBoxFlat.new(); bg.bg_color = Color("#3a2a16"); bg.border_color = Color("#0b0f0a"); bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("#f2a33a")
	tok_cubuk.add_theme_stylebox_override("background", bg)
	tok_cubuk.add_theme_stylebox_override("fill", fg)
	oyun.can_cubugu.get_parent().add_child(tok_cubuk)
	oyun.can_cubugu.get_parent().move_child(tok_cubuk, 1)
	var sat := HBoxContainer.new()
	sat.add_theme_constant_override("separation", 10)
	vio_yazi = Label.new(); vio_yazi.add_theme_color_override("font_color", Color("#d8b0ff")); oyun._golge(vio_yazi)
	sv_yazi = Label.new(); oyun._golge(sv_yazi)
	xp_cubuk = ProgressBar.new(); xp_cubuk.custom_minimum_size = Vector2(90, 8); xp_cubuk.show_percentage = false
	xp_cubuk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var xb := StyleBoxFlat.new(); xb.bg_color = Color("#16202a"); var xf := StyleBoxFlat.new(); xf.bg_color = Color("#6ab0e8")
	xp_cubuk.add_theme_stylebox_override("background", xb); xp_cubuk.add_theme_stylebox_override("fill", xf)
	sat.add_child(vio_yazi); sat.add_child(sv_yazi); sat.add_child(xp_cubuk)
	puan_dugme = Button.new(); puan_dugme.add_theme_font_size_override("font_size", 12)
	puan_dugme.add_theme_color_override("font_color", Color("#ffe27a")); puan_dugme.visible = false
	puan_dugme.pressed.connect(func(): oyun.karakter.ac())
	sat.add_child(puan_dugme)
	oyun.can_cubugu.get_parent().add_child(sat)
	oyun.can_cubugu.get_parent().move_child(sat, 2)
	# kemer: altta ortada, tek sıra; dar ekrana sığmıyorsa iki sıra (yukarı doğru büyür)
	kemer_kutu = GridContainer.new()
	kemer_kutu.add_theme_constant_override("h_separation", 4)
	kemer_kutu.add_theme_constant_override("v_separation", 4)
	hud.add_child(kemer_kutu)
	kemer_kutu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 4)
	kemer_kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kemer_kutu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kemer_kutu.get_viewport().size_changed.connect(_kemer_sirala)
	# toplama çubuğu: oyuncunun üstünde değil, kemerin üstünde ortada
	var ik := VBoxContainer.new()
	ilerleme_yazi = Label.new()
	ilerleme_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oyun._golge(ilerleme_yazi)
	ilerleme = ProgressBar.new()
	ilerleme.custom_minimum_size = Vector2(160, 8)
	ilerleme.show_percentage = false
	var pb := StyleBoxFlat.new(); pb.bg_color = Color("#1b2418"); pb.border_color = Color("#0b0f0a"); pb.set_border_width_all(1)
	var pf := StyleBoxFlat.new(); pf.bg_color = Color("#9fe07a")
	ilerleme.add_theme_stylebox_override("background", pb)
	ilerleme.add_theme_stylebox_override("fill", pf)
	ik.add_child(ilerleme_yazi)
	ik.add_child(ilerleme)
	ik.visible = false
	hud.add_child(ik)
	ik.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	ilerleme.set_meta("kutu", ik)
	# envanter penceresi (I): canta.gd
	canta = preload("res://scripts/canta.gd").new()
	hud.add_child(canta)
	canta.kur(oyun, self)
	# bildirimler: üstte ortada
	bildirim = VBoxContainer.new()
	hud.add_child(bildirim)
	bildirim.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)
	bildirim.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bildirim.alignment = BoxContainer.ALIGNMENT_BEGIN

func _yuva(n, sec: bool, sayi: int, ust_yazi: String) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.1, 0.13, 0.1, 0.85)
	st.border_color = Color("#ffd84a") if sec else Color("#2a3328")
	st.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(40, 40)
	var c := Control.new()
	c.custom_minimum_size = Vector2(36, 36)
	p.add_child(c)
	if n != null and ikon.has(n):
		var t := TextureRect.new()
		t.texture = ikon[n]
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(32, 32)
		t.position = Vector2(2, 2)
		c.add_child(t)
		p.tooltip_text = n
	if sayi > 1:
		var l := Label.new()
		l.text = str(sayi)
		l.add_theme_font_size_override("font_size", 12)
		oyun._golge(l)
		l.position = Vector2(20, 20)
		c.add_child(l)
	# silah ve zırh rozeti (web v265): ⚔ hasar ya da 🛡 savunma
	var rz := rozet(n)
	if rz != "":
		var kl := rz.begins_with("⚔")
		var ri := TextureRect.new()
		ri.texture = _rozet_resim(kl)
		ri.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ri.position = Vector2(1, 27)
		ri.size = Vector2(7, 7)
		c.add_child(ri)
		var r := Label.new()
		r.text = rz.substr(1)
		r.add_theme_font_size_override("font_size", 10)
		r.add_theme_color_override("font_color", Color("#ffd0a0") if kl else Color("#a0d8ff"))
		oyun._golge(r)
		r.position = Vector2(9, 23)
		c.add_child(r)
	if ust_yazi != "":
		var u := Label.new()
		u.text = ust_yazi
		u.add_theme_font_size_override("font_size", 10)
		oyun._golge(u)
		u.position = Vector2(1, -3)
		c.add_child(u)
	return p

## Kemer I–IV: 6, 8, 10, 12 yuva (web hotN)
func yuva_sayisi() -> int:
	return 12 if oyun.sk("A4") else (10 if oyun.sk("A3") else (8 if oyun.sk("A2") else (6 if oyun.sk("A1") else 5)))

## kemeri yeteneğin verdiği boya getirir (oyuncu.yetenek_uygula: alınca, yüklenince)
func kemer_boyu() -> void:
	var n := yuva_sayisi()
	if kemer.size() == n: return
	for i in range(n, kemer.size()):     # küçülürse dışta kalan alet boş yuvaya geçer
		var b := kemer.find(null)
		if kemer[i] != null and b >= 0 and b < n: kemer[b] = kemer[i]
	kemer.resize(n)
	if el >= n: el = -1
	kemer_ciz()
	oyun.yardim_guncelle()

## yazılarda geçen yuva tuşları
func kemer_tuslari() -> String:
	return "1–%d" % kemer.size() if kemer.size() < 10 else "1–0"

## solda meşale yuvasına, sağda kenara yer kalmıyorsa kemer iki sıra olur
func _kemer_sirala() -> void:
	var sig := int((kemer_kutu.get_viewport_rect().size.x - 100.0) / 44.0)
	kemer_kutu.columns = kemer.size() if kemer.size() <= sig else ceili(kemer.size() / 2.0)

func kemer_ciz() -> void:
	for c in kemer_kutu.get_children():
		c.queue_free()
	_kemer_sirala()
	for i in kemer.size():
		var n = kemer[i]
		var s := 0 if n == null else adet(n)
		var y := _yuva(n, el == i, s, str((i + 1) % 10) if i < 10 else "")
		var ii := i
		y.set_drag_forwarding(Callable(), func(_at, d): return canta != null and canta.visible and canta.kemere_birakilir(d), func(_at, d): canta.kemere_birak(d, ii))
		y.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and oyun.kontrol != null: oyun.kontrol.yuva_menu(ii, e.global_position)
			elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not (canta != null and canta.visible):
				el = -1 if el == ii else ii
				_el_degisti()
				kemer_ciz())
		kemer_kutu.add_child(y)

## elde bir yapı varsa yerleştirme başlar; bırakılınca biter
func _el_degisti() -> void:
	var Y = oyun.yapi
	if Y.yerlestiriyor() and Y.yer.tasinan == null: Y.vazgec()
	var h := elde()
	if Y.yapi_mi(h) and adet(h) > 0: Y.basla(h)

## çantada bir şeye tıklamak: yapıysa yere kurmaya başla, giyilecekse giy
func _canta_tik(n: String) -> void:
	if oyun.yapi.yapi_mi(n):
		canta.visible = false
		oyun.yapi.basla(n)
	elif oyun.yuva_of(n) != "":
		oyun.giy(n)
		canta_ciz()
	elif oyun.buyu != null and oyun.buyu.ok_mu(n):
		oyun.buyu.ok_sec(n)
		canta_ciz()

func canta_ciz() -> void:
	canta.ciz()

## bildirim de isim, balon ve konuşma penceresiyle aynı ailedendir; uzunsa satıra bölünür, görev kartının altına girmez
func _bildir_giydir(l: Label, kotu: bool) -> void:
	var boy := 14 if DisplayServer.is_touchscreen_available() else 18
	Tema.soz_yazi(l, boy)
	var s := Tema.soz_kutu(12, 4)
	if kotu:
		l.add_theme_color_override("font_color", Color("#ffb9ab"))
		s.border_color = Color("#c4574a")
	l.add_theme_stylebox_override("normal", s)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var V: Vector2 = oyun.get_viewport().get_visible_rect().size
	var en := 760.0
	if oyun.gorev != null and oyun.gorev.kart != null and oyun.gorev.kart.is_visible_in_tree():
		en = minf(en, 2.0 * (oyun.gorev.kart.get_global_rect().position.x - V.x / 2.0) - 20.0)
	en = clampf(en, 240.0, V.x - 24.0)
	if Tema.soz_font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 28.0 > en:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = en

var _kart_bagli := false
func _bildir_yenile() -> void:
	for l in bildirim.get_children():
		if l is Label and l.has_meta("kotu"): _bildir_giydir(l, l.get_meta("kotu"))

## aynı karede art arda gelse de ekranda en çok 4 bildirim durur; pencere açıkken başlığı örtmesin diye tek bildirim, ekranın tepesinde
func bildir_yer(pen: bool) -> void:
	if oyun.ev != null and oyun.ev.acik: return      # ev planında yerini ev_ici.gd verir
	bildirim.offset_top = 3.0 if pen else 40.0
	bildirim.offset_bottom = bildirim.offset_top
	_bildir_kirp()

func _bildir_kirp() -> void:
	var pen: bool = oyun.pencere_acik() and not oyun.konusma.visible or (oyun.el_yapimi != null and oyun.el_yapimi.acik_mi())
	while bildirim.get_child_count() > (1 if pen else 4):
		var e := bildirim.get_child(0)
		bildirim.remove_child(e); e.queue_free()

func mesaj(t: String, kotu: bool = false) -> void:
	var l := Label.new()
	l.text = Kol.metin(t)
	l.set_meta("kotu", kotu)
	_bildir_giydir(l, kotu)
	if not _kart_bagli and oyun.gorev != null and oyun.gorev.kart != null:      # görev kartı sonradan açılınca ekrandaki bildirim altında kalmaz
		_kart_bagli = true
		oyun.gorev.kart.visibility_changed.connect(_bildir_yenile, CONNECT_DEFERRED)
		oyun.gorev.kart.item_rect_changed.connect(_bildir_yenile, CONNECT_DEFERRED)
	bildirim.add_child(l)
	if kotu and oyun.ses != null: oyun.ses.cal("bad", 0.5)
	_bildir_kirp()
	await get_tree().create_timer(3.2).timeout
	if is_instance_valid(l):
		l.queue_free()

## toplama bildirimi birikir (web pickToast): ekranda aynı şeyin "+1"i varken yenisi çıkmaz, aynısı +2, +3 olur, süresi baştan başlar
var _pt := {}
func topla_bildir(n: String, k: int = 1) -> void:
	var o = _pt.get(n, null)
	var say := k
	if o != null and is_instance_valid(o.l):
		say = int(o.n) + k
		o.l.queue_free()
	var l := Label.new()
	l.text = "+%d %s" % [say, n]
	_bildir_giydir(l, false)
	bildirim.add_child(l)
	_bildir_kirp()
	_pt[n] = {n = say, l = l}
	await get_tree().create_timer(3.2).timeout
	if is_instance_valid(l): l.queue_free()

func ilerleme_goster(yazi: String, k: float) -> void:
	var kutu: Control = ilerleme.get_meta("kutu")
	kutu.visible = k >= 0.0
	if k >= 0.0:
		ilerleme_yazi.text = yazi
		ilerleme.value = k * 100.0

func vio_ekle(n: int) -> void:
	if n < 0 and Hile.sonsuz: n = 0   # Sınırsız Vio: satın almak Vio'nu azaltmaz
	if oyun.ist != null: oyun.ist.vio(maxi(n, -vio))
	vio = maxi(0, vio + n)
	if n > 0 and oyun.ses != null: oyun.ses.cal("gold" if n >= 100 else "coin", 0.7)
	vio_yazi.text = ("%d Vio ∞" if Hile.sonsuz else "%d Vio") % vio

## web gainXP: seviye eşiği need(L) (Sv 16'ya kadar 40·1,35^(L-1), sonra 3606·(1+0,06·(L-16)))
func xp_ekle(n: int) -> void:
	if oyun.sakin() and oyun.ogr.acik(): return
	n = int(round(n * (1.0 + (0.35 if oyun.sk("B6") else (0.2 if oyun.sk("B5") else (0.1 if oyun.sk("B4") else 0.0))))))
	xp += n
	oyun.yazi(oyun.oyuncu.position + Vector2(0, -30), "+%d XP" % n, Color("#9fd0f0"), 7)
	var need: Array = G.xpNeed
	while sv - 1 < need.size() and int(need[sv - 1]) > 0 and xp >= int(need[sv - 1]):
		xp -= int(need[sv - 1])
		sv += 1
		if oyun.duyuru != null: oyun.duyuru.seviye(sv)
		if oyun.ses != null: oyun.ses.cal("level")
		oyun.oyuncu.yetenek_uygula()
		if oyun.puan_ders == 0: _puan_dersi()
	_sv_ciz()

## web ilk seviye dersi: ilk kez seviye atlayınca kart; "Puanımı vereyim" karakter penceresini açar
func _puan_dersi() -> void:
	oyun.puan_ders = 1
	# önce seviye afişi görünür; dövüş ya da açık bir pencere varsa ders de bekler
	while oyun.duyuru.dovus or not oyun.duyuru.seviye_gorundu() or oyun.zaman.durdu(): await get_tree().create_timer(0.2).timeout
	oyun.konusma.ac("", null, "[b]Seviye puanı kazandın: %d[/b]\n\nHer seviye atlayışta [b]seviye puanı[/b] gelir. Puanı hangi özelliğe verirsen o gelişir: toplama hızı, hareket, can, enerji, güç…\n\n[b]Karakter[/b] penceresinde ([b]C[/b]) istediğin özelliğin yanındaki [b]+[/b] düğmesine bas. Verdiğin puanları sonradan Savaşçı Börü, Vio karşılığı sıfırlar; puanın kaldıkça seviye çubuğunun yanında hatırlatılır." % oyun.puan_bos(), [{t = "Sonra", kapat = true}, {t = "Puanımı vereyim", pri = true, f = func(): oyun.karakter.ac()}])

func _sv_ciz() -> void:
	var need: int = int(G.xpNeed[mini(sv - 1, G.xpNeed.size() - 1)])
	sv_yazi.text = "Seviye %d" % sv
	if puan_dugme != null and oyun.kusanma.size() > 0:
		var b: int = oyun.puan_bos()
		puan_dugme.visible = b > 0
		puan_dugme.text = "%d puan ver" % b
	xp_cubuk.max_value = maxf(1.0, float(need))
	xp_cubuk.value = float(xp) if need > 0 else 1.0

func rozet(n) -> String:
	if n == null: return ""
	var K: Dictionary = oyun.kusanma
	if K.silah.has(n): return "⚔%d" % int(K.silah[n].dmg)
	if K.esya.has(n) and int(K.esya[n].get("def", 0)) > 0: return "🛡%d" % int(K.esya[n].def)
	return ""



## yazı tipinde ⚔ ve 🛡 olmadığı için rozetin küçük kılıç ve kalkan resmi elle çizilir
var _rz := {}
func _rozet_resim(kilic: bool) -> Texture2D:
	if _rz.has(kilic): return _rz[kilic]
	var im := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	var A := ["......X", ".....X.", "X...X..", ".X.X...", "..X....", ".X.X...", "X......"] if kilic else ["XXXXXXX", "X.....X", "X.....X", "X.....X", ".X...X.", "..X.X..", "...X..."]
	var c := Color("#ffd0a0") if kilic else Color("#a0d8ff")
	for y in 7:
		for x in 7:
			if A[y][x] == "X": im.set_pixel(x, y, c)
			elif not kilic and y < 6 and x > 0 and x < 6 and A[y][x] == "." and y <= 3 + (0 if x < 1 else 0): im.set_pixel(x, y, Color(c.r, c.g, c.b, 0.35))
	_rz[kilic] = ImageTexture.create_from_image(im)
	return _rz[kilic]

