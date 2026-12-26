"""Tam ekran anılar: ComfyUI çıktılarından art/ani_sahne/*.png, boyama maskeleri (*_m.png: bölüm × 50; 1 erkek saçı,
2 erkek üstü, 3 kadın saçı, 4 kadın üstü/elbisesi, 5 kadın gözü) ve data/ani_sahne.json. python tools/ani_hazirla.py teklif_klasörü anı_klasörü"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
K = sys.argv[1]; K2 = sys.argv[2]; os.makedirs('art/ani_sahne', exist_ok=True)
sys.path.insert(0, 'tools')
from ani_planlar import PL as ANI
from ani_maske import goz, maske

def lab(im):
    """OKLab × 100: iki rengin göze ne kadar ayrı geldiği"""
    a = np.asarray(im).astype(np.float32) / 255; a = np.where(a > .04045, ((a + .055) / 1.055) ** 2.4, a / 12.92)
    a = np.cbrt(a @ np.array([[.4122214708, .2119034982, .0883024619], [.5363325363, .6806995451, .2817188376], [.0514459929, .1073969566, .6299787005]]))
    return a @ np.array([[.2104542553, 1.9779984951, .0259040371], [.7936177850, -2.4285922050, .7827717662], [-.0040720468, .4505937099, -.8086757660]]) * 100

def az(im, n):
    """n renge iner → (resim, n renkli hâl, canlı hâl). MEDIANCUT geçişleri (gece göğü) korur ama kaktüsün yeşili, tişörtün sarısı gibi az yer kaplayan
    renkleri griye karıştırır; MAXCOVERAGE o renkleri tutar ama koyu geçişleri bozar. Yalnız rengi kayan yerler ikincisinden alınır."""
    t = im.quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
    u = im.quantize(256, method=Image.Quantize.MAXCOVERAGE, kmeans=2, dither=Image.Dither.NONE).convert('RGB')
    l = lab(im); dt, du = (np.sqrt(((l - lab(x)) ** 2).sum(-1)) for x in (t, u))
    yer = (dt > 1.6) & (du < dt); q = ndimage.binary_propagation((dt > 3.5) & yer, mask=yer, structure=np.ones((3, 3)))
    return Image.fromarray(np.where(q[..., None], np.asarray(u), np.asarray(t))), t, u

# kutular 768×432 ölçüsünde: bölüm → (x0, y0, x1, y1)
PL = [
 dict(ad='cay', src='t1_2', m={1:(284,238,324,277),2:(270,272,322,352),3:(306,250,357,325),4:(312,286,386,366)}, ay=[936,136,72], su=[885,545,90,120], bocek=[120,330,1300,400,26], fener=[842,672]),
 dict(ad='kadeh', src='t2_2', m={1:(315,122,402,198),2:(268,188,378,325),3:(440,145,582,300),4:(415,192,562,355)}, ay=[1132,110,86], su=[1095,312,60,80], bocek=[60,300,1400,420,24]),
 dict(ad='diz', src='t3_2', m={1:(245,130,325,192),2:(234,205,332,347),3:(418,38,572,212),4:(428,110,540,305)}, ay=[1174,112,66], su=[1015,612,240,60], bocek=[60,260,1400,480,26], yuzuk=[732,420,70], sure=4.5),
 dict(ad='yuzuk', src='t4_2', m={}, ay=[372,124,62], yuzuk=[786,448,150], bocek=[20,330,640,400,14]),
 dict(ad='cevap', src='t5_2', m={3:(222,18,748,432),4:(360,275,552,432),5:(380,148,488,182)}, ay=[432,126,88], su=[390,465,95,85], bocek=[20,330,1480,330,16]),
 dict(ad='sarilma', src='t6_2', m={1:(365,92,418,148),2:(355,132,428,277),3:(410,125,556,256),4:(412,178,552,348)}, ay=[846,218,200], su=[960,640,130,40], bocek=[40,300,1440,520,40]),
]
# elbise ve küçük saç bölümleri suya/kola taşmasın diye çokgen (resim pikseli)
COK = {
 ('cay', 4): [[(648,560),(680,578),(715,578),(720,605),(693,610),(692,650),(735,665),(770,675),(765,712),(720,730),(640,727),(618,695),(648,645)]],
 ('cay', 3): [[(640,503),(712,503),(708,545),(690,580),(670,620),(660,647),(620,642),(620,570)]],
 ('cay', 1): [[(560,470),(641,470),(641,555),(560,555)]],
 ('kadeh', 4): [[(905,440),(1000,440),(1050,590),(1112,680),(1112,706),(960,706),(835,680),(835,630),(915,560)]],
 ('diz', 4): [[(892,234),(977,222),(982,292),(971,367),(1006,443),(1070,570),(1029,603),(869,603),(871,408),(888,367),(878,333)]],
 ('sarilma', 4): [[(845,380),(910,368),(932,400),(927,470),(860,482),(835,440)],[(838,506),(925,506),(1000,560),(1099,614),(1096,636),(1070,661),(1000,678),(841,681)]],
}
cikti = []
for p in PL:
    im = Image.open(f"{K}/teklif_{p['src']}.png").convert('RGB')
    a = np.asarray(im).astype(float) / 255
    hsv = np.asarray(im.convert('HSV')).astype(float); h = hsv[..., 0] * 360 / 255; s = hsv[..., 1] / 255; v = hsv[..., 2] / 255
    lum = a @ [.3, .59, .11]
    kos = {1: ((h < 42) | (h > 345)) & (s > .33) & (v < .72) & ~((v > .6) & (s < .5)), 2: (h > 24) & (h < 58) & (s > .5) & (v > .25),
           3: ((h < 24) | (h > 335)) & (s > .56) & (v > .16), 4: (h > 168) & (h < 222) & (s > .14) & (v > .42), 5: ((h < 22) | (h > 335)) & (s > .42)}
    mask = np.zeros(h.shape, 'uint8'); ort = [0.5] * 5
    for b, (x0, y0, x1, y1) in p['m'].items():
        q = np.zeros(h.shape, bool); q[y0*2:y1*2, x0*2:x1*2] = kos[b][y0*2:y1*2, x0*2:x1*2]
        if (p['ad'], b) in COK:
            cm = Image.new('L', im.size); [ImageDraw.Draw(cm).polygon(k, fill=1) for k in COK[p['ad'], b]]
            q &= np.asarray(cm) > 0
        if b != 5:
            q = ndimage.binary_closing(q, iterations=2) & (kos[b] | (v < .9))
            l, n = ndimage.label(q, np.ones((3, 3))); boy = ndimage.sum(q, l, range(1, n + 1))
            q = np.isin(l, 1 + np.where(boy > max(60, boy.max() * .012))[0])
        q &= mask == 0
        mask[q] = b * 50; ort[b - 1] = round(float(lum[q].mean()) if q.any() else .5, 3)
    im, kiz_goz = goz(p['ad'], az(im, 256)[0]); im.save(f"art/ani_sahne/{p['ad']}.png", optimize=True)
    if kiz_goz.any(): mask[kiz_goz] = 250; ort[4] = round(float((np.asarray(im)[kiz_goz] @ [.3, .59, .11]).mean() / 255), 3)
    Image.fromarray(mask).convert('RGB').save(f"art/ani_sahne/{p['ad']}_m.png", optimize=True)
    cikti.append({k: w for k, w in p.items() if k not in ('m', 'src')} | {'ort': ort})
# yazılar: anlatımın ilk satırı "Kadehlerde"den ikiye bölünür
for p, r in zip(cikti, [['0a'], ['0b'], [], [1], [2], []]): p['satir'] = r
D = {'Çay kıyısında söz': {'bol': 'Kadehlerde', 'planlar': cikti}}
# planların hareketli ışıkları (ani_sahne.gd; resim pikseli)
ETKI = {
 'kolye_c': {'isik': [[315, 270, 190, '#ffd890'], [1310, 300, 190, '#ffd890']]},
 'yuzme_c': {'su': [560, 190, 260, 190]},
 'yuzme_b': {'su': [0, 480, 150, 280]},
 'kaktus_b': {'toz': 18},
 'kolye_a': {'yuzuk': [700, 600, 130]},
 'tavla_c': {'pay': 0.5, 'yazi': [{'t': 'LOSER', 'x': 786, 'y': 608, 's': 92, 'c': '#e02828'}]},
 'kahvalti_a': {'toz': 14, 'su': [1120, 430, 200, 150], 'isik': [[930, 180, 240, '#ffd890']]},
 'gul_b': {'isik': [[281, 120, 130, '#ffb050'], [1286, 120, 130, '#ffb050']]},
 'otogar_b': {'isik': [[768, 150, 420, '#ffd890']]},
 'mesaj_b': {'yazi': [{'t': 'Yarın yanıma', 'x': 880, 'y': 265, 's': 36, 'c': '#4a2c20', 'ince': 1}, {'t': 'sevgilim olarak', 'x': 866, 'y': 364, 's': 36, 'c': '#4a2c20', 'ince': 1}, {'t': 'gelir misin?', 'x': 892, 'y': 469, 's': 36, 'c': '#4a2c20', 'ince': 1}]},
 'sinif_a': {'toz': 22, 'isik': [[740, 590, 110, '#ffb050']], 'yazi': [{'t': 'İyi ki', 'x': 1385, 'y': 235, 's': 50, 'c': '#f0f4ea', 'ince': 1}, {'t': 'doğdun!', 'x': 1385, 'y': 300, 's': 50, 'c': '#f0f4ea', 'ince': 1}]},
 'sinif_b': {'toz': 18},
 'sinif_c': {'toz': 40},
 'voley_a': {'toz': 14},
 'voley_b': {'toz': 10},
 'voley_c': {'toz': 12},
 'voley_d': {'toz': 26, 'isik': [[660, 268, 260, '#ffb050']]},
 'konser_a': {'isik': [[700, 290, 150, '#ff60c0'], [850, 250, 180, '#ffb050'], [1000, 290, 150, '#60ffd0']]},
 'konser_b': {'toz': 20, 'isik': [[103, 82, 178, '#ffd890'], [809, 7, 206, '#ffd890'], [1536, 85, 178, '#ffd890']]},
 'konser_c': {'isik': [[470, 390, 200, '#ffb050']], 'bocek': [900, 420, 560, 300, 10]},
 'acikhava_a': {'isik': [[1010, 330, 330, '#e8d8ff']], 'bocek': [60, 480, 1400, 330, 18]},
 'acikhava_b': {'isik': [[510, 210, 340, '#ffe8b0']], 'bocek': [60, 440, 700, 300, 8]},
 'acikhava_c': {'isik': [[950, 500, 130, '#cfe0ff']], 'toz': 10},
 'acikhava_d': {'ay': [320, 108, 44], 'isik': [[824, 316, 110, '#ffd890'], [1494, 466, 200, '#ffb050']]},
 'maket_a': {'toz': 26},
 'maket_b': {'toz': 14},
 'maket_c': {'toz': 26, 'isik': [[469, 209, 280, '#ffc060']]},
 'mesaj_a': {'ay': [1198, 98, 36], 'isik': [[724, 368, 120, '#60d8ff'], [1380, 438, 190, '#ffb050']]},
 'mesaj_c': {'yaprak': 34, 'renk': '#ffb8d8'},
 'otogar_a': {'isik': [[84, 270, 130, '#ffb050'], [640, 265, 330, '#ffd890']]},
 'otogar_c': {'isik': [[244, 72, 110, '#ffb050'], [564, 72, 110, '#ffb050'], [936, 72, 110, '#ffb050'], [1320, 72, 110, '#ffb050']]},
 'semsiye_a': {'yagmur': 130},
 'semsiye_b': {'yagmur': 90, 'kuru': [0, 0, 620, 864], 'isik': [[477, 311, 260, '#ffb050'], [1061, 204, 110, '#ffd890']]},
 'semsiye_c': {'yagmur': 120, 'kuru': [490, 20, 690, 844]},
 'bisiklet_a': {'yaprak': 22, 'isik': [[800, 60, 380, '#ffc060']]},
 'bisiklet_b': {'yaprak': 24, 'isik': [[824, 288, 340, '#ff9040']]},
 'waffle_a': {'toz': 18},
 'waffle_b': {'isik': [[145, 75, 150, '#ffb050'], [770, 75, 150, '#ffb050'], [1394, 75, 150, '#ffb050']]},
 'waffle_c': {'toz': 14},
 'gul_a': {'toz': 12},
 'gul_c': {'toz': 10},
 'gul_d': {'isik': [[94, 60, 90, '#ffb050'], [808, 60, 90, '#ffb050'], [1240, 60, 90, '#ffb050']]},
 'bilet_a': {'isik': [[768, 430, 720, '#a0b8ff']]},
 'tavla_b': {'isik': [[40, 265, 200, '#ffb050'], [1496, 265, 200, '#ffb050']]},
 'kar_a': {'kar': 70, 'isik': [[140, 165, 210, '#ffb050'], [1430, 165, 210, '#ffb050']]},
 'kar_b': {'kar': 70, 'isik': [[277, 105, 210, '#ffb050']]},
 'kar_c': {'kar': 50, 'isik': [[142, 182, 210, '#ffb050']]},
 'kahvalti_b': {'su': [20, 190, 360, 170], 'toz': 12},
 'pasta_a': {'toz': 18},
 'pasta_b': {'toz': 14, 'isik': [[736, 308, 230, '#ffb050']]},
 'pasta_c': {'toz': 24, 'isik': [[330, 60, 260, '#ffd890']]},
 'sato_a': {'su': [720, 420, 150, 110]},
 'sato_b': {'yaprak': 14, 'renk': '#ffb8d8'},
 'sato_c': {'yaprak': 16, 'renk': '#fff0c0'},
 'burger_a': {'isik': [[60, 50, 150, '#ffb050'], [820, 40, 170, '#ffb050'], [1460, 90, 150, '#ffb050']]},
 'kaktus_a': {'toz': 24},
 'kaktus_c': {'isik': [[582, 180, 230, '#ffb050']]},
 'kolye_b': {'isik': [[170, 30, 110, '#ffd890'], [290, 30, 110, '#ffd890'], [800, 50, 110, '#ffd890'], [1325, 50, 110, '#ffd890']], 'bocek': [660, 120, 240, 300, 8]},
 'yuzme_a': {'su': [200, 250, 1100, 200]},
}
# boyama bölgeleri 192 renkli hâle göre ayarlandı; bu karelerde canlı hâl saçı ve kıyafeti daha eksiksiz bulur
TAM = ('kolye_c', 'kaktus_c', 'pasta_c', 'mesaj_c', 'yuzme_b', 'kahvalti_a', 'kahvalti_b', 'kar_b', 'kar_c', 'semsiye_b', 'semsiye_c', 'kaktus_a',
       'tavla_b', 'tavla_c', 'otogar_b', 'otogar_c', 'bisiklet_b', 'voley_a', 'voley_d', 'sinif_b')
for ad, planlar in ANI.items():
    if not all(os.path.exists(f'{K2}/ani_{a}.png') for a, _, _ in planlar): print('eksik:', ad); continue
    D[ad] = {'planlar': []}
    for a, satir, _ in planlar:
        # hepsi aynı 512×288 piksel ızgarasına iner, oyun üç kat büyütür
        im = Image.open(f'{K2}/ani_{a}.png').convert('RGB').resize((512, 288), Image.LANCZOS)
        im, t, u = az(im, 192)
        im, kiz_goz = goz(a, im)
        im.save(f'art/ani_sahne/{a}.png', optimize=True)
        D[ad]['planlar'].append({'ad': a, 'satir': satir, **ETKI.get(a, {})})
        m = maske(a, goz(a, u if a in TAM else t)[0])
        if m and kiz_goz.any():
            m[0][kiz_goz] = 5; m[1][4] = round(float((np.asarray(im)[kiz_goz] @ [.3, .59, .11]).mean() / 255), 3)
        if m:
            Image.fromarray(m[0] * 50).save(f'art/ani_sahne/{a}_m.png', optimize=True)
            D[ad]['planlar'][-1]['ort'] = m[1]
json.dump(D, open('data/ani_sahne.json', 'w', encoding='utf-8'), ensure_ascii=False)
