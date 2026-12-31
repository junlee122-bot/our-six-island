#!/bin/bash
# 맥에서만: 계측용 사본으로 정해 둔 순서를 두 번 논다. MODE 하나에 하나만 다르다. 이 앱은 아무에게도 주지 않는다.
mkdir -p seen; { sw_vers; sysctl -n machdep.cpu.brand_string; } > seen/mac.txt; echo "MODE $MODE" >> seen/mac.txt
ditto -x -k probe.zip $RUNNER_TEMP/p; A=$(ls -d $RUNNER_TEMP/p/*.app); B="$A/Contents/MacOS/MoshiIsland"
printf '[autoload]\nWalk="*res://mac_walk.gd"\n' > "$A/Contents/MacOS/override.cfg"
ARGS=(); case $MODE in metal) ;; metal-no-sdfgi) export MAC_SDFGI=off;; metal-check) export MAC_CHECK=on;; metal-no-fog) export MAC_FOG=off;; metal-no-sdfgi-fog) export MAC_SDFGI=off MAC_FOG=off;; metal-medium) export MAC_Q=1;; metal-medium-no-fog) export MAC_Q=1 MAC_FOG=off;; metal-low) export MAC_Q=2;; simple) ARGS=(--rendering-method gl_compatibility);; esac
bad=0
for n in 1 2; do
  export MAC_OUT=$PWD/seen/$n; mkdir -p $MAC_OUT
  perl -e 'alarm 1200; exec @ARGV' "$B" "${ARGS[@]}" --log-file $PWD/seen/$n.log >/dev/null 2>&1; r=$?
  case $r in 0) how="정상 종료";; 3) how="멈춤: 한 단계가 끝나지 않음";; 142) how="멈춤: 시간 초과";; 1[2-9][0-9]) how="꺼짐(crash): 신호 $((r-128))";; *) how="끝낸 번호 $r";; esac
  echo "$n | $how | 마지막 단계: $(tail -1 $MAC_OUT/walk.jsonl 2>/dev/null | python3 -c 'import json,sys;print(json.loads(sys.stdin.read() or "{}").get("what","없음"))')" | tee -a seen/result.txt
  python3 -c "
import json,sys
for l in open(sys.argv[1]):
    d=json.loads(l); print('   ', '됨  ' if d['ok'] else '안됨', d['what'], {k:v for k,v in d.items() if k not in('ok','what','n','pic')})" $MAC_OUT/walk.jsonl 2>/dev/null | tee -a seen/result.txt
  [ $r = 0 ] || { bad=1; break; }
done
grep -hE "ERROR" seen/*.log | sort | uniq -c | sort -rn | head -12 | tee seen/errors.txt; sleep 5; cp "$HOME/Library/Logs/DiagnosticReports/"Moshi*.ips seen/ 2>/dev/null
exit $bad
