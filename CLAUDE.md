# 범타듀 밸리 저장소 메모장

두 게임이 함께 들어 있다. 새 대화를 시작하면 이 쪽부터 읽고, 자세한 것은 적힌 문서를 연다.

| | 어디 | 상태 |
| --- | --- | --- |
| **범타듀밸리2 (모시모시 섬)** | `godot/`, `godot-forge/`, `moshi-server/`, `handover/design/design-island-3d.md`와 그 아래 58장 | 지금 만드는 새 게임. 고도 4.8. 시험 서버가 떠 있다. 친구들과의 인터넷 시험과 정식 서버는 아직이다 |
| 범타듀밸리1 (웹 게임) | `app/`, `server/`, `supabase/`, `HANDOVER.md` | 친구들이 놀고 있다. **건드리지 않는다.** 고쳐 달라고 할 때만 고친다 |

## 함께 일하는 방법

- 쉬운 한국말로 짧게 설명한다. 개발 용어는 풀어서 쓴다.
- "ㄱㄱ", "전에 하던 대로"라고 하면 계획을 다시 묻지 않고 바로 한다.
- 만든 그림과 화면은 말로만 하지 말고 보여 준다.
- 해 보지 않은 것, 재 보지 않은 숫자는 그렇다고 적는다. "됐다"는 여섯 가지로 나눠 말한다: 만들었다 / 자동 검사 / 진짜 윈도우 / 인터넷 두 컴퓨터 / 시험 서버 / 정식 서버.
- **구현과 합치기는 클로드, 기획·독립 검토·윈도우 시험·시험 서버 운영은 GPT가 돕는다.** 운영자가 직접 정한 것이 늘 먼저다. 받은 제안은 그대로 / 고쳐서 / 있는 것과 합침 / 보류 / 빼자고 제안 / 운영자가 정할 것으로 나누고, 받은 버그는 직접 확인한다(`33-review-and-plan.md`). 일을 마치면 커밋 번호, 한 일, 설계와 달라진 점, 검사 결과, 확인 못 한 것, 검토받을 것, 다음 차례를 남긴다.

- **기능, 장소, 일정, 동작을 바꿀 때마다 영향받는 주민의 말과 행동을 같은 작업에서 고친다**(운영자가 정함). 직접 본 일, 들은 일, 모르는 일을 나누고, 예전 말 가운데 새 사실과 어긋나는 것도 찾는다. 바뀐 말이 0줄이면 왜 0줄인지 설계 문서에 적는다(본보기: 54장의 "영향을 받은 주민과 말"). 앞으로 올 주민도 같은 기준이다. **새 일이나 동작을 넣을 때는 도중에 말을 건 순간도 본다**(57장): 멈춘 손, 그 대목의 말, 다시 부를 때, 남은 일, 함께한 기억의 단계, 어긋나는 예전 말. 작가가 채울 것은 `check_first.gd -- next list`가 적는다.

## 새 섬에서 정한 것

- 전부 3D. 동물의 숲처럼 느긋하고 하나하나 만져 보는 **느낌**을 목표로 하되, 특정 게임의 캐릭터, 장소, 화면, 동작을 베끼지 않는다.
- 설치해서 쓰는 게임이다. 서버와 패치는 운영자 한 사람이 맡고, 친구는 켜기만 하면 새 내용을 받는다. **윈도우와 맥이 같은 섬에서 논다**(`37-auto-patch.md`). 서명하는 비밀 열쇠는 저장소, GitHub, 게임, 서버 어디에도 두지 않는다.
- 섬은 하나, 친구는 아홉 명(승준, 도원, 강재, 민서, 민재, 유하, 호현, 유찬, 채린). 유하는 예전 재민(파일 이름은 `jaemin` 그대로), 채린은 토마토를 좋아하는 새 친구다. 설계 숫자는 아직 여덟 명 기준이다. 모두 같은 범과 **침대 하나와 작은 부엌뿐인 집**에서 시작한다. **접속한 친구만 마을에 있고, 다른 친구로는 들어갈 수 없다.** 들어오는 방법은 이름이 적힌 초대 코드(`5-patch-server.md`). 켜면 침대에서 깨고, 끄면 이불을 덮고 잔다(`godot/nap.gd`). **맨 처음 한 번만 배를 타고 온다**(건너편 선착장에서 모습을 정하고 떠난다: `godot/boarding.gd`, `quay.gd`, `arrival.gd`, `31-first-day-and-order.md`. 상이나 정, 미쿠의 공연과 잇지 않는다). **호현은 몇 번째로 오든 나세라가 맞고**("실례지만… 저희, 어디서 만났던가요?"), **민재는 요동이를 닮은 배를 탄다.** 입도가 연애 상대를 정하지 않는다. 예전 기록은 옮기지 않는다.
- 주민은 설계상 29명, 지금 게임에는 22명이 모두 산다. **새 섬은 여덟 명, 일곱 집에서 시작하고 나머지 열넷은 날마다 낮에 오다가 하나씩 이사 온다**(운영자가 정함, 간격은 시험값. 지금 시험 섬은 그대로, 새 방식은 빈 섬에서 확인하고 새 정식 섬부터. 날마다 두세 명은 그날만의 산책, 잡담, 광장 활동을 한다. `35-moving-and-together.md`. **섬 장부와 나루, 뚜깡, 차롱의 이사까지 만들었다**: 서버 설정 `ISLE=few`가 빈 섬에서 처음 한 번만 뜻이 있다. 시험 섬에는 적지 않는다). 주민의 이야기는 친구마다 따로, 세상의 변화는 섬에 한 번. **차롱(찻집), 뚜깡(대장간), 몽글(목장)은 이름부터 새로 지은 우리 주민**이고 메르시, 오른, 닐라 자리를 맡는다. 유명 캐릭터의 모습은 더 옮기지 않고, 아직 모습이 없는 일곱 자리(봇치, 츠나데, 야니네코, 나모, 하쿠, 잔나, 쿠도 신이치)는 어떻게 할지 정하지 않았다.
- **이 섬에 사는 이는 모두 성인이다.** 학교 이야기나 아이 같은 모습은 쓰지 않는다.
- 주민과는 모두 처음 보는 사이다. **나세라와 호현만** 전생에 함께 산 것 같은 깊은 썸이고 정 40에서 시작한다. "여보"는 쓰지 않고, 나세라가 먼저 고백하지 않는다.
- 럭스, 샹크스, 가붕, 미스 포츈, 볼리바스는 호현을 소문 속 "전설의 어부"로 알아본다.
- 겪지 않은 일을 편지나 대사가 먼저 말하지 않는다(`19-letters.md` 끝의 표). 연애는 여는 날부터 있다. 신형만과 봉미선은 부부, 베아트리스와 쿠도 신이치는 깊은 우정이다. 장면은 볼 뽀뽀까지. **한 섬에서 한 주민은 한 번에 한 사람하고만 사귀고 결혼한다.** 수락되어 서버에 먼저 확정된 한 쌍이다. 늦은 친구의 정, 등불, 다섯 장은 그대로다. 관계는 개인 기록이 아니라 서버의 섬 장부에만 적는다. **나세라에게는 호현만 고백할 수 있고, 정 100의 우산 장면까지 마친 뒤 호현이 직접 등불을 건넨다**(안 건네도 완결. 호현은 다른 주민과도 사귈 수 있다. 다른 친구는 나세라의 우정 다섯 장과 단짝 약속을 모두 본다). **헤어져도 정은 그대로, 다시 고백은 이레 뒤.** 알리지 않은 연인이 있으면 이름도 까닭도 말하지 않고 거절한다(`36-two-lanterns.md`. 아직 안 만들었다).
- 몇몇 주민은 떠나고 새로 오지만, 정이 들면 눌러앉는다. **새 손님이 누구인지는 운영자가 정한다.** 먼저 지어내지 않는다. 열세 명은 정해졌다(나루, 단추, 담이, 소담, 윤슬, 미래, 소루, 해원, 바대, 보름, 태오, 두리, 은도. `29-newcomers.md`. 두 명씩 보여 주며 넣는다. **나루, 단추, 담이는 들어왔다**: 낮에만 오는 손님이고 밤에는 배로 돌아간다. 나머지 열 명은 아직 없다). **새 주민은 여섯 표정 12컷, 겨울옷, 관련 대사까지 다 있어야 섬에 선다**(41장 "새 주민 준비물", `check_cast.gd`가 센다).
- **이야기와 달력의 기준은 `39-together-and-calendar.md`**: 주민이 내 화면에서만 다른 곳에 있으면 나도 남의 화면에서 빠진다(장면에 `secret`만 적는다). 날짜는 `kst.gd`에만 묻는다. 달력에는 정말 할 수 있는 행사만 적는다. 친구 생일은 여섯만 정해졌고(승준 1/22, 호현 7/10, 도원·민서 8/2, 강재 10/6, 민재 11/12) **유하, 유찬, 채린은 듣기 전에 짐작하지 않는다.** 낮과 밤은 60분으로 정했다(50분은 뺐다).
- **주민은 계속 늘어난다**(`41-growing-island.md`, 이전 장과 다르면 이 장이 먼저): 스물넷에 묶인 것을 만들지 않는다. 누가 있는지는 `godot/words/cast.json` 한곳, 저장과 서버는 바뀌지 않는 `id`만. **섬에 아무도 없으면 주민의 사회생활은 멈추고, 밀린 사건을 계산하지 않는다.** 새 주민의 합류는 운영자가 정한다.
- **허풍 카드만은 순위를 견준다**(운영자가 정함. 규칙은 1편 그대로, `27-cards.md`). 빚, 레벨, 하루 횟수 제한, 출석 상은 없다. 며칠 쉬어도 손해가 없다.
- **동물의 숲의 느긋함 + 스타듀밸리의 계절과 이야기.** 무엇을 가져오고 뺐는지는 `17-systems.md`. 새 시스템은 그 장 끝의 네 줄에 걸리는지 먼저 본다.
- 함께 쓰는 텃밭은 없다. 작물은 꽃처럼 내 마당에 심는다(괭이로 가는 밭을 더하는 제안은 `26-farming.md`, 아직 정하지 않음). 주민 편지는 정에 따라 달라진다(`19-letters.md`).
- 마을은 66,400㎡ 초승달 섬이다(`2-world.md`, 만드는 코드 `godot-forge/moshi/`). 지붕 위 큰 물건으로 가게를 알아본다.

## 그림과 에셋

- 캐릭터는 예쁜 것이 먼저다. 기준은 `godot-forge/friends/`의 승준과 민재. 예전 그림과 똑같을 필요는 없고 비슷한 느낌이면 된다. 주민은 `public/assets/lounge/chibi/`의 예전 그림에서 색과 상징을 가져와 **더 예쁘게** 짓는다(`godot-forge/people/README.md`). 마음에 든 옷은 `saved/`에 남긴다. 말을 걸면 뜨는 그림은 여섯 표정 원화 288컷(`40-seasons-and-faces.md`: 그림은 늘 **몸이 입은 옷**을 따르고, 설렘·수줍음·다정함은 대사가 이름을 부를 때만. **원화는 왼쪽 구석에 서고, 사람이 가려지면 카메라가 비켜 준다**). **주민 얼굴은 친구의 눈에 색만 바꾼 지금 얼굴을 지킨다**(새로 그려 봤지만 원래 것을 골랐다). **게임 안 얼굴은 또렷해야 한다**(얼굴에는 살결 번짐 효과를 걸지 않고, 곁에 있는 사람은 배경 흐림에 넣지 않는다). 얼굴에 턱선을 긋지 않고, 3D로 바꾸며 번지고 뜯긴 얼굴은 `face.mjs`가 원화의 눈을 다시 입혀 고친다. 새 친구와 주민도 얼굴을 크게 보고, 피부가 어두워지지 않았는지 확인한다. **크기와 피부색은 마네킹 하나(`looks.mjs`의 `FIT`)에 모두 맞추고, `lineup.mjs`로 나란히 세워 확인한다.** 주민도 같다.
- **동물은 사람 얼굴을 닮지 않게, 작은 콩알 눈으로 순하게** 짓는다. 눈을 감을 때는 뜬 눈에 맞춘 굴곡이 빛을 받지 않게 한다(`bake.gd`의 `closed`).
- 안경은 원화에 그리지 않고 따로 만들어 얼굴에 맞춘다.
- **무엇을 가져오든 우리 마을에 맞추는 일곱 단계를 거친다.** 새로 만드는 쪽이 예쁘면 새로 만든다. 단계와 살펴본 곳은 `handover/design/island-3d/16-sources.md`.
- 물고기, 곤충, 가구는 색만 바꾼 같은 모양을 두지 않는다.
- 옷은 `godot-forge/clothes/rails/`에 철마다 나눠 걸고 코드로 짓는다. 한 벌이 한 줄이라 계속 더한다. 명품과 쇼핑몰은 흐름만 참고하고 상표, 로고, 고유 무늬는 쓰지 않는다. **차분한 색, 한 벌에 장식 하나. 꽃무늬나 알록달록한 옷은 넣지 않는다. 거리 옷과 일본 고스는 조금 더 과감하게(먹색·와인색·크림색 안에서)**(`20-clothes.md`).
- 머리는 `godot-forge/salon/cuts.mjs`에 한 줄이 한 가지다. 더한 뒤에는 `check.mjs`와 `check_salon.gd`로 아홉 명 모두에게 씌워 **얼굴과 옷이 깨지지 않는지** 본다. 효과음 후보 659개는 `assets/sfx`에 있고(CC0), **운영자가 들어 보고 고른 것만** 게임에 넣는다.
- **로고와 앱 그림**(52장): 범의 ㅂ이 호랑이 얼굴, 2가 꼬리, 이름이 배를 탄다. 그리는 코드는 `godot-forge/brand/`. 윈도우 설치 화면은 같은 그림으로 "배 한 번 타기"다. 친구에게 보내는 안내서는 `godot-forge/guide/`(**아직 최종본이 아니다. 보내기 전에 마지막으로 고친다.** 게임의 단추나 조작이 바뀌면 안내서도 함께 고친다). 앱 그림은 꾸러미로 못 바꾼다.
- **카메라는 어디서나 하늘부터 발밑까지 막지 않는다**(끌기, 낚시 중에는 오른쪽 단추). 하늘은 `godot/shaders/sky.gdshader`(해, 노을, 달, 별, 구름), 바다가 하늘빛을 되비춘다. 꽃 언덕 서쪽 벤치는 노을을 바라본다.
- 방은 섬 안에 있어야 한다. 방 둘레에는 풀밭과 나무(`godot/garden.gd`), 창밖에는 언덕과 하늘을 둔다. 허공에 뜬 방은 만들지 않는다.
- 움직임은 모두 새로 만든다(`14-motions.md`). 화면은 `15-screen.md`를 따른다.
- 트리포는 필요하면 쓴다. 원화 한도에 걸리면 다른 유료 서비스로 돌아가지 말고 기다린다.
- 밖에서 가져온 것은 `CREDITS.md`(처음 가져올 때 만든다)에 이름, 주소, 라이선스, 고친 점을 적는다.

## 꼭 지키는 것

- **저장소가 공개다.** 비밀 값, 토큰, 활성화 코드, 이메일, 친구 사진, 친구별 잔액이나 진행 기록을 올리지 않는다. 생일은 월과 일만.
- **진짜 결제, 서버 올리기, 살아 있는 데이터 고치기는 운영자가 따로 말할 때만.** 섬 서버의 단추(`.github/workflows/moshi.yml`)도 누르지 않는다. 떠 있는 시험 섬의 이름, 저장, 열쇠, 백업, 기록 폴더(`MoshiIslandTest-0ac00fa`)를 바꾸지 않고, 새 시험 서버를 만들지 않는다. 섬 주소는 저장소와 대화에 적지 않는다. 루트의 `npm run server:deploy`는 **1편 것**이다(`32-test-island.md`). 사본(`backup.mjs save`)은 저장소 밖에 둔다.
- `main`에 올리면 웹 게임이 배포될 수 있다. 새 섬 작업은 작업 브랜치에만 올린다. `main`, 서버 올리기, 풀 리퀘스트는 허락을 받는다.
- 실제 친구 계정과 살아 있는 마을 저장으로 시험하지 않는다. 편지, 방명록, 채팅은 읽지 않는다.
- 다른 저장소를 살펴볼 때는 읽기만 하고 실행하지 않는다.

## 자주 쓰는 명령

```
node godot-forge/moshi/forge.mjs <크로미움> godot/raw   # 섬 모양 만들기
godot --headless --path godot --script bake.gd     # 장면 굽기
node godot-forge/from.mjs                          # 구워 둔 섬, 방, 물건이 지금 코드로 구운 것인지 (다르면 나눠 줄 판을 만들지 않는다)
godot --headless --path godot --script check.gd    # 모든 길 걸어 보기
godot --headless --path godot --script check_land.gd  # 섬을 다시 만든 뒤: 나무와 바위 4,047개가 제자리인지, 감나무 다섯 자리
node godot-forge/check_signs.mjs <크로미움> [godot/raw]  # 간판 53개가 모두 우리 글꼴인지
godot --headless --path godot --script check_fish.gd  # 저절로 스물네 번 낚아 보기
godot --headless --path godot --script check_catch.gd  # 낚은 것: 잡는 순간 내 것, 담기와 놓아주기, 마리마다 길이, 꽉 찬 가방, 도중에 끄기
godot --headless --path godot --script check_parcel.gd  # 친구 봉투와 맞바꾸기: 늦은 대답, 겹친 대답, 꽉 찬 가방, 예전 기록
node --experimental-strip-types --no-warnings moshi-server/check_parcel.mjs  # 봉투와 맞바꾸기의 섬 장부: 한 번만, 사본, 아무렇게나 400개 섬
node moshi-server/parcel.mjs <고도>                 # 게임 두세 개로 봉투, 맞바꾸기, 서버 쓰러짐, 예전 기록 고르기
godot --headless --path godot --script check_album.gd  # 회관 사진과 쪽지: 모든 화면과 단추, 방에 있는 친구는 그대로, 내린 사진, 옛 섬
godot --headless --path godot --script check_snap.gd  # 친해진 주민과 사진: 모두를 낮, 밤, 비에. 얼굴, 계산대, 그만두기, 지우기, 다른 컴퓨터
node --experimental-strip-types --no-warnings moshi-server/check_photos.mjs  # 사진의 섬 장부: 모두 좋다고 할 때만, 빼면 정말 없어지기, 사본
node moshi-server/photos.mjs <고도>                 # 게임 네 개로 셋이 찍고 걸고 내리기
godot --headless --path godot --script check_frame.gd  # 사진기와 액자: 사기, 세 벽에 걸기, 넓힌 집, 지운 사진, 친구가 본 벽 (-- quick 은 짧게)
godot --headless --path godot --script check_trinket.gd  # 모자와 가방: 모든 머리와 윗옷, 입어 보기, 사기, 모르는 것, 친구 화면 (우산은 check_brolly.gd -- caps)
godot --headless --path godot --script check_ankle.gd  # 바짓단과 신발: 1,656짝 모두
godot --headless --path godot --script check_reap.gd  # 수확 동작 스물네 가지: 손이 닿는지, 한 번만 들어오는지, 친구의 눈 (손 자리는 clips.mjs)
godot --headless --path godot --script check_paint.gd  # 집 바깥 칠하기: 아홉 집 × 27색, 처음 색, 값, 모르는 색, 친구 집
godot --headless --path godot --script check_shop.gd  # 가방, 팔기, 옷 사기, 저장 시험
godot --headless --path godot --script check_racks.gd  # 옷집 진열: 상설 8, 신발 2, 제철 4, 선물은 못 사기, 새벽 5시
godot --headless --path godot --script check_presents.gd  # 주민 선물: 건네기, 미루기, 입고 만난 날의 인사, 친구마다 따로
godot --headless --path godot --script check_farm.gd  # 작은 밭: 괭이, 칸, 심는 철, 물과 거름, 특이한 품종, 중복 수확
godot --headless --path godot --script check_stitch.gd  # 자수: 모든 윗옷의 가슴과 소매, 떼고 다시, 허리 틈
godot --headless --path godot --script check_brolly.gd  # 우산: 모든 머리에서 우산대와 천이 머리를 뚫지 않는지 (머리나 모자를 더하면 먼저 bake_brolly.gd)
godot --headless --path godot --script check_hall.gd  # 섬에 하나인 박물관: 맡기는 중, 먼저 맡긴 이웃, 끊김, 혼자일 때, 발밑 연못과 물속 들여다보기
node --experimental-strip-types --no-warnings moshi-server/check_museum.mjs  # 박물관 장부: 한 번만, 옛 기증자, 되돌리기, 사본
node moshi-server/museum.mjs <고도>                 # 게임 두 개로 같은 잉어를 동시에 맡기기
godot --headless --path godot --script check_salon.gd  # 미용실, 모든 머리를 모두에게 씌워 보기
godot --headless --path godot --script check_sit.gd  # 모든 벤치와 바닥에 앉아 보기
godot --headless --path godot --script check_moves.gd  # 모든 계단 오르내리기, 턱 넘기
godot --headless --path godot --script check_hands.gd  # 줍기, 모두에게 선물하기, 팔고 받기
godot --headless --path godot --script check_feel.gd  # 모두가 열 가지 마음을 서서, 앉아서
godot --headless --path godot --script check_haul.gd  # 마당 물건 옮기기, 차, 눕기 (-- leans 붙이면 모든 벽과 나무에 기대기)
godot --headless --path godot --script check_play.gd  # 곤충, 기르기, 만들기, 놀이 (-- swim 붙이면 물가 일흔 곳)
godot --headless --path godot --script check_rooms.gd  # 가게 드나들기, 모든 의자와 만질 것
godot --headless --path godot --script check_home.gd  # 친구 집 아홉 채, 가구, 넓히기, 2층
godot --headless --path godot --script check_looks.gd  # 방의 모습 세 칸: 층마다 따로, 수 세기, 꽉 찬 디스크, 앉은 친구, 막힌 길, 넓힌 집, 모든 단추 (-- slots, count, safe, ways, page로 나눠서)
godot --headless --path godot --script check_yut.gd  # 윷놀이 규칙 사백 판, 멍석에서 여섯 판, 예림이 들고 나기
godot --headless --path godot --script check_cards.gd  # 허풍 카드 아홉 판 (규칙 대조는 check_liarsbar.gd)
godot --headless --path godot --script check_bond.gd  # 정, 편지, 공책의 이웃과 편지 (마흔 날을 돌려 본다)
godot --headless --path godot --script check_story.gd  # 몽글의 이야기 다섯 장을 두 가지 대답으로, 양 떼
godot --headless --path godot --script check_stray.gd  # 이야기 도중에 나가기: 가게, 집, 이웃 문, 잠자리, 첫 화면. 멈춤 없이 접히고 다른 문과 이야기가 열리는지
godot --headless --path godot --script check_tales.gd  # 뚜깡과 차롱의 다섯 장: 두 친구의 두 대답, 도중에 떠나기, 다음 만남
godot --headless --path godot --script check_seeds.gd  # 나세라의 일반편과 호현 전용편: 두 대답, 도중에 떠나기, 서로 섞이지 않기 (-- story, duet, leave, two로 나눠서)
godot --headless --path godot --script check_beam.gd  # 가붕과 럭스의 다섯 장씩, 등대가 밤마다 보내는 내 신호 (-- tell gabung, tell lux, leave gabung, leave lux, light로 나눠서)
godot --headless --path godot --script check_crumb.gd  # 프리렌의 다섯 장: 두 대답, 도중에 일어나기와 떠나기, 정 14의 대답이 정 100에
godot --headless --path godot --script check_errand.gd  # 작은 부탁 열두 가지와 다음 날의 인사: 모든 대답, 도중에 떠나기, 거기 없던 친구, 새벽 5시 (-- rules, scenes, quits로 나눠서)
godot --headless --path godot --script check_welcome.gd  # 오래 못 온 친구에게 세 줄: 168시간, 한 번만, 정말 있는 소식만
godot --headless --path godot --script check_visit.gd  # 몽글의 집 방문: 거절, 문 앞, 도중에 나가기, 세 크기의 집
node godot-forge/words.mjs                         # 설계 문서의 대사와 편지를 고친 뒤, 게임이 읽는 파일로
godot --headless --path godot --script check_boarding.gd  # 첫 배 전: 모습 정하기, 선착장에서 걸어가 타고 떠나기, 건너뛰기, 도중에 끄기, 미쿠색, 안경
godot --headless --path godot --script check_arrival.gd  # 첫 입도: 호현과 나세라, 민재의 배, 세 갈래 대답, 건너뛰기, 도중에 끄기, 밤과 비
godot --headless --path godot --script check_guests.gd  # 손님: 때마다 어디 서는지, 눈앞에서 사라지지 않는지
godot --headless --path godot --script check_stay.gd  # 누가 사는지: 모두 사는 섬, 여덟 명의 섬, 나루가 온 섬. 종이배 두 대답
godot --headless --path godot --script check_days.gd  # 주민의 하루: 모든 길, 때가 바뀔 때, 방에 있을 때, 오늘 나들이 (-- roads, turns, rooms, today로 나눠서)
godot --headless --path godot --script bake_ways.gd  # 주민이 걷는 길 다시 재기 (섬이나 가게 문을 옮긴 뒤)
godot --headless --path godot --script check_settle.gd  # 뚜깡과 차롱의 이사: 모두 사는 섬에는 없는지, 불씨와 우리는 차, 깃발, 네 가지 첫마디, 방의 장
godot --headless --path godot --script check_supper.gd  # 당근 수프: 밭에서 돗자리까지, 도중에 떠나기, 다음 날, 돗자리 둘레
godot --headless --path godot --script check_ride.gd  # 요동이: 민재만, 어디서 내려도 걸을 수 있는지 (-- tight: 좁은 자리만)
godot --headless --path godot --script check_odds.gd  # 서로 걸리던 작은 일들: 서 있는 자리에 오는 주인, 이야기 중에 저문 날, 지난 사진, 눈덩이 둘, 옷장 닫기, 답 없는 초대, 요동이의 비탈
godot --headless --path godot --script check_look.gd  # 섬 곳곳에서 하늘부터 발밑까지 둘러보기
godot --headless --path godot --script check_hill.gd  # 비탈에서 언덕이 몸을 가리지 않는지, 둑에 어깨가 파고들지 않는지
godot --headless --path godot --script check_shore.gd  # 물가 규칙: 모래는 걸어서, 둑은 위에 서거나 헤엄, 들어간 곳은 모두 나올 수 있는지
godot --headless --path godot --script check_save.gd  # 저장이 깨졌을 때 (저장을 고치면 꼭)
godot --headless --path godot --script check_pages.gd  # 두 기기와 섬의 기록: 갔다가 돌아오기, 늦은 답, 답만 사라졌을 때, 다른 기기에서 바꾼 때 (약 8분)
godot --headless --path godot --script check_quit.gd  # 끄기: 취소한 요청이 다음 침대까지 안 남는지, 창의 X, 저장 못 했을 때
godot --headless --path godot --script check_safe.gd  # 성급하게 눌러도 잃지 않기: 잠자리, 낚시와 곤충, 차, 지도, 증축, 선물
godot --headless --path godot --script check_loss.gd  # 가방, 창고, 기록이 새지 않는지. 옛 방 서른두 칸의 자리
godot --headless --path godot --script check_share.gd  # 친구 집과 마당: 들은 그대로, 안에 있는 동안 바뀌기, 자는 친구
godot --headless --path godot --script check_talk.gd  # 모두의 모든 대답 단추, 날씨가 바뀐 뒤 누르기, 화면 크기 셋, 원화가 아무도 가리지 않는지
godot --headless --path godot --script check_eaves.gd  # 회관의 네 철: 매듭, 커튼 끈, 찻잔을 들면 움직이는 차탁(혼자와 둘)
godot --headless --path godot --script check_invite.gd  # 초대 정보를 못 적었을 때
godot --headless --path godot --script check_nests.gd  # 주민 집: 때마다 어디 있는지, 문 두드리기, 함께 하는 일, 다음 날 (-- hours, 또는 방 이름 몇 개씩)
godot --headless --path godot --script check_snags.gd  # 문, 부두, 개울, 지도, 미용실, 뛰는 중, 벽 앞, 비와 눈, 화질
godot --headless --path godot --script check_day.gd  # 섬의 하루: 한국 새벽 5시, 달과 해의 끝, 윤년, 빠른 시계 (TZ=America/New_York 등을 앞에 붙여 다른 시간대로도)
godot --headless --path godot --script check_year.gd  # 회관 달력과 내 수첩: 여섯 친구의 생일, 명절, 모임, 내 것만 보이는 것
godot --headless --path godot --script check_feast.gd  # 친구 생일: 케이크와 초, 새벽 5시, 7월 10일의 씨앗 가게, 요동이 고깔
godot --headless --path godot --script check_morrow.gd  # 행사 다음 날: 남은 탁자와 물통, 기억하는 이웃, 처음 만난 날
godot --headless --path godot --script check_signs.gd  # 생일 방명록: 케이크 옆, 일주일 동안 달력에서, 저마다 한 권
godot --headless --path godot --script check_hearth.gd  # 화롯가 수프: 혼자, 친구와, 늦게, 줄이 끊겼을 때, 다음 날
godot --headless --path godot --script check_spring.gd  # 봄 나비: 꽃잎 놓기와 접기, 한쪽 빌리기, 빨랫줄, 달력, 다음 날
godot --headless --path godot --script check_lights.gd  # 여름 불꽃: 아홉 자리, 20초와 64초, 늦게 오기, 이야기 중, 물결 종이, 다음 날
godot --headless --path godot --script check_harvest.gd  # 이름이 긴 채소: 혼자와 아홉 명, 자리 열고 닫기, 그림자극, 뚜깡의 받침, 다음 날과 다음 해
godot --headless --path godot --script check_letters.gd  # 겨울 편지: 접고 펴기, 이웃의 답장, 내년의 나, 친구와 바꾸는 화면, 가려야 할 글, 다음 해
godot --headless --path godot --script check_season.gd  # 섬의 계절: 나무 열 가지, 낙엽, 눈이 쌓이고 녹는 때, 모두에게 같은지 (나무를 고치면 먼저 bake.gd -- season)
godot --headless --path godot --script check_damp.gd  # 젖은 머리와 옷깃의 눈: 우산, 처마, 불 앞, 털기와 떨기, 이웃의 날씨 한마디
godot --headless --path godot --script check_price.gd  # 물고기 값: 지금 값 그대로인지, 물가마다 한 번 물 때 얼마인지 (-- proposal 은 받은 제안가와 견주기)
godot --headless --path godot --script check_waters.gd  # 물고기가 나오는 물가, 철, 때: 모든 물가, 던진 뒤 밤이 낮이 될 때, 공책의 물고기 쪽, 냄비와 박물관
godot --headless --path godot --script check_pavilions.gd  # 운세 천막, 바람 관측소, 강물 과수원: 모든 단추와 쪽지와 하늘, 저장에 아무것도 안 남는지
godot --headless --path godot --script check_water.gd  # 헤엄과 자맥질이 그대로인지 (check_coast_walk.gd -- target 은 받은 설계의 목표)
godot --headless --path godot --script check_bite.gd  # 먹을 것을 선물하면: 이야기가 끝난 뒤 한입, 삼킨 다음 한마디
godot --headless --path godot --script check_sky.gd  # 천천히 바뀌는 하늘: 매시 33분, 43분 12초, 57분의 새벽빛
godot --headless --path godot --script check_trade.gd  # 가게가 파는 시간, 늦게까지 여는 집, 주인의 잠깐 외출, 문의 팻말, 시작한 장은 안 닫히는지
godot --headless --path godot --script check_hours.gd  # 남은 시간, 닫힌 문, 이야기가 기다리는 때, 낮의 연습
godot --headless --path godot --script check_apart.gd  # 내 이야기 중에는 남에게 안 보이기: 모든 주민의 모든 장 (-- friends, 또는 주민 이름 몇 개씩)
godot --headless --path godot --script check_cast.gd  # 주민 명단: 스물다섯 번째 손님, 순서와 이름 바꾸기, 옛 판, 100명
godot --headless --path godot --script check_life.gd  # 주민이 스스로 하는 일(차롱과 빗소리): 말 걸기, 비가 그침, 막힌 길, 친구가 들어옴, 저물 때
godot --headless --path godot --script check_living.gd  # 마키마의 단추, 손님 응대, 친구마다 다른 다음 말, 두 사람이 같은 자리로 갈 때 (-- alone, customer, friends, places로 나눠서)
godot --headless --path godot --script check_spare.gd  # 비는 시간: 스물다섯 명의 여러 날, 손님과 같은 비, 눈앞에서, 말과 기억 (-- drawn, shop, paper, eyes, hands, all day|dusk|night, mixed, words로 나눠서)
godot --headless --path godot --script check_first.gd  # 도중에 말 걸기: 멈춘 손, 첫마디, 다시 부르기, 남은 일, 기억의 단계, 새 주민 (-- scenes, all 1/8 … all 8/8, first, memory, next로 나눠서)
node moshi-server/spare.mjs <고도>                  # 게임 세 개가 같은 이웃의 같은 일을 보는지
godot --headless --path godot --script check_stamps.gd  # 수첩의 도장 마흔두 개와 선물 넷: 예전 기록, 손으로 하나씩, 한 번만, 보여 주면 답하는 넷 (-- ten, rest, pages, gifts로 나눠서. 그림은 godot-forge/stamps/forge.mjs)
godot --headless --path godot --script check_hush.gd  # 뚜깡이 찻집에 오는 날과 조용한 잔 (-- visit, steps, cloth, server로 나눠서)
godot --headless --path godot --script check_glint.gd  # 담이의 차양 밑 빛: 오가는 길, 찍지 않고 내리기, 안의 일은 모르기, 막배
node --experimental-strip-types --no-warnings moshi-server/check_life.mjs  # 조용한 잔의 섬 장부: 비, 시각, 차례, 하루 한 걸음, 사본
node moshi-server/life.mjs <고도> [옛 소스 폴더]      # 게임 세 개로 뚜깡의 방문: 같은 자리, 늦게 온 친구, 옛 서버 (서버 시계를 비 오는 때로)
godot --headless --path godot --script check_across.gd  # 주민끼리 부르고 거절하고 기억하기, 한 사람 건너 아홉 막과 오해 두 편, 둘의 오해를 거들기, 내 기록 (-- plan, meet, nobody, tales, hand, page, late로 나눠서)
node --experimental-strip-types --no-warnings moshi-server/check_town.mjs  # 주민 사이의 장부: 아무도 없으면 안 적히기, 한 번만, 사본
node moshi-server/town.mjs <고도>                   # 게임 두 개로 주민 이야기 한 막, 마흔 날 뒤
godot --headless --path godot --script check_chat.gd  # 친구와 말하기: 범위, 쓰던 글, 몸짓, 이웃의 반응, 사진의 말풍선, 엔진 오류 0
node --experimental-strip-types --no-warnings moshi-server/check_chat.mjs  # 누가 듣는지: 26m, 방, 귓속말, 옛 판 (가짜 섬)
node moshi-server/chat_walk.mjs <고도> godot        # 게임 세 개로 말하기 (MOSHI_CHAT_STAGGER=1 은 하나씩 켜기)
godot --headless --path godot --script check_mates.gd  # 거친 줄에서 친구가 튀지 않고 걷는지
node --experimental-strip-types --no-warnings moshi-server/check.mjs  # 섬 서버만: 열쇠, 기록, 되돌리기, 사본
node --experimental-strip-types --no-warnings moshi-server/check_ledger.mjs  # 섬 장부: 동시에 묻기, 활동일, 사본, 옛 섬
node --experimental-strip-types --no-warnings moshi-server/check_shared.mjs  # 함께한 일: 수프, 방명록, 새벽 5시, 사본
godot --headless --path godot --script check_meal.gd  # 여럿이 한 접시: 올려 두기, 보태기, 썰고 젓기, 빵집의 둥근 상, 혼자서도 (check_stove.gd는 냄비, check_knack.gd는 시험용 단계)
node moshi-server/meal.mjs <고도>                   # 게임 두 개로 고등어 무조림 한 접시
node moshi-server/supper.mjs <고도>                 # 게임 두 개로 수프 한 저녁 (서버 시계를 1월로 맞춰서)
node moshi-server/spring.mjs <고도>                 # 게임 두 개로 손수건 나비 한 주 (서버 시계를 4월로 맞춰서)
node moshi-server/lights.mjs <고도>                 # 게임 두 개로 불꽃 90초 (서버 시계를 8월로 맞춰서)
node moshi-server/harvest.mjs <고도>                 # 게임 두 개로 이름이 긴 채소 한 주 (서버 시계를 10월로 맞춰서)
godot --headless --path godot --script check_faces.gd  # 모두의 철 옷, 옷과 그림이 맞는지, 여섯 얼굴, 철마다 한 번의 작은 장면 (-- clothes, scenes로 나눠서)
node --experimental-strip-types --no-warnings moshi-server/check_post.mjs  # 친구 편지: 같은 두 통에 둘 다 좋다고 할 때만, 아무 차례로나 이백 판, 사본
node moshi-server/letters.mjs <고도>                 # 게임 두 개로 편지 맞바꾸기 (서버 시계를 12월로 맞춰서)
node moshi-server/move.mjs <고도>                   # 게임 세 개로 나루, 차롱, 뚜깡의 이사
node moshi-server/crowd.mjs                         # 봇 아홉: 들락날락, 서버 쓰러짐, 거친 줄
node moshi-server/pages.mjs <고도>                  # 진짜 게임의 기록: 끊김, 두 번째 컴퓨터, 갈라진 기록
node moshi-server/backup.mjs try <파일>             # 사본 되살리기 연습
node moshi-server/homes.mjs <고도>                   # 게임 세 개로 한 집 보기
node moshi-server/together.mjs <고도>               # 게임 두세 개를 켜서 같이 걷기
node moshi-server/mixed.mjs <고도> <옛 소스 폴더>    # 옛 판과 새 판을 섞어서
node moshi-server/check_deploy.mjs                  # 서버를 올리는 길 (가짜 서버로)
godot --headless --path godot --script check_exit.gd  # 이것저것 하고 끄기: 남은 조각 0
node godot-forge/release/build.mjs <고도> --for solo|test|main --platform win-x64|mac-universal   # 나눠 줄 판. 주소는 환경 변수로만
node godot-forge/brand/forge.mjs <크로미움> [폴더]     # 로고와 앱 그림, 폴더를 주면 설치 화면 그림까지
node godot-forge/installer/make.mjs <크로미움> <게임.exe> <설치파일.exe> --version 2027.1.1   # 윈도우 설치 파일과 안내서 (NSIS 필요, 저장소 밖에만)
node godot-forge/guide/make.mjs <안내서.html>        # 친구에게 보내는 안내서만 (게임에 없는 말이 있으면 멈춘다)
node godot-forge/release/patch.mjs make|check|all ...  # 꾸러미를 시험에, 확인한 뒤 모두에게 (쓰는 법은 파일 맨 위)
node godot-forge/release/check_patch.mjs <고도>       # 첫 화면: 서명, 거짓 목록, 이상한 꾸러미, 끊긴 줄, 쓰러진 판
node godot-forge/release/packs.mjs <고도> <윈도우 폴더>,<맥 폴더> --shelf <폴더>  # 두 기기의 내용물이 저마다 제 꾸러미를 받는지
node godot-forge/release/rehearse.mjs <만든 폴더> ... # 완성된 게임으로 받기, 다시 열기, 옛 판과 만나기 (가짜 배포)
godot --headless --path godot --script check_renew.gd  # 게임 안: 새 소품과 글, 공지와 모임, 바쁠 때 안 묻기
node --experimental-strip-types --no-warnings moshi-server/check_release.mjs  # 섬 서버의 판 확인
node moshi-patch/check.mjs                         # 비공개 꾸러미 창고: 받기 표, 조각 받기, 놓는 차례 (이 컴퓨터의 가짜 상자로만)
node moshi-server/older.mjs <고도>                  # 옛 판, 다른 컴퓨터, 답이 없을 때 기록과 열쇠
node godot-forge/release/practice.mjs <고도> --work <저장소 밖 폴더>   # 연습 섬: 배포 없이 집 안에서 윈도우와 맥이 만나기 (38장)
node godot-forge/release/check_practice.mjs <고도> <폴더>  # 그 연습 섬을 이 컴퓨터 안에서 처음부터 끝까지
node godot-forge/release/exit.mjs <만든 게임>        # 켜고, 놀고, 끄기 (릴리스 판)
node godot-forge/release/check_build.mjs             # 만드는 도구가 실패하면 멈추는지 (가짜 고도로)
godot --path godot                                 # 실행
npm run check                                      # 웹 게임 검사 (예전 게임을 고쳤을 때)
```

땅과 건물을 다시 만드는 방법은 `godot/README.md`, 친구 모델은 `godot-forge/friends/README.md`.

## 지금 어디까지

- 끝남: 설계 58장, 대사 1,285줄, 주민 이야기 145장, 편지 169통, 화면 시안, **새 마을 3D**(구역마다 나무, 길, 집 모양이 다르다), 새 모습의 친구 아홉 명(채린만 코드로 지었다), **주민 스물두 명**(첫날에 만나는 여덟 명, 가게 주인 다섯 명, 그리고 미쿠, 예림이, 봉미선, 볼리바스, 힘멜, 마키마, 새로 지은 차롱, 뚜깡, 몽글. 모두 말을 걸 수 있다), 옷집 옷 35벌(여름 13, 겨울 14, 사계절 8), **낚시**(예전 손맛 미니게임 그대로, 새 동작, 물고기 열 가지: 나중 다섯은 물가, 철, 때를 가린다, 공책의 도감 세 쪽 `fish_page.gd`), **가방과 두 가게**(쓰레쉬에게 팔고, 마키마에게서 입어 보고 산다. 옷은 그웬이 짓는다. 저장은 내 컴퓨터에만). **미용실**(그웬. 새 머리 42가지는 달마다 예닐곱~아홉 가지만 걸리고 한 번 한 머리는 언제든 공짜, 색 18가지, 끝 물들이기). **앉기**(벤치, 바닥 세 자세, X)와 가만히 있을 때 버릇 네 가지. 동작 1번 묶음(턱 넘기, 뒤돌아보기, 계단, 머리카락과 옷 따라오기)과 섬의 계단 열세 곳. 2번 묶음(줍기, 담기, 건네기, 받기, 말하기 셋, 듣기)과 줍는 것 아홉 가지, 선물 반응. 3번 묶음(마음 열 가지, F. 눈 감기와 입 열기를 얼굴 위에 덧그린다. 주민도 성격대로 한다. `godot/feel.gd`). 4번 묶음(눕기, 기대기, 마시기, 들기, 놓기, 밀기). 친구마다 마당에 옮기는 물건 여섯 가지(`godot/haul.gd`), 찻상 두 곳. 5번 묶음(곤충, 물속, 흙, 만들기, 놀이와 음악)과 작은 시험용 놀이(`godot/play.gd`, `bug.gd`; 철은 아직 안 따진다, 악기 소리 없음). 새 동작은 `godot-forge/moves/clips.mjs`에 손 자리만 적는다. 동작 85개 설계(`24-motion-sheet.md`), **가게 열두 곳에 들어가기**(주인들은 안에 있다. 밤 골동품은 해가 져야 연다. 박물관은 받침 스물넷과 유리 연못, 받는 것 스물아홉 가지: 48장. `godot/shop.gd`, `25-shop-rooms.md`). **친구 집**(침대 하나와 공짜 부엌으로 시작, 거리 부엌은 없앴고 여럿이 끓이는 부엌과 밥상은 빵집 안에 있다: `42-skills-and-kitchen.md`. 가구 23가지, 이불 9, 벽지 10, 바닥 8(가게에서 사면 열리고 집에서는 산 것만 고른다), 넓히기 두 번과 2층. 값은 임시. `godot/homes.gd`), **소라 등대**와 안 두 방, **모시모시 회관**(계단에 걸터앉기, 종), **놀이집과 윷놀이**(저녁에 예림이와. 거는 돈도 순위도 없다. `godot/yut.gd`, `yut_table.gd`)(`28-places.md`), **허풍 카드**(주점. 친구가 앉고 모두 준비하면 시작하는 탁자, 주민은 연습 상대. 뻥을 맞으면 검댕 얼굴로 섬을 다니고 분수에서 씻는다. `godot/cards.gd`), 등대가 비추는 바다, 설정(`godot/prefs.gd`), **첫 화면**(`godot/title.gd`), 정리한 단추 한 줄과 메뉴(`godot/hud.gd`). **저장 지키기**(`godot/shelf.gd`: 못 읽는 기록은 덮어쓰지 않고 첫 화면이 묻는다. 바로 전 기록을 하나 남긴다. 누구인지도 `island.json` 한곳에 적는다). **같이 걷기**(`moshi-server/`, `godot/net.gd`, `mates.gd`. 초대 코드, 서로 보이기, Enter로 말하기, 같은 하늘. 시험 서버는 실제 Cloudflare에 배포됐으며 서버 상태 확인, 관리자 인증, 백업 저장 및 게임의 HTTPS 연결까지 확인했다. 실제 친구들과의 인터넷 멀티플레이와 정식 운영 배포는 아직 남아 있다. 저장소의 `godot/server.json`은 비어 있고, 나눠 주는 판은 `godot-forge/release/build.mjs`가 만든다. **친구 집과 마당은 그 친구가 꾸민 그대로 보인다**(보기만. `homes.gd`의 `seen`, 서버 `homes.ts`. 새 서버가 올라가야 산다). 카드와 함께 꾸미기는 아직이다). **기록 맞추기**(`godot/pages.gd`, `moshi-server/src/books.ts`: 내 컴퓨터가 먼저, 서버에 사본. 갈라지면 묻는다. 서버는 아직 심판이 아니라 금고다, `5-patch-server.md`). **물**(`shaders/water.gdshader`, 물결 그림은 `godot-forge/moshi/water.mjs`와 `bake.gd -- water`. 닫힌 고리나 흰 얼룩을 다시 넣지 않는다). **첫 입도**(`arrival.gd`). **요동이**(민재만 타는 이구아나, H. `godot/ride.gd`, `yodongi.gd`, `30-yodongi.md`. 주민 22명이 본 만큼만 이야기한다, `ride_words.gd`). **정과 편지**(`godot/bond.gd`, `folk.gd`. 하루는 오전 5시에 바뀐다. 대사 567줄, 편지 133통, 공책의 이웃과 편지, 집 앞 우체통. **몽글의 이야기 다섯 장과 후일담**, 바뀌는 저녁 버릇, **몽글이 우리 집에 와서 구름 세기**(`visit.gd`), 이름 있는 양 스무 마리(`godot/story.gd`, `flock.gd`, `18-stories.md`). **뚜깡과 차롱의 다섯 장씩**(`godot/tales.gd`. 대답마다 남는 물건이 다르고 내 눈에만 보인다). **나세라의 일반편 다섯 장과 호현 전용편 다섯 장**(`godot/seeds.gd`. 처음 보는 사이의 묘한 느낌만 두고 전생을 확인해 주지 않는다. 고백은 이야기에 없다. 부두에서 한 첫 대답을 정 100에서 한 줄로 떠올린다). **가붕과 럭스의 다섯 장씩**(`godot/beam.gd`). **프리렌의 다섯 장**(`godot/crumb.gd`). 나머지 주민의 장은 줄거리뿐이고, 연인 말과 여름, 가을 말은 안 이었다). **손님 나루와 단추**(`godot/guests.gd`), **섬 장부와 나루의 이사**(`moshi-server/src/ledger.ts`, `godot/ledger.gd`, `stay.gd`: 종이배 한 판, 깃발, 짐과 문패, 첫 불, 결승선 집. 새 섬에서만. 종이배는 지금 섬에서도), **뚜깡과 차롱의 이사**(`settle.gd`, 새 섬에서만. 이사 온 뒤에 둘의 남은 장이 열린다), **당근 수프**(`supper.gd`, 목장 옆 돗자리에서 몽글과). **주민의 하루**(`godot/days.gd`: 때가 바뀌면 문을 열고 나와 길을 따라 걷고, 안 사는 이웃은 첫배와 막배로 다닌다. 날마다 두세 명은 산책과 잡담. 공책의 "지금 있는 곳"과 "지도에서 찾기"). **주민 스물두 명의 집**(가게 안쪽 방과 제 집. 방마다 생각 하나. 정 30부터 들어가고 그 전에는 주인이 문 앞으로 나온다. 밤에는 주인이 방에 있고 가게는 열려 있다. `godot/nests.gd`, `nest_rooms.gd`, `34-neighbour-homes.md`).
- **저절로 받는 새 판**(`godot/boot/` 첫 화면, `renew.gd`, `news.gd`, `moshi-server/src/release.ts`, `37-auto-patch.md`): 만들었고 가짜 배포에서 자동 검사까지. GPT가 진짜 윈도우에서 찾은 문제(다 받고도 안 바뀜)를 고쳤고, GPT가 `f67fa9b`를 진짜 윈도우에서 다시 확인했다. 맥은 아직 한 번도 안 켜 봤다. **꾸러미 창고는 비공개**(`moshi-patch/`, 두 시간짜리 받기 표. 지었지만 올린 적 없다). 만든 판의 폴더(`<이름>-<번호>-<기기>`)는 덮어쓰지 않고 두 벌 지킨다. **첫 화면(`boot/`), 글꼴, 프로젝트 설정은 꾸러미로 못 바꾼다.** 바꾸면 새 설치 파일이 필요하니 되도록 건드리지 않는다. `everything.gd`는 점검용이다.
- **함께하는 달력**(39장): 회관 달력과 내 수첩, 여섯 친구의 생일, 천천히 바뀌는 하늘, 화롯가 수프, 생일 방명록, 봄 손수건 나비, **여름 불꽃 "한 박자 늦는 바다"**, **가을 "이름이 긴 채소"**, **겨울 편지 "모서리를 열어 봐"**(`godot/shared.gd`, `lights.gd`, `harvest.gd`, `letters.gd`, `moshi-server/src/shared.ts`, `post.ts`. 친구 편지의 글은 받는 친구에게만 간다). 자동 검사와 게임 두 개로 확인. **새 서버가 올라가야 수프, 방명록, 나비, 불꽃, 채소, 편지가 산다.** 네 철의 행사를 모두 지었다. **주민 스물네 명의 여름·겨울옷과 여섯 얼굴, 철마다 한 번의 작은 장면**도 이었다(`winter.mjs`, `faces.gd`, `moments.gd`).
- **가게가 파는 시간과 주인의 외출**(35장, `godot/trade.gd`, 시험값): 문은 늘 열려 있고 사람이 해 주는 일만 시간을 탄다. 잡은 것 팔기, 씨앗, 빵, 편지는 언제나 된다. 날마다 한 집은 밤에도 연다.
- **섬의 계절**(43장, 44장): 나무가 물들고 지고 앙상해지고, 낙엽과 눈이 쌓였다 천천히 녹는다(`godot/season.gd`, 눈은 `Net.sky`에서 셈해 모두 같다). 비와 눈은 사람에게도 남고 불 앞에서 빨리 마른다(`damp.gd`). 이웃의 날씨 한마디 144줄과, 선물한 음식을 정말 먹고 하는 말 24줄(`bite.gd`).
- **작은 부탁**(49장, `godot/errand.gd`): 이웃의 부탁 열두 가지, 다음 날 그 일을 꺼내는 인사. 친구마다 따로이고 거절해도 벌이 없다. 이레 넘게 못 온 친구에게는 신짜장이 사실만 세 줄 적는다(`welcome.gd`). 나머지는 사람이 해 본 뒤에 고르고, 아직 섬에 없는 이와 얽힌 47건은 보류.
- **보송 옷집과 작은 밭**(46장): 옷집은 날마다 열네 점(`racks.gd`), 주민 선물 스물다섯 벌은 팔지 않고 하루에 하나만 건넨다(`presents.gd`). 첫 수확 뒤 괭이와 2×3에서 3×4칸 밭(`field.gd`, 아무 데나 심기는 그대로), 거름을 주면 특이한 품종, 그 무늬를 그웬이 수놓아 준다(`stitch.gd`). 옷 162점, 작물 20종과 꽃 4종, 무늬 24가지까지 모두 넣었다. **새 서버가 올라가야 친구 화면에 밭과 자수가 보인다.**
- **친해진 주민과 사진**(50장, `snap.gd`: 정 30부터, 만난 자리에서, 내 기록에만). **사진기를 사서(P) 나와 풍경을 찍고, 액자에 넣어 우리 집 벽에 건다**(`frames.gd`, 값은 시험값. 친구 눈에는 새 서버가 올라가야 보인다). 사진사 **담이**가 낮에는 회관 앞, 노을에는 꽃 언덕에서 판다. **어깨동무부터 볼 뽀뽀까지는 51장에 설계만**: 볼 뽀뽀는 사귀거나 정이 아주 높을 때만, 그때는 주민이 먼저 부끄러운 듯 다가온다.
- **회관의 사진과 쪽지**(50장, `album.gd`, `shoot.gd`, `moshi-server/src/photos.ts`): 혼자부터 아홉까지 찍고, 찍힌 모두가 좋다고 해야 걸리고, 누구든 혼자 내린다. 사진은 파일이 아니라 자리와 옷과 얼굴만 적는다. **새 서버가 올라가야 산다.**
- **친구와 말하기**(53장, `island_chat.gd`, `moshi-server/src/chat.ts`): Enter. 처음은 **가까이(같은 공간 26m)**, 섬 전체와 귓속말은 고른다. 귓속말과 쓰던 글은 어디로도 새지 않고, 상대가 없거나 옛 판이면 보내지 않는다. **주민은 말의 내용을 읽지 않고 보인 웃음·인사·모임에만 가끔** 답하며, 정이나 소문에 아무것도 안 남는다. 지난 대화는 접속 동안만. 사진에는 내가 가까이에서 한 말만, 고를 때만. **새 서버가 올라가야 산다**(옛 서버에서는 전처럼 섬 전체). 저마다의 몸짓 일흔다섯 가지는 차례만 제안했다.
- **바다를 드나드는 발, 가게 지붕 아홉, 새 방 셋**(45장): 물에서는 앞발과 뒷발로 나오고, 첫 배에서는 경사판을 걸어 내린다. 가게 아홉 곳은 지붕만 보고 알아본다(`godot-forge/moshi/street.js`). 운세 천막, 바람 관측소, 강물 과수원은 돌보는 이 없이 늘 열려 있다(`godot/pavilions.gd`, `godot-forge/rooms/wander.js`).
- **주민끼리의 하루**(41장): 낮마다 한 번 누가 누구를 불러내고, 상대는 가거나 거절하고, 거절한 쪽이 다음에 먼저 부른다. 하루 한 막씩 ‘한 사람 건너’ 세 편(HK02, HK04, HK01)과 오해를 푸는 두 편(CF12, CF15. 곁에 있으면 거들 수 있다)이 번갈아 온다(`godot/town.gd`, `words/across.json`, `moshi-server/src/town.ts`). 자동 검사와 게임 두 개로 확인. **새 서버가 올라가야 여럿이 함께 본다**(그 전에는 부르기만 있고 기억과 막은 없다). 나머지 다섯 편, 후일담, 재회는 아직이다.
- **주민의 비는 시간**(56장, `spare.gd`, `words/spare.json`): 일, 끼니, 귀가, 약속은 규칙적이고 그 사이 3분마다 스물다섯 명이 저마다 다른 일을 고른다(제 버릇 넷, 이웃에게 배운 것, 누구나 하는 동작, 방의 물건, 앉기, 걷기, 그냥 쉬기). 일마다 시작과 과정과 마무리가 있고, 도중에 접거나 취미를 그만두기도 한다. **말을 걸면 손이 그 자리에서 기다리고 하던 대목의 말을 하며, 끝나면 남은 데부터 잇는다. 구경·해 보기·함께 마침·본 결과를 나눠 기억한다**(57장). 섬 시계로 셈해 모두에게 같고 서버에는 아무것도 안 적는다. **새 주민, 새 동작(`clips.mjs`의 `FREE`), 새 방 물건은 이름을 적지 않아도 저절로 들어온다.** 같이 해 본 친구에게만 다음에 말이 다르다. 그 위에 54장의 네 사람의 일이 있다: 마키마(마지막 단추)와 차롱(빗소리)은 `life.gd`, 비 오는 날 찻집까지 와서 받침을 만드는 뚜깡은 `hush.gd`, 차양 밑에서 빛을 보는 담이는 `glint.gd`. **새 서버가 올라가야 조용한 잔의 결과가 남는다.**
- **방의 모습 세 칸**(58장, `room_looks.gd`, `room_page.gd`): 꾸미기의 "방 모습"에서 층마다 가구 자리를 세 벌 담고, 미리 보고, 한꺼번에 바꾸고, 한 번 되돌린다. 수는 늘 지금 가진 것으로 셈하고 내 기록에만 있다.
- **수첩의 도장**(55장, `stamps.gd`, `stamp_eyes.gd`, `stamp_page.gd`, `gift_page.gd`): 예순 가운데 **지금 할 수 있는 마흔두 개와 선물 넷**(잎맥 책갈피, 물결 표지, 도장 보관함, 노을빛 사진 테두리). 내 기록에만 있고, 짐작으로 주지 않는다. 주민은 보여 줄 때만 한마디 한다. 남은 열여덟 칸은 아직 섬에 없는 일이라 접혀 있다.
- **공동 공사, 투표, 이번 주 목표, 일상 사건**은 아직 설계만(55장). 등대 28만과 큰 배 52만은 시험 견적이다.
- 다음: **집 안 연습 섬에서 윈도우와 맥(`38-first-install.md`) → 진짜 컴퓨터 두 대와 시험 서버 한 번(날은 운영자가 정한다)** → 나머지 주민의 이야기. **차례는 `33-review-and-plan.md` 끝 한곳에만 적는다.** 낮과 밤 음악 두 곡(일레븐랩스, `21-music.md`)은 하루 한도가 풀리면.
- **보류**(뺀 것이 아니다): 공용 탈것(지금 시안이 마음에 안 들어서. 요동이는 그대로 민재만), 다른 섬으로의 이사와 아랫섬(돌담포구), 갈대섬, 귤섬(이름과 집 여섯 채의 자리만 33장에. 지금은 갈 수 없다).
- 정하지 않은 게임 고민거리는 `22-open-questions.md`, 범의 크기 제안은 `23-money-and-streets.md`(아직 정하지 않음).

정한 것이 바뀌면 이 쪽도 함께 고친다. 한 쪽을 넘기지 않게, 자세한 내용은 설계 문서에 적는다.
