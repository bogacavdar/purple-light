"""Ana menüdeki "Güncelleme notları" penceresi: notların en üstteki sürümü → data/surum_notu.json (BBCode).
Tasarım belgesi ve Proje başlıkları oyuncuya gösterilmez (web'deki notlar.py gibi). Kullanım: python tools/surum_notu.py <notlar.md>"""
import json
import os
import re
import sys
raw = open(sys.argv[1], encoding='utf-8').read()
sec = re.search(r'^## Versiyon .*?(?=^## Versiyon |\Z)', raw, re.S | re.M).group(0)
sec = ''.join(p for p in re.split(r'(?m)^(?=### )', sec) if not re.match(r'### (Tasarım belgesi|Proje)\b', p))
out = []
for l in sec.split('\n'):
    l = l.strip().replace('[', '[lb]')
    if not l or re.fullmatch(r'-{3,}', l):
        continue
    l = re.sub(r'\*\*(.+?)\*\*', r'[b]\1[/b]', l)
    if l.startswith('## '):
        l = '[font_size=20][color=#c9a0ff][b]%s[/b][/color][/font_size]' % l[3:]
    elif l.startswith('### '):
        l = '\n[color=#f2c84b][b]%s[/b][/color]' % l[4:]
    elif l.startswith('- '):
        l = '• ' + l[2:]
    out.append(l)
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data', 'surum_notu.json')
with open(p, 'w', encoding='utf-8', newline='\n') as f:
    json.dump({'bb': '\n'.join(out)}, f, ensure_ascii=False)
print('surum_notu.json yazildi')
