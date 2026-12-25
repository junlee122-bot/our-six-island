# 서버 이전: Cloudflare Durable Objects 상주 마을 서버 (2026-12)

범타듀 밸리(친구 8명)의 게임 서버를 Supabase Edge Function(`supabase/functions/hohyeon-api`)에서
**Cloudflare Workers + Durable Objects(무료 요금제)** 로 옮기는 계획과 M1 구현 기록입니다.

- M1(이 문서의 구현): `server/` — HTTP만, 숨은 설정으로만 붙음, **배포 안 함**
- M2: WebSocket(Hibernation API) + 위치 실시간
- M3: 전환
- M4: 사용량 알림, DB 밖 백업

## 1. 왜 느린가, 무엇을 바꾸나

지금 요청 하나의 흐름(`hohyeon-api`):

1. 콜드 스타트(가끔)
2. `auth.getUser` → `hh_session_member` → `hh_rate` → `hh_world_read`(world 한 줄, jsonb 160KB 이상) → 엔진 → `hh_world_commit`(CAS, 충돌이면 최대 12번 다시)

DB·인증 왕복이 5번이고, 친구 소식은 8초마다 다시 물어봅니다.

새 구조:

```
브라우저/데스크톱 앱 ──HTTP──▶ Worker(server/src/worker.ts)
                                 │  OPTIONS는 Worker가 바로 답함(24시간 캐시)
                                 ▼
                     Village Durable Object 1개(server/src/village.ts)
                       └ VillageCore(server/src/core.ts)
                           · world를 메모리에 둠(hot)
                           · 요청을 한 번에 하나씩 처리(잠금 사슬)
                           · 판정은 app/lounge-cloud-engine.ts cloudTransition 그대로
                                 │ write-through (revision CAS)
                                 ▼
                     Supabase: hh_world_commit / hh_session_member / hh_profile_save …
                     (04:00 백업, 옛 함수, 로그인 hohyeon-auth는 그대로)
```

- 마을 1개 = DO 1개. 이름은 `bumtadew-village`, `locationHint: 'apac'`입니다.
- 요청 형식은 지금 함수와 같습니다. 경로도 `/functions/v1/hohyeon-api`라서 클라이언트는 기본 주소만 바꾸면 됩니다.
- 로그인(`hohyeon-auth`)은 계속 Supabase에서 합니다.

### 엔진이 Workers에서 그대로 도는가

그대로 돕니다.

- `app/lounge-cloud-engine.ts`와 그 import는 Node 전용 API(`node:*`, `Buffer`, `process`)를 쓰지 않습니다.
- `crypto.subtle`, `structuredClone`, `TextEncoder`만 씁니다.
- `wrangler deploy --dry-run`으로 묶었고, `wrangler dev`(로컬 workerd)에서 실제로 실행했습니다.
- 묶음 크기는 6.1MB, gzip 1.34MB입니다. 무료 한도는 압축 3MB입니다. 대부분 게임 데이터 표입니다.

엔진 비용(측정): world 200KB에서 이동 1번은 판정과 지문 비교를 합쳐 약 7ms입니다(이 컨테이너, Node 22 기준).

- DO의 요청당 CPU 한도는 30초입니다.
- Worker의 무료 CPU 한도 10ms는 Worker 앞단에만 걸립니다. 앞단은 전달만 하므로 상관없습니다.

## 2. 저장 규칙

`VillageCore`(server/src/core.ts)가 지키는 규칙입니다.

| 상태 | 어디에 | 언제 Supabase로 |
| --- | --- | --- |
| 돈·물건·밭·우편·방 열고 닫기·게임 판·그 영수증 | 메모리 + Supabase | **응답 전에** `hh_world_commit`(revision CAS) |
| 서 있는 위치(x, y), 접속 lease의 `seen`·`sequence`, 이동 영수증, `sequences`, 무드 시계(`life.mood`) | 메모리만 | 다음 저장에 함께, 또는 2분 안에 alarm이 flush |
| 프로필 저장(옷·방) | Supabase `hh_profile_save` | 지금과 같음 |
| 요청 수 계측 | DO SQLite 저장소(`usage:YYYY-MM-DD`) | 50건마다, flush 때 |

### 판정: "메모리 전용"인지

명령 이름으로 고르지 않습니다. **결과로** 고릅니다.

- `durableFingerprint(state)`는 world에서 다음을 뺀 JSON입니다: 위치(x, y), lease의 `seen`·`sequence`, receipts, sequences, `life.mood`.
- 전이 전후의 지문이 같으면 메모리 전용입니다. 다르면 저장합니다.
- 그래서 이동 중에 주식 시세가 따라잡히거나, 탁자 게임이 시간 초과로 끝나거나, lease가 만료되는 일이 생기면 그 이동도 저장됩니다.

### 무드 시계를 메모리 전용으로 둔 이유

- 쓰기가 있는 명령은 모두 내 `life.mood` 기록(시계 `at`, 접속 인원 `o`)을 고칩니다.
- 무드는 지난 시각부터 흐른 시간으로 계산합니다. 그래서 DO가 죽어도 마지막 저장값에서 다시 앞으로 당겨집니다.
- 잃을 수 있는 것: 마지막 저장 뒤 이동만 하는 동안 생긴 '북적임' 같은 무드 기록입니다.

### 실패와 재시도

- **저장 실패(네트워크·DB)**: 메모리를 바꾸지 않고 503으로 답합니다. 재시도가 저장되지 않은 영수증을 찾는 일이 없습니다.
- **저장됐는데 응답이 끊김**: 다음 CAS가 충돌합니다. 그때 줄을 다시 읽으면 영수증이 들어 있어서 재시도가 같은 결과를 받습니다(돈이 두 번 나가지 않음).
- **revision 충돌(옛 함수가 같은 줄에 씀)**: 줄을 다시 읽고 그 위에서 명령을 다시 판정합니다. 최대 4번까지 하고, 넘으면 503입니다(지금 함수와 같은 문구). 쌓여 있던 메모리 전용 변화는 버립니다(위치가 잠깐 되돌아감).
- **엔진 예외(TypeError 등)**: 저장하지 않고 500으로 답합니다. `engine_unexpected`를 기록합니다(D-8과 같음).

### 클라이언트가 보는 revision

- 저장된 revision이 R이고 메모리 전용 변화가 n번 쌓였으면 `R + n/1000`을 돌려줍니다.
- 클라이언트(`lounge-cloud-room.ts`)는 revision을 크기 비교에만 씁니다. 작거나 같은 힌트는 무시하고, 더 작은 응답은 버립니다. 그래서 소수도 문제없습니다.
- 옛 서버의 다음 저장은 R+1입니다. R+1은 R+0.xxx보다 크므로 두 서버의 힌트가 섞여도 서로 알아봅니다.
- n이 999에 닿으면 저장해서 R+1로 넘어갑니다.
- **깨어날 때** DO는 줄을 읽은 뒤 같은 상태를 한 번 저장합니다(R→R+1). 죽기 전 인스턴스가 R+0.5를 나눠 줬어도, 새 인스턴스의 답이 그보다 작아서 버려지는 일이 없습니다. 깨어날 때마다 쓰기가 1번 생깁니다.

### flush

- 메모리 전용 변화가 생기면 DO alarm을 `min(2분, lease 180초 − 45초)` 뒤로 겁니다.
- alarm이 울리면 지금 상태를 저장합니다.
- 저장된 줄의 lease는 늘 135초 이내로 새것입니다. 비상 시 옛 서버로 되돌려도 다들 접속 중으로 남습니다.

### 실시간 힌트

- 지금과 같은 Supabase Realtime 비공개 채널 `hh-cloud-<code>`로 보냅니다.
- 저장된 변화는 바로 보냅니다.
- **이동만 있는 변화는 방마다 2초에 1번**으로 묶습니다(`VOLATILE_HINT_MS`). 마지막 것은 늦게라도 보냅니다.
- 그래서 다른 친구가 움직이는 모습이 M1에서는 최대 2초 늦게 보입니다. 사용량을 지키기 위한 선택이고, M2에서 WebSocket으로 바꿉니다.
- M2 뒤에도 이 힌트는 그대로 보냅니다. HTTP로 붙은 클라이언트(되돌아간 창, 옛 서버 쪽)가 씁니다. WebSocket이 열린 클라이언트는 이 힌트를 무시합니다.

### WebSocket 밀어주기 (M2)

- **위치**: 이동이 메모리 전용으로 받아들여지면, 같은 방·같은 장소(같은 area, `home`이면 같은 집 주인)에 있는 다른 소켓에 `{t:'pos'}`를 **곧바로** 보냅니다. 움직인 사람 자신의 소켓에는 보내지 않습니다. 위치는 엔진이 판정한(잘린) 값입니다.
  - M2.1: 소켓 봉투의 `mv {at, still}`(보낸 쪽 단조 시각, 멈춘 자리 표시)와 명령의 `sequence`를 `pos`에 `at`·`still`·`seq`로 그대로 실어 보냅니다. 저장하지 않고, 요청 해시·영수증에도 들어가지 않습니다. 순서가 바뀌어 늦게 온 옛 위치는 엔진의 순번 규칙이 409로 버리므로 밀어주지 않습니다.
- **마을 상태**: 저장되는 변화가 생기면 40ms 동안 모았다가, 그 방의 다른 소켓마다 **그 사람이 읽었을 때 받을 답**(`{t:'view'}`)을 보냅니다. 보기가 사람마다 달라서(가린 카드, 내 가방) 바뀐 부분만이 아니라 그 사람의 읽기 답 전체를 보냅니다. `lifeHash`·`stocksHash`는 그 소켓이 마지막에 보낸 값을 써서, 바뀌지 않은 생활·증권 보기는 빠집니다.
  - 만든 쪽 소켓은 자기 답을 이미 받았으므로 빼고 보냅니다.
  - 그 사람의 인증 캐시가 지났으면 서버가 토큰을 다시 확인합니다. 확인이 안 되거나 읽기가 실패하면 `{t:'changed'}`만 보내고, 클라이언트가 직접 읽습니다.
  - 이 읽기는 클라이언트 읽기와 같은 `world()`를 거치므로, 그때 생기는 lease 갱신이나 탁자 진행도 그대로 남습니다.
- **이동 답**: 소켓으로 온 이동의 답은 `slimMoveReply`(ok, revision, 시계 등)만 보냅니다. 움직인 사람은 이미 자기 위치를 그리고 있고, 다른 변화는 밀어주기로 옵니다.

### 옛 서버와 같이 쓰기 / 비상 전환

- 두 서버가 같은 줄에 revision CAS로 쓰므로 데이터는 섞이지 않습니다.
- CF 서버는 줄을 메모리에 두므로, 옛 서버가 쓴 내용을 다음 저장(충돌) 때까지 늦게 볼 수 있습니다.
  - 같이 쓰는 시험 기간에는 `WORLD_REFRESH_MS`(예: 30000)로 다시 읽는 주기를 둡니다.
  - 기본값 0(다시 읽지 않음)은 CF만 쓰는 상태에 맞춘 것입니다.
- 비상 시 클라이언트를 옛 주소로 돌리면 됩니다. 잃는 것은 마지막 flush 뒤의 위치·무드 시계 정도입니다.
  - 클라이언트는 새로고침하면 revision을 다시 셉니다.

## 3. 인증·횟수 제한

- **검증**: 지금 함수와 같습니다. GoTrue `/auth/v1/user`로 토큰을 확인하고, `hh_session_member`로 앱 세션을 확인합니다(30일 미사용 만료, 활성 계정, `last_seen` 갱신).
- **캐시**: world 명령은 같은 토큰의 성공한 확인을 **60초**(토큰 만료가 더 이르면 그때까지) 다시 씁니다. profile, save, visit는 매번 새로 확인합니다.
- **JWKS 로컬 검증을 쓰지 않은 이유**
  - 로그아웃, 비밀번호 변경, 관리자 코드 교체(`hh_admin_rotate_activation`)로 세션을 지워도 토큰 만료(1시간)까지 통과합니다.
  - 프로젝트 서명 키가 비대칭인지 확인되지 않았습니다. HS256이면 JWT 비밀 자체를 Worker에 넣어야 합니다.
  - 지금 방식에 60초 캐시를 붙이면 세션 철회는 최대 60초 늦게 반영되고, 나머지 보안 수준은 같습니다.
- **save 뒤 캐시**: 캐시된 회원의 `save`를 결과로 맞춥니다(무드 아늑함 계산이 새 방을 봄).
- **횟수 제한**: 사용자당 분당 300번, 고정 창입니다(`hh_rate`와 같은 규칙). DO가 하나이므로 메모리에서 셉니다. DO가 다시 뜨면 0부터 셉니다.
- **세션 규칙**: 세션 만료, 같은 계정을 다른 창에서 쓰기(lease connection), 순서 지난 요청 같은 규칙은 엔진이 판정하므로 그대로입니다.

## 4. 무료 요금제 한도 (공식 문서 확인, 2026-12-12)

출처: developers.cloudflare.com의 `durable-objects/platform/pricing`(2026-12-11 수정), `durable-objects/platform/limits`, `workers/platform/limits`, `durable-objects/reference/data-location`

| 항목 | 무료 한도 | 비고 |
| --- | --- | --- |
| Workers 요청 | **100,000 / 일** | 00:00 UTC(= 09:00 KST) 초기화. 넘으면 Error 1027 |
| Durable Objects 요청 | **100,000 / 일** | HTTP, RPC, alarm 호출 포함. Workers와 따로 셈 |
| WebSocket 받은 메시지 | 20개 = 요청 1개 | 보낸 메시지와 프로토콜 ping은 무료. 연결 1번 = 요청 1개 |
| DO 실행 시간 | **13,000 GB-s / 일** | 실행 중이거나 동면 못 한 채 메모리에 있는 벽시계 시간 × 128MB |
| SQLite 행 읽기 | **5,000,000 / 일** | |
| SQLite 행 쓰기 | **100,000 / 일** | `setAlarm()`도 1행 |
| 저장 용량 | 계정 5GB, DO당 1GB | |
| CPU | Worker 10ms/요청, DO 30초/요청(기본) | 네트워크 대기는 CPU에 안 셈 |
| 서브요청 | 요청당 50 | 우리는 요청당 최대 약 6개 |

**위치**

- `locationHint`는 처음 `get()` 때만 쓰이고, 그 뒤로 DO는 옮겨지지 않습니다.
- 값은 `apac`(아시아·태평양)과 `apac-ne`(동북아), `apac-se` 등이 있습니다. 문서는 일반적으로 `apac`를 권합니다.
- 우리 `@cloudflare/workers-types`에는 `apac-ne`가 아직 없어서 `apac`를 썼습니다.
- 국가 단위 위치(한국·일본)는 문서에 없습니다. 실제 배치는 https://where.durableobjects.live/ 에서 봅니다.
- 첫 배포 뒤 한국에서 왕복 시간을 재 보고, 나쁘면 이름을 바꿔 `apac-ne`로 새로 만들면 됩니다(데이터는 Supabase에 있으므로 잃는 것 없음).

## 5. 우리 예상 사용량 (8명 × 하루 3시간)

### 가정 (클라이언트 코드 기준)

- 화면이 보일 때 8초마다 읽기: 450번/시간
- 걷는 동안 이동 전송: 약 500ms + 왕복마다 1번, 약 1.5번/초. 걷는 시간을 35%로 잡으면 약 1,900번/시간
- 행동(농사·낚시·가게·게임): 약 240번/시간
- 힌트로 다시 읽기
  - 이동 힌트는 2초에 1번이고, 다른 친구가 걷는 동안 받습니다.
  - 4명이 동시에 있으면 약 1,300번/시간입니다.
  - 저장 힌트로 다시 읽기는 약 500번/시간입니다.
- 프로필·저장·방문은 한 자리 수/시간이라 뺍니다.
- OPTIONS는 브라우저 캐시(`Access-Control-Max-Age: 86400`) 덕에 거의 없습니다.

### M1(HTTP만)

- 1명·1시간 ≈ 4,400번
- 하루 24인·시간이면 **≈ 105,000번**입니다. Worker와 DO 양쪽 한도에 다 닿습니다.
- 4명이 2시간씩만 놀아도 ≈ 35,000번입니다.

→ **M1만으로는 8명 전원이 하루 3시간을 놀면 무료 한도를 넘습니다.** M1은 숨은 설정으로 몇 명이 시험하는 단계로 두고, **전환(M3)은 M2(WebSocket) 뒤에** 합니다.

### M2(WebSocket) 이후 — 실제 구현 기준

클라이언트가 소켓으로 **보내는** 메시지(받은 메시지 20개 = DO 요청 1개)만 셉니다. 서버가 보내는 위치·보기·답은 무료입니다.

| 보내는 것 | 규칙(코드) | 1명·1시간 |
| --- | --- | --- |
| 걷기 위치 | M2.1: 걷는 동안 160ms마다 1번(`SOCKET_MOVE_GAP_MS`), 답을 기다리지 않음(최대 4개), 같은 자리면 보내지 않음. 걷는 시간 35% | 0.35 × 3600 × 6.25 ≈ **7,900** |
| 멈춤 표시 | 멈출 때 마지막 자리에서 1번 더(같은 자리여도) | ≈ 130 |
| 안전 확인 읽기 | 45초마다(`SOCKET_POLL_MS`), 숨은 탭도 같음 | 80 |
| 탁자 진행 읽기(`nextDue`) | 게임 중에만. 평균으로 잡음 | ≈ 100 |
| 행동 | 농사·낚시·가게·게임 | ≈ 240 |
| `changed` 뒤 읽기, 토큰 갱신, ping | 드묾 | < 10 |
| **합계** | | **≈ 8,450개 → DO 요청 ≈ 425** |

- M2(220ms + 왕복마다, 실제 약 4.3~4.5번/초)보다 위치가 약 40% 많아졌습니다. 측정에서 실제로 6.2번/초였습니다(7절 측정 표).
- **하루 8명 × 3시간(24인·시간)**: 메시지 ≈ 203,000개 → 요청 ≈ **10,100**
  - 연결·재연결 ≈ 수십~100, flush alarm ≤ 2분에 1번(활동 12시간이면 ≤ 360), HTTP(프로필·저장·방문) 수백
  - 합계 **≈ 10,800 / 100,000 (약 11%)** (M2 때 약 8%)
- **최악**: 8명이 3시간 내내 걷기만 해도 8 × 3 × 3600 × 6.25 / 20 = 27,000 + 위 ≈ **28,200 (28%)**. 기준 30% 안입니다. 간격을 150ms로 줄이면 최악이 약 30%를 넘으므로 160ms로 정했습니다.
- 숨은 네트워크 표시(`?netdebug=1`)를 켠 창은 2초마다 `ping`을 보냅니다. 런타임이 `pong`을 답해 DO를 깨우지 않지만, 받은 메시지로 셀 수 있다고 보면 켠 사람 1명·1시간에 1,800개(요청 90)입니다. 시험할 때만 켭니다.
- **Worker 요청**: 소켓 메시지는 Worker 요청이 아닙니다. 연결(업그레이드), 프로필·저장·방문, 되돌아간 HTTP만 셉니다 → 하루 수백 번.
- M1(105,000)과 비교하면 약 1/13입니다. **8명 전원 하루 3시간도 무료 한도 안입니다.**

### 실행 시간(GB-s)

- DO는 하나(128MB)뿐이라 **최악이 24시간 × 0.125GB = 10,800 GB-s**(한도 13,000)입니다. 한도를 넘을 수 없습니다.
- Hibernation API를 씁니다(`ctx.acceptWebSocket`). 소켓이 열려 있어도, 메시지가 없고 대기 중인 타이머가 없으면 약 10초 뒤 메모리에서 내려가고 셈이 멈춥니다.
  - ping은 `setWebSocketAutoResponse`가 답해서 DO를 깨우지 않습니다.
  - 잠들게 하려고, 읽기의 lease 갱신은 스냅숏 타이머를 걸지 않습니다(아래 "깨어날 때").
- 실제로 잠드는 때: 접속자가 1~2명이고 둘 다 가만히 있을 때입니다. 한 명이면 45초 읽기마다 약 10~12초 깨어 있습니다(약 25%).
- 접속자가 많으면 45초 읽기가 고르게 퍼져서 거의 늘 깨어 있습니다. 그래도 위 최악보다 많을 수는 없습니다.
- 아무도 없으면 소켓이 없으니 DO가 내려갑니다(셈 없음).

### 깨어날 때 (동면 뒤)

- 깨어나면 생성자가 다시 돌고 메모리가 비어 있습니다. 그래서 hot world를 DO 저장소에 `snapshot`으로 둡니다.
  - 이동과 저장되는 변화마다 3초 조용해지면 저장합니다(`snapshotQuietMs`). 그 타이머가 걸려 있는 동안은 잠들지 않으므로, 잠들 때 위치는 늘 들어 있습니다.
  - 읽기의 lease 갱신은 단계만 세고 타이머를 걸지 않습니다. 대신 100단계마다는 바로 저장합니다.
- 깨어나면 Supabase를 읽지 않고 스냅숏에서 이어 갑니다(160KB egress와 R+1 쓰기가 사라짐).
  - 단계 수에 101을 더합니다. 스냅숏 뒤에 생긴 단계(최대 100)보다 위에서 시작해서, 이미 나눠 준 revision보다 작은 답이 나가지 않습니다.
  - 단계가 999에 닿으면 그때 한 번 저장합니다(R+1). 깨어남 약 9번에 Supabase 쓰기 1번입니다.
- 소켓이 하나도 없이 깨어나면(배포·사고 뒤 처음) 10분 안의 스냅숏만 믿습니다. 더 오래됐으면 M1처럼 줄을 읽고 R+1을 씁니다.
- flush alarm도 먼저 스냅숏을 되살린 뒤 저장합니다(이걸 안 하면 잠든 동안의 위치를 Supabase에 못 씀).
- 토큰은 소켓마다 저장소 `tok:<id>`에 두고(소켓 첨부는 2KB 제한), 생성자에서 다시 읽습니다. 닫히면 지웁니다.

### 행 쓰기

- 사용량: HTTP는 50건마다, WebSocket 쪽은 요청 5개(메시지 약 100개)마다 1행 → 하루 약 1,500~2,000행
- 스냅숏: 걷는 동안 100단계마다(한 명 걸으면 약 22초마다) + 조용해질 때 1번 → 24인·시간에 약 2,000행
- 토큰: 연결·닫기·갱신마다 1행 → 수백 행
- flush alarm(`setAlarm`도 1행): 하루 수백 행
- 합쳐도 **약 5,000 / 100,000 (5%)**입니다.

### Supabase 쪽

- world 줄 읽기는 깨어날 때와 충돌 때만 합니다. 지금은 요청마다 읽습니다.
- 저장은 저장할 변화가 있을 때만 하고, 이동 때문에 쓰는 일은 사라집니다.
- 줄을 CF로 내려받는 egress는 깨어날 때마다 160KB 남짓입니다.

### 계측

- DO가 하루(UTC) 수를 세어 저장소에 둡니다.
  - `usage:<날짜>`: HTTP 요청 수(M1과 같음)
  - `usagews:<날짜>`: `{in, out, connects, alarms}` — 받은 메시지, 보낸 메시지, 연결, alarm
- 청구 기준 요청 수 = HTTP + 연결 + alarm + ⌈받은 메시지 / 20⌉ (`billed()`)
- 이 수가 5만, 7만, 9만을 넘으면 `usage_threshold` 경고 로그를 남깁니다.
- 인증된 `{op:'usage'}`로 봅니다: `{day, requests(청구 기준), limit, http, ws:{in, out, connects, alarms}}`
- Worker 요청 수(OPTIONS, health 포함)는 Cloudflare 대시보드에서 봅니다.

## 6. 만든 것 (M1)

| 파일 | 내용 |
| --- | --- |
| `server/src/worker.ts` | 진입점. OPTIONS, `/health`, `/functions/v1/hohyeon-api` → Village |
| `server/src/village.ts` | `Village` DO. fetch, alarm(flush), SQLite 저장소 카운터 |
| `server/src/core.ts` | `VillageCore`. 인증 캐시, 횟수 제한, 잠금, write-through CAS, 메모리 전용 판정, 힌트 묶기, 사용량 |
| `server/src/supabase.ts` | fetch로 RPC, `/auth/v1/user`, Realtime broadcast 호출(supabase-js 없음) |
| `server/src/http.ts` | 오류 문구, 크기 제한(80KB), CORS. 지금 함수와 같음 |
| `server/wrangler.jsonc` | `new_sqlite_classes` 마이그레이션, 공개 vars. 비밀은 없음 |
| `server/scripts/local-smoke.mjs` | `npm run server:smoke`. 가짜 Supabase + `wrangler dev`로 클라이언트 요청을 재현 |
| `tests/server-village.test.mjs` | 단위 테스트 12개. `npm test`·`npm run check`에 포함 |
| `.github/workflows/deploy-worker.yml` | main의 `server/**`·`app/*.ts`가 바뀌면 배포. 비밀이 없으면 건너뜀 |
| `app/lounge-auth.ts` | 숨은 서버 선택(아래) |

### 만든 것 (M2)

| 파일 | 내용 |
| --- | --- |
| `server/src/village.ts` | `/functions/v1/hohyeon-api/ws` 업그레이드(토큰은 두 번째 subprotocol), `webSocketMessage`·`Close`·`Error`, 소켓 첨부(uid, 방, lease connection, 해시), 토큰 저장, ping 자동 응답, 스냅숏 저장소 |
| `server/src/core.ts` | `pushPosition`, `schedulePush`/`pushViews`, `slimMoveReply`, 스냅숏 저장·복구(`restore`), WS 사용량(`countUsage`, `billed`) |
| `server/src/worker.ts` | `/ws` 경로를 DO로 그대로 넘김 |
| `app/lounge-village-socket.ts` | 클라이언트 소켓. 요청·답 짝 맞추기, 밀어주기 전달, 끊기면 1·2·4…30초로 다시 붙기, 답이 늦으면 끊고 다시 붙기, 토큰 갱신 보내기 |
| `app/lounge-server-pick.ts` | 숨은 설정 읽기, CF 연속 장애 3번이면 이 창은 Supabase로(`ServerFallback`) |
| `app/lounge-auth.ts` | `CF_SERVER_URL` 채움, `cfServer()`, `noteCfOutage()`, 답 처리(`apiReply`)를 HTTP·소켓이 같이 씀 |
| `app/lounge-cloud-room.ts` | 소켓이 열려 있으면 world 명령을 소켓으로, 아니면 HTTP. 8초 확인 끔(45초만), 걷기 220ms 간격, 친구 위치를 50ms씩 모아 반영, 밀어준 보기 적용 |
| `app/lounge-village.tsx`, `app/lounge-area-3d.tsx` | 소켓일 때 마을 재생 지연 550→360ms. 바깥 지역에서 뛰는 친구를 따라잡는 속도(멀면 1.9배) |
| `tests/server-m2.test.mjs` | 17개(아래) |
| `server/scripts/local-smoke.mjs` | `wrangler dev`에 Node 소켓 2개, `CHROMIUM_PATH`가 있으면 Chromium 두 창으로 위치 전달 확인 |

**클라이언트 규칙**

- 소켓으로 보낸 요청이 끊기거나 늦으면(`SocketDown`) **같은 본문**을 HTTP로 다시 보냅니다. requestId·sequence가 같으므로 영수증이 같은 답을 줍니다(돈이 두 번 나가지 않음).
- 소켓이 401을 주면 로그아웃하지 않습니다. 서버가 가진 토큰이 낡았을 수 있어서, 토큰을 다시 보내고 그 요청은 HTTP(지금 토큰)가 판정합니다.
- 소켓이 열리면 바로 읽기 1번(따라잡기 + 서버에 내 방·lease 알리기). 닫히면 8초 HTTP 확인으로 돌아갑니다.
- 소켓이 열려 있으면 Supabase Realtime 힌트는 무시합니다.
- **자동 되돌림**: CF로 보낸 HTTP가 연결 실패, 읽을 수 없는 답(1027 오류 페이지 포함), 500·502·504를 **연속 3번** 받으면 그 창은 새로고침 전까지 Supabase를 씁니다. 소켓도 닫습니다. JSON으로 온 503(점검, 반영 중)은 장애로 세지 않습니다.

### 만든 것 (M2.1) — 친구 움직임 보간

친구 피드백 "별로 부드럽지 않다"의 원인과 고친 것:

| 원인 | 고친 것 |
| --- | --- |
| 그리는 쪽이 마지막 점을 향해 고정 속도로 걸어가서, 다음 점 전에 도착해 멈췄다가 다시 걸음 | `app/lounge-friend-motion.ts`: 친구마다 샘플 버퍼, "지금 − 지연" 시점을 두 샘플 사이에서 보간. 걷기 동작·방향은 보간한 구간 속도에서 정함 |
| 받은 시각 기준이라 네트워크 흔들림이 그대로 보임 | 보낸 쪽 시각(`at`)을 받아 친구별 최소 시차로 이 창의 시계에 옮김(흔들림이 샘플 간격에 안 섞임) |
| 보내는 쪽이 이전 답을 받아야 다음 위치를 보냄(실제 간격 = max(220, 왕복)) | 소켓은 160ms마다, 답을 기다리지 않고 최대 4개까지. 행동 줄·위치 줄 규칙(M0)과 영수증은 그대로 |
| 받는 쪽 50ms 묶음 | 위치는 곧바로 보간 버퍼로. 묶음은 방의 친구 목록(누가 어디 있나)에만 120ms로 남김 |

- **지연**: 시각이 있는 샘플은 `간격 + 늦음 평균 + 2×늦음 편차 + 30ms`(120~1100ms). 측정에서 280~330ms. 늘릴 때는 재생이 0.7배까지 느려지고, 줄일 때는 1.1배까지 빨라집니다(되감지 않음).
- **버퍼가 비면** 200ms까지 같은 속도로 외삽하고, 200ms 동안 서서히 멈춥니다. 그래도 아무것도 안 오면 마지막 샘플로 미끄러져 돌아갑니다. 멈춘 자리 샘플(`still`)을 받으면 외삽하지 않습니다(멈출 때 지나쳐 갔다 돌아오는 일이 없음).
- **멀면 즉시 옮김**: 장면마다 기준(지역 8, 마을 12, 실내 30, 방 3.5 장면 단위).
- **HTTP로 붙은 친구**(시각 없음, 500ms + 왕복마다): 간격의 0.6만큼 늦게 재생하고 나머지는 짧은 외삽으로 메웁니다. 샘플 평균 간격이 1초를 넘으면(2초 힌트·8초 읽기) 예전처럼 최신 점을 따라갑니다.
- **장면**: 마을(`lounge-village.tsx`), 바깥 지역(`lounge-area-3d.tsx`), 실내(`lounge-interior-3d.tsx`, 의자로 가는 친구는 예전처럼), 방(`lounge-bedroom-3d.tsx`)이 같은 모듈을 씁니다. 각 장면은 멈출 때 `onMove(x, y, still=true)`를 한 번 보냅니다.
- **옛 서버(Supabase)**: 보간은 그대로 적용됩니다(시각 없는 샘플). 보내는 쪽은 HTTP라 바뀌지 않습니다.
- **파일**: `app/lounge-friend-motion.ts`(보간), `app/lounge-netdebug.ts`·`app/lounge/NetDebug.tsx`(숨은 표시), `app/lounge-cloud-room.ts`(보내기·받기), `app/lounge-village-socket.ts`(봉투 `mv`, ping), `server/src/core.ts`(`moveMeta`, `pos`의 `at`·`still`·`seq`, 인증 확인 묶기, `usage.where`), `server/src/village.ts`·`village-where.ts`·`worker.ts`(위치 알아내기), 장면 4개, `scripts/measure-friend-motion.mjs`. 테스트: `tests/lounge-friend-motion.test.mjs`(7), `tests/server-m2.test.mjs`(M2.1 4개 추가, 소켓 CloudRoom 테스트 갱신).
- **서버 위치**: `/health`는 Worker를 돌린 데이터센터(`colo`)를 줍니다. `/health?where=1`은 DO에 한 번 물어 DO 안에서 `https://www.cloudflare.com/cdn-cgi/trace`를 불러 읽은 `colo`·`loc`(국가)·`asia`(한국·일본·APAC 여부)도 줍니다(DO 수명 동안 캐시, DO 요청 1개). 인증된 `{op:'usage'}`에도 `where`로 들어갑니다.

#### DO가 아시아 밖에 있을 때 고치는 법 (아직 옮기지 않음)

1. `https://bumtadew-village.junlee122.workers.dev/health?where=1`을 엽니다. `village.asia`가 `false`(예: `colo: IAD`, `loc: US`)면 옮길 대상입니다. `colo`는 Worker 쪽, `village.colo`는 DO 쪽입니다.
2. `locationHint`는 **처음 만들 때만** 쓰입니다. 같은 이름(`VILLAGE_NAME`)으로는 옮겨지지 않습니다.
3. 점검 모드(M0)를 켜고, flush가 끝났는지(`usage`의 마지막 alarm 뒤 저장) 확인합니다. world 줄은 Supabase에 있으므로 DO 안의 데이터는 위치·무드 시계·스냅숏·사용량 카운터뿐입니다.
4. `server/src/worker.ts`의 `VILLAGE_NAME`을 새 이름(예: `bumtadew-village-apne`)으로 바꾸고, 지원되면 `LOCATION_HINT`를 `'apac-ne'`로(workers-types가 모르면 `'apac'` 유지) 바꿔 배포합니다.
5. **첫 요청을 한국에서** 보냅니다(`/health?where=1`을 한국에서 열기). 새 DO는 Supabase 줄을 읽고 R+1을 씁니다(6절 "깨어날 때"). 다시 `where`를 보고 `asia: true`인지 확인합니다.
6. 옛 DO는 소켓이 없으면 내려가고, 다시 불리지 않으므로 셈도 없습니다. 오늘 사용량 카운터는 0부터 다시 셉니다.
7. 점검 모드를 끕니다. 잃는 것: 마지막 flush 뒤의 위치·무드 시계(옛 서버 비상 전환과 같음).

### 숨은 네트워크 표시

- 주소에 `?netdebug=1`을 붙이면 이 브라우저에 기억되고(`localStorage` `bumtadew-netdebug`), 화면 왼쪽 아래에 4줄이 나옵니다. `?netdebug=0`으로 끕니다.
  - 연결: 소켓 (CF) / CF HTTP / 옛 서버 (Supabase) / 끊김
  - 왕복: 소켓이면 2초마다 `ping`–`pong` 중간값. 아니면 요청→답 시간 중간값(서버 처리 포함, "(요청)"·"(HTTP)" 표시)
  - 친구 위치: 소켓으로 받은 친구 위치 수/초(최근 3초, 모든 친구 합)
  - 보간 지연: 지금 그리는 친구들의 평균(여럿이면 최대도), 따라가기 중인 친구 수

### 숨은 서버 선택

- localStorage `bumtadew-server`
  - `'cf'`면 `CF_SERVER_URL`(`https://bumtadew-village.junlee122.workers.dev`)을 씁니다.
  - `https://….workers.dev`나 `http://localhost:포트`를 직접 넣어도 됩니다.
- URL `?server=cf|<주소>|off`로도 바꿉니다. 값은 localStorage에 남고, `off`는 지웁니다.
- 위 두 가지 말고는 늘 Supabase를 씁니다. `hohyeon-auth`는 늘 Supabase입니다.

### vars와 비밀

- 공개 vars: `SUPABASE_URL`, `SUPABASE_ANON_KEY`(클라이언트에 이미 있는 publishable key), `VOLATILE_HINT_MS`, `WORLD_REFRESH_MS`, `AUTH_CACHE_MS`
- 비밀: `SUPABASE_SERVICE_ROLE_KEY`(필수), `HH_IP_SALT`(선택, M1 코드는 아직 쓰지 않음). 워크플로가 stdin으로 `wrangler secret put` 합니다.

## 7. 다음 단계

### M2 — WebSocket과 위치 실시간 (완료, 6절 "만든 것 (M2)")

계획과 달라진 점:

- 위치는 묶지 않고 받는 즉시 보냅니다. 클라이언트가 220ms마다만 보내므로 이미 묶인 셈이고, 서버 타이머가 없어야 잠들 수 있습니다.
- lease `seen`은 서버가 따로 갱신하지 않습니다. 45초 안전 확인 읽기가 갱신합니다(`SEEN_REFRESH_MS` 40초). 서버가 갱신하려면 alarm으로 깨어나야 해서 오히려 비쌉니다.
- 토큰 재검증은 world 명령의 인증 캐시(60초)가 그대로 합니다. 클라이언트는 토큰이 바뀔 때만 `{t:'auth'}`를 보냅니다.

### M3 — 전환

1. 점검 모드를 켭니다(M0). 새 요청은 막고, 읽기만 허용합니다.
2. 수동 백업: 04:00 백업과 같은 `hohyeon.world_backup`에 한 벌 더 둡니다.
3. CF 서버를 배포하고 확인합니다. `?server=cf`로 2~3명이 시험합니다. 이 기간에는 `WORLD_REFRESH_MS=30000`입니다.
4. 데스크톱 앱과 웹의 기본 주소를 CF로 바꿉니다(`CF_SERVER_URL` 기본값).
5. 점검 모드를 끕니다.
6. **비상 시 자동 되돌림**: 클라이언트가 CF에서 연결 실패, 1027(한도 초과), 5xx를 연속 N번 받으면 그 세션 동안 Supabase 주소로 돌아갑니다. 두 서버가 같은 줄에 CAS로 쓰므로 안전합니다.
   - 단, 한쪽에 몰리도록 서버 선택은 세션 단위로 고정합니다.

### M4 — 사용량 알림, DB 밖 백업

- 매일 사용량을 Cloudflare GraphQL Analytics(또는 DO 카운터)로 모읍니다. 70%를 넘으면 알림을 보냅니다(GitHub 이슈나 디스코드 웹훅).
- DB 밖 백업: Cron Trigger(무료)로 하루 1번 world 줄을 R2(무료 10GB)에 날짜별로 저장합니다.
  - R2를 쓸 수 없으면 GitHub Actions가 Supabase에서 받아 비공개 아티팩트로 둡니다.

### M2.1 — 친구 움직임 보간 (완료, 6절 "만든 것 (M2.1)")

측정: `CHROMIUM_PATH=… node --experimental-strip-types scripts/measure-friend-motion.mjs [초]`. 가짜 Supabase + `wrangler dev`, Chromium 두 창, 소켓 메시지마다 한쪽 지연 base ± jitter(순서 유지). A가 원을 걷고(5.2 단위/초) B가 매 프레임(약 16ms) 그린 위치를 기록합니다. 처음 3초는 뺍니다. 보내기·받기는 클라이언트의 시간 규칙을 그대로 옮긴 것이고, 게임 화면 전체는 아닙니다(실제 로그인이 필요해서).

30초 걷기, 2026-12 로컬(`wrangler dev`) 측정:

| 왕복 지연 | 방식 | 멈춤 | 속도 변동(sd/평균) | 평균 속도 | 늦음 평균 / p95 (ms) | 보간 지연(ms) | 보냄/초 | 받음/초 | 버린 위치 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80±40ms | 전(M2) | 82 | 0.468 | 5.20 | 434 / 505 | — | 4.5 | 4.5 | 0 |
| 80±40ms | 후(M2.1) | 0 | 0.106 | 5.22 | 408 / 462 | 287 | 6.1 | 6.1 | 0 |
| 200±80ms | 전(M2) | 75 | 0.518 | 5.19 | 570 / 655 | — | 4.3 | 4.2 | 0 |
| 200±80ms | 후(M2.1) | 0 | 0.142 | 5.21 | 544 / 603 | 321 | 6.2 | 6.1 | 0 |
| 80±40ms | HTTP 친구 · 전 | 45 | 0.789 | 5.18 | 689 / 835 | — | 1.7 | 1.7 | 0 |
| 80±40ms | HTTP 친구 · 후 | 0 | 0.169 | 5.29 | 587 / 667 | 414 | 1.7 | 1.7 | 0 |

- 같은 조건을 여러 번 돌리면 "후"의 속도 변동은 0.09~0.14 사이에서 흔들립니다(로컬 서버의 60초 인증 갱신 등). 멈춤은 매번 0이었습니다.

- 멈춤: 프레임 속도가 걷기 속도의 10% 아래로 떨어진 횟수. 늦음: 그려진 자리에 실제 친구가 있던 때가 얼마 전인지(보내는 쪽 샘플 간격 포함).
- 목표(멈춤 0, 속도 변동 1/3 이하)를 모든 조건에서 넘었습니다(0.23배, 0.27배, HTTP 친구 0.21배).
- HTTP로 붙은 친구도 나빠지지 않았습니다: 멈춤 45→0, 늦음 689→587ms.
- 측정 중 찾은 서버 문제: 60초 인증 캐시가 끝나는 순간 소켓 메시지마다 따로 토큰을 확인해서, 끝나는 순서가 바뀌면 앞선 위치가 409로 버려졌습니다. 같은 토큰의 확인을 하나로 묶어 도착 순서대로 이어 가게 했습니다(`VillageCore.member`, 테스트 있음). 늦음도 줄었습니다(보내는 간격이 왕복에 묶이지 않아서).

## 8. 남은 위험

1. **HTTP로만 붙으면 사용량이 한도에 닿을 수 있습니다**(5절). 소켓이 안 되는 환경(회사망 등)에서는 HTTP 8초 확인으로 돌아가므로, 그런 사람이 많으면 M1 수준으로 늘어납니다.
2. **HTTP로 붙은 사람에게는 이동이 늦게 보입니다**(힌트 2초에 1번). 소켓으로 붙은 사람끼리는 즉시입니다.
3. **DO가 죽으면**(동면이 아닌 배포·사고) 마지막 스냅숏·저장 뒤의 위치, lease 갱신, 무드 시계, 이동 영수증을 잃습니다. 돈과 물건은 잃지 않습니다.
4. **같이 쓰는 동안** CF가 옛 서버의 쓰기를 늦게 볼 수 있습니다(`WORLD_REFRESH_MS`로 묶음).
5. **세션 철회가 world 명령에서 최대 60초 늦게** 반영됩니다(인증 캐시).
6. **스냅숏 없이 깨어날 때(처음, 배포 뒤 10분 넘게 비었을 때) world 줄을 1번 씁니다**(revision 올리기). 04:00 백업과 기록 테이블에 변화 없는 revision이 하나 남습니다. 동면 뒤에는 쓰지 않습니다(13번).
7. **`locationHint`는 첫 생성 때만** 쓰입니다. 위치가 나쁘면 DO 이름을 바꿔 새로 만들어야 합니다.
8. **묶음 1.34MB(gzip).** 게임 데이터가 계속 늘면 무료 한도 3MB에 가까워집니다.
9. **하루 초기화 시각이 09:00 KST**라서 밤 시간대가 한 "하루"에 몰립니다.
10. **revision이 소수가 됩니다.** 클라이언트는 비교만 해서 괜찮습니다. 다만 revision을 정수로 가정하는 새 코드가 생기면 안 됩니다.
11. **소켓 서버 쪽 토큰이 낡을 수 있습니다.** 클라이언트는 401을 받으면 HTTP로 다시 판정받으므로 잘못된 로그아웃은 없지만, 그 요청은 한 번 더 걸립니다.
12. **밀어준 보기는 전체 읽기 답입니다.** 친구가 많고 저장되는 변화가 잦으면(탁자 게임) 소켓마다 읽기 1번씩 서버 CPU를 씁니다. 40ms로 모아서 줄였습니다.
13. **동면 뒤 깨어날 때 revision이 0.101씩 뜁니다.** 약 9번 깨어나면 Supabase에 1번 씁니다.
14. **두 브라우저 확인은 로컬 소켓까지입니다.** 실제 로그인(Supabase 인증)을 쓰는 게임 화면 두 개로는 확인하지 않았습니다. 실서비스 계정·데이터를 쓰지 않기 위해서입니다. M3 전에 `?server=cf`로 2~3명이 실제로 확인해야 합니다.
15. **배포하면 모든 소켓이 끊깁니다.** 클라이언트는 1초 뒤 다시 붙고, 그동안 HTTP로 이어 갑니다.
16. **M2.1 측정은 로컬 재현입니다.** 실제 게임 화면 두 개(실제 로그인)로 재지 않았습니다. 실제 서버가 멀면(DO가 미국 등) 늦음이 더 커지지만, 보간 지연은 늦음 편차에 맞춰 늘어나므로 멈춤은 생기지 않아야 합니다. `?netdebug=1`로 친구들 화면에서 확인해야 합니다.
17. **위치가 약 40% 많아졌습니다**(5절). 최악 28%로 기준 30% 안이지만 여유가 적습니다. 간격을 더 줄이지 마세요.
18. **보낸 쪽 시계를 믿습니다.** 시각은 그 친구의 샘플 간격에만 쓰이고(최소 시차로 내 시계에 옮김), 판정·저장에는 쓰이지 않습니다. 이상한 값은 서버가 버립니다(0 이상 1e12 미만 숫자만).
19. **멈춤 표시를 못 받으면**(옛 클라이언트, HTTP 친구, 방 장면에서 마지막 샘플과 같은 자리) 최대 약 0.3초 거리만큼 지나쳤다가 0.4초에 걸쳐 돌아옵니다.
20. **DO 위치를 아직 모릅니다.** 배포 뒤 `/health?where=1`로 확인하고, 아시아 밖이면 6절 절차로 옮깁니다(데이터 이전 필요, 이번에는 옮기지 않음).

## 9. 사용자가 할 일

1. Cloudflare 계정을 만듭니다(무료). Workers & Pages를 켜고 workers.dev 하위 도메인을 정합니다.
2. API 토큰을 만듭니다. 템플릿은 "Edit Cloudflare Workers"이고, 계정 하나로 범위를 좁힙니다.
3. GitHub 저장소 Settings → Secrets and variables → Actions에 **비밀 3개**를 넣습니다.
   - `CLOUDFLARE_API_TOKEN`
   - `CLOUDFLARE_ACCOUNT_ID`(대시보드 오른쪽의 Account ID)
   - `SUPABASE_SERVICE_ROLE_KEY`(Supabase → Project Settings → API의 service_role 키)
   - (선택) `HH_IP_SALT`
4. 비밀이 들어가고 main에 `server/**`가 바뀌면(또는 Actions에서 "Deploy Worker"를 직접 실행하면) 배포됩니다.
5. 배포된 주소(`https://bumtadew-village.<하위도메인>.workers.dev`)를 알려 주세요. `CF_SERVER_URL`에 넣겠습니다.
