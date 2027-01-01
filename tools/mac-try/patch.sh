#!/bin/bash
# 맥에서만(연습 도구는 게임보다 한 걸음 뒤의 것): 완성된 게임(41번)이 놀다가 42번을 받고, 저절로 다시 열리고, 같은 친구와 같은 지갑으로 돌아오는가. 섬과 창고는 이 컴퓨터 안의 가짜다.
mkdir -p seen; tar -xf drill.tar; cd game; git checkout -q c2b1cda792db82a1935c122065896284e08a749d; npm ci --no-audit --no-fund --silent
node godot-forge/release/rehearse.mjs ../drill/mac --shelf ../drill/shelf --pub ../drill/pub.pem --shots $PWD/../seen 2>&1 | tee ../seen/patch.txt; r=${PIPESTATUS[0]}
cp "$HOME/Library/Logs/DiagnosticReports/"*.ips ../seen/ 2>/dev/null; exit $r
