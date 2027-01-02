extends CanvasLayer
## Almanak (web v2.13 ve sonrası; belge Sistemler › Almanak). U ile ya da küçük haritanın üstündeki kitap düğmesiyle açılır, açıkken oyun durur.
## Sol: adım bastığın biyomlar (girdiğin sırayla), Tatlı su balıkları, Deniz canlıları, Yıldızsızlar. Sağ: seçili sayfanın kartları.
## Kart ilk avına kadar siyah siluet ve ???; avlanınca resmi, huyu, değerleri, saldırıları, düşürdükleri, Reis sayacı; Reis yenilince altın.

var oyun
const CANLI := preload("res://scripts/canli.gd")
const BIO_DOSYA := ["cayir", "orman", "bataklik", "kayalik", "kul", "kristal"]
const BAD := ["Çayır", "Orman", "Bataklık", "Kayalık Dağ", "Kül Diyarı", "Mor Kristal Vadisi"]
const SU := [["Çayır · Orman", 0], ["Bataklık · Kayalık Dağ", 1], ["Kül Diyarı · Mor Kristal Vadisi", 2]]
const HUY_R := {"zararsız": "#8fe86a", "nötr": "#ffd23a", "saldırgan": "#ff6a5a"}
const SEF_YAZI := {"Yankı Kraliçesi": ["Çığlık · nefes çeker, ses halkası yayılır: taklayla içinden geç ya da kayanın ardına gir (kırmızı)",
	"Dalış · gölgesi seni izler; durunca savuştur, yere düşer (sarı)", "Yankılar · yalnız gerçeğinin gölgesi vardır"]}
const IMZA_YAZI := {"tekme": "Tekme · 0,45 sn hazırlanır, ×1,1 hasar ve itme, sonra geri sıçrar (sarı)",
	"vurkac": "Vur-kaç · her ısırıktan sonra geri çekilir",
	"hucum": "Geri çekilip hücum · 0,5 sn geri adım, 1 sn düz hücum ×1,3",
	"pence": "Ayağa kalkıp iki pençe · önce sarı ×1,0, 0,4 sn sonra kırmızı ×1,4",
	"dalis": "Dalış · yükselir, senin yerine kırmızı halka, ×1,5 alan hasarı",
	"gomul": "Çamura gömülme · 1,2 sn görünmez yaklaşır, sonra ×1,5 (kırmızı)",
	"yuvarlan": "Yuvarlanma · 0,7 sn yuvarlanır, ×1,2 ve kanama (sarı)",
	"kuyruk": "Kuyruk süpürmesi · çevresine ×1,2 (sarı)",
	"igne": "Zehirli iğne · önüne uzun çizgi ×1,4 ve zehir (kırmızı)"}

var V := {}              # biyom → {canlilar: {ad: D}}
var M := []              # mağaralar: {ad, b, boss, turler, canlilar}
var bakilan := {}        # bakılmış kart anahtarları ("c:Kurt", "r:Kurt", "b:Yankı Kraliçesi", "f:Sazan", "y:Yıldızsız dev")
var boss_gor := {}       # karşılaşılan mağara boss'ları
var ilk_goster := false  # ilk avda düğme parlasın
var konuk := {}          # biyom → [tür]: kendi biyomu dışında avlanan canlılar (yan görevde başka bölgenin canlısı)
var acildi_hic := false

var dugme: Button
var rozet: Label
var pen: Control
var sol: VBoxContainer
var izgara: VBoxContainer
var ayrinti: VBoxContainer
var secili := ""         # açık kartın anahtarı
var karolar := {}
var alt_yazi: Label
var sayfa := ""

func kur(o) -> void:
	oyun = o
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in BIO_DOSYA.size():
		var f := "res://data/canlilar_%s.json" % BIO_DOSYA[i]
		if FileAccess.file_exists(f): V[i] = JSON.parse_string(FileAccess.get_file_as_string(f)).canlilar
	for f in ["magara", "magara_c1", "magara_c2", "magara_c3", "magara_c4", "magara_c5"]:
		var p := "res://data/%s.json" % f
		if FileAccess.file_exists(p): M.append(JSON.parse_string(FileAccess.get_file_as_string(p)))
	_arayuz()

# ------------------------------------------------------------------ veri
func _kills(k: String) -> int:
	return int(oyun.gorev.kills.get(k, 0))

func _bios() -> Array:
	var out := []
	for b in oyun.gorev.biyomlar.keys():
		if int(b) >= 0 and int(b) < 6 and not out.has(int(b)): out.append(int(b))
	# henüz gitmediğin bölgenin canlısını avladıysan o bölgenin sayfası da açılır
	for b in V:
		if out.has(b): continue
		for k in V[b]:
			if _kills(k) > 0:
				out.append(b); break
	return out

## sayfadaki kartlar: [anahtar, tür, D, durum] durum: "kapali" | "acik" | "altin" | "gordu"
func _kartlar(s: String) -> Array:
	var out := []
	if s.begins_with("b"):
		var b := int(s.substr(1))
		for k in V.get(b, {}):
			out.append(_canli_kart(k, V[b][k]))
		for C in M:
			if int(C.b) != b: continue
			for k in C.turler:
				if C.canlilar.has(k): out.append(_canli_kart(k, C.canlilar[k], str(C.ad)))
			var bk: String = C.boss
			var D: Dictionary = C.canlilar.get(bk, {})
			var dur := "altin" if _kills(bk) > 0 else ("gordu" if boss_gor.has(bk) else "kapali")
			out.append(["b:" + bk, bk, D, dur, str(C.ad)])
		for k in konuk.get(b, []):
			var eb := _ev_biyom(k)
			if eb >= 0: out.append(["k:" + k, k, V[eb][k], "acik", "Başka bölgeden"])
	elif s == "su":
		for g in SU:
			var seen := {}
			for kk in oyun.balik.FISHT[g[1]]:
				for a in oyun.balik.FISHT[g[1]][kk]:
					if seen.has(a[0]): continue
					seen[a[0]] = true
					out.append(["f:" + a[0], a[0], {}, "acik" if _balik(a[0]) > 0 else "kapali", g[0]])
	elif s == "deniz":
		for z in oyun.poyraz.ZONES:
			for a in z.fish:
				out.append(["d:" + a[0], a[0], {lv = z.lv, rod = z.rod}, "acik" if int(oyun.poyraz.caught.get(a[0], 0)) > 0 else "kapali", str(z.n)])
	elif s == "ys":
		for k in oyun.ys.YD:
			out.append(["y:" + k, k, oyun.ys.D[k], "acik" if int(oyun.ys.oldurulen.get(k, 0)) > 0 else "kapali", ""])
	return out

func _canli_kart(k: String, D: Dictionary, bolum: String = "") -> Array:
	var dur := "kapali"
	if _kills(k) > 0: dur = "altin" if bool(oyun.reis.bd.get(k, false)) else "acik"
	return ["c:" + k, k, D, dur, bolum]

func _balik(n: String) -> int:
	return int(oyun.gorev.qc.get("fish:" + n, 0))

func _yeni(K: Array) -> bool:
	var a: String = K[0]
	if a.begins_with("k:"): return false
	if K[3] == "kapali": return false
	if K[3] == "altin" and a.begins_with("c:") and not bakilan.has("r:" + K[1]): return true
	return not bakilan.has(a)

func _bak(K: Array) -> void:
	bakilan[K[0]] = true
	if K[3] == "altin" and str(K[0]).begins_with("c:"): bakilan["r:" + K[1]] = true

func _sayfalar() -> Array:
	var out := []
	if oyun.ada != 1: return out
	for b in _bios(): out.append(["b%d" % b, BAD[b]])
	var su_var := false
	for g in SU:
		for kk in oyun.balik.FISHT[g[1]]:
			for a in oyun.balik.FISHT[g[1]][kk]:
				if _balik(a[0]) > 0: su_var = true
	if su_var or _bios().size() > 0: out.append(["su", "Tatlı su balıkları"])
	if not oyun.poyraz.caught.is_empty() or int(oyun.poyraz.ph) >= 2 or sayfa == "deniz": out.append(["deniz", "Deniz canlıları"])
	if oyun.ys.sayi > 0: out.append(["ys", "Yıldızsızlar"])
	return out

func yeni_sayisi() -> int:
	var n := 0
	for s in _sayfalar():
		for K in _kartlar(s[0]):
			if _yeni(K): n += 1
	return n

# ------------------------------------------------------------------ olaylar
## bir tür ilk kez avlanınca: ortada "Almanağa eklendi · U ile bak"; oyunda ilk av ise düğme mavi parlar
func avlandi(k: String, c = null) -> void:
	if oyun.ada != 1: return
	if c != null and not oyun.magara.icinde:
		var b: int = oyun.bio_at(c.position)
		var ev := _ev_biyom(k)
		if b >= 0 and ev >= 0 and b != ev and V.has(b) and not V[b].has(k):
			var L: Array = konuk.get(b, [])
			if not L.has(k):
				L.append(k); konuk[b] = L
	if _kills(k) != 1: return
	if not _karti_var(k): return
	_ilan(k, "Almanağa eklendi" if Kol.son else "Almanağa eklendi · U ile bak")
	if not acildi_hic: ilk_goster = true
	_rozet()

func balik_tutuldu(n: String) -> void:
	if oyun.ada != 1 or _balik(n) != 1: return
	_ilan(n, "Almanağa eklendi" if Kol.son else "Almanağa eklendi · U ile bak")
	_rozet()

func boss_gordu(k: String) -> void:
	if boss_gor.has(k): return
	boss_gor[k] = true
	_rozet()

func _ev_biyom(k: String) -> int:
	for b in V:
		if V[b].has(k): return int(b)
	return -1

func _karti_var(k: String) -> bool:
	for b in V:
		if V[b].has(k): return true
	for C in M:
		if C.canlilar.has(k): return true
	return false

## ortadaki yazı: öteki keşif kartlarıyla aynı yerde ve aynı sırada (duyuru.gd)
func _ilan(a: String, b: String) -> void:
	if oyun.duyuru != null: oyun.duyuru.duyur(a, b)

# ------------------------------------------------------------------ arayüz
func _stil(bg: Color, kenar: Color, k := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = kenar; s.set_border_width_all(k)
	s.content_margin_left = 8; s.content_margin_right = 8; s.content_margin_top = 6; s.content_margin_bottom = 6
	return s

func _arayuz() -> void:
	dugme = Button.new()
	dugme.text = "Almanak" if DisplayServer.is_touchscreen_available() else Kol.sade("Almanak (U)")
	dugme.focus_mode = Control.FOCUS_NONE
	dugme.add_theme_font_size_override("font_size", 13)
	dugme.add_theme_stylebox_override("normal", _stil(Color(0.18, 0.14, 0.26, 0.9), Color("#6a5a94")))
	dugme.add_theme_stylebox_override("hover", _stil(Color(0.25, 0.2, 0.36, 0.95), Color("#c9a0ff")))
	dugme.add_theme_stylebox_override("pressed", _stil(Color(0.25, 0.2, 0.36, 0.95), Color("#c9a0ff")))
	dugme.pressed.connect(ac)
	oyun.hud.add_child(dugme)
	rozet = Label.new()
	rozet.add_theme_font_size_override("font_size", 12)
	rozet.add_theme_stylebox_override("normal", _stil(Color("#d03a2a"), Color("#3a0a08"), 1))
	rozet.position = Vector2(-10, -12)
	rozet.visible = false
	dugme.add_child(rozet)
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
	var C := Pencere.cerceve(kutu, oyun, "almanak", "Almanak", kapat, Vector2(1080, 620))
	alt_yazi = C.sayac
	var gov := HBoxContainer.new()
	gov.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gov.add_theme_constant_override("separation", int(Pencere.k(14, 8)))
	C.v.add_child(gov)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = Pencere.k(230, 190)
	gov.add_child(a)
	sol = Pencere.kayan(a)
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gov.add_child(b)
	izgara = Pencere.kayan(b, 6)
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	p.add_theme_stylebox_override("panel", Pencere.kart(Color(Pencere.KOYU, 0.55), Color(Pencere.CIZGI, 0.55), Pencere.k(16, 10)))
	p.custom_minimum_size.x = Pencere.k(320, 250)
	gov.add_child(p)
	var d := VBoxContainer.new()
	p.add_child(d)
	ayrinti = Pencere.kayan(d, 6)

func acik() -> bool:
	return pen.visible

func ac(istek := "") -> void:
	if istek == "deniz":
		acildi_hic = true
		sayfa = "deniz"
		pen.visible = true
		get_tree().paused = true
		_ciz()
		return
	if oyun.ada != 1:
		oyun.env.mesaj("Almanak yalnızca Yıldızsız Ada'nın canlılarını anlatır")
		return
	acildi_hic = true
	ilk_goster = false
	pen.visible = true
	get_tree().paused = true
	var S := _sayfalar()
	if sayfa == "" or not S.any(func(a): return a[0] == sayfa):
		sayfa = S[0][0] if S.size() > 0 else ""
		for s in S:
			for K in _kartlar(s[0]):
				if _yeni(K):
					sayfa = s[0]; break
	_ciz()

func kapat() -> void:
	pen.visible = false
	get_tree().paused = false
	_rozet()

func _say(K: Array) -> Array:
	var n := [0, 0, 0]      # açılan, toplam, yeni
	for k in K:
		if _yeni(k): n[2] += 1
		if str(k[0]).begins_with("b:") or str(k[0]).begins_with("k:"): continue
		n[1] += 1
		if k[3] != "kapali": n[0] += 1
	return n

func _sayfa_ac(kod: String) -> void:
	sayfa = kod
	secili = ""
	izgara.get_meta("kayan").scroll_vertical = 0
	_ciz()

func _ciz() -> void:
	_sol_ciz()
	Pencere.temizle(izgara)
	Pencere.temizle(ayrinti)
	karolar = {}
	if sayfa == "":
		alt_yazi.text = ""
		izgara.add_child(Pencere.bos(null, "Almanak henüz boş.\nYeni bir bölgeye girince ve bir canlı avlayınca sayfaları dolar."))
		return
	var K := _kartlar(sayfa)
	var say := _say(K)
	alt_yazi.text = "%d / %d %s" % [say[0], say[1], "balık" if sayfa == "su" else ("deniz canlısı" if sayfa == "deniz" else "canlı")]
	if not K.any(func(k): return k[0] == secili):
		secili = ""
		for dur in [["acik", "altin", "gordu"], ["kapali"]]:
			for k in K:
				if secili == "" and k[3] in dur: secili = k[0]
	var bolum := "-"
	var g: GridContainer = null
	for k in K:
		var bb: String = str(k[4]) if k.size() > 4 else ""
		if g == null or (bb != bolum and bb != ""):
			# bölüm başlığı (mağara, su, deniz bölgesi)
			if bb != "": izgara.add_child(Pencere.bolum(bb))
			g = GridContainer.new()
			g.columns = 4
			g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for o in ["h_separation", "v_separation"]: g.add_theme_constant_override(o, 6)
			izgara.add_child(g)
		bolum = bb
		g.add_child(_kart(k))
	_ac_kart(secili)

func _sol_ciz() -> void:
	Pencere.temizle(sol)
	for s in _sayfalar():
		var n := _say(_kartlar(s[0]))
		var b: Button = Pencere.satir(null, s[1], "%d / %d%s" % [n[0], n[1], (" · %d yeni" % n[2]) if n[2] > 0 else ""], [], _sayfa_ac.bind(s[0]), s[0] == sayfa)
		b.get_child(0).get_child(0).visible = false
		sol.add_child(b)

func _ac_kart(anahtar: String) -> void:
	for x in karolar: Pencere.satir_sec(karolar[x], x == anahtar)
	secili = anahtar
	Pencere.temizle(ayrinti)
	for K in _kartlar(sayfa):
		if K[0] != anahtar: continue
		var kapali: bool = K[3] == "kapali"
		var tr := Pencere.ikon(_resim(K), Pencere.k(120, 80))
		if kapali: tr.modulate = Color(0, 0, 0, 0.9)
		ayrinti.add_child(tr)
		var ad := Pencere.etiket("???" if kapali else str(K[1]), Pencere.k(20, 16), Pencere.ALTIN if K[3] == "altin" else Pencere.YAZI, true)
		ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ayrinti.add_child(ad)
		ayrinti.add_child(Pencere.zengin(_yazi(K), Pencere.k(15, 13)))
		if _yeni(K):
			_bak(K)
			_rozet()
			_sol_ciz.call_deferred()
			if karolar.has(anahtar): karolar[anahtar].get_node("yeni").visible = false
		return

func _resim(K: Array) -> Texture2D:
	var a: String = K[0]
	var D: Dictionary = K[2]
	if a.begins_with("f:") or a.begins_with("d:"): return oyun.env.ikon_al(K[1])
	if a.begins_with("y:"):
		var at := AtlasTexture.new()
		at.atlas = D.tex; at.region = Rect2(0, 0, float(D.fw), float(D.fh))
		return at
	return CanliResim.resim(D)

## ızgaradaki karo: resim ve ad; basınca sağda kartı açılır
func _kart(K: Array) -> Control:
	var kapali: bool = K[3] == "kapali"
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, Pencere.k(104, 82))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var tr := Pencere.ikon(_resim(K), Pencere.k(60, 44))
	if kapali: tr.modulate = Color(0, 0, 0, 0.9)
	v.add_child(tr)
	var ad := Pencere.etiket("???" if kapali else str(K[1]), Pencere.k(14, 13), Pencere.ALTIN if K[3] == "altin" else (Pencere.SOLUK if kapali else Pencere.YAZI))
	ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(ad)
	var y := Pencere.etiket("Yeni", 12, Color.WHITE)
	y.name = "yeni"
	y.add_theme_stylebox_override("normal", Pencere.kart(Color("#c0392b"), Color(0, 0, 0, 0), 5))
	y.position = Vector2(4, 4)
	y.visible = _yeni(K)
	b.add_child(y)
	if not kapali: b.tooltip_text = str(K[1])
	b.pressed.connect(_ac_kart.bind(K[0]))
	Pencere.satir_sec(b, false)
	karolar[K[0]] = b
	return b

func _yazi(K: Array) -> String:
	var a: String = K[0]
	var k: String = K[1]
	var D: Dictionary = K[2]
	var dur: String = K[3]
	if a.begins_with("f:"):
		if dur == "kapali": return "[color=#7d7494]Henüz tutmadın.[/color]"
		return "Fiyat %d · Zorluk ×%.2f\n%s\nTuttuğun: [b]%d[/b]" % [int(oyun.pazar.fiyat(k)), float(oyun.balik.FISH_HARD.get(k, 1.0)), _tarifler(k), _balik(k)]
	if a.begins_with("d:"):
		if dur == "kapali": return "[color=#7d7494]Henüz tutmadın.[/color]\nGerekir: Sv %d · %s" % [int(D.lv), str(D.rod)]
		return "Fiyat %d · Zorluk ×%.2f\n%s\nTuttuğun: [b]%d[/b]" % [int(oyun.pazar.fiyat(k)), float(oyun.poyraz.HARD.get(k, 1.0)), _tarifler(k), int(oyun.poyraz.caught.get(k, 0))]
	if a.begins_with("b:"):
		if dur == "kapali": return "[color=#7d7494]Henüz karşılaşmadın.[/color]"
		var s := _degerler(k, D)
		return ("[color=#ffe08a]★ Yenildi[/color]\n" if dur == "altin" else "[color=#ff9a8a]Karşılaştın, henüz yenemedin[/color]\n") + s
	if dur == "kapali":
		if a.begins_with("y:"): return "[color=#7d7494]Mor ışık saldırısında yen.[/color]"
		return "[color=#dcc3a5]Henüz avlamadın. Avlayınca kartı açılır.[/color]"
	var s2 := _degerler(k, D)
	if a.begins_with("k:"): return s2 + "\nAvladığın: [b]%d[/b]\n[color=#b9aed6]Başka bölgenin canlısı · yan görevde karşına çıktı[/color]" % _kills(k)
	if a.begins_with("y:"):
		return s2 + "\nDüşürdükleri: Vio\nYendiğin: [b]%d[/b]\n[color=#b9aed6]Can ve hasar son saldırıdaki değerleri[/color]" % int(oyun.ys.oldurulen.get(k, 0))
	s2 += "\nAvladığın: [b]%d[/b]" % _kills(k)
	if oyun.reis.uygun(k):
		var g: int = oyun.reis.gerek(k)
		if bool(oyun.reis.bd.get(k, false)): s2 += "\n[color=#ffe08a]Reis yenildi[/color]"
		else: s2 += "\nReis: %d / %d\n[color=#b9aed6]Reisin ek hamleleri: sersemleten kükreme, üçlü saldırı[/color]" % [mini(int(oyun.reis.bc.get(k, 0)), g), g]
	return s2

func _degerler(k: String, D: Dictionary) -> String:
	var tm: String = str(D.get("temper", "nötr"))
	var s := "[color=%s]%s[/color]\nCan %d · Hasar %d · Hız %d" % [HUY_R.get(tm, "#ffffff"), tm, int(D.get("hp", 0)), int(D.get("dmg", 0)), int(D.get("spd", 0))]
	var sal := []
	if int(D.get("dmg", 0)) > 0: sal.append("ısırık/vuruş %d" % int(D.dmg))
	var R = D.get("ranged", null)
	if R != null: sal.append("uzaktan %d mermi, %.1f sn'de bir" % [int(R.get("n", 1)), float(R.get("cd", 2.0))])
	if sal.size() > 0: s += "\nSaldırılar: " + ", ".join(sal)
	var fx = D.get("fx", null)
	if fx != null: s += "\nEtki: %s · saniyede ~%.1f can, %.0f sn" % [str(fx[0]), float(fx[1]), float(fx[2])]
	for t in CANLI.IMZA:
		if CANLI.IMZA[t].has(k): s += "\nÖzel hamle: " + IMZA_YAZI[t]
	for x in SEF_YAZI.get(k, []): s += "\nÖzel hamle: " + x
	if D.get("pack", null) != null: s += "\nSürüyle gezer"
	var dr := []
	for x in D.get("drops", []): dr.append(str(x.n))
	if dr.size() > 0: s += "\nDüşürdükleri: " + ", ".join(dr)
	return s

func _tarifler(n: String) -> String:
	var L := []
	for r in oyun.el_yapimi.R:
		for m in oyun.el_yapimi.R[r].i:
			if str(m[0]) == n and not L.has(r): L.append(r)
	if L.is_empty(): return ""
	return "Tariflerde: " + ", ".join(L.slice(0, 5)) + ("…" if L.size() > 5 else "")

# ------------------------------------------------------------------ düğme, rozet, nabız
func _rozet() -> void:
	var n := yeni_sayisi()
	rozet.text = " %d " % n
	rozet.visible = n > 0

func _process(_dt: float) -> void:
	if oyun == null: return
	# düğmenin yeri: küçük haritanın hemen üstünde, sağa yaslı
	if oyun.kh_resim != null:
		var kh: Control = oyun.kh_resim.get_parent()
		var kr := kh.get_global_rect()
		dugme.position = Vector2(kr.end.x - dugme.size.x, kr.position.y - dugme.size.y - 6)
	dugme.visible = oyun.ada == 1 and not oyun.basta and oyun.arena == null
	var tm := Time.get_ticks_msec() / 1000.0
	var nab := 0.5 + 0.5 * sin(tm * TAU / 1.8)
	if ilk_goster: dugme.modulate = Color(0.6, 0.85, 1.0).lerp(Color.WHITE, nab)
	elif rozet.visible: dugme.modulate = Color(1, 1, 1).lerp(Color(1.15, 1.05, 1.3), nab)
	else: dugme.modulate = Color.WHITE
	rozet.scale = Vector2.ONE * (1.0 + 0.08 * nab)
	if Input.is_action_just_pressed("almanak") and not oyun.tus_kapali() and not oyun.konusma.visible:
		if acik(): kapat()
		elif not get_tree().paused: ac()
	elif acik() and Input.is_action_just_pressed("ui_cancel"): kapat()

# ------------------------------------------------------------------ kayıt
func kayit() -> Dictionary:
	return {bak = bakilan.keys(), bg = boss_gor.keys(), a = acildi_hic, k = konuk}

func yukle(d: Dictionary) -> void:
	bakilan = {}; boss_gor = {}
	for x in d.get("bg", []): boss_gor[x] = true
	konuk = {}
	var kd = d.get("k", {})
	if kd is Dictionary:
		for b in kd: konuk[int(b)] = kd[b]
	acildi_hic = bool(d.get("a", false))
	ilk_goster = false
	if not d.has("bak"):
		# eski kayıt: o ana kadarki her şey bakılmış sayılır
		acildi_hic = true
		for s in _sayfalar():
			for K in _kartlar(s[0]):
				if K[3] != "kapali": _bak(K)
	else:
		for x in d.bak: bakilan[x] = true
	_rozet()
