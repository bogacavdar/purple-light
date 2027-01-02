## Karakter penceresi (C): yedi kuşanma yuvası ve seviye puanları (web mode 'char': dollHTML, wear, unwear, ROWS, spplus).
extends CanvasLayer

var oyun
var pencere: PanelContainer
var sol: VBoxContainer
var sag: VBoxContainer
var C := {}
var sekme_y: HBoxContainer
var sag_ust: VBoxContainer
var secim := ""      # açık yuva (web eqPick)
var sekme := "k"     # "k" karakter · "st" istatistikler
const ROWS := [
	["gather", "Toplama hızı", "Dal, taş, bitki, odun ve maden toplarken daha hızlı olursun."],
	["move", "Hareket hızı", "Daha hızlı yürür ve koşarsın."],
	["trade", "Satış değeri", "Topladığın ve avladığın her şey daha çok Vio eder."],
	["luck", "Şans (tüm ihtimallere)", "Ganimet, nadir düşüş ve bütün ihtimaller artar."],
	["hp", "En yüksek can", "Bayılmadan önce dayanabileceğin hasar."],
	["hpRe", "Can yenilenmesi", "Canın kendiliğinden daha hızlı dolar."],
	["st", "En yüksek enerji", "Koşu, atılma, savuşturma ve vuruş için daha çok enerjin olur."],
	["stRe", "Enerji yenilenmesi", "Enerjin daha hızlı dolar."],
	["dmg", "Güç", "Silahla, okla ve asayla vurduğun hasar artar."],
	["zirh", "Zırh", "Aldığın hasar azalır; giysisiz de bir zırhın vardır."],
	["mana", "En yüksek mana", "Asaların büyüleri için daha çok manan olur."]]
const GRUP := [["Ekonomi", ["gather", "trade", "luck"]], ["Savaş", ["dmg", "move", "st", "stRe", "mana"]], ["Dayanıklılık", ["hp", "hpRe", "zirh"]]]

func kur(o) -> void:
	oyun = o
	layer = 6
	var arka := ColorRect.new()
	arka.color = Color(0, 0, 0, 0.45)
	add_child(arka)
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arka.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE: kapat())
	pencere = PanelContainer.new()
	add_child(pencere)
	C = Pencere.cerceve(pencere, oyun, "karakter", "Karakter", kapat, Vector2(980, 610))
	sekme_y = Pencere.sekme_yeri(C.v)
	var S := Pencere.iki_sutun(C.v, 1.0, 1.3)
	sol = Pencere.kayan(S[0])
	sag_ust = VBoxContainer.new()
	S[1].add_child(sag_ust)
	sag = Pencere.kayan(S[1], 2)
	visible = false

func ac() -> void:
	secim = ""
	visible = true
	ciz()

func kapat() -> void:
	visible = false

static func _x(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")

func _deger(k: String, r: int) -> String:
	var S = oyun
	match k:
		"gather", "move", "trade": return _x(S.stat(k, r))
		"luck": return "+%" + ("%.1f" % (S.stat(k, r) * 100.0)).replace(".", ",")
		"hp": return str(int(S.oyuncu.can_max(r)))
		"hpRe": return _x(S.oyuncu._hp_yenile(r)) + "/sn"
		"st": return str(int(S.oyuncu.enerji_max(r)))
		"stRe": return _x(S.oyuncu.enerji_dolma(r)) + "/sn"
		"dmg": return _x(S.stat(k, r)) + "×"
		"zirh": return str(S.zirh_deger(r))
		"mana": return str(int(round(S.stat(k, r))))
	return ""

func ciz() -> void:
	Pencere.temizle(sol)
	Pencere.temizle(sag)
	Pencere.temizle(sag_ust)
	var S = oyun
	var need: int = int(S.env.G.xpNeed[mini(S.env.sv - 1, S.env.G.xpNeed.size() - 1)])
	C.baslik.text = S.ad_kahraman if S.ad_kahraman != "" else "Karakter"
	C.sayac.text = "Seviye %d · %s" % [S.env.sv, "en yüksek seviye" if need <= 0 else "%d / %d XP" % [S.env.xp, need]]
	Pencere.sekmeler(sekme_y, [["k", "Özellikler"], ["st", "İstatistikler"]], sekme, func(k): sekme = k; secim = ""; ciz())
	if sekme == "st":
		_istatistik()
		return
	# --- yuvalar
	sol.add_child(Pencere.bolum("Giydiklerin"))
	for y in S.kusanma.yuvalar:
		var k: String = y[0]
		var n = S.kusam.get(k, null)
		sol.add_child(Pencere.satir(S.env.ikon_al(n) if n != null else null, n if n != null else "Boş", y[1] + ((" · " + S.esya_yazi(n)) if n != null else ""), [Pencere.sayi("▴" if secim == k else "▾")], _yuva.bind(k), secim == k))
		if secim == k: _secim_listesi(k)
	var cut := int(round((1.0 - S.zirh_carpan()) * 100.0))
	sol.add_child(Pencere.not_("Zırh %d · Savunma %d · aldığın hasar %%%d azalır" % [S.zirh_deger(), S.savunma(), cut]))
	# --- seviye güçleri (guc.gd; seçim Börü'de)
	if not S.sakin() and S.env.sv >= 20:
		sol.add_child(Pencere.bolum("Seviye güçlerin"))
		for L in S.guc.LISTE:
			if S.env.sv < int(L.sv): continue
			var su: String = str(S.guc.sec.get(str(L.sv), ""))
			sol.add_child(Pencere.not_("%s: %s" % [L[su][1], L[su][2]] if su != "" else "%d. seviye gücünü seçmedin: Börü'yle konuş" % int(L.sv)))
	# --- özellikler
	var bos: int = S.puan_bos()
	var cap: int = S.puan_tavan()
	sag_ust.add_child(Pencere.etiket("%d puanın var: bir özelliğin + düğmesine bas" % bos if bos > 0 else "Verilecek puanın yok; seviye atladıkça kazanırsın", Pencere.k(17, 14), Pencere.ALTIN if bos > 0 else Pencere.SOLUK))
	var R := {}
	for w in ROWS: R[w[0]] = w
	for g in GRUP:
		sag.add_child(Pencere.bolum(g[0]))
		for k in g[1]:
			var w: Array = R[k]
			var r: int = int(S.puan.get(k, 0))
			var tam: bool = r >= int(S.kusanma.rmax)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			h.custom_minimum_size.y = Pencere.k(38, 34)
			h.tooltip_text = w[2]
			h.mouse_filter = Control.MOUSE_FILTER_PASS
			var ad := Pencere.etiket(w[1], Pencere.k(16, 13))
			ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ad.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			h.add_child(ad)
			h.add_child(Pencere.sayi(_deger(k, r), Pencere.YAZI, Pencere.k(74, 58)))
			h.add_child(Pencere.sayi("tam" if tam else "→ " + _deger(k, r + 1), Ayarlar.tamam(), Pencere.k(86, 66)))
			var pb := Pencere.cubuk(r, float(S.kusanma.rmax))
			pb.custom_minimum_size.x = Pencere.k(70, 44)
			h.add_child(pb)
			var b := Pencere.dugme("+", _ver.bind(k), "ana" if bos > 0 and not tam and r < cap else "", Pencere.k(44, 42))
			b.custom_minimum_size.y = Pencere.k(36, 32)
			b.disabled = bos <= 0 or tam or r >= cap
			b.tooltip_text = ("%d. seviyede açılır" % (3 * r)) if not tam and r >= cap else w[2]
			h.add_child(b)
			sag.add_child(h)
	if cap < int(S.kusanma.rmax): sag.add_child(Pencere.not_("Bu seviyede bir özellik en çok %d puan alır; sınır her 3 seviyede 1 artar." % cap))

func _kart(v: String, l: String) -> Control:
	var p := PanelContainer.new()
	p.set_meta("tema_yok", true)
	p.add_theme_stylebox_override("panel", Pencere.kart(Color(Pencere.SATIR, 0.55)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 0)
	p.add_child(v2)
	v2.add_child(Pencere.etiket(v, Pencere.k(20, 16)))
	v2.add_child(Pencere.etiket(l, Pencere.k(14, 13), Pencere.SOLUK))
	return p

func _istatistik() -> void:
	var S = oyun
	var I = S.ist
	var ks := []
	var tot := 0
	for k in S.gorev.kills:
		if str(k).ends_with(" Reisi") or int(S.gorev.kills[k]) <= 0: continue
		ks.append(k); tot += int(S.gorev.kills[k])
	var reis := 0
	for k in S.reis.bd:
		if bool(S.reis.bd[k]): reis += 1
	var g := GridContainer.new(); g.columns = 2
	g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6)
	for a in [[str(S.zaman.gun), "gün hayatta kaldın"], [I.sure_yaz(I.aktif), "aktif oyun süresi"], [I.sure_yaz(I.menu), "menüde geçen süre"], [I.yol_yaz(I.yol), "yürüdüğün yol"],
			[str(tot), "avlanan canlı"], [str(reis), "yenilen reis"], [str(S.basarim._fish()), "tutulan balık"], [str(I.yapilan), "yapılan eşya"],
			["%d / %d" % [S.el_yapimi.bilinen.size(), S.el_yapimi.R.size()], "öğrenilen tarif"], [str(I.kazanilan), "kazanılan Vio"], [str(I.harcanan), "harcanan Vio"],
			[str(S.basarim.bayilma), "bayılma"], [str(I.toplanan), "toplanan malzeme"]]:
		g.add_child(_kart(a[0], a[1]))
	sol.add_child(g)
	sag_ust.add_child(Pencere.bolum("Avlanan canlılar"))
	if ks.is_empty():
		sag.add_child(Pencere.bos(null, "Henüz hiçbir canlı avlamadın.\nBir türden yeterince avlarsan sürünün reisi ortaya çıkar."))
		return
	ks.sort_custom(func(a, b): return int(S.gorev.kills[a]) > int(S.gorev.kills[b]))
	for k in ks:
		var D := [Pencere.sayi("%d" % int(S.gorev.kills[k]), Pencere.YAZI)]
		var alt := "Reis yenildi" if bool(S.reis.bd.get(k, false)) else ""
		if S.canlilar.has(k) and S.reis.uygun(k):
			var need: int = S.reis.gerek(k)
			var c := mini(need, int(S.reis.bc.get(k, 0)))
			if alt == "": alt = "Reisine %d kaldı" % (need - c)
			var pb := Pencere.cubuk(c, need); pb.custom_minimum_size.x = Pencere.k(110, 70)
			pb.tooltip_text = "%s: %d / %d" % [S.reis.ad(k), c, need]
			D.push_front(pb)
		sag.add_child(Pencere.satir(S.almanak.resim(k) if S.almanak.has_method("resim") else null, k, alt, D))

func _secim_listesi(k: String) -> void:
	var S = oyun
	var var_ := false
	for n in S.env.inv:
		if S.env.adet(n) > 0 and S.yuva_of(n) == k:
			var_ = true
			sol.add_child(Pencere.satir(S.env.ikon_al(n), n, S.esya_yazi(n), [Pencere.dugme("Giy", _giy.bind(n), "ana", Pencere.k(76, 60))]))
	if not var_: sol.add_child(Pencere.not_("Çantanda bu yuvaya uyan bir şey yok. Giysiler kazanda, silahlar örste yapılır."))
	if S.kusam.get(k, null) != null: sol.add_child(Pencere.dugme("Çıkar", _cikar.bind(k)))

func _yuva(k: String) -> void:
	secim = "" if secim == k else k
	ciz()

func _giy(n: String) -> void:
	oyun.giy(n)
	secim = ""
	ciz()

func _cikar(k: String) -> void:
	oyun.cikar(k)
	secim = ""
	ciz()

func _ver(k: String) -> void:
	oyun.puan_ver(k)
	ciz()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_C):
		kapat()
		get_viewport().set_input_as_handled()
		return
	if not visible and e.is_action_pressed("karakter") and not oyun.pencere_acik():
		ac()
		get_viewport().set_input_as_handled()
