# 그웬 미용실

친구 누구에게나 씌울 수 있는 머리를 짓는 곳이에요. 색은 여기서 칠하지 않아요. 모두 같은 회색으로 짓고, 게임이 고른 색을 입혀요(`godot/salon.gd`, `godot/shaders/doll.gdshader`).

| 파일 | 하는 일 |
| --- | --- |
| `cuts.mjs` | 머리 한 가지가 한 줄. 이름, 걸리는 철, 그웬의 한마디, 짓는 법 |
| `tools.mjs` | 묶음, 똥머리, 땋기, 곱슬, 앞머리 같은 연장 |
| `bare.mjs` | 친구들의 이마와 눈썹. 원래 앞머리 밑에는 이마가 비어 있어서, 온전한 호현의 이마를 본으로 메우고 눈썹을 따로 얹어요 |
| `make.mjs` | 짓고 저장하고 달을 나눠요 |
| `check.mjs` | 모두에게 씌워 구멍, 눈 가림, 옷 뚫림을 찾아요 |

새 머리를 더하는 법

1. `cuts.mjs`에 한 줄을 적고 그려 본다. `HUE`는 색, `WHO`는 씌울 친구.
2. 저장하고 검사한다. 걸리는 것이 하나라도 있으면 고친다.
3. 굽고 게임에서 확인한다.

```
LOOK=1 HUE=b4937a WHO=minseo node godot-forge/salon/make.mjs godot/raw/friends h_bubble 그림.png 0.4,2.6
node godot-forge/salon/make.mjs godot/raw/friends
node godot-forge/salon/check.mjs godot/raw/friends
godot --headless --path godot --script bake.gd -- people h_ bare-
godot --headless --path godot --script check_salon.gd
```

꽃잎처럼 갈라진 앞머리와 빗살 같은 앞머리는 두 번 지적받았어요. 굵기와 길이가 다른 가닥을 섞어요. 친구 모델을 다시 만들면(`friends.mjs`) 여기도 다시 돌려요.
