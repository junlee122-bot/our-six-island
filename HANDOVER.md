# 범타듀 밸리 인수인계 (Claude Code → ChatGPT)

> **2027-01-01 섭종.** 게임 주소에는 작별 화면(`farewell/`)만 남습니다. 아래는 운영하던 때의 기록이고, 배포 방법은 더 이상 맞지 않습니다. 지금 상태는 [README](README.md) 맨 위를 봅니다.

작성일: 2026-09-27 · 저장소: `junlee122-bot/our-six-island` · 작업 브랜치: `claude/dreamy-einstein-x142a5` (= `main`과 동일 시점까지 반영)

이 문서 하나로 지금 상태, 처음 ChatGPT/Codex 코드와의 차이, 남은 작업, 운영 방법을 파악할 수 있게 정리했습니다. 세부 설계·점검 문서는 `handover/design/`에 있습니다. 화면·에셋을 건드리기 전에는 **`handover/STYLE-AND-SOURCES.md`**(미감 규칙과 자료 출처)를 먼저 읽으세요.

---

## 1. 한눈에 보기

- **게임**: 친구 7명(도원, 강재, 민서, 승준, 민재, 재민, 호현)이 하나의 온라인 월드를 공유하는 아늑한 3D 마을 생활 + 카지노/보드게임. PC(데스크톱) 전용.
- **공개 주소**: https://junlee122-bot.github.io/our-six-island/
- **스택**: React 19 + Vite(vinext) + three.js, TypeScript. 서버는 Supabase(Edge Functions `hohyeon-auth`, `hohyeon-api` + Postgres `hohyeon` 스키마, 비공개 Realtime). 데스크톱 앱은 Tauri 2(`desktop/`).
- **서버 권위(authoritative) 구조**: 게임 규칙은 `app/*.ts`의 순수 엔진에 있고, 같은 코드가 Edge Function에 번들되어 서버에서 판정합니다. 클라이언트는 결과만 그립니다.
- **월드 저장**: DB 한 행(JSON) + revision CAS. 범(화폐) 원장 불변식 `잔액 + 예약 + 하우스 − 지급 = 계정수 × 100,000`을 테스트가 항상 검사합니다.
- **2026-09-30 게임 점검**: 응답 크기 41KB → 폴링 5KB(life 한 번만, 바뀔 때만), 테이블은 내 판이 바뀔 때만 다시 그림, 3분 넘게 끊겼다 돌아와도 자리 되찾기, 고장 난 방의 허풍 카드 참가비 환불, 블랙잭 서렌더, 게임마다 **규칙·기록** 창(규칙 카드·내 기록·주간 순위, `world.tableStats`). 수치·미룬 일: [게임 점검](handover/design/audit-games-2026-09-30.md).
- **2026-09-30 낚시 업그레이드**(브랜치 `fishing-upgrade`): 챔질 뒤 손맛 겨루기(서버가 씨앗을 저장하고 입력 기록을 다시 돌려 판정), 58종(전설 5), 미끼 4·찌 3·통발, 보물 상자, 품질·무게 기록, 낚시 수첩(J), 함께 낚시, 주간 낚시 대회. 설계·수치·경제 비교는 [낚시 업그레이드](handover/design/design-fishing-upgrade.md). 엔진은 `app/lounge-fish-*.ts`, 상태는 `world.life.angling`.
- **텃밭 확장(브랜치 `farming-upgrade`)**: 작물 26종(다시 열림·지지대·거대 작물·계절 끝 시듦), 밭 3×4 타일 격자에 스프링클러·허수아비·벌통 배치, 작업 마당의 옹기·숙성통·건조기·씨앗 제조기(품질 이어짐), 별빛 품질·새 비료 3종, 까마귀, 출하 상자(KST 자정 정산), 친구 밭 거들기, 주간 품평회(나세라 조합장 심사 데이터만). 설계·수치·이전 방식: [텃밭 확장 설계](handover/design/design-farming-upgrade.md). 엔진 `app/lounge-farm.ts`, 데이터 `app/lounge-farm-data.ts`, 화면 `app/lounge/FarmWorks.tsx`, 3D `app/lounge-farm-3d.ts`, 테스트 `tests/lounge-farm.test.mjs`.
- **2026-09-30 마을 확장 1단계**: 마을 중심 112×88과 테두리의 구역 입구 5곳(시장 거리만 열림), 별도 맵 ① 시장 거리(농협·잡화점·빵집 카페·신문사·우체국·파출소·의뢰 게시판·장날 좌판), 새 주민 6명(나세라·프리렌·쓰레쉬·신짜장·볼리바스·잔나)의 일과 엔진(`npcSpot`), 주민 14명 모두와의 관계·선물 취향·단계 선물·초대/데이트, 의뢰 게시판, 주민별 대사 파일. 자세한 범위와 남은 일: [마을 확장 설계 9장](handover/design/design-village-2x-npcs.md).
- **2026-09-30 마을 확장 2단계**(브랜치 `stage2-districts`): 별도 맵 ② 항구 구역(어시장·낚시조합·새벽 경매장·큰 선착장·방파제 낚시터·통발·등대)과 ③ 언덕 주택가(주민 집·도서관·공원·츠나데 텃밭·청년 자취방), 서버가 판정해 마을 깃발로 남기는 해금(항구: 박물관 물고기 12종, 언덕: 시장 거리 주민 3명과 친한 사이 → 이사), 새 주민 8명(가붕·럭스·힘멜·베아트리스·봇치·츠나데·마키마·야니네코), 모든 주민이 01:00까지 밖에 있는 저녁 일과와 언덕 퇴근, 새벽 경매·장날·독서 모임·공연 밤, 시장 거리 가게 창구(E), "친구에게 가기" 이정표. **구역 공통 규격**: 친구들이 3D 이동이 피곤하다고 해서 시장 거리의 정면 카메라·움직임을 마을 중심에도 적용했습니다(`app/lounge-village-camera.ts`, `lounge-village-view.ts`, `lounge-district-kit.ts`, 규칙은 STYLE-AND-SOURCES.md). 주민은 게임 속에서 친구들과 같은 비율의 **치비 그림**으로 서고(`public/assets/lounge/chibi/`, `app/lounge-npc-chibi.ts`), 큰 그림은 대화창 초상에만 씁니다. 승준의 임시 탐험 패스(`app/lounge-explorer-pass.ts`, 2026-10-15까지)는 항구·언덕도 열고, 화면에서도 숲 깊은 곳 통나무를 지나가고 광산 입구에서 1~20층을 바로 고릅니다(`regions.pass`). 기록: [NPC 2단계 8장](handover/design/design-npcs-stage2.md), [그림 방향](handover/design/art-direction-options.md).
- **2026-10-02 마을 확장 3단계**(브랜치 `claude/stage3-npcs`): 별도 맵 ④ 목장·과수원(닐라 목장 축사·닭장·초원·사일로, 개울·나무 다리·징검다리, 하쿠의 강물 과수원 창고·과일나무·원두막)과 ⑤ 산기슭 마을(오른의 대장간, 메르시 의원, 산기슭 광산 입구 → 광산 1층, 공사 중 온천, 주말·축제의 신이치 점집). 해금은 마을 연구 V4 "들길 개간"(이번에 열림)과 광산 10층, 마을 깃발 `district-ranch`·`district-foothill`. 새 주민 5명(닐라·하쿠·오른·메르시·쿠도 신이치), 실내 4곳(`barn`·`orchardShop`·`smithy`·`clinic`), 구역 음악 2곡(모루 악기 `anvil` 추가). 서버 시스템: 동물 돌봄(건초·정·달걀·우유·양털), 과일나무 3그루, 오른의 범위 강화(물뿌리개·괭이·채집 바구니 3단계), 광석 매입·오늘의 광석 웃돈(하루 3,000범), 의원 처치, 운세 버프, 3단계 가게 매출 집계(`app/lounge-shop-sales.ts`, 주식 종목 후보). 기록: [NPC 3단계](handover/design/design-npcs-stage3.md), 테스트 `tests/lounge-stage3.test.mjs`.
- **2026-10-02 새 방**(브랜치 `rooms-v2`): 7명 모두 같은 방(정면 구역 공통 규격 카메라, 붙박이 부엌·옷장, 앞벽 문, 집 확장 단계만큼 넓어짐), 방 저장 v4. 서버가 월드마다 한 번 가구 개수를 초기화(`app/lounge-rooms-reset.ts`, 백업은 `life.roomsReset`, 원장 불변), 기본 침대 하나 무료. 예전 테마 방은 범마을 부동산 “모델하우스 관람”(벽지·바닥 10,000범), 나무결 가구점 “기본 가구” 47종. 기록: [새 방 설계 구현 기록](handover/design/design-rooms-v2.md).
- **2026-10-02 게임 시계**(브랜치 `game-clock`): 게임 하루 = 실제 1시간(팔리아 방식, 게임 1시간 = 2분 30초, 매시 정각이 게임 자정). 조명·밤 음악·인사·물고기/곤충 시간·주민 일과·시각 행사는 게임 시계(`gameHour`/`timeOfDay`), 하루 횟수·성장·날씨·계절·요일은 실제 KST 날(`kstDay`, `realKstHour`). HUD에 게임 시계. 분류표·바뀐 행사 시간, `broker-muzan` 병합 뒤 맞춘 것(증권: 게임 하루마다 장·실제 하루 168틱·σ/√24·±15%와 이자는 실제 날, 먼바다: 게임 정시 출항·다음 게임 새벽 초대, 3단계 주민·무잔 일정, 물고기 시각 창): [게임 시계 설계 8장](handover/design/design-game-clock.md).
- **2026-10-02 가구 그림**(브랜치 `claude/furniture-art`): 나무결 가구점·명품·축제/공사 보상 가구 39종을 방 소품과 같은 손그림으로 교체(`node scripts/optimize-assets.mjs furniture`), 새 가구 8종(오늘의 가구 6 + 명품 2), 흔들의자 3D → 그림, 방패연·부채는 받침대 장식(예전 벽걸이 저장은 바닥으로 읽음). 기록: [가구 그림](handover/design/design-furniture-art.md).
- **2026-10-03 하루 마감 · 나의 하루 (시간 체계 P1) + 우리 농장 F4 축사·닭장**(브랜치 `claude/p1-f4`): [시간 체계 설계 1부](handover/design/design-time-and-endgame.md) 전체. `app/lounge-myday.ts`가 `pday = kstDay + bonus`(줄지 않음), 게임 밤(20:00~05:59) 내 방 침대의 하루 마감(실제 하루 2번 + 이번 주 밀린 기회 최대 3번, 클라우드 `op: 'endDay'`가 방·시각·횟수를 서버에서 다시 확인), 촉촉한 작물 12시간 젖은 성장(`lounge-farm-soil.ts soilAdvance`, 온실·과일나무 자리 포함), 출하 상자 즉시 정산(판매 한도·수요는 실제 날짜), 결산 카드·HUD `나의 하루 +n`·이름표 💤를 맡습니다. 1-3 표대로 채집·벌레·광석·광산 바위·XP 하루 한도·대화/선물/데이트·동물 돌봄·의원·간식이 나의 하루, 판매 한도·수요·흥정·소원·오늘의 광석 웃돈·친구 부탁 범(실제 하루 3번)은 마을의 날. 부재 보호: 우정 감소 최대 3일, 목장 도우미(2일+, 마리당 하루 200범, 범 없으면 정 −2까지). 막바지 수확 보장(`witherAt` +30시간). F4: V5 목장 울타리 `live`, 축사(큰 부지)·닭장(중간 부지) 공용 시설, 내 동물 농장 이사(`Animal.f`), 매일 거름(부지 daily 훅 + 하루 마감 때 내 몫), 퇴비(거름 2 → 비료 1), 사일로(내 밭 풀 → 건초), 닭장 증축(목축 Lv3)·축사 2층(Lv7). 엔진 `app/lounge-farm-barn*.ts`, 화면 `app/lounge/DayEnd.tsx`·`FarmBarn.tsx`, 테스트 `tests/lounge-myday.test.mjs`·`lounge-farm-barn.test.mjs`. 저장: `life.myday[uid]`, `ext.pd`·`ext.rqn`, `s3.od`, 부지 상태 `mn`·`cut`(모두 선택 필드, 옛 저장은 그대로 읽힘).
- **2026-10-03 생일 잔치**(브랜치 `claude/birthday-events`): 친구 7명 생일(월·일만) 반영, 생일날 광장 케이크와 축하 방명록(한 사람에 한 번, 무드·우정 조금, 범 없음, `life.bdayBook`), 아침 마을 소식, 주민 생일 인사와 연인의 생일 선물, 이름표·지도·친구 목록 🎂, 도원·민서 같은 날은 배너·소식 한 줄. 연애 6장 결정(헤어짐도 마을 소식). 기록: [연애·결혼 설계 6·7장](handover/design/design-romance.md).
- **2026-10-02 연애·결혼**(브랜치 `romance-lines`): 친구 → 연인(8하트 + 꽃다발) → 약혼(10하트 + 청혼 반지) → 광장 결혼식(마을 소식), 사귀기 전 8하트 상한, 한 친구에 한 명, 배우자가 내 방에서 살며 아침 선물, 헤어지기 쿨타임, 주민 20명 하트 단계별 연애 대사. 기록: [연애·결혼 설계](handover/design/design-romance.md). 미니맵은 접으면 장면을 오가도 접힌 채로(`app/lounge-minimap-state.ts`).
- **2026-10-02 먼바다 낚싯배·바다 어종**(브랜치 `sea-fishing`): 항구 큰 선착장의 허 선장 낚싯배(05~19시 30분마다, 4자리, 승선료 15,000범·하루 1회, 20분 항해, 폭풍 결항), 갑판 구역 `offshore`(일반 낚시 장소 목록에는 없음, 서버가 항해 중에만 허용), 바다 어종 51종(가까운 바다 13·먼바다 33·새벽 2·전설 3), 단골 새벽 초대(최근 7일 중 4일, 05~07시, 30% 할인·친구 3명), 멀미약(츠나데, 하루 동안 배·손맛 칸 흔들림 끔). 물고기 값 인상·판매 규칙(4마리 정가, 포화·한도 제외)이 먼바다 어종에도 그대로 적용되고, 사람 속도 20분 항해 순익은 약 3~4.5만 범(항구의 1.5~2.6배). 설계·수치: [먼바다 낚싯배](handover/design/design-sea-fishing.md). 엔진 `app/lounge-voyage.ts`, 데이터 `lounge-voyage-data.ts`·`lounge-fish-sea-data.ts`, 화면 `lounge-offshore-scene.ts`·`lounge-boat-model.ts`·`lounge/Voyage.tsx`.
- **2026-10-02 범마을 증권**(브랜치 `claude/stock-exchange`): 시장 거리 동쪽 증권사(실내 포함, 사장 NPC 자리는 비워 둠)에서 주식 12종목(마을 가게 9 + 가상 테마 3) 거래. 09~15시 매시 시세, ±15% 상·하한가, 서버 전용 씨앗의 결정적 시세, 신용 2배·공매도·마진콜·반대매매, 주간 배당, 수익률 랭킹, 마을 소식·신문·범 지갑·경제 리포트 반영. 엔진 `app/lounge-stocks.ts`, 창 `app/lounge/StockPanel.tsx`, 상태 `world.stocks`, 원장 `ledger.marketNet`. 설계·수치: [증권 설계](handover/design/design-stocks.md).
- **2026-10-02 증권 지점장 무잔**(브랜치 `claude/broker-muzan`): 비워 둔 범마을 증권 창구에 지점장 무잔(『귀멸의 칼날』 패러디, 대사는 모두 새로 씀). 장 시간 창구 근무·일요일 휴무·저녁엔 카지노 앞/주점/시장 등불, 주식 창 머리의 지점장 카드가 상한가·반대매매·배당·테마주 소식에 반응(`app/lounge-broker-voice.ts`), 연애 가능, 로제·잔나·신형만·루미와 말풍선. 기록: [무잔 설계](handover/design/design-broker-muzan.md).
- **2026-10-02 주민끼리 어울리기·대사 확장**(브랜치 `claude/npc-social`): 주민 29명 대사 확장(시간대·날씨·계절·친밀도, 낚시·먼바다·주식·카지노·박물관 반응, `app/lounge-npc-extra-*.ts`), 주민 관계도(`app/lounge-npc-social-ties.ts`), 날짜·시간 칸으로 정해지는 만남·식사·산책·선물·다툼과 화해(`app/lounge-npc-social.ts`, 서버 저장 없음), 엿듣기·끼어들기(서버 `op: 'join'`, 둘 다 +2), 주민 수첩 관계, 마을 소식 주민 소식. 기록: [주민끼리 어울리기](handover/design/design-npc-social.md).
- **2026-09-28 생활 업데이트**: 미용실·은행, 지도 친구 위치, 낚시 반응 등급·보너스, 차용증·방어 물품·강도, 루미 장부·대부 창구, NPC 친밀도/방 초대. 구현 범위·수치·검증은 [생활 업데이트](handover/design/life-services-2026-09-28.md)를 보세요. 은행 보관금도 위 원장의 예약 합계에 포함합니다.

## 2. 처음 ChatGPT 코드와 얼마나 달라졌나

기준 커밋: `00a2d49` (2026-09-24, Claude 작업 시작 직전, ChatGPT/Codex가 만든 상태)

| 항목 | 시작 시점 | 지금 |
|---|---|---|
| 커밋 수 (이후) | – | 80+ |
| 변경 파일 | – | 1,053개 (+185,053 / −35,052줄) |
| `app/` TS/TSX 코드 | 약 22,700줄 | 약 81,500줄 (약 3.6배) |
| `app/` 파일 수 | 103 | 278 |
| 테스트 파일 | 32 | 75 (테스트 632개, 전부 통과) |
| 배포 방식 | `docs/` 빌드 결과 커밋 + 수동 Edge 업로드 | GitHub Actions 자동 배포(Pages + Edge) |
| 옛 페이지 | island.html / theater.html 포함 | 삭제 (약 68MB 제거) |

### 새로 생기거나 크게 바뀐 것 (영역별)

**서버·보안·운영**
- 계정 활성화 강화(만료, 실패 잠금, 감사 로그, 세션 만료), 비공개 Realtime 채널, 인증 복구 경로 구멍 수정(D-1)
- 매일 월드 스냅샷(pg_cron) + 경제 현황판(`supabase/admin/economy-report.mjs`)
- 읽기만으로 월드 행을 쓰던 문제 제거(분당 26회 → 6.5회), 요청 기록 64개/10분 제한(월드 588KB → 80KB)
- 예상 못 한 엔진 오류는 로그만 남기고 커밋하지 않음, 채팅 이모지 쪼개짐 수정, 공통 텍스트 정리(`app/text-clean.ts`)
- 자동 배포: `.github/workflows/pages.yml`(Pages), `edge.yml`(Edge, 저장소 Secret `SUPABASE_ACCESS_TOKEN` 사용), `ci.yml`(타입·테스트·린트·CSS 린트)

**PC 게임 기본기**
- Esc 시스템 메뉴, 5탭 설정(그래픽/화면/소리/조작/알림), 키 재설정, 단축키(I/K/L/J/M/B/T/U/F1/F11), 툴팁·커서, 모바일 코드 제거, PC 전용 안내 화면
- Tauri 데스크톱 셸(딥링크 `beomtadew://`, 닫을 때 저장, 창이 가려져도 알림)

**마을·생활**
- 마을 96×76로 확장, 친구별 텃밭 마당(6/9/12칸), 새 낚시터 6곳 + 물고기 22종, 텃밭 장부/낚시 UI 재설계
- 작물 10종·품질·비료·날씨, 달력·명절·계절, 가방/단축 칸, 채집·벌레·박물관(공동 기증)·도감·요리·제작·게시판
- 친구 NPC 대사(`app/lounge-friend-lines.ts`, 친구가 직접 쓰는 대사 기능), 하트 보상, 축제(추석·봄 꽃놀이), "마을 적응하기" 체크리스트
- 경제 개편: 품목별 수요 곡선, 마을 공사 2차, 집 확장 4단계, 주간 명품 가구, 새로고침, 고급 염색, 5만/10만 판돈 (120일 시뮬레이션 범 총량 12.2배 → 약 1.1~1.5배)
- **맵 확장 1단계**: 기술 5종(농사/낚시/채집/광업/솜씨, Lv10, 전문가 30종), 대장간 도구 강화(구리→철→금→별빛), 마을 개척 연구 9개(V1~V3 활성), 성장 수첩(T)
- **맵 확장 2단계**: 뒷산·숲 깊은 곳·광산 1~20층(승강기, 화석) — 별도 지역 씬(`app/lounge-areas.ts`, `lounge-walk-world.ts`, `lounge-mine.ts`)
- **무드 시스템**: 욕구 4개, 무드렛 43종, 영감 4종, 방 아늑함, U 키 무드 창, 친구 응원 (`app/lounge-mood*.ts`)

**카지노·보드게임·건물**
- 3D 회관·카지노 실내, 스프라이트 딜러 루미(미쿠풍)·매화, 앉은 자세, AI 딜러 연출 개편, 혼자 블랙잭·AI 연습 판
- 새 게임: 야추, 라이어 게임, 파티 판(작물 효과, 범 없는 판만)
- **허풍 주점**(`app/lounge-liarsbar.ts`): Liar's Bar식 허풍 카드 + 러시안 룰렛(장난감 뻥총, 총알 위치 해시 선공개), 주점 업그레이드 18종
- **범마을 부동산**(집 확장 구매), **나무결 가구점**(오늘의 가구/명품) — 실내 공통 레지스트리 `app/lounge-venues.ts`
- 카지노·회관·주점 음악(WebAudio 작곡본 + Suno 곡 넣는 자리 `public/assets/lounge/music/`)

**아트·에셋**
- kArchive 3D 모델 약 50종(출처 표기 필수, `public/models/lounge/ATTRIBUTION.md`), Kenney CC0 효과음
- 힉스필드 생성: 딜러 2종, NPC 초상 3종, 스티커 5종, 미쿠 포스터, 새 옷 3벌(금빛 브레이드, 케이프 코트, 메이드)
- 모자 제거(도원 응원 머리띠만 유지), "처음 만난 우리" 옷은 호현만 유지
- 기록: `ASSETS.md` (모든 에셋 출처·라이선스·생성 프롬프트)

**UI 전면 개편 (A·B 단계 완료)**
- 토큰(`app/ui/tokens.css`, 장소별 `[data-venue]`), 한글 폰트 Jua/Pretendard/Gaegu(OFL, 서브셋), 공통 부품(`app/ui/`: Panel, GameButton, KeyHint, Glyph, Tabs, EmptyState)
- 메뉴·가방·상점·설정 수첩 스타일, HUD 슬롯 정리, 생활 창·게임 화면 장소별 통일, 기성 아이콘 → 손그림 Glyph
- 회귀 도구: `npm run ui:shots`(화면 캡처·대비·겹침 측정), `npm run lint:css`(색/글자 크기/모서리/그림자/z-index 규칙, CI에서 차단)

## 3. 작업·배포 방법

```bash
npm ci
npm run check          # tsc + 테스트 + oxlint
npm run lint:css       # 스타일 규칙
npm run build:pages    # 로컬 빌드(scripts/build-standalone.mjs)
npm run ui:shots       # UI 회귀 캡처(로컬 목 서버, 실제 Supabase 접속 안 함)
```

- **배포**: `main`에 push하면 자동. Pages는 매번, Edge Function은 `supabase/functions/**` 또는 `app/*.ts`가 바뀌면 배포됩니다. 빌드 결과(`docs/`)는 커밋하지 않습니다(.gitignore).
- **서버 코드를 바꾸면** 클라이언트보다 서버가 먼저/같이 배포되어야 합니다(자동 배포가 동시에 처리).
- **에셋**: kArchive 모델은 `scripts/optimize-assets.mjs` 파이프라인(원본 `_originals/`, `assets.json`에 약관·SHA-256 기록) 그대로 사용.

## 4. 보안 원칙 (반드시 지킬 것)

- 활성화 코드, Supabase 토큰, service_role 키를 저장소·채팅·AI 대화에 절대 넣지 않습니다. 배포 토큰은 GitHub Secret `SUPABASE_ACCESS_TOKEN`에만 있습니다.
- 예전에 채팅에 노출된 Supabase 토큰은 폐기해야 합니다(사용자 확인 필요).
- 아직 가입하지 않은 계정 5개(강재, 민서, 민재, 재민, 호현)의 활성화 코드는 한때 유출된 적이 있어 **재발급이 보류 중**입니다. 재발급은 `supabase/admin/rotate-activation-code.mjs`로 하고 코드는 친구에게 1:1로만 전달합니다.

## 5. 남은 작업 (우선순위 순)

1. **UI 마무리 점검**: A·B단계 이후 성장 수첩의 ‘고르기’ 대비를 높이고, 혼합 색상·스크롤 밖 조작의 오탐을 수정했습니다. 최신 검증과 수치는 [2026-09-28 점검 기록](handover/design/ui-finish-2026-09-28.md)과 `scripts/ui-baseline.json`을 보세요. CI의 `ui-regression` 잡은 기준보다 나빠지거나 화면·측정이 누락되면 실패합니다. 개선한 수치는 `--strict --baseline scripts/ui-baseline.json --write-baseline <새 파일>`로 검증한 뒤 갱신하세요. lucide 의존성·사용은 없으며 `app/ui/icons.tsx`도 자체 Glyph를 사용합니다.
2. **맵 확장 3단계**: 과수원 언덕(V4), 목장(V5: 닭장·외양간·동물 5종), 베틀, 기상대(V8), 도구 5단계 (옹기·숙성통·스프링클러는 텃밭 확장에서 농사/솜씨 레벨로 먼저 열었음. V8이 열리면 스프링클러 할인을 붙일 것) — 설계: `handover/design/design-expansion-techtree.md`
3. **맵 확장 4단계**: 온천(V6), 여섯섬 배편(V7, `dock` 보상 채우기), 깊은 굴(V9, 금 요구량 낮출 것)
4. **2단계 보완**: 광산 동굴·레일을 kArchive 모델로 교체, 뒷산/광산의 "간단 그래픽" 대체 화면
5. **보드게임 추가**: 오목·뒤집기 → 윷놀이 → 원카드 → 허풍 주사위 → 장기(MIT 엔진) → 마피아 — `handover/design/boardgames-open-assets.md`
6. **무드 3단계**: 친구 7명 표정 그림, 기분별 NPC 대사, 머리 위 말풍선 — `handover/design/design-mood.md`
7. **주점 보완**: NPC 걷기 일정, 주점 전용 스티커, 방아쇠 순간 음악 줄이기, 허풍 주사위 테이블
8. **운영**: 외부 백업·복원 연습, 오류/스냅샷 실패 알림, Edge 호출량 모니터링(무료 한도 월 50만)
9. **데스크톱**: 서명·자동 업데이트 키, 실제 Windows/Mac에서 딥링크·알림 테스트

## 6. 사용자가 정해야 할 것

- 친구 7명의 좋아하는/싫어하는 선물 (`app/lounge-calendar.ts`의 `FRIEND_PROFILES`, 지금은 임시값). 생일(월·일)은 2026-10-03에 채웠습니다.
- 친구별 NPC 대사 (`app/lounge-friend-lines.ts`, 지금은 무난한 임시 성격)
- 경제: 하루 판매 3만 범 이후 감소·10만 상한 유지(추천: 유지), 카지노 VIP룸 비용 150만 → 100만 인하(추천)
- 활성화 코드 재발급 시점
- Suno 카지노/회관/주점 곡 (파일만 `public/assets/lounge/music/`에 넣으면 됨, 규격은 ASSETS.md)

## 7. 알려진 이슈

- 3D 화면을 소프트웨어 렌더러로 오래 돌리면 테스트 하니스가 느려져 "연결 끊김"이 보일 수 있음(게임 버그 아님).
- 친구 방 가구 모서리에는 아직 걸리는 곳이 일부 남음(마을은 걸림 0).
- 캐릭터 그림은 정면 한 방향뿐이라 테이블 끝자리도 카메라를 봄.
- 한글 조사 자동 처리는 키 이름 등 일부에만 적용.

## 8. 주요 파일 지도

| 영역 | 파일 |
|---|---|
| 서버 진입 | `supabase/functions/hohyeon-api/index.ts`, `hohyeon-auth/index.ts` |
| 월드 엔진 | `app/lounge-cloud-engine.ts`, `app/lounge-room.ts`, `app/lounge-economy.ts` |
| 생활 | `app/lounge-life.ts`, `lounge-life-plus.ts`, `lounge-life-social.ts`, `lounge-calendar.ts`, `lounge-items.ts` |
| 텃밭 확장 | `app/lounge-farm-data.ts`(숫자), `lounge-farm.ts`(엔진), `lounge-farm-3d.ts`(3D), `lounge/FarmWorks.tsx`(밭 배치·가공·출하·품평회 탭) |
| 은행·강도·주민 관계 | `app/lounge-finance.ts`, `lounge-furniture-protection.ts`, `lounge-romance.ts`, `lounge/FinancePanel.tsx`, `lounge/NpcRelationsPanel.tsx` |
| 마을 주민(NPC)·구역 | `app/lounge-npc-data.ts`(명부·선물 취향), `lounge-npc-schedule.ts`(`npcSpot` 일과), `lounge-npc-behavior.ts`·`lounge-npc-figures.ts`(화면 행동·스프라이트), `lounge-npc-dialog.ts`·`lounge-npc-lines-*.ts`(대사), `lounge/NpcTalkDialog.tsx`·`lounge-npc-speech.ts`(말 걸기: 쉬는 친구와 같은 대화 상자 `lounge/SpeechBox.tsx`), `lounge-npc-requests.ts`(의뢰 게시판), `lounge-districts.ts`·`lounge-market-*.ts`·`lounge-district-models.ts`(구역) |
| 카지노 대부 로제 | `app/lounge-casino-lender.ts`(서버·화면 공용 위치/거리), `lounge/CasinoLenderPanel.tsx`, `lounge-interior-lender.ts` |
| 냐모 은행·그웬 미용실 | `app/lounge-bank-layout.ts`, `lounge-bank-interior.ts`, `lounge-salon-layout.ts`, `lounge-salon-interior.ts` |
| 분장실·허풍 카드 그림 | `app/lounge-wardrobe.tsx`, `lounge-wardrobe-club.css`, `lounge-liarsbar-table.tsx`, `lounge-liarsbar-table.css` |
| 성장·지역 | `app/lounge-growth*.ts`, `lounge-areas.ts`, `lounge-mine.ts`, `lounge-walk-world.ts` |
| 무드 | `app/lounge-mood*.ts` |
| 게임 | `app/lounge-blackjack.ts`, `lounge-poker.ts`, `lounge-seotda*`, `lounge-gostop*`, `lounge-chess*`, `lounge-yacht.ts`, `lounge-liar.ts`, `lounge-liarsbar.ts`, 기록 `lounge-table-stats.ts`, 규칙 카드 `lounge/game-rules.ts`·`lounge/TableGuide.tsx` |
| 마을 3D | `app/lounge-village*.ts(x)` |
| 실내 3D | `app/lounge-venues.ts`, `lounge-interior-*.ts(x)`, `lounge-tavern-*.ts` |
| 가게 실내(빵집·농협·잡화점·어시장) | `app/lounge-shop-interiors.ts`(배치·계산대·직원 통로·의자·서버 허용 행동), `lounge-shop-interior.ts`(3D), 문 `lounge-district-counters.ts`(`enter`, `shopDoorOutside`), 일과 `lounge-npc-schedule.ts`(`<가게>.owner` 등), 테스트 `tests/lounge-shop-interiors.test.mjs`, 확인 `scripts/district-shots.mjs --shops`, 전후 화면 `handover/design/img/shop-interiors/` |
| 미니맵(마을·구역) | 마을 `app/lounge-village.tsx`(`hv-minimap`), 구역 `app/lounge-district-minimap.ts`(배치 데이터로 그림·장소·친구 표시, 그림이 없는 새 구역은 벽·출구·창구로 자동) + `lounge/DistrictMinimap.tsx`, 공통 CSS `app/lounge-minimap.css`, 테스트 `tests/lounge-district-minimap.test.mjs`, 확인 `scripts/district-shots.mjs --minimap` |
| 범마을 증권(주식) | `app/lounge-stocks.ts`(시세·주문·신용·공매도·배당·화면용 view, 서버 권위), 연결 `lounge-cloud-engine.ts`(`world.stocks`, 명령마다 따라잡기, 읽기는 저장 안 함), 창 `lounge/StockPanel.tsx`·`lounge/stock-panel.css`, 건물 `lounge-market-layout.ts`(`broker`), 실내 `lounge-shop-interiors.ts`(`broker`, 지점장 `muzan`), 지점장 한마디 `lounge-broker-voice.ts`, 테스트 `tests/lounge-stocks.test.mjs` |
| 가구점·부동산 위치 확인 | `app/lounge-hub-counters.ts`(가구 구입·새로 고치기는 가구점 문 앞, 집 확장·모델하우스는 부동산 문 앞, 4.5칸), 서버 `lounge-cloud-engine.ts`, 테스트 `tests/lounge-shop-locations.test.mjs`(가게 실내 `at` 매매 포함) |
| 화면 | `app/lounge-game.tsx`(최상위), `app/lounge/*.tsx`, `app/ui/*` |
| 문서 | `handover/STYLE-AND-SOURCES.md`(미감 규칙·자료 출처), `README.md`, `ACCOUNTS.md`(계정·배포), `ASSETS.md`(에셋 제작 기록), `GAME_PROGRESS.md`, `handover/design/*` |

## 9. ChatGPT에 처음 보낼 메시지 (예시)

> 이 저장소는 친구 7명이 함께 하는 3D 마을 생활 게임 "범타듀 밸리"야. 루트의 `HANDOVER.md`를 먼저 읽고, 화면·에셋을 건드릴 때는 `handover/STYLE-AND-SOURCES.md`의 미감 규칙과 에셋 추가 순서를 따라. 세부 설계는 `handover/design/`을 참고해. 규칙은 서버 권위 구조라 `app/*.ts` 엔진을 바꾸면 테스트(`npm run check`)와 원장 불변식이 통과해야 하고, 스타일은 `app/ui/tokens.css` 토큰만 써야 해(`npm run lint:css`). 비밀 값(활성화 코드, Supabase 토큰)은 절대 코드나 대화에 넣지 마. `main`에 올리면 자동 배포돼. 다음 작업은 5장의 순서대로 진행해 줘.
