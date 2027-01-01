#!/bin/bash
# 맥에서만: 인텔 꺼짐이 우리 게임 때문인가, 고도 때문인가, 이 가상 장치 때문인가. 게임은 쓰지 않는다.
mkdir -p seen; { sw_vers; sysctl -n machdep.cpu.brand_string; system_profiler SPDisplaysDataType; kextstat 2>/dev/null | grep -iE "gpu|graphics|paravirt"; } > seen/mac.txt 2>&1; head -40 seen/mac.txt
swiftc -o $RUNNER_TEMP/ask tools/mac-try/intel/ask.swift && { $RUNNER_TEMP/ask; echo "끝낸 번호 $?"; } 2>&1 | tee seen/ask.txt
curl -sSLo g.zip $GODOT/Godot_v4.8-stable_macos.universal.zip && unzip -q g.zip -d $RUNNER_TEMP; B=$RUNNER_TEMP/Godot.app/Contents/MacOS/Godot; P=$RUNNER_TEMP/empty; mkdir -p $P
printf 'config_version=5\n[application]\nconfig/name="empty"\nrun/main_scene="res://a.tscn"\n' > $P/project.godot; printf '[gd_scene format=3]\n[node name="A" type="Node3D"]\n[node name="C" type="Camera3D" parent="."]\n' > $P/a.tscn
try() { perl -e 'alarm 90; exec @ARGV' $B --path $P "${@:2}" --quit-after 60 > "seen/$1.log" 2>&1; r=$?; echo "빈 고도 프로젝트, $1 | 끝낸 번호 $r | $(grep -m1 -E 'Metal|Vulkan|OpenGL' "seen/$1.log") | $(grep -m1 -iE 'unrecognized|abort|signal|error' "seen/$1.log")" | tee -a seen/empty.txt; }
try metal-forward --rendering-driver metal --rendering-method forward_plus; try metal-mobile --rendering-driver metal --rendering-method mobile; try vulkan-forward --rendering-driver vulkan --rendering-method forward_plus; try opengl --rendering-method gl_compatibility
sleep 5; cp "$HOME/Library/Logs/DiagnosticReports/"*.ips seen/ 2>/dev/null; exit 0
