#!/bin/bash
# 맥에서만: 만든 앱을 켜고, 찍고, 저장하고, 끄고, 다시 켜 본다. 본 것은 seen/에 남는다.
mkdir -p seen; HERE=$PWD; bad=0
say() { echo "$1 | $2" | tee -a seen/result.txt; [ "$1" = 안됨 ] && bad=1; return 0; }
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
sw_vers | tee seen/mac.txt; sysctl -n machdep.cpu.brand_string | tee -a seen/mac.txt; system_profiler SPDisplaysDataType >> seen/mac.txt

ditto -x -k app.zip /Applications && APP=$(ls -d /Applications/범타듀밸리2*.app | head -1) && [ -d "$APP" ] && say 됨 "압축 풀기" || { say 안됨 "압축 풀기"; exit 1; }
BIN=$(ls "$APP"/Contents/MacOS/* | head -1)
codesign --verify --deep --strict "$APP" 2>seen/codesign.txt && say 됨 "앱이 온전함 (시험용 서명)" || say 안됨 "앱이 온전함"
spctl -a -vv "$APP" >seen/gatekeeper.txt 2>&1 && say 됨 "애플 확인 통과" || say 예상 "애플 확인 없음: 받은 맥에서는 '그래도 열기'가 필요함"

# 1. 사람이 켜듯이 열고, 화면을 찍고, 맥의 종료(⌘Q와 같은 부탁)로 끈다
open "$APP" --args --log-file "$HERE/seen/open.log"; sleep 50; screencapture -x seen/1-open.png
pgrep -f "$BIN" >/dev/null && say 됨 "두 번 눌러 켜기" || say 안됨 "두 번 눌러 켜기"
limit 30 osascript -e "tell application \"$APP\" to quit" 2>>seen/quit.txt; for i in $(seq 20); do pgrep -f "$BIN" >/dev/null || break; sleep 1; done
if pgrep -f "$BIN" >/dev/null; then say 안됨 "맥의 종료로 끄기"; pkill -9 -f "$BIN"; else say 됨 "맥의 종료로 끄기"; fi
grep -hE "Metal|Vulkan|OpenGL|Using Device" seen/open.log | head -3 | tee -a seen/result.txt

# 2. 섬에 들어가 7범을 벌고 적고 끄기, 두 번. 두 번째에 첫 번째 돈이 남아 있어야 한다
OVER="$(dirname "$BIN")/override.cfg"; printf '[autoload]\nWalk="*res://everything.gd"\n' > "$OVER"
for n in 1 2; do
  MOSHI_FACTS="$HERE/seen/facts.txt" MOSHI_MARK=1 MOSHI_SHOT="$HERE/seen/2-island-$n" limit 400 "$BIN" --log-file "$HERE/seen/walk-$n.log" >/dev/null 2>&1; r=$?
  screencapture -x seen/after-$n.png
  [ $r = 0 ] && say 됨 "섬에 들어갔다가 나오기 $n번째" || say 안됨 "섬에 들어갔다가 나오기 $n번째 (끝낸 번호 $r)"
done
rm -f "$OVER"; find "$HOME/Library/Application Support" -name island.json 2>/dev/null | sed "s#$HOME#~#" | tee seen/saves.txt
[ -s seen/saves.txt ] && say 됨 "기록 파일이 생김" || say 안됨 "기록 파일이 생김"

# 3. 가게, 가방, 날씨까지 조금씩 해 보고 세 가지로 끄기 (윈도우에서 쓰는 것과 같은 검사)
node game/godot-forge/release/exit.mjs "$BIN" --times 1 2>&1 | tee seen/exit.txt
grep -q "^problems 0" seen/exit.txt && say 됨 "두루 놀고 세 가지로 끄기" || say 안됨 "두루 놀고 세 가지로 끄기"
cat seen/*.log | grep -E "SCRIPT ERROR|^ERROR|crash" | sort | uniq -c | sort -rn | head -20 | tee seen/errors.txt
echo; cat seen/facts.txt 2>/dev/null; cp "$HOME/Library/Logs/DiagnosticReports/"*.ips seen/ 2>/dev/null
exit $bad
