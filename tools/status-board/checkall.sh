#!/bin/bash
# 게임의 가장 최근 판을 따로 꺼내 굽고, 자동 검사를 모두 돌려 checks.json을 쓴다. 30분쯤 걸린다.
# 쓰는 법: tools/status-board/checkall.sh <저장소 밖 작업 폴더> [서버에 떠 있는 판]
# 게임 브랜치는 읽기만 하고, 진짜 서버에는 닿지 않는다. 끝나면 꺼낸 판을 치운다. 고도와 npm 꾸러미는 다음을 위해 남긴다.
set -eo pipefail
W=$(mkdir -p "$1" && cd "$1" && pwd); OLD=${2:-06cbda2}; HERE=$(cd "$(dirname "$0")" && pwd); TOP=$(git -C "$HERE" rev-parse --show-toplevel)
REF=origin/claude/dreamy-einstein-x142a5; V=4.8-stable; GD=$W/gd/Godot_v${V}_linux.x86_64; C=${CHROMIUM:-/opt/pw-browsers/chromium}
case $W/ in "$TOP"/*) echo "작업 폴더는 저장소 밖에 둔다"; exit 2;; esac
clean() { kill $a $b 2>/dev/null || true; for w in game older; do [ -e "$W/$w/.git" ] && rm -f "$W/$w/node_modules" && git -C "$TOP" worktree remove --force "$W/$w"; done; return 0; }
clean; trap clean EXIT
git -C "$TOP" worktree add -q --detach "$W/game" "$REF"; git -C "$TOP" worktree add -q --detach "$W/older" "$OLD"
if [ ! -x "$GD" ]; then mkdir -p "$W/gd"; curl -fsSL -o "$W/gd/g.zip" "https://github.com/godotengine/godot/releases/download/$V/Godot_v${V}_linux.x86_64.zip"; unzip -qo "$W/gd/g.zip" -d "$W/gd"; rm "$W/gd/g.zip"; fi
if ! cmp -s "$W/game/package-lock.json" "$W/npm/done.json"; then mkdir -p "$W/npm"; cp "$W/game"/package.json "$W/game"/package-lock.json "$W/npm"; (cd "$W/npm" && npm ci --no-audit --no-fund > "$W/npm.log" 2>&1 && cp package-lock.json done.json); fi
ln -s "$W/npm/node_modules" "$W/game/node_modules"; ln -s "$W/npm/node_modules" "$W/older/node_modules"
if [ -n "$FIXUP" ]; then (cd "$W/game" && bash -c "$FIXUP" && git diff --stat); fi  # 꺼낸 판에만 하는 임시 고침. 쓰면 checks.json의 where에 적는다
cd "$W/game"; mkdir -p godot/raw godot/baked; echo "굽기 $(git log -1 --format='%h %s')"
node godot-forge/moshi/forge.mjs "$C" godot/raw > "$W/forge1.log" 2>&1 & a=$!
node godot-forge/rooms/forge.mjs "$C" godot/raw > "$W/forge2.log" 2>&1 & b=$!
wait $a && wait $b || { echo "못 돌림: 섬이나 방의 모양을 만들지 못했다"; grep -h "ERROR" "$W"/forge?.log | head -5; exit 3; }
a= b=
timeout 600 "$GD" --headless --path godot --import > "$W/import.log" 2>&1
for w in island rooms leans; do timeout 900 "$GD" --headless --path godot --script bake.gd -- $w > "$W/bake-$w.log" 2>&1; done
cp -r godot/baked "$W/older/godot/"; (cd "$W/older" && timeout 600 "$GD" --headless --path godot --import > "$W/import-older.log" 2>&1)
cd "$TOP"; rm -rf "$W/logs"; python3 "$HERE/checks.py" "$W/game" "$GD" --older "$W/older" --logs "$W/logs" | tee "$W/checks.log"
bad=$(python3 -c "import json,sys;print(','.join(k for k,v in json.load(open(sys.argv[1]))['list'].items() if not v['ok']))" "$HERE/checks.json")
if [ -n "$bad" ]; then echo "혼자 다시: $bad"; python3 "$HERE/checks.py" "$W/game" "$GD" --older "$W/older" --logs "$W/logs-again" --jobs 1 --only "$bad"; fi
echo "끝"
