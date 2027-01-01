#!/bin/bash
# 맥에서만: 고치기 전의 게임(안쪽 이름이 한글)으로 놀던 기록을, 고친 게임이 그대로 읽는가. 완성된 게임의 점검용 길(everything.gd)만 쓴다.
mkdir -p seen; T=$RUNNER_TEMP; bad=0; S="$HOME/Library/Application Support/Godot/app_userdata"
go() { # 이름, zip, 더 줄 말...
  n=$1; z=$2; shift 2; [ -d $T/$z ] || { ditto -x -k $z.zip $T/$z; A=$(ls -d $T/$z/*.app); printf '[autoload]\nWalk="*res://everything.gd"\n' > "$A/Contents/MacOS/override.cfg"; }
  A=$(ls -d $T/$z/*.app); B=$(ls "$A"/Contents/MacOS/* | grep -v override.cfg); MOSHI_FACTS=$PWD/seen/$n.facts perl -e 'alarm 900; exec @ARGV; exit 127' "$B" "$@" --log-file $PWD/seen/$n.log >/dev/null 2>&1; r=$?
  echo "$n | 끝낸 번호 $r | $(cat seen/$n.facts 2>/dev/null)" | tee -a seen/keep.txt; }
MOSHI_MARK=1 go 1-before old --rendering-method gl_compatibility
ls -la "$S" "$S"/* > seen/saves.txt 2>&1
go 2-new app --rendering-method gl_compatibility
go 3-new-default app
MOSHI_MARK=1 go 4-new-writes app; go 5-new-again app
ls -la "$S" "$S"/* >> seen/saves.txt 2>&1
python3 - <<'P' | tee -a seen/keep.txt
import json,sys,glob
f=[json.loads(open(p).readline()) for p in sorted(glob.glob("seen/*.facts"))]; b=[q["beom"] for q in f]; w={q["who"] for q in f}
ok=len(f)==5 and len(w)==1 and b[1]==b[0]==b[2] and b[3]==b[0]+7 and b[4]==b[3] and all(q["kept"] for q in f)
print("됨" if ok else "안됨","옛 판의 기록을 새 판이 읽고, 이어 적고, 다시 켜도 그대로:",w,b); sys.exit(0 if ok else 1)
P
[ ${PIPESTATUS[0]} = 0 ] || bad=1; cp "$HOME/Library/Logs/DiagnosticReports/"*.ips seen/ 2>/dev/null; exit $bad
