# 범타듀밸리2 현황판

기능별로 된 것, 일부만 된 것, 추가할 것을 보여 주는 한 장짜리 페이지.

- `board.json`: 사람이 읽고 적는 기능 설명. `reviewed`는 설명을 맞춰 본 마지막 커밋이다.
- `scan.py`: 게임 브랜치의 받아 온 커밋에서 숫자, 파일별 최근 변경을 세어 `live.json`을 쓴다.
- `index.html`: 두 파일을 읽어 그린다. 상태(됨, 남은 것 있음, 일부, 아직)는 적힌 항목에서 저절로 정해진다.
- 항목 앞의 `*`는 새 섬 서버를 올려야 친구들이 함께 볼 수 있다는 표시다.

```bash
git fetch origin claude/dreamy-einstein-x142a5
```

```bash
python3 tools/status-board/scan.py
```

새 커밋을 읽고 설명을 고쳤으면 `reviewed`를 그 커밋으로 바꾸고 다시 센다.
