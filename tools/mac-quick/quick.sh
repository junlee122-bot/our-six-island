#!/bin/bash
# 맥에서만, 짧게: 친구마다 다른 폴더를 주면 게임이 정말 그 폴더에 적는가. 화면 없이 켠다. 섬에는 잇지 않는다(가짜 주소는 이 컴퓨터 안이고 꺼져 있다)
mkdir -p seen; tar -xf drill.tar; T=$RUNNER_TEMP/q; mkdir -p $T; ditto -x -k drill/mac/*.zip $T; A=$(ls -d $T/*.app); B="$A/Contents/MacOS/MoshiIsland"
printf '[autoload]\nWalk="*res://everything.gd"\n' > "$A/Contents/MacOS/override.cfg"
for n in one two; do mkdir -p "$T/$n/Library/Application Support"
  CFFIXED_USER_HOME=$T/$n HOME_WAS=$HOME MOSHI_FACTS=$T/$n.facts perl -e 'alarm 100; exec @ARGV; exit 127' "$B" --headless > seen/$n.log 2>&1; echo "$n 끝낸 번호 $?" | tee -a seen/quick.txt; cat $T/$n.facts | tee -a seen/quick.txt
done
{ echo "-- 준 폴더"; find $T/one $T/two -maxdepth 6 | sed "s#$T##"; echo "-- 진짜 집 폴더"; find "$HOME/Library/Application Support" -maxdepth 3 -iname '*moshi*' -o -maxdepth 3 -name '범타*' | sed "s#$HOME#~#"; } | tee -a seen/quick.txt
