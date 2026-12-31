#!/bin/bash
# 맥에서만: 만든 앱의 서명이 온전한지 본다. 앱 안에는 아무것도 더하지 않는다. 푼 사본은 그대로 두고 끝에 한 번 더 본다.
# 결과 칸: 온전함 / 손상 / 못 봄. 애플 판정(spctl)은 온전한 것만 따로 적는다.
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
    archive) cp "$1" "$3/a.zip"; perl -e 'alarm 120; exec @ARGV' open -W -a "Archive Utility" "$3/a.zip"; rm -f "$3/a.zip";; esac
  find "$3" -maxdepth 2 -name '*.app' | head -1; }
check korean "$(open_ app.zip ditto $T/korean)" # 지금 만들어지는 그대로: 손상으로 나온다고 이미 알고 있다
for how in ditto unzip archive; do check "english-$how" "$(open_ name.zip $how $T/english-$how)" || bad=1; done
# 겉 폴더 이름만 한글로
A=$(open_ name.zip ditto $T/outer); mv "$A" "$T/outer/범타듀밸리2.app"; check outer-korean "$T/outer/범타듀밸리2.app" || bad=1
# 맥에서 마지막으로 꾸미기: 보이는 이름을 한글로, 안쪽부터 다시 서명, 묶고, 새로 풀어 확인
A=$(open_ name.zip ditto $T/made); mv "$A" "$T/made/범타듀밸리2.app"; A="$T/made/범타듀밸리2.app"
for k in CFBundleName CFBundleDisplayName; do plutil -replace $k -string 범타듀밸리2 "$A/Contents/Info.plist"; done
codesign -d --entitlements - --xml "$A" > $T/ent.plist 2>/dev/null; E=(); [ -s $T/ent.plist ] && E=(--entitlements $T/ent.plist)
codesign --force "${E[@]}" -s - "$A/Contents/MacOS/MoshiIsland" 2>&1 | tee seen/made.sign.txt; codesign --force "${E[@]}" -s - "$A" 2>&1 | tee -a seen/made.sign.txt
ditto -c -k --keepParent "$A" $T/made.zip
for how in ditto unzip archive; do check "made-$how" "$(open_ $T/made.zip $how $T/again-$how)" || bad=1; done
D=$T/again-archive; A=$(find $D -maxdepth 2 -name '*.app'); lipo -archs "$A/Contents/MacOS/MoshiIsland" | tee -a seen/made.sign.txt; plutil -p "$A/Contents/Info.plist" | grep -E "CFBundle(Name|Display|Exec|Ident)" | tee -a seen/made.sign.txt
# 손대지 않은 완성본이 정말 켜지는가 (간단한 그리기). 켠 뒤에도 서명이 그대로인가
open "$A" --args --rendering-method gl_compatibility --log-file $PWD/seen/open.log; sleep 75; screencapture -x seen/open.png
up() { ps -axo comm= | grep -q "MacOS/MoshiIsland"; }
if up; then row open 켜짐 "$(grep -c 'SCRIPT ERROR' seen/open.log) script errors"
  perl -e 'alarm 40; exec @ARGV' osascript -e "tell application \"$A\" to quit" 2>>seen/quit.txt; for i in $(seq 25); do up || break; sleep 1; done
  if up; then row quit "안 꺼짐" ""; pkill -9 -f MacOS/MoshiIsland; bad=1; else row quit 꺼짐 "맥의 종료 부탁으로"; fi
else row open "안 켜짐" ""; row quit "못 봄" "켜져 있지 않았음"; bad=1; fi
find "$HOME/Library/Application Support" -maxdepth 5 -type d -name '범타*' 2>/dev/null | sed "s#$HOME#~#" | tee seen/saves.txt
check made-after "$A" || bad=1
exit $bad
