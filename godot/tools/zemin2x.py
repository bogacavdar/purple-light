# Grafik yenileme · zemin dokusu: ComfyUI'nin 1024 px resminden 256 px (8 karo × 32 px) dikişsiz, ayrıntılı piksel doku üretir.
# 1) alan ortalamasıyla 256'ya küçültür, 2) renkleri eski dokunun renklerine yaklaştırır (ortalama ve sapma, kanal kanal),
# 3) yarım kaydırıp dikiş yerlerini yumuşak bir artı maskesiyle kapatır (dikişsiz), 4) en çok N renge indirir.
# Çalıştır: python3 tools/zemin2x.py girdi.png art/zemin_K.png art/zemin2x_K.png [renk=40]
import sys
import numpy as np
from PIL import Image

src, eski, cikti = sys.argv[1], sys.argv[2], sys.argv[3]
N = int(sys.argv[4]) if len(sys.argv) > 4 else 40
im = Image.open(src).convert('RGB')
w = min(im.size)
im = im.crop((0, 0, w, w)).resize((256, 256), Image.BOX)
a = np.asarray(im).astype(np.float32)
e = np.asarray(Image.open(eski).convert('RGB')).astype(np.float32)
for c in range(3):
    m, s = a[..., c].mean(), a[..., c].std() + 1e-3
    a[..., c] = (a[..., c] - m) / s * (e[..., c].std() * 1.15 + 2) + e[..., c].mean()
a = np.clip(a, 0, 255)
# dikişsiz: yarım kaydırılmış kopya ile kenar bölgelerini karıştır
b = np.roll(np.roll(a, 128, 0), 128, 1)
y, x = np.mgrid[0:256, 0:256]
def kenar(v):
    d = np.minimum(v, 255 - v).astype(np.float32)
    return np.clip(d / 40.0, 0, 1)
wa = np.minimum(kenar(x), kenar(y))[..., None]   # merkezde 1 (asıl), kenarda 0 (kaydırılmış)
o = a * wa + b * (1 - wa)
out = Image.fromarray(o.astype(np.uint8)).quantize(colors=N, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
out.save(cikti)
print(cikti, out.size)
