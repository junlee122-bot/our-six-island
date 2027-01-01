# 범타듀밸리2 · 모시모시 섬

친구들끼리 노는 비상업 게임 **범타듀밸리2**의 저장소입니다. 게임은 아직 작업 브랜치에서 만들고 있고, `main`에는 작별 화면과 공용 도구 설정만 있습니다.

## 범타듀 밸리(1편)

웹 게임 범타듀 밸리는 **2027-01-01에 문을 닫았습니다.** [게임이 있던 주소](https://junlee122-bot.github.io/our-six-island/)에는 "범타듀밸리2에서 만나요" 한 화면만 남습니다.

소스, 그림, 작업 기록은 비공개 보관 저장소 `bumtadew-valley-1`로 모두 옮겼습니다. 고치거나 되살릴 때는 거기서 합니다.

## `main`에 있는 것

| 어디 | 무엇 |
| --- | --- |
| `farewell/site/` | 작별 화면. 글자를 바꾸려면 `farewell/draw.py`. 바꿔서 `main`에 올리면 주소에 바로 나옵니다 |
| `farewell/worker/`, `farewell/functions/` | 1편 서버가 있던 자리에서 "문을 닫았어요"만 답합니다. 자리를 모두 없애면 지워도 됩니다 |
| `handover/` | 1편과 2편의 설계 문서 |
| `app/`, `public/` | 1편에서 온 파일 가운데 **2편 도구가 읽는 것만** 남겼습니다. 아래 표를 보고, 지우기 전에 도구부터 고칩니다 |
| `ASSETS.md`, `licenses/` | 그림과 글꼴의 출처, 라이선스 |
| `package.json`, `tsconfig.json` | 2편 도구와 서버가 쓰는 묶음과 설정. 1편에서 쓰던 이름이 남아 있습니다 |

| 1편에서 남긴 파일 | 읽는 도구 |
| --- | --- |
| `app/lounge-liarsbar.ts`, `app/lounge-sha256.ts` | `godot-forge/cards/trace.mjs` (허풍 카드 규칙의 기준) |
| `app/ui/fonts/` 네 개 | `godot-forge/brand/forge.mjs` (설치 화면 글꼴) |
| `public/assets/lounge/`의 초상과 `_originals/` | `godot-forge/people/portraits.mjs` |
| `public/assets/lounge/chibi/` | 새 주민을 만들 때 보는 예전 그림 |
| `public/assets/lounge/npc-gabung-portrait.webp` | `prototype/` |

```bash
npm ci
npm test     # 작별 화면과 닫힌 서버의 대답
```
