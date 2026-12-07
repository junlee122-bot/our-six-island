// 전설 사냥 사슬의 새 물 전설 (낚시 대확장 FX7 · D2 · D4, FX6 A3 소문 → 흔적 → 결전).
// The three legends of the new waters, told by the residents who would know:
//   노을 청새치  여섯섬 바다 (summer sunset)    샹크스 · 미스 포츈 (they sailed there)
//   산호 여왕    여섯섬 바다 (rainy autumn morning) 닐라 (the water dancer)
//   수정 용고기  광산 18층 지하호수 (winter night) 오른 · 볼리바스 (the forge, the bear cave)
// Spread into LEGEND_STORIES (lounge-fish-legend-data.ts) with one line.
// Pure data: types only.
import type { LegendStory } from './lounge-fish-legend-data.ts';

export const FX7_LEGEND_STORIES: readonly LegendStory[] = [
  {
    fish: 'sunsetmarlin',
    tier: 3,
    npcs: ['captain', 'rose'],
    bait: 'bait-shrimp',
    clue: '맑은 여름날 해 질 녘, 여섯섬 바다가 붉게 물들 때 노을빛 청새치가 뛰어오른대요.',
    sign: '붉은 물결 사이로 창 같은 주둥이가 노을을 찌르듯 솟았다 사라졌어요.',
    turn: { behaviour: 'dart', difficulty: 96 },
    talks: {
      captain: {
        open: ['여섯섬 뱃길 알지? 거기 노을은 바다까지 빨갛게 물든다.', '그 노을 속에서 창을 든 녀석이 뛰는 걸 봤지. 청새치다!'],
        replies: [
          { say: '그 청새치, 제가 잡을게요', tier: 'great', answer: ['하하! 좋다! 맑은 여름날 해 질 녘이다.', '낚싯대는 제일 튼튼한 걸로. 5단계쯤은 돼야 버틴다.'] },
          { say: '술 마시고 본 거 아니에요?', tier: 'meh', answer: '그날은 진짜 맨정신이었다! 여름 노을 여섯섬, 가 보면 안다.' },
        ],
      },
      rose: {
        open: ['여섯섬 노을 아래서 내 배 돛을 뚫고 지나간 놈이 있었지.', '청새치. 주둥이가 창이야. 그 뒤로 돛을 두 번 기웠어.'],
        replies: [
          { say: '복수해 드릴게요', tier: 'great', answer: ['마음에 들어. 맑은 여름날 해 질 녘이야.', '새우 미끼를 써. 그 녀석, 새우에 사족을 못 써.'] },
          { say: '돛은 왜 거기 펼쳤어요?', tier: 'meh', answer: '바다에선 돛을 펴는 게 일이야. 여름 노을 여섯섬, 기억해 둬.' },
        ],
      },
    },
  },
  {
    fish: 'coralqueen',
    tier: 2,
    npcs: ['nilah'],
    bait: 'bait-dough',
    clue: '비 오는 가을 아침, 여섯섬 산호초 한가운데서 왕관 지느러미가 펼쳐진대요.',
    sign: '빗방울 아래 산호 사이로 왕관 같은 지느러미가 천천히 펼쳐졌다 접혔어요.',
    turn: { behaviour: 'mixed', difficulty: 93 },
    talks: {
      nilah: {
        open: ['여섯섬 바다에서 물결 춤 춰 봤어? 산호가 같이 흔들려!', '비 오는 아침엔 산호 여왕이 나와서 같이 춤춘대! 나 진짜 봤어!'],
        replies: [
          { say: '그 여왕이랑 저도 춤출래요', tier: 'great', answer: ['좋아, 그 기세야! 비 오는 가을 아침이야!', '떡밥을 살살 흔들어 봐. 여왕은 느긋한 걸 좋아해!'] },
          { say: '물고기가 춤을 춰요?', tier: 'good', answer: '물에 사는 건 다 춤춰! 비 오는 가을 아침 여섯섬, 직접 봐!' },
        ],
      },
    },
  },
  {
    fish: 'crystaldragon',
    tier: 2,
    npcs: ['ornn', 'volibas'],
    bait: 'bait-glow',
    clue: '겨울 깊은 밤, 광산 18층 지하호수에 수정 지느러미를 단 용고기가 떠오른대요.',
    sign: '등불 그림자 너머로 수정 비늘이 반짝, 호수 바닥까지 빛줄기를 남겼어요.',
    turn: { behaviour: 'sink', difficulty: 94 },
    talks: {
      ornn: {
        open: ['광산 18층. 호수가 있다. 물이 쇠보다 차다.', '겨울밤에 수정 비늘이 떴다. 망치를 놓고 한참 봤지. 흠.'],
        replies: [
          { say: '그 물고기, 낚아 볼게요', tier: 'great', answer: ['좋다. 겨울, 한밤중이다.', '빛나는 미끼를 써라. 그놈은 빛을 따른다.'] },
          { say: '물고기도 대장간 손님이에요?', tier: 'meh', answer: '아니다. …그래도 비늘은 탐난다. 겨울 한밤 18층이다.' },
        ],
      },
      volibas: {
        open: ['곰 동굴 아래 깊은 호수! 순찰 중에 수상한 빛을 목격했다!', '수정으로 된 용이다! 콧수염이 쭈뼛 섰다. 사실 무서웠다.'],
        replies: [
          { say: '제가 수사해 올게요', tier: 'great', answer: ['훌륭한 시민이다! 겨울 한밤중, 광산 18층이다.', '빛을 좋아하는 녀석이다. 반딧불 미끼를 챙겨라!'] },
          { say: '경찰이 무서워해도 돼요?', tier: 'good', answer: '용감한 자도 무서워할 줄 안다! …겨울 한밤 18층 호수, 부탁한다.' },
        ],
      },
    },
  },
];
