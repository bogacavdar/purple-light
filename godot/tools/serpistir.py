# Grafik yenileme · dikişsiz zemin dokusu, "serpiştirme" yöntemi: ComfyUI resmindeki öbekleri (ot öbeği, dalga çizgisi, kum
# kırışığı) taban renginden ayırıp kesip çıkarır, 256 px'lik düz bir tabana kenarlardan dolanarak (dikişsiz) serpiştirir.
# Taban rengi eski dokunun ortalaması (renkler eski karolarınki), öbeklerin tabana göre farkı korunur; taban da dikişsiz hafif desenli.
# Çalıştır: python3 tools/serpistir.py girdi.png art/zemin_K.png art/zemin2x_K.png [adet=34] [tohum=1] [olcek=0.25] [fark=1.0]
import sys, random
import numpy as np
from PIL import Image
from scipy import ndimage

src, eski, cikti = sys.argv[1], sys.argv[2], sys.argv[3]
ADET = int(sys.argv[4]) if len(sys.argv) > 4 else 34
random.seed(int(sys.argv[5]) if len(sys.argv) > 5 else 1)
OL = float(sys.argv[6]) if len(sys.argv) > 6 else 0.25
FK = float(sys.argv[7]) if len(sys.argv) > 7 else 1.0   # öbeklerin tabandan farkı bu kadarla çarpılır
im = Image.open(src).convert('RGB')
im = im.resize((round(im.width * OL), round(im.height * OL)), Image.BOX)
a = np.asarray(im).astype(np.float32)
taban = np.median(a.reshape(-1, 3), axis=0)
fark = np.abs(a - taban).sum(axis=2)
esik = max(18.0, np.percentile(fark, 70))
m = fark > esik
m = ndimage.binary_closing(m, iterations=1)
lab, n = ndimage.label(m)
parcalar = []
for i, sl in enumerate(ndimage.find_objects(lab)):
    if sl is None: continue
    h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
    alan = (lab[sl] == i + 1).sum()
    if alan < 12 or h > 60 or w > 60: continue
    if sl[0].start == 0 or sl[1].start == 0 or sl[0].stop == a.shape[0] or sl[1].stop == a.shape[1]: continue
    mk = lab[sl] == i + 1
    # kesik (düz kenarlı) öbekleri alma
    if max(mk[:, 0].sum(), mk[:, -1].sum()) > 0.55 * h or max(mk[0].sum(), mk[-1].sum()) > 0.7 * w: continue
    parcalar.append((a[sl] - taban, mk))
e = np.asarray(Image.open(eski).convert('RGB')).astype(np.float32)
et = np.median(e.reshape(-1, 3), axis=0)
S = 256
# dikişsiz hafif taban deseni: periyodik gürültü (kenarlardan dolanan bulanık rastgele)
g = np.random.RandomState(7).rand(S, S).astype(np.float32)
g = ndimage.gaussian_filter(g, 6, mode='wrap')
g = (g - g.mean()) / (g.std() + 1e-6)
o = np.zeros((S, S, 3), np.float32) + et
o += g[..., None] * 3.0
random.shuffle(parcalar)
sec = (parcalar * (ADET // max(1, len(parcalar)) + 1))[:ADET]
# yerleşim: ızgara + sapma (eşit dağılım, öbek üst üste binmesin)
k = int(np.ceil(np.sqrt(ADET)))
hucre = S / k
yerler = [((i % k + random.uniform(0.15, 0.85)) * hucre, (i // k + random.uniform(0.15, 0.85)) * hucre) for i in range(k * k)]
random.shuffle(yerler)
for (d, mk), (cx, cy) in zip(sec, yerler):
    h, w = mk.shape
    if random.random() < 0.5: d, mk = d[:, ::-1], mk[:, ::-1]
    x0, y0 = int(cx - w / 2), int(cy - h / 2)
    ys, xs = np.where(mk)
    o[(ys + y0) % S, (xs + x0) % S] = et + d[ys, xs] * FK
out = Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
out.save(cikti)
print(cikti, 'öbek', len(parcalar), 'serpilen', len(sec))
