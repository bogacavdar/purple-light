"""Tek bir ComfyUI canlı resminden (mor zemin, sağa bakar) oyunun 6 karelik şeridini üretir: 0 duruş, 1-4 yürüyüş, 5 hamle.
Piksel çizmez; resmi kırpar, küçültür, yürüyüş için bacak bölgesini kaydırır.
python tools/canli_kare.py girdi.png çıktı.png GENİŞLİK YÜKSEKLİK TÜR [doy=0.88] [sil=mor|pano|golge|kenar|yok]
tür: y yürüyen · u uçan (kanat) · s sürünen · d iki ayaklı. Yazdırır: fw fh ox oy top"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
gir, cik, W, H, tur = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
ek = dict(x.split('=') for x in sys.argv[6:] if '=' in x)
DOY, GENIS = float(ek.get('doy', 0.88)), ek.get('sil', '')      # renk canlılığı; sil=mor|pano|golge|kenar|yok
AC, ESIK, SERIT = float(ek.get('ac', 1)), float(ek.get('esik', 0.45)), float(ek.get('serit', 0.12))      # koyu resmi açma; ince bacaklar için düşük eşik

def kucult(p):
    """mor zemini kenardan başlayarak siler (mor tenli canlıya dokunmaz), alan ortalamasıyla küçültür, 24 renge indirir"""
    a = np.asarray(Image.open(p).convert('RGB')).astype(np.float32)
    zem = np.median(np.concatenate([a[:6].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)]), axis=0)
    uz = np.sqrt(((a - zem) ** 2).sum(-1))
    aday = uz < 95
    lab, n = ndimage.label(aday)
    kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    boy = ndimage.sum(aday, lab, range(1, n + 1))
    yakin = ndimage.mean(uz, lab, range(1, n + 1))
    dis = np.isin(lab, [k for k in range(1, n + 1) if k in kenar or (boy[k - 1] > 60 and yakin[k - 1] < 40)])
    ys, xs = np.where(~dis)
    kutu = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    if GENIS in ('pano', 'kenar') or GENIS == '' and (~dis)[kutu].mean() > 0.80:      # canlının arkasında açık renkli pano kalmış: dışarıdan başlayarak o da silinir
        acik = dis | ((a.min(-1) > 95) & (a[..., 0] > 190) & (a[..., 2] > 190))
        lab, n = ndimage.label(acik)
        kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        boy = ndimage.sum(acik, lab, range(1, n + 1))
        dis = np.isin(lab, [k for k in range(1, n + 1) if k in kenar or boy[k - 1] > 250 and GENIS != 'kenar'])
        dis = ndimage.binary_dilation(dis, iterations=1)
    if GENIS == 'mor': dis |= (a[..., 0] - a[..., 1] > 70) & (a[..., 2] - a[..., 1] > 70)      # moru olmayan resimde kalan mor kenar ve gölge
    if GENIS == 'golge':      # ayağın altındaki koyu mor gölge (yeşili hiç olmayan renk), yalnızca en alt şeritte
        alt = np.zeros_like(dis); alt[int(ys.max() - (ys.max() - ys.min()) * SERIT):] = True
        dis |= alt & (a[..., 1] < 16) & (a[..., 2] > 20)
    ic = ndimage.binary_opening(~dis, iterations=1)
    lab, n = ndimage.label(ndimage.binary_dilation(ic, iterations=4))
    if n > 1:
        boy = ndimage.sum(ic, lab, range(1, n + 1))
        ic &= np.isin(lab, [k + 1 for k in range(n) if boy[k] > boy.max() * 0.02])
    ys, xs = np.where(ic)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    a, ic = a[y0:y1, x0:x1], ic[y0:y1, x0:x1].astype(np.float32)
    k = min(W / a.shape[1], H / a.shape[0]); nw, nh = max(1, round(a.shape[1] * k)), max(1, round(a.shape[0] * k))
    kc = lambda q: np.asarray(Image.fromarray(q.astype(np.float32), 'F').resize((nw, nh), Image.BOX))
    al = kc(ic)
    rgb = np.dstack([kc(a[..., c] * ic) / np.maximum(al, 1e-3) for c in range(3)])
    rgb = 255 * (np.clip(rgb, 0, 255) / 255) ** (1 / AC)
    gri = rgb @ np.array([0.3, 0.59, 0.11]); rgb = gri[..., None] + (rgb - gri[..., None]) * DOY
    rgb = np.clip((rgb - 128) * 1.06 + 130, 0, 255).astype(np.uint8)
    rgb = np.asarray(Image.fromarray(rgb, 'RGB').quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'))
    return np.dstack([rgb, np.where(al > ESIK, 255, 0).astype(np.uint8)])

def cerceve(a):
    """tek koyu dış çizgi (oyunun öbür resimleri gibi)"""
    m = a[..., 3] > 0
    dis = ndimage.binary_dilation(m) & ~m
    a[dis] = (27, 20, 26, 255)
    return a

g = kucult(gir)
h, w = g.shape[:2]
PX, PU, HAVA = 4, 5, 9 if tur == 'u' else 0
FW, FH = w + PX * 2, h + PU + 3 + HAVA
def bos(): return np.zeros((FH, FW, 4), np.uint8)
def koy(o, a, x, y):
    for yy in range(a.shape[0]):
        for xx in range(a.shape[1]):
            if a[yy, xx, 3] and 0 <= y + yy < FH and 0 <= x + xx < FW: o[y + yy, x + xx] = a[yy, xx]

def yuru(f):
    """bacaklar çapraz ikişer: alt şeritte bağlı parçalar sırayla öne/arkaya kayar, kalkan ayak 1 piksel yükselir; gövde adımda 1 piksel iner kalkar"""
    o = bos(); b = max(3, round(h * (0.30 if tur == 'y' else 0.24)))
    govde, alt = g[:h - b], g[h - b:]
    zip_ = [0, -1, 0, -1][f]
    # bacaklar: alt şeridin en altında dolu sütun kümeleri
    dolu = alt[-max(2, b // 2):, :, 3].any(axis=0)
    kum = []; i = 0
    while i < w:
        if dolu[i]:
            j = i
            while j < w and dolu[j]: j += 1
            kum.append([i, j]); i = j
        else: i += 1
    if len(kum) == 1:      # bacağı görünmeyen (oturan, kısa bacaklı) canlı: gövde bölünmez, seker
        a2 = g if f % 2 else np.asarray(Image.fromarray(g).resize((w, h - 1), Image.NEAREST))
        koy(o, a2, PX, PU + h - a2.shape[0] - (1 if f % 2 else 0)); return o
    sinir = [0] + [(kum[n][1] + kum[n + 1][0]) // 2 for n in range(len(kum) - 1)] + [w]
    for n in range(len(kum)):
        faz = (f + (n % 2) * 2) % 4                      # 0 önde, 1 geçiş (havada), 2 arkada, 3 yerde geçiş
        dx, dy = [(2, 0), (1, -1), (-1, 0), (0, 0)][faz]
        parca = alt[:, sinir[n]:sinir[n + 1]]
        for yy in range(b):                              # üstte bitişik, aşağı indikçe kayar
            k = (yy + 1) / b
            koy(o, parca[yy:yy + 1], PX + sinir[n] + round(dx * k), PU + h - b + yy + (dy if yy > b // 3 else 0))
    koy(o, govde, PX, PU + zip_)
    if zip_: koy(o, govde[-1:], PX, PU + h - b - 1)
    return o

def esnet(sx, sy, dx=0):
    a = np.asarray(Image.fromarray(g).resize((max(1, round(w * sx)), max(1, round(h * sy))), Image.NEAREST))
    o = bos(); koy(o, a, PX + (w - a.shape[1]) // 2 + dx, PU + h - a.shape[0]); return o

def surun(f):
    o = bos()
    for x in range(w):
        dy = round(np.sin(x / 4.0 + f * np.pi / 2) * 0.9)
        koy(o, g[:, x:x + 1], PX + x, PU + dy)
    return o

def hamle():
    """öne atılma: üst yarı öne eğilir"""
    o = bos()
    for y in range(h):
        k = 1 - y / h
        koy(o, g[y:y + 1], PX + round(3 * k), PU + y + (1 if y < h * 0.7 else 0))
    return o

if tur == 'u':
    kare = [esnet(1, 1), esnet(1, .84), esnet(1.02, .66), esnet(1.02, .66), esnet(1, .84), esnet(1, 1, 2)]      # kanat çırpma
elif tur == 's': kare = [surun(0), surun(1), surun(2), surun(3), surun(0), hamle()]
else:
    d = bos(); koy(d, g, PX, PU)
    kare = [d] + [yuru(f) for f in range(4)] + [hamle()]
o = np.zeros((FH, FW * 6, 4), np.uint8)
for i, k in enumerate(kare): o[:, i * FW:(i + 1) * FW] = cerceve(k)
Image.fromarray(o).save(cik)
print(FW, FH, FW // 2, PU + h + HAVA, PU + h + HAVA - PU + 1)
