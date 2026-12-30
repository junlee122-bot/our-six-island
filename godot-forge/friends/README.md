# 친구 여덟 명의 원화와 모델

![아홉 명](../../handover/design/img/island-3d/friends.webp)

여덟 명 모두 원화와 모델이 있어요. 유찬은 2026년 12월 28일에 마지막으로 들어왔어요. 채린은 코드로 지었어요(`godot-forge/people/cast/chaerin.mjs`).

화풍은 `seungjun.jpg`, `minjae.jpg`로 정했어요(3등신, 매끈한 얼굴, 팔을 벌린 자세). 새 친구도 이 두 장과 같은 비율·얼굴로 그려야 옷이 서로 맞아요.

순서: 원화 1장 → 트리포 `image_to_model`(v3.5, 20만 면, 그림자 제거) → `segment_model`(balanced) → GLB를 `<친구>-seg.glb`로 이 폴더에 → `friends.mjs` → `mend.mjs`(호현과 유찬의 뜯긴 목선을 깁는다).
안경은 원화에 그리지 않고 `looks.mjs` 치수로 따로 만들어요. 글만으로 모델을 뽑으면 머리가 잘려서 쓰지 않아요.

## 모두 한 식구처럼

원화가 비슷해도 3D로 바꾸면 머리 크기가 30%까지 달라져요. 그래서 `friends.mjs`가 **마네킹 하나**(`looks.mjs`의 `FIT`)에 모두 맞춰요.

| 맞추는 것 | 값 |
| --- | --- |
| 귀까지 얼굴 폭 | 73cm |
| 턱 높이 | 84.8cm |
| 가운데에서 손끝까지 | 43cm, 높이 50cm |
| 피부색 | 모두 같은 한 가지 |
| 검은 머리와 검은 옷 | 주름이 보이게 같은 만큼 밝힘 |

머리 모양에 따라 키는 156~161cm로 조금씩 달라요. 새 친구나 주민을 넣은 뒤에는 꼭 나란히 세워 치수를 봐요.

    node godot-forge/lineup.mjs godot/raw/friends 나란히.png

공통 글: same chibi vinyl figure family as the reference: same three-heads-tall body, same head shape, same smooth face with big amber-brown almond eyes, blush and small smile, same A-pose with arms away from the body and legs apart, same plain light grey background, soft even light, no glasses, no text.

| 친구 | 남길 느낌 | 새 모습 |
| --- | --- | --- |
| 도원 | 빨간 단발 | cherry-red chin-length bob, soft see-through bangs, inward curls; black relaxed tee with a small white four-petal flower; black high-waisted shorts; white socks, black canvas sneakers |
| 강재 | 어깨까지 오는 검은 머리, 갈색 안경 | black shoulder-length wolf cut, centre-parted airy fringe; charcoal sleeveless knit top; black shorts; white sneakers |
| 민서 | 긴 검은 생머리, 동그란 안경 | very long straight glossy black hair with full soft bangs; loose cream shirt with rolled sleeves; dark shorts; white socks, black loafers |
| 유하 | 짧은 검은 머리 | short black textured hair with a light fringe; black tee; dark olive cargo shorts; white socks, black sneakers |
| 호현 | 옆으로 넘긴 머리, 파란 재킷 | black side-swept hair showing the forehead; deep blue bomber jacket over a white tee; charcoal trousers; white sneakers |
| 채린 | 초코색 물결머리, 토마토 머리핀 | 원화 없이 `godot-forge/people/cast/chaerin.mjs`에서 코드로 지었어요. 크림색 블라우스, 토마토 빨강 원피스 |
| 유찬 | 흰 운동복과 빨간 깃 | dark brown short soft hair; white track jacket, red collar, two navy sleeve stripes; dark brown trousers; white sneakers |

## 얼굴 맑게

원화는 깨끗해도 3D로 바꾸면 앞머리와 눈썹 그림자가 이마에 줄처럼 번지고, 얼굴 그림이 잘게 쪼개져 눈가가 톱니처럼 뜯겨요. `godot-forge/face.mjs`가 세 가지를 해요.

1. 얼굴 앞면의 잔주름을 펴요. 귀, 코, 입 모양은 그대로예요.
2. 앞면 전체를 **이음매 없는 그림 한 장**으로 바꾸고, 피부를 고른 색으로 다시 칠해요. 볼의 홍조는 남겨요.
3. **눈은 원화에서 떼어** 크기와 자리를 맞춰 다시 입혀요. 두 눈을 못 찾거나 크기가 어긋나면 멈추고 알려요.

피부색은 `looks.mjs`의 `FIT.skin` 하나로 얼굴, 팔, 다리가 함께 바뀌어요. 고치기 전 모습은 `RAW=1`로 볼 수 있어요.
