# 코드로 짓는 사람들

![나세라](../../handover/design/img/island-3d/nasera.webp)
![가붕](../../handover/design/img/island-3d/gabung.webp)
![럭스](../../handover/design/img/island-3d/lux.webp)
![첫날에 만나는 다섯 사람](../../handover/design/img/island-3d/first-day.webp)

원화가 아직 없는 친구와 주민을 짓는 곳이에요. 친구들의 깨끗한 얼굴에 머리색, 피부색, 눈색을 바꾸고 옷과 갑옷, 모자를 입체로 지어요. 그림 한도를 쓰지 않아요.

| 폴더 | 무엇 |
| --- | --- |
| `cast/` | 섬에 서 있는 사람. 파일 하나가 한 명 |
| `saved/` | 마음에 들어 남겨 둔 옷. 아직 아무도 입지 않아요 |
| `armour.mjs` | 어깨 갑옷, 팔목 보호대, 정강이 갑옷, 망토, 머리 가닥 |
| `shell.mjs` | 머리 모양에 맞춘 두건, 투구, 귀 |
| `hair.mjs` | 앞머리 넘기기, 물결치는 긴 머리, 낱낱의 가닥, 머리띠 |
| `paint.mjs` | 얼굴에 그리는 것: 활짝 웃는 입, 다문 미소, 흉터와 눈썹 |
| `portraits.mjs` | 예전 원화를 대화창 크기로 자르기 |

| 사람 | 지금 모습 | 남은 일 |
| --- | --- | --- |
| 유찬 | 갈색 짧은 머리, 빨간 깃 흰 운동복 | **임시 모습.** 머리는 재민의 것을 뒤집어 물들였어요. 원화가 나오면 바꿔요 |
| 나세라 | 검정과 금색의 귀 투구, 날개 어깨 갑옷, 초록 장부. 저울은 씨앗을 팔 때만 꺼내요 | 씨앗 가게 일 |
| 가붕 | 은금 갑옷과 닻 무늬 남색 망토. 어두워지면 등불을 들어요 | 등대 일. 지금은 광장을 돌며 말을 걸어요 |
| 럭스 | 긴 금빛 곱슬머리, 파란 앞치마와 장화, 은금 어깨 갑옷. 다가가면 종을 울려요 | 기록 재기, 낚싯대 빌려주기 |
| 미스 포츈 | 삼각 모자와 산호색 물결머리. 부두 끝에서 금화를 보여 줘요 | 배 태우기, 이름 묻는 첫 장면 |
| 신짜장 | 높이 묶은 머리, 은색과 남색 갑옷, 편지 가방 | 편지 배달, 부두 마중 |
| 신형만 | 곱슬머리와 짙은 눈썹, 연보라 양복, 열쇠 꾸러미 | 집터 고르기 |
| 베아트리스 | 돌돌 만 연노랑 머리, 산딸기색 망토, 낡은 책 | 박물관에 물건 받기 |
| 샹크스 | 붉은 머리와 검은 망토, 나무 잔 | 저녁밥과 주점 |

저장해 둔 옷: `ear-hood`(귀 달린 두건과 모래색 로브), `nasera-daily`(나세라의 크림색 예복), `nasera-gold`(나세라의 첫 금빛 갑옷).

새 주민은 이렇게 더해요.

1. 예전 그림(`public/assets/lounge/chibi/`)에서 머리, 색, 상징 두세 가지를 고른다.
2. `cast/<이름>.mjs`를 만들고 앞, 옆, 뒤를 그려 본다. 운영자가 고른 뒤에 세운다.
3. 손에 매다는 물건은 `hang` 조각으로 만들고 고리를 `[-0.405, 0.505, 0.09]`에 둔다. **늘 들고 다니지 않고 쓸 때만 꺼낸다.**
4. `godot/main.gd`의 `VILLAGERS`에 이름과 서는 자리를 한 줄 적는다.
5. 말을 걸 수 있게 하려면 `godot/talk.gd`의 `WORDS`에 대사를, `godot/people/portrait-<이름>.webp`(797×645, 아래에 붙임)에 예전 원화를 둔다.
6. 인사할 때 꺼내는 물건은 `hang` 조각으로 만들고 `godot/figure.gd`의 `GREET`에 기울기와 흔들림을 적는다.
7. 밝은 머리는 `godot/figure.gd`의 `FAIR`에 이름을 적는다. 적지 않으면 검은 머리에 맞춘 색 보정이 들어가 탁해진다.

```
LOOK=1 node godot-forge/people/make.mjs godot/raw/friends nasera 그림.png 0,0.6,1.6,3
node godot-forge/people/make.mjs godot/raw/friends
godot --headless --path godot --script bake.gd
```

친구 모델이나 옷을 다시 만들었으면 `friends.mjs` → `clothes/make.mjs` → `people/make.mjs` → `bake.gd` 순서로 해요.
