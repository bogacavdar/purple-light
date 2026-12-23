"""Ana menü logosu (web v48-b5 drawLogo + v294-title parıltısı) → art/ui/logo.png, logo_parilti.png (menü vurgusuyla boyanır), logo_kenar.png.
godot/ klasöründen: python tools/menu_logo.py"""
import numpy as np
from PIL import Image, ImageFilter
G = {'P': ['1111','1001','1001','1111','1000','1000','1000'], 'U': ['1001']*6+['1111'], 'R': ['1111','1001','1001','1111','1010','1001','1001'],
     'L': ['1000']*6+['1111'], 'E': ['1111','1000','1000','1110','1000','1000','1111'], 'I': ['111']+['010']*5+['111'],
     'G': ['1111','1000','1000','1011','1001','1001','1111'], 'H': ['1001']*3+['1111']+['1001']*3, 'T': ['11111']+['00100']*6}
YAZI, S = 'PURPLE LIGHT', 2
w = 1 + sum(3 if c == ' ' else len(G[c][0]) + 1 for c in YAZI)
W, H = (w + 2) * S, 11 * S
im = np.zeros((H, W, 4), float)
hx = lambda h: [int(h[i:i+2], 16) for i in (1, 3, 5)]
def rect(x, y, ww, hh, c, a=1.0):
    r = im[max(0, y):max(0, y+hh), max(0, x):max(0, x+ww)]
    r[..., :3] = r[..., :3] * (1 - a) + np.array(c) * a
    r[..., 3] = 255
cells, x = [], 1
for ch in YAZI:
    if ch == ' ':
        x += 3
        continue
    cells += [(x + k, r) for r in range(7) for k in range(len(G[ch][0])) if G[ch][r][k] == '1']
    x += len(G[ch][0]) + 1
def put(dx, dy, c):
    for cx, cy in cells:
        rect(int((cx+1+dx)*S), int((cy+1+dy)*S), S, S, hx(c))
for dx, dy in [(-.5,0),(.5,0),(0,-.5),(0,.5),(.5,1.5),(0,1.5),(1,1.5),(1,1)]:
    put(dx, dy, '#0a0618')
put(.5, 1, '#3a1a6a')
KAT = ['#f4e8ff','#e4ccff','#d4b0ff','#c597ff','#b47dff','#9a62f0','#7c48d8']
for cx, cy in cells:
    rect((cx+1)*S, (cy+1)*S, S, S, hx(KAT[cy]))
for cx, cy in cells:
    if cy == 0:
        rect((cx+1)*S, (cy+1)*S, S, 1, (255, 255, 255), .75)
logo = Image.fromarray(im.round().astype('uint8'), 'RGBA')
logo.save('art/ui/logo.png')
# parıltı: web'in üst üste üç drop-shadow'u, logo 1100 px genişken (1 logo pikseli = 9 ekran pikseli)
K, PAY = 4, 10
P = K * W / 1100.0
a = Image.new('L', ((W + 2*PAY) * K, (H + 2*PAY) * K))
a.paste(logo.getchannel('A').resize((W*K, H*K), 0), (PAY*K, PAY*K))
f = lambda A, s: np.asarray(Image.fromarray((A*255).round().astype('uint8')).filter(ImageFilter.GaussianBlur(s * P)), float) / 255
ust = lambda p, q: p + q * (1 - p)
a0 = np.asarray(a, float) / 255
beyaz = f(a0, 3) * .9
a1 = ust(a0, beyaz)
v1 = f(a1, 10) * .95
a2 = ust(a1, v1)
v2 = f(a2, 26) * .7
def yaz(A, renk, ad):
    o = np.zeros(A.shape + (4,), 'uint8')
    o[..., :3] = renk
    o[..., 3] = (A * 255).round()
    Image.fromarray(o, 'RGBA').save('art/ui/' + ad)
yaz(ust(v1, v2), (255, 255, 255), 'logo_parilti.png')
yaz(beyaz, (246, 232, 255), 'logo_kenar.png')
print(logo.size, a.size)
