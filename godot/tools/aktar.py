# En güncel oyunu D:\Oyunlarım\Purple Light klasörüne aktarır (Boğaç, 23 Aralık 2026: "en güncel hali her zaman burda olmalı").
# Windows oyununu çıkarıp penceresiz açılışını dener, kaynağı kopyalar. Yayınlamaz, commit atmaz.
# Hedefte aktarımdan sonra elle değişmiş dosya varsa üstüne yazmaz, adını yazar.  Çalıştır: python tools/aktar.py [exe | kopya]  (exe: yalnız Windows oyunu çıkar; kopya: hazır oyunla yalnız kopyala)
import os, sys, json, shutil, subprocess, datetime, re
sys.stdout.reconfigure(encoding='utf8')
GODOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); KOK = os.path.dirname(GODOT); GEL = os.path.dirname(KOK)
HEDEF = r'D:\Oyunlarım\Purple Light'; KALIP = 'D:/Araclar/Android/sablon_win/windows_release_x86_64.exe'
ENV = dict(os.environ, PYTHONUTF8='1')
j = os.path.join
GIZLI = subprocess.STARTUPINFO(); GIZLI.dwFlags = subprocess.STARTF_USESHOWWINDOW; GIZLI.wShowWindow = 0
def kos(*a, **k): return subprocess.run(a, env=ENV, startupinfo=GIZLI, capture_output=True, text=True, encoding='utf8', errors='replace', **k)

# 1) belge: güncel aslı main dalındadır (proje/tools/belge/yayinla.sh üretir)
WEB = j(GEL, 'purple-light')
BELGE = [(j(WEB, a), 'Belgeler/' + b) for a, b in [('belge.html', 'Tasarim_belgesi.html'), ('belge.pdf', 'Tasarim_belgesi.pdf'), ('GUNCELLEME_NOTLARI.html', 'GUNCELLEME_NOTLARI.html'), ('GUNCELLEME_NOTLARI.pdf', 'GUNCELLEME_NOTLARI.pdf')]] + [(j(WEB, 'CLAUDE.md'), 'Notlar/CLAUDE.md'), (j(WEB, 'CLAUDE_CODE_GECIS.md'), 'Notlar/CLAUDE_CODE_GECIS.md'), (j(WEB, 'proje', 'DEVAM_NOTU.md'), 'Notlar/DEVAM_NOTU.md')]

# 2) Windows oyunu: kalıp yolu yalnızca dışa aktarırken ayara yazılır
cfg = j(GODOT, 'export_presets.cfg'); asil = open(cfg, encoding='utf8', newline='').read()
win = j(GEL, 'windows_son'); os.makedirs(win, exist_ok=True); exe = j(win, 'PurpleLight.exe')
if 'kopya' not in sys.argv:
    i = asil.index('name="Windows"'); a = 'custom_template/release=""'; assert a in asil[i:]
    try:
        open(cfg, 'w', encoding='utf8', newline='').write(asil[:i] + asil[i:].replace(a, 'custom_template/release="%s"' % KALIP, 1))
        r = kos('powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', j(GEL, 'godot_gizli.ps1'), '--headless', '--export-release', 'Windows', exe, cwd=GODOT)
    finally:
        open(cfg, 'w', encoding='utf8', newline='').write(asil)
    t = datetime.datetime.now().timestamp()
    assert os.path.exists(exe) and t - os.path.getmtime(exe) < 600, r.stdout[-1500:]
    e2 = dict(ENV, APPDATA=j(win, 'deneme')); os.makedirs(e2['APPDATA'], exist_ok=True)
    r = subprocess.run([exe, '--headless', '--quit-after', '300'], env=e2, startupinfo=GIZLI, capture_output=True, text=True, encoding='utf8', errors='replace', timeout=120)
    assert r.returncode == 0 and 'SCRIPT ERROR' not in r.stdout + r.stderr, (r.returncode, (r.stdout + r.stderr)[-1500:])
    print('oyun tamam', os.path.getsize(exe) // 2**20, 'MB, açılış denendi', flush=True)

if 'exe' in sys.argv: sys.exit()

SURUM = re.search(r'const SURUM := "([^"]+)"', open(j(GODOT, 'scripts', 'oyun.gd'), encoding='utf8').read()).group(1)
# 3) aktarılacaklar: (kaynak, hedefteki yol)
L = [(exe, 'Oyun (Windows)/PurpleLight.exe'), (j(win, 'PurpleLight.ico'), 'Oyun (Windows)/PurpleLight.ico')] + BELGE
for kok, ad in [(KOK, 'Kaynak/pl-godot'), (j(GEL, 'purple-light'), 'Kaynak/purple-light (web)'), (j(GEL, 'ani_ham'), 'Ham çizimler/anilar'), (j(GEL, 'model_ham'), 'Ham çizimler/modeller')]:
    for k, dl, fl in os.walk(kok):
        dl[:] = [x for x in dl if x not in ('.git', '.godot', 'build', '__pycache__', '.claude')]
        for f in fl:
            if f != '.git': L.append((j(k, f), ad + '/' + os.path.relpath(j(k, f), kok).replace('\\', '/')))
for f in ('godot_gizli.ps1', 'onizle.sh', 'not_dn.md', 'not_gn.md'): L.append((j(GEL, f), 'Araçlar/' + f))
ES = j(GEL, 'aktarilan.json'); eski = json.load(open(ES, encoding='utf8')) if os.path.exists(ES) else {}
# ilk aktarımda 5.56 paketleri silinmez, ayrı klasöre alınır
if not eski:
    o = j(HEDEF, 'Önceki sürüm (5.56)')
    for p in ['Oyun (Windows)/PurpleLight_Windows_5.56.zip', 'Kaynak/PurpleLight_depo_main.zip', 'Kaynak/PurpleLight_depo_godot.zip', 'Belgeler/Tasarim_belgesi.html', 'Belgeler/Tasarim_belgesi.pdf', 'Belgeler/GUNCELLEME_NOTLARI.html', 'Belgeler/GUNCELLEME_NOTLARI.pdf', 'Notlar/CLAUDE.md', 'Notlar/CLAUDE_CODE_GECIS.md', 'Notlar/DEVAM_NOTU.md', 'BENIOKU.md']:
        if os.path.exists(j(HEDEF, p)): os.makedirs(o, exist_ok=True); shutil.move(j(HEDEF, p), j(o, os.path.basename(p)))
yeni, n, dokunma = {}, 0, []
for s, p in L:
    q = j(HEDEF, p); m = os.stat(s); im = [m.st_size, int(m.st_mtime)]
    if os.path.exists(q):
        w = os.stat(q); var = [w.st_size, int(w.st_mtime)]
        if var == im: yeni[p] = im; continue
        if var != eski.get(p): dokunma.append(p); continue
    os.makedirs(os.path.dirname(q), exist_ok=True); shutil.copy2(s, q); yeni[p] = im; n += 1
for p in set(eski) - {p for _, p in L}:      # çalışma kopyasından kalkanlar (yalnızca daha önce bizim koyduğumuz ve değişmemiş olanlar)
    q = j(HEDEF, p)
    if os.path.exists(q) and [os.stat(q).st_size, int(os.stat(q).st_mtime)] == eski[p]: os.remove(q)
json.dump(yeni, open(ES, 'w', encoding='utf8'), ensure_ascii=False)
s = datetime.datetime.now()
open(j(HEDEF, 'BENIOKU.md'), 'w', encoding='utf8').write(f'''# Purple Light · en güncel hâl ({s:%d.%m.%Y %H:%M}, sürüm {SURUM})

- **Oyun (Windows)/PurpleLight.exe** · çift tıkla, oyna.
- **Belgeler/** · tasarım belgesi ve güncelleme notları (HTML, PDF).
- **Kaynak/pl-godot/** · açık kaynak klasörü. Oyunun kendisi `godot/` içinde (`scripts` kod, `data` veri, `art` resimler), belge kaynağı `proje/tools/belge/parts/` içinde.
- **Kaynak/purple-light (web)/** · web sürümü ve yayın dosyaları (`main` dalı).
- **Ham çizimler/** · anıların ve yeni modellerin küçültülmemiş ComfyUI çizimleri, tarifleri.
- **Araçlar/** · penceresiz çalıştırma ve önizleme araçları.
- **Notlar/** · çalışma kuralları ve devam notları.
- **Önceki sürüm (5.56)/** · 20 Aralık'taki zip paketleri.

Sürüm geçmişi (git) burada değil, GitHub'dadır. Bu klasör `Purple Light Gelistirme` çalışma kopyasından `godot/tools/aktar.py` ile yenilenir.
''')
print('kopyalanan', n, 'toplam', len(L), 'dokunulmayan', dokunma)

# 4) masaüstü kısayolu (Boğaç, 30 Aralık 2026): hep bu klasördeki oyunu açar, her aktarımda yenilenir. Adsız "Purple Light" kısayolu Chrome'daki web sürümüdür, ona dokunulmaz.
r = subprocess.run(['powershell', '-NoProfile', '-Command', '''$ErrorActionPreference='Stop'
$k=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Purple Light (Windows).lnk'))
$k.TargetPath="$env:PL_OYUN\\PurpleLight.exe"; $k.WorkingDirectory=$env:PL_OYUN; $k.IconLocation="$env:PL_OYUN\\PurpleLight.ico,0"; $k.Description='Purple Light'; $k.Save()'''], env=dict(ENV, PL_OYUN=j(HEDEF, 'Oyun (Windows)')), startupinfo=GIZLI, capture_output=True)
print('masaüstü kısayolu', 'tamam' if r.returncode == 0 else 'OLMADI: ' + r.stderr.decode('utf8', 'replace')[-300:])
