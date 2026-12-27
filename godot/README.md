# 범타듀 밸리 (고도 4.8)

문 없이 이어진 섬 하나를 걸어 다니는 새 화면이에요. 지금 웹 게임은 그대로 두고 옆에서 짓고 있어요.
규칙과 저장 기록은 마을 서버(`server/`, `app/*.ts`)가 계속 맡고, 고도는 명령을 보내고 결과를 그리는 쪽이에요.

| 어디 | 무엇 |
| --- | --- |
| `godot-forge/moshi/map.js` | **모시모시 섬**의 땅·강·길·건물 자리 (여기를 고치면 섬이 바뀜) |
| `godot-forge/moshi/build.js`, `props.js` | 가게와 집 39채, 나무와 소품 |
| `godot-forge/moshi/forge.mjs` | 위 내용을 `godot/raw`로 내보내기 |
| `godot-forge/moshi/chart.mjs` | 이름 붙인 지도 그림 그리기 |
| `godot-forge/map.js`, `build.js`, `props.js`, `forge.mjs` | 먼저 만들었던 섬. 나무와 도구 일부를 새 섬이 함께 씀 |
| `godot/bake.gd` | 고도 장면으로 굽기 (`godot/baked`, `godot/people/*.scn`) |
| `godot-forge/friends.mjs` | 트리포로 만든 친구를 (지금 일곱 명, 유찬은 아직) 머리·얼굴·안경·상의·하의·신발로 나누고, 얼굴선을 펴고, 같은 뼈대에 맞추기 |
| `godot/people/<친구>-<부위>.res` | 그렇게 나온 옷장. 새 옷은 같은 뼈대·같은 이름 규칙으로 한 벌만 더하면 여덟 명이 다 입을 수 있음 |
| `godot/check.gd` | 모든 길과 문 앞까지 걸어 보는 검사 |
| `godot/probe.gd` | 정해 둔 장면을 찍거나 키를 눌러 보는 시험 |

    node godot-forge/moshi/forge.mjs <chromium 경로> godot/raw
    godot --headless --path godot --script bake.gd
    godot --headless --path godot --script check.gd
    godot --path godot

친구 원화와 부위별 모델은 `godot-forge/friends`에 있어요. 다시 만들려면:

    MESHTOOLS=<meshoptimizer가 있는 package.json> node godot-forge/friends.mjs godot-forge/friends godot/raw/friends

조각 이름이 잘못 붙으면 `godot-forge/friends-fix.json`에서 고쳐요. 안경은 `godot-forge/specs.mjs`가 얼굴 치수에 맞춰 만들고, 모양은 `looks.mjs`에서 고쳐요.

글꼴(Yeon Sung, Gothic A1)은 SIL Open Font License예요.
