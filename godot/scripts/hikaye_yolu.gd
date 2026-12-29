## Hikâye modu (belge: Oyun akışı › Hikâye modu). Öğreticinin yerine geçer; aynı kartı ve oku kullanır.
## ACT 1'in 21 anısı kendi sırasıyla gelir, yol gölün karşı kıyısında "Çay kıyısında söz" ile biter.
## Adımlar (_adimlar): konus kişiyle konuşma · topla malzeme · iz mor parıltı · git yere varma · ani sıradaki anı
## (gel = "yol": sonraki yere yürürken belirsiz bir anda · gel = "is": sonraki işi yaparken, el yarıda · uyku: göz kapanır, rüyada) ·
## yap tek seferlik iş · zar tavla · binis sandal. saat/hava o adımdan sonra da geçerlidir. adim kaydedilir.
extends "res://scripts/ogretici.gd"

const BATI := Vector2(2204, 1864)      # gölün sandala binilen kıyısı
const DOGU := Vector2(2490, 1868)      # karşı kıyı
const SU0 := Vector2(2272, 1870)
const SU1 := Vector2(2412, 1870)
const YOL_SN := 26.0
const SAAT_HIZ := 22.0                 # bölüm saati değişince saniyede geçen dakika

var S: Array = []
var adim := -1
var mesgul := false                    # bir adım biterken ikinci kez tetiklenmesin
var saat := 480.0
var parilti: Node2D
var sandal: Sprite2D
var fener: PointLight2D
var esli = null                        # yanında yürüyen kişi
var esli_yer := Vector2.ZERO
var perde: ColorRect
var otur: Button
var huzur := false                     # sözden sonraki gece: ekran sade kalır
var cadir: Sprite2D
var ic_ses: Label                      # yolculukta geçen düşünceler
var sefer := -1.0                      # sandal yolculuğunun ilerlemesi (0…1)

func kur(o) -> void:
	super.kur(o)
	kart_gec.queue_free()
	kart_gec = Button.new()            # ciz() görünürlüğünü değiştirir; bu yolda kartta yer almaz
	kart_gec.hide()
	S = _adimlar()
	parilti = Node2D.new()
	parilti.draw.connect(_parilti_ciz)
	parilti.visible = false
	o.nesneler.add_child(parilti)
	cadir = Sprite2D.new()          # Zümrüt'ün gölgelerin vurduğu çadırı
	cadir.texture = load("res://art/yapilar/yapi_deri_cadir.png")
	cadir.offset = Vector2(0, -cadir.texture.get_height() / 2.0)
	cadir.position = _y("witch") + Vector2(-44, -8)
	oyun.nesneler.add_child(cadir)
	oyun.esya_engel.append([cadir.position + Vector2(0, -6), Vector2(20, 8)])
	sandal = Sprite2D.new()
	sandal.texture = load("res://art/hikaye/sandal.png")
	sandal.position = SU0
	sandal.offset = Vector2(0, -sandal.texture.get_height() / 2.0)
	sandal.scale = Vector2.ONE * 0.5
	sandal.visible = false
	o.nesneler.add_child(sandal)
	fener = PointLight2D.new()
	fener.texture = o.mesale.isik.texture if o.mesale != null else null
	fener.color = Color(1.0, 0.75, 0.45)
	fener.texture_scale = 1.1
	fener.enabled = false
	sandal.add_child(fener)
	var kat := CanvasLayer.new()
	kat.layer = 7
	add_child(kat)
	perde = ColorRect.new(); perde.color = Color(0.02, 0.01, 0.05, 0.0); perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kat.add_child(perde)
	ic_ses = Label.new()
	ic_ses.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ic_ses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ic_ses.anchor_left = 0.1; ic_ses.anchor_right = 0.9; ic_ses.anchor_top = 0.8; ic_ses.anchor_bottom = 0.95
	ic_ses.add_theme_font_size_override("font_size", 22)
	ic_ses.add_theme_color_override("font_color", Color("#f8f0ff"))
	ic_ses.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.06, 0.9))
	ic_ses.add_theme_constant_override("outline_size", 6)
	ic_ses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_ses.modulate.a = 0.0
	kat.add_child(ic_ses)
	otur = Button.new(); otur.text = "Otur"
	otur.add_theme_font_size_override("font_size", 20)
	otur.custom_minimum_size = Vector2(150, 48)
	kat.add_child(otur)
	otur.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	otur.grow_horizontal = Control.GROW_DIRECTION_BOTH
	otur.visible = false
	otur.pressed.connect(_oturdu)

## göstergeler gizli mi: uyanıştan yolun sonuna ve sözden sonraki gece, sabaha ya da biriyle konuşana kadar
func sade() -> bool:
	return adim < S.size() or (huzur and (oyun.zaman.dk >= 1180.0 or oyun.zaman.dk < 360.0))

func acik() -> bool:
	return adim >= 0 and adim < S.size()

## oyuncunun şu an yaptığı adım: ansızın gelecek anı beklerken bir sonraki adımdır
func _su_an() -> Dictionary:
	return S[adim + 1] if S[adim].has("gel") else S[adim]

var gelis := {}                        # ansızın gelecek anının bu seferki zamanı

## ansızın gelen anının vakti mi (saniyede dört kez sorulur)
func _geldi_mi() -> bool:
	if gelis.is_empty(): gelis = {d = -1.0, oran = randf_range(0.35, 0.75), dur = 0.0, sinir = randf_range(5.0, 9.0), t = 0.0}
	gelis.t += 0.25
	if S[adim].gel == "is":
		if gerek().is_empty() or gelis.t > 120.0: return true
		var say := 0
		for x in _su_an().ist: say += mini(env.adet(x[0]), int(x[1]))
		var g: Dictionary = oyun.toplama.is_
		return say >= 1 and not g.is_empty() and g.t > g.sure * 0.4
	var d: float = hedef().distance_to(oyun.oyuncu.position)
	if gelis.d < 0.0: gelis.d = d
	gelis.dur = 0.0 if oyun.oyuncu.yuruyor else gelis.dur + 0.25
	return d < 60.0 or d <= gelis.d * gelis.oran or gelis.dur > gelis.sinir or gelis.t > 45.0

# ------------------------------------------------------------------ yer ve sözler
func _y(k: String) -> Vector2:
	for K in oyun.toplama_veri.kisiler:
		if K.k == k: return Vector2(K.x, K.y)
	return oyun.oyuncu.position

## istenen noktaya en yakın yürünebilir yer
func _bos(p: Vector2) -> Vector2:
	for i in 400:
		var a := i * 2.4
		var q := p + Vector2(cos(a), sin(a)) * sqrt(float(i)) * 7.0
		if oyun.tile_at(q) <= 2 and not oyun.engel(q, 7.0) and not _dolu(q): return q
	return p

func _soz(s: String) -> String:
	return oyun.ani.yazi(s)

func _adimlar() -> Array:
	var K := _y("ekin"); var Z := _y("witch"); var N := _y("market"); var B := _y("alp"); var D := _y("smith")
	return [
		# 1. Sabah
		{ad = "bogurtlen", t = "topla", kim = "ekin", ist = [["Böğürtlen", 3]], c = K, saat = 480.0, hava = "açık", b = "Kemal · Önce karnını doyur", y = "Kemal'in çalısından üç böğürtlen topla. Yanına gidince [b]F[/b]."},
		{ad = "kemal_sofra", t = "konus", kim = "ekin", al = [["Böğürtlen", 3]], b = "Kemal · Sofra", y = "Böğürtlenleri Kemal'e götür; birlikte yiyeceksiniz.", L = [
			["Otur şöyle. Üç tane toplamışsın: biri sana, biri bana…", "Üçüncüsü?"],
			["Üçüncüsü gelmeyene. Bu sofrada ona hep bir yer vardır, evlat.", "(Böğürtlenin tadı ağzına yayılıyor. Bir pasta… bir sınıf…)"]]},
		{ad = "ani_1", t = "ani"},
		{ad = "kemal_neydi", t = "konus", kim = "ekin", b = "Kemal · Neydi o?", y = "Gözlerin daldı. Kemal'e anlat.", L = [
			["Bir an buradan gittin. Ne gördün?", "Bir sınıf. O gülümsüyordu."],
			["Demek geri geliyorlar. Mor ışık onu aldı, sende kalan hatıraları da dağıttı; ada onları parça parça saklar.", "Hepsini bulabilir miyim?"],
			["Kuzeyde küçük bir göl var. Ay doğunca karşı kıyısında insan, kaybettiğini yanında duyar. Ben hiç geçemedim: sandal ister, cesaret ister.", "Bir sandal lazım."],
			["Dursun'da eski bir tane vardı. Ama kürekleri bizim kumsala vurmuştu. Git bak; kumda [b]mor parlayan[/b] ne görürsen eğil, al.", "Bakacağım"]]},
		# 2. Kıyı
		{ad = "iz_top", t = "iz", p = Vector2(1262, 4068), saat = 540.0, b = "Kumsal · Mor parıltılar (1/3)", y = "Kumsalda parlayan şeyi bul. Ok yolu gösteriyor.", L = [
			["Kuma gömülü, yarısı sönmüş bir top. Eline alınca içindeki hava bir iç çekiş gibi boşalıyor.", "Topu havaya at"]]},
		{ad = "ani_2", t = "ani", gel = "yol"},
		{ad = "iz_tahta", t = "iz", p = Vector2(1500, 4120), b = "Kumsal · Mor parıltılar (2/3)", y = "Doğuya doğru yürü. Orada bir şey daha parlıyor.", L = [
			["Bir geminin adını taşıyan kırık bir tahta. Harfler silinmiş; yalnızca bir kalp çizilmiş, içinde iki harf.", "Tahtayı kumun üstüne bırak"],
			["(Bu harfleri tanıyorsun. Biri senin.)", "Yürümeye devam et"]]},
		{ad = "iz_kurek", t = "iz", p = Vector2(1720, 4170), b = "Kumsal · Mor parıltılar (3/3)", y = "Kumsalın ucunda son bir parıltı var.", L = [
			["Dalgaların bıraktığı bir çift kürek! Birinin sapına renkli bir kumaş bileklik düğümlenmiş; üstünde silik bir yazı: [i]Yaz Konseri[/i].", "Bilekliği çöz"]]},
		{ad = "ani_3", t = "ani", gel = "yol"},
		{ad = "kemal_kurek", t = "konus", kim = "ekin", saat = 600.0, b = "Kemal · Kürekler", y = "Kürekleri Kemal'e göster.", L = [
			["Bizim gemininkiler bunlar… Kırk yıl sonra yine kıyıdalar.", "Kürekler bende kalsın mı?"],
			["Senindir. Saliha da bir kürek tutardı, inatçıydı. Şimdi [b]Zümrüt[/b]'e git: gece suda ışıksız olmaz, fener ondadır.", "Teşekkür ederim Kemal"]]},
		# 3. Ateş başı
		{ad = "zumrut_fener", t = "konus", kim = "witch", b = "Zümrüt · Fener", y = "Kuzeye, ormanın kıyısındaki Cadı Zümrüt'e git.", L = [
			["Kumsalın yeni misafiri! Ben [b]Zümrüt[/b]. Fener mi? Vereceğim; ama önce biraz otur, üşümüşsün.", "Ateşi ben yakayım"],
			["O zaman bana üç dal, üç yaprak. Ateş, onu yakanı tanır.", "Hemen getiriyorum"]]},
		{ad = "ates_topla", t = "topla", kim = "witch", ist = [["Dal", 3], ["Yaprak", 3]], c = Z, b = "Zümrüt · Ateş için", y = "Kazanın çevresinden topla."},
		{ad = "zumrut_ates", t = "konus", kim = "witch", al = [["Dal", 3], ["Yaprak", 3]], saat = 690.0, b = "Zümrüt · Ateşi yak", y = "Dalları ve yaprakları Zümrüt'e ver.", L = [
			["Bak, gölgeler çadırın bezine vurdu. Kardeşim Ayşen buna “perde” derdi. Kim boş yere otursa ona film anlatırdı.", "Bezdeki gölgeleri izle"]]},
		{ad = "ani_4", t = "ani"},
		{ad = "zumrut_ev", t = "konus", kim = "witch", b = "Zümrüt · Çırpıdan ev", y = "Zümrüt elinde küçük çırpılarla bekliyor.", L = [
			["Yanında boş bir yer kalmış, öyle mi? Boş yer kötü değildir. Birinin gelmesini istediğini gösterir.", "O da beni bekliyormuş"],
			["Şu artan çırpılara bak. Ayşen'le her kış bunlardan küçük bir ev yapardık. Ben duvarları tutarım, çatıyı sen koy. Titretme!", "Çatıyı yavaşça bırak"],
			["…Duruyor! İki kişi tutunca duruyor işte.", "(Ellerin bunu daha önce yapmıştı.)"]]},
		{ad = "ani_5", t = "ani"},
		# 4. Mektup
		{ad = "zumrut_mektup", t = "konus", kim = "witch", saat = 750.0, b = "Zümrüt · Fener", y = "Zümrüt feneri hazırladı.", L = [
			["Al fenerini. İçindeki ışık ateş böceklerinindir; üfleme, darılırlar.", "Sana ne borçluyum?"],
			["Bir mektup götür: [b]Nazlı[/b]'ya. Bir de sakın hemen dönme; cevabını bekle. Mektup yazmak kolaydır, cevabını beklemek zordur.", "Mektubu al"]]},
		{ad = "nazli_mektup", t = "konus", kim = "market", b = "Nazlı · Mektup", y = "Mektubu kuzeydoğudaki Pazarcı Nazlı'ya götür.", L = [
			["Zümrüt'ten mektup mu? Ver bakayım. Ben [b]Nazlı[/b].", "Cevabını bekleyeceğim"],
			["Bekle o zaman…\n\n. . .", "Bekle"],
			["Hâlâ yazıyorum…\n\n. . .", "(İçin içine sığmıyor. Bu bekleyişi tanıyorsun.)"]]},
		{ad = "ani_6", t = "ani"},
		{ad = "nazli_cevap", t = "konus", kim = "market", b = "Nazlı · Cevap", y = "Nazlı'nın cevabı hazır.", L = [
			["Cevabım tek satır: “Bu akşam gel, çay içelim.” Bu kadar beklediğine değdi mi?", "Değer. Hep değer."],
			["Yol ayrımındaki kutuya bırak; Zümrüt oradan alır. Giderken tabelaya da bak, dün gece mor mor parlıyordu.", "Bırakırım"]]},
		{ad = "iz_peron", t = "iz", p = N.lerp(Z, 0.4), b = "Yol ayrımı", y = "Cevabı yol ayrımına bırak. Orada bir parıltı var.", L = [
			["Eski bir tabela. Üstündeki yer adları silinmiş; altında tek bir kelime kalmış: [i]PERON[/i].", "Mektubu bırak, elini tabelaya koy"]]},
		{ad = "ani_7", t = "ani", gel = "yol"},
		# 5. Yağmur
		{ad = "nazli_yagmur", t = "konus", kim = "market", saat = 800.0, hava = "yağmur", b = "Nazlı · Yağmur!", y = "Yağmur bastırdı! Nazlı'nın tezgâhına koş!", L = [
			["Kumaşlarım! Hepsi ıslanacak! Koş, bana dört tane büyük yaprak bul!", "Koşuyorum!"]]},
		{ad = "yaprak_topla", t = "topla", kim = "market", ist = [["Yaprak", 4]], c = N, b = "Nazlı · Yağmur!", y = "Tezgâhın çevresinden dört yaprak topla."},
		{ad = "nazli_tezgah", t = "konus", kim = "market", al = [["Yaprak", 4]], b = "Nazlı · Tezgâhı ört", y = "Yaprakları Nazlı'ya yetiştir.", L = [
			["Şuraya, şuraya da! Oldu. Kumaşlar kuru… ama sen sırılsıklamsın!", "Önemli değil"],
			["Kendini hiç düşünmüyorsun. Gel, sen de altına gir; ikimiz de sığarız.", "(Yağmurun sesi. Aynı örtünün altında iki kişi…)"]]},
		{ad = "ani_8", t = "ani"},
		{ad = "nazli_ortu", t = "konus", kim = "market", saat = 850.0, hava = "açık", b = "Nazlı · Örtü", y = "Yağmur dindi. Nazlı sana bir şey vermek istiyor.", L = [
			["Bak, dindi bile. Bu kuru örtü senin. Suyun kıyısı serin olur; hem örtüyü tek kişilik katlamadım.", "Kaç kişilik katladın?"],
			["Güldürme beni. Haydi, [b]Börü[/b]'ye uğra; sağlam ip ondadır. Canı sıkılıyordur, biraz yürüt onu.", "Olur"]]},
		# 6. Yan yana
		{ad = "boru_ip", t = "konus", kim = "alp", b = "Börü · İp", y = "Doğudaki Savaşçı Börü'ye git.", L = [
			["Ben [b]Börü[/b]. İp mi? Var. Ama önce nöbet turumu bitireceğim. Tek başına tur çok uzun sürüyor.", "Birlikte yürüyelim"],
			["Yarış değil ha! Yan yana. Ağabeyim Kaan'la hep öyle yürürdük.", "Yan yana"]]},
		{ad = "yuru_1", t = "git", p = B + Vector2(250, -150), esli = "alp", b = "Börü'yle yan yana (1/4)", y = "Oku izle. Börü yanında yürüyor."},
		{ad = "yuru_2", t = "git", p = B + Vector2(400, 60), esli = "alp", b = "Börü'yle yan yana (2/4)", y = "Acele etme; ağır ağır.", balon = "Bu ağaçlar… iki yanda, upuzun…"},
		{ad = "yuru_3", t = "git", p = B + Vector2(210, 230), esli = "alp", b = "Börü'yle yan yana (3/4)", y = "Biraz daha."},
		{ad = "yuru_4", t = "git", p = B + Vector2(24, 20), esli = "alp", b = "Börü'yle yan yana (4/4)", y = "Tur bitiyor.", balon = "Bitmese keşke."},
		{ad = "boru_tur", t = "konus", kim = "alp", b = "Börü · Tur bitti", y = "Börü'yle konuş.", L = [
			["Bitti bile. Yan yana yürüyünce yol kısalıyor. Tuhaf, değil mi?", "Bir tur daha atalım mı?"]]},
		{ad = "ani_9", t = "ani"},
		{ad = "boru_ac", t = "konus", kim = "alp", saat = 900.0, b = "Börü · Karnım aç", y = "Börü bir şey söyleyecek.", L = [
			["Yine daldın gittin. İpi akşama hazırlarım. Karnım aç; Nazlı'dan bir tatlı kapıp gelsene.", "Nazlı'ya sorarım"]]},
		# 7. Sofra
		{ad = "nazli_tatli", t = "konus", kim = "market", b = "Nazlı · Tatlı", y = "Nazlı'dan Börü için tatlı iste.", L = [
			["Börü'ye tatlı mı? Yaparım! Bana dört çilek getir. Bir de iki gelincik: sofra çiçeksiz olmaz.", "Çilekler ve gelincikler"]]},
		{ad = "sofra_topla", t = "topla", kim = "market", ist = [["Çilek", 4], ["Gelincik", 2]], c = N, b = "Nazlı · Sofra", y = "Tezgâhın çevresinde bul."},
		{ad = "nazli_sofra", t = "konus", kim = "market", al = [["Çilek", 4], ["Gelincik", 2]], b = "Nazlı · Sofra kuruluyor", y = "Topladıklarını Nazlı'ya ver.", L = [
			["Mis gibi! Hamur sıcak, üstüne çilekleri dizdim. Yarısı senin, yarısı Börü'nün. Çilekleri sakın bitirme!", "Bir lokma al"]]},
		{ad = "ani_10", t = "ani"},
		{ad = "nazli_gelincik", t = "konus", kim = "market", b = "Nazlı · Gelincikler", y = "Gelincikler hâlâ masada.", L = [
			["Kendi kendine gülüyorsun. Burnunda da çikolata mı var, ne? Yok yok, şaka.", "Onunkinde vardı"],
			["Şu gelinciklerin haline bak; rüzgâr yaprağını dağıtmış. Eline bir peçete al da yenisini yap bari.", "Peçeteyi katla, bük, kıvır"]]},
		{ad = "ani_11", t = "ani", gel = "yol"},
		# 8. Zar
		{ad = "iz_kutu", t = "iz", p = N.lerp(B, 0.55), saat = 960.0, b = "Börü'ye giderken", y = "Yolda, otların arasında bir şey parlıyor.", L = [
			["Paslı bir teneke kutu. Kapağı sıkışmış; içinde bir şeyler hışırdıyor.", "Kapağı aç"],
			["Küçük kâğıtlar. Her birinin üstünde bir tarih. Biri hepsini tek tek saklamış.", "Birini eline al"]]},
		{ad = "ani_12", t = "ani", gel = "yol"},
		{ad = "boru_el", t = "konus", kim = "alp", b = "Börü · Bir el atalım", y = "Tatlıyı Börü'ye götür.", L = [
			["Tatlı! Sen iyi bir dostsun. Gel, bir el zar atalım. Söyleyeyim: bu adada beni kimse yenemez.", "Beni de kimse yenemez"]]},
		{ad = "zar", t = "zar", kim = "alp", b = "Börü · Zar", y = "Üç el. Börü'nün yanına otur."},
		{ad = "ani_13", t = "ani"},
		{ad = "boru_ipi", t = "konus", kim = "alp", saat = 1000.0, b = "Börü · İp", y = "Börü ipi getirdi.", L = [
			["Suratını asma! Kaybetmek de güzeldir, karşındaki gülüyorsa.", "O çok gülmüştü"],
			["Al ipini. Sandalı kıyıya iyi bağla; ama onu bulunca kendini bağlama, koş yanına. Ben bir kere kaçtım. Sen kaçma.", "Kaçmayacağım"],
			["[b]Dursun[/b] kuzeyde, ocağının başında. Selam söyle.", "Söylerim"]]},
		# 9. Ocak
		{ad = "dursun_sandal", t = "konus", kim = "smith", b = "Dursun · Eski sandal", y = "Kuzeydeki Demirci Dursun'a git.", L = [
			["Sandal mı? Babamındı. Yıllardır suya inmedi… Verirdim ama ocak söndü sönecek; tahtayı ısıtmadan bükemem.", "Ocağı yakarız"],
			["Üç çakmaktaşı getir. Soğuktur onlar, avucunu yakar gibi üşütür.", "Getiriyorum"]]},
		{ad = "ani_14", t = "ani", gel = "is"},
		{ad = "cakmak_topla", t = "topla", kim = "smith", ist = [["Çakmaktaşı", 3]], c = D, b = "Dursun · Ocak", y = "Demirhanenin çevresinden topla."},
		{ad = "dursun_ocak", t = "konus", kim = "smith", al = [["Çakmaktaşı", 3]], b = "Dursun · Ocak", y = "Taşları Dursun'a ver.", L = [
			["Şuna bak, biri kalp gibi çıkmış. Ocağa atmaya kıyamam bunu, sende kalsın.", "Taşı avucunda tut"],
			["Buz gibi, değil mi?", "(Buz gibi. Kar gibi. Avucunda, kalp biçiminde…)"]]},
		{ad = "dursun_cay", t = "konus", kim = "smith", saat = 1020.0, b = "Dursun · Çay", y = "Ocak yandı. Dursun çay koydu.", L = [
			["Ocak yandı. Tahta ısınana kadar çay içilir; bu işin kuralı budur. Buyur.", "Bardağı iki elinle tut"],
			["Babam suyun kıyısında içerdi. “Çay, suyu dinlerken güzeldir” derdi.", "(Suyun sesi. Sıcak poğaça kokusu…)"]]},
		{ad = "ani_15", t = "ani", uyku = true},
		# 10. Sandal
		{ad = "dursun_parca", t = "konus", kim = "smith", b = "Dursun · Son parçalar", y = "Tahta ısındı. Dursun'la konuş.", L = [
			["Tahta yumuşadı. Dört dal, üç lif: birini kaburga yaparız, öbürüyle dikeriz. Sonra bu sandal seni deniz olsa taşır.", "Toplayıp geliyorum"]]},
		{ad = "parca_topla", t = "topla", kim = "smith", ist = [["Dal", 4], ["Lif", 3]], c = D, b = "Dursun · Son parçalar", y = "Demirhanenin çevresinden topla."},
		{ad = "dursun_bitti", t = "konus", kim = "smith", al = [["Dal", 4], ["Lif", 3]], saat = 1060.0, b = "Dursun · Sandal", y = "Parçaları Dursun'a ver.", L = [
			["Tut şuradan. Çek… Bir daha… Oldu!", "Çok güzel oldu"],
			["Bak, babam burnuna bir bayrak dikeceğim yer bile bırakmış; küçükken bunu korsan gemisi sanırdım. Kemal de seni arıyordu. Elinde bir sepet, üstünde bir mum. Bugün ne günü ki?", "Kemal'e bakayım"]]},
		{ad = "kemal_sepet", t = "konus", kim = "ekin", yer = Vector2(-46, 30), b = "Kemal · Sepet", y = "Kemal sepetiyle Dursun'un yanına kadar gelmiş.", L = [
			["Buldum seni! Kıyıya vurduğun gün, yeniden doğduğun gündür dedim; küçük bir şey yaptım. Üfle bakalım.", "Mumu üfle"]]},
		{ad = "ani_16", t = "ani"},
		{ad = "dursun_bayrak", t = "konus", kim = "smith", b = "Dursun · Korsan gemisi", y = "Dursun sandalın bayrağını bitirdi.", L = [
			["Bayrağı da diktim! Bir uzaktan bak hele: göl, sandal, arkada tepeler. Resim gibi.", "Kıpırdama… böyle kalsın"]]},
		{ad = "ani_17", t = "ani"},
		{ad = "kemal_azik", t = "konus", kim = "ekin", yer = Vector2(-46, 30), saat = 1080.0, b = "Kemal · Yol azığı", y = "Yola çıkmadan Kemal'le konuş.", L = [
			["Sandalı göle indirdik bile. Yol azığın da bu: iki dilim ekmek. Ben birini yerim diye almıştım ama doydum…", "Yarısını sen ye"],
			["Hep böyle midir senin sofran? Yarısı birine kalır.", "Hep böyleydi"]]},
		{ad = "ani_18", t = "ani"},
		{ad = "kemal_veda", t = "konus", kim = "ekin", yer = Vector2(-46, 30), b = "Kemal · Veda", y = "Kemal gölün yolunu gösterecek.", L = [
			["Göl kuzeyde. Kürekler, fener, örtü, ip: herkesten bir parça götürüyorsun. Yalnız geçmiyorsun yani.", "Sen gelmiyor musun?"],
			["O kıyı bu gece senin. Git evlat. Onu bulursan… elini bırakma.", "Bırakmam"]]},
		# 11. Göle doğru
		{ad = "iz_kaktus", t = "iz", p = D.lerp(BATI, 0.4), saat = 1100.0, b = "Göl yolunda", y = "Hava kızarıyor. Kuzeye yürü; yolda bir parıltı var.", L = [
			["İki taşın arasında, minicik, dikenli, inatçı bir bitki. Kimse sulamamış. Yine de çiçek açmış.", "Çiçeğine dokun"]]},
		{ad = "ani_19", t = "ani", gel = "yol"},
		{ad = "iz_kolye", t = "iz", p = D.lerp(BATI, 0.82), saat = 1120.0, b = "Göl yolunda", y = "Göle az kaldı. Kıyıya yakın bir şey daha parlıyor.", L = [
			["Çimenlerin arasında ince bir zincir. Ucunda beş küçük lacivert kelebek.", "Kolyeyi avucuna al"]]},
		{ad = "ani_20", t = "ani"},
		# 12. Göl
		{ad = "binis", t = "binis", p = BATI, saat = 1140.0, b = "Göl", y = "Sandal seni bekliyor. Yanına git ve %s." % ("ona dokun" if DisplayServer.is_touchscreen_available() else "[b]F[/b]'ye bas"), L = [
			["Su karanlık ve serin. Sandal hafifçe sallanıyor; bir an korkuyorsun.", "“Bırakmam. Ben buradayım.”"]]},
		{ad = "ani_21", t = "ani"},
		{ad = "sefer", t = "sefer", saat = 1290.0, sus = true},
		{ad = "son", t = "son", saat = 1290.0, sus = true}]

# ------------------------------------------------------------------ yol
func basla() -> void:
	adim = 0
	_adima_gir()

func _adima_gir() -> void:
	mesgul = false
	if not acik():
		return
	gelis = {}
	var A: Dictionary = _su_an()
	var son := adim + (1 if S[adim].has("gel") else 0)
	for i in range(son, -1, -1):
		if S[i].has("saat"):
			saat = S[i].saat
			break
	for i in range(son, -1, -1):
		if S[i].has("hava"):
			oyun.hava.k = S[i].hava
			break
	parilti.visible = A.t == "iz"
	if A.t in ["iz", "git"]:
		A.p = _bos(A.p)
		parilti.position = A.p
	elif A.t == "topla":
		for x in A.ist: _koy(x[0], x[1], A.c)
	_esli_sec(str(A.get("esli", "")))
	var km = _kisi("ekin")
	if A.has("yer"): km.position = _bos(_y("smith") + A.yer)
	elif adim >= S.size() - 9 and km.position.distance_to(_kemal_ev()) > 40.0 and km.position.distance_to(oyun.oyuncu.position) > 300.0: km.position = _kemal_ev()
	sandal.visible = adim >= _sira_no("binis") - 6
	if A.get("sus", false): _sahne_kur(A.t)
	ciz()

func _sira_no(t_: String) -> int:
	for i in S.size():
		if S[i].t == t_: return i
	return -1

func _bitti_adim() -> void:
	for x in S[adim].get("al", []): env.eksilt(x[0], x[1])
	adim += 1
	_adima_gir()
	if acik() and S[adim].t != "sefer": oyun.kayit.kaydet("oto")

## bu adıma kadar kaç anı gelmiş olmalı
func _ani_sirasi() -> int:
	var n := 0
	for i in adim:
		if S[i].t == "ani": n += 1
	return n

func _ani_oyna() -> void:
	mesgul = true
	var a: Dictionary = oyun.ani._a1()[_ani_sirasi()]
	if oyun.ani.mems.has(a.n):
		_bitti_adim()
		return
	if S[adim].get("uyku", false):      # gözleri kapanır, anı rüyada gelir, sonra uyanır
		oyun.oyuncu.kilit = true
		var tw := create_tween()
		tw.tween_interval(0.8)
		tw.tween_property(perde, "color:a", 1.0, 1.8)
		tw.tween_callback(func():
			oyun.ani.mems[a.n] = true
			oyun.ani.tur[a.n] = "sleep"
			oyun.ani._ac(int(a.i), false, func():
				_bitti_adim()
				create_tween().tween_property(perde, "color:a", 0.0, 1.8)))
		return
	oyun.ani.mems[a.n] = true
	if S[adim].has("gel"): oyun.ani.tur[a.n] = "is" if S[adim].gel == "is" else "an"
	oyun.ani._ac(int(a.i), false, _bitti_adim)

## yola anının yeri değiştiyse eski kayıtta atlanmış anı kalabilir: ilk eksik anıya dönülür
func _eksige_don() -> void:
	var L: Array = oyun.ani._a1()
	var n := 0
	for i in adim:
		if S[i].t != "ani": continue
		if not oyun.ani.mems.has(L[n].n):
			adim = i
			return
		n += 1

## konuşma dizisi: her satır [söz, cevap]; son cevap adımı bitirir. Yarıda kapatılırsa adım durur, yeniden konuşulur.
func _dizi(kim: String, L: Array, i := 0) -> void:
	soyle(kim, _soz(L[i][0]), [{t = _soz(L[i][1]), pri = true, kapat = true, f = func():
		if i + 1 < L.size(): _dizi(kim, L, i + 1)
		elif acik():
			mesgul = true
			_bitti_adim()}])

## F: yol üstündeki iş her şeyden önce gelir (toplama.gd)
func once_f() -> bool:
	if not acik() or mesgul: return false
	var A: Dictionary = S[adim]
	var P: Vector2 = oyun.oyuncu.position
	match A.t:
		"iz", "binis":
			if P.distance_to(A.p) < 26.0:
				_dizi("", A.L)
				return true
		"konus", "zar":
			var n = _kisi(A.kim)
			if n != null and P.distance_to(n.position) < 30.0:
				if A.t == "zar": _zar(0)
				else: _dizi(A.kim, A.L)
				return true
	return false

## tıklanan / dokunulan parıltı ya da sandal (kontrol.gd): oraya yürünür, varınca F'nin işi yapılır
func tik_hedef(w: Vector2) -> Vector2:
	if not acik() or mesgul or not S[adim].t in ["iz", "binis"]: return Vector2.INF
	var p: Vector2 = S[adim].p
	if p.distance_to(w) < 20.0 or (S[adim].t == "binis" and SU0.distance_to(w) < 50.0): return p
	return Vector2.INF

## yanına gelince beliren ipucu (istem.gd)
func istem() -> String:
	if not acik() or mesgul or not S[adim].t in ["iz", "binis"]: return ""
	if oyun.oyuncu.position.distance_to(S[adim].p) >= 26.0: return ""
	return "Sandala bin" if S[adim].t == "binis" else "Eğil, bak"

const BOS := {"ekin": "Acele etme evlat. Ada seni bekler.", "witch": "Kazanım kaynıyor, kulağım sende. Yolun açık olsun.", "market": "Tezgâhım hep burada, uğra yine.",
	"alp": "Nöbetteyim. Bir şey olursa seslen.", "smith": "Örs soğumadan işime bakayım.", "durmus": "Ağabeyime sor; bugün ocak onda."}
func konus(k: String) -> bool:
	if not acik():
		huzur = false
		return false
	if once_f(): return true
	if not BOS.has(k): return false
	soyle(k, BOS[k], [{t = "Tamam", pri = true, kapat = true}])
	return true

## Tavla: üç el, hep Börü kazanır
func _zar(el: int) -> void:
	if el >= 3:
		soyle("alp", "Üç el üst üste! Son elde bir de [b]mars[/b]! Kimse yenemez diyordun, ha?", [{t = "(Bunu biri daha söylemişti.)", pri = true, kapat = true, f = func():
			mesgul = true
			_bitti_adim()}])
		return
	var a := randi_range(1, 4); var b := randi_range(1, 4)
	var c := randi_range(5, 6)
	var r: String = ["Hah! Isınıyordum daha.", "Yine ben! Zarlar beni seviyor.", "Düşeş! Seyret şimdi."][el]
	soyle("alp", "%d. el. Zarlar elinde, avucunda sallıyorsun…" % (el + 1), [{t = "Zar at", pri = true, kapat = true, f = func():
		if oyun.ses != null: oyun.ses.cal("pop")
		soyle("alp", "Sen: [b]%d – %d[/b]\nBörü: [b]%d – %d[/b]\n\n%s" % [a, b, 6 if el == 2 else c, 6 if el == 2 else c - 1, r], [{t = "Bir daha!" if el < 2 else "Olamaz", pri = true, kapat = true, f = _zar.bind(el + 1)}])}])

# ------------------------------------------------------------------ öğreticinin bağlandığı yerler
func gerek() -> Array:
	if not acik() or _su_an().t != "topla": return []
	var L := []
	for x in _su_an().ist:
		if env.adet(x[0]) < int(x[1]): L.append(x[0])
	return L

func hedef() -> Vector2:
	if not acik() or S[adim].get("sus", false): return Vector2.INF
	var A: Dictionary = _su_an()
	if A.t == "topla":
		var need := gerek()
		var bd := 1e9
		var p := Vector2.INF
		for d in oyun.dugumler:
			if d.canli and need.has(d.ad):
				var dd: float = d.position.distance_to(oyun.oyuncu.position)
				if dd < bd:
					bd = dd
					p = d.position
		return p
	if A.has("p"): return A.p
	if A.has("kim"): return _kisi(A.kim).position
	return Vector2.INF

func _kart() -> Array:
	if not acik() or not _su_an().has("b"): return []
	var A: Dictionary = _su_an()
	var y: String = A.y
	if A.t == "topla":
		var L := []
		for x in A.ist: L.append("%s %d/%d" % [x[0], mini(env.adet(x[0]), int(x[1])), int(x[1])])
		y += "\n[b]%s[/b]" % " · ".join(L)
	return [str(A.get("kim", A.get("esli", ""))), A.b, y]

func ciz() -> void:
	tz = 1 if acik() else 0     # öğreticinin kartı tz'ye bakar
	super.ciz()

func yedi(_n: String) -> void: pass
func ogrendi(_r: String) -> void: pass
func yapti(_r: String) -> void: pass
func satti(_a: Array) -> void: pass
func dovuldu(_r: String) -> void: pass
func gec() -> void: pass

## Kayıt adımın adını tutar: araya adım girse de eski kayıt doğru sahneden sürer. Adımların adı bir daha değişmez, yeni adıma yeni ad verilir.
## 5.57'ye kadar kayıtta sıra numarası vardı; o numaralar bu donmuş sıradan çevrilir (liste uzatılmaz, sırası değiştirilmez).
const SIRA_557 := [
	"bogurtlen", "kemal_sofra", "ani_1", "kemal_neydi", "iz_top", "ani_2", "iz_tahta", "iz_kurek", "ani_3", "kemal_kurek",
	"zumrut_fener", "ates_topla", "zumrut_ates", "ani_4", "zumrut_ev", "ani_5", "zumrut_mektup", "nazli_mektup", "ani_6", "nazli_cevap",
	"iz_peron", "ani_7", "nazli_yagmur", "yaprak_topla", "nazli_tezgah", "ani_8", "nazli_ortu", "boru_ip", "yuru_1", "yuru_2",
	"yuru_3", "yuru_4", "boru_tur", "ani_9", "boru_ac", "nazli_tatli", "sofra_topla", "nazli_sofra", "ani_10", "nazli_gelincik",
	"ani_11", "iz_kutu", "ani_12", "boru_el", "zar", "ani_13", "boru_ipi", "dursun_sandal", "cakmak_topla", "dursun_ocak",
	"ani_14", "dursun_cay", "ani_15", "dursun_parca", "parca_topla", "dursun_bitti", "kemal_sepet", "ani_16", "dursun_bayrak", "ani_17",
	"kemal_azik", "ani_18", "kemal_veda", "iz_kaktus", "ani_19", "iz_kolye", "ani_20", "binis", "ani_21", "sefer",
	"son"]

func kayit() -> Dictionary:
	if adim < 0: return {hikaye = ""}
	return {hikaye = str(S[adim].ad) if adim < S.size() else "bitti", sira = adim}

func yukle(d: Dictionary) -> void:
	adim = _adim_bul(d)
	_yuklendi.call_deferred()

func _adim_bul(d: Dictionary) -> int:
	var k = d.get("hikaye", "")
	if not k is String:
		var n := int(k)
		if n < 0: return -1
		if n >= SIRA_557.size(): return S.size()
		k = SIRA_557[n]
	if k == "": return -1
	if k == "bitti": return S.size()
	for i in S.size():
		if S[i].ad == k: return i
	return clampi(int(d.get("sira", 0)), 0, S.size() - 1)      # adım kaldırılmışsa en yakın yer

func _yuklendi() -> void:
	if acik():
		_eksige_don()
		if S[adim].t == "sefer": oyun.oyuncu.position = BATI
		oyun.zaman.dk = saat
		_adima_gir()
		oyun.zaman.dk = saat if S[adim].t != "sefer" else 1140.0      # yolculuk akşamüstü başlar, gece biter

# ------------------------------------------------------------------ her an
func _process(dt: float) -> void:
	if not acik():
		kart.visible = false
		return
	t += dt
	if parla > 0.0:
		parla -= dt
		kart_baslik.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.6, 1.2), absf(sin(parla * 6.0))) if parla > 0.0 else Color.WHITE
	if not oyun.zaman.durdu(): oyun.zaman.dk = move_toward(oyun.zaman.dk, saat, (SAAT_HIZ if sefer < 0.0 else 150.0 / (YOL_SN * 0.8)) * dt)
	if parilti.visible:
		parilti.queue_redraw()
		if randf() < 0.08: oyun.parca(parilti.position + Vector2(randf_range(-6, 6), -4), Vector2(0, -14), 0.8, Color(0.78, 0.59, 1, 0.8))
	_esli_yuru(dt)
	_sefer_yuru(dt)
	if fener.enabled:      # kıyının yanında kısılır: kum ve çimen beyazlamaz
		var kiyi := 1.0 if sefer < 0.0 else 1.0 - smoothstep(0.0, 0.25, sefer) + smoothstep(0.6, 0.95, sefer)
		fener.energy = (0.9 + 0.1 * sin(t * 7.0)) * (0.25 + 0.75 * oyun.zaman.isik_gucu()) * (1.0 - 0.4 * kiyi)
	if fmod(t, 0.25) >= dt or mesgul: return
	var A: Dictionary = S[adim]
	var P: Vector2 = oyun.oyuncu.position
	match A.t:
		"ani":
			if oyun.ani.cur == null and oyun.ani._bos() and (not A.has("gel") or _geldi_mi()): _ani_oyna()
			elif A.get("gel", "") == "is" and fmod(t, 3.0) < 0.3:
				for x in _su_an().ist: _koy(x[0], x[1], _su_an().c)
		"topla":
			if gerek().is_empty():
				mesgul = true
				_bitti_adim()
				return
			var eksik := false      # toplanan bir şey başka yere gittiyse yenisi çıkar
			for x in A.ist: eksik = eksik or _eksik(x[0], x[1], A.c) > 0
			if eksik and fmod(t, 3.0) < 0.3:
				for x in A.ist: _koy(x[0], x[1], A.c)
		"git":
			if P.distance_to(A.p) < 34.0:
				if A.has("balon"): oyun.balon(A.balon, 3.2)
				mesgul = true
				_bitti_adim()
				return
	ciz()

func _parilti_ciz() -> void:
	var n := 0.5 + 0.5 * sin(t * 3.0)
	for i in 3: parilti.draw_circle(Vector2(0, -4), 9.0 - i * 2.6 + n * 1.5, Color(0.72, 0.5, 1.0, 0.16 + i * 0.1))
	parilti.draw_circle(Vector2(0, -4), 1.6 + n * 0.6, Color(1, 0.95, 1))

# ------------------------------------------------------------------ yanında yürüyen
func _esli_sec(k: String) -> void:
	if k == "":
		if esli != null: esli.position = esli_yer
		esli = null
	elif esli == null:
		esli = _kisi(k)
		esli_yer = _y(k)

func _esli_yuru(dt: float) -> void:
	if esli == null or oyun.konusma.visible: return
	var h: Vector2 = oyun.oyuncu.position + Vector2(20, 1)
	if oyun.engel(h, 4.0): h = oyun.oyuncu.position + Vector2(-20, 1)
	if oyun.engel(h, 4.0): h = oyun.oyuncu.position + Vector2(0, -16)
	esli.position = esli.position.move_toward(h, 118.0 * dt)

# ------------------------------------------------------------------ göl: sandal, karşı kıyı, söz
const DUSUNCE := [[0.08, "Su ne kadar sessiz…"], [0.34, "Kemal'in küreği. Zümrüt'ün feneri. Nazlı'nın örtüsü. Börü'nün ipi."], [0.62, "Hepsini hatırlıyorum artık."], [0.84, "Bir tek o gece kaldı."]]
var dusunce := 0

func _sahne_kur(tur: String) -> void:
	oyun.hud.visible = false
	oyun.oyuncu.kilit = true
	oyun.zaman.dk = maxf(oyun.zaman.dk, 1140.0)
	sandal.visible = true
	fener.enabled = true
	if fener.texture == null: fener.texture = oyun.mesale.isik.texture
	fener.position = Vector2(sandal.texture.get_width() * 0.47, -sandal.texture.get_height() * 0.68)
	if tur == "sefer":
		sefer = 0.0
		dusunce = 0
		sandal.position = SU0
	else:
		sandal.position = SU1
		oyun.oyuncu.position = _bos(DOGU)
		oyun.oyuncu.bak(Vector2(0, 1))
		_otur_sor()
	oyun.oyuncu.queue_redraw()

func _sefer_yuru(dt: float) -> void:
	if sefer < 0.0 or get_tree().paused: return
	sefer += dt / YOL_SN
	var k := smoothstep(0.0, 1.0, clampf(sefer, 0.0, 1.0))
	sandal.position = SU0.lerp(SU1, k) + Vector2(0, sin(t * 1.7) * 1.2)
	sandal.rotation = sin(t * 1.3) * 0.02
	oyun.oyuncu.position = sandal.position + Vector2(-3, -6)      # ayak ucu teknenin altından taşmasın
	oyun.oyuncu.bak(Vector2(1, 0))
	if randf() < 0.12: oyun.parca(sandal.position + Vector2(-26, randf_range(-2, 3)), Vector2(-6, 0), 1.2, Color(0.75, 0.9, 1.0, 0.5))
	if dusunce < DUSUNCE.size() and sefer >= DUSUNCE[dusunce][0]:
		ic_ses.text = DUSUNCE[dusunce][1]
		var tw := create_tween()
		tw.tween_property(ic_ses, "modulate:a", 1.0, 0.8)
		tw.tween_interval(2.8)
		tw.tween_property(ic_ses, "modulate:a", 0.0, 0.8)
		dusunce += 1
	if sefer >= 1.0:
		sefer = -1.0
		mesgul = true
		_bitti_adim()

func _otur_sor() -> void:
	await get_tree().create_timer(1.6).timeout
	otur.visible = true

## "Otur" klavyeyle de basılır: F (kolda A), Enter, Boşluk
func _input(e: InputEvent) -> void:
	if not otur.visible or e.is_echo() or not e.is_pressed(): return
	if e.is_action_pressed("topla") or (e is InputEventKey and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
		get_viewport().set_input_as_handled()
		_oturdu()

func _oturdu() -> void:
	if not otur.visible: return
	otur.visible = false
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(perde, "color:a", 1.0, 2.0)
	tw.tween_interval(0.8)
	tw.tween_callback(func():
		oyun.ani.mems.erase(oyun.ani.PROP)     # yarıda kapanan oyun açılınca söz baştan oynar
		oyun.ani.teklif_once(_soz_sonrasi))

## ACT 2'ye geçilmez: ikisinin ay ışığında oturduğu resim, oyuncu kapatana dek durur
func _soz_sonrasi() -> void:
	oyun.ani.tam.bekle(oyun.ani.PROP, 0, _ada_gece)

func _ada_gece() -> void:
	adim = S.size()
	huzur = true
	oyun.env.tokluk = 100.0
	ciz()
	perde.color.a = 0.0
	fener.enabled = false
	oyun.hud.visible = true
	oyun.oyuncu.kilit = false
	oyun.gorev.yenile()
	oyun.kayit.kaydet("oto")
