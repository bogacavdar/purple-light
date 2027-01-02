## Seviye güçleri (belge Sistemler › Seviye güçleri, 2 Ocak 2027, Boğaç: "Hepsini kodla"): 20, 30, 40 ve 50. seviyede ikiden biri seçilir.
## Seçim Börü'de yapılır; ilk seçim ücretsiz, değiştirmek 100 × o gücün seviyesi kadar Vio. Hikâye modunda dövüş olmadığı için teklif edilmez.
extends Node

const LISTE := [
	{sv = 20, a = ["karsi", "Karşı Hamle", "Savuşturduktan sonra 1,6 saniye içindeki ilk darben %45 daha sert iner ve 8 enerji verir. 3 saniyede bir."],
		b = ["mesafe", "Avcı Mesafesi", "Uzaktaki hedefe (9 adımdan öte) attığın %30 daha sert vurur. Aynı hedefe her üçüncü isabet 10 enerji verir."]},
	{sv = 30, a = ["demir", "Demir İrade", "Canın %35'in altına inince 6 saniye %40 daha az hasar alır, 25 enerji kazanırsın. 60 saniyede bir."],
		b = ["sofra", "Doğanın Sofrası", "Pişmiş yemek %40 daha çok doyurur. Karnın tokken (70 üstü) enerjin %30 hızlı dolar; gaz, soğuk ve sıcak seni %35 geç etkiler."]},
	{sv = 40, a = ["kasirga", "Kasırga", "Yakın dövüşte ritmin üçüncü vuruşu çevrendeki herkese bir dalga daha savurur (%120 hasar). 4 saniyede bir."],
		b = ["delici", "Delici Atış", "Her dördüncü atışın ilk hedefe %40 sert vurur, arkasındaki iki canlıya daha geçer."]},
	{sv = 50, a = ["savas", "Savaşın Ritmi", "6 saniye içinde hem savuşturur hem sıyrılırsan 8 saniye %40 hızlı vurursun. 25 saniyede bir."],
		b = ["siginak", "Son Sığınak", "Seni düşürecek darbede 1 canla ayakta kalırsın; canının %35'i 8 saniyede geri gelir. 5 dakikada bir."]},
]
const UZAK := 140.0
const KARSI_T := 1.6

var oyun
var sec := {}          # "20" → "a" ya da "b"
var haber := {}        # hangi seviyenin gücü duyuruldu
var cd := {}           # güç → kalan bekleme
var karsi_t := 0.0
var demir_t := 0.0
var savas_t := 0.0
var siginak_t := 0.0
var siginak_hiz := 0.0
var son_savus := -99.0
var son_siyril := -99.0
var atis_n := 0
var atis_kare := -1
var t := 0.0
var _bak := 0.0

func kur(o) -> void:
	oyun = o

func var_mi(g: String) -> bool:
	for L in LISTE:
		var s: String = str(sec.get(str(L.sv), ""))
		if s != "" and L[s][0] == g: return true
	return false

func _hazir(g: String) -> bool:
	return var_mi(g) and float(cd.get(g, 0.0)) <= 0.0

func acik_sayi() -> int:      # seviyesi gelmiş, seçilmemiş güç
	var n := 0
	for L in LISTE:
		if oyun.env.sv >= int(L.sv) and not sec.has(str(L.sv)): n += 1
	return n

func _process(dt: float) -> void:
	if oyun == null or oyun.oyuncu == null: return
	t += dt
	for g in cd.keys():
		cd[g] = float(cd[g]) - dt
		if cd[g] <= 0.0: cd.erase(g)
	karsi_t = maxf(0.0, karsi_t - dt); demir_t = maxf(0.0, demir_t - dt); savas_t = maxf(0.0, savas_t - dt)
	var P = oyun.oyuncu
	if siginak_t > 0.0:
		siginak_t -= dt
		if not P.bayildi:
			P.hp = minf(P.hp_max, P.hp + siginak_hiz * dt)
			oyun.can_guncelle(P.hp, P.hp_max)
	_bak -= dt
	if _bak <= 0.0:
		_bak = 2.0
		if not oyun.sakin() and not oyun.pencere_acik() and not oyun.sahne.acik and not oyun.konusma.visible:
			for L in LISTE:
				if oyun.env.sv >= int(L.sv) and not sec.has(str(L.sv)) and not haber.has(str(L.sv)):
					haber[str(L.sv)] = true
					oyun.env.mesaj("%d. seviye: yeni bir güç seçebilirsin. Çayır'daki Börü'yle konuş." % int(L.sv))
					break

func yazilar() -> Array:
	var y := []
	if karsi_t > 0.0: y.append("[color=#9ad8ff]Karşı Hamle hazır[/color]")
	if demir_t > 0.0: y.append("[color=#d8d8e8]Demir İrade %d sn[/color]" % ceili(demir_t))
	if savas_t > 0.0: y.append("[color=#ffd040]Savaşın Ritmi %d sn[/color]" % ceili(savas_t))
	if siginak_t > 0.0: y.append("[color=#8fd46b]Son Sığınak[/color]")
	return y

func _yaz(s: String, c: String) -> void:
	oyun.yazi(oyun.oyuncu.position + Vector2(0, -42), s, Color(c), 10)

# ------------------------------------------------------------------ kancalar
func savusturdu() -> void:
	son_savus = t
	if _hazir("karsi"):
		cd["karsi"] = 3.0
		karsi_t = KARSI_T
	_savas_bak()

func siyrildi() -> void:
	son_siyril = t
	_savas_bak()

func _savas_bak() -> void:
	if t - son_savus > 6.0 or t - son_siyril > 6.0 or not _hazir("savas"): return
	cd["savas"] = 25.0
	savas_t = 8.0
	_yaz("Savaşın Ritmi!", "#ffd040")

## vuruş bekleme süresinin çarpanı
func hiz() -> float:
	return 0.72 if savas_t > 0.0 else 1.0

## elle vurulan darbe (düz vuruş, özel vuruş, mermi): Karşı Hamle ilk değene işler
func darbe(dm: int) -> int:
	if karsi_t <= 0.0: return dm
	karsi_t = 0.0
	oyun.oyuncu.st = minf(oyun.oyuncu.st_max, oyun.oyuncu.st + 8.0)
	_yaz("Karşı Hamle!", "#9ad8ff")
	return int(round(dm * 1.45))

## atılan ok, büyü, mermi hedefe değdi
func isabet(s: Dictionary, dm: int, a) -> int:
	dm = darbe(dm)
	if var_mi("mesafe") and s.hs.is_empty():
		if a.position.distance_to(oyun.oyuncu.position) > UZAK: dm = int(round(dm * 1.3))
		var n := int(a.get_meta("mesafe_n", 0)) + 1
		if n >= 3:
			n = 0
			oyun.oyuncu.st = minf(oyun.oyuncu.st_max, oyun.oyuncu.st + 10.0)
			oyun.yazi(oyun.oyuncu.position + Vector2(0, -32), "+10 enerji", Color("#b8e070"), 8)
		a.set_meta("mesafe_n", n)
	if s.has("del"): dm = int(round(dm * (1.4 if int(s.del) == 2 else 0.8)))
	return dm

## her dördüncü atış deler; pompalının saçmaları tek atış sayılır
func atis(s: Dictionary) -> void:
	if not var_mi("delici") or s.S.has("sl"): return
	var k := Engine.get_process_frames()
	if k != atis_kare:
		atis_kare = k
		atis_n = (atis_n + 1) % 4
		if atis_n == 0: _yaz("Delici Atış!", "#e8d8ff")
	if atis_n == 0: s.del = 2

## ritmin üçüncü vuruşu
func ritim3() -> void:
	if not _hazir("kasirga") or oyun.ozel.grup() in ["bow", "staff", "gun", ""]: return
	cd["kasirga"] = 4.0
	var P = oyun.oyuncu
	var C: Vector2 = P.position + Vector2(0, -6)
	var dm := maxi(1, int(round(oyun.ozel._taban() * 1.2)))
	_yaz("Kasırga!", "#ffe7a0")
	oyun.vurus.yay(C, 0.0, TAU, 70.0, 12.0, 0.3, Color("#ffe7a0"))
	for i in 24:
		var a := i / 24.0 * TAU
		oyun.parca(C + Vector2(cos(a), sin(a) * 0.7) * 66.0, Vector2(-sin(a), cos(a)) * 50.0, 0.35, Color("#fff2b0") if i % 2 else Color("#c8b898"))
	for a in oyun.canlilari_ver():
		if a.olu >= 0.0 or a.has_meta("evcil") or P.duvarda(a): continue
		var q: Vector2 = a.position + Vector2(0, -6) - C
		if q.length() <= 70.0 + float(a.D.r): a.vuruldu(dm, q.normalized() if q.length() > 0.5 else P.bakis)

## alınan hasarın çarpanı
func korur() -> float:
	return 0.6 if demir_t > 0.0 else 1.0

## can düştükten sonra (darbe, zehir, yanık): Son Sığınak ve Demir İrade
func can_dustu() -> void:
	var P = oyun.oyuncu
	if P.hp <= 0.0 and _hazir("siginak"):
		cd["siginak"] = 300.0
		P.hp = 1.0
		P.dokunulmaz = maxf(P.dokunulmaz, 1.5)
		P.etkiler.clear()
		siginak_t = 8.0
		siginak_hiz = P.hp_max * 0.35 / 8.0
		_yaz("Son Sığınak!", "#8fd46b")
		oyun.can_guncelle(P.hp, P.hp_max)
	if P.hp > 0.0 and P.hp < P.hp_max * 0.35 and _hazir("demir"):
		cd["demir"] = 60.0
		demir_t = 6.0
		P.st = minf(P.st_max, P.st + 25.0)
		_yaz("Demir İrade!", "#d8d8e8")

func bayildi() -> void:
	karsi_t = 0.0; demir_t = 0.0; savas_t = 0.0; siginak_t = 0.0

func tokluk_kat(n: String) -> float:
	return 1.4 if var_mi("sofra") and (oyun.el_yapimi.R.has(n) or n.begins_with("Közlenmiş")) else 1.0

func enerji_kat() -> float:
	return 1.3 if var_mi("sofra") and oyun.env.tokluk > 70.0 else 1.0

func tehlike_kat() -> float:
	return 0.65 if var_mi("sofra") and oyun.env.tokluk > 70.0 else 1.0

# ------------------------------------------------------------------ Börü'de seçim
func secenek(K: Dictionary, por):
	if oyun.sakin() or oyun.env.sv < 20: return null
	return {t = "Seviye gücü seç (%d)" % acik_sayi() if acik_sayi() > 0 else "Seviye güçlerim", pri = acik_sayi() > 0, f = menu.bind(K, por)}

func menu(K: Dictionary, por) -> void:
	var ch := []
	for L in LISTE:
		var k := str(L.sv)
		if oyun.env.sv < int(L.sv): ch.append({t = "%s. seviye: henüz değil" % k, f = menu.bind(K, por)})
		elif sec.has(k): ch.append({t = "%s · %s" % [k, L[sec[k]][1]], f = sor.bind(K, por, L)})
		else: ch.append({t = "%s · seç" % k, pri = true, f = sor.bind(K, por, L)})
	ch.append({t = "Hoşça kal", kapat = true})
	oyun.konusma.ac(K.ad, por, "Bu adada uzun yaşayanın bir huyu olur evlat. Kimi darbenin içine girer, kimi uzaktan bekler. Her [b]on seviyede[/b] birini seç; ilk seçimin benden.", ch)

func sor(K: Dictionary, por, L: Dictionary) -> void:
	var k := str(L.sv)
	var u := 100 * int(L.sv)
	var su: String = str(sec.get(k, ""))
	var ch := []
	for s in ["a", "b"]:
		if su == s: continue
		ch.append({t = "%s%s" % [L[s][1], " · %d Vio" % u if su != "" else ""], pri = su == "", f = al.bind(K, por, L, s)})
	ch.append({t = "Geri", f = menu.bind(K, por)})
	var eksik := "" if int(L.sv) != 40 or oyun.kuzen.tanis.has("ders_c3") else "\n\nKasırga için ritmin üçüncü vuruşunu bilmen gerek; onu da ben öğretirim."
	oyun.konusma.ac(K.ad, por, "[b]%s[/b]%s: %s\n\n[b]%s[/b]%s: %s%s" % [L.a[1], " (sende)" if su == "a" else "", L.a[2], L.b[1], " (sende)" if su == "b" else "", L.b[2], eksik], ch)

func al(K: Dictionary, por, L: Dictionary, s: String) -> void:
	var k := str(L.sv)
	var u := 100 * int(L.sv)
	if sec.has(k):
		if oyun.env.vio < u:
			oyun.konusma.ac(K.ad, por, "Huy değiştirmek kolay iş değil: [b]%d Vio[/b]. Sende %d var." % [u, oyun.env.vio], [{t = "Geri", f = sor.bind(K, por, L)}])
			return
		oyun.env.vio_ekle(-u)
	sec[k] = s
	haber[k] = true
	cd.erase(L[s][0])
	oyun.konusma.ac(K.ad, por, "[b]%s[/b]. Yakışır sana. Git, bir canavarda dene." % L[s][1], [{t = "Öbür güçler", f = menu.bind(K, por)}, {t = "Sağ ol", pri = true, kapat = true}])

func kayit() -> Dictionary:
	return {sec = sec, haber = haber.keys(), cd = cd}

func yukle(d) -> void:
	sec = {}; haber = {}; cd = {}
	bayildi()
	if typeof(d) != TYPE_DICTIONARY: return
	for k in d.get("sec", {}):
		if str(d.sec[k]) in ["a", "b"]: sec[str(k)] = str(d.sec[k])
	for k in d.get("haber", []): haber[str(k)] = true
	for k in d.get("cd", {}): cd[str(k)] = float(d.cd[k])
