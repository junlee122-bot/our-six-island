#!/bin/bash
# 지금 묻는 것: 게임 하나만 켰을 때, 첫 화면에서 새 꾸러미를 바로 받아 42번으로 들어가는가. 창고는 이 컴퓨터 안의 가짜다
mkdir -p seen; tar -xf drill.tar; T=$RUNNER_TEMP/q; mkdir -p $T; ditto -x -k drill/mac/*.zip $T; A=$(ls -d $T/*.app); B="$A/Contents/MacOS/MoshiIsland"
node game/godot-forge/release/patch.mjs all --stage test --shelf drill/shelf --pub drill/pub.pem
cat > $T/s.mjs <<J
import { shelf } from '$PWD/game/godot-forge/release/shelf.mjs';
const s = await shelf('$PWD/drill/shelf', 18788); setInterval(() => { while (s.asked.length) console.log('창고에 물음', new Date().toISOString().slice(17, 23), s.asked.shift()); }, 200);
J
node $T/s.mjs & sleep 2
printf '[application]\nconfig/custom_user_dir_name="MoshiRehearsal-quick/boot"\n[autoload]\nWalk="*res://everything.gd"\n[display]\nwindow/size/window_width_override=480\nwindow/size/window_height_override=270\n' > "$A/Contents/MacOS/override.cfg"
for n in 1 2; do MOSHI_BOOT=ask MOSHI_FACTS=$T/$n.facts perl -e 'alarm 150; exec @ARGV; exit 127' "$B" --headless > seen/$n.log 2>&1; echo "켜기 $n 끝낸 번호 $?"; cat $T/$n.facts; done 2>&1 | tee seen/quick.txt
MOSHI_FACTS=$T/3.facts perl -e 'alarm 400; exec @ARGV; exit 127' "$B" > seen/3.log 2>&1; echo "창으로 켜기 끝낸 번호 $?" | tee -a seen/quick.txt; cat $T/3.facts | tee -a seen/quick.txt
sed -i '' 's#quick/boot#quick/window#' "$A/Contents/MacOS/override.cfg"
MOSHI_FACTS=$T/4.facts perl -e 'alarm 400; exec @ARGV; exit 127' "$B" > seen/4.log 2>&1; echo "새 폴더, 창으로 켜기 끝낸 번호 $?" | tee -a seen/quick.txt; cat $T/4.facts | tee -a seen/quick.txt
kill %1
