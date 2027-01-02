## Ana görevler (web görev sistemi v2; belge: ACT 1 › Ana görevler): tek aktif görev, en çok 2 "!", görev kartı,
## haritada sarı bölge, kişiye ok, teslim ve ödül; görevsiz kalınınca Kemal'in (tarifse Zümrüt'ün) ayak işi.
## Godot'da henüz olmayan sistemleri isteyen görevler (köprü, balık, bileme, kamp ateşi, zırh giyme…) şimdilik verilmez.
extends Node

const BAD := ["Çayır", "Orman", "Bataklık", "Kayalık Dağ", "Kül Diyarı", "Mor Kristal Vadisi"]
const DAT := ["Çayır'a", "Orman'a", "Bataklık'a", "Kayalık Dağ'a", "Kül Diyarı'na", "Mor Kristal Vadisi'ne"]
const ACT2_G := ["gok", "pervin", "tamer", "selin", "alara", "tuna"]   # ikinci adanın görev verenleri
const DESTEK := ["campup", "b", "h", "any", "k", "learn", "kn", "lv", "reach", "sleep", "place", "house", "bed", "sq", "tame", "bridge", "wear", "clues", "rock", "fidan", "ship", "gun", "is", "r"]
const KISI_G := {"ekin": "npc"}   # kişi türü → görev veren adı (web gidOf)
const QHI := ["Selam %s! Bir işin mi var?", "%s, yüzünden belli, bir derdin var.", "Merhaba %s! Yardım lazım mı?"]

var oyun
var env
var ey
var V: Dictionary          # gorevler.json
var Q: Array = []
var QI := {}
var BYG := {}
var PRI: Array = []

var aktif = null           # süren görev (Dictionary) ya da null
var b := {}                # görev alınınca sayaçların başlangıcı (av)
var bitenler: Array = []
var vis: Array = []        # "!" bekleyen en çok 2 görev: [{q, g}]
var kills := {}
var qc := {}                # web QC: 'fish:Sazan', 'trap:Tavşan eti' sayaçları
const QC_DESTEK := ["fish:", "trap:", "sharp", "sold", "cook"]   # web qc: balık, tuzak, bileme, satış (Vio), ateşte pişirme
var biyomlar := {0: true}
var dovulen := {}          # örste dövülmüş eşyalar (web forged)
var t := 0.0
var bolge_anahtar := ""
var bolge_is := {}         # boyanmakta olan sarı bölge: {sec, img, y}
var gorulen_dersler: Array = []
var ders = null            # {k, i}
var ders_kart: PanelContainer
var ders_baslik: Label
var ders_yazi: RichTextLabel
var ders_ileri: Button

# arayüz
var kart: PanelContainer
var kart_baslik: Label
var kart_ad: Label
var kart_satir: RichTextLabel
var kart_x: Button
var ok: Node2D
var kh_bolge: TextureRect
var kh_isaret: Control

func kur(o) -> void:
	oyun = o
	env = o.env
	ey = o.el_yapimi
	V = o._json("res://data/gorevler.json")
	Q = V.gorevler
	Q.append_array(o._json("res://data/gorevler_orman.json").gorevler)
	Q.append_array(o._json("res://data/gorevler_bataklik.json").gorevler)
	for bf in ["kayalik", "kul", "kristal"]:
		Q.append_array(o._json("res://data/gorevler_%s.json" % bf).gorevler)
	Q.append_array(o._json("res://data/evcil.json").gorevler)
	Q.append_array(o._json("res://data/ekin.json").gorevler)
	Q.append_array(o._json("res://data/poyraz.json").gorevler)
	Q.append_array(o._json("res://data/ada2/ustalar.json").gorevler)   # ACT 2 ustaları (web v55 NQ: gk, pv, sl, mk, ej, as)
	_b5_esya()
	V.GB["k_davut"] = 0
	V.GB["k_ekin"] = 0
	for g2 in ["gok", "pervin", "tamer", "selin", "alara", "tuna"]: V.GB[g2] = 6
	for i in Q.size():
		var q: Dictionary = Q[i]
		q.i = i
		QI[q.id] = q
		if not BYG.has(q.g):
			BYG[q.g] = []
		BYG[q.g].append(q)
	PRI = Q.duplicate()
	PRI.sort_custom(func(a, c): return [int(V.GB.get(a.g, 9)), a.i] < [int(V.GB.get(c.g, 9)), c.i])
	_arayuz()
	_ders_arayuz()
	yenile()

# ------------------------------------------------------------------ kişiler
func g_of(kisi_k: String) -> String:
	return KISI_G.get(kisi_k, kisi_k)

func kisi(g: String):
	for n in oyun.kisiler:
		if g_of(n.K.k) == g:
			return n
	return null

## bu eşyayı gerçekten dövebilen en alt kademedeki usta; ok örsün kuralıyla aynı kişiyi gösterir (istasyon.gd _dover)
func dovecek(nm: String):
	var en = null
	var en_b := 99
	for n in oyun.kisiler:
		var k := str(n.K.k)
		if not (k in ["smith", "durmus"] or n.K.has("kuzen")): continue
		if not oyun.istasyon._dover(k, nm): continue
		var kb := int(oyun.usta_bilgi(k).b)
		if kb < en_b: en = n; en_b = kb
	return en

func ad(g: String) -> String:
	var n = kisi(g)
	return n.K.ad if n != null else g

func portre(g: String):
	var n = kisi(g)
	return load(n.K.portre) if n != null and n.K.portre != null else null

# ------------------------------------------------------------------ eşyalar: nereden çıkar, tariften mi yapılır
func grup(n: String) -> Array:
	return V.grup.get(n, [n])

func dogal(m: String) -> bool:
	return V.kaynak.has(m)

func gordu_mu(n: String) -> bool:   # web seenOK
	var L := grup(n)
	var herhangi := false
	for m in L:
		if dogal(m):
			herhangi = true
			if env.gorulen.has(m):
				return true
	return not herhangi

func sadece_tarif(n: String) -> bool:   # web craftOnly
	var L := grup(n)
	if L.is_empty():
		return false
	for m in L:
		if not ey.R.has(m) or dogal(m):
			return false
	return true

## web v426b5 (belge ACT 1 › Börü B5): "Kuzeye keşif" yürüyüşten önce herhangi bir Çakmaktaşı silahı ve herhangi bir zırh parçası ister
func _b5_esya() -> void:
	var W: Array = []
	for n in ["Çakmaktaşı kılıç", "Çakmaktaşı topuz", "Çakmaktaşı savaş çekici", "Çakmaktaşı mızrak", "Çakmaktaşı balta"]:
		if oyun.el_yapimi.R.has(n): W.append(n)
	var A: Array = ["Kürk başlık", "Kürk yelek", "Kürk eldiven", "Deri çarık"]
	var E: Dictionary = oyun.kusanma.get("esya", {})
	for n in E:
		if A.has(n) or n == "Kafa lambası" or n == "Börü'nün kemeri": continue
		if ["bas", "govde", "el", "ayak"].has(str(E[n].s)): A.append(n)
	for q in Q:
		if q.id == "B5":
			q.p = [["any", W, "bir Çakmaktaşı silahı", "döv"], ["any", A, "bir zırh parçası", "yap"], ["reach", 1]]
			break

func giyili(n: String) -> bool:
	for k in oyun.kusam:
		if str(oyun.kusam[k]) == n: return true
	return false

func sahip(n: String) -> int:
	var s := 0
	for m in grup(n):
		s += env.adet(m)
	return s

func biliyor(n: String) -> bool:
	return ey.bilinen.has(n)

func tarif_gerek(q: Dictionary) -> Array:   # web needRec
	var out := []
	for p in q.p:
		var k: String = p[0]
		if (k == "b" or k == "h" or k == "wear") and typeof(p[1]) == TYPE_STRING and sadece_tarif(p[1]) and not biliyor(p[1]):
			out.append([p[1]])
		elif k == "any":
			var hep := true
			var bir := false
			for n in p[1]:
				if not sadece_tarif(n): hep = false
				if biliyor(n): bir = true
			if hep and not bir:
				out.append(p[1].duplicate())
	return out

# ------------------------------------------------------------------ koşullar ve ilerleme
func bitti(id: String) -> bool:
	return bitenler.has(id)

func sonraki(g: String):
	for q in BYG.get(g, []):
		if not bitti(q.id):
			return q
	return null

func kosul(r: Array) -> bool:
	match str(r[0]):
		"q": return bitti(r[1])
		"ekin": return oyun.ciftlik.st == "home"
		"nuri": return oyun.poyraz != null and oyun.poyraz.ph >= 1
		"sea": return oyun.poyraz != null and oyun.poyraz.bolge_ok(oyun.poyraz.ZONES[int(r[1]) - 1])
		"lv": return env.sv >= int(r[1])
		"met": return oyun.kuzen.tanis.has(str(r[1]))
		"bio": return biyomlar.has(int(r[1]))
		"has":
			for n in r[1]:
				if env.adet(n) > 0: return true
			return false
		"tool":
			var en := 0
			for n in env.inv:
				if env.adet(n) > 0 and env.G.tools.has(n) and env.G.tools[n].kind == r[1]: en = maxi(en, int(env.G.tools[n].tier))
			return en >= int(r[2])
		"forged":
			for n in dovulen:
				if env.G.tools.has(n) and env.G.tools[n].kind == r[1]: return true
			return false
		"dull":
			for n in env.dayan:
				if env.G.tools.has(n) and env.adet(n) > 0 and float(env.dayan[n]) < float(env.G.tools[n].dur) * 0.9: return true
			return false
	return false

func destekli(q: Dictionary) -> bool:
	for p in q.p:
		if str(p[0]) == "c" and QC_DESTEK.has(str(p[1])): continue
		if not DESTEK.has(str(p[0])):
			return false
	return true

func acik(q: Dictionary) -> bool:   # web unlocked: koşullar + malzemeler görülmüş + tarifler öğrenilmiş
	for r in q.r:
		if not kosul(r): return false
	if not destekli(q): return false
	if q.has("nq"): return true   # ACT 2 ustalarının işleri (web NQ): malzemeyi görmüş ya da tarifi biliyor olmak gerekmez
	if not q.has("nomat"):
		for p in q.p:
			if p[0] == "b" and not gordu_mu(p[1]): return false
	return tarif_gerek(q).is_empty()

func verilebilir(q) -> bool:
	return q != null and not bitti(q.id) and aktif == null and acik(q)

## "çantanda olsun" denen aletin aynı işi gören, aynı ya da daha iyi kademesi de sayılır
func _aletler(n: String) -> int:
	var T: Dictionary = env.G.tools
	if not T.has(n): return env.adet(n)
	var s := 0
	for m in env.inv:
		if T.has(m) and str(T[m].kind) == str(T[n].kind) and int(T[m].tier) >= int(T[n].tier): s += env.adet(m)
	return s

func ilerleme(p: Array) -> Array:
	match str(p[0]):
		"b": return [mini(int(p[2]), oyun.isler.sayilan(str(p[1]), sahip(p[1])) if oyun.isler != null else sahip(p[1])), int(p[2])]
		"is": return [1 if oyun.isler.tamam(str(p[1])) else 0, 1]      # elle yapılan iş (isler.gd)
		"h": return [mini(int(p[2]), _aletler(str(p[1])) if p.size() > 3 and str(p[3]) == "yap" else env.adet(p[1]) + (1 if giyili(p[1]) else 0)), int(p[2])]      # dövdürülen zırh giyilince de sayılır
		"any":
			for n in p[1]:
				if env.adet(n) > 0 or giyili(n): return [1, 1]
			return [0, 1]
		"kn": return [1 if biliyor(p[1]) else 0, 1]
		"k": return [clampi(int(kills.get(p[1], 0)) - int(b.get("k:" + p[1], 0)), 0, int(p[2])), int(p[2])]
		"c": return [clampi(cval(str(p[1])) - int(b.get("c:" + p[1], 0)), 0, int(p[2])), int(p[2])]
		"learn": return [mini(int(p[1]), ey.bilinen.size()), int(p[1])]
		"lv": return [mini(int(p[1]), env.sv), int(p[1])]
		"reach": return [1 if biyomlar.has(int(p[1])) else 0, 1]
		"campup":   # web: yanan bir kamp ateşi var ya da iş alındıktan sonra ateş yakıldı
			var yaniyor := false
			for c in oyun.kamp.camps: if float(c.t) > 0.0: yaniyor = true
			return [1 if yaniyor or cval("campset") > int(b.get("c:campset", 0)) else 0, 1]
		"sleep": return [1 if oyun.yapi.barinak_uyudu else 0, 1]
		"place": return [1 if oyun.yapi.kurulu_mu(str(p[1])) else 0, 1]
		"house": return [1 if oyun.yapi.ev_kurulu() else 0, 1]
		"bed": return [1 if oyun.yapi.yatak_kurulu() else 0, 1]
		"bridge": return [1 if oyun.kopru.ana().fixed else 0, 1]
		"rock": return [1 if oyun.gecit.acik else 0, 1]
		"r": return [1 if kosul(p[1]) else 0, 1]      # açılmayan görevin kendi koşulu
		"ship": return [1 if oyun.kuzen.gemi else 0, 1]
		"gun": return [1 if oyun.zaman.gun > int(b.get("gun", 999999)) else 0, 1]
		"fidan": return [mini(int(p[1]), oyun.ciftlik.fidan_buyudu()), int(p[1])]
		"clues": return [mini(int(p[1]), oyun.iz.sayi()), int(p[1])]
		"wear":
			if str(p[1]) == "*silah":      # herhangi bir silah edinmek yeter, takmak gerekmez (belge: B3)
				for s in oyun.kusanma.silah:
					if env.adet(s) > 0 or giyili(s): return [1, 1]
				for s in oyun.buyu.YAY:
					if env.adet(s) > 0: return [1, 1]
				return [0, 1]
			for y in oyun.kusam:
				if oyun.kusam[y] == p[1]: return [1, 1]
			return [0, 1]
		"sq":
			if str(p[1]) != "goat" and oyun.yan.BY.has(str(p[1])): return [1 if oyun.yan.done.has(str(p[1])) else 0, 1]
			return [1 if oyun.evcil.keci.durum == "davut" or bitti("CB1") else 0, 1]
		"tame": return [1 if oyun.evcil.ever(str(p[1])) else 0, 1]
	return [0, 1]

func yapildi(p: Array) -> bool:
	var x := ilerleme(p)
	return x[0] >= x[1]

func tamam() -> bool:
	if aktif == null: return false
	for p in aktif.p:
		if not yapildi(p): return false
	return true

func satir(p: Array) -> String:
	var x := ilerleme(p)
	var ok_: bool = x[0] >= x[1]
	var v := "✓ " if ok_ else ""
	match str(p[0]):
		"b": return "%d/%d %s" % [x[0], x[1], p[1]]
		"is": return oyun.isler.kart(str(p[1]))
		"h": return v + str(p[1]) + ("" if ok_ else (" (dövdür)" if p.size() > 3 and p[3] == "döv" else " (yap)"))
		"any": return v + (str(p[2]) if p.size() > 2 else " ya da ".join(p[1])) + ("" if ok_ else (" (yap)" if p.size() > 3 and p[3] == "yap" else " (dövdür)"))
		"k": return "%d/%d %s avı" % [x[0], x[1], p[1]]
		"c": return "%d/%d %s" % [x[0], x[1], p[3] if p.size() > 3 else p[1]]
		"learn": return "%d/%d tarif (toplam)" % [x[0], x[1]]
		"kn": return v + str(p[1]) + " tarifini kazanda öğren"
		"lv": return "Seviye %d/%d" % [x[0], x[1]]
		"reach": return v + DAT[int(p[1])] + " git"
		"campup": return v + "Kamp ateşi kur"
		"sleep": return v + "Barınakta bir gece uyu"
		"place": return v + str(p[1]) + " kur"
		"house": return v + "Bir ev kur"
		"bed": return v + "Evine yatak koy"
		"clues": return "İz %d/%d" % [x[0], x[1]]
		"fidan": return v + "Bir fidanı dik, ağaç olsun (üç gün)" if not ok_ else "✓ Fidan ağaç oldu"
		"rock": return oyun.gecit.satir(ok_)
		"r": return v + (str(p[2]) if p.size() > 2 else str(oyun.poyraz.neden(oyun.poyraz.ZONES[int(p[1][1]) - 1])))
		"ship": return "✓ Gemi kuruldu" if ok_ else ("Gemiyi koru: enkazın başında F" if oyun.kuzen.tanis.has("gemi_malzeme") else "Gemi malzemelerini enkaza koy")
		"gun": return "✓ Gece bitti" if ok_ else "Bir gece bekle"
		"wear": return v + "Bir silah edin: kılıç, çekiç, topuz, mızrak ya da yay" if str(p[1]) == "*silah" else v + str(p[1]) + (" giy" if RegEx.create_from_string("(?i)zırh|miğfer|çizme|eldiven").search(str(p[1])) != null else " silah yuvasına tak")
		"bridge": return "✓ Köprü onarıldı" if ok_ else "Odun %d/%d · köprüye git" % [mini(oyun.kopru.odun(), 20), 20]
		"sq":
			if str(p[1]) != "goat" and oyun.yan.BY.has(str(p[1])):
				var yz: String = oyun.yan.ana_yazi(str(p[1]))
				return yz if yz != "" else str(oyun.yan.BY[str(p[1])].title)
			if ok_: return "✓ Pamuk Davut'a döndü"
			return "Pamuk'u Davut'a götür" if oyun.evcil.keci.durum == "izle" else "Pamuk'u yakala (%d/3)" % int(oyun.evcil.keci.cnt)
		"tame": return ("✓ %s evcilleşti" if ok_ else "%s evcilleştir") % oyun.evcil.etiket(str(p[1]))
	return ""

# ------------------------------------------------------------------ nereye: sarı bölge (biyomlar) ve ok (kişi ya da yer)
## web needTarget: bir eşyanın sıradaki ham maddesi ve bulunduğu biyomlar
func eksik_hedef(item: String, n: int, dep: int = 0) -> Dictionary:
	if dep > 6 or sahip(item) >= n:
		return {}
	var L := grup(item)
	var en := {}
	for m in L:
		if dogal(m):
			var bs: Array = V.kaynak[m]
			if en.is_empty() or int(bs[0]) < int(en.bios[0]):
				en = {item = m, bios = bs}
	if not en.is_empty():
		return en
	for m in L:
		if not ey.R.has(m): continue
		for pi in ey.R[m].i:
			var tt := eksik_hedef(str(pi[0]), int(pi[1]) * (n - sahip(item)), dep + 1)
			if not tt.is_empty():
				return tt
		break
	return {}

func hedef() -> Dictionary:
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and not oyun.kuzen.tanisildi("gok") and kisi("gok") != null:
		return {kisi = kisi("gok"), ad = "Gökbilimci Yıldız"}   # web v76 guideKey: tanışana dek ok Yıldız'ı gösterir
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and bitti("gk3") and not oyun.kuzen.tanisildi("pervin") and kisi("pervin") != null:
		return {kisi = kisi("pervin"), ad = "Büyücü Efsun"}   # web v77 guideKey
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and bitti("pv3") and not oyun.kuzen.tanisildi("tamer") and kisi("tamer") != null:
		return {kisi = kisi("tamer"), ad = "Silahçı Tufan"}   # web v78 guideKey
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and bitti("sl4") and not oyun.kuzen.tanisildi("selin") and kisi("selin") != null:
		return {kisi = kisi("selin"), ad = "Mühendis Işın"}   # web v79 guideKey
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and bitti("mk3") and not oyun.kuzen.tanisildi("alara") and kisi("alara") != null:
		return {kisi = kisi("alara"), ad = "Ejder Avcısı Tomris"}   # web v80 guideKey
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))) and bitti("ej4") and not oyun.kuzen.tanisildi("tuna") and kisi("tuna") != null:
		return {kisi = kisi("tuna"), ad = "Astronot Gökay"}   # web v81 guideKey
	if aktif == null:
		if oyun.ada == 1 and bitenler.size() < 3 and not vis.is_empty() and not oyun.ogr.sade():      # ilk işlerde ok "!" bekleyeni gösterir
			var bk = kisi(vis[0].g)
			if bk != null: return {kisi = bk, ad = ad(vis[0].g)}
		return {}
	var q: Dictionary = aktif
	if tamam():
		var g: String = q.g
		var n = kisi(g)
		return {kisi = n, ad = ad(g)} if n != null else {}
	var eli: Dictionary = oyun.isler.hedef()      # elle yapılan işin sıradaki adımı
	if not eli.is_empty(): return eli
	for p in q.p:
		if yapildi(p): continue
		match str(p[0]):
			"b", "h", "any":
				var nm: String = p[1] if p[0] != "any" else p[1][0]
				var dz = oyun.poyraz.bolge_of(nm) if p[0] == "b" and oyun.poyraz != null else null
				if dz != null and oyun.poyraz.ph >= 2:
					return {kisi = kisi("trader"), ad = "Gemici Poyraz · denize açıl: " + str(dz.n)}
				var tt := eksik_hedef(nm, int(p[2]) if p[0] != "any" else 1)
				if not tt.is_empty():
					return tt
				if p[0] != "b" and ((p.size() > 3 and p[3] == "döv") or (p.size() > 2 and str(p[2]) == "döv")):
					var us = dovecek(nm)
					if us != null: return {kisi = us, ad = us.K.ad}
					var u: String = env.G.usta.get(nm, "smith")
					return {kisi = kisi(u), ad = ad(u)}
				if ey.R.has(nm) and not ey.R[nm].forged:
					return {yer = "el yapımı (Tab)"}
			"k":
				return {item = p[1], bios = V.av.get(p[1], [0])}
			"learn", "kn":
				var I: Dictionary = oyun.toplama_veri.istasyon
				return {nokta = Vector2(I.kazan.x, I.kazan.y), ad = "Yıldız'ın kazanı" if oyun.ada == 2 else "Zümrüt'ün kazanı"}
			"reach":
				return {bios = [int(p[1])], item = BAD[int(p[1])]}
			"ship":
				for x in oyun.el_yapimi.R["Gemi"].i:
					if env.adet(str(x[0])) < int(x[1]):
						var e := eksik_hedef(str(x[0]), int(x[1]))
						if not e.is_empty(): return e
				if oyun.enkaz != null: return {nokta = oyun.enkaz.position, ad = "Enkaz"}
			"sleep", "house", "bed":
				if p[0] == "sleep" and env.adet("Yaprak barınağı") > 0: return {}
				return {kisi = kisi("usta"), ad = ad("usta")}
			"place":
				if env.adet(str(p[1])) > 0: return {}
				return {kisi = kisi("usta"), ad = ad("usta")}
			"lv":
				return {}
			"c":
				if str(p[1]) != "fish:" and str(p[1]) != "trap:": return {}
				var al := "Olta" if str(p[1]) == "fish:" else "Tuzak"
				var var_ := false
				for n in env.inv:
					if env.G.tools.has(n) and str(env.G.tools[n].kind) == ("fish" if al == "Olta" else "trap") and env.adet(n) > 0: var_ = true
				if not var_ and not biliyor(al): return {}
				if not var_: return {yer = "el yapımı (Tab): " + al}
				return {}
	return {}

func nerede() -> String:
	var h := hedef()
	if h.is_empty(): return ""
	if h.has("bios"):
		var a := []
		for x in h.bios: a.append(BAD[int(x)])
		return "%s: %s · haritada sarı bölge" % [h.item, ", ".join(a)]
	if h.has("daire"): return "%s · haritada sarı daire" % h.ad
	if h.has("kisi") or h.has("nokta"): return str(h.ad)
	if h.has("yer"): return Kol.metin(str(h.yer))
	return ""

# ------------------------------------------------------------------ kim "!" bekliyor (en çok 2), ayak işleri
func yenile() -> void:
	if oyun.ogr != null and oyun.ogr.acik():
		vis = []
		return
	if aktif != null:
		vis = []
		return
	var C := []
	for q in PRI:
		var var_ := false
		for x in C:
			if x.g == q.g: var_ = true
		if var_: continue
		if sonraki(q.g) == q and verilebilir(q) and kisi(q.g) != null:
			C.append({q = q, g = q.g})
	vis = C.slice(0, 2)
	if vis.size() < 2:
		var f = ayak_isi(vis.size() > 0)
		if f != null and kisi(f.g) != null:
			var bos := true
			for x in vis:
				if x.g == f.g: bos = false
			if bos: vis.append({q = f, g = f.g})

func isaret(g: String) -> bool:
	if aktif != null: return false
	for x in vis:
		if x.g == g: return true
	return false

func bekleyen(g: String):
	for x in vis:
		if x.g == g: return x.q
	return null

## web pickFiller: sıradaki kilitli görevin eksiğini tamamlatan iş (malzeme → Kemal, tarif → Zümrüt, yoksa seviye)
func ayak_isi(yalniz_mt: bool):
	for q in PRI:
		if bitti(q.id) or sonraki(q.g) != q or not destekli(q) or q.has("nq"): continue
		var dur := false
		for r in q.r:
			if (r[0] in ["q", "ekin"] or (r[0] == "nuri" and env.gorulen.has("Olta"))) and not kosul(r): dur = true      # başka görevin ya da ertesi sabahın arkasından gelir
		if dur: continue
		var eks := []
		for r in q.r:
			if not kosul(r): eks.append(r)
		var mats := []
		for p in q.p:
			if p[0] == "b" and not gordu_mu(p[1]):
				var nm: String = p[1]
				for m in grup(p[1]):
					if dogal(m):
						nm = m
						break
				mats.append(nm)
		if not mats.is_empty(): eks.append(["mat", mats])
		var tg := tarif_gerek(q)
		if not tg.is_empty(): eks.append(["rec", tg[0][0]])
		if eks.is_empty(): continue
		var m = null
		for r in eks:
			if not yalniz_mt or r[0] == "mat" or r[0] == "rec":
				m = r
				break
		if m == null: continue
		return _ayak(m, 0)
	return null if yalniz_mt else _ayak(["lv", env.sv + 1], 0)

const AV_ISI := ["Porsuk", "Yaban domuzu", "Bataklık kurdu", "Vaşak", "Kül kurdu", "Gölge kurdu"]
## seviye, bölge, malzeme ve tarif dışındaki eksik: [başlık, koşul, Kemal'in sözü]
func _eksik(r: Array) -> Array:
	match str(r[0]):
		"has": return ["Bir meşale edin", ["any", r[1], " ya da ".join(r[1]), "yap"], "Karanlıkta görülecek bir iş var evlat, [b]meşalesiz[/b] olmaz. Bir tane yap da gel."]
		"tool":
			var L: Array = env.G.tools.keys().filter(func(n): return env.G.tools[n].kind == r[1] and int(env.G.tools[n].tier) >= int(r[2]))
			return ["Daha sağlam bir alet", ["any", L, "%s ya da daha iyisi" % L[0], "döv"], "Elindeki alet o taşı kesmez evlat. [b]%s[/b] dövdür, sonra konuşalım." % L[0]]
		"forged": return ["Örste balta dövdür", ["r", r, "Örste bir balta dövdür"], "Dursun işi baltası olana verir. [b]Örste bir balta[/b] dövdür, sonra ona git."]
		"dull": return ["Aletin eskisin", ["r", r, "Bir aletini biraz körelene kadar kullan"], "Dursun bilemeyi gösterecek ama aletlerin daha gıcır gıcır. Kes, kaz, [b]biri körelsin[/b]."]
		"nuri": return ["Bir olta yap", ["any", ["Olta"], "Olta", "yap"], "Denizin de sana bir diyeceği var evlat. Bir [b]olta[/b] yap, ertesi sabah kıyıya bak."]
	return ["Denize hazırlan", ["r", r], "Poyraz seni daha açığa götürecek ama hazırlığın eksik. Tamamla, sonra ona git."]

func _ayak(m: Array, d: int) -> Dictionary:
	match str(m[0]):
		"rec":
			var n: String = m[1]
			if ey.R.has(n):
				var un := []
				for pi in ey.R[n].i:
					if not gordu_mu(str(pi[0])):
						var nm: String = str(pi[0])
						for z in grup(nm):
							if dogal(z):
								nm = z
								break
						un.append(nm)
				if not un.is_empty():
					return _ayak(["mat", un.slice(0, 3)], d)
				if d < 13:
					for pi in ey.R[n].i:
						var i: String = str(pi[0])
						if not sadece_tarif(i): continue
						var bilinen_var := false
						for z in grup(i):
							if biliyor(z): bilinen_var = true
						if bilinen_var: continue
						var z0: String = grup(i)[0]
						if z0 != n and ey.R.has(z0):
							return _ayak(["rec", z0], d + 1)
			return {id = "F-rec-" + n, g = "witch", filler = 1, t = "%s tarifini öğren" % n, p = [["kn", n]], r = [], c = 15, x = 15, remote = 1,
				say = "Kazanım bir şey fısıldıyor: yakında biri senden [b]%s[/b] isteyecek, ama sen onu yapmayı bilmiyorsun. Malzemeleri kazanıma koy, [b]%s[/b] tarifini öğren; o iş sonra sana gelir." % [n.to_lower(), n.to_lower()],
				thx = "Kazan ısındı, tarif artık senin. O iş de yakında kapını çalar."}
		"mat":
			var L: Array = m[1]
			var adlar := []
			for x in L: adlar.append("[b]%s[/b]" % str(x).to_lower())
			var nm: String = adlar[0] if adlar.size() == 1 else ", ".join(adlar.slice(0, -1)) + " ve " + adlar[-1]
			var p := []
			for x in L: p.append(["b", x, 1])
			return {id = "F-mat-" + "+".join(L), g = "npc", filler = 1, t = ("Kemal'in özlemi" if L.size() > 1 else "%s getir" % L[0]), p = p, r = [], c = 10 + 5 * L.size(), x = 8 + 4 * L.size(),
				say = "Dün akşam yürürken aklıma takıldı: gençken %s çok kullanırdım. %s getirir misin?" % [nm, "Her birinden birer tane" if L.size() > 1 else "Bir tane"],
				thx = "Hah, işte bu! Kokusu bile aynı. Sağ ol evlat."}
	if m[0] in ["has", "tool", "forged", "dull", "nuri", "sea"]:
		var E := _eksik(m)
		return {id = "F-r-" + str(m[0]), g = "npc", filler = 1, t = E[0], p = [E[1]], r = [], c = 20, x = 0, remote = 1, say = E[2], thx = "Hah, şimdi hazırsın evlat."}
	if m[0] == "bio":
		var bb := int(m[1])
		return {id = "F-bio-%d" % bb, g = "npc", filler = 1, t = DAT[bb] + " git", p = [["reach", bb]], r = [], c = 25, x = 20, remote = 1,
			say = "Hiç [b]%s[/b] tarafına gittin mi? Gençken oralarda çok dolaşırdım. Bir git bak, nasıl bir yer olmuş; dönünce anlatırsın." % BAD[bb],
			thx = "%s… Anlattığın gibi miymiş? Ben de öyle hatırlıyorum." % BAD[bb]}
	# seviye beklenen yerde bekletmek yerine iş: bulunulan bölgenin yırtıcısından üç av (belge ACT 1 › Görevsiz kalınmaz)
	var av: String = AV_ISI[clampi(oyun.bio_at(oyun.oyuncu.position), 0, 5)]
	return {id = "F-av-%s-%d" % [av, int(kills.get(av, 0))], g = "npc", filler = 1, t = "Üç %s" % av.to_lower(), p = [["k", av, 3]], r = [], c = 20, x = int(oyun.canlilar[av].xp) * 3 if oyun.canlilar.has(av) else 30, remote = 1,
		say = "Yol tekin değil evlat; geçen gün yine kıyıya kadar inmişler. [b]Üç %s[/b] avla, patikalar rahatlasın. Dönünce yeni işlere bakarız." % av.to_lower(),
		thx = "Gözlerin değişmiş. Artık daha sağlam basıyorsun."}

# ------------------------------------------------------------------ konuşma: görev ver, durum, teslim
## kişiyle F: görev işi varsa o yapılır (true döner); yoksa kişinin kendi hizmeti açılır
func konus(g: String, hizmet: Dictionary) -> bool:
	if oyun.ogr.acik(): return false
	if not oyun.kuzen.tanisildi(g): return false
	if aktif == null:
		var q = bekleyen(g)
		if q != null:
			_ver(q, g)
			return true
		return false
	if aktif.g == g:
		if tamam():
			_bitir(true)
		else:
			_durum(hizmet)
		return true
	var nx = sonraki(g)
	if nx != null and acik(nx):
		env.mesaj("%s: “Şu an bir işin var; önce onu bitir, sonra sana da bir işim olacak.”" % ad(g), true)
	return false

## önce sahne (kişi yakınsa), sonra kısa görev penceresi; sahne yoksa tam metinli pencere
func _ver(q: Dictionary, g: String) -> void:
	vis = []
	if oyun.sahne.oyna(kisi(g), q, func(): _baslat(q, g, true)):
		return
	_baslat(q, g, false)

func _baslat(q: Dictionary, g: String, kisa: bool) -> void:
	aktif = q
	b = {}
	for p in q.p:
		if p[0] == "k":
			b["k:" + p[1]] = int(kills.get(p[1], 0))
		if p[0] == "c":
			b["c:" + p[1]] = cval(str(p[1]))
		if p[0] == "gun":
			b["gun"] = int(oyun.zaman.gun)
		if p[0] == "campup":
			b["c:campset"] = cval("campset")
	if q.has("nq"):
		for r in q.get("rec", []): ey.bilinen[r] = true
	vis = []
	oyun.isler.basla(str(q.id))
	var hazir := tamam()
	var wh := "" if hazir else nerede()
	var metin: String = ("[b]Görev: %s[/b]" % q.t) if kisa else _bb(q.say)
	if hazir:
		metin += "\n\n[i]Ama bunlar sende zaten var! Bu iş bitti sayılır.[/i]"
	if wh != "":
		metin += "\n[font_size=12]Yer: %s[/font_size]" % wh
	metin += "\n[font_size=12]Ödül: %s[/font_size]" % _odul(q)
	oyun.konusma.ac(ad(g), portre(g), metin, [{t = "Al bakalım" if hazir else "Tamam", pri = true, kapat = true, f = func():
		if hazir:
			_bitir(true)
		else:
			env.mesaj("Görev başladı: " + str(q.t))
			if q.has("les") and ders_gerek(q.les):
				get_tree().create_timer(0.25).timeout.connect(func(): ders_goster(q.les, 0))}])
	_kart()

func _durum(hizmet: Dictionary) -> void:
	var q: Dictionary = aktif
	var sat := []
	for p in q.p: sat.append(satir(p))
	var metin := "[b]%s[/b]\n%s" % [q.t, " · ".join(sat)]
	var wh := nerede()
	if wh != "": metin += "\n[font_size=12]Yer: %s[/font_size]" % wh
	var secs := []
	if not hizmet.is_empty(): secs.append(hizmet)
	secs.append({t = "Tamam", pri = hizmet.is_empty(), kapat = true})
	secs.append({t = "Bu işten vazgeçiyorum", f = func(): _iptal_sor()})
	oyun.konusma.ac(ad(q.g), portre(q.g), metin, secs)

func _iptal_sor() -> void:
	if aktif == null: return
	oyun.konusma.ac("", null, "[b]%s[/b]\nBu işi bırakırsan bütün ilerlemesi silinir. Bırakılsın mı?" % aktif.t, [{t = "Bırak", f = func(): _iptal()}, {t = "Devam et", pri = true, kapat = true}])

func _iptal() -> void:
	var q: Dictionary = aktif
	oyun.isler.vazgec()
	aktif = null
	b = {}
	env.mesaj("Görev bırakıldı: %s.%s" % [q.t, "" if q.has("filler") else " " + ad(q.g) + " yine bekliyor."], true)
	yenile()
	_kart()

func _bitir(yakin: bool) -> void:
	var q: Dictionary = aktif
	if q == null or not tamam(): return
	for p in q.p:
		if p[0] == "b":
			var need: int = int(p[2]) - oyun.isler.kullanilan(str(q.id), str(p[1]))      # işte kullanılan zaten çantadan çıktı
			for m in grup(p[1]):
				var al := mini(need, env.adet(m))
				if al > 0: env.eksilt(m, al)
				need -= al
				if need <= 0: break
	aktif = null
	b = {}
	if not q.has("filler") and not bitti(q.id): bitenler.append(q.id)
	oyun.isler.bitir()
	if int(q.get("c", 0)) > 0: env.vio_ekle(int(q.c))
	if int(q.get("x", 0)) > 0: env.xp_ekle(int(q.x))
	for r in q.get("rew", []):
		ey.bilinen[r] = true
	env.mesaj("Görev tamamlandı: " + str(q.t))
	var od := _odul(q)
	var metin: String = _bb(q.thx) + "\n[font_size=12]Görev tamamlandı%s[/font_size]" % ((" · " + od) if od != "" else "")
	var g: String = q.g
	var sahnede: bool = yakin and not q.has("filler")
	get_tree().create_timer(0.2 if yakin else 0.9).timeout.connect(func():
		while oyun.sahne.acik: await get_tree().create_timer(0.2).timeout      # olay sahnesi bitsin
		if sahnede and oyun.sahne.tesekkur(kisi(g), str(q.thx), od): return
		if not oyun.konusma.visible:
			oyun.konusma.ac(ad(g), portre(g), metin, [{t = "Ne demek", pri = true, kapat = true}]))
	yenile()
	_kart()
	if oyun.kayit != null: oyun.kayit.kaydet("oto")
	get_tree().create_timer(1.2).timeout.connect(func(): oyun.ani.olay("quest"))   # web v318: görev bitince %30 bir anı

func _odul(q: Dictionary) -> String:
	var r := []
	if int(q.get("c", 0)) > 0: r.append("+%d Vio" % int(q.c))
	if int(q.get("x", 0)) > 0: r.append("+%d XP" % int(q.x))
	return ", ".join(r)

func _bb(h: String) -> String:
	return h.replace("<b>", "[b]").replace("</b>", "[/b]").replace("<br>", "\n").replace("<i>", "[i]").replace("</i>", "[/i]")

# ------------------------------------------------------------------ yeni mekanik dersleri (belge: ACT 1 › Ana görevler › Yeni mekanik dersleri)
## her ders bir kez görülür; örs dersi bir şey dövmüş olana gösterilmez; kart bir pencere açıkken bekler
func ders_gerek(k: String) -> bool:
	if k == "" or gorulen_dersler.has(k) or not V.dersler.has(k): return false
	if k == "forge" and not dovulen.is_empty(): return false
	return true

## web metinlerinde toplama tuşu E'dir; burada F (E savuşturur), vurmak Q ya da sol tık
static func tuslu(s: String) -> String:
	return s.replace("yanında E'ye bas: vurursun", "Q'ya bas: vurursun").replace("E'ye", "F'ye").replace(" E ile", " F ile").replace("kapısında E:", "kapısında F:").replace("suya dön, E)", "suya dön, F)")

func ders_goster(k: String, i: int) -> void:
	var D: Dictionary = V.dersler[k]
	ders = {k = k, i = i}
	var st: Array = D.s[i]
	ders_baslik.text = "Yeni ders · %d / %d · %s" % [i + 1, D.s.size(), D.t]
	var tx: String = tuslu(_bb(str(st[0]))).replace("(ya da ona dokun)", "")
	ders_yazi.text = tx
	ders_ileri.text = "Devam" if i < D.s.size() - 1 else "Anladım"

func _ders_ileri() -> void:
	if ders == null: return
	var D: Dictionary = V.dersler[ders.k]
	if ders.i < D.s.size() - 1:
		ders_goster(ders.k, ders.i + 1)
	else:
		_ders_bitir()

func _ders_bitir() -> void:
	if ders != null and not gorulen_dersler.has(ders.k):
		gorulen_dersler.append(ders.k)
	ders = null

func _ders_arayuz() -> void:
	ders_kart = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.1, 0.08, 0.16, 0.94); st.border_color = Color("#a07ad8"); st.set_border_width_all(2)
	st.set_content_margin_all(10)
	ders_kart.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	ders_baslik = Label.new(); ders_baslik.add_theme_font_size_override("font_size", 12); ders_baslik.add_theme_color_override("font_color", Color("#d8b0ff"))
	ders_yazi = RichTextLabel.new(); ders_yazi.bbcode_enabled = true; ders_yazi.fit_content = true; ders_yazi.scroll_active = false
	ders_yazi.custom_minimum_size = Vector2(340, 0)
	var h := HBoxContainer.new()
	ders_ileri = Button.new(); ders_ileri.pressed.connect(_ders_ileri)
	var gec := Button.new(); gec.text = "Dersi geç"; gec.pressed.connect(_ders_bitir)
	h.add_child(ders_ileri); h.add_child(gec)
	v.add_child(ders_baslik); v.add_child(ders_yazi); v.add_child(h)
	ders_kart.add_child(v)
	oyun.hud.add_child(ders_kart)
	ders_kart.position = Vector2(12, 150)
	ders_kart.visible = false

# ------------------------------------------------------------------ her an
func qc_ekle(k: String, n: int = 1) -> void:
	qc[k] = int(qc.get(k, 0)) + n

## web cval: 'fish:' gibi ':' ile biten anahtar bütün balıkların toplamı
func cval(k: String) -> int:
	if k.ends_with(":"):
		var s := 0
		for x in qc:
			if str(x).begins_with(k): s += int(qc[x])
		return s
	return int(qc.get(k, 0))

func av(k: String) -> void:
	kills[k] = int(kills.get(k, 0)) + 1

func _process(dt: float) -> void:
	t += dt
	var bio: int = oyun.bio_at(oyun.oyuncu.position)
	if bio >= 0 and not biyomlar.has(bio):
		biyomlar[bio] = true
		if oyun.duyuru != null: oyun.duyuru.duyur(str((BAD if oyun.ada == 1 else oyun.yerler2.bname)[bio]), "Yeni bölge keşfedildi")
	if fmod(t, 0.25) < dt:
		if aktif != null and tamam():
			if aktif.has("remote"):
				_bitir(false)
			else:
				var n = kisi(aktif.g)
				if n != null and n.position.distance_to(oyun.oyuncu.position) < 32.0 and not oyun.konusma.visible:
					_bitir(true)
		if aktif == null:
			yenile()
		_kart()
		_bolge()
	if not bolge_is.is_empty(): _bolge_boya(dt)
	_ok_ciz()
	if kh_bolge: kh_bolge.modulate.a = 0.45 + 0.25 * sin(t * 3.0)
	if kh_isaret:
		kh_isaret.queue_redraw()
		kh_isaret.visible = oyun.magara == null or not oyun.magara.icinde
		kh_bolge.visible = oyun.magara == null or not oyun.magara.icinde
	ders_kart.visible = ders != null and not oyun.konusma.visible and not oyun.istasyon.pencere.visible and not oyun.sahne.acik and not oyun.el_yapimi.acik_mi()

# ------------------------------------------------------------------ arayüz: kart (sağ üst), ok, küçük haritada sarı bölge ve "!"
func _arayuz() -> void:
	kart = PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.06, 0.05, 0.04, 0.82); st.border_color = Color("#c9a24a"); st.set_border_width_all(1)
	st.set_content_margin_all(8)
	kart.add_theme_stylebox_override("panel", st)
	kart.custom_minimum_size = Vector2(300, 0)
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	kart_baslik = Label.new(); kart_baslik.add_theme_font_size_override("font_size", 12); kart_baslik.add_theme_color_override("font_color", Color("#f2c94c"))
	kart_baslik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kart_x = Button.new(); kart_x.text = "×"; kart_x.flat = true; kart_x.tooltip_text = "Görevi bırak"
	kart_x.pressed.connect(_iptal_sor)
	h.add_child(kart_baslik); h.add_child(kart_x)
	kart_ad = Label.new(); kart_ad.autowrap_mode = TextServer.AUTOWRAP_WORD; kart_ad.add_theme_font_size_override("font_size", 14); oyun._golge(kart_ad)
	kart_satir = RichTextLabel.new(); kart_satir.bbcode_enabled = true; kart_satir.fit_content = true; kart_satir.scroll_active = false
	kart_satir.add_theme_font_size_override("normal_font_size", 12)
	v.add_child(h); v.add_child(kart_ad); v.add_child(kart_satir)
	kart.add_child(v)
	oyun.hud.add_child(kart)
	kart.anchor_left = 1.0; kart.anchor_right = 1.0
	kart.offset_left = -310.0; kart.offset_right = -10.0; kart.offset_top = 34.0
	kart.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ok = Node2D.new()
	ok.z_index = 50
	ok.draw.connect(_ok_draw)
	oyun.add_child(ok)
	# küçük harita: sarı bölge katmanı ve "!" işaretleri
	var kh: TextureRect = oyun.kh_resim
	kh_bolge = TextureRect.new()
	kh_bolge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kh_bolge.stretch_mode = TextureRect.STRETCH_SCALE
	kh_bolge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kh_bolge.size = kh.custom_minimum_size      # kh.size burada henüz dokunun boyudur: bölge üç kat büyük çiziliyordu
	kh_bolge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kh.add_child(kh_bolge)
	kh.move_child(kh_bolge, 0)
	kh_isaret = Control.new()
	kh_isaret.size = kh.custom_minimum_size
	kh_isaret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kh_isaret.draw.connect(_kh_isaret_ciz)
	kh.add_child(kh_isaret)

func _kart() -> void:
	if oyun.sahne.acik or oyun.ogr.acik() or oyun.ogr.sade():
		kart.visible = false
		return
	if oyun.ada == 2 and (aktif == null or not ACT2_G.has(str(aktif.g))):
		# web v76: ikinci adada ACT 1'in kartı yerine ACT 2'nin kartı
		kart.visible = true
		kart_x.visible = false
		kart_baslik.text = "ACT 2 · Yüzen Kayalar"
		var Yk = kisi("gok")
		kart_ad.text = "Gökbilimci Yıldız'ı bul" if Yk == null or not oyun.kuzen.tanisildi("gok") else ("Yıldız'ın işlerine yardım et" if not bitti("gk3") else "Portallar açık")
		var tx := "Barbaros seni Yüzen Kayalar'a bıraktı. Yukarıdaki kayalarda teleskobu olan Gökbilimci Yıldız'ı bul." if not oyun.kuzen.tanisildi("gok") else ("Yıldız'ın işlerine yardım et; son işi bir portal." if not bitti("gk3") else "Portallar açık: Yıldızsız Ada'ya dönüp gelebilirsin.")
		if bitti("ej4") and kisi("tuna") != null:
			# web v81: Kızıl ejderden sonra kart Gökay'ı gösterir
			var gm: bool = oyun.kuzen.tanisildi("tuna")
			kart_baslik.text = "ACT 2 · Gök Rıhtımı" if gm else "ACT 2 · Astronot Gökay"
			kart_ad.text = "Astronot Gökay'ı bul" if not gm else ("Roketi kur" if not bitti("as5") else ("Mor gemi" if oyun.kuzen.tanis.has("roket") else "Roketi fırlat"))
			tx = "Adanın en uzak ucundaki Gök Rıhtımı'nda Astronot Gökay'ı bul." if not gm else ("Gökay ile roketi kur: göktaşları, dronlar, muhafızlar, gök bekçisi ve son olarak roket." if not bitti("as5") else ("Mor gemiye ulaştın. ACT 3 yakında." if oyun.kuzen.tanis.has("roket") else "Roket hazır! Gökay ile konuş ve fırlat."))
		elif bitti("mk3") and kisi("alara") != null:
			# web v80: Meka zırh tarifinden sonra kart Tomris'i gösterir
			var am: bool = oyun.kuzen.tanisildi("alara")
			kart_baslik.text = "ACT 2 · Ejder Volkanı" if am else "ACT 2 · Ejder Avcısı Tomris"
			kart_ad.text = "Ejder Avcısı Tomris'i bul" if not am else ("Tomris'in işlerine yardım et" if not bitti("ej4") else "Kızıl ejder düştü")
			tx = "Doğudaki Ejder Volkanı'nda Ejder Avcısı Tomris'i bul. Meka zırhını giy; orada her şey yanar." if not am else ("Tomris'in işlerine yardım et: ışın kılıcı onda. Efsun'un son asası: Yıldırım asası." if not bitti("ej4") else "Ejderlerin kraliçesi düştü. ACT 2'nin devamı: Gök Rıhtımı.")
		elif bitti("sl4") and kisi("selin") != null:
			# web v79: Tufan'ın son işinden sonra kart Işın'ı gösterir
			var sm: bool = oyun.kuzen.tanisildi("selin")
			kart_baslik.text = "ACT 2 · Kristal Golem Ocağı" if sm else "ACT 2 · Mühendis Işın"
			kart_ad.text = "Mühendis Işın'ı bul" if not sm else ("Işın'ın işlerine yardım et" if not bitti("mk3") else "Meka zırh")
			tx = "Kuzeydeki kayalıklarda, Kristal Golem Ocağı'nda Mühendis Işın'ı bul." if not sm else ("Işın'ın işlerine yardım et: meka zırhı o yapar. Efsun'un de yeni bir işi var: Buz asası." if not bitti("mk3") else "Meka zırh tarifi sende. ACT 2'nin devamı: Ejder Volkanı.")
		elif bitti("pv3") and oyun.el_yapimi.bilinen.has("Ateş asası") and kisi("tamer") != null:
			# web v78: Ateş asası öğrenilince kart Tufan'ı gösterir
			var tm: bool = oyun.kuzen.tanisildi("tamer")
			kart_baslik.text = "ACT 2 · Hurda Çölü" if tm else "ACT 2 · Silahçı Tufan"
			kart_ad.text = "Silahçı Tufan'ı bul" if not tm else ("Tufan'ın işlerine yardım et" if not bitti("sl4") else "Silahlar hazır")
			tx = "Nehrin ötesindeki Hurda Çölü'nde Silahçı Tufan'ı bul. Robotlar gemiden düşmüş bekçiler; dikkatli ol." if not tm else ("Tufan'ın işlerine yardım et: tabanca ve pompalı tarifleri onda." if not bitti("sl4") else "Silahlar hazır. ACT 2'nin devamı: Kristal Golem Ocağı.")
		elif bitti("gk3") and kisi("pervin") != null:
			# web v77: portallardan sonra kart Efsun'u gösterir
			var pm: bool = oyun.kuzen.tanisildi("pervin")
			kart_baslik.text = "ACT 2 · Dev Mantar Ormanı" if pm else "ACT 2 · Büyücü Efsun"
			kart_ad.text = "Büyücü Efsun'u bul" if not pm else ("Efsun'un işlerine yardım et" if not bitti("pv3") else "Ateş asası")
			tx = "Portallar açık. Kuzeydeki Dev Mantar Ormanı'nda Büyücü Efsun'u bul; mor manayı ve ilk asayı o öğretir." if not pm else ("Efsun'un işlerine yardım et. Goblinlere dikkat: grup halinde gezerler, şamanları zehir atar." if not bitti("pv3") else ("Ateş asası tarifi sende: malzemeleri Efsun'a götür, o yapsın." if oyun.el_yapimi.bilinen.has("Ateş asası") else "Ateş asası tarifini Yıldız'ın kazanında öğren, sonra Efsun yapsın."))
		if aktif != null: tx += "\n[font_size=11]Yıldızsız Ada'da süren görev: %s (%s)[/font_size]" % [aktif.t, ad(aktif.g)]
		kart_satir.text = tx
		return
	if aktif == null:
		if bitenler.size() < 3 and not vis.is_empty():
			kart.visible = true
			kart_baslik.text = "Görev"
			kart_ad.text = "Başında sarı ! olan kişiyle konuş"
			var a := []
			for x in vis: a.append(ad(x.g))
			kart_satir.text = ", ".join(a)
			kart_x.visible = false
		else:
			kart.visible = false
		return
	var q: Dictionary = aktif
	kart.visible = true
	kart_x.visible = true
	kart_baslik.text = "%s · %s" % [ad(q.g), "Ayak işi" if q.has("filler") else "Ana görev"]
	kart_ad.text = str(q.t)
	var s := []
	for p in q.p:
		s.append(("[color=#a8e08a]%s[/color]" if yapildi(p) else "%s") % satir(p))
	var tx := "\n".join(s)
	for tg in tarif_gerek(q):
		tx += "\nTarif: %s (kazanda öğren)" % tg[0]
	if tamam():
		tx += "\n[color=#f2c94c]Hazır: %s'a dön[/color]" % ad(q.g) if not q.has("remote") else ""
	else:
		var wh := nerede()
		if wh != "": tx += "\n[font_size=11]Yer: %s[/font_size]" % wh
	kart_satir.text = tx

## ok: yalnız bir kişiye ya da yere gidilecekken, 8 karodan uzaksa (sarı bölgeli işlerde ok yok)
var ok_yon := Vector2.ZERO
var ok_yer := Vector2.INF      # öğreticide yakın hedefin üstünde aşağı bakan ok
func _ok_ciz() -> void:
	ok_yon = Vector2.ZERO
	ok_yer = Vector2.INF
	var h := hedef()
	var p := Vector2.INF
	if oyun.uyanis.sus_t > 0.0: pass      # anıdan dönünce ok da susar
	elif oyun.ogr.acik(): p = oyun.ogr.hedef()
	elif h.has("kisi") and h.kisi != null: p = h.kisi.position
	elif h.has("nokta"): p = h.nokta
	if p != Vector2.INF:
		var d: Vector2 = p - oyun.oyuncu.position
		if d.length() > 128.0:
			ok_yon = d.normalized()
		elif oyun.uyanis.sus_t <= 0.0 and oyun.ogr.acik() and not oyun.ogr.sade():
			ok_yer = p + Vector2(0, -22.0 if not oyun.ogr.gerek().is_empty() else -50.0)
	ok.position = oyun.oyuncu.position + Vector2(0, -10)
	ok.queue_redraw()

func _ok_draw() -> void:
	if ok_yer != Vector2.INF:
		var u: Vector2 = ok_yer - ok.position + Vector2(0, 2.0 * sin(t * 6.0))
		var us := PackedVector2Array([u + Vector2(0, 7), u + Vector2(-5, -3), u + Vector2(5, -3)])
		ok.draw_colored_polygon(us, Color("#ffd23a"))
		ok.draw_polyline(PackedVector2Array([us[0], us[1], us[2], us[0]]), Color("#3a2a08"), 1.0)
		return
	if ok_yon == Vector2.ZERO: return
	var c := ok_yon * (26.0 + 2.0 * sin(t * 6.0))
	var n := Vector2(-ok_yon.y, ok_yon.x)
	var pts := PackedVector2Array([c + ok_yon * 7.0, c - ok_yon * 3.0 + n * 5.0, c - ok_yon * 3.0 - n * 5.0])
	ok.draw_colored_polygon(pts, Color("#ffd23a"))
	ok.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color("#3a2a08"), 1.0)

func _bolge() -> void:
	var h := hedef()
	var bs: Array = h.get("bios", []) if aktif != null and not tamam() else []
	var key := ",".join(bs)
	if key == bolge_anahtar: return
	bolge_anahtar = key
	kh_bolge.texture = null
	bolge_is = {}
	if bs.is_empty(): return
	var sec := PackedByteArray()
	sec.resize(256)
	for x in bs: sec[int(x)] = 1
	bolge_is = {sec = sec, img = Image.create(oyun.bw, oyun.bh, false, Image.FORMAT_RGBA8), y = 0}

## sarı bölge her karede birkaç satır boyanır (bütün harita bir karede 0,1 sn sürüyordu: görev adımı değişince oyun takılırdı)
func _bolge_boya(dt: float) -> void:
	var w: int = oyun.bw
	var bas := int(bolge_is.y)
	var son := mini(bas + clampi(int(dt * 900.0), 14, 70), int(oyun.bh))      # yavaş makinede kare başına daha çok satır: hep 1 sn'den kısa
	var karo: PackedByteArray = oyun.tiles
	var bio: PackedByteArray = oyun.bio_arr
	var sec: PackedByteArray = bolge_is.sec
	var img: Image = bolge_is.img
	var c := Color(1.0, 0.86, 0.2, 0.8)
	for y in range(bas, son):
		var i := y * w
		for x in w:
			if karo[i + x] < 3 and sec[bio[i + x]] == 1: img.set_pixel(x, y, c)
	bolge_is.y = son
	if son < int(oyun.bh): return
	kh_bolge.texture = ImageTexture.create_from_image(img)
	bolge_is = {}

func _kh_isaret_ciz() -> void:
	var k: float = oyun.kh_olcek
	for x in vis:
		var n = kisi(x.g)
		if n == null: continue
		var p: Vector2 = n.position / float(oyun.T) * k
		var a := 0.5 + 0.4 * sin(t * 4.0)
		kh_isaret.draw_circle(p, 7.0, Color(1, 0.85, 0.25, a * 0.6))
		kh_isaret.draw_rect(Rect2(p + Vector2(-2, -5), Vector2(4, 10)), Color("#1a1408"))
		kh_isaret.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 5)), Color("#ffd23a"))
		kh_isaret.draw_rect(Rect2(p + Vector2(-1, 2), Vector2(2, 2)), Color("#ffd23a"))
	var h := hedef()
	if h.has("kisi") and h.kisi != null:
		kh_isaret.draw_arc(h.kisi.position / float(oyun.T) * k, 6.0 + 2.0 * sin(t * 4.0), 0, TAU, 20, Color("#ffd23a"), 1.5)
	elif h.has("nokta"):
		kh_isaret.draw_arc(h.nokta / float(oyun.T) * k, 6.0 + 2.0 * sin(t * 4.0), 0, TAU, 20, Color("#ffd23a"), 1.5)
