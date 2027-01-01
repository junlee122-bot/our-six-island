#!/bin/bash
# 맥에서만: 인텔 꺼짐이 우리 게임 때문인가, 고도 때문인가, 이 가상 장치 때문인가. 게임은 쓰지 않는다.
mkdir -p seen; { sw_vers; sysctl -n machdep.cpu.brand_string; system_profiler SPDisplaysDataType; kextstat 2>/dev/null | grep -iE "gpu|graphics|paravirt"; } > seen/mac.txt 2>&1; head -40 seen/mac.txt
swiftc -o $RUNNER_TEMP/ask tools/mac-try/intel/ask.swift && { $RUNNER_TEMP/ask; echo "끝낸 번호 $?"; } 2>&1 | tee seen/ask.txt
# empty.pck: 카메라 하나뿐인 빈 프로젝트. 게임과 같은 고도(내보내기 틀)로 켠다
curl -sSLo t.tpz $GODOT/Godot_v4.8-stable_export_templates.tpz && unzip -qj t.tpz templates/macos.zip -d $RUNNER_TEMP && unzip -q $RUNNER_TEMP/macos.zip -d $RUNNER_TEMP; rm -f t.tpz
B=$RUNNER_TEMP/empty; cp $RUNNER_TEMP/macos_template.app/Contents/MacOS/godot_macos_debug.$(uname -m) $B; cp tools/mac-try/intel/empty.pck $B.pck; codesign -fs - $B
try() { perl -e 'alarm 90; exec @ARGV; exit 127' $B "${@:2}" --quit-after 60 > "seen/$1.log" 2>&1; r=$?; echo "빈 고도 프로젝트, $1 | 끝낸 번호 $r | $(grep -m1 -E 'Metal|Vulkan|OpenGL' "seen/$1.log") | $(grep -m1 -iE 'unrecognized|abort|signal|error' "seen/$1.log")" | tee -a seen/empty.txt; }
try metal-forward --rendering-driver metal --rendering-method forward_plus; try metal-mobile --rendering-driver metal --rendering-method mobile; try vulkan-forward --rendering-driver vulkan --rendering-method forward_plus; try opengl --rendering-method gl_compatibility
sleep 5; cp "$HOME/Library/Logs/DiagnosticReports/"*.ips seen/ 2>/dev/null; exit 0
