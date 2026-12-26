# 범타듀 밸리 (고도 4.8)

문 없이 이어진 섬 하나를 걸어 다니는 새 화면이에요. 지금 웹 게임은 그대로 두고 옆에서 짓고 있어요.
규칙과 저장 기록은 마을 서버(`server/`, `app/*.ts`)가 계속 맡고, 고도는 명령을 보내고 결과를 그리는 쪽이에요.

| 어디 | 무엇 |
| --- | --- |
| `godot-forge/map.js` | 섬의 땅·강·길·건물 자리 (여기를 고치면 섬이 바뀜) |
| `godot-forge/build.js`, `props.js` | 건물 33채와 소품·나무 |
| `godot-forge/forge.mjs` | 위 내용을 `godot/raw`로 내보내기 |
| `godot/bake.gd` | 고도 장면으로 굽기 (`godot/baked`, `godot/people/*.scn`) |
| `godot/check.gd` | 모든 길과 문 앞까지 걸어 보는 검사 |
| `godot/probe.gd` | 정해 둔 장면을 찍거나 키를 눌러 보는 시험 |

    node godot-forge/forge.mjs <chromium 경로>
    godot --headless --path godot --script bake.gd
    godot --headless --path godot --script check.gd
    godot --path godot

글꼴(Yeon Sung, Gothic A1)은 SIL Open Font License예요.
