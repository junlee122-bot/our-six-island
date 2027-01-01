#!/bin/bash
# 맥에서만, 짧게: 친구마다 다른 폴더를 주면 게임이 정말 그 폴더에 적는가. 화면 없이 켠다. 섬에는 잇지 않는다(가짜 주소는 이 컴퓨터 안이고 꺼져 있다)
mkdir -p seen; tar -xf drill.tar; T=$RUNNER_TEMP/q; mkdir -p $T; ditto -x -k drill/mac/*.zip $T; A=$(ls -d $T/*.app); B="$A/Contents/MacOS/MoshiIsland"
for n in one two; do
  printf '[application]\nconfig/custom_user_dir_name="MoshiRehearsal-quick/%s"\n[autoload]\nWalk="*res://everything.gd"\n' $n > "$A/Contents/MacOS/override.cfg"
  MOSHI_MARK=1 MOSHI_FACTS=$T/$n.facts perl -e 'alarm 100; exec @ARGV; exit 127' "$B" --headless > seen/$n.log 2>&1; echo "$n 끝낸 번호 $?"; cat $T/$n.facts
done
mkdir -p $T/home; HOME=$T/home MOSHI_FACTS=$T/h.facts perl -e 'alarm 100; exec @ARGV; exit 127' "$B" --headless > seen/h.log 2>&1
echo "-- 집 폴더"; find "$HOME/Library/Application Support" -maxdepth 3 -iname '*moshi*' -o -maxdepth 4 -path '*MoshiRehearsal*' | sed "s#$HOME#~#"; echo "-- HOME을 바꾼 것"; find $T/home | head
