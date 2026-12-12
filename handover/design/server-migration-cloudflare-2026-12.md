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

### M2(WebSocket) 이후

- 이동·행동·읽기가 WebSocket 받은 메시지가 되고, 20:1로 셉니다. 서버가 보내는 갱신은 무료입니다.
- 1명·1시간 받은 메시지 ≈ 2,200개 → 요청 약 110개
- 24인·시간 ≈ **2,700 DO 요청**
- Worker 요청(연결, 재연결, 프로필, 저장) ≈ 수백 번

### 실행 시간(GB-s)

- 누군가 접속해 있는 동안 DO가 살아 있습니다.
- 접속이 하루에 넓게 퍼져 12시간이라고 하면 43,200초 × 0.125GB = **5,400 GB-s**(한도 13,000)입니다.
- 24시간 내내라도 10,800 GB-s입니다.
- M2에서 Hibernation API를 쓰면 조용한 시간에는 셈이 멈춥니다.

### 행 쓰기

- 사용량 카운터: 50건마다 1행, 하루 최대 2천 행
- flush alarm: 2분에 1번 이하라 하루 최대 수백 행
- 합쳐도 한도 100,000의 몇 % 수준입니다.

### Supabase 쪽

- world 줄 읽기는 깨어날 때와 충돌 때만 합니다. 지금은 요청마다 읽습니다.
- 저장은 저장할 변화가 있을 때만 하고, 이동 때문에 쓰는 일은 사라집니다.
- 줄을 CF로 내려받는 egress는 깨어날 때마다 160KB 남짓입니다.

### 계측

- DO가 하루(UTC) 요청 수를 세어 저장소에 둡니다.
- 5만, 7만, 9만에서 `usage_threshold` 경고 로그를 남깁니다.
- 인증된 `{op:'usage'}`로 볼 수 있습니다.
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

### 숨은 서버 선택

- localStorage `bumtadew-server`
  - `'cf'`면 `CF_SERVER_URL`을 씁니다. 지금은 비어 있으며, 첫 배포 뒤 workers.dev 주소를 넣습니다.
  - `https://….workers.dev`나 `http://localhost:포트`를 직접 넣어도 됩니다.
- URL `?server=cf|<주소>|off`로도 바꿉니다. 값은 localStorage에 남고, `off`는 지웁니다.
- 위 두 가지 말고는 늘 Supabase를 씁니다. `hohyeon-auth`는 늘 Supabase입니다.

### vars와 비밀

- 공개 vars: `SUPABASE_URL`, `SUPABASE_ANON_KEY`(클라이언트에 이미 있는 publishable key), `VOLATILE_HINT_MS`, `WORLD_REFRESH_MS`, `AUTH_CACHE_MS`
- 비밀: `SUPABASE_SERVICE_ROLE_KEY`(필수), `HH_IP_SALT`(선택, M1 코드는 아직 쓰지 않음). 워크플로가 stdin으로 `wrangler secret put` 합니다.

## 7. 다음 단계

### M2 — WebSocket과 위치 실시간

- `Village`에 `ctx.acceptWebSocket()`(Hibernation API)을 씁니다. 연결마다 회원(uid, actor)을 `serializeAttachment`에 둡니다.
- `webSocketMessage`는 지금 HTTP 본문과 같은 `{op:'world', command}`를 받아 `VillageCore`의 같은 잠금·판정을 거칩니다. 응답은 그 소켓으로 보냅니다.
- 다른 친구에게는 Realtime 힌트 대신 방 상태 갱신을 밀어줍니다. 친구마다 가린 보기를 보내야 해서 연결마다 view를 계산합니다.
- 이동은 메모리 전용 경로 그대로입니다. 위치 브로드캐스트는 100~200ms로 묶습니다.
- 클라이언트: `lounge-cloud-room.ts`의 전송 계층을 HTTP/WS 둘 다 되게 합니다. WS가 끊기면 HTTP로 돌아갑니다.
- lease `seen`은 소켓이 열려 있는 동안 서버가 갱신합니다.
- 토큰 재검증: 소켓을 연 뒤 10분마다, 또는 토큰을 갱신할 때 클라이언트가 새 토큰을 보냅니다.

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

## 8. 남은 위험

1. **M1 HTTP만으로는 사용량이 한도에 닿을 수 있습니다**(5절). 전환은 M2 뒤에 합니다.
2. **이동이 다른 친구에게 늦게 보입니다.** M1에서는 이동 힌트를 2초에 1번으로 묶었습니다(`VOLATILE_HINT_MS`로 조정).
3. **DO가 죽으면** 마지막 저장·flush 뒤의 위치, lease 갱신, 무드 시계, 이동 영수증을 잃습니다. 돈과 물건은 잃지 않습니다.
4. **같이 쓰는 동안** CF가 옛 서버의 쓰기를 늦게 볼 수 있습니다(`WORLD_REFRESH_MS`로 묶음).
5. **세션 철회가 world 명령에서 최대 60초 늦게** 반영됩니다(인증 캐시).
6. **깨어날 때마다 world 줄을 1번 씁니다**(revision 올리기). 04:00 백업과 기록 테이블에 변화 없는 revision이 하나 남습니다.
7. **`locationHint`는 첫 생성 때만** 쓰입니다. 위치가 나쁘면 DO 이름을 바꿔 새로 만들어야 합니다.
8. **묶음 1.34MB(gzip).** 게임 데이터가 계속 늘면 무료 한도 3MB에 가까워집니다.
9. **하루 초기화 시각이 09:00 KST**라서 밤 시간대가 한 "하루"에 몰립니다.
10. **revision이 소수가 됩니다.** 클라이언트는 비교만 해서 괜찮습니다. 다만 revision을 정수로 가정하는 새 코드가 생기면 안 됩니다.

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
