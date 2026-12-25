# 광장 시안 (고도 4.8)

웹 시안(`prototype/diorama`)과 같은 모형을 고도에서 다시 그려 비교하는 시안이에요. 게임에는 연결돼 있지 않아요.

1. 모형 내보내기: `node prototype/diorama/export.mjs <chromium 경로>` → `prototype/godot/data`
2. 대화 그림: `public/assets/lounge/npc-gabung-portrait.webp`를 `data/portrait.webp`로 복사
3. 글꼴(둘 다 OFL): Google Fonts의 Yeon Sung, Gothic A1 Bold를 `fonts/YeonSung.ttf`, `fonts/GothicA1-Bold.ttf`로 저장
4. `godot --path prototype/godot --import` 후 실행하거나 `--export-release Windows`로 묶기

시험용 화면 찍기: `godot --path prototype/godot -- 작업목록.json` (`probe.gd` 참고)
