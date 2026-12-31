#!/bin/bash
# 맥에서만: 만든 앱을 켜고, 찍고, 저장하고, 끄고, 다시 켜 본다. 본 것은 seen/에 남는다.
mkdir -p seen; HERE=$PWD; bad=0
say() { echo "$1 | $2" | tee -a seen/result.txt; [ "$1" = 안됨 ] && bad=1; return 0; }
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
sw_vers | tee seen/mac.txt; sysctl -n machdep.cpu.brand_string | tee -a seen/mac.txt; system_profiler SPDisplaysDataType >> seen/mac.txt

ditto -x -k app.zip /Applications && APP=$(ls -d /Applications/범타듀밸리2*.app | head -1) && [ -d "$APP" ] && say 됨 "압축 풀기" || { say 안됨 "압축 풀기"; exit 1; }
BIN=$(ls "$APP"/Contents/MacOS/* | head -1)
codesign --verify --deep --strict -vvv "$APP" 2>seen/codesign.txt && say 됨 "앱이 온전함 (시험용 서명)" || say 안됨 "앱이 온전함"
spctl -a -vv "$APP" >seen/gatekeeper.txt 2>&1 && say 됨 "애플 확인 통과" || say 예상 "애플 확인 없음: 받은 맥에서는 '그래도 열기'가 필요함"

# 서명: 같은 앱을 세 가지로 풀어 보고, 이름만 다른 작은 앱 둘과 견준다
names() { python3 -c "
import os,sys,unicodedata as u,plistlib
for d,_,f in os.walk(sys.argv[1]):
    for x in f: print('  파일', 'NFC' if u.is_normalized('NFC',x) else 'NFD', x)
for d,_,f in os.walk(sys.argv[1]):
    if 'CodeResources' in f:
        for x in plistlib.load(open(d+'/CodeResources','rb'))['files2']: print('  서명', 'NFC' if u.is_normalized('NFC',x) else 'NFD', x)
" "$1"; }
for z in app tiny-ko tiny-en; do for how in ditto unzip archive; do
  d=$RUNNER_TEMP/$z-$how; mkdir -p "$d"; case $how in
    ditto) ditto -x -k $z.zip "$d";; unzip) unzip -q $z.zip -d "$d";;
    archive) cp $z.zip "$d/"; limit 90 open -W -a "Archive Utility" "$d/$z.zip";; esac
  A=$(find "$d" -maxdepth 2 -name '*.app' | head -1); [ -n "$A" ] || { say 못봄 "서명 $z $how: 풀지 못함"; continue; }
  if codesign --verify --deep --strict -vvv "$A" 2>"seen/sign-$z-$how.txt"; then say 됨 "서명 $z $how"; else say 안됨 "서명 $z $how"; fi
  names "$A" >> "seen/sign-$z-$how.txt"
done; done
A=$(find $RUNNER_TEMP/tiny-ko-ditto -maxdepth 2 -name '*.app'); codesign --force --deep -s - "$A" 2>/dev/null; ditto -c -k --keepParent "$A" $RUNNER_TEMP/again.zip; mkdir $RUNNER_TEMP/again; ditto -x -k $RUNNER_TEMP/again.zip $RUNNER_TEMP/again
codesign --verify --deep --strict $RUNNER_TEMP/again/*.app 2>>seen/sign-again.txt && say 됨 "한글 앱을 맥에서 다시 서명해 묶었다 풀기" || say 안됨 "한글 앱을 맥에서 다시 서명해 묶었다 풀기"

up() { pgrep -f "Contents/MacOS/" 2>/dev/null | while read p; do ps -p $p -o comm= ; done | grep -q "^/Applications/.*2.app"; }
# 1. 원래 그리기 방식(Metal)으로 켜기: 가상 맥의 화면 장치는 진짜 맥과 달라 안 될 수 있다
limit 60 "$BIN" --log-file "$HERE/seen/metal.log" >/dev/null 2>&1; r=$?; [ $r = 142 ] && say 됨 "Metal로 1분 켜 두기" || say 안됨 "Metal로 1분 켜 두기 (끝낸 번호 $r)"
osascript -e 'tell application "System Events" to key code 53' 2>/dev/null; pkill -f "Problem Reporter"

# 2. 간단한 그리기 방식(OpenGL)으로 사람이 켜듯이 열고, 맥의 종료(⌘Q와 같은 부탁)로 끈다
SIMPLE="--rendering-method gl_compatibility"
open "$APP" --args $SIMPLE --log-file "$HERE/seen/open.log"; sleep 60; screencapture -x seen/1-open.png
if up; then say 됨 "열고 1분 켜 두기"
  limit 40 osascript -e "tell application \"$APP\" to quit" 2>>seen/quit.txt; for i in $(seq 25); do up || break; sleep 1; done
  if up; then say 안됨 "맥의 종료로 끄기"; pkill -9 -f "$BIN"; else say 됨 "맥의 종료로 끄기"; fi
else say 안됨 "열고 1분 켜 두기"; say 못봄 "맥의 종료로 끄기"; fi
grep -hE "Metal|Vulkan|OpenGL|Using Device" seen/open.log | head -3 | tee -a seen/result.txt

# 3. 섬에 들어가 7범을 벌고 적고 끄기, 두 번. 두 번째에 첫 번째 돈이 남아 있어야 한다
OVER="$(dirname "$BIN")/override.cfg"; printf '[autoload]\nWalk="*res://everything.gd"\n' > "$OVER"
for n in 1 2; do
  MOSHI_FACTS="$HERE/seen/facts.txt" MOSHI_MARK=1 MOSHI_SHOT="$HERE/seen/2-island-$n" limit 400 "$BIN" $SIMPLE --log-file "$HERE/seen/walk-$n.log" >/dev/null 2>&1; r=$?
  [ $r = 0 ] && say 됨 "섬에 들어갔다가 나오기 ${n}" || say 안됨 "섬에 들어갔다가 나오기 ${n} (끝낸 번호 $r)"
done
rm -f "$OVER"; find "$HOME/Library/Application Support" -name island.json 2>/dev/null | sed "s#$HOME#~#" | tee seen/saves.txt
[ -s seen/saves.txt ] && say 됨 "기록 파일이 생김" || say 안됨 "기록 파일이 생김"
python3 -c "
import json;b=[json.loads(l)['beom'] for l in open('seen/facts.txt')];print(b);raise SystemExit(len(b)!=2 or b[1]-b[0]!=7)" && say 됨 "다시 켜도 번 돈이 남아 있음" || say 안됨 "다시 켜도 번 돈이 남아 있음"

# 4. 가게, 가방, 날씨까지 조금씩 해 보고 세 가지로 끄기 (윈도우에서 쓰는 것과 같은 검사)
W="$(dirname "$BIN")/simple"; printf '#!/bin/bash\nexec "%s" --rendering-method gl_compatibility "$@"\n' "$BIN" > "$W"; chmod +x "$W"
node game/godot-forge/release/exit.mjs "$W" --times 1 2>&1 | tee seen/exit.txt
grep -q "^problems 0" seen/exit.txt && say 됨 "두루 놀고 세 가지로 끄기" || say 안됨 "두루 놀고 세 가지로 끄기"
cat seen/*.log | grep -E "SCRIPT ERROR|^ERROR|crash" | sort | uniq -c | sort -rn | head -20 | tee seen/errors.txt
echo; cat seen/facts.txt 2>/dev/null; cp "$HOME/Library/Logs/DiagnosticReports/"*.ips seen/ 2>/dev/null
exit $bad
