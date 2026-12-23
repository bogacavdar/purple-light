#!/bin/bash
# Godot sürümünü yayınlar (CLAUDE_CODE_GECIS.md › Yayın).
# kullanım: bash proje/tools/godot_yayin.sh YENI ESKI "commit başlığı"
#   ör.  bash proje/tools/godot_yayin.sh 5.57 5.56 "ana menü web'deki gibi"
# notlar önceden yazılır: $NOT_GN (GUNCELLEME_NOTLARI girdisi, "## Versiyon X.YZ · G Ay YYYY" ile başlar)
#                         $NOT_DN (DEVAM_NOTU girdisi, "## vX.YZ (tarih) · başlık" ile başlar)
# ortam: MAIN = main dalının klasörü (varsayılan: bu betiğin deposu), PLG = godot dalının klasörü,
#        GODOT = Godot 4.7.1 çalıştırılabilir dosyası
set -e
Y=$1; E=$2; B=$3
MAIN=${MAIN:-$(cd "$(dirname "$0")/../.." && pwd)}
PLG=${PLG:-$MAIN/../pl-godot}
GODOT=${GODOT:-godot}
NOT_GN=${NOT_GN:-$MAIN/../not_gn.md}; NOT_DN=${NOT_DN:-$MAIN/../not_dn.md}
L="Godot · $Y"
SON="

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
cd "$PLG"
sed -i "s/const SURUM := \"Godot · [^\"]*\"/const SURUM := \"$L\"/" godot/scripts/oyun.gd
(cd godot && python3 tools/surum_notu.py "$NOT_GN")     # ana menüdeki Güncelleme notları penceresi
(cd godot && mkdir -p build/web && "$GODOT" --headless --export-release "Web" build/web/index.html 2>&1 | grep -i error | head -3 || true)
git add -A && git commit -qm "$L: $B$SON" && git push -q origin godot
cd "$MAIN"
python3 - "$E" "$NOT_GN" "$NOT_DN" <<'PY'
import re,sys
E,gn,dn=sys.argv[1:4]
p='GUNCELLEME_NOTLARI.md';s=open(p,encoding='utf-8').read();ent=open(gn,encoding='utf-8').read()
i=s.index('## Versiyon '+E); s=s[:i]+ent+s[i:]
parts=re.split(r'(?=^## Versiyon )',s,flags=re.M)
if len(parts)-1>20: s=''.join(parts[:21]).rstrip()+'\n'
open(p,'w',encoding='utf-8').write(s)
p='proje/DEVAM_NOTU.md';s=open(p,encoding='utf-8').read();ent=open(dn,encoding='utf-8').read()
ents=[e for e in re.split(r'(?=^## v)',s,flags=re.M) if e]
open(p,'w',encoding='utf-8').write(ent+''.join(ents[:19]).rstrip()+'\n')
PY
sed -i "s/>Versiyon $E<\/small>/>Versiyon $Y<\/small>/" proje/Hammadde_prototip.html
sed -i "s/\*\*Versiyon $E\*\*/**Versiyon $Y**/" proje/tools/belge/parts/00_giris.md
cp "$PLG/godot/build/web/index.pck" "$PLG/godot/build/web/index.html" godot-deneme/
bash proje/tools/belge/yayinla.sh 2>&1 | tail -1
P=proje/Hammadde_prototip.html; { head -11 $P; sed -n 12,15p index.html; tail -n +12 $P; } > idx.tmp && mv idx.tmp index.html
echo "GN $(grep -c '^## Versiyon' GUNCELLEME_NOTLARI.md) DN $(grep -c '^## v' proje/DEVAM_NOTU.md) etiket $(grep -c "Versiyon $Y" index.html)"
node proje/tests/chk.js index.html | tail -1
gh api "repos/bogacavdar/purple-light/actions/runs?per_page=1" --jq '.workflow_runs[]|"önceki yayın: "+.status+" "+.conclusion'
git add -A && git commit -qm "v$Y: $B$SON"
git push -q origin HEAD:bekleyen-paket && git push -q origin HEAD:main
H=$(git rev-parse HEAD); echo "$H"
for i in $(seq 1 40); do r=$(gh api "repos/bogacavdar/purple-light/actions/runs?head_sha=$H" --jq '.workflow_runs[]|.name+" "+.status+" "+.conclusion'); echo "$r" | grep -q "completed" && { echo "$r"; break; }; sleep 15; done
