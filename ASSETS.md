# 범타듀 밸리의 에셋

이 문서는 게임에 쓰는 이미지·3D 모델의 출처, 라이선스, 제작 기록입니다. 맨 위 요약이 현재 기준이고, 그 아래 절은 제작 당시의 기록(프롬프트·해상도·해시)을 날짜순으로 보관한 것입니다.

## 분장실의 직접 코디 (2026-12-17)

- 여덟 친구의 얼굴, 헤어, 액세서리는 기존 기본복 정면과 방향 시트를 게임 안에서 마스크로 분리해 재사용합니다. 민서의 긴 머리는 몸 뒤, 얼굴 앞, 뒷모습의 겹침 순서를 따로 정했습니다.
- 몸과 옷은 프로젝트에서 직접 작성한 Canvas 경로입니다. `app/lounge-layer-rig.ts`의 어깨, 팔꿈치, 골반, 무릎, 발목 좌표에 `app/lounge-layer-art.ts`의 신체와 의상 조각을 그립니다. 의상 조합별 이미지 파일을 내려받지 않습니다.
- 공통 옷을 늘릴 때는 `app/lounge-look.ts`의 품목 목록, 해당 옷의 그리기 함수, `app/lounge/SeparatePicker.tsx`의 작은 아이콘을 함께 추가합니다. 팔꿈치나 무릎을 덮는 새 형태는 움직일 때 관절을 가리지 않는지 확인합니다. 기존 완성형 의상과 코스튬은 그대로 유지합니다.
- 게임 전신과 방향별 조합 확인은 `node --experimental-strip-types scripts/verify-lounge-layers.mjs --out .ui-shots/layers`로 진행합니다. `--actors 7,2`를 더하면 유찬과 민서만 검사합니다.

## 친구 8명 방향 시트와 로그인 전신 (2026-12-17)

- 기존 게임의 정면과 코디를 참조해 OpenAI 내장 이미지 생성 도구로 옆·뒤 120개 원화를 만들고 Sharp로 정렬했습니다. `public/assets/lounge/motion/turn-*.webp` 7장, 총 2,593,554바이트입니다. 정면은 기존 전신을 사용합니다.
- 한 칸은 240×320, 인물 높이는 300, 발바닥은 y=310입니다. 오른쪽을 본 옆모습과 뒷모습을 4명씩 두 줄에 담았습니다. `turn-buns`는 4×6, 나머지는 4×4입니다. 순서는 `app/lounge-turn.ts`의 `turnCell`에서 관리합니다. 한쪽을 반전해 반대 방향에 쓰고 관절을 움직여 걷기와 달리기를 표현합니다.
- 로그인 전신 8장은 게임의 기본복을 같은 렌더러에서 뽑은 파생 이미지입니다. `node scripts/build-login-figures.mjs --check`로 비교할 수 있습니다. 정면 팔과 다리 경계를 수정한 뒤에는 `node scripts/build-lounge-rig.mjs`를 실행합니다.

## 현재 요약 (2026-09-24, 이후 추가분은 출처 표의 C2·A2·D2 행)

- 배포 대상은 매니페스트에 적힌 파일뿐입니다: 이미지 `app/lounge-assets.ts` **127개**(래스터 67 + 체스·화투 SVG 60), 3D 모델 `app/lounge-model-assets.ts` **39개**. 개수는 빌드 스크립트가 매니페스트에서 직접 읽어 검사하므로 문서와 코드를 따로 고칠 필요가 없습니다.
- 캐릭터 아틀라스(`friends-motion`, `accessories`, `hohyeon-friend`, `dowon-shampoo-atlas`, `daowon-buns`, `daowon-outfits`, `hachimaki`)는 **무손실 WebP** 사본을 사용합니다. 파란 머리 염색과 마젠타 배경 제거가 정확한 RGB에 의존하므로, 보이는 모든 픽셀이 원본 PNG와 같은지 변환 스크립트가 확인합니다. 원본 PNG는 같은 폴더에 남겨 두며(회귀 테스트도 원본을 읽음) 게임은 참조하지 않습니다.
- 범티콘 8장은 1254² PNG(장당 약 1MB)에서 **256px WebP(장당 약 20KB)** 로 줄였습니다.
- GLB 39개는 `KHR_mesh_quantization` + `EXT_texture_webp`(three.js GLTFLoader가 별도 디코더 없이 읽음)로 15.8MB → 9.7MB(2026-09-25 kArchive 공공시설 15종 포함). 원본은 `public/models/_originals/`에 같은 경로로 보관합니다. Draco·Meshopt는 디코더가 필요해 쓰지 않았습니다.
- 섬·극장 전용 원화(`legacy/assets/`)는 2026-09 두 페이지와 함께 삭제했습니다(git 기록에 남아 있음). 아래 표의 `legacy/assets/` 경로는 출처 기록으로만 남깁니다. 라운지 1기 원화(`public/assets/lounge/lounge-friends-*.png`, `lounge-room.png`, `casino-room.png`)도 현재 매니페스트에는 없습니다(기록용 보관).
- 공유 미리보기 `public/og-image.webp`(1200×630)는 로그인 전신 7장을 합성한 파생 이미지이고, `public/favicon.svg`와 `public/icons/*.png`는 직접 그린 잎 아이콘입니다. 새 AI 생성은 없습니다.
- 재생성: `npm run optimize:assets` (원본에서 WebP·GLB·아이콘을 다시 만듦).

### 출처별 목록

| # | 출처 / 도구 | 만든 것 | 현재 파일 | 라이선스·조건 | 사용 |
|---|---|---|---|---|---|
| A | OpenAI 내장 이미지 생성(Codex imagegen) | 6인 캐릭터 모션·액세서리(안경·머리핀), 호현, 라운지 1기 시트, 도원 추가 코디·만두머리·하치마키, 범티콘 8종, 섬·극장 원화 | `public/assets/*.webp`, `lounge/daowon-*`, `lounge/hachimaki.*`, `lounge/reactions/*`, `legacy/assets/*` | 생성물. 원본 사진은 비배포 | 캐릭터·스티커 사용 중, 섬·극장 원화는 미사용 |
| A+ | OpenAI 생성 + [Spritegen](https://github.com/aldegad/sprite-gen) v2.7.0 | 7인 걷기·달리기 84프레임 | `lounge/motion/*.webp` | 도구 라이선스 파일 보관 | 사용 중 |
| B | Real-ESRGAN (ncnn-vulkan) | 섬 지도·실내 4배 업스케일 | `legacy/assets/island-hd.webp`, `interiors-hd.webp` | BSD-3 / MIT, `licenses/` | 섬 전용(미사용) |
| C | Higgsfield (GPT Image 2.5) | 회관·카지노·분장실 배경, 테이블, 7인×3 컬렉션, 방 배경·소품 28+9종, 도원 샴푸 의상, 아카츠키 코스튬 | `lounge/club-*.webp`, `lounge/bedroom/*.webp`, `lounge/dowon-shampoo-atlas.*`, `lounge/akatsuki-atlas.*` | 유료 크레딧 약 50. 프롬프트·작업 ID는 아래 기록과 `*.json` | 사용 중 |
| C2 | Higgsfield (GPT Image 2.5, 2026-09-28) | 카지노 대부 로제, 은행 직원 냐모, 미용실 그웬 전신 스프라이트, 허풍 주점 카드 5장(에이스·킹·퀸·조커·뒷면: 호랑이·학·달·도깨비 자체 도안) | `lounge/casino-lender-rose.webp`, `bank-clerk-nyamo.webp`, `salon-stylist-gwen.webp`, `lounge/cards/tavern-*.webp` | 유료 크레딧 생성. 작업 ID·SHA-256·참조: `public/assets/lounge/services-generation.json`, 원본·프롬프트 `_originals/`. **로제·그웬은 Riot Games 캐릭터 팬아트**(아래 IP 표) | 사용 중 |
| C3 | Higgsfield (GPT Image 2.5, 2026-09-30) | 낚시 업그레이드: 손그림 물고기·조개 아이콘 35종과 보물 상자(6×6 아틀라스 1장) | `lounge/fishing/*.webp`, 원본 `lounge/fishing/_originals/fish-icons-atlas.png` | 유료 2.75 크레딧(73.5 → 70.75). 작업 ID·프롬프트·SHA-256: `public/assets/lounge/fishing/generation.json`. 자르기: `scripts/slice-fish-atlas.mjs` | 낚시 창·낚시 수첩·결과 카드 |
| C4 | Higgsfield (GPT Image 2.5, 2026-09-30) | 마을 NPC 1단계 6명 전신 스프라이트와 대화창 초상: 나세라(농협)·프리렌(빵집 카페)·쓰레쉬(잡화점)·신짜장(우체국)·볼리바스(파출소)·잔나(신문사) | `lounge/npc-*.webp`, `lounge/npc-*-portrait.webp` | 유료 크레딧 생성. 작업 ID·SHA-256·참조: `public/assets/lounge/npc-stage1-generation.json`, 원본 `_originals/npc-*.png`(마젠타 배경). **Riot Games 캐릭터 팬아트 5명 + 『장송의 프리렌』 캐릭터 1명**(아래 IP 표) | 마을·시장 거리 NPC |
| C5 | Higgsfield (GPT Image 2.5, 2026-09-30) | 마을 NPC 2단계 8명 전신 스프라이트와 대화창 초상: 가붕(등대지기)·럭스(어시장)·힘멜(빵집 알바생)·베아트리스(사서)·봇치(악사)·츠나데(텃밭 할머니)·마키마(행상인)·야니네코(대학생) | `lounge/npc-*.webp`, `lounge/npc-*-portrait.webp` | 유료 크레딧 생성. 작업 ID·SHA-256·키잉 결과 해시: `public/assets/lounge/npc-stage2-generation.json`, 원본 `_originals/npc-*.png`(마젠타 배경, 야니네코 원본 파일명은 `npc-yaninekko.png`). **Riot Games 팬아트 2명 + 쇼가쿠칸·KADOKAWA·호분샤·슈에이샤(2)·코단샤 캐릭터 6명**(아래 IP 표) | 항구·언덕·시장 거리 NPC |
| C6 | Higgsfield (GPT Image 2.5, 2026-09-30) | 마을 주민 17명 게임 속 치비 스프라이트(친구들과 같은 2.5~3등신): 프리렌·나세라·로제·그웬·냐모·쓰레쉬·신짜장·볼리바스·잔나·가붕·럭스·힘멜·베아트리스·봇치·츠나데·마키마·야니네코 | `lounge/chibi/npc-*.webp` (512~514×640) | 유료 크레딧 생성. 원본 `_originals/chibi/npc-chibi-*.png`(한 장에 두 명, 왼쪽 이름이 먼저; 마젠타 배경, 베아트리스·봇치는 초록 배경), 작업 ID·SHA-256과 웹 사본 크기·해시: `public/assets/lounge/npc-chibi-generation.json`. 키 빼기·자르기: `node scripts/optimize-assets.mjs chibi` | 마을·구역·주점·카지노·은행·미용실·내 방에 서 있는 주민(대화창 초상은 C2·C4·C5의 큰 그림 그대로) |
| C7 | Higgsfield (GPT Image 2.5, 2026-10-01) | 나무결 가구점 목수 발키리: 전신 대화창 그림·초상, 게임 속 치비(약 2등신, 한 명), 가구점 창구 6포즈 시트(평소·웃음·의자 들기·집중·놀람·미안) | `lounge/npc-valkyrie.webp`, `lounge/npc-valkyrie-portrait.webp`, `lounge/chibi/npc-valkyrie.webp`, `lounge/host-carpenter.*` | 유료 크레딧 생성. 원본 `_originals/npc-valkyrie.png`, `_originals/chibi/npc-chibi-valkyrie.png`, `_originals/host-valkyrie.png`(모두 마젠타 배경), 작업 ID·원본과 웹 사본 SHA-256: `public/assets/lounge/carpenter-valkyrie-generation.json`. **Supercell 캐릭터 팬아트**(아래 IP 표). 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않음 | 가구점 창구·대화창·마을과 가게 안의 발키리 |
| C8 | Higgsfield (GPT Image 2.5, 2026-10-02) | 마을 NPC 3단계 5명: 닐라(목장주)·하쿠(과수원 주인)·오른(대장장이)·메르시(의사)·쿠도 신이치(점쟁이)의 전신 대화창 그림·초상과 게임 속 치비(약 2등신, 한 장에 한 명; 신이치 치비는 '코난' 변장 차림, 사용자 결정) | `lounge/npc-{nilah,haku,ornn,mercy,shinichi}.webp`, `lounge/npc-*-portrait.webp`, `lounge/chibi/npc-{nilah,haku,ornn,mercy,shinichi}.webp` | 유료 크레딧 생성. 원본 `_originals/npc-*.png`, `_originals/chibi/npc-chibi-*.png`(마젠타 배경), 작업 ID·원본 SHA-256: `public/assets/lounge/stage3-npcs-generation.json`; 키잉한 웹 사본의 크기·SHA-256은 `node scripts/optimize-assets.mjs npcs`·`chibi`가 같은 파일(`web`)과 `npc-chibi-generation.json`(`web`)에 기록(오른은 붉은 수염 때문에 키 기준을 높임). **Riot Games 팬아트 2명 + 스튜디오 지브리·Blizzard·쇼가쿠칸 캐릭터 3명**(아래 IP 표). 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않음 | 목장·과수원·산기슭 마을 주민(대화창·마을) |
| C9 | Higgsfield (GPT Image 2.5, 2026-10-02) | 범마을 증권 지점장 무잔: 전신 대화창 그림·초상, 게임 속 치비(약 2등신, 한 명), 증권사 창구 6포즈 시트(평소·웃음·시세표 내밀기·집중·놀람·미안) | `lounge/npc-muzan.webp`, `lounge/npc-muzan-portrait.webp`, `lounge/chibi/npc-muzan.webp`, `lounge/host-broker.*` | 유료 크레딧 생성. 원본 `_originals/npc-muzan.png`, `_originals/chibi/npc-chibi-muzan.png`, `_originals/host-muzan.png`(모두 마젠타 배경), 작업 ID·원본과 웹 사본 SHA-256: `public/assets/lounge/broker-muzan-generation.json`(웹 사본 항목은 `optimize-assets.mjs`가 씀). **『귀멸의 칼날』 캐릭터 패러디**(아래 IP 표). 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않음 | 증권사 창구·주식 창·대화창·마을과 증권사 안의 무잔 |
| C10 | Higgsfield (GPT Image 2.5, 2026-10-03) | 허풍 주점 샹크스·화투방 예림이: 각자 전신 대화창 그림·초상, 게임 속 치비(약 2등신, 한 명), 6포즈 시트(평소·웃음·패 내밀기·집중·놀람·미안) | `lounge/npc-{shanks,jeong}.webp`, `lounge/npc-{shanks,jeong}-portrait.webp`, `lounge/chibi/npc-{shanks,jeong}.webp`, `lounge/host-captain.*`, `lounge/host-maehwa.*` | 유료 크레딧 생성. 원본 `_originals/npc-{shanks,jeong}.png`, `_originals/chibi/npc-chibi-{shanks,jeong}.png`, `_originals/host-{shanks,jeong}.png`(모두 마젠타 배경), 작업 ID·원본과 웹 사본 SHA-256: `public/assets/lounge/shanks-jeong-generation.json`(웹 사본 항목은 `optimize-assets.mjs`가 씀). **『원피스』 캐릭터 팬아트 + 영화 『타짜』 정마담 모티프의 오리지널 캐릭터**(아래 IP 표). 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않음. 예전 허 선장 시트·매화 시트와 매화 치비(`chibi/npc-maehwa.webp`)는 이것으로 바뀜 | 주점 바·먼바다 선착장·화투방·대화창·마을의 샹크스와 예림이 |
| A2 | OpenAI 내장 image_gen (2026-09-28) | 냐모 은행 대화창 초상(실사풍, 대화창 전용) | `lounge/bank-clerk-nyamo-portrait.webp` | 사용자 제공 레퍼런스 기반, 기록 `public/assets/lounge/nyamo-portrait-generation.json` | 은행 대화창 |
| D | kArchive (쓰레드 dogfooter) | 소파·튤립, 주택 3종, 과일나무, 수국, 피크닉 테이블, 벤치, 정원등, 책장, 화분 선반, 티 테이블, 흔들의자 + 공공시설 세트(회관 한옥·온실·박물관·게시판·축제 무대·등나무 쉼터·텃밭 틀·울타리·바다 데크·난간, 카드 테이블·연회 의자·바 의자·차단봉) + 야추·라이어 테이블 소품(타원 회의 테이블·알림종 2종·발언대·투표함·탁상 달력·연필) + 대장간(공방 일반형·파괴형, 2026-09-26) — GLB 37개 | `public/models/lounge/*.glb`, `lounge/redesign/`, `lounge/club/`, `lounge/friends/`, `village/`, `village/expansion/`, `village/civic/`, `village/forge/` | 사용·수정 허용, **출처 표기 필수, 원본 재판매 금지**, CC 아님 | 사용 중(최적화 사본) |
| D2 | kArchive (쓰레드 dogfooter, 2026-09-28, 2026-09-30 추가) | 은행·미용실 외관, 낚시 결과 물고기 7종(메기·잉어·고등어 + 붕어·쏘가리·갈치·대구) | `public/models/village/life-services/` (9개) | D와 같은 약관(출처 표기 필수·원본 재판매 금지·CC 아님). `ATTRIBUTION.md`·`assets.json` 보관, 크레딧 창 표기 | 사용 중 |
| D3 | kArchive (쓰레드 dogfooter, 2026-10-02) | 가게 실내 가구 13종: 빵 바구니 진열대·케이크 진열장·구움과자 진열장·커피 머신(빵집), 곡물 자루 수레·저울·과일 상자·씨앗 보관장(농협), 생활용품 진열대·장바구니 거치대·도구 상자(잡화점), 얼음 통·냉동 진열고(어시장) | `public/models/village/shop-interiors/` (13개) | D와 같은 약관(출처 표기 필수·원본 재판매 금지·CC 아님, 2026-09-30 상세 페이지에서 재확인). `ATTRIBUTION.md`·`assets.json`(URL·약관·원본/웹 SHA-256·바운드) 보관, 크레딧 창 표기 | 빵집 카페·농협·잡화점·어시장 실내 |
| E | 3DAssets.dev Bedroom & Living Room | 침대·책상·책장·러그·의자·조명·협탁·옷장·커피테이블·커튼·쿠션 GLB 11개 | `public/models/lounge/furniture/` | **CC0** (AI 생성 지오메트리 공개) | 사용 중(최적화 사본) |
| F | Chessnut (Alexis Luengas) | 체스 말 SVG 12개 | `lounge/[wb][KQRBNP].svg` | Apache-2.0, LICENSE·COPYRIGHT 보관 | 사용 중 |
| G | hwatu (Spenĉjo / Marcus Richert / Louie Mantia Jr.) | 화투 48장 SVG | `lounge/m01-01.svg`~`m12-04.svg` | **CC BY-SA 4.0**, 출처 파일 보관 | 고스톱 48장, 섯다 20장 |
| H | chess.js 1.4.0 | 체스 규칙 | npm | BSD-2 | 사용 중 |
| I | Three.js 절차 생성 | 회관·카지노·분장실 건물, 나무, 가로등·울타리·강·다리·분수, 방 소품 일부, 허 선장의 낚싯배·먼바다 수면 셰이더·수평선(2026-10-02) | 코드(`lounge-village-world.ts`, `lounge-bedroom-scene.ts`, `lounge-boat-model.ts`, `lounge-offshore-scene.ts`) | 자체 제작 | 사용 중 |
| J | Canvas 런타임 가공 | 머리·피부 RGB 염색, 마젠타 배경 제거, 의상 보행 변형 | 코드(`lounge-color.ts`, `lounge-gait.ts`, `lounge-sprites.ts`) | 자체 제작 | 사용 중 |
| K | Kenney Casino Audio 1.1 · Interface Sounds 1.0 | 야추 주사위(흔들기·던지기·잡기·한 개 던지기)·라이어 카드·타이머 틱·투표·확인 효과음 13종 | `public/assets/lounge/sfx/*.ogg`(원본) + `*.m4a`(AAC 사본) | **CC0**, `LICENSE-KENNEY.txt` 보관 | 사용 중(없거나 디코딩 실패 시 합성음) |
| K3 | Kenney Impact Sounds · RPG Audio · Interface Sounds, rubberduck "40 CC0 water/splash/slime SFX"(OpenGameArt) | 생활·UI 효과음 7종: 수확·물 주기·괭이질·물보라·동전·문·클릭 (I2-world D6) | `public/assets/lounge/sfx/life-*.ogg`, `ui-click.ogg` + `*.m4a`(AAC 사본) | **CC0**, 원본 파일명·주소·편집 내역은 `public/assets/lounge/sfx/life-sources.json` | 사용 중(없거나 디코딩 실패 시 합성음) |
| K2 | Kenney Watercraft Kit 2.1 (kenney.nl, 2026-10-02 내려받음) | 먼바다 낚싯배: 지나가는 배(작은 어선·예인선)·작은 배·부표 GLB 5개 (`boat-fishing-small`, `boat-tug-a`, `boat-row-small`, `buoy`, `buoy-flag`). 공용 `Textures/colormap.png`를 각 GLB 안에 넣음(`scripts/embed-glb-textures.mjs`) | `public/models/village/watercraft/` (원본 GLB·colormap은 `public/models/_originals/village/watercraft/`) | **CC0**, `public/models/village/watercraft/LICENSE-KENNEY.txt` 보관 | 먼바다 장면의 지나가는 배. 친구들이 걷는 낚싯배는 갑판 6×14칸·난간 네 곳이 필요해 키트 배(조타실이 갑판을 거의 덮음) 대신 코드로 만듦(`lounge-boat-model.ts`, I행) |
| L | 글꼴 Jua · Pretendard 1.3.9 · Gaegu | 창 제목·간판(Jua), 본문(Pretendard 400/600/700), 쪽지·편지(Gaegu 400/700) | `app/ui/fonts/*.woff2` (`npm run fonts` → `scripts/build-fonts.mjs`) | **SIL OFL 1.1**, `licenses/OFL-Jua.txt`·`OFL-Pretendard.txt`·`OFL-Gaegu.txt`. Jua·Gaegu는 앱 문구+KS X 1001 서브셋(core/ext), Pretendard는 예약 글꼴명이 있어 제작자 배포 서브셋을 그대로 씀 | 사용 중 |
| — | 그 밖의 사운드 | 음악·발걸음·카드·칩·UI는 합성 코드 | — | — | — |

배포 HTML에는 three.js, chess.js, Chessnut, hwatu, kArchive/3DAssets, 글꼴(OFL) 고지를 JSON으로 함께 넣습니다(`#third-party-licenses`).

### IP·라이선스 주의

법률 자문이 아닌 일반 주의 사항입니다. 친구끼리 비상업으로 쓰는 한 위험은 낮지만, 대회 출품·홍보·수익화 전에는 아래를 먼저 정리합니다.

| 대상 | 주의할 점 | 권장 |
|---|---|---|
| 하츠네 미쿠 코디·미쿠 테마 소품 | 크립톤 퓨처 미디어 캐릭터. 비상업 2차 창작 가이드라인 범위 확인 필요 | 비상업 유지, 공식 로고·이름 노출 최소화, 필요하면 오마주 디자인으로 교체 |
| 아카츠키 망토 | 『나루토』 의상 디자인 | 비상업 유지, 공개 홍보·출품 시 교체 검토 |
| 샴푸 중국풍·만두머리 | 『란마½』·『스트리트 파이터』 참조 | 일반적 의상 요소. 화면 이름에서 원작명 빼기 권장 |
| 카지노 대부 미스 포츈 (2026-10-03까지 '로제') | 사용자 제공 『리그 오브 레전드』 미스 포츈 그림을 참조한 팬아트(해적 모자·붉은 머리). 2026-10-03부터 이름도 원작과 같음 | 비상업 유지. 공개 홍보·출품·수익화 전 디자인 교체 |
| 미용실 그웬 | 『리그 오브 레전드』 그웬 팬아트. 이름과 외형(파란 드릴 트윈테일·가위)이 원작과 거의 같음 | 비상업 유지. 공개 전에 이름·외형 교체가 가장 우선 |
| 농협 조합장 나세라 | 사용자 제공 『리그 오브 레전드』 나서스 여성화 팬아트 기반. 자칼 투구·청록 금 갑옷이 원작 디자인 | 비상업 유지. 공개 홍보·출품·수익화 전 디자인 교체 |
| 잡화점 쓰레쉬 | 『리그 오브 레전드』 쓰레쉬 여성화 팬아트. 이름·낫·등불·초록 도깨비불이 원작 그대로 | 비상업 유지. 공개 전 이름·외형 교체 우선 |
| 우체부 신짜장 | 『리그 오브 레전드』 신 짜오 일러스트 기반. 이름만 바꾸고 창·갑옷은 원작 디자인 | 비상업 유지. 공개 전 외형 교체 |
| 순경 볼리바스 | 『리그 오브 레전드』 볼리베어 "경위" 스킨을 사람으로 바꾼 팬아트 | 비상업 유지. 공개 전 외형 교체 |
| 기자 잔나 | 『리그 오브 레전드』 잔나 "기상캐스터" 스킨 팬아트. 이름·외형이 원작과 같음 | 비상업 유지. 공개 전 이름·외형 교체 우선 |
| 빵집 카페 프리렌 | 『장송의 프리렌』(야마다 카네히토·아베 츠카사 / 쇼가쿠칸) 캐릭터 그대로. 이름·외형이 원작과 같음 | 비상업 유지. 공개 홍보·출품·수익화 전 반드시 교체 |
| 등대지기 가붕 | 『리그 오브 레전드』 가렌 초상 기반(Riot Games). 이름만 바꾸고 갑옷·망토는 원작 디자인, 대검 대신 등불 | 비상업 유지. 공개 전 외형 교체 |
| 어시장 럭스 | 『리그 오브 레전드』 럭스(Riot Games). 이름·외형이 원작과 같음, 가붕의 동생 설정도 원작 남매 | 비상업 유지. 공개 전 이름·외형 교체 우선 |
| 빵집 알바생 힘멜 | 『장송의 프리렌』 힘멜(야마다 카네히토·아베 츠카사 / 쇼가쿠칸) 그대로 | 비상업 유지. 공개 홍보·출품·수익화 전 반드시 교체 |
| 도서관 사서 베아트리스 | 『Re:제로부터 시작하는 이세계 생활』 베아트리스(나가츠키 탓페이 / KADOKAWA). 원작의 어린 외형을 성인 체형으로 바꿔 그림 | 비상업 유지. 공개 전 반드시 교체 |
| 악사 봇치 | 『봇치 더 록!』 고토 히토리(하마지 아키 / 호분샤) 그대로 | 비상업 유지. 공개 전 반드시 교체 |
| 텃밭 할머니 츠나데 | 『나루토』 츠나데(키시모토 마사시 / 슈에이샤) 그대로 | 비상업 유지. 공개 전 반드시 교체 |
| 행상인 마키마 | 『체인소 맨』 마키마(후지모토 타츠키 / 슈에이샤, 애니메이션 MAPPA). 외형·말투를 원작대로 고증 | 비상업 유지. 공개 전 반드시 교체 |
| 대학생 야니네코 | 『야니네코』(냥냥팩토리 / 코단샤) 그대로. 원작처럼 담배를 문 모습 | 비상업 유지. 공개 전 반드시 교체, 담배 묘사는 공개 등급 확인 |
| 부동산 신형만·봉미선 | 『짱구는 못말려』(Crayon Shin-chan, 우스이 요시토 / 후타바샤) 노하라 히로시·미사에 부부 그대로. 이름은 한국판 이름, 외형·성격이 원작과 같음. 사용자 제공 참조 그림은 생성 입력으로만 쓰고 저장소에 두지 않음 | 비상업 유지. 공개 홍보·출품·수익화 전 반드시 교체 |
| 가구점 목수 발키리 | 『클래시 로얄』·『클래시 오브 클랜』 발키리(Supercell). 주황 머리·도끼·팔 보호대가 원작 디자인, 옷은 마을용으로 튜닉과 목수 앞치마로 바꿈. 사용자 레퍼런스 그림은 저장소에 없음 | 비상업 유지. 공개 홍보·출품·수익화 전 이름·외형 교체 |
| 증권사 지점장 무잔 | 『귀멸의 칼날』 키부츠지 무잔(고토게 코요하루 / 슈에이샤) 패러디. 흰 정장·흰 중절모·검은 망토 차림과 거만한 분위기만 빌렸고, 마을용으로 증권사 직원(시세표)으로 바꿈. 원작의 혈귀·식인 설정과 대사는 쓰지 않고 모든 대사는 새로 씀. 사용자 레퍼런스 그림은 저장소에 없음 | 비상업 유지. 공개 홍보·출품·수익화 전 이름·외형 교체 |
| 목장주 닐라 | 『리그 오브 레전드』 닐라(Riot Games). 이름·외형이 원작과 같고 옷만 목장주 차림(우유 통·밧줄) | 비상업 유지. 공개 전 이름·외형 교체 우선 |
| 과수원 주인 하쿠 | 『센과 치히로의 행방불명』 하쿠(스튜디오 지브리). 20대 중반 성인으로 그림, 과일 바구니 | 비상업 유지. 공개 홍보·출품·수익화 전 반드시 교체 |
| 대장장이 오른 | 『리그 오브 레전드』 오른(Riot Games). 원작 색(분홍 수염·라벤더 피부·청동 갑옷) 그대로 | 비상업 유지. 공개 전 외형 교체 |
| 의사 메르시 | 『오버워치』 메르시(Blizzard). 마을 여름 의사 차림으로 바꿨지만 얼굴·후광·이름이 원작 | 비상업 유지. 공개 전 이름·외형 교체 우선 |
| 점쟁이 쿠도 신이치 | 『명탐정 코난』 쿠도 신이치(아오야마 고쇼 / 쇼가쿠칸). 대화 그림은 20대 중반 성인, 마을 치비는 '코난' 변장 차림(사용자 결정). 연애 대사는 성인 신이치로만 씀 | 비상업 유지. 공개 홍보·출품·수익화 전 반드시 교체 |
| 은행 직원 나모 (2026-10-03까지 '냐모') | 『사니양 연구실』 나모(테일즈샵) 기반, 이름도 원작과 같음, 사용자 확인(2026-10-02). 원작의 푸른 장발 수인 대학원생을 마을 은행원으로 옮김. 대사는 원작 설정(실무 도맡는 일벌레, 허당, 저질 체력, 덕질)만 빌려 새로 씀 | 비상업 유지. 공개 홍보·출품·수익화 전 이름·외형 교체 |
| 주점 주인 샹크스 | 『원피스』 샹크스(오다 에이치로 / 슈에이샤). 이름·빨간 머리·눈가 흉터·왼쪽을 덮는 검은 망토가 원작 디자인. 대사는 말투·소재(술, 친구, 모험, 밀짚모자 약속)만 빌려 새로 씀 | 비상업 유지. 공개 전 반드시 교체 |
| 화투방 예림이 | 영화 『타짜』(원작 허영만·김세영 만화, 2006 영화)의 정마담을 모티프로 한 오리지널 캐릭터. 그림은 영화 속 차림(단발·흰 홀터넥·진주)만 참고했고 배우 얼굴은 쓰지 않음, 담배 대신 화투패. 대사는 원작 대사를 옮기지 않고 새로 씀 | 비상업 유지. 실존 배우를 닮게 바꾸지 않기. 공개 전 외형 재검토 |
| 카지노 딜러 미쿠 (2026-10-03까지 '루미') | 크립톤 퓨처 미디어의 하츠네 미쿠 풍 그림(청록 트윈테일)에 2026-10-03부터 이름·말투(노래·무대·파)도 미쿠. 실제 곡 가사·곡명은 쓰지 않음 | 비상업 유지(피아프로 캐릭터 라이선스 범위). 공개 홍보·출품·수익화 전 이름·외형 교체 |
| 화투 SVG | CC BY-SA 4.0 — 변형해 배포하면 변형물도 같은 라이선스 | 무변형 사용 + 출처 표기 유지 |
| kArchive GLB | 출처 표기 필수·원본 재판매 금지, CC 아님(약관 변경 가능) | 화면 크레딧 유지, 다운로드 시점 약관 기록 보관. 웹용 최적화 사본은 "수정 허용" 범위 |
| 3DAssets CC0 | 제약 없음 | — |
| 실존 친구 7명 | 이름과 사진 기반 캐릭터가 공개 저장소·공개 페이지에 있음 | 친구들 동의 확인, 필요하면 저장소 비공개 전환 |

## 회관과 분장실의 2D 아트

Higgsfield의 GPT Image 2.5로 회관 배경·카지노 배경·독립 테이블과 세 캐릭터 컬렉션을 새로 생성했습니다. **새 생성은 6건, 사용 크레딧은 18(271 → 253)**입니다. 분장실은 앞서 승인된 `dressing-room.png`를 재사용하여 이번 실행에서 다시 생성하지 않았습니다. 앞선 콘셉트 3장 제작의 9크레딧은 이번 18크레딧과 별도입니다.

| 배포 원본 파일 | 제작·재사용 | 용도 |
|---|---|---|
| `public/assets/lounge/club-room.webp` | 새 회관 배경 | 사람과 이동식 테이블을 포함하지 않는 로비 배경 |
| `public/assets/lounge/club-casino.webp` | 새 카지노 배경 | 같은 건물의 저녁 게임방 배경 |
| `public/assets/lounge/club-table.webp` | 새 독립 테이블 | 배경과 분리하여 배치하는 테이블 그림 |
| `public/assets/lounge/club-wardrobe.webp` | 기존 `dressing-room.png` 재사용 | 분장실 왼쪽 착용 미리보기 배경 |
| `public/assets/lounge/club-friends-classic.webp` | 새 기본복 시트 | 일곱 친구의 기본복 |
| `public/assets/lounge/club-friends-street.webp` | 새 스트리트룩 시트 | 일곱 친구의 스트리트룩 |
| `public/assets/lounge/club-friends-smart.webp` | 새 외출복 시트 | 일곱 친구의 외출복 |

각 캐릭터 시트는 4열 × 2행으로 도원·강재·민서·승준 / 민재·재민·호현·빈칸 순서입니다. 세 컬렉션의 **일곱 친구 × 세 의상 = 21개 전신 모습**이며, 21명의 다른 인물이 아닙니다. 기존 얼굴 특징과 의상 디자인을 기준으로 선화와 명암을 정리했습니다. 시트의 파란 머리는 런타임 염색용이고, 마젠타 배경은 렌더러에서 제거합니다. 실제 화면의 머리색은 저장된 코디를 따릅니다.

새 WebP 7개는 생성 아트를 게임용 이미지로 변환한 파일입니다. 도원의 와이드 팬츠·데님·미쿠 복장, 만두머리, 응원 머리띠와 기존 안경·꽃 머리핀은 원래 자산을 유지합니다(모자는 게임에서 제거). 따라서 도원의 모든 추가 코디를 새 그림으로 다시 만든 것은 아닙니다. 기존 의상의 걷기·인사 프레임과 호랑이 임티, 화투·체스 SVG도 재사용합니다.

회관·카지노는 **2D 배경·테이블 이미지와 Canvas 캐릭터**를 합성합니다. 내 방의 ‘방 산책’은 Three.js로 렌더링하는 실시간 3D 방이며, 기존 Canvas 캐릭터를 빌보드로 표시합니다. 3D 캐릭터 모델·리깅은 만들지 않았습니다. 분장실과 산책방은 같은 코디·염색 렌더러를 사용합니다. 분장실의 옷 중심 썸네일은 기존 전신 그림을 화면에서 잘라 보여주며 원본 인물 그림을 별도 도형으로 대체하지 않습니다.

## Pages 이미지 패키징

`scripts/build-standalone.mjs`는 두 매니페스트의 모든 경로를 읽어 파일이 있는지 확인하고, 각 파일의 SHA-256 앞 12자리를 넣은 이름으로 `<out>/assets/`에 저장한 뒤 게임 코드의 경로를 `./assets/...` 상대 URL로 바꿉니다. 앱 JS·CSS도 해시 파일로 분리되어 `index.html`은 작고, 에셋만 바뀐 배포에서는 코드 캐시를 재사용합니다. 이미지는 600KB 초과 시 경고, 3MB 초과 시 실패(예외 목록의 아틀라스 제외)이며, 모델은 1MB 경고·4MB 실패입니다. 이전 버전의 해시 파일은 매니페스트 수에 포함하지 않습니다.

## 섯다 테이블

고스톱에서 사용하는 원본 화투 SVG 중 `m01-01`~`m10-02`의 20장(각 월의 01·02 파일)을 수정 없이 재사용합니다. Spenĉjo / Marcus Richert / Louie Mantia Jr.의 CC BY-SA 4.0 출처와 아래 화투 라이선스를 유지합니다. 섯다 전용 화면의 천 테이블·패 뒷면·월 표시·배분 모션은 CSS로 제작했으며 섯다 추가 당시 별도 이미지를 생성하지 않았습니다. 카드 자체가 벡터라 확대해도 선명하고, 현재는 위 Pages 패키징 방식으로 별도 이미지 파일을 참조합니다.

족보 구현은 [한게임 공식 화투 가이드](https://mgostop.hangame.com/guide/combine/04_04_game_mode.html)를 참고했습니다. 멍텅구리 구사의 9땡 한도와 재경기 정책 등 실제 적용한 규칙은 README 및 게임 안에 명시합니다.

## 도원 추가 코디

내장 imagegen으로 기존 도원의 얼굴·전신 그림을 참조해 아래 에셋을 각각 1회 생성했습니다. 의상과 머리는 완전한 전신 그림으로 교체하고 응원 머리띠는 이마 위치에 맞춰 올립니다. 그림의 원본 파일은 보존하고, 머리 부분만 런타임에서 염색해 청바지·미쿠 복장의 색을 유지합니다.

| 파일                                                          | 실제 크기 / 배치   | 내용                                                           |
| ------------------------------------------------------------- | ------------------ | -------------------------------------------------------------- |
| [daowon-outfits.png](public/assets/lounge/daowon-outfits.png) | 3072×2048 RGB, 3×2 | 와이드 팬츠·데님·하츠네 미쿠 복장, 윗줄 단발 / 아랫줄 만두머리 |
| [daowon-buns.png](public/assets/lounge/daowon-buns.png)       | 1254×1254 RGB, 2×2 | 기존 클래식·스트리트 / 스마트·데일리 의상의 만두머리 버전      |
| [hachimaki.png](public/assets/lounge/hachimaki.png)           | 1774×887 RGBA      | 흰 천·붉은 원의 일본 응원 머리띠, 실제 투명 배경               |

2026-09-24 미쿠 칸 재생성: 오른쪽 열(하츠네 미쿠 복장 2칸)만 Higgsfield GPT Image 2.5(2K, high, 16:9, 2.75 크레딧)로 다시 그렸습니다. 작업 ID: `10090d30-9144-4271-81d7-fe47049b6612`. 기존 아틀라스를 참고 이미지로 넣어 얼굴·자세·그림체를 유지하고, 손가락이 보이는 손, 토시와 팔 사이의 틈 제거, 선명한 외곽선을 요청했습니다. 마젠타 배경은 색차 키로 알파를 구한 뒤 가장자리 색을 역산해(스필 제거) 손끝의 분홍 번짐을 없애고 정확한 #ff00ff 위에 이진 경계로 다시 얹었습니다. 아틀라스는 3072×2048(1024px 칸)로 키웠고, 나머지 네 칸은 기존 512px 칸을 lanczos3로 2배 확대한 것입니다(런타임은 이미지 크기에서 칸 크기를 계산). 미쿠 칸의 눈높이는 `lounge-sprites.ts`에서 117/123으로 다시 쟀습니다.

정확한 프롬프트: [새 의상](public/assets/lounge/daowon-outfits.prompt.txt), [만두머리](public/assets/lounge/daowon-buns.prompt.txt), [하치마키](public/assets/lounge/hachimaki.prompt.txt). 춘리의 양쪽 만두머리와 하츠네 미쿠 복장을 참고한 생성 팬아트이며 공식 게임·캐릭터 이미지 파일을 다운로드한 것은 아닙니다.

## 기존 라운지 에셋과 원본 제작 기록

고스톱 테이블·패 뒷면·획득패 영역은 CSS로 직접 제작했습니다. 패 내기, 뒤집기, 수거, 상대 피 가져오기 모션은 기존 화투 SVG에 Web Animations를 적용하며, 원본 아트 파일은 변경하지 않습니다. 공개 카드 이동 기록만 각 클라이언트에 전달합니다.

2D 전신 렌더러는 얼굴·몸·옷을 잘라 합성하지 않습니다. 기존 모션 스프라이트와 액세서리를 재사용하고, 의상 변경은 일곱 친구의 완전한 전신 그림을 교체합니다.

| 파일                                                                    | 출처 / 실제 크기                      | 용도                                       |
| ----------------------------------------------------------------------- | ------------------------------------- | ------------------------------------------ |
| friends-motion.png, accessories.png, hohyeon-friend.png | 기존 생성 에셋 재사용                 | 원래 전신·걷기·인사, 안경·머리핀, 호현 |
| lounge-friends-classic.png                                              | 내장 imagegen, 1774×887               | 4×2 배치의 일곱 친구 기본복                |
| lounge-friends-street.png                                               | classic을 참조한 imagegen, 1774×887   | 얼굴과 포즈를 유지한 스트리트룩            |
| lounge-friends-smart.png                                                | classic을 참조한 imagegen, 1774×887   | 얼굴과 포즈를 유지한 외출복                |
| lounge-room.png                                                         | 내장 imagegen, 1536×1024              | 로비 배경                                  |
| wK...wP, bK...bP.svg                                                    | Chessnut / Alexis Luengas, Apache-2.0 | 체스 기물 12개, 원본 그대로                |
| m01-01...m12-04.svg                                                     | Spenĉjo, CC BY-SA 4.0                 | 한국 화투 48장, 원본 그대로                |

생성 시트의 순서: 도원·강재·민서·승준 / 민재·재민·호현·빈칸. 실제 배경은 #fb03fa 또는 #fa04fa에 가까운 마젠타여서 런타임에서 허용 범위로 제거합니다. 청색 머리는 런타임 염색 채널입니다. 시트별 생성은 한 번씩 실행했으며 요청한 2048×1024보다 작은 1774×887 결과를 사용합니다. 전체 프롬프트는 public/assets/lounge/*.prompt.txt에 있습니다. 원본 이미지를 생성 후 업스케일했다고 주장하지 않습니다.

Chessnut 원본: https://github.com/LexLuengas/chessnut-pieces . LICENSE와 COPYRIGHT를 같은 폴더에 보관합니다. chess.js 1.4.0은 BSD-2-Clause이며 CHESS-JS-LICENSE.txt를 보관합니다.

화투는 https://github.com/itsent-lab/hwatu/tree/main/apps/web/public/cards/hwatu 에서 다운로드했습니다. 제작 Spenĉjo, 디자인 Marcus Richert, Louie Mantia Jr.의 원안에 기반합니다. **아트 라이선스는 저장소 코드의 MIT가 아닌 CC BY-SA 4.0**입니다. https://creativecommons.org/licenses/by-sa/4.0/ . HWATU-ATTRIBUTION.txt와 hwatu-verification.json에 원저작물, 출처, 검증값을 보관합니다. 아트 변형은 없으며 SVG를 게임 화면 크기에 맞춰 표시합니다.

기본 규칙 참고: chess.js 공식 저장소, 한게임 3인 고스톱 가이드, 피망 고스톱 가이드(개인 마지막 패의 특수 피 보너스 제외, 1~5피 피박). 지역별 차이가 있는 규칙은 README 및 게임 안 규칙 설명으로 명시합니다.

아래는 섬·극장 에셋의 이전 기록입니다(두 페이지와 `legacy/assets/`는 2026-09 삭제, 출처·라이선스 기록으로 보존).

---

# 여섯섬 에셋 제작 기록

2026-09-11 생활 확장판. 새 배경·가구·시설은 OpenAI 내장 `image_gen` 도구로 제작했습니다. 원본 사진은 게임 배포에 포함하지 않습니다.

## 실제 AI 업스케일

지도와 실내 배경은 [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN)의 공식 `realesr-animevideov3-x4` 모델로 각각 **1536×1024 → 6144×4096** 신경망 추론을 수행했습니다. 추론 후 크기를 늘리는 보간은 하지 않았습니다. 지도 구조와 실내 2×2 배치는 유지하며, 최종 배포에는 품질 95 WebP를 사용합니다. 확대된 디테일은 모델이 보완한 표현입니다.

- 런타임: Tencent NCNN 1.0.20260526, CPU 4 threads, tile 256, padding 24.
- 공식 모델 배포: [Real-ESRGAN v0.2.5.0](https://github.com/xinntao/Real-ESRGAN/releases/tag/v0.2.5.0).
- 모델 SHA256: `548a36f9c3f4ab8da56cd3b13badf23968bee207b396dad14d04b830e5f2ab2d`.
- 모델/NCNN: BSD-3-Clause. 참고한 NCNN Vulkan 프런트엔드: MIT. 라이선스 원문은 `licenses/`에 보관합니다. 모델과 런타임은 웹 게임에 포함되지 않습니다.
- 실제 신경망 추론, 원본/결과 크기와 해시 검사, 전체 지도와 확대 비교 이미지 육안 검사를 완료했습니다.

## 로그인 미리보기

`public/assets/lounge/login/*.webp`의 7개 전신은 기존 `loungeSprites().draw()`에 `defaultLook()`를 적용해 440×540 캔버스로 사전 렌더링한 파생 이미지입니다. 투명 lossless WebP 합계 667,580바이트이며 원본 캔버스와 알파·보이는 RGB 픽셀이 일치합니다. 새 AI 생성은 사용하지 않았습니다. 같은 파일을 계정 선택 얼굴과 전신 미리보기에 재사용하고, 등장·인사·대기 움직임은 CSS로 적용합니다. 로그인 전에는 전체 의상·소품 아틀라스를 다운로드하지 않습니다.

## 섬 게임 배포 파일 (legacy)

| 경로                              | 해상도           | 내용                                     |
| --------------------------------- | ---------------- | ---------------------------------------- |
| `legacy/assets/island-hd.webp`    | 6144×4096        | AI 업스케일한 전체 섬 지도               |
| `legacy/assets/interiors-hd.webp` | 6144×4096        | 집·상점·공방·박물관, 2×2 배경            |
| `legacy/assets/furniture.png`     | 1254×1254 RGBA   | 가구 16종, 4×4 투명 아틀라스             |
| `legacy/assets/facilities.png`    | 1254×1254 RGBA   | 공방·박물관·텃밭·카페, 2×2 투명 아틀라스 |
| `legacy/assets/friends-v2.png`    | 기존 캐릭터 시트 | 도원·강재·민서·승준·민재·재민            |
| `legacy/assets/mayor-hohyeon.png` | 기존 캐릭터      | 호현 촌장                                |

가구와 시설은 생성된 알파 채널을 그대로 보존합니다. 가구는 `naturalWidth / 4`의 소수점 셀 경계를 사용합니다. 일부 셀 가장자리에는 생성 이미지의 작은 그림자 흔적이 있습니다. 새 에셋은 프롬프트당 한 번 생성했고 추가 변형본은 만들지 않았습니다. 아래 프롬프트의 요청 해상도와 실제 생성 해상도가 다른 경우 위 표가 실제 파일 값입니다.

최종 지도 SHA256: `10d982f3734c0ef6949a961fabfdfd8376cfc77fb3c7d91d3e293950a2339bfd`.

최종 실내 SHA256: `9aadca5dd797a4183aa0e44a584168b0cec6c4ba7113e6e14cf9dc929f319a4d`.

## Prompts

### interiors-atlas.png

```text
Use case: stylized-concept.
Asset type: production background texture atlas for the original Korean cozy life simulation game 우리들의 여섯섬.
Create exactly one landscape image, 1536x1024 or higher, showing a precise 2x2 atlas of FOUR equal rectangular room backgrounds. The canvas has exactly two columns and two rows; boundaries exactly at 50% width and 50% height. No gutters, no margins, no grid lines, no labels, no people or animals. Each room fills its own quadrant all the way to that quadrant's edge.
Style: original warm painterly 2.5D rural island game illustration, delicate gouache/watercolor textures, soft rounded natural wooden forms, fine handcrafted detail, muted cream, honey wood, moss green, soft teal, tiny terracotta accents, cozy daylight. Cohesive with a sunny illustrated island full of cottage roofs, green orchards and turquoise sea; not copied from an existing franchise.
All four camera views IDENTICAL: near top-down frontal orthographic room view; back wall occupies upper 20 percent of each room, visible floor occupies lower 80 percent. No roof. Rear horizontal wall, left and right short walls, broad rectangular playable floor with no central obstructions. Bottom edge open with a clearly visible bottom-center doorway threshold.
TOP LEFT: cozy cottage interior, small bed against upper-left side and compact sofa against upper-right wall, modest rear window, warm plank floor, mostly empty central and lower floor.
TOP RIGHT: acorn general shop, full-width low counter at very back, stocked wood shelves against left and right sides, baskets near side walls, pale wood floor with open central and lower walking area.
BOTTOM LEFT: rustic crafting workshop, workbench along rear wall, hanging tools on rear wall and timber/material racks along side walls, warm worn wood floor, open central and lower walking area.
BOTTOM RIGHT: small natural-history museum, aquarium tanks and glass specimen displays along rear wall and rear corners, a few side-wall exhibit cases, pale stone floor, open central and lower walking area.
Constraint: furniture/display details cluster within the rear 25 percent and far left/right 18 percent of each quadrant; maintain large clear floors. No text, signs with writing, logos, watermarks, user interface or characters.
```

### furniture-atlas.png

```text
Use case: stylized-concept.
Asset type: production transparent furniture sprite atlas for the original Korean cozy life simulation 우리들의 여섯섬.
Create one square 2048x2048 PNG if possible, exactly 4 columns by 4 rows, SIXTEEN equal square cells. TRANSPARENT BACKGROUND with genuine alpha channel: empty pixels completely transparent, not white, not checkerboard painted into the image. No grid lines, labels, cell borders, text, people or animals.
Each cell contains one isolated centered furniture object. Every object fully contained with a generous transparent margin of at least 15 percent on all four sides of its own cell. All object art same camera and same world scale: front-facing orthographic view from a slightly elevated 2.5D camera, seeing front and top. Soft delicate contact shadows only under each individual object, never bleeding to cell edges.
Style: original warm handcrafted rural island game illustration, painterly gouache/watercolor, natural oak wood, rounded adorable forms with readable silhouettes, cream, honey, moss green, soft teal and terracotta, fine details but clean silhouettes. Match sunny cottage-island map art.
Read strictly LEFT TO RIGHT, TOP TO BOTTOM:
Row 1: flowering terracotta flower pot; simple wooden chair; glowing paper lantern on a little wooden stand; small cream camping tent.
Row 2: rectangular wooden table; cozy two-seat soft teal sofa; wooden bookshelf full of books; wooden single bed with pale cream bedding.
Row 3: folded-edge red-and-cream checked picnic rug spread flat; wooden garden bench; short rustic garden fence segment; small round stone water fountain.
Row 4: vintage wooden tabletop radio; rectangular raised wooden garden planter with leafy plants; warm stone fireplace with small fire; potted small fruit tree with orange fruit.
Exactly sixteen separate objects, no extra props outside their silhouettes. Common scale while allowing naturally smaller objects more negative space. No landscape, room, background color, checker pattern, presentation sheet background, text or watermark. Preserve genuine transparent alpha around all sprites.
```

### facilities-atlas.png

```text
Use case: stylized-concept.
Asset type: production outdoor facility sprite atlas for the original Korean cozy life simulation 우리들의 여섯섬.
Create one square 2048x2048 PNG if possible: precisely 2 columns by 2 rows of FOUR equal square cells. Genuine transparent PNG alpha background, all empty pixels completely transparent, not opaque white or a drawn checkerboard. No grid, no gutters, no borders, no text or labels, no people or animals.
Each cell contains a single complete centered isolated small rural facility, with generous transparent margin at least 12 percent per side. Camera identical across all four: front-facing orthographic from slightly above, warm 2.5D game illustration. Buildings' front doors are centered low on their front wall. Consistent world scale and light from upper left. Original painterly gouache/watercolor rural island art: soft rounded cottages, cream stucco, honey timber, muted terracotta and teal shingle roofs, mossy green plants, fine handcrafted details matching a sunny turquoise-sea village map.
TOP LEFT: rustic crafting workshop hut, warm timber framing, compact teal pitched roof, centered wooden front door, little side window and tools neatly resting by side wall.
TOP RIGHT: small natural-history museum greenhouse, symmetrical quaint cream stone cottage base and glass conservatory roof, centered welcoming doorway, a small sculpted leaf medallion with no text.
BOTTOM LEFT: compact rectangular vegetable garden plot, neatly arranged raised wooden planter boxes with carrots, leafy greens and tomato plants; all planters contained on one tiny earthy garden footprint, no building.
BOTTOM RIGHT: cozy village café, cream cottage with terracotta roof, centered wood door, small windows, modest striped cream and moss-green awning, small potted flowers at the facade; no writing on any sign.
No large surrounding terrain or scenery, no landscape background, no opaque rectangles, no cast shadows reaching cell edges. Exactly four isolated assets suitable for overlaying on a painted island map. Preserve true transparent alpha.
```

## 2026-09-11 캐릭터 모션·꾸미기 확장

내장 `image_gen`으로 걷기와 인사 자세, 착용 소품, 자연물 아틀라스를 추가 제작했습니다. 원본 파일은 보존하며, 머리색과 옷색 변경 및 소품 합성은 게임 실행 중 Canvas에서 수행합니다.

| 게임 파일                          | 실제 해상도   | 용도                                       |
| ---------------------------------- | ------------- | ------------------------------------------ |
| `public/assets/friends-motion.png` | 1024×1536 RGB | 여섯 캐릭터 × 서기·왼발·오른발·인사 24자세 |
| `public/assets/accessories.png`    | 1774×887 RGBA | 안경 3종·꽃 머리핀 (셀 0–3의 모자 4종은 게임에서 쓰지 않음) |
| `legacy/assets/nature-detail.png`  | 1774×887 RGBA | 나무·풀·꽃·돌·나비·갈매기 8종              |

캐릭터 생성 결과의 체크무늬는 실제 투명도가 아니어서 게임에서 가장자리에 연결된 중립색 배경만 제거합니다. 자세별 머리·눈·발 좌표를 측정해 정렬하고, 파란 머리와 청록색 옷의 색상 채널만 염색합니다. 자연물은 셀 경계의 희미한 선을 피하도록 안쪽을 사용합니다. 안경은 측정한 눈 위치에 맞추며, 기본 모습에는 도원의 붉은 머리, 강재의 긴 머리·둥근 안경을 적용합니다. 모자(탐험 모자·밀짚모자·버킷햇·비니·재민 모자)는 캐릭터에 어울리지 않아 게임에서 제거했고, 예전 저장·다른 기기에서 온 모자 값은 '없음'으로 읽습니다. 도원의 응원 머리띠만 남습니다.

친구 아틀라스는 투명도 실패로 교정 시도가 있었으며, 바지가 일관된 첫 교정본을 최종 선택했습니다. 마지막 재생성본은 사용하지 않습니다. 걷기 자세는 서로 다르지만 손과 발의 교차가 모든 프레임에서 완전히 대칭은 아닙니다.

### 최초 생성 프롬프트

#### friends-motion

```text
Use case: identity-preserve.
Asset type: transparent runtime animation atlas for original cozy Korean 2.5D game 우리들의 여섯섬.
Input image: friends-v2.png is the character identity/style reference and edit source. Rebuild this character atlas in the following exact layout; remove all baked glasses, hats, cap, earrings, logos and accessories. Preserve the recognizable large heads, warm round eyes, natural warm skin, hairstyles, face identities and charming soft painted 3D/chibi body silhouettes of its six characters. IMPORTANT: shoulder-length center-parted hairstyle character is a MAN, with an androgynous youthful male face and broader sleeveless shoulders; do not feminize him.
Canvas: PORTRAIT 1024x1536 pixels (or exact 2:3 aspect ratio larger), genuine transparent alpha background. EXACTLY 4 columns and 6 rows, 24 equal SQUARE cells. Thus at 1024x1536 each cell is exactly 256x256. Invisible layout grid only. Each character fully contained in its own cell with at least 10 percent clear margin on each edge. No background, checkerboard painting, border, grid lines, text, numbers, or shadow outside the character. No ground shadows.
Composition: each row repeats exactly ONE character across four different full-body animation poses. Uniform camera front-facing slightly three-quarter, the same across every frame. Keep exact same character scale, proportions, body center, eye/head size and foot baseline within each row. All poses fit comfortably. Only arms/legs change. Four columns must show visibly different limb poses: column 1 neutral standing with arms relaxed; column 2 walking, left foot forward and right arm forward with other limbs back; column 3 walking, right foot forward and left arm forward with opposite limbs back; column 4 cheerful one-hand wave beside head while other arm rests down. Neutral and waving feet both on the same baseline. Walking feet must visibly alternate, not four cloned standing poses.
Row identities, TOP TO BOTTOM, following source atlas left-to-right then top-to-bottom:
ROW 1 도원: the source red straight bob with full blunt bangs and rounded youthful face; casual short sleeve tee, dark shorts, neutral dark/cream shoes. For this special recolorable atlas her red hair must instead be saturated deep BLUE as specified below.
ROW 2 강재: MAN with shoulder-length center-parted hair, friendly youthful MALE face, no glasses, teal sleeveless tank top, dark shorts, cream sneakers. Preserve male identity, modest slightly wider shoulders.
ROW 3 민서: long hair with wispy bangs, natural warm face, no glasses, teal long-sleeved button shirt with collar and rolled cuffs, dark shorts, dark shoes.
ROW 4 승준: MAN with short-to-medium dark source side-parted hair, youthful male face; teal short-sleeved collared shirt, charcoal loose long trousers, cream shoes.
ROW 5 민재: MAN with medium rounded bob parted hair, youthful male face, no glasses, teal short-sleeved casual tee, charcoal relaxed long trousers and cream/dark shoes.
ROW 6 재민: MAN with short cropped hair that was under a brown baseball cap in source; render exposed short hair and NO cap, no earrings. Teal casual short sleeve tee, dark shorts, dark/cream shoes.
RUNTIME COLOR MASK REQUIREMENT: ALL six characters' hair in EVERY frame is saturated DEEP BLUE (#3154ac, with coherent blue highlights/shadows). ALL tops in EVERY frame are saturated TEAL (#20b3ad with teal shading). Never use blue or teal for any skin, trousers, shorts or shoes. Skin natural warm peach. Trousers/shorts/shoes neutral charcoal, brown, black, cream only. No white shirts; all tops teal so application can recolor them. No baked glasses, hats, necklaces, earrings, accessories, patterns or logos.
Style: polish matching source, original painterly 2.5D island game art, softly sculpted forms, smooth painted edges, subtle brush texture, charming large heads and small bodies, delicate warm lighting. High definition individual sprites, readable small-size silhouettes. Do not render any labels or Korean letters. Output raw transparent PNG atlas, not a presentation sheet.
```

#### accessories

```text
Use case: stylized-concept.
Asset type: transparent wearable overlay atlas for original cozy Korean 2.5D game 우리들의 여섯섬.
Create one original PNG game atlas, landscape canvas 2048x1024 pixels, EXACT 4 columns x 2 rows of equal SQUARE cells (each 512x512). Background must be genuinely transparent alpha, not a painted checkerboard or solid color. No rendered grid lines, border, labels, letters, caption, UI, floor or cast shadows.
Composition: exactly ONE isolated wearable item per cell, front-facing with very slight three-quarter volume to match cute softly sculpted chibi people facing camera. All items entirely inside their own cell with generous at least 15 percent margin on every side. Hats are empty isolated garments, never show a head, mannequin, face, hair or person. Eyewear includes complete symmetric lenses with subtle temples, designed to overlay on big round-eyed faces. Frames centered, near-frontal and horizontal. Every accessory must be legible at small sprite scale.
Cells, left to right:
ROW 1 cell 1: simple warm brown baseball cap, softly curved brim at front, rounded crown, no words or logos. Cell 2: cream woven straw hat with softly rounded natural brim. Cell 3: moss-green canvas bucket hat. Cell 4: warm terracotta ribbed knit beanie with folded cuff.
ROW 2 cell 1: dark brown-black round eyeglasses, clear completely transparent lenses and smooth circular frames. Cell 2: delicate thin silver round glasses with clear transparent lenses. Cell 3: dark rounded-rectangle sunglasses with dark softly glossy lenses. Cell 4: small cream-white five-petal flower hairclip, warm yellow center, no head or hair.
Style: original polished painterly 2.5D cozy island game art: softly sculpted forms, warm subtle ambient lighting, gentle brush texture, rounded charming shapes, coherent muted natural colors. Match a family of big-headed warm-eyed doll-like island villagers: clothing and facial accessories have soft painted 3D depth, not flat vector icons. Realistic enough material texture to distinguish cloth, straw, knit and metal. No trademarked characters or franchise cloning. No duplicate items, extras, shadows or backgrounds. Output raw transparent PNG atlas.
```

#### nature-detail

```text
Use case: stylized-concept.
Asset type: transparent environmental decoration atlas for original cozy Korean 2.5D island game 우리들의 여섯섬.
Create one original high-detail PNG game atlas. Canvas landscape 2048x1024 pixels, EXACTLY 4 columns by 2 rows of equal SQUARE cells, each 512x512. Genuine transparent alpha background, no painted checkerboard, solid backdrop, gradients, grid lines, border, letters, labels, UI or landscape. Exactly one isolated subject/group per cell, fully contained with at least 15 percent clear margin on all four sides.
All subjects use consistent painterly 2.5D game rendering, gently elevated isometric three-quarter camera angle, soft warm daylight from upper left, naturally rounded shapes. Match a cozy hand-painted woodland island: yellow-green meadow grass; broad deciduous trees with clustered olive/moss/light lime leaves; blue-green tiered conifers; irregular warm gray rocks; creamy beaches and bright turquoise coastal water in the world, but NO background water, beach or land patches here. Distinct original art, not franchise clones.
ROW 1, left to right:
1. A mature soft-leaved deciduous tree: single sturdy warm brown trunk, broad rounded asymmetric layered canopy of moss and lime foliage, visible leaf groups and painterly details. Full tree and roots contained.
2. A small pine tree: friendly tapered silhouette of overlapping soft blue-green and olive evergreen tiers, small visible brown trunk. Full tree contained.
3. A lush rounded bush with little pale pink and white flowers scattered throughout its leaf canopy. Full bush isolated.
4. A tuft of meadow grass and a few tiny delicate meadow flowers: fresh light olive/lime blades with small white and pale yellow blossoms, organically grouped, no earth tile.
ROW 2, left to right:
1. A small group of irregular flat stepping stones: 4 or 5 smooth warm gray stone slabs loosely arranged, gentle perspective, subtle texture, no terrain under them.
2. A small shoreline rock group: 3 or 4 rounded angular warm-gray rocks with cream edges and hints of moss in crevices, no water/sand.
3. One tiny cream-white butterfly viewed from above with both wings spread open, delicate muted beige wing veins, slim body and two antennae. This remains ONE isolated butterfly centered in the cell with ample transparent area.
4. One small white gliding seagull viewed from gentle elevated angle, wings spread wide horizontally, soft gray feather shading and a tiny warm yellow beak, no water or sky.
Full objects isolated, no cropping or overlaps between cells, no extraneous decorations or animals. High quality painted textures, readable silhouettes, harmonious visual language. No ground shadows outside subjects. Output a raw transparent PNG atlas.
```

#### correctionPrompt

```text
Use case: precise-object-edit and background-extraction.
Edit this exact 4-column 6-row character animation atlas into a production TRANSPARENT PNG. It failed because the gray-and-white checkerboard is painted into an RGB image. REMOVE ALL checkerboard pixels completely, including the spaces between characters and their limbs/hair. The final PNG must have a real alpha channel with completely transparent background (alpha 0). Do NOT draw any checker pattern, color backdrop, white background, grids, separators, floor or cast shadows. Preserve antialiased clean character silhouettes.
Preserve the exact 1024x1536 portrait canvas and its exact invisible 4x6 layout of 256x256 SQUARE cells. All 24 sprites remain in the same row/column and preserve facial identity, hairstyle, clothing, blue hair and teal tops.
The current figures are too large: uniformly shrink all characters within each cell to about 78% of cell height, never more than 80%, leaving at least 10% transparent margin above the head and below the shoes. Center each sprite horizontally and keep the same baseline at about 88% of each cell height. Keep equal head/body scale across four frames of a row. No cell overlaps.
A specific wardrobe error: ROW 5 COLUMN 4 (the waving medium-bob-haired male) must wear the same charcoal LONG LOOSE TROUSERS and cream/dark shoes as the other three characters in row 5. No shorts in row 5. Every other row keeps its existing clothing.
A specific pose error: each COLUMN 3 walking pose must visibly reverse the arm and leg swing from COLUMN 2, so the opposite foot AND opposite hand come forward. Both arms are allowed to be out of contact with body. Column 1 stands neutrally; column 4 waves one hand beside head with other arm resting.
Hair stays deep saturated BLUE (#3154ac) in ALL frames, tops stay saturated TEAL (#20b3ad); natural warm skin and neutral trousers/shoes. No accessories. Preserve existing soft painterly 2.5D large-headed cozy character style. It is vital that background be actual alpha transparency. Output one corrected atlas PNG.
```

#### freshTransparencyRetryPrompt

```text
Create a TRANSPARENT PNG with a real alpha channel containing ONLY 24 separate cute game characters. All empty pixels must be alpha=0. NO checkerboard painting. NO solid background. NO grid, text, labels, shadows or scene.
Canvas portrait, exact ratio 2:3, ideally 1024x1536 or 2048x3072. EXACT 4 COLUMNS x 6 ROWS of equal SQUARE cells. One complete full-body figure per cell. Every figure must fit completely with 12% blank margin at the TOP and BOTTOM, and at least 12% blank margin on left/right; character height is 76% of square cell. No border or visible separator. This is a raw atlas for the Korean cozy island game 우리들의 여섯섬, but do not render this name.
Original polished soft painterly 2.5D chibi game art: very large rounded heads, small bodies, big warm dark brown eyes, natural light peach skin, tiny friendly closed smiles, subtle rosy cheeks, delicate painted hair strands and soft 3D shading. Front-facing with very slight three-quarter volume. All characters share camera and warm lighting. Smooth natural silhouettes, slightly toy-like proportions, charming and calm, not flat cartoon icons.
CRITICAL COLOR MASKS: Every character in every frame has saturated deep BLUE hair #3154ac with blue shading. All tops are saturated TEAL #20b3ad with teal shading. This is intentional for runtime recoloring. Natural warm skin. Shorts, long trousers and shoes only neutral charcoal/black/brown/cream. Absolutely no caps, glasses, earrings, jewelry, hairclips, logos, embroidery or other accessories.
Rows define six distinct characters, repeated with same identity, hair and clothing throughout row:
ROW 1: feminine youthful person, smooth chin-length blunt bob with full straight bangs and rounded face. Teal short-sleeve casual T-shirt, charcoal denim SHORTS, cream socks and charcoal/cream sneakers.
ROW 2: youthful MAN, shoulder-length CENTER-PARTED softly straight hair, thicker eyebrows, gentle male face, modest slightly broader shoulders, teal SLEEVELESS tank top, charcoal SHORTS, cream socks and cream sneakers. Long-haired MALE, not female.
ROW 3: feminine youthful person, long straight hair down to hips with wispy full bangs and oval round face, TEAL LONG-SLEEVED collared button shirt with rolled cuffs, charcoal SHORTS and dark shoes.
ROW 4: youthful MAN, short soft SIDE-PARTED hair with subtle loose waves, teal SHORT-SLEEVE COLLARED button shirt, charcoal LOOSE LONG TROUSERS covering legs, cream sneakers.
ROW 5: youthful MAN, medium-length rounded bob hair parted in middle and ending around jaw/neck, teal short-sleeve casual T-shirt, charcoal LOOSE LONG TROUSERS and cream/dark sneakers. Long trousers in ALL FOUR frames including wave.
ROW 6: youthful MAN, SHORT CROPPED hair with side-swept fringe, warm round face and visible ears, teal short-sleeve casual T-shirt, charcoal SHORTS, cream socks and charcoal/cream sneakers. No hat.
Columns define animation poses, repeated for every row:
COLUMN 1: neutral standing, feet planted together, both arms relaxed down.
COLUMN 2: walking LEFT FOOT FORWARD, RIGHT ARM FORWARD with bent elbow, left arm back and right leg back. Visible stride.
COLUMN 3: walking RIGHT FOOT FORWARD, LEFT ARM FORWARD with bent elbow, right arm back and left leg back. Clearly REVERSE column 2 arm and leg movements, not duplicate.
COLUMN 4: cheerful ONE-HAND WAVE, one hand raised beside head palm open, other arm relaxed by side. Both feet planted on same neutral baseline.
Within each row, hold the exact same head size, hair, identity, body scale and center; feet rest on baseline at 87% height of the cell. Poses visibly change the limbs without shifting whole character. 24 separate sprites, four columns six rows, no clipping. Use actual transparent alpha, not a visualization of transparency.
```

## Jaemin original cap restoration (2026-09-14)

- ~~public/assets/jaemin-cap.png~~: removed with the hats (재민's chestnut cap is no longer worn).
- Generated using built-in imagegen, followed by one focused crown/transparency correction. The delivered PNG is RGB with a painted neutral checkerboard, despite the transparency request. The character renderer removes its edge-connected neutral backdrop at native resolution before scaling, using the existing motion-sheet cleanup.
- Only Jaemin wearing the cap uses this dedicated asset. It is fitted to each pose at 1.03 times the hair width and near the crown, replacing the generic 1.18-width raised cap. The brim stays above the eyes. Other hats, colors and all other characters are preserved. Saved cap appearances automatically use the updated art.

### Initial generation prompt

```text
Use case: stylized-concept
Asset type: one transparent game accessory sprite, replacement baseball cap for a chibi character.
Primary request: Recreate ONLY the brown embroidered baseball cap worn by Jaemin, the boy at the BOTTOM RIGHT of reference image 1, as a single isolated cap. Restore his original design, with a snug LOW CROWN and compact curved brim. The hat must fit closely to a small round head, never look inflated, tall, oversized, or like a dome.
Input images: Image 1 is the authoritative ORIGINAL design reference (bottom-right boy only). Image 2 is supporting style and camera reference for the bottom-row boy; do not draw the boy.
Subject: one warm dark chestnut-brown baseball cap, softly worn cotton fabric, subtle stitched panels, tiny top button, compact gently curved brim. Preserve the original small cluster of delicate cream and muted-orange daisy embroidery on the front panel, slightly toward the viewer's left. Tiny understated flowers, no lettering, no branding.
Style/medium: polished soft 3D chibi game illustration, matching the original cap's material, color, gentle highlights and lighting.
Composition/framing: frontal view with only a very slight three-quarter turn like the original reference; near-horizontal brim that can overlay the frontal bottom-row head. Visibly low shallow crown. Total visible cap width divided by total visible cap height approximately 1.8 (between 1.7 and 1.9), including brim. One centered cap, full silhouette uncropped. Useful content fills most of a close landscape canvas with modest transparent margins.
Scene/backdrop: genuine transparent RGBA background, clean antialiased alpha cutout; preserve actual transparency.
Constraints: exactly ONE cap and no other assets. No head, face, ears, hair, neck, body, hands, mannequin, stand, floor, scenery, backdrop, shadow outside the cap, checkerboard pattern, lettering, watermark, or text. Do not reproduce any other character or accessory from either reference.
```

### Focused correction prompt

```text
Use case: precise-object-edit
Asset type: ONE production-ready transparent PNG game accessory sprite.
Edit target: the single brown embroidered cap in the reference image.
Change only these two issues:
1. Reduce the crown height enough that the visible cap silhouette width / total height is approximately 1.8. Flatten the crown into a snug low-profile baseball cap, maintaining natural seam curvature and a compact curved brim. Keep the chestnut brown material, frontal slight-three-quarter orientation, and small cream/orange daisy embroidery.
2. REMOVE THE ENTIRE CHECKERBOARD BACKGROUND and replace it with REAL ALPHA TRANSPARENCY. The checkerboard visible in the input is unwanted painted pixels, NOT the desired background. Every pixel outside the cap must have alpha = 0. Generate an actual RGBA PNG with a genuine transparent background and antialiased alpha edges. Do not draw a checkerboard, gray/white squares, white background, or any backdrop.
One cap only, centered in a tight landscape frame with modest transparent margin, full silhouette visible. No head, face, ears, hair, body, mannequin, floor, stand, exterior shadow, text, watermark or other object. Preserve the embroidered flower design and soft polished chibi game style, making the flower cluster a little smaller only if needed to remain comfortably inside the lower crown.
```

## 우당탕 극장 에셋 (2026-09-15)

OpenAI 내장 imagegen으로 새 에셋 세 장을 생성했습니다. 원본 사진은 배포하지 않습니다. 호현은 일곱 번째 남성 친구로 다시 그렸으며 수염, 콧수염, 턱수염, 수염 그림자를 넣지 않았습니다.

| 파일                                | 실제 해상도 | 처리                                                                                                       |
| ----------------------------------- | ----------- | ---------------------------------------------------------------------------------------------------------- |
| public/assets/hohyeon-friend.png    | 1024 × 1536 | RGB의 그려진 체크 배경을 런타임에서 연결 영역으로 제거. 얼굴 비율을 유지하고 기존 여섯 친구와 크기를 맞춤. |
| legacy/assets/theater-wardrobe.png  | 1254 × 1254 | 실제 RGBA. 4×4로 먼저 나누고 각 셀의 의상 영역을 분리. 상의 8종, 하의 4종, 신발 4종.                       |
| legacy/assets/theater-backstage.png | 1536 × 1024 | 극장 배경. 무대 및 단체 기념사진에 사용.                                                                   |

기존 friends-motion.png, accessories.png를 재사용합니다. 신체와 의상은 Canvas에서 층별로 합성하며, 분리된 의상과 신발 사이의 발목은 연속된 도형으로 연결합니다. 얼굴, 머리, 의상과 배경 일러스트는 생성 에셋입니다. 분장 미리보기의 흔들기·인사·기쁨 모션은 합성 캐릭터의 이동/회전/배율 애니메이션입니다. 새로운 보행 스프라이트를 생성했다고 표기하지 않습니다.

### hohyeon-friend 생성 프롬프트

```text
Use case: identity-preserve
Asset type: ONE full-body chibi adult male actor sprite for a friendly sitcom dress-up game.
Input images: Image 1 is HoHyeon's identity reference. Image 2 is the authoritative visual style and body proportion reference for his six equal friends. This is a redesign of ONLY the man in image 1.
Primary request: Make HoHyeon the seventh equal friend, with a more handsome soft refined male face: warm skin, gentle symmetrical expressive brown eyes, neat natural eyebrows, a calm friendly closed-mouth smile. Youthful ADULT MAN, not a child. Preserve his recognizable identity while softening the heavy brows and facial shapes.
CRITICAL face change: COMPLETELY CLEAN SHAVEN. Absolutely NO beard, moustache, stubble, goatee, cheek whiskers, hair flecks, dark moustache area, or facial-hair shadow. His entire upper lip, cheeks, chin and jaw are smooth warm skin.
Style/medium: Match image 2's soft polished painterly 2.5D chibi game art, big expressive head with delicate face, warm soft lighting, small adult-styled body. Head including hair is about 42 percent of total full-body height.
Hair: neat natural side-part hairstyle, short at sides, soft swept locks on top. Although his natural hair is black, render ALL hair using cobalt BLUE #3154ac as the main color for a runtime recolor mask. Only hair is blue; eyebrows stay dark and natural.
Neutral costume: simple plain TEAL T-shirt #20b3ad for runtime recoloring, charcoal shorts, clean white low-top shoes. Neck visible. Arms relaxed straight down with hands well away from face, feet comfortably apart.
Composition: one front-facing full-body figure, centered, entire head and both feet visible with modest surrounding margin. No action pose.
Background: genuine transparent PNG with an actual ALPHA channel, every pixel outside the figure alpha 0. DO NOT DRAW the checkerboard from image 2 and do not draw white paper.
Remove all original accessories: NO cap or hat, NO glasses, NO backpack, NO bag, NO ball, NO handheld props, NO jewelry. No other character, labels, letters, logos, frame, floor or external shadow.
```

### theater-wardrobe 생성 프롬프트

```text
Use case: stylized-concept
Asset type: ONE modular paper-doll wardrobe atlas for a polished chibi dress-up game, 2048 by 2048 square canvas.
Layout: EXACTLY FOUR COLUMNS and FOUR ROWS, sixteen equal square cells. Cells have NO drawn borders. Each piece is centered in its own square and entirely inside that square with approximately 15 percent margin. Read the ordering strictly left to right, then top to bottom.
Style/medium: soft painterly 2.5D chibi game illustration, softly rounded forms, refined material textures, warm even lighting. Front camera with only slight elevation. All clothes have a SMALL ADULT CHIBI torso shape with short compact proportions, not tall adult proportions. Consistent perspective, centered symmetry, scale and lighting across atlas.
Clothing presentation: garments alone, shaped as if worn on an INVISIBLE BODY, not flat-lay. Hollow neckline and open sleeve ends. No human body, mannequin, hanger, head, face, neck, hair, hands, arms, legs or skin anywhere.
ROW 1 — FOUR UPPER BODY GARMENTS:
Column 1: white casual short-sleeve T-shirt.
Column 2: ochre roomy hoodie, hood resting behind collar, not raised.
Column 3: navy suit jacket over a cream shirt.
Column 4: chestnut detective trench-coat UPPER BODY ONLY, hem ending at the upper hips, with lapels and double-breasted buttons.
ROW 2 — FOUR UPPER BODY GARMENTS:
Column 1: white chef's double-breasted coat.
Column 2: pastel lavender pajama shirt.
Column 3: blue denim jacket over a white T-shirt.
Column 4: crimson knit cardigan over a white T-shirt.
All eight upper-body garments have the SAME shoulder location and their hems end at the SAME upper-hip height within their cells. Sleeves are visible, descend naturally at the sides in a relaxed pose; cuffs or sleeve holes are open with absolutely NO HANDS.
ROW 3 — FOUR LOWER BODY GARMENTS:
Column 1: charcoal straight trousers.
Column 2: indigo denim shorts.
Column 3: cream pleated skirt.
Column 4: lavender pajama trousers.
Lower garments only, waist visible, no legs, skin, shoes or feet.
ROW 4 — FOUR PAIRS OF FOOTWEAR:
Column 1: a pair of cream sneakers.
Column 2: a pair of brown ankle boots.
Column 3: a pair of red canvas trainers.
Column 4: a pair of yellow soft slippers.
Each footwear cell contains exactly ONE matching pair of shoes standing side by side facing the camera, without legs or feet.
Background: actual transparent RGBA PNG. Every pixel outside the clothing pieces must have alpha 0, including all margins and space between cells. No white canvas or checkerboard pixels.
Constraints: exactly sixteen complete clothing assets, no missing cells, no duplicate garments, materially distinct silhouettes rather than simple recolors. No labels, writing, logos, grid lines, humans, mannequins, stand, floor, room, background, or cast shadows outside the pieces.
```

### 카지노 배경과 홀덤 테이블

- `public/assets/lounge/casino-room.png`: 이미지 생성 도구로 새로 제작한 1536×1024 RGB 배경. 따뜻한 원목·녹색 벨벳·황동 조명과 빈 중앙 바닥. 인물·텍스트·로고 없음. 생성 1회, 원본 그대로 사용.
- 정확한 생성 프롬프트: [casino-room.prompt.txt](public/assets/lounge/casino-room.prompt.txt).
- 홀덤 카드 52장, 카드 뒷면, 칩, 펠트 테이블은 `app/lounge-poker-table.tsx`와 `app/lounge-casino.css`에서 직접 구현한 벡터/텍스트/CSS 그래픽입니다. 외부 카드 이미지를 복사하지 않았습니다. 딜러 아이콘은 기존 Lucide 의존성을 사용합니다.
- 게임 규칙 참고: [PokerStars Texas Hold'em](https://www.pokerstars.com/poker/games/texas-holdem/), [Poker TDA 규칙 47 — 짧은 올인과 베팅 재개](https://www.pokertda.com/view-poker-tda-rules/). 규칙 엔진과 화폐 원장은 직접 구현했습니다.

### 블랙잭 테이블

- 기존 카지노 배경, `PokerCard` 카드 컴포넌트와 Lucide 딜러 아이콘을 재사용했습니다. 새 외부 이미지나 의존성을 추가하지 않았습니다.
- `app/lounge-blackjack-table.tsx`와 `app/lounge-blackjack.css`에서 버건디 펠트, 공개 카드·합계, 여러 손, 딜러와 베팅 버튼을 구현했습니다. 이동 효과는 카드 배분 시 적용하고 동작 줄이기 설정을 따릅니다.
- 기본 규칙 참고: [Bicycle — Blackjack](https://bicyclecards.com/how-to-play/blackjack). 이 게임의 6덱/S17/스플릿 1회/보험·서렌더 제외 조건은 게임 내 안내와 README에 명시합니다. 딜러와 정산은 자체 규칙 엔진이며 외부 AI API는 호출하지 않습니다.

### theater-backstage 생성 프롬프트

```text
Use case: stylized-concept
Asset type: ONE original game backdrop, landscape 1536 by 1024 pixels, for a cozy chibi friends' rehearsal and dressing studio. This is a usable scene background, not a mockup.
Scene: a colorful small theater rehearsal studio seen straight on in an almost orthographic front view with subtle depth. A muted teal back wall with one tall arched stage opening centered on the wall. Warm honey-colored wooden stage floor spans the full width of the bottom third.
Composition: Reserve the BROAD CENTRAL 70 PERCENT OF THE IMAGE as visually calm open wall, unobstructed arch area and empty stage floor where chibi avatars and game interface can later be overlaid. Keep all furnishings at the extreme edges. No person or furniture blocks the central floor.
Leftmost edge: a tall dressing-room mirror outlined by warm amber round bulb lights, partly tucked behind rich midnight-navy and raspberry-plum velvet curtain fabric.
Rightmost edge: a small tasteful hanging clothes rack with a few colorful garments, tucked close to a raspberry-plum and midnight-navy velvet curtain at the outer frame.
Lighting/mood: warm inviting theatrical light, soft broad amber spotlight landing on the clear central floor, gentle shadows and restrained detail, no harsh glare. Beautiful velvet fabric folds on far left and right.
Style/medium: polished soft painterly 2.5D theatrical chibi game environment with rounded forms and tactile materials, charming and cozy, compatible with big-headed illustrated friend characters. Attractive harmonious muted teal, deep navy, raspberry plum and warm amber palette.
Constraints: no people, characters, faces, silhouettes of people, text, numbers, letters, signs, logos, watermarks, UI panels, buttons, screenshots, foreground furniture, clutter, or props across the central floor. Only one scene; landscape full-bleed opaque illustration.
```
## 범티콘 감정 스티커 (2026-09-17)

`public/assets/lounge/reactions/`에 웃음(laugh), 놀람(wow), 눈물(cry), 하트(love), 응원(cheer), 고민(think), 미안(sorry), 인사(hello) 8종을 추가했습니다. OpenAI 내장 imagegen으로 각 에셋을 개별 생성한 원본 1254 × 1254 RGBA PNG이며 투명 배경과 흰 스티커 테두리를 유지했습니다. 인터넷에서 가져온 캐릭터나 게임 원화는 사용하지 않았습니다.

정확한 생성 프롬프트는 `public/assets/lounge/reactions/prompts.json`에 보관합니다. 공통 디자인은 따뜻한 주황색·크림색의 작은 호랑이, 갈색 외곽선, 평면 2D 메신저 스티커, 텍스트 없이 감정과 손동작으로 표현하는 방식입니다. 원본 PNG는 그대로 보관하고, 게임은 `scripts/optimize-assets.mjs`로 만든 256×256 WebP(장당 약 20KB)를 사용합니다(2026-09-24).

로비·카지노 및 체스·고스톱·섯다·홀덤·블랙잭 화면의 **스티커** 버튼으로 전송합니다. 같은 방의 같은 공간/게임 화면에서 보낸 사람 이름과 함께 최대 3개를 표시하며, 각 반응은 6초 후 사라집니다. 1.8초 전송 간격, 표시 숨기기, 모션 줄이기 설정을 지원합니다. 유효 시간이 지난 스티커는 재접속 때 재생되지 않으며 계정 코디/지갑 기록을 변경하지 않습니다.

## 개인 방과 배치 소품 (2026-09-18)

Higgsfield의 `gpt_image_2_5`, high, 4K 설정, 3:2로 빈 방 1장과 소품 아틀라스 3장을 생성했습니다. 실제 출력은 각각 3504×2336입니다. 기존 승인된 `club-wardrobe.webp`를 스타일 참고로 제공했습니다. 생성 4회에 총 18크레딧을 사용했습니다.

`public/assets/lounge/bedroom/`에는 빈 방 배경 1장과 투명 배경 소품 28개의 WebP를 저장합니다. 가구 11종, 러그, 인형·쿠션 3종, 음악 소품 2종, 식물·책·티 세트·피규어·머리띠·카메라 7종, 벽 장식 4종입니다. 이미지를 다시 그리는 후처리 없이 아틀라스에서 각 물체를 분리하고 투명 여백을 정리하여 WebP로 변환했습니다. 서로 살짝 넘어간 셀 세 곳은 빈 공간에서 추출 경계를 조정해 이웃 소품이 섞이지 않게 했습니다.

정확한 프롬프트, 생성 작업 ID, 각 소품의 원본 추출 좌표와 크기는 [generation.json](public/assets/lounge/bedroom/generation.json)에 기록했습니다. 배경의 벽·바닥 색과 가구 위치·크기·반전은 앱에서 표시할 때 적용하며, 사용자 입력으로 외부 이미지 URL이나 HTML을 저장하지 않습니다. 캐릭터는 기존 2D 아바타를 재사용합니다.


## 2026-09 도원 산책방과 중국풍 코디

산책방의 소파와 튤립은 kArchive의 실제 GLB 두 파일을 사용합니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 모델별 원본 주소와 이용 조건은 `public/models/lounge/ATTRIBUTION.md`에 기록했습니다. 침대·책상·선반·벽·바닥·창문은 Three.js 도형으로 제작했습니다. 모델은 내장 텍스처와 함께 content hash URL로 Pages에 배포하며 방을 열 때만 다운로드합니다. 기존 2D 꾸미기 배치는 별도 보존하고 벽·바닥색은 두 보기에서 공유합니다.

`public/assets/lounge/dowon-shampoo-atlas.png`는 Higgsfield GPT Image 2.5, 2K/high로 생성한 2048×1360 그림입니다. 작업 ID: `288df657-627d-456e-b1dc-3ef19b886f06` (2026-09-19). 기존 `daowon-outfits.png`를 얼굴·그림체 참고로 사용했습니다. 2×1 셀은 기본 단발과 만두머리이며, 청록색 차이나 칼라·매듭 장식·아이보리 바지의 동일 의상입니다. 파란 머리와 마젠타 배경은 기존 런타임 염색·배경 제거 규약을 따릅니다.

새 `hairColor`/`skinColor`는 6자리 HEX 값이며 머리·피부만 Canvas에서 다시 칠합니다. 그림의 명암·선화와 의상 원색은 유지합니다. 저장 파일에는 색상값만 저장하고 픽셀 이미지나 모델을 저장하지 않습니다.

## 2026-09-23 아카츠키 코스튬

사용자가 요청한 나루토 아카츠키의 검은 망토·붉은 구름 디자인을 참고해, 기존 `club-friends-classic.webp`의 일곱 친구 그림체와 얼굴을 유지하는 새 의상을 Higgsfield GPT Image 2.5로 생성했습니다. 원화나 게임 스크린샷을 다운로드해 복사하지 않았습니다. 작업 ID는 `ecaf0007-edca-4304-821e-8505800f91dd`이며 생성 1회, high/4K/3:2 설정입니다. 생성 전 표시된 예상 비용은 4.25크레딧입니다.

원본 `akatsuki-atlas.png`는 3504×2336, 4×2 셀입니다. 첫 일곱 셀은 도원·강재·민서·승준·민재·재민·호현, 마지막 셀은 도원 만두머리입니다. 런타임 `akatsuki-atlas.webp`는 같은 해상도의 quality 95/effort 6 WebP이며 951,564바이트입니다. 원본 PNG를 보관하고 피부·머리 염색 및 마젠타 배경 제거 후 외곽을 확인했습니다. 안경·머리핀·도원의 머리띠는 기존 액세서리를 조합합니다.

정확한 생성 프롬프트, 작업·원본 주소, 셀 순서와 런타임 해시는 [akatsuki-generation.json](public/assets/lounge/akatsuki-generation.json)에 기록합니다. 새 의상에만 목과 샌들의 노출 피부 마스크를 적용해 붉은 구름·크림 테두리·검은 망토색을 유지합니다.

## 2026-09-24 햇살방의 3D 가구

기존 kArchive 소파·튤립에 [3DAssets.dev의 Bedroom and Living Room Furniture 팩](https://3dassets.dev/packs/bedroom-and-living-room-furniture)에서 고른 가구 11종을 추가했습니다. 침대, 책상, 책장, 러그, 의자, 조명, 협탁, 옷장, 커피 테이블, 커튼, 쿠션이며 원본 GLB의 합계는 658,808바이트입니다. 제공자가 명시한 이용 조건은 CC0 1.0 Universal입니다. 제공자는 AI로 제작한 지오메트리라고 공개하고 있으며, 이번 변경에서 별도의 유료 생성을 요청하지 않았습니다.

원본 파일은 `public/models/lounge/furniture/`에 보존합니다. [assets.json](public/models/lounge/furniture/assets.json)에 개별 원본 주소·페이지·파일 크기·SHA-256·애니메이션/확장 정보를, [ATTRIBUTION.md](public/models/lounge/ATTRIBUTION.md)에 출처와 라이선스를 기록했습니다. 실제 파일의 GLB 버전·길이와 외부 버퍼/이미지 참조가 없음을 검사했습니다. 침대 천의 색, 방향과 크기만 런타임에서 조정하며 모든 모델은 자체 사이트에서 콘텐츠 해시 URL로 제공합니다.

같은 조명 파일을 책상과 협탁에 재사용하므로 13개 GLB로 14개 모델 인스턴스를 표시합니다. 벽의 사진 줄과 음악 포스터는 기존 Higgsfield 2D 방 에셋을 텍스처로 재사용하고, 전구 줄·노트·컵은 간단한 Three.js 도형으로 제작했습니다. 새 의자·협탁·옷장의 충돌 영역을 이동 경로에 반영했습니다. 기존 2D 가구 저장 형식은 변경하지 않았습니다.

## 범타듀 밸리 마을 · 2026-09-24

주택 3종·과일나무·수국은 kArchive 원본 GLB를 그대로 사용합니다. 자료: kArchive / 출처: 쓰레드 dogfooter. 프로젝트 사용·수정 허용 및 출처 표기 필수, 원본 재판매 금지 조건입니다. 원본 URL·SHA256·바이트 크기는 public/models/village/assets.json, 상세 출처는 public/models/lounge/ATTRIBUTION.md에 보관합니다. 5종 합계 3,455,236바이트이며 외부 텍스처 요청 없이 자체 호스팅합니다. 회관·카지노·분장실 외관, 길·하천·다리·밭 등은 Three.js 지오메트리로 직접 구성합니다. 기존 소파·튤립·책장·의자·탁자는 야외 독서 테라스에 재사용합니다.

## 일곱 친구의 보행 모션 · 2026-09-24

Wanted 프로젝트 1641의 실제 연결 소스인 [aldegad/sprite-gen](https://github.com/aldegad/sprite-gen) v2.7.0의 추출·조립·검사 파이프라인을 적용했습니다. 원화는 기존 클래식 코디를 참고해 OpenAI 내장 이미지 생성 도구로 제작했습니다. 캐릭터마다 걷기 6장·달리기 6장, 총 84장을 7개 lossless WebP로 묶었습니다. 셀은 320×400이고 최종 시트는 각각 1920×800입니다. 런타임은 canonical manifest의 실제 사각형을 사용하며 필요한 캐릭터의 모션만 추가로 읽습니다.

머리·피부 RGB 및 기존 액세서리를 프레임별로 합성합니다. 기본 클래식/시그니처 코디는 새 모션을 사용하고 다른 코디는 기존 그림의 연속 보행 변형, original 코디는 기존 보행 프레임을 유지합니다. 별도 3D 캐릭터 모델은 만들지 않았습니다. 공통 원본 배율과 전체 프레임의 고정 표시 영역으로 자동 확대 흔들림을 줄였으며 기존 옷을 다른 옷으로 바꾸지 않습니다. 3D 장면을 불러오는 동안 현재 플레이어의 클래식/시그니처 걷기·달리기 합성 프레임 12장을 미리 준비해 첫 이동의 지연을 없앱니다. 다른 친구의 모션 시트는 그 친구가 화면에서 움직일 때 읽습니다.

원본·최종 SHA256, 생성 파일 ID, 파이프라인 버전 및 제한은 [generation.json](public/assets/lounge/motion/generation.json)과 [ATTRIBUTION.md](public/assets/lounge/motion/ATTRIBUTION.md)에 기록했습니다. 발 접촉점을 계측하지 않아 보폭은 검증하지 않았으며, 일부 유사 자세와 웅크린 자세의 크기 차이는 남아 있습니다. 실제 이동량에 따른 재생과 정지·달리기 전환은 게임 조작 레이어에서 처리합니다.

## kArchive 마을 확장·방 리디자인 소품 · 2026-09-24

[kArchive 공식 모델 목록](https://karchive.vibeline.co.kr/models)에서 육각 피크닉 테이블, ㄱ자 공원 벤치, 정원 랜턴, 오픈 책장, 화분 세 개가 놓인 스탠드, 티 트레이가 놓인 커피 테이블 등 원본 GLB 6종을 가져왔습니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 합계는 2,961,568바이트이며 개인·상업 프로젝트 사용 및 수정 가능, 출처 표기 필수, 원본 재판매 금지 조건입니다. 새 유료 생성을 사용하지 않았습니다.

야외 소품은 `public/models/village/expansion/`, 실내 소품은 `public/models/lounge/redesign/`에 저장합니다. 각 폴더의 `assets.json`에는 원본 페이지·다운로드 주소·SHA-256·파일 크기·바운딩 박스를 기록했습니다. GLB 버전·길이·내장 이미지/버퍼를 검증했고 외부 리소스 URI와 필수 확장이 없습니다. 원본 바이트는 그대로 유지하며 장면에서 크기·위치·방향만 조정합니다. 모든 GLB는 기존과 같이 콘텐츠 해시 URL로 자체 호스팅합니다.

## 테이블 진행자 루미·매화 스프라이트 · 2026-09-25

회관·카지노의 진행자를 도형 인형에서 2D 일러스트 빌보드로 바꿨습니다. Higgsfield GPT Image 2.5(2K, high, 3:2, 장당 2.75 크레딧)로 각 1회 생성했습니다. 작업 ID: 루미 `62ec4358-a541-43fb-aff3-20dd180cf8a4`, 매화 `36ba6703-8991-420b-9e15-450fbfe22985`. 참고 이미지는 [daowon-outfits.png](public/assets/lounge/daowon-outfits.png)의 오른쪽 위 칸(그림체·비율 참고용)입니다.

- [host-lumi.png](public/assets/lounge/host-lumi.png): 카지노 딜러 루미. 청록 트윈테일과 회색·청록 배색에서 가상 가수풍 분위기를 따온 오리지널 캐릭터이며 조끼·나비넥타이·암밴드 차림입니다. 로고·숫자·상표는 넣지 않았습니다.
- [host-maehwa.png](public/assets/lounge/host-maehwa.png): 화투방 진행자 매화. 분홍 저고리·자주 치마·매화 비녀 차림입니다.

두 시트 모두 1320×1320 RGBA, 3×2 칸(440×660)입니다. 칸 순서는 차분·미소·패 돌리기 / 집중·놀람·미안함이고, 모든 칸의 발끝은 648px 선에 맞췄습니다. 마젠타 배경은 색차 키로 알파를 구하고 가장자리 색을 역산해 스필을 제거했습니다. 머리카락 사이의 좁은 마젠타 틈은 주변 색으로 채운 뒤 투명 배경으로 다시 저장했습니다. 웹용 WebP(q90, 알파 100)는 `scripts/optimize-assets.mjs`가 PNG에서 만듭니다. 테이블 위 대사 초상화도 같은 시트에서 잘라 씁니다(`app/lounge-host-sprites.ts`).

## kArchive 공공시설 세트 · 2026-09-25

조사 보고서의 추천 15종을 [kArchive](https://karchive.vibeline.co.kr/models) 상세 페이지 주소 그대로 받았습니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 받은 날 상세 페이지와 다운로드 동의 창의 문구(개인·상업 프로젝트 사용 및 수정 가능, AI 학습 가능, 원본 재판매 금지, 라이선스 화면·크레딧·설명란에 출처 표기 필수, 별도 약관 페이지 없음, CC 아님)를 `public/models/village/civic/assets.json`, `public/models/lounge/club/assets.json`, `public/models/lounge/redesign/assets.json`의 `terms`에 그대로 적었습니다. 각 항목에 원본 주소·SHA-256·바이트·삼각형 수·원본 바운딩 박스·웹 사본 크기가 있습니다. 새 유료 생성은 없습니다.

| 모델(파일) | 원본 → 웹 사본(바이트) | 텍스처 | 쓰는 곳 |
|---|---|---|---|
| 온실 `village/civic/greenhouse.glb` | 922,920 → 604,508 | 1024² | 강 북쪽 둑(-10, 12.6). 공사 'greenhouse' 전에는 공사장, 'greenhouse2'(온실 2동) 완공 시 0.8배 사본을 옆에(경제 패스의 도형 2동을 대체) |
| 게시판 `noticeBoard.glb` | 432,848 → 213,876 | 512² | 광장 게시판. 꾸러미 종이 8장은 코드로 판에 붙임 |
| 박물관(공공도서관) `museumLibrary.glb` | 708,924 → 468,512 | 1024² | 마을 박물관. 'museum' 완공 시 입구 깃발 |
| 회관 한옥 `hanokHall.glb` (dongji-12) | 714,724 → 463,540 | 1024² | 범마을 회관 외관(폭 7.9). 겨울판이라 겨울이 아닐 때는 셰이더가 흰 눈 텍셀만 기와(위)·돌(아래) 색으로 바꿈 |
| 축제 무대 `festivalStage.glb` (newyear-11) | 449,036 → 286,456 | 1024² | 강변 캠프(12, 21.3), 1.75배. 'stage' 전에는 공사장, 'festival'이면 전구 줄 |
| 등나무 쉼터 `wisteriaPergola.glb` | 883,184 → 610,496 | 1024² | 동쪽 정원(34.8, 1.4). 기둥 4개만 충돌, 아래로 지나갈 수 있음 |
| 텃밭 틀 `vegetableBed.glb` | 470,748 → 219,836 | 512² | 친구 7명의 밭 틀. 흙 칸·작물은 기존 코드 |
| 데크 타일 `timberDeck.glb` | 397,792 → 195,676 | 512² | 바다 낚시 데크('bridge' 완공 후) 1.5 m 타일 4장 |
| 계류주 난간 `harborFence.glb` | 296,368 → 126,736 | 512² | 데크 양옆과 끝(바다 위에만) |
| 나무 울타리 `picketFence.glb` | 262,044 → 107,896 | 512² | 주민 집 양옆 울타리(인스턴싱 56개) |
| 카드 테이블 `lounge/club/cardTable.glb` | 514,968 → 331,908 | 1024² | 회관 섯다·고스톱 테이블 몸체. 천·패는 코드 |
| 연회 의자 `banquetChair.glb` | 397,588 → 194,080 | 512² | 회관·카지노 모든 테이블 의자. 방석 높이 = `SEAT_HEIGHT`(0.36) |
| 바 의자 `barStool.glb` | 487,112 → 207,932 | 512² | 카지노 바 앞 4개 |
| 차단봉 `queueRope.glb` | 460,672 → 218,776 | 512² | 카지노 입구, VIP 구역('vip' 완공 후, 기둥 사이 벨벳 줄은 코드. 전에는 공사장) |
| 흔들의자 `lounge/redesign/rockingChair.glb` | 481,632 → 306,448 | 1024² | 2026-10-02까지 가구 상점 품목 `furn-rocking-chair`의 방 모델. 지금 방과 상점은 가구 그림(`lounge/furniture/rocking-chair.webp`)을 쓰고, 이 GLB는 기록·재사용용으로 남겨 둡니다(방에서 받지 않음). 예전 렌더 썸네일은 지웠습니다 |

- 원본 합계 7,880,560바이트 → 배포 사본 4,556,676바이트(+ 썸네일 14,834). 원본은 `public/models/_originals/` 같은 경로에 보관하고 `npm run optimize:assets`로 다시 만듭니다. 작게 보이는 반복 소품 8종은 `scripts/optimize-assets.mjs`의 `MODEL_TEXTURE_SIZE`로 512²까지 줄였습니다(기본 1024²).
- GPU 텍스처 메모리(RGBA8, 밉맵 포함): 1024² 7장 × 5.3MB + 512² 8장 × 1.3MB ≈ 48MB. 장면별로는 마을 ≈ 33MB, 회관 ≈ 6.7MB, 카지노 ≈ 4MB, 방은 흔들의자를 놓을 때 5.3MB입니다. 모든 모델은 그 장면을 열 때만 받고(회관·카지노 가구는 실내 화면 청크에서), 모델이 도착하기 전에는 기존 도형이 대신 보입니다.
- 배치·충돌: `app/lounge-village-karchive-layout.ts`(위치·측정 크기·둥근 충돌 영역), `app/lounge-village-karchive.ts`(three.js 레이어), `app/lounge-karchive-club.ts`(실내 측정값·VIP 구역). 온실·박물관의 충돌 상자는 모델 크기에 맞췄고, 무대는 원형, 쉼터는 기둥 4개만 막습니다. `tests/lounge-karchive-civic.test.mjs`가 GLB 원본에서 크기·방석 높이·흙 높이를 다시 재고, 모든 입구·지구·새 시설까지 실제 걷기 속도로 걸어 멈춤(끼임)이 없는지 확인합니다.
- 화면 크레딧: 마을 하단 크레딧, 설정의 '함께 만든 범타듀 밸리', 배포 HTML의 `#third-party-licenses`(ATTRIBUTION.md 전문)에 표기합니다.

## 장소 배경음 · 별빛 카지노·범마을 회관 (2026-09-26)

카지노와 회관은 들어가면(그 방의 테이블에 앉아 있을 때 포함) 자기 음악을 틉니다. 우선순위는 **① 넣어 둔 음악 파일 → ② 코드로 합성한 방 음악**이고, 마을·개인 방은 기존 오르골 그대로입니다. 장소가 바뀌면(아이리스 전환) 약 1초에 걸쳐 교차 페이드되고, 음악 켜기/끄기·음악 볼륨·Esc 메뉴 감쇠(0.35배)를 모두 따릅니다. 설정 → 소리의 **게임 중 배경음**(기본 켜짐)이 켜져 있으면 테이블에서도 음악이 0.4배로 작게 이어지고, 끄면 예전처럼 테이블에서 음악이 빠집니다.

### Suno 등으로 만든 곡 넣기

| 장소 | 파일 (둘 다 있으면 브라우저가 재생할 수 있는 첫 파일) |
| --- | --- |
| 별빛 카지노 | `public/assets/lounge/music/casino.ogg`, `casino.mp3` |
| 범마을 회관 | `public/assets/lounge/music/hall.ogg`, `hall.mp3` |

- 파일만 넣으면 됩니다. 매니페스트는 `app/lounge-music-tracks.ts`이고, `npm run build:pages`(데스크톱 빌드 포함)가 있는 파일만 내용 해시 이름으로 복사하며 없는 파일은 빈 경로로 바꿉니다. 게임은 그 장소에 처음 들어갈 때 파일을 받아(지연 로딩) 디코딩하고, 받는 동안과 파일이 없을 때는 합성 음악이 대신 나옵니다. 90초 넘게 안 들은 곡은 메모리에서 내립니다.
- 형식: **OGG Vorbis 권장**(끝과 처음이 샘플 단위로 붙어 루프 이음매가 없음) + Safari용 **MP3** 한 벌. 48kHz(또는 44.1kHz) 스테레오, OGG q5·MP3 192kbps 정도. 파일당 12MB를 넘으면 빌드가 멈춥니다.
- 길이: 1분 30초~3분. 재생은 디코딩한 버퍼를 `AudioBufferSourceNode`로 반복하므로 1분에 약 23MB(48kHz 스테레오)의 메모리를 씁니다.
- 음량: **통합 -16 LUFS, 트루 피크 -1.5 dBTP 이하**로 맞춰 주세요. 게임이 `TRACK_LEVEL`(0.08, 약 -22dB)을 곱해 오르골(약 -39 LUFS)과 비슷한 크기로 들리게 합니다.
  `ffmpeg -i in.wav -af loudnorm=I=-16:TP=-1.5:LRA=11 -ar 48000 -c:a libvorbis -q:a 5 casino.ogg` (MP3는 `-c:a libmp3lame -b:a 192k`)
- 루프 지점: 기본은 파일 전체를 반복합니다. 곡이 끝에서 처음으로 자연스럽게 이어지도록 잘라 두는 것이 가장 좋고, 인트로·아웃트로를 빼고 싶으면 `app/lounge-music-tracks.ts`의 그 장소에 `loopStart`/`loopEnd`(초)를 적습니다(처음 한 번은 0초부터 재생, 이후 그 구간 반복). MP3는 인코더가 앞뒤에 짧은 무음을 붙이므로 이음매가 들리면 OGG를 쓰거나 `loopEnd`를 조금 앞당기세요.
- 곡을 넣으면 생성 기록(서비스, 날짜, 프롬프트, 이용 약관상 권리)을 같은 폴더의 `casino.prompt.txt`처럼 남기고, 기존 영화 음악의 멜로디를 따라 하거나 제목·아티스트 이름을 프롬프트에 쓰지 않습니다(분위기만: 느와르 탱고, 반도네온, 하바네라 리듬 등).

### 합성 방 음악 (파일이 없을 때)

오디오 파일 없이 WebAudio로 만드는 원곡입니다. 영화 '타짜'풍의 긴장감 있는 한국 느와르 도박 분위기만 참고했고, 실제 영화 음악의 선율·주제는 쓰지 않았습니다(선율은 코드 톤 위의 시드 기반 무작위 진행). 악보는 `app/lounge-music-score.ts`(순수 데이터, `tests/lounge-music-score.test.mjs`), 악기와 스케줄러는 `app/lounge-music-synth.ts`입니다.

- **별빛 카지노** — D 단조 느와르 탱고, 104 bpm 4/4. A(8마디, D–C♯–C–B로 내려가는 베이스 라인 클리셰) · B(8, B♭maj7–Gm7–Em7♭5–A7♭9…E♭maj7 나폴리 색) · A′(8, A 선율 6마디를 되받고 새 종지) · C(8, A 페달 위 B♭/A 반음 긴장) · 턴어라운드(4) = 36마디, 두 번째 바퀴부터 A-B-C-A′-T / A-A′-B-C-T 중 무작위. 피치카토 업라이트 베이스가 A에서 하바네라(점8분·16분·8분), B에서 워킹, C·T에서 3-3-2 마르카토. 반도네온(디튠 톱니파 2개 → 밴드패스 → 공유 벨로즈 트레몰로)이 코드를, 같은 음색의 리드가 선율을 맡고, 딸림화음 마디에서는 화성단음계 증2도(B♭–C♯) 음형이 나옵니다. B에는 바이올린 긴 음·16분 현 오스티나토·약음 금관 스탭, C에는 A–B♭ 스피카토 오스티나토와 낮은 피아노 클러스터, 턴어라운드에는 반음씩 내려오는 피아노 16분 음형. 브러시 스윕·브러시 스네어(2·4박)·림샷·부드러운 킥, 악절 끝 무작위 필인과 폼 머리 앞 스웰.
- **범마을 회관** — 같은 영화의 국악 변주, 12/8 굿거리(점4분 66). 장구 덩·기덕·쿵·더러러(궁편 = 사인 피치 하강 + 타격, 채편 = 대나무 같은 밴드패스 잡음), 가야금풍 뜯는 소리(밝은 톱니파 어택이 빨리 사라지는 사인)로 D 계면조(D F G A C) 선율과 농현(떠는 소리 = 비브라토 곡선, 추성 = 아래서 밀어 올림, 퇴성 = 끝에서 온음 꺾기), B 절의 대금풍 긴 음(숨소리 잡음 + 느린 비브라토), C 절의 산조풍 여백, 턴어라운드의 5음 하행 런과 휘모리 필. 밑에는 카지노와 같은 피치카토 베이스·반도네온·브러시가 깔려 두 방이 한 영화처럼 들립니다.
- **테이블 연출**(홀덤·블랙잭, `useTableSounds`): 판이 진행되는 동안 긴장 레이어(심장 박동 lub-dub + 딸림음 A 펄스, 마디마다 필터가 열리며 커지고 높아지면 박동이 두 배)가 합성 음악에 더해지고, 올인·블랙잭·큰 판(빅 블라인드 20배 이상)에서는 1~2초짜리 D조 스팅이 효과음 채널로 한 번 울립니다(카드·칩 소리 크기 수준).
- 성능: 악기 버스·필터·잔향(1.6초 합성 임펄스)·LFO는 한 번 만들어 재사용하고, 음표마다 오실레이터와 엔벨로프 게인만 만듭니다. 기존 오르골과 같은 150ms 타이머·0.6초 선행 스케줄러를 쓰고, 탭이 숨겨지면 컨텍스트를 멈추며 돌아오면 밀린 음을 몰아 치지 않고 지금부터 이어갑니다. 모든 음은 어택·릴리스 엔벨로프로 시작·끝나고(클릭 없음), 출력 앞에 리미터(-8dB, 12:1)가 있습니다. 합성 음악의 레벨 1 출력이 약 -23 LUFS라 `PIECE_LEVEL` 0.2로 약 -37 LUFS(오르골보다 살짝 큼)에 둡니다.

## kArchive 마을 확장(밸리) 세트 · 2026-09-26

`scratchpad/karchive-village-expansion.md` 추천 22종을 상세 페이지 주소 그대로 받았습니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 받은 날 상세 페이지 문구가 09-25와 같음을 확인해 `public/models/village/valley/assets.json`의 `terms`에 적었고, 항목마다 원본 주소·SHA-256·바이트·삼각형 수·바운딩 박스·웹 사본 크기가 있습니다. 원본 17,367,012바이트 → 웹 사본 5,606,592바이트(`node scripts/optimize-assets.mjs models village/valley`). 한 변 1 m 이하 소품 14종은 512², 나머지 8종은 1024²(2048² 원본 허수아비 lp-au-04·계곡 바위 lp-su-10·팔각정 kc-23 포함)입니다. GPU 텍스처(RGBA+밉맵)는 22종 모두 로드 시 약 61 MB이고, 낚시터 소품(폭포 계곡 바위·갯바위 현무암·캠핑 의자·한지 등·밧줄 난간·부들)은 그 낚시터 근처에 처음 갔을 때만 로드합니다. 반복 소품은 종류마다 InstancedMesh 하나(드로콜 1개)로 그립니다. 배치는 `app/lounge-village-layout.ts`의 `VILLAGE_VALLEY_PROPS`, 그리기는 `app/lounge-village-valley.ts`입니다. 잎 없는 활엽수(`-leafless`)는 두께 0.2의 판 모양이라 넣지 않았습니다. 새 유료 생성은 없습니다(Higgsfield 미사용).


## 미쿠 테마 콘서트 포스터 · 2026-09-26

방 벽 장식 `miku-poster`('미쿠 테마 콘서트 포스터', 1.14×1.52 m)의 그림을 절차 SVG에서 Higgsfield 생성 그림으로 바꿨습니다. Higgsfield `gpt_image_2_5`, high, 2K, 3:4(출력 1744×2336), 생성 1회, 2.75크레딧(유료 크레딧, 29.75 → 27.00). 작업 ID: `43517d92-1d98-4082-ad12-9f79d203c749`. 제목·날짜 글자가 한 번에 바르게 나와 재생성·글자 덧씌우기는 하지 않았습니다.

생성 그림의 좌우를 조금 잘라 크림색 종이 여백과 원목 액자(`music-poster`와 같은 색·베벨), 옅은 유리 반사, 그림자를 붙여 768×1024(벽 판 1.14:1.52와 같은 비율)로 합성했습니다. 원본 합성 PNG는 `public/assets/lounge/bedroom/miku-poster.png`, 웹 사본은 `miku-poster.webp`(약 161KB)이고 `node scripts/optimize-assets.mjs images`의 `WALL_PRINTS`로 다시 만들 수 있습니다. 앱에서는 `LOUNGE_ASSETS.bedroom_miku_poster` → `MIKU_ROOM_ART['miku-poster']`로 방 벽과 꾸미기 카탈로그 썸네일에 함께 쓰입니다.

하츠네 미쿠 팬 아트입니다. 일곱 친구의 비공개·비상업 게임에서만 쓰며, 피아프로 캐릭터 라이선스(PCL)식 가이드라인의 비상업 팬 창작 범위를 따릅니다. 공식 일러스트를 복사하지 않았고, 크립톤·"MIKU EXPO"·매지컬 미라이 로고나 실제 후원사 표시는 넣지 않도록 지시했습니다. 행사명 "MIKU LIVE · 범타듀 밸리 콘서트"와 날짜는 게임 속 가상의 공연입니다.

프롬프트:

> Full-bleed portrait concert poster, polished official anime key-visual style, crisp clean line art and cel shading with glowing highlights. Subject: Hatsune Miku, the virtual singer — very long teal twin-tails tied with black-and-pink hair ties, teal eyes, grey sleeveless collared top with a teal necktie, black detached sleeves with teal trim, black skirt, singing joyfully into a handheld microphone, one arm raised, hair flowing dynamically. She stands center-stage on a glossy stage with teal and pink spotlight beams, lens flares, floating sparkles, stars and music notes; in the lower foreground a dark silhouette crowd waving teal and pink glow sticks. Deep navy night background with teal/pink gradient light. Typographic layout like a real event poster: at the top a large bold stylized title "MIKU LIVE" in white with teal glow, directly beneath it in clean Korean sans-serif "범타듀 밸리 콘서트"; at the bottom a thin clean info band with the line "2026.10.31 SAT · 범타듀 밸리 라운지 스테이지" and a small line "OPEN 18:00 / START 19:00". All lettering sharp, correctly spelled, legible. No other text, no logos, no sponsor marks, no watermark, no border or frame — art fills the whole canvas.

## 금빛 브레이드 · 케이프 코트 · 메이드 (2026-09-26)

소유자가 올린 세 장의 옷 사진(금빛 프로그 브레이드 검정 폴로, 케이프 달린 더블 피코트와 티어드 미니스커트, 빅토리안 롱 메이드 드레스)을 **생성 참고로만** Higgsfield에 올려 GPT Image 2.5(high, 4K, 3:2, opaque)로 두 장을 생성했습니다. 사진 원본은 저장소에 넣지 않았습니다. 얼굴·비율·그림체 참고는 기존 `akatsuki-atlas.png`입니다(메이드는 시트 전체, 두 여성 의상은 셀 0·2·7을 3×2로 배치한 합성본). 생성 2회, 장당 4.25크레딧, 합계 **8.5크레딧**(생성 전 잔액 38.25). 모자는 그리지 않았습니다.

| 파일 | 크기 · 칸 | 내용 | 작업 ID |
| --- | --- | --- | --- |
| `lounge/ladies-outfits-atlas.png` / `.webp` | 2100×1400, 3×2 | 윗줄 금빛 브레이드(검정 폴로·금빛 장식 끈·검정 플리츠 스커트), 아랫줄 케이프 코트(더블 피코트·케이프·회색 티어드 스커트·무늬 타이츠·회색 술 목도리). 칸 순서 도원 · 민서 · 도원 만두머리 | `34917de1-3d3a-4042-8845-18722e6fd06c` |
| `lounge/maid-atlas.png` / `.webp` | 2100×1400, 4×2 | 메이드: 여자는 발목 길이 검정 드레스, 남자는 무릎 길이 검정 튜닉 코트와 바지, 모두 흰 러플 앞치마·둥근 흰 칼라·갈색 가죽 장갑·레이스업 부츠. 칸 순서 도원·강재·민서·승준·민재·재민·호현·도원 만두머리 | `218b93a0-cab0-4c6b-b621-b3a846bfc38b` |

생성본(3504×2336)은 오프라인에서 배경을 뺐습니다. 가장자리 픽셀은 마젠타 비율만큼 색을 역산(스필 제거)하고 알파를 이진화했으며, 400px 미만의 떨어진 조각은 지웠습니다. 2100×1400으로 lanczos3 축소 후 배경은 투명(RGB는 #ff00ff 유지)으로 저장하고, 런타임은 **무손실 WebP**(`scripts/optimize-assets.mjs`의 목록에 추가, 각 약 1.0 MB·1.3 MB)입니다. 정확한 프롬프트·원본 주소·해시는 [outfits3-generation.json](public/assets/lounge/outfits3-generation.json)에 기록했습니다.

걷기·달리기는 컷아웃 리그입니다(`node --experimental-strip-types scripts/build-lounge-rig.mjs`; 기존 칸의 리그 값은 그대로). 세 의상 모두 치마·코트·앞치마가 몸통에 붙어 있는 hem 모드이고, 메이드와 케이프 코트는 팔을 흔들지 않습니다(앞치마 옆 검정 코트 자락이 팔로 잘못 잘리던 문제). 금빛 브레이드는 양팔이 모두 잡힐 때만 팔을 흔듭니다. 머리 염색은 파란 머리 규약을 따르며, 팔에 가려 끊긴 민서의 긴 머리도 염색되도록 이 아틀라스들만 `looseBlueHair`를 씁니다(옷에 파란색이 없음). 피부 염색은 얼굴·목·맨팔·맨다리만 칠하고 장갑·타이츠·금빛 장식·앞치마는 칠하지 않습니다. 이 얼굴들은 눈가에 옅은 크림색 하이라이트가 있어 `paleFaceHighlights`로 눈 제외 조건을 좁혔습니다. 눈높이(안경 위치)는 `LADIES_EYES`/`MAID_EYES`에 쟀습니다.

## 야추·라이어 게임 에셋 · 2026-09-26

`scratchpad/yacht-liar-assets.md` 조사의 1–2순위를 적용했습니다.

- **3D 회관**: 야추 테이블은 이미 배포 중인 kArchive 카드 테이블(`club/cardTable.glb`)을 다시 쓰고, 그 위의 나무 트레이·주사위 5개(three.js `RoundedBoxGeometry`, 눈은 캔버스 텍스처, 1·4는 빨강)·가죽 컵(`LatheGeometry`)은 코드로 그립니다(추가 0 KB). 라이어 테이블은 kArchive 각진 타원 회의 테이블 + 기존 연회 의자, 가운데 알림종(앉으면 눌린 모양), 앞쪽 발언대와 투표함(표 넣는 받침대), 야추 테이블 위 탁상 달력 점수표와 연필입니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 7종 원본 2,756,920바이트 → 웹 사본 1,337,824바이트(`node scripts/optimize-assets.mjs models lounge/friends`, 타원 테이블 1024², 나머지 512²). 원본 주소·SHA-256·바운딩 박스·약관 문구는 `public/models/lounge/friends/assets.json`, 영문 출처는 `public/models/lounge/ATTRIBUTION.md`. 기념일 세트(달력 `newyear-09`, 연필 `exam-06`)는 가장 긴 변이 2 m로 정규화되어 있어 런타임에 0.2 m로 줄입니다(`app/lounge-friend-props.ts`). 회관에 들어갈 때만 받습니다.
- **효과음**: Kenney Casino Audio 1.1과 Interface Sounds 1.0(둘 다 CC0) 13종을 원본 OGG 그대로 두고, Safari용 AAC(m4a, 64 kbit/s, ffmpeg 7.0.2) 사본을 만들었습니다(합계 약 230 KB). 목록과 음량은 `app/lounge-sfx-files.ts`, 재생은 `loungeAudio.sample()`(효과음 채널, 소리 설정을 그대로 따름)입니다. 파일을 아직 받는 중이거나 두 형식 모두 디코딩하지 못하면 기존 합성음으로 대신합니다. `scripts/build-standalone.mjs`가 음악 파일처럼 내용 해시 이름으로 복사하고, 없는 파일은 빈 경로로 바꿉니다. 받은 곳(원본 라이선스 파일이 든 미러)은 `public/assets/lounge/sfx/LICENSE-KENNEY.txt`에 적었습니다.
- **UI 아이콘**: 두 게임 화면은 이모지 없이 lucide-react(ISC, 이미 의존성) 아이콘(`Dices`, `VenetianMask`, `Vote`, `Crown`, `Lock`, `Eye`)과 기존 작물 그림(`ItemIcon`)을 씁니다. 게임 화면의 주사위는 CSS 3D 정육면체(둥근 면·눈은 코드)로 그려 3D 회관과 따로 WebGL 컨텍스트를 만들지 않습니다.

## kArchive 대장간 (성장 P1) · 2026-09-26

마을 개척 “대장간 재건”을 위해 [kArchive 공식 모델 목록](https://karchive.vibeline.co.kr/models)에서 공방 건물 일반형(`common-buildings-community-workshop-compact-normal`)과 파괴형(`-destroyed`) 원본 GLB 2종을 받았습니다. 자료: kArchive · 출처: 쓰레드 dogfooter. 원본 1,817,216바이트(`public/models/_originals/village/forge/`), 웹 사본 1,219,536바이트(`public/models/village/forge/`). 개인·상업 프로젝트 사용 및 수정 가능, 출처 표기 필수, 원본 재판매 금지 조건(2026-09-25과 같은 문구, `assets.json`에 원문 기록)입니다. 완공 전에는 파괴형, 완공 뒤에는 일반형을 같은 자리에 둡니다. 마을 가장자리 재료(잡목·통나무 더미·바위)는 기존 계곡 세트의 관목·장작더미·화강암 바위를 다시 씁니다. GitHub CC0 에셋과 Higgsfield 유료 생성은 이번에 쓰지 않았습니다.

## 허풍 주점 · 범마을 부동산 · 나무결 가구점 · 2026-09-26

- **kArchive GLB 42개**(자료: kArchive · 출처: 쓰레드 dogfooter): 주점 실내 34개(`public/models/lounge/tavern/`, 기본 7 + 업그레이드 6분류 18단계), 주점 외관 5개(`village/tavern/`: 라멘 포장마차 기본, 칠판, 만두 가게·홍등 포장마차·생선구이 오두막 업그레이드), 가게 건물 4개(`village/shops/`: 부동산 사무소·2층 사무소, 가구점·쇼윈도 가구점). 약관 원문·URL·SHA-256·바이트·삼각형·바운드는 각 폴더 `assets.json`, 원본은 `_originals/`. 작은 소품은 512² WebP, 건물과 메인 테이블은 1024². 책장·옹기·한지 등·장작·알림종은 이미 받은 모델을 다시 씀(추가 0 KB). 주점 실내는 들어갈 때만 불러옵니다.
- **Higgsfield GPT Image 2.5 2회(각 0.25 크레딧)**: 허 선장 6포즈 시트(`lounge/host-captain.*`, 프롬프트 `host-captain.prompt.txt`), 문 사장·결 목수 3포즈씩 한 장(`lounge/host-realtor.*`, `host-carpenter.*`, 프롬프트 `host-shopkeepers.prompt.txt`; 결 목수 시트는 2026-10-01 발키리 시트로 바뀜, C7). 참조는 `host-maehwa.png`(스타일만). 마젠타 키잉 뒤 호스트 시트 규격(3×2, 440×660 셀, 발바닥 648 px)으로 다시 배치.
- **코드로 그린 것**: 뻥총(장난감 코르크 리볼버, 약 400삼각형 + 인라인 SVG), 다트판, 축음기, 현상수배 포스터, 타원 러그, 주기(酒) 깃발, 간판, 카드 문양(범 왕관·학·보름달·도깨비 방망이), 주점 배경음(`lounge-music-score.ts` TAVERN: D 도리안 셔플 88 bpm)과 뻥총·벨·심장 박동 합성음. `tavern` 음악 슬롯에 파일을 넣으면 그 파일이 우선합니다(`/assets/lounge/music/tavern.ogg|mp3`).

## kArchive 미용실·은행·낚시 모델 — 2026-09-28

자료: **kArchive** · 출처: **쓰레드 dogfooter**. [공식 모델 카탈로그](https://karchive.vibeline.co.kr/models)의 공개 GLB 5개를 사용했습니다. 원본과 웹용 사본의 URL·SHA-256·바운드·용도는 [모델 기록](public/models/village/life-services/assets.json)에 있습니다.

- 보송 미용실: 캠핑장 접수동에 미용실 간판을 부착했습니다. 기존 코디·머리·피부색 편집 화면으로 연결됩니다.
- 범마을 은행: 코너형 오피스 접수동을 금융 창구 건물로 사용했습니다.
- 낚시 결과: 메기(fish-catfish), 잉어(fish-f226), 고등어(fish-mackerel) 3종을 사용했습니다.
- 상세 페이지 약관(2026-09-28 확인): 개인·상업 프로젝트 사용 및 수정 가능, 출처 표기 필수, 원본 자료 재판매 금지. Creative Commons 자료로 표기하지 않습니다.
- 웹용 5개 합계 2,242,228바이트. dedup/weld/prune, 양자화, 텍스처 최대 1024px WebP(q88) 최적화. 공개 배포에서는 원본 폴더를 제외하고 웹용 사본만 사용합니다.
- 원본 보관: `public/models/_originals/village/life-services/`.
- 2026-09-30 낚시 업그레이드: 붕어(fish-f227)·쏘가리(fish-f233)·갈치(fish-f126, 달빛 갈치에도 사용)·대구(fish-f090, 전설 "겨울 왕대구")를 같은 약관으로 추가했습니다. 결과 카드에서 132px로만 보여 텍스처를 512px로 줄였습니다(`scripts/optimize-assets.mjs`의 `MODEL_TEXTURE_SIZE`). 웹 사본 약 1.1MB, 원본 약 16MB. 기록은 같은 `assets.json`.

## 낚시 아이콘 아틀라스 — 2026-09-30

Higgsfield GPT Image 2.5(high, 2K, 1:1, `use_unlim: false`)로 6×6 아틀라스 1장을 생성했습니다(2.75 크레딧, 73.5 → 70.75). 작업 ID `3a70b9ba-d4d2-46e3-aa5c-acb3f6983bae`, 원본 SHA-256 `2e25c705a913c02124c1d3c73c62283a5fd4303e8de4cd71167fc0a154c71157`. 참고 이미지는 넣지 않았고, 기존 아이템 그림처럼 갈색 잉크 외곽선·흙빛 색을 프롬프트로 지정했습니다. 마젠타 배경을 알파로 바꾸고 칸마다 잘라 128px WebP 36장을 만듭니다(`node scripts/slice-fish-atlas.mjs`). 등록은 `app/lounge-assets.ts`의 `FISH_PAINTED`, 그리는 곳은 `app/lounge/FishArt.tsx`(없는 어종은 기존 벡터 아이콘). 못 본 물고기의 그림자는 필터가 아니라 마스크로 그립니다. 프롬프트 전문은 `public/assets/lounge/fishing/generation.json`.

## 로제·냐모·그웬과 허풍 카드 · 2026-09-28

Higgsfield GPT Image 2.5(high, 2K)로 NPC 3장과 카드 아틀라스 1장을 생성했습니다. 사용자가 제공한 미스 포츈·냐모·그웬 이미지는 외형 참고로만 사용하고, 기존 루미 그림을 그림체 참고로 넣었습니다. 사용자 참고 원본은 공개 저장소에 넣지 않습니다. NPC는 2:3 투명 전신으로 생성하고 660×990 WebP로, 카드 시트는 3열×2행 중 왕·여왕·에이스·조커·뒷면 5칸을 512×768 WebP로 만들었습니다. 카드 등급·이름은 실제 텍스트로 표시합니다.

- 원본·정확한 프롬프트: `public/assets/lounge/_originals/`의 같은 이름 PNG 및 `.prompt.txt`.
- 생성 작업 ID·SHA-256·참고 범위: [services-generation.json](public/assets/lounge/services-generation.json).
- 재현: `node scripts/optimize-assets.mjs services`, `node scripts/optimize-assets.mjs cards`. 원본은 배포 매니페스트에 넣지 않습니다.
- 런타임: `casino-lender-rose.webp`, `bank-clerk-nyamo.webp`, `salon-stylist-gwen.webp`, `cards/tavern-*.webp`. 미스 포츈·그웬은 Riot Games 캐릭터를 참고한 팬 창작이며 별도 권리 허락을 받은 에셋으로 표기하지 않습니다. 냐모 역시 사용자 참고 캐릭터 기반 팬 창작입니다. 카드 동물·민화 문양은 새로 생성한 그림입니다.
- 은행·미용실 실내는 이미 약관·해시가 기록된 kArchive 접수대·연회 의자·서가·소파·화분대·찻상·종·달력·찬장·모서리 수납장을 재배치합니다. 후속 실내 보강으로 은행 13종, 미용실 14종을 사용합니다. 상담 책상·의자·조명·옷걸이·튤립·선반·연필·차례표 걸이를 기존 `lounge/friends`, `lounge/redesign`, `lounge/tavern`에서 재사용하며 자료: kArchive / 출처: 쓰레드 dogfooter 표기를 유지합니다. 금고·번호표 받침·서류·샴푸 세면볼·수전·제품병·수건·러그·벽그림은 자체 Three.js 도형과 캔버스입니다. 반복 모델은 종류별 한 번만 받고, 작은 반복 소품은 인스턴싱/공유 재질을 사용합니다. 새 kArchive 원본 다운로드는 없습니다.

## 냐모 은행 대화 초상 · 2026-09-28

사용자의 새 참고 그림을 바탕으로 성인 냐모의 실사풍 초상을 OpenAI 내장 `image_gen`으로 생성했습니다. 남청색 머리·고양이 귀·금빛 눈·흰 셔츠와 은행 책상 배경을 사용하며 은행 대화창의 전환 버튼으로만 표시합니다. 대화 기본 그림과 실내 2D 전신 스프라이트는 유지합니다. 사용자 참고 원본은 저장소에 포함하지 않았습니다. 참고 캐릭터 기반 팬 창작이며 원저작물의 권리 허락을 별도로 받은 것으로 표기하지 않습니다.

- 최적화 사본: `public/assets/lounge/bank-clerk-nyamo-portrait.webp`(768px, 89,842바이트).
- 생성 원본·정확한 프롬프트·SHA-256: [nyamo-portrait-generation.json](public/assets/lounge/nyamo-portrait-generation.json).
- 재현: `node scripts/optimize-assets.mjs services`. 생성 원본은 공개 빌드에서 제외됩니다.

## 마을 NPC 1단계 6명 · 2026-09-30

Higgsfield GPT Image 2.5(high, 2K, 2:3)로 시장 거리 NPC 6명(나세라·프리렌·쓰레쉬·신짜장·볼리바스·잔나)의 전신을 생성했습니다. 사용자 레퍼런스는 생성 입력으로만 쓰고 저장소에 넣지 않았으며, 로제·그웬 그림을 그림체 참조로 넣었습니다. 배경은 단색 마젠타(#FF00FF)입니다.

- 원본(1360×2048)과 작업 ID·SHA-256: `public/assets/lounge/_originals/npc-*.png`, [npc-stage1-generation.json](public/assets/lounge/npc-stage1-generation.json).
- 웹 사본: `node scripts/optimize-assets.mjs npcs`가 마젠타를 한 번에 빼고(테두리와 닫힌 틈에서 시작하는 채우기, 가장자리 색 분리·번짐 제거) 660×990 전신 WebP와 384px 머리·어깨 초상 WebP를 만듭니다. 쓰레쉬의 초록 도깨비불은 반투명 그대로 남깁니다. 결과 확인용 대조표: `node scripts/npc-contact-sheet.mjs <폴더>`.
- 런타임: `lounge/npc-<id>.webp`(마을·시장 거리 빌보드), `lounge/npc-<id>-portrait.webp`(대화창·주민 수첩). 원본은 배포 매니페스트에 넣지 않습니다.
- 나세라·쓰레쉬·신짜장·볼리바스·잔나는 Riot Games 캐릭터 팬아트, 프리렌은 쇼가쿠칸 『장송의 프리렌』 캐릭터입니다. 권리 허락을 받은 에셋으로 표기하지 않습니다(IP 표 참고).

## 마을 NPC 2단계 8명 · 2026-09-30

Higgsfield GPT Image 2.5(high, 2K, 2:3)로 항구·언덕 주민 8명(가붕·럭스·힘멜·베아트리스·봇치·츠나데·마키마·야니네코)의 전신을 생성했습니다. 사용자 레퍼런스는 생성 입력으로만 쓰고 저장소에 넣지 않았으며, 로제·그웬 그림을 그림체 참조로 넣었습니다. 배경은 단색 마젠타(#FF00FF)입니다.

- 원본(1360×2048)과 작업 ID·SHA-256: `public/assets/lounge/_originals/npc-*.png`, [npc-stage2-generation.json](public/assets/lounge/npc-stage2-generation.json) (웹 사본·초상의 SHA-256도 같은 파일에 기록).
- 웹 사본: `node scripts/optimize-assets.mjs npcs`가 1단계와 같은 방식으로 마젠타를 뺍니다. 베아트리스의 진홍 드레스와 봇치의 분홍 재킷·머리는 마젠타에 가까워서 바탕 채우기 기준을 높였고(seed 150), 가장자리만 색 분리합니다. 야니네코의 담배는 그대로 남깁니다.
- 런타임: `lounge/npc-<id>.webp`, `lounge/npc-<id>-portrait.webp`(`app/lounge-assets.ts`).
- 가붕·럭스는 Riot Games, 힘멜은 쇼가쿠칸, 베아트리스는 KADOKAWA, 봇치는 호분샤, 츠나데·마키마는 슈에이샤(마키마 애니메이션 MAPPA), 야니네코는 코단샤 캐릭터입니다. 권리 허락을 받은 에셋으로 표기하지 않습니다(IP 표 참고).

## 마을 주민 치비 17명 · 2026-09-30

큰 그림(C2·C4·C5)이 친구들 사이에서 너무 길어 보인다는 사용자 결정으로, 게임 속에 서 있거나 걷는 주민은 친구들과 같은 비율의 치비 그림을 씁니다. 큰 그림은 대화창 초상과 삽화로만 남깁니다. 루미·매화·허 선장은 원래 치비(포즈 시트)라 그대로입니다. 가구점 목수 발키리(C7)는 치비를 따로 두고, 포즈 시트는 가구점 창구에서만 씁니다. 문 사장 자리는 2026-10-02 신형만·봉미선으로 바뀌어 치비와 큰 그림을 둘 다 가지고, 포즈 시트는 부동산 카운터에서만 씁니다.

- 원본: `public/assets/lounge/_originals/chibi/npc-chibi-*.png`(3:2 한 장에 두 명, 왼쪽 이름이 먼저. 야니네코만 한 명 세로 그림). 배경은 마젠타, 분홍 옷을 입은 베아트리스·봇치는 초록.
- 웹 사본: `node scripts/optimize-assets.mjs chibi`가 테두리의 실제 배경색을 재서 키를 빼고(배경이 완전한 원색이 아니어서 옅은 막이 남지 않게), 가운데 근처의 가장 빈 세로줄에서 두 명을 나누고, 친구 그림과 같은 규칙(몸이 캔버스 높이의 94%, 발이 97% 선)으로 640px 높이 캔버스에 놓습니다. 쓰레쉬의 초록 도깨비불과 야니네코의 담배는 그대로입니다.
- 런타임: `app/lounge-npc-chibi.ts`(크기), `ResidentLayer`의 `chibi` 옵션이 친구 그림 판과 같은 높이·발 선으로 세웁니다. 카지노 로제·은행 냐모·미용실 그웬(`lounge-interior-lender.ts`), 내 방 손님(`lounge-bedroom-npc.ts`), 간단 그래픽 화면도 치비를 씁니다.
- IP는 큰 그림과 같습니다(위 IP 표).

## 가구점 목수 발키리 · 2026-10-01

사용자 요청으로 나무결 가구점 목수(결 목수)를 Supercell 『클래시 로얄』·『클래시 오브 클랜』의 발키리(서른 살 목수)로 바꿨습니다. Higgsfield GPT Image 2.5로 전신(2:3, 그림체 참조 `casino-lender-rose.png`), 치비(약 2등신, 참조 `npc-chibi-lux-himmel.png`), 3×2 창구 시트(1:1, 참조 `host-maehwa.png`)를 만들었습니다. 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않았습니다. 옷은 마을에 맞게 튜닉과 목수 앞치마로 바꿨습니다.

- 원본과 작업 ID·SHA-256, 웹 사본 크기·SHA-256: [carpenter-valkyrie-generation.json](public/assets/lounge/carpenter-valkyrie-generation.json).
- 웹 사본: `node scripts/optimize-assets.mjs npcs`(전신 660×990, 초상 384²), `chibi`(한 명 그림을 512×640 캔버스에 몸 94%·발 97% 선), `hosts`(3×2 원본을 키를 빼고 한 배율로 440×660 셀에 발바닥 648 px로 다시 배치해 `host-carpenter.png`를 만든 뒤 WebP로 인코딩. 의자 살 사이처럼 막힌 틈의 마젠타도 뺌).
- 런타임: 주민 id는 그대로 `carpenter`(하트 유지). 대화창·주민 수첩은 전신·초상, 마을과 가게 안은 치비(`app/lounge-npc-chibi.ts`), 가구점 창구는 포즈 시트(`HOST_SHEET.carpenter`).
- IP: Supercell 캐릭터 팬아트입니다. 권리 허락을 받은 에셋으로 표기하지 않습니다(위 IP 표).

## 범마을 증권 지점장 무잔 · 2026-10-02

사용자 요청으로 비워 둔 범마을 증권 창구(`SHOP_INTERIORS.broker.owner`)에 『귀멸의 칼날』 키부츠지 무잔을 패러디한 지점장 무잔(성인 남성)을 넣었습니다. Higgsfield GPT Image 2.5로 전신(2:3, 그림체 참조 `casino-lender-rose.png`), 치비(약 2등신, 참조 `npc-chibi-lux-himmel.png`), 3×2 창구 시트(1:1, 참조 `host-maehwa.png`)를 만들었습니다. 사용자 레퍼런스 그림은 생성 입력으로만 쓰고 저장소에 넣지 않았습니다.

- 원본과 작업 ID·SHA-256, 웹 사본 크기·SHA-256: [broker-muzan-generation.json](public/assets/lounge/broker-muzan-generation.json). 웹 사본 항목(`web`, `keying`)은 스크립트가 원본 해시를 확인한 뒤 씁니다.
- 웹 사본: `node scripts/optimize-assets.mjs npcs muzan`(전신 660×990, 초상 384², 치비도 함께), `chibi muzan`(512×640, 몸 94%·발 97% 선), `hosts broker`(3×2 원본을 한 배율로 440×660 셀·발바닥 648 px에 다시 배치한 `host-broker.png` → WebP).
- 런타임: 주민 id `muzan`. 대화창·주민 수첩은 전신·초상, 마을과 증권사 안은 치비(`app/lounge-npc-chibi.ts`), 주식 창 머리의 지점장 카드는 포즈 시트(`HOST_SHEET.muzan`).
- IP: 『귀멸의 칼날』 캐릭터 패러디입니다. 권리 허락을 받은 에셋으로 표기하지 않습니다(위 IP 표).

## 주민 이름·모습 교체 (샹크스 · 예림이 · 미쿠 · 미스 포츈 · 나모) · 2026-10-03

사용자 요청(설계 `handover/design/character-swaps-2026-10-03.md`). 주민 id는 그대로라 하트·연애·동행 기록이 이어집니다.

| id | 전 | 후 | 그림 |
|---|---|---|---|
| `captain` | 허 선장 | 샹크스(『원피스』) | 새 전신·치비·6포즈 시트 |
| `maehwa` | 매화 | 예림이(모티프: 『타짜』 정마담) | 새 전신·치비·6포즈 시트 |
| `lumi` | 루미 | 미쿠(하츠네 미쿠) | 그대로 |
| `rose` | 로제 | 미스 포츈 | 그대로 |
| `nyamo` | 냐모 | 나모 | 그대로 |

- 새 그림: Higgsfield GPT Image 2.5로 전신(2:3, 그림체 참조 `casino-lender-rose.png`), 치비(참조 `npc-chibi-lux-himmel.png`), 3×2 시트(1:1, 참조 `host-maehwa.png`). 원본·작업 ID·SHA-256과 웹 사본 크기·SHA-256: [shanks-jeong-generation.json](public/assets/lounge/shanks-jeong-generation.json).
- 웹 사본: `node scripts/optimize-assets.mjs npcs shanks jeong`(전신 660×990, 초상 384², 치비 512×640), `hosts captain maehwa`(3×2 원본을 한 배율로 440×660 셀·발바닥 648 px에 다시 배치한 `host-captain.png`·`host-maehwa.png` → WebP). 파일 이름은 그림 쪽(`shanks`, `jeong`), 치비 기록(`npc-chibi-generation.json`)은 주민 id(`captain`, `maehwa`)로 적힙니다.
- 런타임: 대화창·주민 수첩은 전신·초상(`NPCS.captain.art`, `NPCS.maehwa.art`), 마을은 치비(샹크스도 이제 치비로 걷기), 주점 바·선착장·화투방 테이블은 포즈 시트(`HOST_SHEET.captain`, `HOST_SHEET.maehwa`). 예전 허 선장 시트의 프롬프트 기록 `host-captain.prompt.txt`와 매화 치비 원본은 기록으로 남깁니다.
- IP: 위 IP 표. 권리 허락을 받은 에셋으로 표기하지 않습니다.

## 가게 실내 (빵집 카페 · 농협 · 잡화점 · 어시장) · 2026-10-02

자료: **kArchive** · 출처: **쓰레드 dogfooter**. 공개 GLB 13개를 새로 받았습니다. 주소·약관 원문·원본과 웹 사본의 SHA-256·삼각형·바운드·용도는 [모델 기록](public/models/village/shop-interiors/assets.json)에 있습니다.

- 빵집 카페: 빵 바구니 진열대(`restaurant-bread-basket-display-stand-cottage-normal`), 케이크 진열장(`icecream-frosted-cake-display-freezer-cottage-normal`), 구움과자 진열장(`convenience-fried-snack-warming-case-cottage-normal`), 커피 머신(`rounded-restaurant-coffee-machine-cups-loaded`).
- 농협: 곡물 자루 수레(`angular-restaurant-flour-sack-cart-two-sacks`), 저울(`rounded-restaurant-kitchen-scale-flour-bag`, 어시장도 씀), 과일 상자(`angular-restaurant-produce-crate-fruit`), 씨앗 보관장(`apocalypse-seed-storage-cabinet-cottage-normal`, 잡화점도 씀. 이름은 apocalypse 계열이지만 파손형이 아닌 일반형 목재 수납장).
- 잡화점: 생활용품 진열대(`convenience-household-supplies-gondola-cottage-normal`), 장바구니 거치대(`convenience-shopping-basket-stack-stand-cottage-normal`), 도구 상자(`angular-common-furniture-storage-trunk-open-tools`).
- 어시장: 얼음 통(`angular-restaurant-ice-bin-open-ice`), 냉동 진열고(`angular-restaurant-chest-freezer-open-stocked`).
- 이미 있는 모델을 다시 씀(추가 0 KB): 카페 둥근 테이블·금전등록기·저장 선반·찻장·통 선반(`lounge/tavern`), 채소 상자·옹기·한지 등(`village/valley`), 연회 의자(`lounge/club`), 화분 선반(`lounge/redesign`), 정원등(`village/expansion`), 고등어·대구·갈치(`village/life-services`). 같은 kArchive 원본을 두 번 받지 않으려고 후보 중 카페 테이블·금전등록기·채소 상자는 빼고 기존 사본을 씁니다.
- 상세 페이지 약관(2026-09-30 확인): 개인·상업 프로젝트 사용 및 수정 가능, AI 학습 사용 가능, 원본 자료 재판매 금지, 출처 표기 필수. Creative Commons 자료로 표기하지 않습니다.
- 웹용 사본: 원본 7,621,992바이트 → 3,647,300바이트(13개, 텍스처 512px WebP q88, dedup/weld/resample/prune, 양자화). 방마다 자기 모델만 불러오고, 같은 모델을 여러 번 놓으면 인스턴스 한 번으로 그립니다. 원본 보관: `public/models/_originals/village/shop-interiors/`.
- 그 밖의 계산대 몸체, 진열대, 얼음 판, 러그, 벽 판자와 간판은 Three.js 상자와 캔버스 글씨로 만들었습니다(같은 흙빛·나무색).

## 범마을 부동산 신형만 · 봉미선 · 2026-10-02

범마을 부동산 주인 문 사장이 부부 주민 **신형만**과 **봉미선**으로 바뀌었습니다(사용자 요청). 월·수·금은 신형만, 화·목은 봉미선, 토·일은 둘 다 가게에 있습니다(`app/lounge-npc-schedule.ts` `realtyDuty`). 신형만은 예전 `realtor` id를 이어받아 문 사장과 쌓은 호감도가 그대로 옮겨 가고, 봉미선(`misun`)은 처음부터 시작합니다.

- 캐릭터 출처: 『짱구는 못말려』(Crayon Shin-chan, 우스이 요시토 / 후타바샤)의 노하라 히로시·미사에(한국판 이름 신형만·봉미선). 팬아트이며 권리 허락을 받은 에셋으로 표기하지 않습니다(위 IP 표). 사용자가 준 참조 그림은 생성 입력으로만 썼고 저장소에는 두지 않습니다.
- 생성: Higgsfield GPT Image 2.5, 마젠타(#FF00FF) 바탕. 작업 ID·원본 SHA-256·웹 사본 SHA-256은 [shopkeepers-generation.json](public/assets/lounge/shopkeepers-generation.json).
  - 큰 그림(대화창 삽화·초상): `_originals/npc-shinhyungman.png`, `_originals/npc-bongmison.png`(1360×2048) → `node scripts/optimize-assets.mjs npcs shinhyungman bongmison`이 다른 주민과 같은 방식으로 키를 빼고 `lounge/npc-shinhyungman.webp`·`npc-bongmison.webp`(660×990)와 `*-portrait.webp`(384px)를 만듭니다.
  - 게임 속 치비(약 2등신): `_originals/chibi/npc-chibi-shinhyungman-bongmison.png`(왼쪽 신형만, 오른쪽 봉미선) → `optimize-assets.mjs chibi`가 가장 빈 세로줄에서 나누고 몸 94%·발 97% 선으로 `lounge/chibi/npc-shinhyungman.webp`·`npc-bongmison.webp`(512×640)를 만듭니다.
  - 카운터 포즈 시트: `_originals/host-realtor-nohara.png`(윗줄 신형만, 아랫줄 봉미선: 평소·웃음·집중) → `optimize-assets.mjs hosts`가 한 사람당 한 장씩 호스트 시트 규격(3×2, 440×660 셀, 발바닥 648 px)으로 다시 놓습니다. 딜·놀람 칸은 웃음, 미안 칸은 평소 그림을 씁니다. `lounge/host-realtor.*`(신형만, 문 사장 시트를 대체), `lounge/host-misun.*`(봉미선). `_originals/host-realtor-nohara-alt.png`는 쓰지 않는 후보입니다.
- 키잉 검사: `tests/lounge-character-pixels.test.mjs`가 새 큰 그림·초상·치비·시트 모두 분홍 테두리 없음과 발 선을 확인합니다.

## 3단계 구역 · 목장·과수원 · 산기슭 마을 (2026-10-02)

- **새 다운로드 없음.** 두 구역과 실내 4곳(축사·과수원 창고·대장간·의원)은 저장소에 이미 있는 kArchive(D·D2·D3, 쓰레드 dogfooter)와 3DAssets CC0 모델을 다시 씁니다: 도구 창고(축사·닭장), 코너 하우스(과수원 창고), 대장간 공방(오른의 대장간), 중정 주택(메르시 의원), 오두막(닐라·하쿠 집), 과일나무, 정자(원두막), 밧줄 울타리, 허수아비, 펌프, 바위·나무, 주점 화덕·솥·술통·코너장 등. 배치는 `app/lounge-ranch-layout.ts`, `app/lounge-foothill-layout.ts`, `app/lounge-shop-interiors.ts`.
- **코드로 그린 것**: 소·양·닭, 사일로, 개울과 나무 다리·징검다리, 산등성이 바위벽과 광산 입구(버팀목·등불), 모루, 별무늬 점집 천막과 수정 구슬, 온천 공사장 김, 의원 붉은 십자 간판(`lounge-ranch-scene.ts`, `lounge-foothill-scene.ts`).
- **구역 음악**(합성, 파일 없음): 목장·과수원 "들길의 오후"(D장조 6/8, 104 bpm, 가야금 음색의 짧은 스트럼·대금·리드), 산기슭 마을 "풀무와 산바람"(D 도리안 4/4, 92 bpm, 새 악기 `anvil` 모루 소리·낮은 현·브라스·대금·바람 스웰, 밤에는 망치를 쉼). `app/lounge-music-districts.ts`, 악기 `app/lounge-music-synth.ts`. 파일을 넣고 싶으면 `lounge-music-tracks.ts`의 `ranch`·`foothill` 슬롯에 적습니다.

## 나무결 가구점 가구 그림 (2026-10-02)

- 원본: `public/assets/lounge/_originals/furniture/furniture-sheet-0..5.png` (Higgsfield GPT Image 2.5, 2048² 마젠타 배경, 0~2는 3×3·3~5는 2×2). 칸 순서·해시·작업 번호는 `public/assets/lounge/furniture-art-generation.json`.
- 웹 사본: `node scripts/optimize-assets.mjs furniture`가 만듭니다. 원본 해시를 확인하고, keyMagenta(둘러싼 바탕 시드 90) + defringeMagenta로 배경을 빼고, 칸마다 자기 그림 조각만 남겨(옆 칸에서 넘어온 조각 제거) 카탈로그 비율(세워 두는 것·벽걸이 h/w, 러그 d/w 위에서 본 모양) 캔버스에 넣습니다. 긴 변 768px 이하 `lounge/furniture/<이름>.webp` 39장(합계 약 2.6MB) + 256² 썸네일 `lounge/furniture/thumbs/`. 크기와 SHA-256은 같은 json의 `web`에 스크립트가 적습니다(`tests/lounge-furniture-art.test.mjs`가 확인).
- `app/lounge-assets.ts`의 `furniture_*` 항목이 빌드에 들어가는 목록입니다. 만들기 가구 16종은 아직 그림이 없어 SVG를 씁니다.

## 2026-11-11 유찬 플레이어 그림

- 제작: Higgsfield gpt_image_2_6, job 643dc77a-43c3-48d7-b39c-c29b032069dc.
- 사진은 사용자 제공 참조이며 원본 사진은 저장소에 포함하지 않습니다. 기존 친구 classic 그림을 스타일 참조로 사용했습니다.
- 유찬 전용 여섯 칸 전신 시트 중 다섯 의상 사용: 기본 운동복, 주말복, 약속복, 아카츠키, 메이드.
- public/assets/lounge/yuchan-generation.json 및 yuchan-atlas.prompt.txt에 제작 기록과 프롬프트를 보관합니다.
- build-yuchan-assets.mjs: 무손실 WebP 및 투명 로그인 그림. build-lounge-rig.mjs: 의상별 기존 공통 걷기 리그 생성.
