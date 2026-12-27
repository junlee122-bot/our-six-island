# 코드로 짓는 사람들

![나세라](../../handover/design/img/island-3d/nasera.webp)

원화가 아직 없는 친구와 주민을 짓는 곳이에요. 친구들의 깨끗한 얼굴에 머리색, 피부색, 눈색을 바꾸고 옷과 갑옷, 모자를 입체로 지어요. 그림 한도를 쓰지 않아요.

| 폴더 | 무엇 |
| --- | --- |
| `cast/` | 섬에 서 있는 사람. 파일 하나가 한 명 |
| `saved/` | 마음에 들어 남겨 둔 옷. 아직 아무도 입지 않아요 |
| `shell.mjs` | 머리 모양에 맞춘 두건, 투구, 귀 |

| 사람 | 지금 모습 | 남은 일 |
| --- | --- | --- |
| 유찬 | 갈색 짧은 머리, 빨간 깃 흰 운동복 | **임시 모습.** 머리는 재민의 것을 뒤집어 물들였어요. 원화가 나오면 바꿔요 |
| 나세라 | 금빛 귀 투구와 청록 갑옷 | 말 걸기, 씨앗 가게 일 |

저장해 둔 옷: `ear-hood`(귀 달린 두건과 모래색 로브), `nasera-daily`(나세라의 크림색 예복), `nasera-sleek`(검정과 금색의 세련된 갑옷. **시안**, 운영자가 고르기 전에는 섬에 세우지 않아요).

새 주민은 이렇게 더해요.

1. 예전 그림(`public/assets/lounge/chibi/`)에서 머리, 색, 상징 두세 가지를 고른다.
2. `cast/<이름>.mjs`를 만들고 앞, 옆, 뒤를 그려 본다. 운영자가 고른 뒤에 세운다.
3. `godot/main.gd`의 `VILLAGERS`에 이름과 서는 자리를 한 줄 적는다.

```
LOOK=1 node godot-forge/people/make.mjs godot/raw/friends nasera 그림.png 0,0.6,1.6,3
node godot-forge/people/make.mjs godot/raw/friends
godot --headless --path godot --script bake.gd
```

친구 모델이나 옷을 다시 만들었으면 `friends.mjs` → `clothes/make.mjs` → `people/make.mjs` → `bake.gd` 순서로 해요.
