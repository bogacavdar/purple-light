# Grafik yenileme · nesne resmi: ComfyUI'nin mor (#ff00ff) zeminli resminden saydam, ayrıntılı piksel nesne üretir.
# Mor zemini ve mor taşmasını siler, nesneyi kırpar, hedef kutuya (genişlik × yükseklik, oranı koruyarak, tabana oturtarak)
# alan ortalamasıyla küçültür, en çok N renge indirir, saydamlığı keskinleştirir ve 1 piksellik koyu dış çizgi ekler.
# Çalıştır: python3 tools/nesne2x.py girdi.png çıktı.png GEN YUK [renk=32] [cizgi=1] [eski_resim]
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
W, H = int(sys.argv[3]), int(sys.argv[4])
N = int(sys.argv[5]) if len(sys.argv) > 5 else 32
CIZ = int(sys.argv[6]) if len(sys.argv) > 6 else 1
ESKI = sys.argv[7] if len(sys.argv) > 7 else ''   # verilirse renkler bu resmin renklerine yaklaştırılır (oyunun paleti)
a = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
# mor zemin: kırmızı ve mavi yüksek, yeşil düşük
mor = (r - g > 14) & (b - g > 14) & (np.abs(r - b) < 110)
ic = ~mor
ic = ndimage.binary_opening(ic, iterations=2)
lab, n = ndimage.label(ic)
if n > 1:
    boy = ndimage.sum(ic, lab, range(1, n + 1))
    ic = lab == (1 + int(np.argmax(boy)))
ic = ndimage.binary_fill_holes(ic)
# mor taşmasını kenarda azalt
kenar = ic & ~ndimage.binary_erosion(ic, iterations=3)
fazla = np.minimum(r, b) - g
d = np.clip(fazla * 0.5, 0, None) * kenar
a[..., 0] -= d; a[..., 2] -= d
ys, xs = np.where(ic)
y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
rgba = np.dstack([np.clip(a, 0, 255), ic.astype(np.float32) * 255])[y0:y1, x0:x1]
im = Image.fromarray(rgba.astype(np.uint8), 'RGBA')
k = min(W / im.width, H / im.height)
nw, nh = max(1, round(im.width * k)), max(1, round(im.height * k))
# önceden çarpılmış alfa ile küçült (kenarda mor kalmasın)
pm = np.asarray(im).astype(np.float32)
pm[..., :3] *= pm[..., 3:4] / 255
pim = Image.fromarray(pm.astype(np.uint8), 'RGBA').resize((nw, nh), Image.BOX)
q = np.asarray(pim).astype(np.float32)
al = q[..., 3]
rgb = np.where(al[..., None] > 0, q[..., :3] * 255 / np.maximum(al[..., None], 1), 0)
maske = al > 110
if ESKI:
    e = np.asarray(Image.open(ESKI).convert('RGBA')).astype(np.float32)
    # yalnız yeşil (yaprak) pikseller eski resmin yapraklarına yaklaştırılır; gövde, meyve ve çiçek kendi renginde kalır
    eo = (e[..., 3] > 128) & (e[..., 1] > e[..., 0] + 8)
    yb = maske & (rgb[..., 1] > rgb[..., 0] + 8)
    if eo.sum() > 20 and yb.sum() > 20:
        for c in range(3):
            v = rgb[..., c][yb]; ev = e[..., c][eo]
            yeni = (rgb[..., c] - v.mean()) / (v.std() + 1e-3) * (0.5 * v.std() + 0.5 * ev.std()) + ev.mean()
            rgb[..., c] = np.where(yb, yeni, rgb[..., c])
can = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB')
pal = can.quantize(colors=N, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
o = np.zeros((H, W, 4), np.uint8)
ox, oy = (W - nw) // 2, H - nh
o[oy:oy + nh, ox:ox + nw, :3] = np.asarray(pal)
o[oy:oy + nh, ox:ox + nw, 3] = maske * 255
if CIZ:
    m = o[..., 3] > 0
    dis = ndimage.binary_dilation(m) & ~m
    # dış çizgi: en yakın iç pikselin koyulaştırılmış rengi
    idx = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    yy, xx = idx
    koyu = (o[yy, xx, :3].astype(np.float32) * 0.35).astype(np.uint8)
    o[dis, :3] = koyu[dis]
    o[dis, 3] = 255
Image.fromarray(o, 'RGBA').save(out)
print(out, (W, H), 'içerik', (nw, nh))
