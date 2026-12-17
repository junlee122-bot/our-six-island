// 발키리 — 나무결 가구점 목수. 지금 대사(app/lounge-npc-lines-carpenter.ts,
// -love-, -extra-, -companion-lines-) 말투 그대로: 경상도 사투리 섞인 반말,
// "누나야", 띄어 쓴 강조("이. 결. 봐. 라."), ㄴㄴ, "헐리 가요", "어디
// 안전이라고", "감히 ~단 말이고 지금", "칭찬 아이다", 얼굴 빨간 건 "톱밥
// 먼지". 단단한 나무·도끼(연장)·매운 것을 좋아하고 꽃다발·달달한 차는 싫다.
// 말 거는 사람이 언니 동생일 수도 있어 플레이어를 한남이라 부르지 않고,
// "이 마을 한남들"만 놀린다. 장이 갈수록 츤데레가 누그러진다.
import type { NpcTalkBook } from './types.ts';

export const CARPENTER_TALK: NpcTalkBook = {
  npc: 'carpenter',
  memories: {
    'lv-our-vows': '반지를 끼워 준 손의 온기를 기억해요',
    "lv-d1-a": "발키리와 어깨가 닿는 벤치에 오래 앉아 있었어요",
    "lv-d1-b": "발키리가 붉어진 얼굴을 내 탓이라고 솔직히 말했어요",
    "lv-d1-c": "데이트 날에는 둘 다 일을 쉬기로 했어요",
    "lv-d2-a": "완벽한 가구보다 만든 마음이 먼저 보인다고 했어요",
    "lv-d2-b": "새 의자에 나란히 앉아 완성을 확인하기로 했어요",
    "lv-d2-c": "발키리가 칭찬을 고치려 하지 않고 받아 줬어요",
    "lv-e1-a": "혼수 식탁을 둘에게 편한 높이로 맞추기로 했어요",
    "lv-e1-b": "함께 쓸 식탁의 나무 색을 고르기로 했어요",
    "lv-e1-c": "혼수를 다 채우려 서두르지 않기로 했어요",
    "lv-e2-a": "발키리의 서약을 처음으로 함께 들어 봤어요",
    "lv-e2-b": "서약을 꾸미기보다 평소 말투로 하기로 했어요",
    "lv-e2-c": "긴 서약보다 지킬 수 있는 짧은 말을 고르기로 했어요",
    "lv-m1-a": "귀가한 나를 기다리던 발키리가 장갑을 벗고 손을 잡았어요",
    "lv-m1-b": "발키리가 매일 돌아와도 새로 반갑다고 말했어요",
    "lv-m1-c": "미룬 대화는 잊지 않고 다시 묻기로 했어요",
    "lv-m2-a": "빈 선반을 일상의 작은 기념물로 채우기로 했어요",
    "lv-m2-b": "비워 둔 선반도 집의 일부로 아끼기로 했어요",
    "lv-m2-c": "선반은 둘이 함께 고르는 날까지 남겨 두기로 했어요",
    "lv-c1-a": "일을 쉬고 만날 날을 따로 남겨 두기로 했어요",
    "lv-c1-b": "함께 본 노을을 발키리가 나무 색으로 기억했어요",
    "lv-c1-c": "각자 쉬는 날에도 끼니를 챙기기로 했어요",
    "lv-c2-a": "둘에게 맞춘 식탁처럼 다른 일도 함께 정하기로 했어요",
    "lv-c2-b": "새 식탁에서 첫 식사를 함께 나누기로 했어요",
    "lv-c2-c": "완성한 식탁에 나란히 앉아 쉬었어요",
    'hardwood-fan': '단단한 참나무가 좋다고 했어요',
    'soft-wood': '가볍고 무른 나무가 좋다고 했어요',
    'axe-tool': '도끼는 장식이 아니라 연장이라고 맞장구쳤어요',
    'spicy-pal': '매운 거 잘 먹는다고 했어요',
    'no-bouquet': '꽃다발보다 화분이 낫다고 했어요',
    'fair-price': '흥정 안 하고 정가로 사겠다고 했어요',
    'fix-it': '부서진 건 고쳐 쓴다고 했어요',
    'termite-lore': '흰개미가 제일 무섭다는 얘기를 들었어요',
    'viral-help': '가구점 소문을 내 주겠다고 했어요',
    'firewood-lesson': '장작 패는 법을 배우고 싶다고 했어요',
    'signature': '가구 밑에 이름을 새기는 이유를 들었어요',
    'chair-dream': '마을 의자를 다 짜겠다는 꿈을 응원했어요',
    'measured': '의자 높이 맞춘다고 키를 재 줬어요',
    'woods-morning': '아침 숲에서 나무 시찰을 같이 했어요',
    'first-carve': '단단한 나무로 숟가락을 깎아 받았어요',
    'spicy-night': '매운탕을 같이 먹으며 땀을 뺐어요',
    'chair-promise': '이름 새긴 의자에 앉아 보기로 했어요',
    'taste-heard': '내 취향을 기억해 줬어요',
    'outing-heard': '같이 나무 시찰 다닌 날을 이야기했어요',
    'bday-heard': '생일 선물로 뭘 짜 줄지 물어봤어요',
    'date-heard': '내 방 선반 각이 밤새 생각났대요',
    'clan-past': '옛날엔 성벽을 부쉈고 지금은 짓는다고 들었어요',
    'bitter-tea': '진한 보리차가 좋다고 했어요',
    'kimchi-share': '김장하면 김치 한 통 갖다주기로 했어요',
    'hammer-try': '못 박는 법을 배워 봤어요',
    'orchard-walk': '저녁 과수원은 나뭇결 보러 가는 거래요',
    'candle-tip': '뻑뻑한 서랍엔 양초를 문지른다고 했어요',
    'knot-love': '옹이도 결이라고 했어요',
    'rough-hands': '굳은살 박인 손이 멋있다고 했어요',
    'oak-name': '숲 참나무 이름이 할배라는 걸 들었어요',
  },
  talks: [
    {
      "id": "lv-dating-bench",
      "when": {
        "love": "dating"
      },
      "open": [
        "둘이 앉을 벤치 다 짰다. 니 자리 여기다. 누나야 옆.",
        "조금 좁나. …설계 실수는 아이다. 어깨가 닿을 줄은 알았다."
      ],
      "replies": [
        {
          "say": "이대로 조금 더 앉아 있자",
          "tier": "great",
          "remember": "lv-d1-a",
          "face": "shy",
          "answer": [
            "그래. 나뭇결도 좀 더 봐야 한다.",
            "니 손이 옆에 있으니 결이 하나도 눈에 안 들어오네."
          ]
        },
        {
          "say": "귀까지 빨개졌는데 톱밥이야?",
          "tier": "good",
          "remember": "lv-d1-b",
          "face": "smile",
          "answer": [
            "오늘은 톱밥 핑계 안 댄다. 니 때문에 그렇다.",
            "이렇게 말했으면 좀 천천히 웃어라. 누나야 바쁘다."
          ]
        },
        {
          "say": "오늘은 둘 다 연장 내려놓자",
          "tier": "great",
          "remember": "lv-d1-c",
          "face": "calm",
          "answer": [
            "그래. 만나러 와서 또 일시키면 되겠나.",
            "톱밥 털고 온다. 어디 갈지는 니가 골라라."
          ]
        }
      ]
    },
    {
      "id": "lv-dating-praise",
      "when": {
        "love": "dating"
      },
      "open": [
        "니한테 잘 보이려고 새 의자 계속 고쳤다.",
        "다 짜 놓고 흠집부터 찾는 버릇이 안 고쳐지네."
      ],
      "replies": [
        {
          "say": "흠집보다 만든 마음이 먼저 보여",
          "tier": "great",
          "remember": "lv-d2-a",
          "face": "shy",
          "answer": [
            "마음까지 대패로 밀 수는 없겠제.",
            "이 의자는 니 앞에서 숨 안 참아도 되는 걸로 하자."
          ]
        },
        {
          "say": "같이 앉아서 삐걱거리나 듣자",
          "tier": "good",
          "remember": "lv-d2-b",
          "face": "smile",
          "answer": [
            "실전 검사 하자는 기다? 좋다.",
            "안 삐걱거려도 좀 더 앉아 있어라."
          ]
        },
        {
          "say": "고치는 건 내일 생각하자",
          "tier": "great",
          "remember": "lv-d2-c",
          "face": "calm",
          "answer": [
            "그래. 오늘 칭찬까지 뜯어고치진 말아야지.",
            "고맙다. 이번에는 칭찬 아이다 같은 말 안 한다."
          ]
        }
      ]
    },
    {
      "id": "lv-engaged-table",
      "when": {
        "love": "engaged"
      },
      "open": [
        "혼수 식탁 혼자 짜려 했는데 니 키를 안 물어봤다.",
        "누나야가 다 안다 카는 버릇, 집에까진 들고 가면 안 되제."
      ],
      "replies": [
        {
          "say": "우리 둘이 편한 높이를 찾자",
          "tier": "great",
          "remember": "lv-e1-a",
          "face": "shy",
          "answer": [
            "좋다. 니 팔꿈치 얹어 봐라.",
            "같이 쓰는 거는 같이 재야 맞는 기다."
          ]
        },
        {
          "say": "나는 나무 색을 골라도 돼?",
          "tier": "good",
          "remember": "lv-e1-b",
          "face": "smile",
          "answer": [
            "당연하지. 고집 부리면 옆구리 찔러라.",
            "밝은 거든 짙은 거든 니 밥상이기도 하다."
          ]
        },
        {
          "say": "혼수는 조금 덜 만들어도 돼",
          "tier": "great",
          "remember": "lv-e1-c",
          "face": "calm",
          "answer": [
            "비어 있는 데가 있어도 괜찮겠나.",
            "그래. 살면서 필요한 만큼 같이 채워 보자."
          ]
        }
      ]
    },
    {
      "id": "lv-engaged-vow",
      "when": {
        "love": "engaged"
      },
      "open": [
        "식장에서 할 말을 적었는데 나무 종류만 길게 썼다.",
        "니 얘기 쓰려니 손에 힘이 들어가네."
      ],
      "replies": [
        {
          "say": "지금 내 앞에서 해 볼래?",
          "tier": "great",
          "remember": "lv-e2-a",
          "face": "shy",
          "answer": [
            "잘 들어라. 중간에 웃어도 된다.",
            "니가 힘든 날에는 고치려 들기 전에 옆에 앉겠다."
          ]
        },
        {
          "say": "평소 말투면 충분해",
          "tier": "good",
          "remember": "lv-e2-b",
          "face": "smile",
          "answer": [
            "그라믄 수건 개라 같은 말도 들어간다.",
            "그 뒤에 같이 오래 살고 싶다도 적을 거고."
          ]
        },
        {
          "say": "떨리면 짧게 해도 괜찮아",
          "tier": "great",
          "remember": "lv-e2-c",
          "face": "calm",
          "answer": [
            "그래. 길다고 단단한 말은 아니제.",
            "니 손 잡고 안 잊을 말만 하겠다."
          ]
        }
      ]
    },
    {
      "id": "lv-married-repair",
      "when": {
        "love": "married"
      },
      "open": [
        "문 경첩 고쳤다. 돌아오는 발소리 들려서 문 앞에 서 있었다.",
        "이제 잘 열리는데 니 들어오는 건 왜 이렇게 떨리노."
      ],
      "replies": [
        {
          "say": "기다렸으면 손부터 잡아 줘",
          "tier": "great",
          "remember": "lv-m1-a",
          "face": "shy",
          "answer": [
            "연장부터 놓고. 장갑도 벗고.",
            "됐다. 이제 이 손은 오늘 다른 데 안 빌려준다."
          ]
        },
        {
          "say": "매일 오는데도 기다려?",
          "tier": "good",
          "remember": "lv-m1-b",
          "face": "smile",
          "answer": [
            "매일 와도 니는 새로 반갑다. 됐나.",
            "문 얘기 하다가 말이 너무 많이 나왔네. 안으로 들어와라."
          ]
        },
        {
          "say": "오늘은 쉬고 내일 얘기할래",
          "tier": "great",
          "remember": "lv-m1-c",
          "face": "calm",
          "answer": [
            "알았다. 니 말도 잘 말릴 시간이 필요하겠지.",
            "잊은 척 안 한다. 내일 누나야가 먼저 묻는다."
          ]
        }
      ]
    },
    {
      "id": "lv-married-shelf",
      "when": {
        "love": "married"
      },
      "open": [
        "선반 한 칸 비워 놨다. 아무것도 안 올려도 된다.",
        "다 채워 놓으면 니가 바꿀 자리가 없을 것 같아서."
      ],
      "replies": [
        {
          "say": "오늘 주운 돌부터 둘까",
          "tier": "great",
          "remember": "lv-m2-a",
          "face": "shy",
          "answer": [
            "그 돌 어디서 주웠는데.",
            "평범한 거라도 니 얘기 있으면 그 자리에 맞는다."
          ]
        },
        {
          "say": "그냥 비워 둔 것도 예뻐",
          "tier": "good",
          "remember": "lv-m2-b",
          "face": "smile",
          "answer": [
            "그 말 들으니 손 덜 대고 싶네.",
            "만드는 사람도 안 만드는 연습을 해야 하나 보다."
          ]
        },
        {
          "say": "같이 고를 때까지 기다리자",
          "tier": "great",
          "remember": "lv-m2-c",
          "face": "calm",
          "answer": [
            "좋다. 서두른다고 더 튼튼해지는 건 아니제.",
            "니랑 고르는 날을 기다리는 칸으로 두자."
          ]
        }
      ]
    },
    {
      id: 'wood-pick',
      open: '{me}, 니는 무슨 나무 좋아하노. 대충 말하믄 헐리 가요.',
      replies: [
        { say: '단단한 참나무!', tier: 'great', remember: 'hardwood-fan', answer: ['오. 니 뭘 좀 아네.', '단단한 나무는 깎기 힘들어도 백 년 간다. 칭찬 아이다.'] },
        { say: '가볍고 무른 게 좋아', tier: 'good', remember: 'soft-wood', answer: '소나무 같은 거? 다루기는 편타. 쉽게 상하는 게 흠이지만.' },
        { say: '나무가 다 나무지', tier: 'meh', face: 'calm', answer: '…다리 네 개면 다 의자인 줄 아는 소리 하네. 이. 결. 봐. 라.' },
      ],
    },
    {
      id: 'axe',
      open: '니도 이 도끼 장식인 줄 알았제? 다들 그라더라.',
      replies: [
        { say: '연장이잖아. 딱 보면 알지', tier: 'great', remember: 'axe-tool', answer: ['맞다! 장식 아이다, 연장이다.', '이거 하나로 장롱도 짠다. 니 쪼매 마음에 든다.'] },
        { say: '들어 봐도 돼?', tier: 'good', face: 'think', answer: '무겁다. 손목 나간다. …자루만 잡아 봐라. 자루만.' },
        { say: '좀 무서워', tier: 'meh', face: 'calm', answer: '무서븐 건 흰개미다. 도끼는 착하다. 누나야도 착하다. 아마.' },
      ],
    },
    {
      id: 'spicy',
      open: '{me}, 니 매운 거 잘 묵나? 거짓말하믄 다 티 난다.',
      replies: [
        { say: '매운 거라면 자신 있어', tier: 'great', remember: 'spicy-pal', answer: ['진짜가? 이. 거. 기. 억. 해. 둔. 다.', '언제 매운탕 한 그릇 하자. 누가 사냐꼬는 묻지 마라.'] },
        { say: '적당히 매운 정도만', tier: 'good', answer: '적당히가 제일 어렵다. 그래도 솔직하니까 봐준다.' },
        { say: '난 달달한 게 좋아', tier: 'meh', face: 'calm', answer: '달달한 거는 ㄴㄴ. 누나야 앞에서 잼 얘기하지 마래이.' },
      ],
    },
    {
      id: 'bouquet',
      open: '요새 꽃다발 들고 댕기는 거 유행이가? 니는 우째 생각하노.',
      replies: [
        { say: '꽃다발보다 화분이 낫지', tier: 'great', remember: 'no-bouquet', answer: ['오, 말 통하네. 화분은 살아 있다.', '화분 받침은 누나야가 짜 주께. 나무로. 튼튼하게.'] },
        { say: '받는 사람 마음이지', tier: 'good', face: 'think', answer: '…맞는 말이라 할 말이 없네. 누나야 마음은 ㄴㄴ다.' },
        { say: '꽃다발 예쁘잖아', tier: 'meh', face: 'calm', answer: '예쁘긴 하다. 사흘이면 시든다. 의자는 백 년 간다. 끝.' },
      ],
    },
    {
      id: 'haggle',
      open: '{me}, 니 눈빛이 꼭 깎아 달라는 눈빛이다. 맞제?',
      replies: [
        { say: '아니, 정가로 살게', tier: 'great', remember: 'fair-price', answer: ['…맞나. 흥정 안 하는 손님은 처음이다.', '감히 누나야를 감동시킨단 말이고 지금. 반칙이다.'] },
        { say: '쪼매만 안 될까?', tier: 'good', face: 'laugh', answer: '사투리 따라 하지 마라. 웃기다. …쪼매만이다. 쪼. 매.' },
        { say: '반값에 해 줘', tier: 'meh', face: 'calm', answer: '느그 어마이가 그래 흥정하라꼬 갈키드나? 흥정ㄴㄴ.' },
      ],
    },
    {
      id: 'broken-chair',
      open: '의자 다리 하나 부러지믄 니는 우짜노. 버리나, 고치나.',
      replies: [
        { say: '고쳐서 오래 쓰지', tier: 'great', remember: 'fix-it', answer: '그래, 그기 맞다. 이 마을 한남들은 부수고 새로 사 달라 칸다.' },
        { say: '누나야한테 들고 오지', tier: 'good', face: 'smile', answer: '누나야라 카지 마라. 그건 내 말이다. …들고 온나. 반값.' },
        { say: '새로 사면 되지', tier: 'meh', face: 'calm', answer: '그라믄 나무가 섭섭해한다. 다음엔 고쳐 봐라. 내가 갈키 주께.' },
      ],
    },
    {
      id: 'termite',
      open: '누나야가 이 세상에서 제일 무서버하는 게 뭔지 아나?',
      replies: [
        { say: '혹시… 흰개미?', tier: 'great', remember: 'termite-lore', answer: ['어. 우. 째. 알. 았. 노.', '그놈들은 소리도 없이 기둥을 다 묵는다. 진짜 무섭다.'] },
        { say: '이 마을 한남들?', tier: 'good', face: 'laugh', answer: '그건 무서븐 게 아이고 귀찮은 기다. 차원이 다르다.' },
        { say: '무서운 거 없잖아', tier: 'meh', face: 'think', answer: '있다. 말 안 할 끼다. 니가 알면 놀릴 거 아이가.' },
      ],
    },
    {
      id: 'viral',
      open: '마을 신문에 가구점 났더라. 니도 소문 좀 태아 도.',
      replies: [
        { say: '마을에 다 말하고 다닐게', tier: 'great', remember: 'viral-help', answer: ['…고맙다꼬는 안 한다.', '대신 니 의자 다리 하나는 공짜로 봐준다. 하나만.'] },
        { say: '잔나한테 부탁해 볼게', tier: 'good', answer: '잔나는 벌써 바이럴 마이 태아줬다. 니도 거들어라.' },
        { say: '난 말주변이 없어', tier: 'meh', face: 'calm', answer: '그럼 의자에 앉아서 좋다고만 해라. 그게 제일 큰 소문이다.' },
      ],
    },
    {
      id: 'firewood',
      open: '겨울 오기 전에 장작 패야 된다. 니 장작 패 봤나?',
      replies: [
        { say: '배우고 싶어. 갈켜 줘', tier: 'great', remember: 'firewood-lesson', answer: ['좋다. 힘으로 내리찍지 마라. 결 따라 가르는 기다.', '한 번에 안 쪼개지믄 니 탓 아이다. 나무 탓도 아이다.'] },
        { say: '누나야가 패 주면 안 돼?', tier: 'good', face: 'laugh', answer: '…이번만이다. 니 집 것도 패 놓으께. 고맙단 말은 됐다.' },
        { say: '추우면 난로 켜면 되지', tier: 'meh', face: 'calm', answer: '그 난로에 넣는 기 장작이다. 어디 안전이라고 그런 소리를.' },
      ],
    },
    {
      id: 'signature',
      open: '누나야가 짠 가구 밑엔 다 이름 새겨져 있다. 와 그런지 아나?',
      replies: [
        { say: '끝까지 책임지려고?', tier: 'great', remember: 'signature', answer: ['…맞다. 삐걱대믄 누가 짰는지 알고 찾아오라꼬.', '내 이름 걸고 짠 기다. 대충은 ㄴㄴ.'] },
        { say: '자랑하려고?', tier: 'good', face: 'laugh', answer: '그것도 쪼매 있다. 쪼매. 숨길 생각은 없다.' },
        { say: '도둑 맞을까 봐?', tier: 'meh', face: 'think', answer: '누나야 가구 훔쳐 갈 간 큰 사람은 이 마을에 없다.' },
      ],
    },
    {
      id: 'chair-dream',
      open: '누나야 꿈이 뭔지 아나. 이 마을 의자는 다 내 손으로 짜는 기다.',
      replies: [
        { say: '멋지다. 응원할게', tier: 'great', remember: 'chair-dream', answer: ['응원은 됐고. …아이다, 받아 둔다.', '광장 벤치부터 하나씩. 니 의자도 그 안에 들어 있다.'] },
        { say: '광장 벤치도 누나야 거야?', tier: 'good', answer: '반은 내 거다. 나머지 반은 이 마을 한남들이 부숴 놨다.' },
        { say: '그러다 손 다쳐', tier: 'meh', face: 'calm', answer: '걱정은 고맙다. 누나야 손은 장롱도 혼자 옮긴다. 됐제.' },
      ],
    },
    {
      id: 'hannam-sit',
      open: '이 마을 한남들은 의자에 앉는 법도 모른다. 우째 앉는지 아나?',
      replies: [
        { say: '뒤로 젖히고 흔들지?', tier: 'great', face: 'laugh', answer: ['정. 답. 그라다 다리 나간다.', '니는 그래 앉지 마래이. 누나야 눈물 난다.'] },
        { say: '바르게 앉으면 되지', tier: 'good', answer: '그래. 그 쉬운 걸 몬 한다. 니라도 바르게 앉아라.' },
        { say: '난 바닥이 편해', tier: 'meh', face: 'think', answer: '바닥도 누나야가 깔았다. 그래, 어디든 앉아라.' },
      ],
    },
    {
      id: 'sawdust',
      open: '톱밥 날리는 거 싫제? 손님들 다 코 막고 나가더라.',
      replies: [
        { say: '나무 냄새라 좋던데', tier: 'great', face: 'shy', answer: '…니 코는 쓸 만하네. 대패 밥은 향이 제일 진하다.' },
        { say: '마스크 하나 줘', tier: 'good', answer: '저기 걸려 있다. 쓰고 구경해라. 만지는 건 ㄴㄴ.' },
        { say: '응, 기침 나', tier: 'meh', face: 'sorry', answer: '…문 열어 놓으께. 환기다. 니 땜에 연 거 아이다.' },
      ],
    },
    {
      id: 'measure',
      when: { ch: 3 },
      open: '{me}, 가만 서 봐라. 키 좀 재자. 의자 높이 맞출라꼬. 다른 뜻 없다.',
      replies: [
        { say: '내 의자 짜 주는 거야?', tier: 'great', remember: 'measured', face: 'shy', answer: ['물어보지 마라. 얼굴 빨간 거 아이다.', '톱밥 먼지다. 가만 서 있어라.'] },
        { say: '까치발 해도 돼?', tier: 'good', face: 'laugh', answer: '하지 마라. 그라믄 의자 다리 길어져서 니 발이 안 닿는다.' },
        { say: '그냥 대충 해', tier: 'meh', face: 'calm', answer: '대충은 ㄴㄴ. 누나야 이름 걸고 짜는 기다.' },
      ],
    },
    {
      id: 'date-course',
      when: { love: 'dating' },
      open: '데이트 코스 정했다. 과수원, 목재소, 매운 떡볶이집. 이의 있나?',
      replies: [
        { say: '완벽해. 떡볶이는 내가 살게', tier: 'great', face: 'shy', answer: '…니가 산다꼬? 오늘 톱밥 먼지가 와 이래 많노.' },
        { say: '목재소는 왜 들러?', tier: 'good', face: 'think', answer: '좋은 결 들어왔나 봐야지. 니 것도 볼 끼다. 그래서 간다.' },
        { say: '꽃집도 들르자', tier: 'meh', face: 'calm', answer: '…생각해 보께. 니니까 생각만 해 보는 기다.' },
      ],
    },
    {
      id: 'clan-past',
      open: ['누나야가 옛날에 뭐 했는지 아나.', '클랜 마을에서 성벽 부수는 일 했다. 도끼 하나 들고.'],
      replies: [
        { say: '지금은 짓는 쪽이네', tier: 'great', remember: 'clan-past', face: 'smile', answer: ['…그래. 부수는 거보다 짓는 게 낫다.', '부순 건 하루면 끝나는데 지은 건 백 년 간다.'] },
        { say: '그때가 그립지 않아?', tier: 'good', face: 'think', answer: ['쪼매. 시끄럽고 신났다. 근데 의자가 없었다.', '앉을 데 없는 동네는 정이 안 간다.'] },
        { say: '그래서 그렇게 무섭구나', tier: 'meh', face: 'calm', answer: '무서븐 거 아이다. 말투가 그런 기다. 헷갈리지 마래이.' },
      ],
    },
    {
      id: 'barbarian',
      open: '클랜 마을 바바리안 아재들 알제? 수염만 길고 의자 하나 몬 짜는 거.',
      replies: [
        { say: '그래서 한남이 싫어졌어?', tier: 'great', face: 'laugh', answer: ['정. 답. 그 아재들 의자에 앉으믄 다 부순다.', '이 마을 한남들 보믄 그 아재들 생각난다. 판박이다.'] },
        { say: '수염은 멋있던데', tier: 'good', face: 'think', answer: '수염 멋있으믄 뭐 하노. 망치 쥐는 법도 모른다.' },
        { say: '그 사람들도 착하잖아', tier: 'meh', face: 'calm', answer: '착하다. 그래서 더 답답하다. 착한데 다 부순다 아이가.' },
      ],
    },
    {
      id: 'spin',
      open: '내 이름이 와 발키리냐꼬 묻는 사람 많다. 니도 궁금하제?',
      replies: [
        { say: '도끼 한 바퀴 돌려서?', tier: 'great', face: 'laugh', answer: ['어. 우. 째. 알. 았. 노.', '한 바퀴 돌리믄 통나무가 장작 된다. 사람한텐 안 한다.'] },
        { say: '이름이 멋있어서', tier: 'good', face: 'shy', answer: '…멋있다꼬? 그런 말 첨 듣는다. 칭찬 아이제? 칭찬이믄 됐다.' },
        { say: '별로 안 궁금한데', tier: 'meh', face: 'calm', answer: '안 궁금해도 들어라. 누나야가 말하고 싶은 날이다.' },
      ],
    },
    {
      id: 'bitter-tea',
      open: '공방에서 차 한 잔 줄까. 달달한 거는 없다. 쓴 것만 있다.',
      replies: [
        { say: '진한 보리차 좋아', tier: 'great', remember: 'bitter-tea', answer: ['오. 니 입맛 쓸 만하네.', '누나야 보리차는 장작불에 끓인다. 맛이 다르다.'] },
        { say: '물이면 충분해', tier: 'good', answer: '물이 제일 정직하다. 컵은 누나야가 깎은 기다. 조심해라.' },
        { say: '꿀 좀 넣어 줘', tier: 'meh', face: 'calm', answer: '꿀은 ㄴㄴ. 달달한 차는 공방 출입 금지다. 규칙이다.' },
      ],
    },
    {
      id: 'kimchi',
      open: '{me}, 니 집은 김장하나? 누나야는 김치 없으믄 밥을 몬 묵는다.',
      replies: [
        { say: '하면 한 통 갖다줄게', tier: 'great', remember: 'kimchi-share', face: 'shy', answer: ['…진짜가. 말로만 하믄 헐리 가요.', '김치 통 받침은 누나야가 짜 주께. 거래다.'] },
        { say: '같이 담그자', tier: 'good', face: 'laugh', answer: '배추 절이는 건 누나야가 한다. 팔뚝이 다르다. 니는 양념.' },
        { say: '김치는 사 먹어', tier: 'meh', face: 'calm', answer: '사 묵는 김치는 결이 없다. …김치에 결이 있다꼬. 있다.' },
      ],
    },
    {
      id: 'hammer',
      open: '못 하나에도 각도가 있다. 니 망치질 함 해 볼래? 쪼매만.',
      replies: [
        { say: '해 볼게. 갈켜 줘', tier: 'great', remember: 'hammer-try', answer: ['좋다. 손목으로 치지 말고 팔꿈치로 쳐라.', '…오. 한 번에 들어갔네. 칭찬 아이다. 운이다.'] },
        { say: '손가락 찧으면 어떡해', tier: 'good', face: 'think', answer: '찧으믄 누나야가 호 해 주께. 아 아이다, 약 발라 주께.' },
        { say: '망치는 무거워', tier: 'meh', face: 'calm', answer: '그 망치가 젤 가벼운 기다. 니 팔이 무거운 기다.' },
      ],
    },
    {
      id: 'orchard',
      open: '저녁마다 과수원 가는 거 봤제? 사과 따러 가는 거 아이다.',
      replies: [
        { say: '나뭇결 보러 가는 거지?', tier: 'great', remember: 'orchard-walk', face: 'smile', answer: ['맞다. 열매 다 따고 나믄 가지 결이 보인다.', '그거 보고 나믄 대패질이 잘 된다. 비밀이다.'] },
        { say: '사과 하나만 얻어 와', tier: 'good', face: 'laugh', answer: '하쿠한테 말해라. 누나야는 나무만 본다. …하나만 얻어 오께.' },
        { say: '산책 아니야?', tier: 'meh', face: 'calm', answer: '산책 아이다. 시찰이다. 몇 번을 말하노.' },
      ],
    },
    {
      id: 'candle',
      open: '비 오고 나믄 서랍 뻑뻑하다꼬 다들 들고 온다. 니는 우째 하노.',
      replies: [
        { say: '양초 문질러 볼까?', tier: 'great', remember: 'candle-tip', face: 'wow', answer: ['…니 그거 어디서 배웠노.', '맞다. 서랍 옆구리에 양초 문지르믄 술술 나간다.'] },
        { say: '누나야한테 들고 오지', tier: 'good', answer: '들고 와라. 근데 다음엔 니가 고쳐 봐라. 쉽다.' },
        { say: '힘으로 당기면 돼', tier: 'meh', face: 'sorry', answer: '그라다 손잡이 빠진다. 손잡이도 누나야가 달았다. 울고 싶다.' },
      ],
    },
    {
      id: 'knot',
      open: '판자에 옹이 박힌 거 있제. 이 마을 한남들은 그거 흠이라꼬 버린다.',
      replies: [
        { say: '옹이도 결이잖아', tier: 'great', remember: 'knot-love', face: 'shy', answer: ['…니 진짜 뭘 좀 아는구나.', '옹이는 가지가 살았던 자리다. 살아온 흔적을 와 버리노.'] },
        { say: '튼튼하면 상관없지', tier: 'good', answer: '튼튼하다. 쪼매 깎기 힘들 뿐이다. 그 정도는 누나야가 한다.' },
        { say: '매끈한 게 예쁘던데', tier: 'meh', face: 'calm', answer: '매끈한 건 지루하다. 사람도 쪼매 울퉁불퉁해야 정이 간다.' },
      ],
    },
    {
      id: 'shop-name',
      open: '가게 이름이 와 나무결 가구점인지 아나. 대충 지은 거 아이다.',
      replies: [
        { say: '결을 살리는 가게라서?', tier: 'great', face: 'smile', answer: ['그래. 칠로 덮지 않고 결 그대로 보여 준다.', '나무가 살아온 대로 쓰는 기다. 그게 예의다.'] },
        { say: '부르기 좋아서?', tier: 'good', face: 'laugh', answer: '그것도 있다. 발키리 도끼점은 손님이 무서버하더라.' },
        { say: '그냥 지은 거 아니야?', tier: 'meh', face: 'calm', answer: '대충은 ㄴㄴ. 간판 하나도 사흘 고민했다.' },
      ],
    },
    {
      id: 'hands',
      open: '누나야 손 봐라. 굳은살 투성이다. 니는 이런 손 싫제?',
      replies: [
        { say: '일하는 손이라 멋있어', tier: 'great', remember: 'rough-hands', face: 'shy', answer: ['…멋있다꼬. 손을 와 쳐다보노.', '톱밥 먼지다. 얼굴 말고 손만 봐라. 아 손도 보지 마라.'] },
        { say: '핸드크림 하나 줄까?', tier: 'good', face: 'think', answer: '…발라 보께. 냄새 달달하믄 돌려준다.' },
        { say: '좀 거칠긴 하다', tier: 'meh', face: 'calm', answer: '거칠다. 대패가 부드럽게 해 주는 건 나무뿐이다.' },
      ],
    },
    {
      id: 'praise',
      open: '{me}, 니는 칭찬 받으믄 우째 하노. 누나야는 우째 할지 모르겠다.',
      replies: [
        { say: '고맙다고 하면 되지', tier: 'great', face: 'shy', answer: ['…고맙다. 됐나. 연습한 기다.', '칭찬 아이고 연습이다. 진짜 고마운 거 아이다. 쪼매.'] },
        { say: '칭찬 아이다, 하던데?', tier: 'good', face: 'laugh', answer: '그건 누나야 말이다. 따라 하지 마라. 웃기다.' },
        { say: '모른 척 넘기지', tier: 'meh', face: 'think', answer: '그게 되나. 누나야는 귀부터 빨개진다. 톱밥 먼지 때문에.' },
      ],
    },
    {
      id: 'tsunade',
      open: '츠나데 언니 알제. 텃밭 울타리 고쳐 주믄 약초 한 줌 준다.',
      replies: [
        { say: '언니라고 부르네?', tier: 'great', face: 'laugh', answer: ['언니는 언니다. 누나야도 누나야가 있다.', '술 마시믄 카지노 가는 게 흠이다. 비밀이다.'] },
        { say: '약초는 어디 써?', tier: 'good', answer: '손에 굳은살 터지믄 바른다. 언니 약초가 제일 잘 듣는다.' },
        { say: '그 언니 좀 무섭던데', tier: 'meh', face: 'think', answer: '무섭다. 누나야보다 무섭다. 그래서 좋다.' },
      ],
    },
    {
      id: 'realtor',
      open: '신형만 씨가 또 집 확장 공사 잡아 왔다. 그 사람 영업은 인정한다.',
      replies: [
        { say: '둘이 손발이 잘 맞네', tier: 'great', answer: ['그 사람이 팔고 누나야가 짓는다.', '말은 많아도 공사비 계산은 정확하다. 미선 씨가 깎아서 문제지.'] },
        { say: '미선 씨는 뭐래?', tier: 'good', face: 'laugh', answer: '공사비 깎아 달라 카지. 매번. 흥정ㄴㄴ, 매번.' },
        { say: '일이 많아서 힘들겠다', tier: 'meh', face: 'calm', answer: '누나야 바빠요. 그래도 일 없는 거보다 낫다.' },
      ],
    },
    {
      id: 'night-bed',
      open: '어젯밤 침대 짜다가 그 위에서 잠들었다. 시험해 본 기다. 진짜다.',
      replies: [
        { say: '잘 짰나 보네', tier: 'great', face: 'laugh', answer: ['당연하다. 누나야가 누워도 안 삐걱댄다.', '그 침대는 백 년 간다. 주인 손주까지 잔다.'] },
        { say: '집에 가서 자야지', tier: 'good', face: 'sorry', answer: '…알지. 공방이 집보다 편한 걸 우짜노.' },
        { say: '그거 팔 거야?', tier: 'meh', face: 'think', answer: '판다. 누나야가 잤다꼬는 말 안 한다. 니도 하지 마래이.' },
      ],
    },
    {
      id: 'rocking',
      open: '흔들의자 하나 짜는 중이다. 마을 할매가 손주 재울 거라 카더라.',
      replies: [
        { say: '제일 부드럽게 짜 줘', tier: 'great', face: 'smile', answer: ['그럴 끼다. 다리 곡선을 사흘 깎았다.', '얼라가 흔들흔들하다 자믄 그게 누나야 상이다.'] },
        { say: '나도 하나 갖고 싶다', tier: 'good', face: 'think', answer: '니는 줄 서라. …아니, 할매 다음이다. 두 번째다.' },
        { say: '흔들의자는 위험해', tier: 'meh', face: 'calm', answer: '한남들이 뒤로 젖히니까 위험한 기다. 의자는 죄 없다.' },
      ],
    },
    {
      id: 'fav-tree',
      when: { ch: 2 },
      open: '숲에서 본 그 큰 참나무 있제. 누나야가 몰래 이름 붙였다.',
      replies: [
        { say: '뭐라고 지었는데?', tier: 'great', remember: 'oak-name', face: 'shy', answer: ['…할배. 백 년 넘게 서 있어서 할배다.', '웃지 마라. 니한테만 말한 기다.'] },
        { say: '나무한테 이름도 붙여?', tier: 'good', face: 'think', answer: '안 벨 나무한테만 붙인다. 벨 나무한텐 정 주믄 안 된다.' },
        { say: '나무는 나무지', tier: 'meh', face: 'calm', answer: '…또 그 소리. 이. 결. 봐. 라. 다시 가서 봐라.' },
      ],
    },
    {
      id: 'dating-spoon',
      when: { love: 'dating' },
      open: '{me}, 니 집 숟가락 젓가락 다 누나야가 깎아 주께. 밥 같이 묵을 거니까.',
      replies: [
        { say: '두 벌로 해 줘', tier: 'great', face: 'shy', answer: ['…두 벌. 알았다. 한 벌은 굵게, 한 벌은 얇게.', '누구 게 굵은지는 묻지 마라.'] },
        { say: '그럼 밥은 내가 할게', tier: 'good', face: 'laugh', answer: '맵게 해라. 맵게. 안 그라믄 숟가락 회수한다.' },
        { say: '그냥 사서 쓰자', tier: 'meh', face: 'calm', answer: '…사서 쓰는 숟가락엔 이름이 없다. 그게 싫다.' },
      ],
    },
    {
      id: 'engaged-list',
      when: { love: 'engaged' },
      open: '혼수 목록 짰다. 장롱, 식탁, 의자 둘, 신발장. 빠진 거 있나?',
      replies: [
        { say: '흔들의자 하나 더', tier: 'great', face: 'shy', answer: ['…늙어서 앉을 거? 알았다. 넣는다.', '둘이 흔들흔들. 아 상상하지 마라.'] },
        { say: '책장도 있으면 좋겠다', tier: 'good', answer: '책장. 좋다. 각 맞게 짠다. 니 책은 각 맞게 꽂아라.' },
        { say: '그거면 충분해', tier: 'meh', face: 'calm', answer: '충분한 건 없다. 누나야는 평생 더 짤 끼다.' },
      ],
    },
  ],
  openers: [
    {
      id: 'op-our-vows',
      when: { love: 'married', weddingToday: true, noMem: 'lv-our-vows' },
      open: '니 손에 반지 끼우는데 굳은살이 걸리더라. 나무 만진 손이라 좀 거칠제?',
      replies: [
        { say: '이 손이 우리 집도 고쳐 주겠네', tier: 'great', face: 'shy', remember: 'lv-our-vows', answer: '그래. 니랑 살 집인데 문짝 하나도 대충 못 달지.' },
        { say: '내 손에 꼭 맞는데?', tier: 'great', face: 'smile', remember: 'lv-our-vows', answer: '…말은 잘한다. 그라믄 집까지 이래 가자.' },
      ],
    },
    {
      id: 'op-rain',
      when: { weather: ['rain', 'storm'] },
      open: '비 온다. 나무가 붓는다. {me}, 우산도 없이 왔나. 들어온나.',
      replies: [
        { say: '처마 밑에서 대패 구경할래', tier: 'great', answer: '빗소리 들으면서 대패질하믄 마음이 편타. 조용히 보기만 해라.' },
        { say: '우산 하나 빌려줘', tier: 'good', answer: '누나야가 짠 거 있다. 반납 필수. 안 갖고 오믄 찾아간다.' },
        { say: '비 오는 날 싫어', tier: 'meh', face: 'calm', answer: '서랍 뻑뻑해지는 날이다. 누나야도 싫다. 같이 싫어하자.' },
      ],
    },
    {
      id: 'op-snow',
      when: { weather: 'snow' },
      open: '눈 온다. 나무가 조용해진다. 니도 좀 조용해 봐라.',
      replies: [
        { say: '썰매 하나 짜 줘', tier: 'great', answer: '얼라들 줄 섰다. 니도 줄 서라. …맨 앞에 서라.' },
        { say: '같이 장작 팰까?', tier: 'good', answer: '좋다. 결 따라 가르는 기다. 손 시리믄 난로 쬐고.' },
        { say: '추워서 못 나가겠어', tier: 'meh', face: 'calm', answer: '난로 옆에 앉아라. 거 내 자리다. …쪼매만 비키 주께.' },
      ],
    },
    {
      id: 'op-dawn',
      when: { time: 'dawn' },
      open: '새벽부터 머하노. 누나야는 벌써 도끼날 갈고 왔다.',
      replies: [
        { say: '새벽 나무 냄새 맡으러', tier: 'great', answer: ['…니 그거 아는 사람이가.', '이슬 맞은 나무가 향이 젤 진하다. 이. 거. 인. 정.'] },
        { say: '잠이 안 와서', tier: 'good', answer: '그럼 대패 소리 들어라. 사각사각. 금방 졸린다.' },
        { say: '그냥 지나가던 길', tier: 'meh', face: 'calm', answer: '그럼 지나가라. 문 아직 안 열었다. …한 개만 봐라.' },
      ],
    },
    {
      id: 'op-festival',
      when: { festival: true },
      open: '축제 무대 내가 짰다. 튼튼하다. 뛰어도 된다. 니는 살살 뛰라.',
      replies: [
        { say: '무대 진짜 튼튼하더라', tier: 'great', answer: '당연하다. 이 마을 한남들 단체로 뛰어도 안 무너진다.' },
        { say: '같이 구경 가자', tier: 'good', answer: '누나야는 무대 밑에서 다리 점검한다. …끝나고 가 주께.' },
        { say: '떡이나 먹으러 갈래', tier: 'meh', face: 'think', answer: '떡은 좀 주라. 달달한 거 말고 떡만.' },
      ],
    },
    {
      id: 'op-fish',
      when: { fish: true },
      open: '{me}, 비린내 공방까지 난다. 오늘 {fish} 낚았제?',
      replies: [
        { say: '매운탕 끓여 먹자', tier: 'great', answer: '오. 니 말 잘한다. 고추는 누나야가 넣는다. 마이.' },
        { say: '낚싯대 손잡이 좀 봐줘', tier: 'good', answer: '갖고 온나. 손잡이는 새로 깎아 주께. 미끄럽지 않게.' },
        { say: '냄새 많이 나?', tier: 'meh', face: 'calm', answer: '많이 난다. 손 씻고 온나. 그라고 들어온나.' },
      ],
    },
    {
      id: 'op-bigfish',
      when: { bigFish: true },
      open: '소문 들었다. 엄청난 놈 낚았다메? 마을이 시끄럽더라.',
      replies: [
        { say: '박제 받침 짜 줄래?', tier: 'great', answer: ['…이. 결. 좋. 은. 걸. 로.', '박물관 진열장도 누나야가 짰다. 영광인 줄 알아라.'] },
        { say: '운이 좋았어', tier: 'good', answer: '운도 실력이다. 칭찬 아이다. 그냥 사실이다.' },
      ],
    },
    {
      id: 'op-gold',
      when: { gold: true },
      open: '금별 작물 나왔다메. 그 반짝이는 거 올려 둘 선반 필요하제?',
      replies: [
        { say: '누나야 선반이면 좋지', tier: 'great', answer: '…니 거는 반값이다. 아니 원래 반값이었다. 말하지 마래이.' },
        { say: '그냥 팔 거야', tier: 'good', answer: '그래. 그 돈으로 가구 사라. 정가로. 흥정ㄴㄴ.' },
      ],
    },
    {
      id: 'op-harvest',
      when: { harvest: true },
      open: '손에 흙 묻었네. 밭일했나. 니 밭 울타리 꼬라지는 봤나?',
      replies: [
        { say: '고쳐 주면 고맙지', tier: 'great', answer: '츠나데 언니 텃밭 고치고 남은 판자 있다. 내일 간다.' },
        { say: '허리가 아파', tier: 'good', answer: '허리 펴라. 그래 하믄 허리 나간다. 두 번 말 안 한다.' },
        { say: '울타리는 괜찮던데', tier: 'meh', face: 'think', answer: '괜찮기는. 바람 한 번이면 눕는다. 누나야 눈은 정확하다.' },
      ],
    },
    {
      id: 'op-low',
      when: { mood: 'low' },
      open: '{me}, 얼굴이 와 그래 흐리노. …물어본 거 아이다. 입에서 나온 기다.',
      replies: [
        { say: '그냥 좀 지쳤어', tier: 'great', face: 'smile', answer: ['저 의자 앉아라. 제일 푹신한 기다.', '대패 소리 들으면서 쉬어라. 말 안 걸게.'] },
        { say: '괜찮아. 별거 아니야', tier: 'good', answer: '그래. 그래도 매운 거 한 그릇 묵고 가라. 땀 빼믄 낫다.' },
      ],
    },
    {
      id: 'op-high',
      when: { mood: 'high' },
      open: '오늘 와 이래 싱글벙글하노. 문틀에 머리 부딪힌다. 숙이라.',
      replies: [
        { say: '누나야 보러 와서', tier: 'great', face: 'shy', answer: '…톱밥 먼지다. 얼굴 빨간 거 아이다. 쳐다보지 마라.' },
        { say: '그냥 기분이 좋아', tier: 'good', answer: '좋을 때 의자 하나 사라. 기분 좋을 때 산 건 오래 간다.' },
        { say: '비밀이야', tier: 'meh', face: 'think', answer: '비밀? 독점ㄴㄴ 나빠요. …말하기 싫으믄 됐다.' },
      ],
    },
    {
      id: 'op-bday',
      when: { bday: true },
      open: '{me}, 오늘 생일이라메. 누나야가 짠 거 있다. 나무 숟가락이다.',
      replies: [
        { say: '고마워. 평생 쓸게', tier: 'great', face: 'shy', answer: '평생 쓰믄 누나야가 평생 고쳐야 되네. …그래, 고쳐 주께.' },
        { say: '숟가락에 이름도 있네?', tier: 'good', face: 'laugh', answer: '내 이름 아이고 니 이름이다. 잘 봐라. 이. 름.' },
      ],
    },
    {
      id: 'op-wedding',
      when: { news: 'wedding' },
      open: '결혼식 있었다메. 그 집 혼수 장롱 누나야가 짰다. 자랑 아이다.',
      replies: [
        { say: '그 장롱 진짜 멋있더라', tier: 'great', answer: '안다. 백 년 간다. 그 집 손주까지 쓸 끼다.' },
        { say: '부럽다…', tier: 'good', face: 'smile', answer: '부러우믄 니도 해라. 장롱은 누나야가 짜 주께. 정가로.' },
        { say: '결혼은 별로야', tier: 'meh', face: 'calm', answer: '…누나야도 그래 말하고 다녔다. 세상 일 모른다.' },
      ],
    },
    {
      id: 'op-museum',
      when: { news: 'museum' },
      open: '마을 소식 봤나. 박물관 진열장 또 채운다메. 그거 누나야 손이다.',
      replies: [
        { say: '진열장이 제일 볼만하던데', tier: 'great', answer: '니 보는 눈 있네. 유리 말고 나무 테두리 봐라. 그기 진짜다.' },
        { say: '뭐가 들어왔대?', tier: 'good', answer: '몰라도 된다. 진열장이 튼튼하믄 뭐든 들어온다.' },
      ],
    },
    {
      id: 'op-realtor',
      when: { bond: 'realtor' },
      open: '신형만 씨 만났나. 집 확장 공사 또 잡았다메. 누나야 손 하나다.',
      replies: [
        { say: '둘이 동업자라며?', tier: 'great', answer: ['그 사람은 집을 팔고 누나야는 짓는다.', '말은 많아도 계산은 정확하다. 그건 인정.'] },
        { say: '바빠서 힘들겠다', tier: 'good', answer: '누나야 바빠요. 근데 니 방 선반은 따로 봐준다.' },
        { say: '공사 소리 시끄러워', tier: 'meh', face: 'calm', answer: '망치 소리는 노래다. 니 귀가 아직 몬 따라온 기다.' },
      ],
    },
    {
      id: 'op-misun',
      when: { bond: 'misun' },
      open: '봉미선 실장 만났나. 또 공사비 깎아 달라 카더나?',
      replies: [
        { say: '흥정ㄴㄴ라고 전했어', tier: 'great', face: 'laugh', answer: '잘했다! 그 실장한텐 쪼매도 깎아 주믄 끝장이다.' },
        { say: '열심히 사는 분이던데', tier: 'good', face: 'think', answer: '…그건 맞다. 그래서 미워할 수가 없다. 깎아 주지도 않지만.' },
        { say: '쪼매 깎아 주지', tier: 'meh', face: 'calm', answer: '니까지 와 이라노. 독점ㄴㄴ, 흥정ㄴㄴ.' },
      ],
    },
    {
      id: 'op-captain',
      when: { bond: 'captain' },
      open: '샹크스 만났나. 또 잔치 한다메? 의자 부서지는 소리가 벌써 들린다.',
      replies: [
        { say: '수리비 미리 받아 둬', tier: 'great', face: 'laugh', answer: '니 천재가? 이번엔 선불이다. 우유로 때우믄 안대요.' },
        { say: '튼튼한 의자 짜 주면 되지', tier: 'good', answer: '짜 줬다. 그 사람들이 의자로 팔씨름을 한다. 우짜노.' },
        { say: '잔치 재밌잖아', tier: 'meh', face: 'calm', answer: '재밌다. 다음 날 누나야 일이 열 배다. 그것도 재밌나?' },
      ],
    },
    {
      id: 'op-volibas',
      when: { bond: 'volibas' },
      open: '볼리바스 순경 만났나. 오늘도 내 도끼 검문하더라. 어디 안전이라고.',
      replies: [
        { say: '연장이라고 말해 줬어', tier: 'great', answer: ['잘했다! 장식 아이다, 연장이다.', '그 순경 의자도 누나야가 짰는데. 은혜도 모르고.'] },
        { say: '순경 일이니까 그렇지', tier: 'good', face: 'think', answer: '…알지. 그래도 매일은 너무한다. 내일은 도끼 등에 지고 간다.' },
        { say: '도끼 놓고 다니면?', tier: 'meh', face: 'calm', answer: '목수가 연장을 놓고 다니나. 그건 ㄴㄴ.' },
      ],
    },
    {
      id: 'op-ornn',
      when: { bond: 'ornn' },
      open: '{other} 영감 대장간 들렀나. 내 도끼날 또 투덜대면서 벼려 주더라.',
      replies: [
        { say: '투덜대도 솜씨는 최고잖아', tier: 'great', answer: '그건 인정. 그 영감 날 세운 도끼는 통나무가 알아서 갈라진다.' },
        { say: '둘이 투덜대는 거 닮았어', tier: 'good', face: 'laugh', answer: '…닮았다꼬? 감히 그런 소리를. 쪼매 닮긴 했다.' },
        { say: '대장간은 너무 더워', tier: 'meh', face: 'calm', answer: '덥다. 그래서 누나야는 날만 맡기고 바로 나온다.' },
      ],
    },
    {
      id: 'op-janna',
      when: { bond: 'janna' },
      open: '잔나 만났나. 그 기자가 우리 가게 또 신문에 올린다 카더라.',
      replies: [
        { say: '바이럴 마이 태아 주던데', tier: 'great', face: 'laugh', answer: '맞다. 누나야가 바이럴 마이 태아줬자나… 아니 잔나가 태아줬다.' },
        { say: '사진은 잘 나왔대?', tier: 'good', answer: '도끼 든 사진이다. 무섭다꼬 했는데 손님은 늘었다. 이상하제.' },
      ],
    },
    {
      id: 'op-tsunade',
      when: { bond: 'tsunade' },
      open: '{other} 언니 만났나. 텃밭 울타리 또 누가 밟았다 카더나?',
      replies: [
        { say: '고쳐 달래. 누나야한테', tier: 'great', answer: ['알았다. 오늘 저녁에 간다.', '언니 부탁은 ㄴㄴ 안 한다. 언니니까.'] },
        { say: '약초 선반도 필요하대', tier: 'good', face: 'think', answer: '선반? 짜 주께. 언니 거는 정가 아이다. 공짜도 아이고.' },
        { say: '술 냄새 나던데', tier: 'meh', face: 'sorry', answer: '…또 마셨나. 카지노는 안 갔제? 갔으믄 말하지 마라.' },
      ],
    },
    {
      id: 'op-sunny',
      when: { weather: 'sunny' },
      open: '날 좋다. 판자 다 내다 말리는 중이다. 밟지 마래이.',
      replies: [
        { say: '판자 나르는 거 도울게', tier: 'great', answer: ['…니가? 무겁다. 끝을 잡아라. 끝을.', '오. 쓸 만하네. 품삯은 보리차 한 잔이다.'] },
        { say: '해 좋아서 나무도 좋겠다', tier: 'good', face: 'smile', answer: '천천히 말려야 안 갈라진다. 사람도 그렇다.' },
        { say: '그늘에 있을래', tier: 'meh', face: 'calm', answer: '그래라. 그 그늘 평상도 누나야가 짰다.' },
      ],
    },
    {
      id: 'op-cloudy',
      when: { weather: 'cloudy' },
      open: '흐리네. 이런 날은 나뭇결이 잘 보인다. 니 속셈도 잘 보인다.',
      replies: [
        { say: '속셈은 결 구경이야', tier: 'great', face: 'laugh', answer: ['…말은 잘하네. 들어온나. 이. 결. 봐. 라.', '흐린 날 결이 진짜 결이다. 해가 거짓말을 안 한다.'] },
        { say: '비 올 것 같아?', tier: 'good', face: 'think', answer: '쪼매 있다 온다. 판자 걷어야 된다. 거들어라.' },
        { say: '속셈 같은 거 없어', tier: 'meh', face: 'calm', answer: '다 있다. 니 눈빛이 깎아 달라 카는데.' },
      ],
    },
    {
      id: 'op-evening',
      when: { time: 'evening' },
      open: '해 지네. 오늘 대패질 마감. 과수원 갈 시간인데 니는 와 왔노.',
      replies: [
        { say: '같이 과수원 가려고', tier: 'great', face: 'shy', answer: ['…따라올 거면 조용히. 나무만 보는 기다.', '나무만. 오해ㄴㄴ.'] },
        { say: '오늘 하루 수고했어', tier: 'good', face: 'smile', answer: '…그런 말은 안 해도 된다. 들었다. 됐다.' },
        { say: '그냥 지나가다', tier: 'meh', face: 'calm', answer: '그럼 지나가라. 누나야도 지나간다. 같은 길로.' },
      ],
    },
    {
      id: 'op-night',
      when: { time: 'night' },
      open: '이 밤에 머하노. 문 닫았다. 닫았다꼬. …한 개만 봐라.',
      replies: [
        { say: '공방 불빛 보고 왔어', tier: 'great', face: 'shy', answer: ['…불 켜 놓은 거 니 땜에 아이다.', '의자 하나 마무리하는 중이다. 구경은 조용히.'] },
        { say: '잠이 안 와서', tier: 'good', answer: '대패 소리 들어라. 사각사각. 금방 졸린다.' },
        { say: '내일 다시 올게', tier: 'meh', face: 'calm', answer: '그래라. 가로등 밑으로만 다니고.' },
      ],
    },
    {
      id: 'op-spring',
      when: { season: 'spring' },
      open: '봄이라꼬 다들 이사한다. 장롱 옮길 사람 없으믄 누나야 불러라.',
      replies: [
        { say: '누나야 팔뚝이면 혼자 되지', tier: 'great', face: 'laugh', answer: ['당연하다. 한. 국. 아. 지. 매. 무시하지 마라.', '…니 거는 공짜로 옮겨 주께. 한 번만.'] },
        { say: '꽃놀이는 안 가?', tier: 'good', face: 'think', answer: '꽃 말고 벚나무 결 보러 간다. 꽃은 니가 봐라.' },
        { say: '이사는 귀찮아', tier: 'meh', face: 'calm', answer: '귀찮으믄 가구를 단단한 걸로 사라. 한 번 사믄 끝이다.' },
      ],
    },
    {
      id: 'op-summer',
      when: { season: 'summer' },
      open: '더버 죽겠다. 평상 주문이 터졌다. 니 거는 맨 뒤다. 새치기ㄴㄴ.',
      replies: [
        { say: '매운 냉면 사 올게', tier: 'great', face: 'laugh', answer: ['…니 순서 하나 당긴다. 하나만.', '고추 마이 넣은 걸로. 마이.'] },
        { say: '평상에서 낮잠 자고 싶다', tier: 'good', face: 'smile', answer: '평상은 낮잠 자라꼬 짜는 기다. 침 흘리지 말고.' },
        { say: '선풍기가 낫지 않아?', tier: 'meh', face: 'calm', answer: '선풍기 받침도 누나야가 짰다. 어디 가도 누나야 손이다.' },
      ],
    },
    {
      id: 'op-autumn',
      when: { season: 'autumn' },
      open: '가을 나무가 젤 좋다. 결이 촘촘하다. 장작 패는 소리 들리제?',
      replies: [
        { say: '마을 노래 같아', tier: 'great', face: 'smile', answer: ['…맞다. 가을엔 장작 소리가 노래다.', '가수는 누나야다. 박수는 됐다.'] },
        { say: '도토리 주우러 갈래?', tier: 'good', face: 'laugh', answer: '다람쥐랑 싸우믄 니가 진다. 그래도 가자.' },
        { say: '가을은 쓸쓸해', tier: 'meh', face: 'think', answer: '쓸쓸하믄 장작 패라. 그런 생각 할 틈이 없다.' },
      ],
    },
    {
      id: 'op-winter',
      when: { season: 'winter' },
      open: '겨울 나무는 단단하다. 깎기 힘들어도 오래 간다. 난로 쬐고 가라.',
      replies: [
        { say: '사람도 그렇지?', tier: 'great', face: 'shy', answer: ['…니가 그 말을 와 아노.', '오 분만 쬐고 가라. 딱 오 분. …십 분.'] },
        { say: '썰매 주문 많아?', tier: 'good', answer: '얼라들 줄 섰다. 손이 열 개라도 모자란다.' },
        { say: '추워서 집에 있을래', tier: 'meh', face: 'calm', answer: '그래라. 장작은 있나? 없으믄 갖다 놓으께.' },
      ],
    },
    {
      id: 'op-with-ornn',
      when: { with: 'ornn' },
      open: '{other} 영감이 내 도끼 손잡이를 흠 잡는다. 니가 봐도 흠 있나?',
      replies: [
        { say: '손잡이 결이 완벽한데', tier: 'great', face: 'laugh', answer: ['봐라, 영감. 들었제.', '…날은 잘 벼렸다. 그건 고맙다. 한남치고는.'] },
        { say: '둘 다 투덜대는 게 닮았어', tier: 'good', face: 'think', answer: '…닮았다꼬. 감히 그런 소리를. 쪼매 닮긴 했다.' },
        { say: '난 잘 모르겠어', tier: 'meh', face: 'calm', answer: '모르믄 결부터 봐라. 영감 말고 니 말이다.' },
      ],
    },
    {
      id: 'op-with-volibas',
      when: { with: 'volibas' },
      open: '{other} 순경이 또 검문이다. {me}, 이거 연장 맞제? 말해 줘라.',
      replies: [
        { say: '연장 맞아요, 순경님', tier: 'great', face: 'laugh', answer: ['들었제. 목격자 있다. 영장 갖고 온나.', '…벤치 다리 고친 건 고맙다 캤다메. 그것만 받는다.'] },
        { say: '등에 지고 다니면?', tier: 'good', face: 'think', answer: '그래 해 봤다. 그래도 검문하더라. 등도 검문하더라.' },
        { say: '좀 무섭긴 해요', tier: 'meh', face: 'calm', answer: '니까지 와 이라노. 도끼는 착하다. 누나야도. 아마.' },
      ],
    },
    {
      id: 'op-with-janna',
      when: { with: 'janna' },
      open: '{other} 기자가 인터뷰 하자 칸다. 독점ㄴㄴ 나빠요. 니도 같이 나와라.',
      replies: [
        { say: '단골 손님 인터뷰 할게', tier: 'great', face: 'shy', answer: ['…좋게 말해라. 사실대로. 좋게.', '흥정 안 하는 손님이라꼬 꼭 넣어라.'] },
        { say: '도끼 들고 사진 찍자', tier: 'good', face: 'laugh', answer: '손님 늘었다메. 그 사진. 또 찍는다.' },
        { say: '난 사진 싫어', tier: 'meh', face: 'calm', answer: '그럼 뒤통수만 나오게 해 주께. 의자에 앉아 있어라.' },
      ],
    },
    {
      id: 'op-sulk',
      when: { sulk: true },
      open: '{other}, 그 사람 어제 내 판자 밟았다. 사과 받기 전엔 의자 안 고쳐 준다.',
      replies: [
        { say: '내가 대신 사과할게', tier: 'great', face: 'sorry', answer: ['…니가 와 하노. 니가 밟았나.', '됐다. 니 봐서 의자는 고쳐 준다. 판자 값은 받는다.'] },
        { say: '일부러 그런 건 아닐 거야', tier: 'good', face: 'think', answer: '…알지. 그래도 밟았다. 판자는 아프다.' },
        { say: '판자 하나쯤이야', tier: 'meh', face: 'calm', answer: '하나쯤? 그 판자 사흘 말린 기다. 니도 밟지 마래이.' },
      ],
    },
    {
      id: 'op-casino-lose',
      when: { recent: 'casinoLose' },
      open: '카지노서 털렸다메. 느그 어마이가 그래 갈키드나? …밥은 뭇나.',
      replies: [
        { say: '매운탕 사 줘…', tier: 'great', face: 'smile', answer: ['…이번만이다. 장작 패고 품삯 받아 가라.', '노름보다 도끼질이 정직하다. 배워 둬라.'] },
        { say: '다음엔 딸 거야', tier: 'good', face: 'think', answer: '니 너무 욕심부린데이. 언니도 그 소리 하다 다 털렸다.' },
        { say: '괜찮아. 재밌었어', tier: 'meh', face: 'calm', answer: '재밌었으믄 됐다. 그 돈이믄 의자 세 개다. 됐다꼬.' },
      ],
    },
    {
      id: 'op-stock-up',
      when: { recent: 'stockUp' },
      open: '증권에서 벌었다메. 어깨 올라갔네. 문틀에 부딪힌다. 숙이라.',
      replies: [
        { say: '정가로 의자 하나 살게', tier: 'great', face: 'laugh', answer: ['오. 돈 버는 법도 알고 쓰는 법도 아네.', '흥정 안 하는 부자. 장부 맨 위다.'] },
        { say: '누나야도 해 볼래?', tier: 'good', face: 'think', answer: '누나야는 나무만 믿는다. 나무는 안 떨어진다.' },
        { say: '다 다시 넣을 거야', tier: 'meh', face: 'calm', answer: '…그래라. 떨어지믄 장작 패러 온나.' },
      ],
    },
    {
      id: 'op-voyage',
      when: { recent: 'voyage' },
      open: '먼바다 다녀왔다메. 샹크스 배 갑판 삐걱대더나? 말만 해라.',
      replies: [
        { say: '삐걱대더라. 고쳐 줘', tier: 'great', face: 'laugh', answer: ['내 그럴 줄 알았다. 그 사람들 갑판에서 춤춘다.', '이번엔 선불이다. 우유로 때우믄 안대요.'] },
        { say: '바다 나무 냄새 좋더라', tier: 'good', face: 'think', answer: '소금 먹은 나무는 결이 독하다. 누나야 닮았다.' },
        { say: '배멀미만 했어', tier: 'meh', face: 'sorry', answer: '…매운 거 묵어라. 속 뚫린다. 누나야 처방이다.' },
      ],
    },
    {
      id: 'op-legend',
      when: { news: 'legend' },
      open: '마을 소식에 전설 나왔다메. 그 진열장 받침 누나야가 짜야겠네.',
      replies: [
        { say: '제일 단단한 나무로', tier: 'great', answer: ['당연하다. 전설한테 소나무는 ㄴㄴ.', '이. 결. 좋. 은. 걸. 로. 짠다.'] },
        { say: '누가 잡았대?', tier: 'good', face: 'think', answer: '몰라도 된다. 받침이 튼튼하믄 누가 잡든 빛난다.' },
      ],
    },
    {
      id: 'op-festival-news',
      when: { news: 'festival' },
      open: '축제 소식 들었나. 무대 다리 점검하러 가야 된다. 누나야 바빠요.',
      replies: [
        { say: '못 하나 들어 줄게', tier: 'great', face: 'smile', answer: ['…들어라. 떨어뜨리지 말고.', '각도는 누나야가 본다. 니는 박수나 쳐라.'] },
        { say: '무대 위에서 춤춰도 돼?', tier: 'good', face: 'laugh', answer: '뛰어도 된다. 니는 살살 뛰라. 한남들은 세게 뛴다.' },
        { say: '축제는 시끄러워', tier: 'meh', face: 'calm', answer: '시끄럽다. 그래도 떡은 좀 주라. 달달한 거 말고.' },
      ],
    },
    {
      id: 'op-friend-wedding',
      when: { friendNews: 'wedding' },
      open: '니 친구 결혼한다메. 혼수 장롱 주문 들어왔다. 니가 말해 줬나?',
      replies: [
        { say: '누나야 솜씨 소문냈지', tier: 'great', face: 'shy', answer: ['…쓸데없이. 고맙다꼬는 안 한다.', '장롱 문에 그 집 이름 새겨 줄 끼다. 백 년 간다.'] },
        { say: '축하 의자도 짜 줘', tier: 'good', answer: '의자 둘. 나란히. 그건 누나야 전문이다.' },
        { say: '결혼 같은 건 몰라', tier: 'meh', face: 'think', answer: '…누나야도 그래 말하고 다녔다. 세상 일 모른다.' },
      ],
    },
    {
      id: 'op-breakup',
      when: { news: 'breakup' },
      open: '마을에 헤어진 사람 있다메. 그 집 의자 하나가 비겠네.',
      replies: [
        { say: '의자 치우지 말라고 할게', tier: 'great', face: 'smile', answer: ['…그래. 빈 의자도 쓸모가 있다.', '언젠가 또 누가 앉는다. 의자는 기다릴 줄 안다.'] },
        { say: '마음 아프겠다', tier: 'good', face: 'sorry', answer: '아프겠지. 매운 거 한 그릇 갖다주라. 누나야가 사께.' },
        { say: '잘된 일일 수도', tier: 'meh', face: 'think', answer: '그럴 수도. 삐걱대는 의자는 고치든가 바꾸든가 한다.' },
      ],
    },
  ],
  callbacks: [
    {
      "id": "lv-cb-rest",
      "when": {
        "love": "any",
        "mem": "lv-d1-c"
      },
      "use": "lv-d1-c",
      "open": [
        "전에 연장 내려놓자고 해서 처음으로 해 지는 걸 다 봤다.",
        "눈앞에 나무가 없어도 니랑 있으면 할 얘기가 있더라."
      ],
      "replies": [
        {
          "say": "다음에도 가끔 쉬러 나오자",
          "tier": "great",
          "remember": "lv-c1-a",
          "face": "shy",
          "answer": [
            "그래. 쉬는 날도 미리 비워 놓는다.",
            "누나야가 약속했으면 대패도 못 끼어든다."
          ]
        },
        {
          "say": "그날 노을 무슨 색이었어?",
          "tier": "good",
          "remember": "lv-c1-b",
          "face": "smile",
          "answer": [
            "체리 나무에 기름 올린 색. …또 나무네.",
            "그래도 이번엔 니랑 같이 봤던 색이다."
          ]
        },
        {
          "say": "오늘은 각자 푹 쉬어도 돼",
          "tier": "great",
          "remember": "lv-c1-c",
          "face": "calm",
          "answer": [
            "알았다. 안 만나도 쉬라는 말은 기억할게.",
            "니도 끼니 대충 때우진 마라. 누나야도 잘 묵는다."
          ]
        }
      ]
    },
    {
      "id": "lv-cb-table",
      "when": {
        "love": "any",
        "mem": "lv-e1-a"
      },
      "use": "lv-e1-a",
      "open": [
        "같이 높이 잰 식탁, 다 짰다. 자꾸 니 자리부터 보게 된다.",
        "혼자 짠 것보다 천천히 끝났는데 덜 고치게 되더라."
      ],
      "replies": [
        {
          "say": "우리한테 맞춰서 그런가 봐",
          "tier": "great",
          "remember": "lv-c2-a",
          "face": "shy",
          "answer": [
            "그런가 보다. 니 말을 들으니 치수가 맞네.",
            "가구 말고 다른 일도 그렇게 해 보자."
          ]
        },
        {
          "say": "첫 밥은 내가 차릴게",
          "tier": "good",
          "remember": "lv-c2-b",
          "face": "smile",
          "answer": [
            "그라믄 설거지는 누나야가 한다.",
            "새 식탁 검사한다꼬 오래 먹어도 되제."
          ]
        },
        {
          "say": "일단 앉아서 쉬자",
          "tier": "great",
          "remember": "lv-c2-c",
          "face": "calm",
          "answer": [
            "좋다. 만든 보람은 앉아 봐야 알지.",
            "팔꿈치 편하나. 니 표정 보니 됐다."
          ]
        }
      ]
    },
    {
      id: 'cb-hardwood',
      when: { mem: 'hardwood-fan' },
      use: 'hardwood-fan',
      open: '단단한 참나무 좋다 캤제. 오늘 좋은 결 하나 들어왔다. 니한테 먼저 보여 준다.',
      replies: [
        { say: '와, 결이 촘촘하다', tier: 'great', answer: ['보는 눈 있네. 이. 결. 봐. 라.', '이거 아무한테나 안 보여 준다. 니니까 보여 주는 기다.'] },
        { say: '기억하고 있었어?', tier: 'good', face: 'shy', answer: '…기억한 거 아이다. 장부에 적어 놨을 뿐이다.' },
      ],
    },
    {
      id: 'cb-axe',
      when: { mem: 'axe-tool' },
      use: 'axe-tool',
      open: '도끼는 연장이라 캐 준 거, 그 뒤로 누나야가 마을에서 써먹고 다닌다.',
      replies: [
        { say: '잘했어. 연장 맞잖아', tier: 'great', answer: '그래. 니 덕에 말싸움 세 번 이겼다. 고맙다꼬는 안 한다.' },
        { say: '누구랑 싸웠는데?', tier: 'good', face: 'laugh', answer: '볼리바스 순경. 오른 영감. 이 마을 한남들 전부.' },
      ],
    },
    {
      id: 'cb-bouquet',
      when: { mem: 'no-bouquet' },
      use: 'no-bouquet',
      open: '꽃다발보다 화분이 낫다 캤제. 화분 받침 짰다. 가지든가 말든가.',
      replies: [
        { say: '고마워. 창가에 둘게', tier: 'great', face: 'smile', answer: '햇볕 잘 드는 데 둬라. 물 흘리믄 바로 닦고.' },
        { say: '진짜 짜 줬네', tier: 'good', face: 'shy', answer: '자투리로 짠 기다. 버리기 아까버서. …그렇다꼬.' },
      ],
    },
    {
      id: 'cb-fair',
      when: { mem: 'fair-price' },
      use: 'fair-price',
      open: '정가로 산다 캤던 손님. 니 이름 장부 맨 위에 적어 놨다. 실수다.',
      replies: [
        { say: '실수 아닌 거 다 알아', tier: 'great', face: 'shy', answer: '…톱밥 먼지가 눈에 들어갔다. 쳐다보지 마라.' },
        { say: '그럼 할인해 줘', tier: 'good', face: 'laugh', answer: '그 말 하는 순간 장부에서 지운다. …쪼매는 깎아 주께.' },
      ],
    },
    {
      id: 'cb-termite',
      when: { mem: 'termite-lore' },
      use: 'termite-lore',
      open: '흰개미 얘기한 거 아무한테도 안 했제? 누나야 이미지 관리 중이다.',
      replies: [
        { say: '우리 둘만의 비밀이야', tier: 'great', face: 'smile', answer: '…그래. 비밀이다. 니 입이 의자보다 튼튼하네.' },
        { say: '잔나한테 살짝…', tier: 'good', face: 'wow', answer: '감히 누나야 약점을 판단 말이고 지금. …농담이제? 맞제?' },
      ],
    },
    {
      id: 'cb-dream',
      when: { mem: 'chair-dream' },
      use: 'chair-dream',
      open: '마을 의자 다 짜겠다는 꿈 말이다. 오늘 서른 번째 의자 짰다.',
      replies: [
        { say: '대단하다. 계속 응원할게', tier: 'great', answer: ['응원은 됐다 캤제. …받아 둔다. 두 번째다.', '서른한 번째는 아직 비워 놨다. 누구 건지는 비밀이다.'] },
        { say: '하나 앉아 봐도 돼?', tier: 'good', answer: '앉아 봐라. 바르게. 흔들지 말고.' },
      ],
    },
    {
      id: 'cb-taste',
      when: { mem: '@taste', noMem: 'taste-heard' },
      open: '{me}, 니 좋아하는 게 {taste}라메. 그거 올려 둘 선반 하나 짜 줄까?',
      replies: [
        { say: '짜 주면 매일 볼게', tier: 'great', remember: 'taste-heard', face: 'shy', answer: '매일 볼 거믄 각 맞게 짜야겠네. 대충은 ㄴㄴ.' },
        { say: '어떻게 알았어?', tier: 'good', remember: 'taste-heard', answer: '마을 수첩에 다 적혀 있다. 누나야 눈은 정확하다.' },
        { say: '선반은 많아', tier: 'meh', remember: 'taste-heard', face: 'calm', answer: '…알았다. 그럼 의자다. 거절은 ㄴㄴ.' },
      ],
    },
    {
      id: 'cb-outing',
      when: { mem: '@outing', noMem: 'outing-heard' },
      open: '저번에 같이 나무 시찰 다닌 거. …재밌었다꼬는 안 한다. 나쁘진 않았다.',
      replies: [
        { say: '또 같이 가자', tier: 'great', remember: 'outing-heard', face: 'shy', answer: '…따라올 거면 조용히. 다음엔 숲 깊은 데 가자.' },
        { say: '누나야 길 잃었잖아', tier: 'good', remember: 'outing-heard', face: 'laugh', answer: '잃은 거 아이다. 새 나무 찾은 기다. 헷갈리지 마래이.' },
      ],
    },
    {
      id: 'cb-bday',
      when: { mem: '@bday-soon', noMem: 'bday-heard' },
      open: '{me}, 곧 생일이라메. 뭐 짜 주까. 의자? 선반? 꽃은 ㄴㄴ.',
      replies: [
        { say: '누나야가 짜 주면 뭐든 좋아', tier: 'great', remember: 'bday-heard', face: 'shy', answer: '…그런 대답이 제일 곤란하다. 다 짜 주께. 됐나.' },
        { say: '작은 나무 상자!', tier: 'good', remember: 'bday-heard', answer: '상자? 좋다. 뚜껑에 니 이름 새겨 주께. 비밀 넣어 둬라.' },
      ],
    },
    {
      id: 'cb-date',
      when: { mem: '@date', noMem: 'date-heard' },
      open: '니 방 갔을 때 말이다. 선반 각이 안 맞더라. 밤새 그 생각만 났다.',
      replies: [
        { say: '선반 생각만 했어?', tier: 'great', remember: 'date-heard', face: 'shy', answer: ['…선반 생각이다. 선반. 니 생각 아이다.', '톱밥 먼지다. 쳐다보지 마라.'] },
        { say: '고치러 또 와 줘', tier: 'good', remember: 'date-heard', face: 'smile', answer: '간다. 연장 챙겨서. 차는 쓴 걸로 내놔라.' },
        { say: '선반은 괜찮은데', tier: 'meh', remember: 'date-heard', face: 'calm', answer: '안 괜찮다. 누나야 눈은 정확하다. 고친다.' },
      ],
    },
    {
      id: 'cb-firewood',
      when: { mem: 'firewood-lesson' },
      use: 'firewood-lesson',
      open: '장작 패는 거 배우고 싶다 캤제. 오늘 통나무 남았다. 도끼 잡아 봐라.',
      replies: [
        { say: '결 따라 가르는 거지?', tier: 'great', face: 'wow', answer: ['…기억하고 있었나. 그래, 결 따라.', '오. 한 번에 쪼개졌다. 이. 거. 인. 정.'] },
        { say: '도끼 너무 무거워', tier: 'good', face: 'laugh', answer: '자루 끝을 잡아라. 무게가 대신 친다. 니는 방향만.' },
      ],
    },
    {
      id: 'cb-viral',
      when: { mem: 'viral-help' },
      use: 'viral-help',
      open: '소문 내 준다 캤던 거. 요새 손님이 니 이름 대고 온다. 니 짓이제.',
      replies: [
        { say: '흥정 안 하는 가게라고 했어', tier: 'great', face: 'laugh', answer: ['잘했다! 그 말이 젤 중요하다.', '약속대로 의자 다리 하나 봐준다. 하나만.'] },
        { say: '잔나가 도와줬어', tier: 'good', answer: '잔나랑 니랑 둘이 바이럴 마이 태아줬네. …고맙다. 한 번만.' },
      ],
    },
    {
      id: 'cb-fixit',
      when: { mem: 'fix-it' },
      use: 'fix-it',
      open: '부서진 건 고쳐 쓴다 캤제. 니 집 의자 다리 흔들리믄 갖고 온나.',
      replies: [
        { say: '내가 직접 고쳐 볼래', tier: 'great', face: 'smile', answer: ['좋다. 아교랑 쐐기 줄게. 하루 기다려라.', '서두르믄 삐걱댄다. 사람도 그렇다.'] },
        { say: '누나야가 고쳐 줘', tier: 'good', face: 'laugh', answer: '알았다. 반값. 아 됐다, 니 거는 그냥 해 주께.' },
      ],
    },
    {
      id: 'cb-signature',
      when: { mem: 'signature' },
      use: 'signature',
      open: '가구 밑에 이름 새기는 이유 말해 줬제. 니 것도 새겨 놨다. 뒤집어 봐라.',
      replies: [
        { say: '내 이름도 같이 있네?', tier: 'great', face: 'shy', answer: ['…실수다. 손이 미끄러졌다.', '안 지운다. 지우믄 나무가 상한다. 그래서다.'] },
        { say: '평생 책임지는 거야?', tier: 'good', face: 'think', answer: '삐걱대믄 찾아온나. 그게 누나야 책임이다.' },
      ],
    },
    {
      id: 'cb-softwood',
      when: { mem: 'soft-wood' },
      use: 'soft-wood',
      open: '무른 나무 좋다 캤제. 오동나무 들어왔다. 가볍다. 니 취향이다.',
      replies: [
        { say: '그걸로 상자 짜 줘', tier: 'great', face: 'smile', answer: ['오동나무 상자는 습기를 안 먹는다.', '좋은 거 넣어 둬라. 비밀이든 뭐든.'] },
        { say: '단단한 것도 보여 줘', tier: 'good', face: 'laugh', answer: '그래. 결국 다들 참나무로 온다. 이. 결. 봐. 라.' },
      ],
    },
    {
      id: 'cb-woods',
      when: { mem: 'woods-morning' },
      use: 'woods-morning',
      open: '아침 숲에 같이 간 거. 그 참나무 아직 잘 서 있더라. 확인했다.',
      replies: [
        { say: '또 같이 보러 가자', tier: 'great', face: 'shy', answer: ['…아침 일찍이다. 늦으믄 두고 간다.', '두고 가도 기다리긴 한다. 쪼매.'] },
        { say: '다행이다', tier: 'good', face: 'smile', answer: '다행이지. 백 년 더 서 있을 끼다. 누나야보다 오래.' },
      ],
    },
    {
      id: 'cb-spoon',
      when: { mem: 'first-carve' },
      use: 'first-carve',
      open: '그 숟가락 아직 쓰나. 삐걱대진 않제? 숟가락은 안 삐걱대지.',
      replies: [
        { say: '매일 써. 손에 딱 맞아', tier: 'great', face: 'shy', answer: ['…니 손 크기 재고 깎은 거 아이다.', '눈대중이다. 눈대중이 정확했을 뿐이다.'] },
        { say: '아까워서 걸어 놨어', tier: 'good', face: 'think', answer: '걸어 두믄 나무가 섭섭하다. 써라. 닳으믄 또 깎아 주께.' },
      ],
    },
    {
      id: 'cb-spicy-night',
      when: { mem: 'spicy-night' },
      use: 'spicy-night',
      open: '그날 매운탕 생각나나. 누나야는 아직 혀가 얼얼하다. 또 할래?',
      replies: [
        { say: '이번엔 더 맵게!', tier: 'great', face: 'laugh', answer: ['진짜가. 니 간 크다.', '고추 두 배다. 도망가믄 안대요.'] },
        { say: '물은 많이 준비해 줘', tier: 'good', face: 'smile', answer: '물 말고 밥이다. 밥 두 공기 해 놓으께.' },
      ],
    },
    {
      id: 'cb-measured',
      when: { mem: 'measured' },
      use: 'measured',
      open: '키 잰 거 기억나제. 의자 다 됐다. 앉아 봐라. 발 닿나?',
      replies: [
        { say: '딱 맞아. 신기하다', tier: 'great', face: 'shy', answer: ['당연하다. 재고 짰다.', '…니 자리다. 딴 사람은 몬 앉는다.'] },
        { say: '쪼매 높은데?', tier: 'good', face: 'laugh', answer: '사투리 따라 하지 마라. …쪼매 깎아 주께. 쪼. 매.' },
      ],
    },
    {
      id: 'cb-kimchi',
      when: { mem: 'kimchi-share' },
      use: 'kimchi-share',
      open: '김치 한 통 갖다준다 캤제. 김치 통 받침 다 짜 놨다. 기다리는 거 아이다.',
      replies: [
        { say: '오늘 갖고 왔어', tier: 'great', face: 'wow', answer: ['…진짜 갖고 왔나. 말로만 할 줄 알았다.', '맵네. 좋다. 이. 거. 인. 정.'] },
        { say: '조금만 기다려 줘', tier: 'good', face: 'calm', answer: '기다리는 거 아이라 캤다. …받침은 그대로 둔다.' },
      ],
    },
    {
      id: 'cb-clan',
      when: { mem: 'clan-past' },
      use: 'clan-past',
      open: '성벽 부수던 얘기 했제. 어젯밤 꿈에 그때 나왔다. 근데 의자를 짜고 있더라.',
      replies: [
        { say: '꿈에서도 목수네', tier: 'great', face: 'laugh', answer: ['그래. 바바리안 아재들 앉혀 놓고.', '꿈에서도 다 부수더라. 웃기제.'] },
        { say: '그때가 그리워?', tier: 'good', face: 'think', answer: '아니. 지금이 낫다. 지금은 니도 있고. …손님이 있다꼬.' },
      ],
    },
    {
      id: 'cb-hands',
      when: { mem: 'rough-hands' },
      use: 'rough-hands',
      open: '손 멋있다 캤던 거. 그 뒤로 장갑을 덜 낀다. 니 땜에 아이다.',
      replies: [
        { say: '그 손 좋아', tier: 'great', face: 'shy', answer: ['…두 번 말하지 마라.', '귀 빨간 거 톱밥 먼지다. 알제.'] },
        { say: '그래도 다치면 안 돼', tier: 'good', face: 'smile', answer: '안 다친다. 츠나데 언니 약초 있다. 걱정 고맙다.' },
      ],
    },
    {
      id: 'cb-chair-promise',
      when: { mem: 'chair-promise', love: 'any' },
      use: 'chair-promise',
      open: '두 번째 의자 다 짰다. 니 의자 옆에 놨다. 나란히. 봐라.',
      replies: [
        { say: '둘이 앉아 보자', tier: 'great', face: 'shy', answer: ['…앉아라. 니 먼저.', '이거 평생 쓸 거다. 삐걱대믄 누나야가 고친다.'] },
        { say: '등받이에 뭐 새겼어?', tier: 'good', face: 'laugh', answer: '니 이름이랑 누나야 이름. 크게는 안 새겼다. 작게.' },
      ],
    },
  ],
  chapters: [
    {
      title: '이. 름. 외. 아. 라.',
      hint: '한 번 이야기를 나누면 발키리가 자기 이름을 외우라고 해요.',
      need: { days: 1 },
      scene: [
        '나무결 가구점. 문을 열자 톱밥이 햇빛 속에 확 날린다.',
        '대패를 밀던 발키리가 고개도 안 들고 말한다.',
        '"니 누고? 손님이믄 손님답게 지갑부터 꺼내라."',
        '벽에는 의자 다리, 서랍, 반쯤 깎인 숟가락이 줄지어 걸려 있다.',
        '그 한가운데, 날이 시퍼런 도끼 한 자루가 반짝인다.',
        '"그거 장식 아이다. 연장이다. 장롱도 그거 하나로 짠다."',
        '그녀가 대패를 내려놓고 팔짱을 낀다. 팔뚝이 통나무만 하다.',
        '"발키리. 나무결 가구점 목수. 이. 름. 외. 아. 라."',
        '"가격은 다 써 붙여 놨다. 정가다. 흥정은 ㄴㄴ."',
        '"가구는 눈으로 봐라. 만지는 건 ㄴㄴ. …앉아 보는 건 된다."',
        '말끝을 흐리며 그녀가 의자 하나를 슬쩍 밀어 준다.',
      ],
      replies: [
        { say: '발키리. 외웠어', tier: 'great', answer: ['…맞나. 한 번에 외운 손님은 처음이다.', '칭찬 아이다. 그냥 그렇다꼬.'] },
        { say: '이 의자 얼마야?', tier: 'good', face: 'think', answer: '정가다. 써 붙여 놨다. 깎아 달라 카믄 헐리 가요.' },
        { say: '도끼가 무서워', tier: 'meh', face: 'calm', answer: '장식 아이다, 연장이다. 사람한텐 안 쓴다. 나무한테만 쓴다.' },
      ],
    },
    {
      title: '아침 숲의 나무 시찰',
      hint: '아침 여섯 시부터 열한 시 사이에 숲에 가 보세요. 발키리가 나무 시찰을 한대요.',
      need: { days: 3, points: 20, visit: { area: 'woods', from: 6, to: 11 } },
      scene: [
        '아침 숲. 이슬 맺힌 나무 사이로 도끼를 멘 발키리가 걷고 있다.',
        '"…진짜 왔네. 산책 아이다. 나무 시찰이다. 헷갈리지 마래이."',
        '그녀는 나무마다 멈춰 서서 껍질에 귀를 대 본다.',
        '"속이 비었는지 소리로 안다. 이놈은 꽉 찼다. 이놈은 아프다."',
        '아픈 나무 밑동에 분필로 작은 표시를 한다. 벨 나무다.',
        '그러다 숲 한가운데, 유난히 큰 참나무 앞에서 걸음이 멎는다.',
        '그녀가 큰 참나무 껍질을 손바닥으로 천천히 쓸어 본다.',
        '"이놈은 아직 안 벤다. 백 년은 더 서 있어야 된다."',
        '"좋은 목수는 벨 나무보다 안 벨 나무를 먼저 고르는 기다."',
        '"옛날엔 뭐든 부쉈다. 성벽이고 뭐고. 지금은 이래 고른다."',
        '그녀가 도끼를 땅에 세우고 나무 그늘에 잠깐 기대앉는다.',
        '"따라올 거면 조용히 따라와라. 숨소리도 쪼매만."',
      ],
      replies: [
        { say: '이 나무 지켜 줘서 고마워', tier: 'great', remember: 'woods-morning', face: 'shy', answer: '…니가 와 고맙노. 나무가 고마워해야지. 아이다, 됐다.' },
        { say: '숲 냄새 좋다', tier: 'good', remember: 'woods-morning', answer: '백 년 된 나무 냄새다. 숨 크게 쉬어라. 공짜다.' },
        { say: '다리 아파…', tier: 'meh', remember: 'woods-morning', face: 'calm', answer: '저 그루터기에 쪼매 앉아라. 징징대지 말고.' },
      ],
    },
    {
      title: '단단한 나무 한 토막',
      hint: '발키리가 단단한 나무 이야기를 했어요. 단단한 나무 하나를 가지고 가 보세요.',
      need: { days: 6, points: 40, bring: { item: 'hardwood', take: true } },
      scene: [
        '단단한 나무를 내밀자 대패를 밀던 발키리의 손이 멈춘다.',
        '"이. 거. 단. 단. 한. 나. 무. 니 이거 숲 깊은 데서 캤나?"',
        '그녀가 토막을 창가로 들고 가 햇빛에 비춰 본다.',
        '나이테를 손끝으로 하나하나 센다. 입술이 조용히 움직인다.',
        '"이 결은 거짓말을 안 한다. 비 많이 온 해, 가문 해, 다 보인다."',
        '"이 촘촘한 데는 추운 겨울이다. 그래도 안 죽고 버텼네."',
        '말없이 작은 칼을 들더니 토막 한쪽을 쪼개 낸다.',
        '사각, 사각. 공방에 칼 소리만 한참 이어진다.',
        '작은 숟가락 하나가 모양을 갖춘다. 손잡이에 결이 살아 있다.',
        '그녀가 숟가락을 뒤집어 손잡이 끝에 무언가를 새긴다.',
        '"…니 끼다. 남는 토막으로 깎은 기다. 그렇다꼬."',
        '"밑에 누나야 이름 있다. 삐걱대믄 누가 깎았는지 알라꼬."',
      ],
      replies: [
        { say: '평생 아껴 쓸게', tier: 'great', remember: 'first-carve', face: 'shy', answer: '평생은 무슨. …삐걱대믄 갖고 온나. 그것도 평생 봐준다.' },
        { say: '손잡이에 무늬가 있네', tier: 'good', remember: 'first-carve', answer: '나뭇결 그대로 살린 기다. 칠은 안 했다. 결이 아까버서.' },
        { say: '숟가락은 많은데', tier: 'meh', remember: 'first-carve', face: 'calm', answer: '그럼 매운탕 묵을 때만 써라. 그건 받아 준다.' },
      ],
    },
    {
      title: '땀 빼는 매운탕',
      hint: '평소에 매운 음식 이야기가 나오면, 매운 거 잘 먹는다고 해 보세요.',
      need: { days: 9, points: 60, mem: 'spicy-pal' },
      scene: [
        '공방 문을 닫은 저녁. 발키리가 큰 냄비를 작업대에 탁 놓는다.',
        '"매운 거 잘 묵는다 캤제. 오늘 그 말 검증한다."',
        '빨간 국물이 끓는다. 고추가 쪼매가 아니라 마이 들어갔다.',
        '숟가락은 그녀가 깎은 나무 숟가락이다. 둘 다.',
        '"이 마을 한남들은 한 숟갈 묵고 다 도망갔다."',
        '둘이서 말없이 땀을 뻘뻘 흘리며 국물을 떠먹는다.',
        '한참 뒤, 그녀가 숟가락을 내려놓고 창밖을 본다.',
        '"클랜 마을 살 때는 다 같이 둘러앉아 이래 묵었다."',
        '"성벽 부수고 오믄 배가 고팠거든. 시끄럽고, 매웠다."',
        '"이 마을 와서는 혼자 묵었다. 의자는 많은데 앉을 사람이 없더라."',
        '그녀가 헛기침을 하고 냄비를 박박 긁는다.',
        '"…니는 안 도망가네. 누나야 쪼매 놀랐다."',
      ],
      replies: [
        { say: '한 그릇 더!', tier: 'great', remember: 'spicy-night', face: 'laugh', answer: ['진짜가? 이. 거. 인. 정.', '다음엔 더 맵게 끓인다. 도망가믄 안대요.'] },
        { say: '맵지만 맛있어', tier: 'good', remember: 'spicy-night', face: 'smile', answer: '땀 빼고 나믄 머리가 맑다. 니도 알게 됐제.' },
        { say: '물… 물 좀…', tier: 'meh', remember: 'spicy-night', face: 'laugh', answer: '물 마시믄 더 맵다. 밥 묵어라. 됐다, 잘 버텼다.' },
      ],
    },
    {
      title: '판정 보류',
      hint: '발키리와 아주 가까워지면 그녀가 한 가지 판정을 바꿔요. 그 뒤엔 꽃다발 이야기도 달라질지 몰라요.',
      need: { days: 13, points: 96 },
      scene: [
        '늦은 밤 공방. 불은 작업대 위 등불 하나뿐이다.',
        '발키리가 대패를 내려놓고 한참 말이 없다.',
        '작업대 위에는 다리 하나가 덜 깎인 의자가 놓여 있다.',
        '"이거 서른한 번째 의자다. 사흘째 다리 하나를 몬 깎고 있다."',
        '"{me}. 누나야가 한남 싫다 캤제. 그건 아직도 맞다."',
        '"근데 니 오면 대패가 멈춘다. 손이 와 이라노 진짜."',
        '그녀가 얼굴을 손등으로 문지른다. "…톱밥 먼지다."',
        '"판정 보류라 캤던 거. 오늘 판정 바꾼다. 잘 들어라."',
        '"니는 한남 목록에서 뺀다. 아직 딴 목록에 넣은 건 아이다."',
        '"꽃다발 들고 오는 한남이 젤 싫다 캤는데… 니는 생각해 보께."',
        '"생각만 해 본다꼬. 들고 온다꼬 다 받는 거 아이다."',
        '그녀가 고개를 홱 돌려 덜 깎인 의자 다리를 다시 잡는다.',
      ],
      replies: [
        { say: '그럼 언젠가 들고 올게', tier: 'great', face: 'shy', answer: ['…어디 안전이라고. 아이다, 그 말 아이다.', '오믄 받아 볼 수도 있다. 쪼. 매.'] },
        { say: '톱밥 먼지 맞아?', tier: 'good', face: 'shy', answer: '맞다. 맞다꼬. 쳐다보지 마라. …웃어도 된다.' },
        { say: '화분이 더 낫지 않아?', tier: 'meh', face: 'think', answer: '…그건 그렇다. 근데 오늘은 꽃 얘기를 하고 싶었다.' },
      ],
    },
    {
      title: '이름 새긴 의자',
      hint: '발키리와 연인이 되면 마지막 이야기가 열려요.',
      need: { days: 16, love: 'dating' },
      scene: [
        '공방 한가운데 천을 덮은 무언가가 있다.',
        '발키리가 앞치마에 손을 몇 번이나 닦고 나서 천을 걷는다.',
        '사흘 동안 몬 깎던 그 다리가 매끈하게 붙은 의자다.',
        '"{me}. 니 이름 새긴 의자다. 앉아 봐라. 빨리. 부끄럽다꼬."',
        '등받이 뒤에 작은 글씨가 있다. 니 이름, 그리고 그녀 이름.',
        '"서른한 번째 의자 누구 건지 비밀이라 캤제. 이제 안다."',
        '"이건 시작이다. 장롱, 식탁, 의자 하나 더. 평생 쓸 가구 한 세트."',
        '"혼수란 말 아이다. …맞다. 혼수다. 됐나."',
        '"내가 한남이랑 연애를 하다니 했는데, 이젠 그 다음 생각까지 한다."',
        '"옛날엔 부수는 게 일이었다. 이젠 니랑 쓸 걸 짓는 게 일이다."',
        '그녀가 도끼를 벽에 걸고, 그 옆 의자에 털썩 앉는다.',
        '"반지는 누나야가 몬 짠다. 그건 니가 알아서 해라."',
      ],
      replies: [
        { say: '의자 두 개 나란히 놓자', tier: 'great', remember: 'chair-promise', face: 'shy', answer: ['…두 번째 의자는 벌써 반 짰다.', '느그 엄마 전화번호대라. 인사는 드리야 될 거 아이가.'] },
        { say: '반지는 내가 준비할게', tier: 'good', remember: 'chair-promise', face: 'laugh', answer: '각 맞는 걸로 해라. 누나야 손가락 굵다꼬 놀리믄 안대요.' },
        { say: '아직은 천천히', tier: 'meh', remember: 'chair-promise', face: 'smile', answer: '서두르믄 가구도 삐걱댄다. 천천히 짜자. 대신 끝까지.' },
      ],
    },
  ],
  after: [
    '오늘 말 마이 했다. 내일 온나.',
    '누나야 입 아프다. 독점ㄴㄴ 나빠요.',
    '할 말 다 했다. 헐리 가요. …조심히 가고.',
    '또 왔나. 대패 소리나 듣고 가라. 말은 내일.',
    '가라. 또 온나. 아 오지 마라. …온나.',
    '오늘 몫은 끝났다. 의자는 내일 봐라. 도망 안 간다.',
    '또 말 걸믄 대패 소리로 대답한다. 사각사각. 알아들었제.',
    '니 너무 욕심부린데이. 오늘 이야기는 여까지다.',
    '문 살살 닫고 가라. 경첩 새로 단 기다.',
    '누나야도 할 말 남았다. 내일 한다. 그래야 니가 또 오지.',
  ],
};
