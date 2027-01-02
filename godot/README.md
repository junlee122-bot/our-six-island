# 범타듀밸리2 (고도 4.8)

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
| `godot-forge/friends.mjs` | 트리포로 만든 친구를 (채린만 빼고 여덟 명) 머리·얼굴·안경·상의·하의·신발로 나누고, 얼굴선을 펴고, 같은 뼈대에 맞추기 |
| `godot/people/<친구>-<부위>.res` | 그렇게 나온 옷장. 새 옷은 같은 뼈대·같은 이름 규칙으로 한 벌만 더하면 여덟 명이 다 입을 수 있음 |
| `godot/check.gd` | 모든 길과 문 앞까지 걸어 보는 검사 |
| `godot/probe.gd` | 정해 둔 장면을 찍거나 키를 눌러 보는 시험 |

    node godot-forge/moshi/forge.mjs <chromium 경로> godot/raw
    godot --headless --path godot --script bake.gd          # 땅과 건물만 고쳤으면 끝에 `-- island`
    godot --headless --path godot --script check.gd
    godot --path godot

친구 원화와 부위별 모델은 `godot-forge/friends`에 있어요. 다시 만들려면:

    MESHTOOLS=<meshoptimizer가 있는 package.json> node godot-forge/friends.mjs godot-forge/friends godot/raw/friends

조각 이름이 잘못 붙으면 `godot-forge/friends-fix.json`에서 고쳐요. 안경은 `godot-forge/specs.mjs`가 얼굴 치수에 맞춰 만들고, 모양은 `looks.mjs`에서 고쳐요.

글꼴(Yeon Sung, Gothic A1)은 SIL Open Font License예요.

## 물건과 동작을 더할 때

- **손에 드는 것, 줍는 것, 가구, 곤충, 작물, 음식**은 `godot-forge/goods/`의 네 파일(`goods.js`, `yard.js`, `tools.js`, `wild.js`)에 한 줄씩 짓고, 아래 두 줄로 굽는다. 곤충 날개는 `이름_w`로 한쪽만 짓는다.
- **동작**은 `godot-forge/moves/clips.mjs`에 손이 있을 자리와 때를 적는다. 팔이 얼마나 돌아야 하는지는 저절로 셈한다. 보는 방법은 `look_moves.gd`의 `clips`.
- 얼굴만 다시 구우려면 `bake.gd -- people faces`(약 3분). 얼굴마다 눈을 감았을 때 쓸 매끈한 살결 방향을 함께 적는다.
- 나무와 덤불의 철(물듦, 낙엽, 앙상한 가지)만 다시 구우려면 `bake.gd -- season`.
- 기댈 곳, 꽃, 덤불의 자리는 섬을 다시 구울 때 함께 적힌다(`bake.gd -- leans`만 따로 할 수도 있다).
- 구운 섬·방·물건에는 무엇으로 구웠는지가 적힌다(`from-*.json`). `node godot-forge/from.mjs`가 지금 코드와 맞는지 알려 주고, 다르면 `release/build.mjs`가 나눠 줄 판을 만들지 않는다.

```
node godot-forge/goods/forge.mjs <크로미움> godot/raw && godot --headless --path godot --script bake.gd -- goods
node godot-forge/moves/clips.mjs
godot --path godot --script look_moves.gd -- <폴더> clips minjae hammer,chop
```
