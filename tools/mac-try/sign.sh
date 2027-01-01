#!/bin/bash
# 맥에서만: 만든 앱을 손대지 않고 서명이 온전한지 본다. 앱 안에는 아무것도 더하지 않는다. 결과 칸: 온전함 / 손상 / 못 봄. 애플 판정(spctl)은 온전한 것만 따로 적는다.
mkdir -p seen; T=$RUNNER_TEMP; bad=0
{ sw_vers; sysctl -n machdep.cpu.brand_string; } | tee seen/mac.txt
row() { echo "$1 | $2 | $3" | tee -a seen/sign.txt; }
check() { # 이름, 앱
  codesign --verify --deep --strict --verbose=4 "$2" > "seen/$1.codesign.txt" 2>&1; r=$?; echo "exit $r" >> "seen/$1.codesign.txt"
  if [ $r != 0 ]; then row "$1" 손상 "$(grep -m1 -E 'sealed|invalid|modified|missing' "seen/$1.codesign.txt" | sed 's/.*: //')"; return 1; fi
  codesign -dvv "$2" >> "seen/$1.codesign.txt" 2>&1
  spctl --assess --type execute -vv "$2" > "seen/$1.gatekeeper.txt" 2>&1; g=$?; echo "exit $g" >> "seen/$1.gatekeeper.txt"
  row "$1" 온전함 "서명 $(grep -m1 Signature "seen/$1.codesign.txt"), 애플 판정 $g: $(head -2 "seen/$1.gatekeeper.txt" | sed 's/.*: //' | tr '\n' ' ')"
}
open_() { # zip, 방법, 폴더
  mkdir -p "$3"; case $2 in ditto) ditto -x -k "$1" "$3";; unzip) unzip -q "$1" -d "$3";;
    archive) cp "$1" "$3/a.zip"; perl -e 'alarm 120; exec @ARGV; exit 127' open -W -a "Archive Utility" "$3/a.zip"; rm -f "$3/a.zip";; esac
  find "$3" -maxdepth 2 -name '*.app' | head -1; }
check before "$(open_ old.zip ditto $T/before)" # 고치기 바로 전의 게임. 손상으로 나오는 것이 맞다
for how in ditto unzip archive; do check "new-$how" "$(open_ app.zip $how $T/new-$how)" || bad=1; done
A=$(find $T/new-archive -maxdepth 2 -name '*.app'); echo "앱 폴더: $(basename "$A")" | tee seen/names.txt; lipo -archs "$A/Contents/MacOS/MoshiIsland" | tee -a seen/names.txt
plutil -p "$A/Contents/Info.plist" | grep -E "CFBundle(Name|Display|Exec|Ident)" | tee -a seen/names.txt; mdls -name kMDItemDisplayName "$A" | tee -a seen/names.txt
# 손대지 않은 완성본이 정말 켜지는가 (간단한 그리기). 보이는 이름, 맥의 종료 부탁, 켠 뒤의 서명
open "$A" --args --rendering-method gl_compatibility --log-file $PWD/seen/open.log; sleep 75; screencapture -x seen/open.png
up() { ps -axo comm= | grep -q "MacOS/MoshiIsland"; }
if up; then row open 켜짐 "$(grep -c 'SCRIPT ERROR' seen/open.log) script errors"; lsappinfo list | grep -iE "범타듀|MoshiIsland" | tee -a seen/names.txt
  perl -e 'alarm 40; exec @ARGV; exit 127' osascript -e "tell application \"$A\" to quit" 2>>seen/quit.txt; for i in $(seq 25); do up || break; sleep 1; done
  if up; then row quit "안 꺼짐" ""; pkill -9 -f MacOS/MoshiIsland; bad=1; else row quit 꺼짐 "맥의 종료 부탁으로"; fi
else row open "안 켜짐" ""; row quit "못 봄" "켜져 있지 않았음"; bad=1; fi
find "$HOME/Library/Application Support" -maxdepth 5 -type d -name '범타*' 2>/dev/null | sed "s#$HOME#~#" | tee seen/saves.txt
check new-after "$A" || bad=1
exit $bad
