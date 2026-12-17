// 마키마 — 떠돌이 행상인(장날 좌판 · 항구). 늘 차분하게 웃는 존댓말, 상대를
// "○○ 씨"로 부른다. 거래와 약속은 모두 "계약", 사람은 냄새로 알아보고,
// 묻기 전에 이미 아는 듯 말한다. 부탁처럼 들리는 명령("앉아 볼래요?"),
// 고르는 척하는 질문("예, 아니면 멍?"), 개에게 하듯 짧은 칭찬("착해요"),
// 상으로 주는 잼 바른 빵. 맛있는 음식·개·영화를 좋아하고 계약을 어기는
// 손님은 조용히 기억해 둔다. 섬뜩함은 말투와 아는 것뿐, 해치는 말은 없다.
// 원작 대사는 옮기지 않고 말투와 소재만 빌린다.
import type { NpcTalkBook } from './types.ts';

export const MAKIMA_TALK: NpcTalkBook = {
  npc: 'makima',
  memories: {
    'lv-our-vows': '식이 끝나고 둘만의 호칭을 의논했어요',
    "lv-d1-a": "영화가 시작되기 전 마키마와 먼저 손을 잡았어요",
    "lv-d1-b": "마키마가 영화보다 내 표정을 먼저 보고 웃었어요",
    "lv-d1-c": "혼자 쉬겠다는 말을 마키마가 편안하게 받아 줬어요",
    "lv-d2-a": "스스로 원해서 마키마를 만나러 왔다고 말했어요",
    "lv-d2-b": "다음 약속은 내가 먼저 제안하기로 했어요",
    "lv-d2-c": "못 만나는 날을 빚처럼 세지 않기로 했어요",
    "lv-e1-a": "결혼 준비에서 서로의 뜻을 함께 적기로 했어요",
    "lv-e1-b": "결혼식에 올 개들의 자리까지 함께 그려 봤어요",
    "lv-e1-c": "결혼 준비가 벅차면 함께 멈추기로 했어요",
    "lv-e2-a": "마키마에게 내 앞에서는 틀려도 된다고 했어요",
    "lv-e2-b": "실수는 숨기기보다 함께 고치기로 했어요",
    "lv-e2-c": "반지 앞에서 긴장한 마음을 차 한 잔과 나눴어요",
    "lv-m1-a": "잼 묻은 손을 닦아 준 뒤 마키마가 손을 놓지 않았어요",
    "lv-m1-b": "마키마가 손을 잡을 작은 핑계를 들켰다고 웃었어요",
    "lv-m1-c": "말을 쉬는 저녁에도 서로 곁을 지켜 주기로 했어요",
    "lv-m2-a": "외출 시간을 나누되 허락을 구하는 일로 만들지 않기로 했어요",
    "lv-m2-b": "늦게 돌아오는 날에는 저녁부터 챙겨 주기로 했어요",
    "lv-m2-c": "연락을 쉬는 시간도 믿고 기다리기로 했어요",
    "lv-c1-a": "쉬는 시간을 존중받은 뒤 영화 약속을 다시 골랐어요",
    "lv-c1-b": "마키마가 마음을 짐작하는 대신 물어봐 주었어요",
    "lv-c1-c": "연달아 쉬어도 마음을 증명할 필요는 없다고 들었어요",
    "lv-c2-a": "마키마가 계획 없는 저녁을 기대하게 됐다고 했어요",
    "lv-c2-b": "계획을 고친 흔적도 둘의 기록으로 남기기로 했어요",
    "lv-c2-c": "계획보다 함께 쉬는 시간을 먼저 두기로 했어요",
    'dog-lover': '개를 좋아한다고 했어요',
    'cat-person': '고양이 쪽이 좋다고 했어요',
    'movie-pal': '영화를 같이 보기로 약속했어요',
    'eat-all': '무엇이든 잘 먹는다고 했어요',
    'keep-promise': '약속은 꼭 지킨다고 했어요',
    'sit-yes': '앉으라는 말에 바로 앉았어요',
    'smell-me': '내게서 나는 냄새 이야기를 들었어요',
    'old-job': '예전 일은 말하고 싶을 때 들려 달라고 했어요',
    'end-credits': '영화는 자막까지 다 본다고 했어요',
    'jam-bread': '잼 바른 빵을 상으로 받았어요',
    'walk-dogs': '항구의 떠돌이 개에게 같이 밥을 주기로 했어요',
    'stay-here': '이 마을이 돌아올 곳이 되면 좋겠다고 했어요',
    'market-dusk': '저녁 장터에서 좌판을 같이 지켰어요',
    'jam-night': '딸기잼 바른 식빵을 나눠 먹었어요',
    'taste-heard': '내 취향을 기억해 줬어요',
    'outing-heard': '함께 걸은 날을 이야기했어요',
    'date-heard': '내 방에서 보낸 날을 이야기했어요',
    'bday-heard': '곧 다가올 내 생일을 먼저 알아챘어요',
    'auction-side': '항구 경매 날 마키마 편을 들기로 했어요',
    'tea-volibas': '뒤따라오는 순경 씨에게 차를 건네자고 했어요',
    'clue-jam': '신이치의 수첩에 적을 단서로 잼을 골랐어요',
    'trust-promise': '돈 대신 약속을 맡기겠다고 했어요',
    'one-scene': '노을 지는 밭이 마음에 남은 장면이라고 했어요',
    'route-secret': '장날 아닌 날의 행방을 비밀로 지켜 주기로 했어요',
    'eyes-pretty': '동그란 무늬 눈이 예쁘다고 말했어요',
    'side-by-side': '마키마를 옆에서 본다고 했어요',
    'stamp-gift': '개 발바닥 모양 도장을 파 주기로 했어요',
    'small-dream': '잼 바른 빵을 매일 먹는 게 소원이라고 했어요',
    'honest': '오늘 거짓말은 하나도 안 했다고 했어요',
    'please-yes': '부탁이라면 들어주겠다고 했어요',
    'praise-me': '칭찬을 한 번 더 해 달라고 졸랐어요',
    'call-free': '부르는 말은 편하게 정하라고 했어요',
    'autumn-pal': '가을을 제일 좋아한다고 했어요',
    'cook-for': '마키마에게 요리를 해 주기로 했어요',
    'no-ask': '물건의 출처는 묻지 않는 손님이라고 했어요',
    'hand-hold': '연인이니까 손을 잡자고 했어요',
    'future-dogs': '나중에 마당 가득 개를 키우자고 했어요',
  },
  talks: [
    {
      "id": "lv-dating-film",
      "when": {
        "love": "dating"
      },
      "open": [
        "영화 표를 건네다가 {me} 씨 소매를 조금 잡았어요. 표는 이미 가져갔는데요.",
        "불이 꺼지면 옆자리가 더 가까워 보이겠네요. 지금도 그런데."
      ],
      "replies": [
        {
          "say": "소매 대신 손을 잡을까요",
          "tier": "great",
          "remember": "lv-d1-a",
          "face": "shy",
          "answer": [
            "…제가 먼저 잡으려던 걸 알아챘네요.",
            "오늘은 제가 고른 장면보다 {me} 씨 손이 더 오래 기억나겠어요."
          ]
        },
        {
          "say": "영화보다 내 쪽을 보는 것 같아요",
          "tier": "good",
          "remember": "lv-d1-b",
          "face": "smile",
          "answer": [
            "들켰네요. 시작도 안 했는데 가장 좋은 장면을 봤어요.",
            "그렇게 웃으면 자막까지 집중하기 어렵겠어요."
          ]
        },
        {
          "say": "오늘은 혼자 쉬고 싶어요",
          "tier": "great",
          "remember": "lv-d1-c",
          "face": "calm",
          "answer": [
            "알겠어요. 표는 다른 날에도 살 수 있어요.",
            "쉬는 동안 제 기분까지 돌보려 하지 않아도 돼요."
          ]
        }
      ]
    },
    {
      "id": "lv-dating-ask",
      "when": {
        "love": "dating"
      },
      "open": [
        "제가 부르면 늘 와 줘서 기뻤어요.",
        "그런데 오고 싶어서 온 건지, 이제는 물어보고 싶어요."
      ],
      "replies": [
        {
          "say": "오늘은 내가 오고 싶었어요",
          "tier": "great",
          "remember": "lv-d2-a",
          "face": "shy",
          "answer": [
            "그 말은 칭찬보다 오래 남겠네요.",
            "다음에도 제가 부르기 전에 마음부터 물어볼게요."
          ]
        },
        {
          "say": "다음엔 내가 먼저 부를게요",
          "tier": "good",
          "remember": "lv-d2-b",
          "face": "smile",
          "answer": [
            "기다리는 쪽도 배워 보죠.",
            "좌판을 접고 어디로 갈지 고민하는 저도 보고 싶네요."
          ]
        },
        {
          "say": "못 오는 날도 괜찮겠어요?",
          "tier": "great",
          "remember": "lv-d2-c",
          "face": "calm",
          "answer": [
            "괜찮아요. 오지 않은 날을 빚으로 적지 않을게요.",
            "다시 만났을 때 반가우면 그걸로 충분해요."
          ]
        }
      ]
    },
    {
      "id": "lv-engaged-promise",
      "when": {
        "love": "engaged"
      },
      "open": [
        "결혼 준비 목록을 써 왔어요. 제 글씨밖에 없네요.",
        "같이 고를 빈칸을 남겨야 했는데요."
      ],
      "replies": [
        {
          "say": "우리 각자 원하는 걸 적어요",
          "tier": "great",
          "remember": "lv-e1-a",
          "face": "shy",
          "answer": [
            "좋아요. 다르면 바로 지우지 말고 이유부터 듣죠.",
            "계약서보다 고치기 편한 종이로 가져올게요."
          ]
        },
        {
          "say": "개들 자리부터 그려 볼까요",
          "tier": "good",
          "remember": "lv-e1-b",
          "face": "smile",
          "answer": [
            "벌써 방석을 차지하고 있겠네요.",
            "우리 자리도 그 옆에 나란히 그려 주세요."
          ]
        },
        {
          "say": "준비를 잠깐 멈추고 싶어요",
          "tier": "great",
          "remember": "lv-e1-c",
          "face": "calm",
          "answer": [
            "그럼 오늘은 목록을 접어요.",
            "일정을 지키려고 마음을 밀어붙이고 싶진 않아요."
          ]
        }
      ]
    },
    {
      "id": "lv-engaged-ring",
      "when": {
        "love": "engaged"
      },
      "open": [
        "좌판에서 반지를 만지작거리다 손님 계산을 틀렸어요.",
        "정확한 사람인 척하는 건 오늘로 끝일까요."
      ],
      "replies": [
        {
          "say": "내 앞에선 틀려도 돼요",
          "tier": "great",
          "remember": "lv-e2-a",
          "face": "shy",
          "answer": [
            "틀렸다고 떠나지 않을 사람이라니.",
            "그걸 믿는 연습은 계산보다 조금 오래 걸리겠어요."
          ]
        },
        {
          "say": "다시 세면 되죠",
          "tier": "good",
          "remember": "lv-e2-b",
          "face": "smile",
          "answer": [
            "그러네요. 고칠 수 있는 실수였어요.",
            "그런데도 숨기고 싶었던 마음은 처음 말하네요."
          ]
        },
        {
          "say": "긴장한 마음부터 돌볼까요",
          "tier": "great",
          "remember": "lv-e2-c",
          "face": "calm",
          "answer": [
            "차를 한 잔 마실까요. 이번엔 제가 고르지 않을게요.",
            "따뜻한 걸 마시면 말을 조금 더 할 수 있을 것 같아요."
          ]
        }
      ]
    },
    {
      "id": "lv-married-home",
      "when": {
        "love": "married"
      },
      "open": [
        "다녀왔어요. 식빵에 잼을 발라 줬는데 제 손가락에도 묻었네요.",
        "{me} 씨가 닦아 주려니까 장날 흥정하던 말이 전부 잊혔어요."
      ],
      "replies": [
        {
          "say": "손 줘요, 여기 묻었어요",
          "tier": "great",
          "remember": "lv-m1-a",
          "face": "shy",
          "answer": [
            "네. …깨끗해졌는데도 놓기가 싫네요.",
            "좌판에선 제가 먼저 손을 내밀었는데 집에선 자꾸 기다리게 돼요."
          ]
        },
        {
          "say": "내일도 잼을 묻혀 올 건가요",
          "tier": "good",
          "remember": "lv-m1-b",
          "face": "smile",
          "answer": [
            "그럴지도 모르죠. 매번 알아봐 줄 건가요?",
            "이런 핑계 없이도 곁에 오면 된다는 건 알고 있어요."
          ]
        },
        {
          "say": "오늘은 말없이 먹을까요",
          "tier": "great",
          "remember": "lv-m1-c",
          "face": "calm",
          "answer": [
            "좋아요. 제가 표정을 읽으려 애쓰지 않아도 되겠죠.",
            "이 집에서는 조용한 저녁도 괜찮겠네요."
          ]
        }
      ]
    },
    {
      "id": "lv-married-door",
      "when": {
        "love": "married"
      },
      "open": [
        "오늘은 각자 외출하네요. 문 앞에서 손이 멈췄어요.",
        "돌아올 시간을 묻는 게 걱정인지 간섭인지 헷갈려요."
      ],
      "replies": [
        {
          "say": "알려 주되 허락받진 말아요",
          "tier": "great",
          "remember": "lv-m2-a",
          "face": "shy",
          "answer": [
            "좋아요. 기다릴 마음과 붙잡을 마음을 구분할게요.",
            "문은 잠가도 우리 약속까지 잠그진 않겠어요."
          ]
        },
        {
          "say": "늦으면 저녁만 남겨 둬요",
          "tier": "good",
          "remember": "lv-m2-b",
          "face": "smile",
          "answer": [
            "잼도 따로 담아 둘게요.",
            "돌아온 이유를 캐묻기보다 배고픈지 물어보죠."
          ]
        },
        {
          "say": "오늘은 연락을 조금 쉬고 싶어요",
          "tier": "great",
          "remember": "lv-m2-c",
          "face": "calm",
          "answer": [
            "알겠어요. 답이 없는 시간을 나쁜 뜻으로 읽지 않을게요.",
            "돌아오면 개들 얘기부터 해도 좋아요."
          ]
        }
      ]
    },
    {
      id: 'dog-or-cat',
      open: '{me} 씨, 개가 좋아요, 고양이가 좋아요? 대답은 이미 알 것 같지만요.',
      replies: [
        { say: '당연히 개죠', tier: 'great', remember: 'dog-lover', answer: '역시요. 개는 솔직하고, 부르면 와요. {me} 씨도 그렇죠. 착해요.' },
        { say: '둘 다 좋아요', tier: 'good', answer: '욕심이 많네요. 나쁘지 않아요. 욕심 있는 손님은 계약을 잘 지켜요.' },
        { say: '고양이 쪽이에요', tier: 'meh', face: 'think', remember: 'cat-person', answer: '그렇군요. 고양이는 계약서에 서명을 안 해요. 그래도 기억해 둘게요.' },
      ],
    },
    {
      id: 'movie-ask',
      open: '이번 장날 끝나고 영화를 볼 거예요. {me} 씨도 같이 볼래요? 예, 아니면 멍?',
      replies: [
        { say: '멍', tier: 'great', face: 'smile', remember: 'movie-pal', answer: '…착해요. 그럼 계약 성립이에요. 자리는 제가 골라 둘게요.' },
        { say: '예, 좋아요', tier: 'good', remember: 'movie-pal', answer: '좋아요. 약속이에요. 늦으면 제가 냄새로 찾으러 갈 거예요.' },
        { say: '영화는 졸려서요', tier: 'meh', face: 'calm', answer: '졸리면 자도 돼요. 옆자리에서 자는 사람도 저는 좋아해요.' },
      ],
    },
    {
      id: 'eat-anything',
      open: '{me} 씨는 못 먹는 음식이 있어요? 저는 없어요. 국물까지 다 마셔요.',
      replies: [
        { say: '저도 다 잘 먹어요', tier: 'great', remember: 'eat-all', answer: '좋아요. 그럼 다음 장날엔 같이 먹으러 가요. 제가 가게를 정할게요.' },
        { say: '매운 건 조금 힘들어요', tier: 'good', answer: '알아 둘게요. 매운 건 제가 먹고, 순한 건 {me} 씨가 먹어요. 공평하죠.' },
        { say: '편식이 심해요', tier: 'meh', face: 'think', answer: '그렇군요. 괜찮아요. 맛있는 걸 모르는 사람은 가르치면 돼요.' },
      ],
    },
    {
      id: 'keep-word',
      open: '{me} 씨는 약속을 어겨 본 적 있어요? 솔직하게 말해도 괜찮아요.',
      replies: [
        { say: '지키려고 늘 애써요', tier: 'great', remember: 'keep-promise', answer: '알아요. 그런 사람에게서는 좋은 냄새가 나요. 지금처럼요.' },
        { say: '가끔 늦기는 해요', tier: 'good', face: 'smile', answer: '늦는 건 괜찮아요. 오기만 하면 돼요. 저는 기다리는 걸 잘해요.' },
        { say: '기억이 안 나요', tier: 'meh', face: 'calm', answer: '그래요? 저는 기억해요. 걱정 마요. 아직 나쁜 건 하나도 없어요.' },
      ],
    },
    {
      id: 'sit-down',
      open: '{me} 씨, 좌판 옆에 의자가 하나 있어요. 앉아 볼래요?',
      replies: [
        { say: '바로 앉는다', tier: 'great', face: 'smile', remember: 'sit-yes', answer: '착해요. 그 자리, 앞으로 {me} 씨 자리로 할게요.' },
        { say: '왜요? 무슨 일 있어요?', tier: 'good', answer: '아무 일도 없어요. 그냥 오래 서 있으면 다리가 아프잖아요.' },
        { say: '서 있을게요', tier: 'meh', face: 'calm', answer: '그래요. 의자는 기다릴 수 있어요. 저도요.' },
      ],
    },
    {
      id: 'your-smell',
      open: '{me} 씨에게서 무슨 냄새가 나는지 알아요? 처음 왔을 때부터 궁금했죠?',
      replies: [
        { say: '무슨 냄새인데요?', tier: 'great', remember: 'smell-me', answer: ['햇볕에 말린 이불 냄새요. 그리고 조금 흙냄새.', '…거짓말을 못 하는 사람 냄새예요. 좋은 거예요.'] },
        { say: '씻고 왔는데요', tier: 'good', face: 'laugh', answer: '씻어도 남는 냄새가 있어요. 사람마다 하나씩이요. 나쁜 뜻은 아니에요.' },
        { say: '좀 무서운데요', tier: 'meh', face: 'calm', answer: '무서워할 필요 없어요. 저는 그냥 기억할 뿐이에요.' },
      ],
    },
    {
      id: 'old-job',
      open: '예전에는 공공 기관에서 일했어요. 무슨 일이었는지 궁금해요?',
      replies: [
        { say: '말하고 싶을 때 들을게요', tier: 'great', face: 'smile', remember: 'old-job', answer: '…그 대답은 처음 들어 봐요. 좋아요. 그날이 오면 {me} 씨에게 먼저 할게요.' },
        { say: '무슨 일이었어요?', tier: 'good', face: 'think', answer: '사람들을 줄 세우는 일이요. 아, 서류 이야기예요. 정말이에요.' },
        { say: '별로 관심 없어요', tier: 'meh', answer: '편한 손님이네요. 궁금한 게 없는 사람은 계약도 빨라요.' },
      ],
    },
    {
      id: 'end-credits',
      open: '영화가 끝나고 자막이 올라갈 때, {me} 씨는 바로 일어나요?',
      replies: [
        { say: '끝까지 다 봐요', tier: 'great', remember: 'end-credits', answer: '저도 그래요. 불이 켜질 때까지 앉아 있는 사람, 좋아해요.' },
        { say: '재밌으면 남아요', tier: 'good', answer: '정직하네요. 재미없는 영화도 끝까지 보면 가끔 좋은 장면이 있어요.' },
        { say: '바로 나가요', tier: 'meh', face: 'calm', answer: '그렇군요. 그럼 나갈 때 제 몫 팝콘도 들고 나가 줘요.' },
      ],
    },
    {
      id: 'guess-price',
      open: '이 물건, 얼마일 것 같아요? 맞히면 조금 깎아 줄게요.',
      replies: [
        { say: '마키마 씨가 정한 값이요', tier: 'great', face: 'laugh', answer: '정답이에요. 값은 제가 정하고, {me} 씨는 믿으면 돼요. 착해요.' },
        { say: '깎아 주세요', tier: 'good', answer: '솔직해서 좋아요. 대신 다음 장날에도 와요. 그게 조건이에요.' },
        { say: '비싸 보이는데요', tier: 'meh', face: 'think', answer: '비싼 건 이유가 있어요. 쓰레쉬 씨 좌판과 비교해 봐도 좋아요.' },
      ],
    },
    {
      id: 'jam-reward',
      open: '착한 사람에게는 잼 바른 빵을 줘요. {me} 씨는 착한 사람이에요?',
      replies: [
        { say: '착하게 굴게요', tier: 'great', remember: 'jam-bread', face: 'smile', answer: '좋아요. 여기, 잼을 듬뿍 발랐어요. 계약 선금이에요.' },
        { say: '그건 마키마 씨가 정하죠', tier: 'good', face: 'laugh', answer: '맞아요. 잘 아네요. 오늘은 반 조각이에요. 나머지는 다음에요.' },
        { say: '빵은 별로예요', tier: 'meh', face: 'calm', answer: '그럼 제가 먹을게요. 상은 거절해도 기록은 남아요.' },
      ],
    },
    {
      id: 'harbor-dog',
      open: '항구에 떠돌이 개가 한 마리 있어요. 저처럼요. 밥 주러 같이 갈래요?',
      replies: [
        { say: '같이 가요', tier: 'great', remember: 'walk-dogs', face: 'smile', answer: '좋아요. 그 아이는 {me} 씨 냄새도 금방 외울 거예요. 저처럼요.' },
        { say: '이름은 있어요?', tier: 'good', face: 'think', answer: '아직 없어요. 이름을 붙이면 떠나기 어려워지니까요. 개도, 저도.' },
        { say: '개는 좀 무서워요', tier: 'meh', face: 'calm', answer: '괜찮아요. 개도 알아요. 무서워하는 사람에겐 천천히 다가가요.' },
      ],
    },
    {
      id: 'wanderer',
      open: '떠돌이는 돌아갈 곳이 없어요. {me} 씨는 돌아갈 곳이 있어요?',
      replies: [
        { say: '이 마을이면 좋겠어요', tier: 'great', remember: 'stay-here', face: 'shy', answer: '…그 말, 계약서에 적어 둘게요. 저도 넣어 줄 거죠?' },
        { say: '제 밭이 있어요', tier: 'good', answer: '좋은 곳이네요. 흙냄새가 {me} 씨랑 같아요. 거기가 맞아요.' },
        { say: '생각해 본 적 없어요', tier: 'meh', face: 'think', answer: '그럼 천천히 생각해요. 답이 나오면 제가 먼저 알게 될 거예요.' },
      ],
    },
    {
      id: 'contract-draft',
      when: { ch: 3 },
      open: '{me} 씨와 계약서를 하나 쓰고 싶어요. 조건은 아직 비밀이에요. 괜찮아요?',
      replies: [
        { say: '조건은 같이 정해요', tier: 'great', face: 'wow', answer: ['…같이요? 그런 계약은 해 본 적이 없어요.', '좋아요. 첫 줄은 맛있는 저녁으로 할게요.'] },
        { say: '마키마 씨라면 괜찮아요', tier: 'good', face: 'smile', answer: '믿어 주는 건 좋아요. 그래도 읽지 않고 서명하면 안 돼요. 저한테도요.' },
        { say: '조금 무서운데요', tier: 'meh', face: 'calm', answer: '무서우면 기다릴게요. 서두르는 계약은 좋은 계약이 아니에요.' },
      ],
    },
    {
      id: 'thresh-auction',
      open: ['다음 항구 경매에 오래된 오르골이 나온대요.', '쓰레쉬 씨도 노리고 있어요. {me} 씨는 누구 편이에요?'],
      replies: [
        { say: '마키마 씨 편이요', tier: 'great', face: 'smile', remember: 'auction-side', answer: ['착해요. 편을 고르는 건 계약의 시작이에요.', '경매 날엔 제 옆자리에 앉아요. 손은 들지 말고요.'] },
        { say: '둘 다 응원할래요', tier: 'good', face: 'think', answer: ['공평하네요. 쓰레쉬 씨도 그런 사람을 좋아해요.', '후후, 하고 웃겠죠. 그분 웃음은 값이 안 매겨져요.'] },
        { say: '오르골은 관심 없어요', tier: 'meh', face: 'calm', answer: '괜찮아요. 사실 저도 소리보다 누가 이길지가 더 궁금해요.' },
      ],
    },
    {
      id: 'volibas-tail',
      open: '볼리바스 씨가 또 제 뒤를 따라와요. {me} 씨라면 어떻게 할 것 같아요?',
      replies: [
        { say: '따뜻한 차를 건네요', tier: 'great', face: 'smile', remember: 'tea-volibas', answer: ['좋은 생각이에요. 따라오는 사람도 목이 마르니까요.', '다음엔 두 잔 들고 갈게요. 그분 얼굴이 볼만할 거예요.'] },
        { say: '모른 척해요', tier: 'good', face: 'calm', answer: '저도 그래요. 그분은 들키면 더 열심히 숨거든요. 성실한 분이에요.' },
        { say: '신고할래요', tier: 'meh', face: 'think', answer: ['순경 씨를 순경 씨한테요? 재밌네요.', '그분이 제일 곤란해할 거예요. 한 번 보고 싶긴 해요.'] },
      ],
    },
    {
      id: 'shinichi-file',
      open: ['신이치 씨가 제 수첩을 만들었대요. 제목이 수상한 행상인이래요.', '{me} 씨라면 그 수첩에 뭐라고 적을 거예요?'],
      replies: [
        { say: '잼을 아주 좋아함', tier: 'great', face: 'smile', remember: 'clue-jam', answer: ['…정확해요. 그 단서 하나로 꽤 멀리 갈 수 있어요.', '신이치 씨에게는 비밀로 해 줘요. 부탁이에요.'] },
        { say: '개를 좋아함', tier: 'good', face: 'think', answer: '그건 이미 적혀 있대요. 첫 장 첫 줄에요. 그분 눈이 좋아요.' },
        { say: '아무것도 모름', tier: 'meh', face: 'calm', answer: '그게 제일 정확한 기록이에요. 신이치 씨도 아직 그 줄이에요.' },
      ],
    },
    {
      id: 'muzan-deposit',
      open: ['무잔 씨는 돈을 맡기라고 하고, 저는 약속을 맡기라고 해요.', '{me} 씨는 어느 쪽에 뭘 맡길래요?'],
      replies: [
        { say: '약속은 마키마 씨한테요', tier: 'great', face: 'smile', remember: 'trust-promise', answer: ['좋아요. 약속엔 이자가 안 붙지만, 잃어버리지도 않아요.', '무잔 씨에겐 비밀이에요. 그분은 지는 걸 싫어하니까요.'] },
        { say: '돈은 은행에 둘래요', tier: 'good', face: 'think', answer: '현명해요. 돈은 그분이 저보다 잘 지켜요. 웃는 얼굴로요.' },
        { say: '아무것도 안 맡겨요', tier: 'meh', face: 'calm', answer: '조심성 많은 손님이네요. 그런 사람이 결국 큰 계약을 해요.' },
      ],
    },
    {
      id: 'one-scene',
      open: ['저는 재미없는 영화도 좋아해요. 한 장면만 좋으면 그날은 좋은 날이에요.', '{me} 씨는 요즘 마음에 남은 장면이 있어요?'],
      replies: [
        { say: '노을 지는 밭이요', tier: 'great', face: 'smile', remember: 'one-scene', answer: ['좋은 장면이에요. 그건 {me} 씨만 볼 수 있는 영화네요.', '언젠가 저도 그 자리에 앉혀 줘요. 끝까지 볼게요.'] },
        { say: '지금 이 대화요', tier: 'good', face: 'shy', answer: '…그런 대답은 반칙이에요. 그래도 기록해 둘게요.' },
        { say: '딱히 없어요', tier: 'meh', face: 'think', answer: '그럼 아직 상영 전인 거예요. 기다리면 와요. 저도 기다려요.' },
      ],
    },
    {
      id: 'route-week',
      open: '일요일엔 시장, 수요일과 토요일엔 항구에 있어요. 나머지 날엔 어디 있을까요?',
      replies: [
        { say: '비밀이라고 할 거죠?', tier: 'great', face: 'smile', remember: 'route-secret', answer: ['맞아요. 잘 아네요. 비밀은 같이 지키면 약속이 돼요.', '이제 {me} 씨는 그 약속의 반쪽이에요.'] },
        { say: '영화관이요?', tier: 'good', face: 'think', answer: '반은 맞았어요. 나머지 반은 맛있는 집이에요. 그게 다예요. 아마도요.' },
        { say: '궁금하지 않아요', tier: 'meh', face: 'calm', answer: '좋아요. 그래도 찾고 싶으면 장날에 와요. 저는 늘 거기 있어요.' },
      ],
    },
    {
      id: 'my-eyes',
      open: '{me} 씨, 제 눈을 오래 보네요. 동그란 무늬가 신기해요?',
      replies: [
        { say: '예뻐서 봤어요', tier: 'great', face: 'shy', remember: 'eyes-pretty', answer: ['…그런 말은 처음 들어요. 다들 금방 눈을 피하거든요.', '그럼 {me} 씨는 피하지 않기로 해요. 약속이에요.'] },
        { say: '빨려 들어갈 것 같아요', tier: 'good', face: 'smile', answer: '그런 일은 없어요. 그런 건 영화에만 있어요. 아마도요.' },
        { say: '조금 무서워요', tier: 'meh', face: 'sorry', answer: '그래요. 그럼 오늘은 제가 먼저 다른 곳을 볼게요. 괜찮아요.' },
      ],
    },
    {
      id: 'side-by-side',
      open: ['사람들은 저를 올려다보거나 내려다봐요. 옆에서 보는 사람은 드물어요.', '{me} 씨는 어느 쪽에서 저를 봐요?'],
      replies: [
        { say: '옆에서요', tier: 'great', face: 'shy', remember: 'side-by-side', answer: ['…옆이요. 그 자리는 어느 계약서에도 없는 자리예요.', '그래도 비워 둘게요. {me} 씨 몫으로요.'] },
        { say: '조금 올려다봐요', tier: 'good', face: 'think', answer: '정직하네요. 괜찮아요. 언젠가 제가 내려가서 옆에 서 볼게요.' },
        { say: '딱히 안 봤어요', tier: 'meh', face: 'calm', answer: '그렇군요. 보지 않는 사람도 있어야 해요. 그래야 저도 쉬어요.' },
      ],
    },
    {
      id: 'stamp',
      open: '저는 서류를 좋아해요. 도장 찍는 소리가 좋거든요. 예전 일 버릇이에요.',
      replies: [
        { say: '도장 하나 파 드릴까요?', tier: 'great', face: 'wow', remember: 'stamp-gift', answer: ['…제 도장이요? 그럼 첫 도장은 {me} 씨 계약서에 찍을게요.', '모양은 개 발바닥으로 해 줘요. 부탁이에요.'] },
        { say: '저는 서류가 싫어요', tier: 'good', face: 'smile', answer: '그럼 제가 천천히 읽어 줄게요. 서명은 {me} 씨가 직접 해요.' },
        { say: '무슨 일이었는데요?', tier: 'meh', face: 'calm', answer: '서류로 하는 일이었어요. 그 이상은 서류 밖의 이야기예요.' },
      ],
    },
    {
      id: 'small-dream',
      open: ['{me} 씨, 작은 소원이 있어요? 크지 않은 걸로요.', '저는 큰 소원보다 작은 소원을 이뤄 주는 걸 좋아해요.'],
      replies: [
        { say: '잼 바른 빵 매일 먹기', tier: 'great', face: 'smile', remember: 'small-dream', answer: ['좋은 소원이에요. 작고, 진짜예요.', '그건 제가 이뤄 줄 수 있어요. 조건은 매일 오는 거예요.'] },
        { say: '마을 모두 행복하기', tier: 'good', face: 'think', answer: '좋아요. 조금 크지만, 나눠서 이루면 작아져요.' },
        { say: '소원 같은 건 없어요', tier: 'meh', face: 'calm', answer: '그럼 하나 생길 때까지 기다릴게요. 생기면 바로 알 거예요.' },
      ],
    },
    {
      id: 'lie-smell',
      open: '거짓말에도 냄새가 있어요. {me} 씨는 오늘 거짓말을 했어요?',
      replies: [
        { say: '하나도 안 했어요', tier: 'great', face: 'smile', remember: 'honest', answer: ['알아요. 물어본 건 대답하는 얼굴이 보고 싶어서였어요.', '착해요. 정직한 사람은 대답이 빨라요.'] },
        { say: '작은 건 했어요', tier: 'good', face: 'think', answer: '정직하네요. 작은 거짓말은 덜 익은 과일 냄새가 나요. 괜찮아요.' },
        { say: '마키마 씨는요?', tier: 'meh', face: 'calm', answer: '저는 거짓말을 안 해요. 말하지 않을 뿐이에요. 그건 다른 거예요.' },
      ],
    },
    {
      id: 'please-order',
      open: '제가 부탁하면 다들 들어줘요. 이상하죠. {me} 씨도 그래요?',
      replies: [
        { say: '부탁이면 들어줘요', tier: 'great', face: 'smile', remember: 'please-yes', answer: ['착해요. 그럼 첫 부탁이에요. 오늘 저녁 맛있게 먹기.', '그게 다예요. 어렵지 않죠?'] },
        { say: '내용 들어 보고요', tier: 'good', face: 'think', answer: '좋아요. 그런 사람이 있어야 저도 부탁을 고르게 돼요. 고마워요.' },
        { say: '명령 같아서 싫어요', tier: 'meh', face: 'sorry', answer: '…그렇게 들렸군요. 그럼 다음엔 정말로 물어볼게요.' },
      ],
    },
    {
      id: 'praise',
      open: '칭찬받는 거 좋아해요? 저는 칭찬을 짧게 해요. 착해요, 이렇게요.',
      replies: [
        { say: '한 번 더 해 주세요', tier: 'great', face: 'smile', remember: 'praise-me', answer: ['착해요. 이건 덤이에요. 두 번은 잘 안 해요.', '…{me} 씨는 칭찬을 들으면 귀가 빨개지네요.'] },
        { say: '개한테 하는 말 같아요', tier: 'good', face: 'think', answer: '맞아요. 개한테 하는 말이 제일 진심이거든요. 칭찬이에요.' },
        { say: '칭찬은 부끄러워요', tier: 'meh', face: 'calm', answer: '그럼 몰래 할게요. 들리지 않게요. 그래도 알 거예요.' },
      ],
    },
    {
      id: 'call-name',
      open: '{me} 씨라고 부르는 게 좋아요? 가끔은 군이라고 불러 볼까 해요.',
      replies: [
        { say: '편하게 불러 주세요', tier: 'great', face: 'smile', remember: 'call-free', answer: ['그럼 그날 기분대로 할게요. 대신 대답은 늘 해 줘요.', '부르면 오는 것. 그게 조건이에요.'] },
        { say: '씨가 좋아요', tier: 'good', face: 'calm', answer: '알았어요, {me} 씨. 이 부름은 바꾸지 않을게요.' },
        { say: '이름만 불러 주세요', tier: 'meh', face: 'think', answer: '…그건 아직이에요. 이름만 부르는 건 꽤 큰 계약이거든요.' },
      ],
    },
    {
      id: 'fav-season',
      open: '{me} 씨는 어느 계절이 좋아요? 저는 맛있는 게 많은 계절이요. 그러니까 전부요.',
      replies: [
        { say: '가을이요', tier: 'great', face: 'smile', remember: 'autumn-pal', answer: ['좋은 계절이에요. 군고구마와 긴 밤. 영화가 늘어나요.', '가을 장날엔 {me} 씨 몫을 따로 남길게요.'] },
        { say: '봄이요', tier: 'good', face: 'smile', answer: '딸기 계절이네요. 잼이 맛있어지죠. 좋은 선택이에요.' },
        { say: '여름이요', tier: 'meh', face: 'calm', answer: '여름엔 음식이 빨리 상해요. 그래서 빨리 먹어요. 나쁘지 않아요.' },
      ],
    },
    {
      id: 'cooking',
      open: '저는 요리는 잘 안 해요. 먹는 건 잘하는데요. {me} 씨는 요리해요?',
      replies: [
        { say: '제가 해 드릴게요', tier: 'great', face: 'wow', remember: 'cook-for', answer: ['…저한테요? 그럼 계약이에요. 메뉴는 {me} 씨가 정해요.', '남김없이 먹을게요. 그건 약속할 수 있어요.'] },
        { say: '같이 배워요', tier: 'good', face: 'smile', answer: '좋아요. 칼은 {me} 씨가 들고, 간은 제가 볼게요. 혀는 정확해요.' },
        { say: '저도 못 해요', tier: 'meh', face: 'calm', answer: '그럼 둘 다 사 먹으면 돼요. 맛있는 가게를 아는 건 제 일이에요.' },
      ],
    },
    {
      id: 'stall-goods',
      open: '좌판 물건을 어디서 구해 오냐고 다들 물어요. {me} 씨도 궁금하죠?',
      replies: [
        { say: '좋은 물건이면 돼요', tier: 'great', face: 'smile', remember: 'no-ask', answer: ['좋은 손님이에요. 출처보다 쓰임이 중요하죠.', '그래서 {me} 씨에게는 좋은 것만 보여 줄게요.'] },
        { say: '조금 궁금해요', tier: 'good', face: 'think', answer: '여러 곳에서요. 약속을 지킨 사람들이 맡기고 가요. 그 정도만요.' },
        { say: '혹시 수상한 데서요?', tier: 'meh', face: 'calm', answer: ['볼리바스 씨도 똑같이 물었어요.', '영수증은 전부 있어요. 한 장씩 보여 줄까요? 오래 걸려요.'] },
      ],
    },
    {
      id: 'old-job-more',
      when: { mem: 'old-job', ch: 4 },
      open: ['약속했죠. 말하고 싶을 때 들려주기로요. 조금만 할게요.', '예전엔 사람들을 알맞은 자리에 앉히는 일을 했어요. 서류로요.'],
      replies: [
        { say: '그래서 의자를 권하는군요', tier: 'great', face: 'think', answer: ['…그러네요. 버릇이었어요. 지금은 그냥 쉬라는 뜻이에요.', '{me} 씨 의자만큼은 일이 아니에요. 정말로요.'] },
        { say: '힘든 일이었어요?', tier: 'good', face: 'sorry', answer: ['힘든지도 몰랐어요. 다들 앉으라면 앉았으니까요.', '이 마을엔 안 앉는 사람도 있어서 좋아요.'] },
        { say: '이제 그만 들을게요', tier: 'meh', face: 'calm', answer: '좋아요. 오늘은 여기까지가 딱 좋아요. 들어 줘서 고마워요.' },
      ],
    },
    {
      id: 'hold-hand',
      when: { love: 'dating' },
      open: '연인은 손을 잡는다고 들었어요. 계약서엔 없는 조항이에요. 어떻게 할래요?',
      replies: [
        { say: '지금 잡을게요', tier: 'great', face: 'shy', remember: 'hand-hold', answer: ['…따뜻하네요. 냄새보다 이게 더 정확해요.', '놓는 건 {me} 씨가 정해요. 저는 안 놓을 거니까요.'] },
        { say: '조항에 넣어요', tier: 'good', face: 'smile', answer: '좋아요. 제일 첫 줄에 넣을게요. 매일 이행해야 해요.' },
        { say: '사람 많은 데선 싫어요', tier: 'meh', face: 'calm', answer: '그럼 영화관 어둠 속에서요. 거긴 아무도 안 봐요.' },
      ],
    },
    {
      id: 'future-dogs',
      when: { love: 'dating' },
      open: '나중에 개를 키운다면 {me} 씨는 몇 마리가 좋아요? 저는 많을수록 좋아요.',
      replies: [
        { say: '마당 가득이요', tier: 'great', face: 'smile', remember: 'future-dogs', answer: ['좋아요. 이름은 같이 지어요. 한 마리씩 천천히요.', '계약서 둘째 줄이 정해졌네요.'] },
        { say: '한 마리면 충분해요', tier: 'good', face: 'think', answer: '한 마리를 오래요. 그것도 좋아요. 그 아이는 행복하겠네요.' },
        { say: '털 청소는 누가 해요?', tier: 'meh', face: 'calm', answer: '…그건 계약서에서 빼 둘게요. 나중에 다시 이야기해요.' },
      ],
    },
  ],
  openers: [
    {
      id: 'op-our-vows',
      when: { love: 'married', weddingToday: true, noMem: 'lv-our-vows' },
      open: '결혼 계약에 서명하고 보니 한 줄이 모자라네요. 둘만 있을 때 부를 이름이요.',
      replies: [
        { say: '오늘은 당신이라고 불러 볼까요?', tier: 'great', face: 'shy', remember: 'lv-our-vows', answer: '…조금 낯서네요. 한 번 더 들으면 마음에 들 것 같은데요.' },
        { say: '그건 둘만의 비밀로 둬요', tier: 'great', face: 'smile', remember: 'lv-our-vows', answer: '좋아요. 종이에는 남기지 말죠. 제게만 살짝 알려 줘요.' },
      ],
    },
    {
      id: 'op-rain',
      when: { weather: ['rain', 'storm'] },
      open: '비 냄새가 나요. {me} 씨, 우산 없이 왔네요. 천막 아래로 와 볼래요?',
      replies: [
        { say: '고마워요, 들어갈게요', tier: 'great', face: 'smile', answer: '착해요. 물건도 사람도 젖으면 안 되니까요. 그칠 때까지 같이 있어요.' },
        { say: '비 오는 날 좋아요', tier: 'good', answer: '저도요. 빗소리가 나면 사람들이 천천히 걸어요. 다 잘 보여요.' },
        { say: '금방 갈 거예요', tier: 'meh', face: 'calm', answer: '그래요. 그럼 이 천 한 장 가져가요. 돌려주는 건 다음 장날이에요.' },
      ],
    },
    {
      id: 'op-snow',
      when: { weather: 'snow' },
      open: '눈이 왔네요. 발자국을 보면 누가 어디를 다녀갔는지 다 알아요. {me} 씨 것도요.',
      replies: [
        { say: '어묵 사 드릴게요', tier: 'great', face: 'smile', answer: '좋아요. 눈 오는 날 어묵은 계약 없이도 받아요. 국물까지요.' },
        { say: '제가 어디 갔는데요?', tier: 'good', face: 'think', answer: '밭에 들렀다가 광장을 지나 여기로요. 맞죠? 틀린 적은 없어요.' },
        { say: '추워서 싫어요', tier: 'meh', face: 'calm', answer: '그럼 손을 주머니에 넣어요. 오늘은 그게 제 부탁이에요.' },
      ],
    },
    {
      id: 'op-night',
      when: { time: 'night' },
      open: '밤이네요. 오늘은 영화를 세 편 봤어요. 네 번째를 고르는 중이에요.',
      replies: [
        { say: '같이 골라 드릴까요?', tier: 'great', remember: 'movie-pal', answer: '좋아요. {me} 씨가 고른 걸로 볼게요. 재미없어도 끝까지요.' },
        { say: '안 졸려요?', tier: 'good', face: 'calm', answer: '아직이요. 재미없는 영화를 보면 오히려 정신이 맑아져요.' },
        { say: '저는 자러 갈게요', tier: 'meh', answer: '잘 자요, {me} 씨. 돌아가는 길은 밝은 쪽으로 가요.' },
      ],
    },
    {
      id: 'op-festival',
      when: { festival: true },
      open: '축제 날이에요. 음식 좌판이 전부 몇 개인지 세어 봤어요. 오늘 다 먹을 거예요.',
      replies: [
        { say: '저도 따라갈게요', tier: 'great', face: 'laugh', answer: '좋아요. 첫 접시는 제가, 두 번째는 {me} 씨가 사는 계약이에요.' },
        { say: '다 먹을 수 있어요?', tier: 'good', face: 'smile', answer: '먹을 수 있어요. 남기는 건 음식과의 약속을 어기는 거니까요.' },
        { say: '사람이 너무 많아요', tier: 'meh', face: 'calm', answer: '그럼 제 뒤에 붙어요. 신기하게도 사람들이 길을 비켜 줘요.' },
      ],
    },
    {
      id: 'op-fish',
      when: { fish: true },
      open: '{me} 씨에게서 바다 냄새가 나요. 오늘 {fish}, 잡았죠? 회로 먹으면 맛있겠네요.',
      replies: [
        { say: '한 점 드릴게요', tier: 'great', answer: '착해요. 그럼 간장은 제가 준비할게요. 이건 거래가 아니라 상이에요.' },
        { say: '팔면 얼마 쳐 줘요?', tier: 'good', face: 'think', answer: '좋은 값이요. {me} 씨에게만요. 다른 사람에게는 비밀이에요.' },
        { say: '그냥 제가 먹을래요', tier: 'meh', face: 'calm', answer: '그래요. 맛있게 먹어요. 저는 냄새만으로도 조금 행복해요.' },
      ],
    },
    {
      id: 'op-bigfish',
      when: { bigFish: true },
      open: '항구가 시끄럽네요. 오늘 큰 물고기를 낚은 사람이 {me} 씨죠? 알고 있었어요.',
      replies: [
        { say: '같이 먹어요', tier: 'great', face: 'smile', answer: '좋은 대답이에요. 이런 건 팔지 말고 나눠 먹는 거예요. 약속해요.' },
        { say: '어떻게 알았어요?', tier: 'good', face: 'laugh', answer: '냄새요. 그리고 {me} 씨 얼굴이요. 숨길 생각이 없었잖아요.' },
      ],
    },
    {
      id: 'op-harvest',
      when: { harvest: true },
      open: '흙냄새가 나요. 오늘 밭일을 했군요. 작물은 주인을 닮는다던데요.',
      replies: [
        { say: '좋은 걸로 가져올게요', tier: 'great', answer: '좋아요. 계약해요. 제일 잘 자란 걸로요. {me} 씨는 좋은 걸 고를 줄 알아요.' },
        { say: '허리가 아파요', tier: 'good', face: 'sorry', answer: '그럼 앉아 볼래요? 의자는 비워 뒀어요. 오늘은 쉬는 게 일이에요.' },
        { say: '그냥 그랬어요', tier: 'meh', face: 'calm', answer: '그런 날도 있죠. 흙은 그래도 다 기억해요. 저처럼요.' },
      ],
    },
    {
      id: 'op-gold',
      when: { gold: true },
      open: '반짝이는 냄새가 나요. 오늘 금별 작물을 거뒀군요. 계약할까요?',
      replies: [
        { say: '마키마 씨한테만 보여 줄게요', tier: 'great', face: 'shy', answer: '…좋아요. 저한테만이요. 그런 조건은 마음에 들어요.' },
        { say: '얼마에 사 줄 건데요?', tier: 'good', face: 'think', answer: '좋은 값이요. 하지만 이건 팔지 말고 맛있게 먹는 걸 권해요.' },
      ],
    },
    {
      id: 'op-low',
      when: { mood: 'low' },
      open: '{me} 씨, 기운이 없는 냄새가 나요. 숨겨도 알아요. 맛있는 거 먹으러 가요.',
      replies: [
        { say: '네, 같이 가요', tier: 'great', face: 'smile', answer: '착해요. 따뜻한 국물로 할게요. 오늘은 아무것도 묻지 않아요.' },
        { say: '그냥 좀 지쳤어요', tier: 'good', answer: '알아요. 그럼 여기 앉아요. 잼 바른 빵 하나 줄게요. 명령이에요.' },
        { say: '혼자 있고 싶어요', tier: 'meh', face: 'calm', answer: '그래요. 대신 내일은 꼭 들러요. 그게 오늘의 조건이에요.' },
      ],
    },
    {
      id: 'op-wedding',
      when: { news: 'wedding' },
      open: '오늘 광장에서 결혼식이 있었대요. 평생 계약이네요. 음식은 맛있었을까요.',
      replies: [
        { say: '남은 음식 얻어 올까요?', tier: 'great', face: 'laugh', answer: '좋은 생각이에요. 착해요. 축하는 배부르게 하는 거니까요.' },
        { say: '부럽네요', tier: 'good', face: 'think', answer: '그래요? 그 냄새, 기억해 둘게요. 언젠가 쓸모가 있을 것 같아요.' },
        { say: '결혼은 잘 모르겠어요', tier: 'meh', face: 'calm', answer: '모르는 계약은 서두르지 않는 게 좋아요. 현명하네요.' },
      ],
    },
    {
      id: 'op-muzan',
      when: { bond: 'muzan' },
      open: '{other} 씨를 만났군요. 그분 냄새가 조금 묻어 있어요. 무슨 값을 불렀어요?',
      replies: [
        { say: '마키마 씨 이야기를 했어요', tier: 'great', face: 'smile', answer: '그렇겠죠. 그분은 저를 읽고 싶어 해요. 못 읽지만요. 저도 그분을 못 읽어요. 공평하죠.' },
        { say: '주식 이야기만 했어요', tier: 'good', answer: '그분 웃음은 저도 계산이 안 돼요. 그래서 거래할 때마다 재밌어요.' },
        { say: '아무 말도 안 할래요', tier: 'meh', face: 'calm', answer: '좋아요. 입이 무거운 사람은 좋은 손님이에요. 어느 쪽에게나요.' },
      ],
    },
    {
      id: 'op-thresh',
      when: { bond: 'thresh' },
      open: '{other} 씨 가게에 다녀왔네요. 이번 경매에 낼 물건, 혹시 봤어요?',
      replies: [
        { say: '봤지만 비밀이에요', tier: 'great', face: 'laugh', answer: '착해요. 그런데 이미 알고 있어요. {me} 씨 얼굴이 말해 줬거든요.' },
        { say: '반짝이는 등불이었어요', tier: 'good', face: 'think', answer: '그분은 모으고, 저는 약속을 모아요. 이번엔 누가 이길까요.' },
        { say: '잘 모르겠어요', tier: 'meh', answer: '괜찮아요. 경매 날 제 옆에 앉아 있기만 하면 돼요.' },
      ],
    },
    {
      id: 'op-volibas',
      when: { bond: 'volibas' },
      open: '{other} 씨가 오늘도 뒤에서 보고 있어요. 돌아보지는 마요. 그분이 민망해하니까요.',
      replies: [
        { say: '인사라도 해 드릴까요?', tier: 'great', face: 'laugh', answer: '좋아요. 그분은 손을 흔들면 더 숨어요. 그게 귀여워요.' },
        { say: '왜 지켜보는 거예요?', tier: 'good', face: 'think', answer: '제가 수상하대요. 맞는 말이에요. 그래서 성실한 순경 씨를 좋아해요.' },
        { say: '저도 수상해 보여요?', tier: 'meh', face: 'calm', answer: '아니요. {me} 씨는 수상한 냄새가 안 나요. 그게 조금 아쉬워요.' },
      ],
    },
    {
      id: 'op-shinichi',
      when: { bond: 'shinichi' },
      open: '{other} 씨가 또 제 수첩을 쓰고 있대요. 제가 어디서 왔는지 추리 중이라나요.',
      replies: [
        { say: '정답에 가까워요?', tier: 'great', face: 'smile', answer: '조금씩요. 그래서 좋아해요. 끝까지 보는 사람은 드물거든요.' },
        { say: '말해 주면 되잖아요', tier: 'good', answer: '그럼 그분이 재미없어해요. 추리는 영화처럼 끝까지 가야 맛있어요.' },
        { say: '둘 다 이상해요', tier: 'meh', face: 'laugh', answer: '맞아요. 이상한 사람 둘이 사이좋은 마을은 좋은 마을이에요.' },
      ],
    },
    {
      id: 'op-storm',
      when: { weather: 'storm' },
      open: '폭풍이네요. 오늘 항구엔 배가 안 들어와요. 그래서 {me} 씨를 기다렸어요.',
      replies: [
        { say: '같이 있어 드릴게요', tier: 'great', face: 'smile', answer: ['착해요. 폭풍이 지나갈 때까지만요.', '…아니, 조금 더 있어도 돼요. 그건 조건에 없으니까요.'] },
        { say: '천막은 묶었어요?', tier: 'good', face: 'think', answer: '두 번 묶었어요. 걱정해 주는 냄새, 좋네요. 기억해 둘게요.' },
        { say: '무서운 날이에요', tier: 'meh', face: 'calm', answer: '무서울 땐 천둥 사이를 세어 봐요. 세다 보면 멀어져요.' },
      ],
    },
    {
      id: 'op-sunny',
      when: { weather: 'sunny', time: ['day', 'evening'] },
      open: '맑네요. 이런 날은 개들이 꼬리를 제일 높이 들어요. {me} 씨도 기분 좋죠?',
      replies: [
        { say: '산책 가요', tier: 'great', face: 'smile', answer: ['좋아요. 목줄은 필요 없어요.', '옆에서 걸으면 돼요. {me} 씨는 그걸 잘하니까요.'] },
        { say: '조금 덥네요', tier: 'good', face: 'calm', answer: '그럼 그늘로 와요. 제 천막 아래가 마을에서 제일 시원해요.' },
        { say: '그냥 그래요', tier: 'meh', face: 'think', answer: '그런가요. 냄새는 아니라고 하는데요. 뭐, 믿어 줄게요.' },
      ],
    },
    {
      id: 'op-cloudy',
      when: { weather: 'cloudy' },
      open: '흐리네요. 이런 날 영화관은 붐벼요. 저는 제일 앞자리를 맡아 뒀어요.',
      replies: [
        { say: '저도 갈래요', tier: 'great', face: 'smile', answer: ['그럴 줄 알았어요. {me} 씨 자리도 맡았어요. 바로 옆이에요.', '앞자리는 목이 아파요. 그래도 화면밖에 안 보여서 좋아요.'] },
        { say: '뒷자리가 편한데요', tier: 'good', face: 'calm', answer: '그럼 저는 앞에서, {me} 씨는 뒤에서 봐요. 끝나고 만나요.' },
        { say: '흐린 날은 졸려요', tier: 'meh', face: 'calm', answer: '자도 돼요. 영화관은 자는 사람에게도 열려 있어요.' },
      ],
    },
    {
      id: 'op-dawn',
      when: { time: 'dawn' },
      open: '이른 새벽이네요. 저는 항구 떠돌이 개한테 밥을 주러 가는 길이에요.',
      replies: [
        { say: '저도 따라갈게요', tier: 'great', face: 'smile', answer: ['착해요. 그 아이는 새벽에 오는 사람을 제일 반겨요.', '밥그릇은 {me} 씨가 들어요. 부탁이에요.'] },
        { say: '부지런하시네요', tier: 'good', face: 'calm', answer: '맛있는 걸 기다리는 쪽은 늘 일찍 일어나요. 개도, 저도요.' },
        { say: '너무 졸려요', tier: 'meh', face: 'calm', answer: '그럼 들어가서 자요. 그 아이한테는 {me} 씨 안부를 전해 둘게요.' },
      ],
    },
    {
      id: 'op-evening',
      when: { time: 'evening' },
      open: '저녁 장이 파할 시간이에요. 남은 물건은 싸게 줄게요. 오늘만이요.',
      replies: [
        { say: '정리 도와드릴까요?', tier: 'great', face: 'smile', answer: ['좋아요. 천막 끝을 잡아 줘요. 둘이면 금방이에요.', '다 끝나면 붕어빵 반 봉지. 그게 품삯이에요.'] },
        { say: '하나 사 갈게요', tier: 'good', face: 'smile', answer: '착해요. 마지막 손님은 늘 기억해요. 좋은 쪽으로요.' },
        { say: '저녁 먹으러 가요', tier: 'meh', face: 'calm', answer: '그래요. 맛있게 먹어요. 무엇을 먹었는지는 내일 냄새로 알 거예요.' },
      ],
    },
    {
      id: 'op-spring',
      when: { season: 'spring' },
      open: '봄이에요. 딸기가 나오면 잼을 만들 거예요. {me} 씨도 한 병 계약할래요?',
      replies: [
        { say: '두 병이요', tier: 'great', face: 'smile', answer: '욕심이 좋네요. 한 병은 {me} 씨, 한 병은 같이 나눠 먹는 걸로요.' },
        { say: '만드는 거 도울게요', tier: 'good', face: 'smile', answer: '좋아요. 딸기 꼭지는 {me} 씨가 따요. 맛보기는 제가 할게요.' },
        { say: '잼은 너무 달아요', tier: 'meh', face: 'calm', answer: '그럼 덜 단 걸로 하나 따로 만들게요. 계약은 맞춰 가는 거예요.' },
      ],
    },
    {
      id: 'op-summer',
      when: { season: 'summer' },
      open: '여름밤엔 광장에서 야외 영화를 틀었으면 좋겠어요. {me} 씨도 그렇죠?',
      replies: [
        { say: '돗자리 챙길게요', tier: 'great', face: 'smile', answer: ['좋아요. 수박도요.', '끝까지 보는 사람에겐 제일 단 조각을 줄게요. {me} 씨 몫이에요.'] },
        { say: '모기가 많을 텐데요', tier: 'good', face: 'think', answer: '모기도 영화를 좋아해요. 그 정도는 같이 보는 값이에요.' },
        { say: '더워서 싫어요', tier: 'meh', face: 'calm', answer: '그럼 밤바람 부는 날로 할게요. 날짜는 제가 정할게요.' },
      ],
    },
    {
      id: 'op-autumn',
      when: { season: 'autumn' },
      open: '가을이네요. 군고구마 냄새를 따라 걷다 보면 늘 맛있는 게 있어요.',
      replies: [
        { say: '같이 따라가 봐요', tier: 'great', face: 'smile', answer: '좋아요. 오늘은 냄새가 두 갈래예요. 둘 다 가 볼 거예요.' },
        { say: '군밤이 더 좋아요', tier: 'good', face: 'think', answer: '그것도 좋아요. 고구마는 저, 밤은 {me} 씨. 공평하죠.' },
        { say: '배가 안 고파요', tier: 'meh', face: 'calm', answer: '가을엔 금방 고파져요. 기다릴게요. 오래 걸리지 않아요.' },
      ],
    },
    {
      id: 'op-winter',
      when: { season: 'winter' },
      open: '겨울엔 좌판 옆에 화로를 둬요. {me} 씨, 손 녹이고 가요.',
      replies: [
        { say: '고마워요, 따뜻해요', tier: 'great', face: 'smile', answer: ['착해요. 손을 이렇게 펴요. 그래야 빨리 녹아요.', '…{me} 씨 손은 차가운데 냄새는 따뜻하네요.'] },
        { say: '고구마도 구워요?', tier: 'good', face: 'think', answer: '구울 수 있어요. 하나는 제 거, 하나는 {me} 씨 거예요. 계약 끝.' },
        { say: '금방 갈게요', tier: 'meh', face: 'calm', answer: '그래요. 그래도 장갑은 끼고 가요. 오늘 제 부탁은 그거예요.' },
      ],
    },
    {
      id: 'op-bday',
      when: { bday: true },
      open: ['오늘 {me} 씨 생일이죠. 냄새가 아니라 달력으로 알았어요.', '원하는 걸 하나 말해 봐요. 오늘은 제가 들어줄 차례예요.'],
      replies: [
        { say: '같이 영화 봐요', tier: 'great', face: 'shy', answer: ['…그건 제 소원이기도 한데요. 좋아요. 오늘은 {me} 씨가 골라요.', '생일 축하해요, {me} 씨. 진심이에요.'] },
        { say: '잼 바른 빵이요', tier: 'good', face: 'smile', answer: '착한 소원이에요. 오늘은 반 조각 말고 한 장 통째로요.' },
        { say: '마키마 씨 생일은요?', tier: 'meh', face: 'think', answer: '비밀이에요. 오늘은 {me} 씨 날로 충분해요.' },
      ],
    },
    {
      id: 'op-news-bday',
      when: { news: 'birthday' },
      open: '오늘 마을에 생일인 사람이 있대요. 선물은 먹을 걸로 고르면 실패가 없어요.',
      replies: [
        { say: '뭐가 좋을까요?', tier: 'great', face: 'think', answer: ['케이크요. 나눌 수 있는 거요.', '나누는 선물은 기억에 오래 남아요. 계약처럼요.'] },
        { say: '마키마 씨도 축하해요?', tier: 'good', face: 'smile', answer: '그럼요. 생일은 한 해짜리 계약을 갱신하는 날이에요. 축하해야죠.' },
        { say: '저랑은 상관없어요', tier: 'meh', face: 'calm', answer: '그래요. 그래도 축하는 공짜예요. 남는 장사죠.' },
      ],
    },
    {
      id: 'op-legend',
      when: { news: 'legend' },
      open: '항구가 술렁여요. 누가 전설의 물고기를 낚았대요. 회 맛이 궁금하네요.',
      replies: [
        { say: '구경 가요', tier: 'great', face: 'smile', answer: '좋아요. 저는 냄새부터 맡아 볼게요. {me} 씨는 낚은 사람 표정을 봐요.' },
        { say: '먹으면 안 될걸요', tier: 'good', face: 'think', answer: '그렇죠. 전설은 박물관 몫이에요. 그래도 궁금한 건 어쩔 수 없어요.' },
        { say: '부럽네요', tier: 'meh', face: 'calm', answer: '{me} 씨 차례도 와요. 그날은 제가 제일 먼저 알 거예요.' },
      ],
    },
    {
      id: 'op-museum',
      when: { recent: 'museum' },
      open: '오래된 종이와 나무 냄새가 나요. {me} 씨, 박물관에 기증했군요.',
      replies: [
        { say: '모두 볼 수 있게요', tier: 'great', face: 'smile', answer: '착해요. 혼자 갖는 것보다 나누는 쪽이 오래가요. 약속도요.' },
        { say: '어떻게 알았어요?', tier: 'good', face: 'think', answer: '소매에 먼지가 묻었어요. 그리고 얼굴이 뿌듯해 보여요.' },
        { say: '둘 데가 없어서요', tier: 'meh', face: 'calm', answer: '이유는 상관없어요. 결과가 좋으면 좋은 거예요.' },
      ],
    },
    {
      id: 'op-friend-wedding',
      when: { friendNews: 'wedding' },
      open: '{me} 씨 친구가 결혼한대요. 평생 계약의 증인이 되는 날이네요.',
      replies: [
        { say: '축하하러 갈 거예요', tier: 'great', face: 'smile', answer: '좋아요. 축하는 직접 가서 하는 게 제일이에요. 잼 한 병 들고 가요.' },
        { say: '조금 쓸쓸해요', tier: 'good', face: 'sorry', answer: ['알아요. 친구가 새 계약을 하면 그래요.', '그래도 {me} 씨와의 옛 약속은 그대로 남아요.'] },
        { say: '선물을 못 골랐어요', tier: 'meh', face: 'think', answer: '먹을 걸로 해요. 실패가 없어요. 제 좌판에 좋은 게 있어요.' },
      ],
    },
    {
      id: 'op-high',
      when: { mood: 'high' },
      open: '{me} 씨, 오늘 기분 좋은 냄새가 나요. 무슨 좋은 일이 있었어요?',
      replies: [
        { say: '마키마 씨 만나서요', tier: 'great', face: 'shy', answer: '…그건 계산에 없던 대답이에요. 좋아요. 받아 둘게요.' },
        { say: '날씨가 좋아서요', tier: 'good', face: 'smile', answer: '단순한 이유가 제일 오래가요. 좋은 하루예요.' },
        { say: '비밀이에요', tier: 'meh', face: 'calm', answer: '그래요. 저도 비밀은 좋아해요. 그래도 곧 알게 될 거예요.' },
      ],
    },
    {
      id: 'op-voyage',
      when: { recent: 'voyage' },
      open: '먼바다 냄새가 나요. 큰 배를 탔군요. 무사히 돌아온 것, 잘했어요.',
      replies: [
        { say: '돌아온다고 했잖아요', tier: 'great', face: 'smile', answer: ['…그랬죠. 지켰네요. 착해요.', '돌아오는 사람은 제일 좋은 계약 상대예요.'] },
        { say: '바다엔 냄새가 없죠?', tier: 'good', face: 'think', answer: '맞아요. 그래서 바다 위는 불편해요. {me} 씨가 거기 있으면 더요.' },
        { say: '배멀미 했어요', tier: 'meh', face: 'sorry', answer: '그럼 따뜻한 국물 먹어요. 제가 아는 집이 있어요. 오늘은 거기예요.' },
      ],
    },
    {
      id: 'op-stock-up',
      when: { recent: 'stockUp' },
      open: '{me} 씨, 주식으로 벌었군요. 무잔 씨가 웃으면서 장부를 보고 있었어요.',
      replies: [
        { say: '맛있는 거 살게요', tier: 'great', face: 'smile', answer: '착해요. 번 날 나누는 사람은 다음에도 벌어요. 제 생각이에요.' },
        { say: '운이 좋았어요', tier: 'good', face: 'think', answer: '무잔 씨는 실력이라고 하겠죠. 저는 냄새라고 하겠지만요.' },
        { say: '더 넣어 볼래요', tier: 'meh', face: 'calm', answer: '좋아요. 그런데 오늘 번 건 반만 넣어요. 부탁이에요.' },
      ],
    },
    {
      id: 'op-stock-down',
      when: { recent: 'stockDown' },
      open: '{me} 씨, 주식으로 잃었군요. 얼굴에 다 써 있어요. 이리 와서 앉아요.',
      replies: [
        { say: '위로해 주세요', tier: 'great', face: 'smile', answer: ['잃은 건 잊어요. 남은 건 {me} 씨예요. 그게 더 커요.', '여기, 잼 바른 빵이에요. 오늘은 값을 안 받아요.'] },
        { say: '다음엔 오르겠죠', tier: 'good', face: 'think', answer: '그럴 수도 있어요. 기다릴 줄 아는 사람에게는 오니까요.' },
        { say: '말 걸지 마세요', tier: 'meh', face: 'calm', answer: '그래요. 옆에 조용히 앉아만 있을게요.' },
      ],
    },
    {
      id: 'op-casino-win',
      when: { recent: 'casinoWin' },
      open: '이긴 사람 냄새가 나요. {me} 씨, 카지노에서 이겼죠? 오늘 저녁은 정해졌네요.',
      replies: [
        { say: '제가 살게요', tier: 'great', face: 'smile', answer: '착해요. 계약 성립이에요. 저는 두 그릇 먹을 거예요.' },
        { say: '운이었어요', tier: 'good', face: 'calm', answer: '운은 계약할 수 없어요. 그러니 오늘 쓰는 게 맞아요.' },
        { say: '비밀로 해 주세요', tier: 'meh', face: 'think', answer: '좋아요. 비밀 값은 후식 하나예요.' },
      ],
    },
    {
      id: 'op-casino-lose',
      when: { recent: 'casinoLose' },
      open: '{me} 씨, 카지노에서 졌군요. 괜찮아요. 저는 진 사람도 좋아해요.',
      replies: [
        { say: '맛있는 거 먹으러 가요', tier: 'great', face: 'smile', answer: '그게 제일 빨리 낫는 방법이에요. 오늘은 제가 살게요. 특별히요.' },
        { say: '다음엔 이길 거예요', tier: 'good', face: 'think', answer: '그 말, 기억해 둘게요. 다음엔 이긴 냄새로 와요.' },
        { say: '다시는 안 가요', tier: 'meh', face: 'calm', answer: '좋은 약속이에요. 지키면 착한 거예요. 지켜볼게요.' },
      ],
    },
    {
      id: 'op-sulk',
      when: { sulk: true },
      open: '오늘은 {other} 씨 이야기는 하지 않을래요. 약속을 하나 어겼거든요.',
      replies: [
        { say: '화해하면 좋겠어요', tier: 'great', face: 'think', answer: ['…그래요. 내일은 제가 먼저 의자를 내밀어 볼게요.', '{me} 씨가 그렇게 말하면 그래야 할 것 같아요.'] },
        { say: '무슨 약속이었어요?', tier: 'good', face: 'calm', answer: '작은 거예요. 제 몫 빵을 먹었어요. 작아도 계약은 계약이에요.' },
        { say: '저는 모르는 일이에요', tier: 'meh', face: 'calm', answer: '맞아요. {me} 씨는 몰라도 돼요. 오늘은 그냥 옆에 있어 줘요.' },
      ],
    },
    {
      id: 'op-with-volibas',
      when: { with: 'volibas' },
      open: '{other} 씨와 순찰 중이에요. 정확히는, 제가 순찰을 받는 중이에요.',
      replies: [
        { say: '사이좋아 보여요', tier: 'great', face: 'smile', answer: '그분이 들으면 펄쩍 뛸 거예요. 그래서 좋아요. 한 번 더 말해 줄래요?' },
        { say: '수고하시네요', tier: 'good', face: 'calm', answer: '{other} 씨한테 하는 말이죠? 전해 둘게요. 벌써 귀가 빨개요.' },
        { say: '방해 안 할게요', tier: 'meh', face: 'calm', answer: '방해가 아니에요. 증인이 하나 더 있으면 그분이 안심해요.' },
      ],
    },
    {
      id: 'op-with-thresh',
      when: { with: 'thresh' },
      open: '{other} 씨와 경매 물건을 미리 보는 중이에요. 서로 모른 척하면서요.',
      replies: [
        { say: '누가 이길 것 같아요?', tier: 'great', face: 'think', answer: '…모르겠어요. 그래서 재밌어요. 결과를 아는 거래는 심심하거든요.' },
        { say: '저도 구경할래요', tier: 'good', face: 'smile', answer: '좋아요. 대신 표정 관리는 해요. 쓰레쉬 씨는 표정을 모아요.' },
        { say: '둘 다 무서워요', tier: 'meh', face: 'calm', answer: '무서울 것 없어요. 우리는 값만 겨뤄요. 웃음은 덤이에요.' },
      ],
    },
    {
      id: 'op-with-shinichi',
      when: { with: 'shinichi' },
      open: '{other} 씨가 옆에서 수첩을 펴고 있어요. 오늘은 추리를 직접 들려준대요.',
      replies: [
        { say: '저도 같이 들을래요', tier: 'great', face: 'smile', answer: '좋아요. 셋이면 영화 같아요. 탐정과 수상한 사람과 손님.' },
        { say: '정답이 뭐예요?', tier: 'good', face: 'think', answer: '{other} 씨 앞에선 안 돼요. 그분 재미를 뺏는 건 계약 위반이에요.' },
        { say: '탐정이 불쌍해요', tier: 'meh', face: 'calm', answer: '괜찮아요. 그분은 모르는 걸 좋아해요. 저처럼요.' },
      ],
    },
    {
      id: 'op-with-muzan',
      when: { with: 'muzan' },
      open: '{other} 씨와 차를 마시는 중이에요. 둘 다 웃고 있지만, 계산은 따로예요.',
      replies: [
        { say: '누가 내요?', tier: 'great', face: 'think', answer: '그게 오늘의 거래예요. 아직 아무도 계산서를 안 봤어요.' },
        { say: '같이 앉아도 돼요?', tier: 'good', face: 'smile', answer: '좋아요. 셋이면 계산서가 {me} 씨 앞에 놓일 거예요. 농담이에요.' },
        { say: '저는 갈게요', tier: 'meh', face: 'calm', answer: '그래요. 다음엔 우리 둘이서만 마셔요. {other} 씨에겐 비밀이에요.' },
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
        "전에 혼자 쉬고 싶다고 했죠. 오늘은 표를 사지 않았어요.",
        "먼저 물어보는 게 조금씩 익숙해지네요."
      ],
      "replies": [
        {
          "say": "오늘은 같이 고르고 싶어요",
          "tier": "great",
          "remember": "lv-c1-a",
          "face": "shy",
          "answer": [
            "좋아요. 그날 쉰 마음이 오늘을 골랐군요.",
            "장르부터 천천히 정해요."
          ]
        },
        {
          "say": "물어봐 줘서 마음이 편해요",
          "tier": "good",
          "remember": "lv-c1-b",
          "face": "smile",
          "answer": [
            "알고 있다는 얼굴을 할 필요가 없네요.",
            "모르면 물어보면 되니까요."
          ]
        },
        {
          "say": "오늘도 쉬어도 될까요",
          "tier": "great",
          "remember": "lv-c1-c",
          "face": "calm",
          "answer": [
            "물론이에요. 허락을 다시 따내지 않아도 돼요.",
            "표 대신 빵을 남겨 둘까요? 그것도 원할 때만요."
          ]
        }
      ]
    },
    {
      "id": "lv-cb-list",
      "when": {
        "love": "any",
        "mem": "lv-e1-a"
      },
      "use": "lv-e1-a",
      "open": [
        "빈칸을 같이 채운 목록을 다시 읽었어요.",
        "제 계획에는 없던 항목이 가장 오래 눈에 남네요."
      ],
      "replies": [
        {
          "say": "무엇이 제일 남았어요?",
          "tier": "great",
          "remember": "lv-c2-a",
          "face": "shy",
          "answer": [
            "정하지 않은 날도 함께 보내자는 말이요.",
            "준비 없는 저녁을 기대해 본 적은 없었거든요."
          ]
        },
        {
          "say": "다르면 또 고치면 돼요",
          "tier": "good",
          "remember": "lv-c2-b",
          "face": "smile",
          "answer": [
            "지운 자리가 많아도 실패한 종이는 아니죠.",
            "함께 고친 흔적으로 남겨 둘게요."
          ]
        },
        {
          "say": "오늘은 목록을 덮어 둬요",
          "tier": "great",
          "remember": "lv-c2-c",
          "face": "calm",
          "answer": [
            "좋아요. 종이보다 옆자리를 먼저 볼게요.",
            "말없이 앉아 있어도 빈칸은 아니네요."
          ]
        }
      ]
    },
    {
      id: 'cb-dog',
      when: { mem: 'dog-lover' },
      use: 'dog-lover',
      open: '개를 좋아한다고 했죠? 오늘 목장 개들이 {me} 씨 냄새를 맡고 꼬리를 흔들었어요.',
      replies: [
        { say: '보러 가고 싶어요', tier: 'great', face: 'smile', answer: '같이 가요. 손가락을 딸깍 하면 다 앉아요. 보여 줄게요.' },
        { say: '기억하고 있었어요?', tier: 'good', answer: '저는 다 기억해요. 좋아하는 것도, 싫어하는 것도요.' },
      ],
    },
    {
      id: 'cb-eat',
      when: { mem: 'eat-all' },
      use: 'eat-all',
      open: '무엇이든 잘 먹는다고 했죠. 그래서 맛있는 집을 세 곳 골라 뒀어요. 오늘 전부요.',
      replies: [
        { say: '전부 가요!', tier: 'great', face: 'laugh', answer: '좋아요. 계약 성립이에요. 남기면 안 돼요. 그게 유일한 조항이에요.' },
        { say: '한 곳만 가면 안 돼요?', tier: 'good', face: 'think', answer: '그럼 한 곳에서 세 접시요. 숫자는 같아요. 공평하죠.' },
      ],
    },
    {
      id: 'cb-promise',
      when: { mem: 'keep-promise' },
      use: 'keep-promise',
      open: '약속은 꼭 지킨다고 했죠. 그 뒤로 지켜봤어요. 정말이더라고요.',
      replies: [
        { say: '지켜보셨어요?', tier: 'good', face: 'calm', answer: '조금이요. 계약 상대를 아는 건 제 일이에요. 나쁜 뜻은 아니에요.' },
        { say: '앞으로도 지킬게요', tier: 'great', face: 'smile', answer: '알아요. 그래서 오늘은 값을 반만 받을게요. 착한 사람 할인이에요.' },
      ],
    },
    {
      id: 'cb-credits',
      when: { mem: 'end-credits' },
      use: 'end-credits',
      open: '자막까지 본다고 했죠. 어젯밤 영화, 자막 뒤에 짧은 장면이 하나 더 있었어요.',
      replies: [
        { say: '무슨 장면이었어요?', tier: 'great', face: 'smile', answer: '개 한 마리가 주인에게 돌아오는 장면이요. 그것만으로 볼 만했어요.' },
        { say: '저도 볼걸 그랬어요', tier: 'good', answer: '다음엔 같이 봐요. 마지막까지 앉아 있는 사람은 둘이면 좋아요.' },
      ],
    },
    {
      id: 'cb-dogs-walk',
      when: { mem: 'walk-dogs' },
      use: 'walk-dogs',
      open: '항구 개 말이에요. 요즘 {me} 씨가 오는 시간에 맞춰 선착장에 앉아 있어요.',
      replies: [
        { say: '이름을 지어 줄까요?', tier: 'great', face: 'shy', answer: '…그래요. 이제 떠나기 어려워져도 괜찮을 것 같아요. 개도, 저도.' },
        { say: '밥 챙겨 갈게요', tier: 'good', answer: '착해요. 그 아이도 계약을 아는 것 같아요. 기다리면 온다는 걸요.' },
      ],
    },
    {
      id: 'cb-taste',
      when: { mem: '@taste', noMem: 'taste-heard' },
      open: '{me} 씨가 좋아하는 건, {taste}. 맞죠? 다음 장날 좌판에 하나 올려 둘게요.',
      replies: [
        { say: '어떻게 아셨어요?', tier: 'good', face: 'laugh', remember: 'taste-heard', answer: '냄새요. 반은 농담이에요. 나머지 반은 말 안 할게요.' },
        { say: '꼭 사러 올게요', tier: 'great', face: 'smile', remember: 'taste-heard', answer: '좋아요. 그날은 {me} 씨 값으로 쳐 줄게요. 계약이에요.' },
      ],
    },
    {
      id: 'cb-outing',
      when: { mem: '@outing', noMem: 'outing-heard' },
      open: '저번에 같이 걸었던 날, 상인들이 값을 깎아 줬죠. 왜인지는 아직 궁금해요?',
      replies: [
        { say: '또 같이 걸어요', tier: 'great', face: 'smile', remember: 'outing-heard', answer: '좋아요. 다음 산책 날은 제가 정할게요. 이미 정했지만요.' },
        { say: '조금 궁금해요', tier: 'good', face: 'calm', remember: 'outing-heard', answer: '다들 약속을 잘 지키는 사람들이라서요. 그 정도만 말해 둘게요.' },
        { say: '모르는 게 낫겠어요', tier: 'meh', remember: 'outing-heard', answer: '현명해요. 모르는 것도 계약의 일부예요.' },
      ],
    },
    {
      id: 'cb-date',
      when: { mem: '@date', noMem: 'date-heard' },
      open: '{me} 씨 방, 좋은 냄새가 났어요. 개를 들이기 좋은 방이었어요.',
      replies: [
        { say: '언제든 또 와요', tier: 'great', face: 'shy', remember: 'date-heard', answer: '…언제든이요? 그 말, 그대로 계약서에 옮길게요.' },
        { say: '개는 아직 없어요', tier: 'good', face: 'laugh', remember: 'date-heard', answer: '그럼 제가 자주 가면 되겠네요. 비슷한 거예요.' },
      ],
    },
    {
      id: 'cb-bday-soon',
      when: { mem: '@bday-soon', noMem: 'bday-heard' },
      open: '{me} 씨, 곧 생일이죠. 말한 적 없는데 왜 아냐고요? 비밀이에요.',
      replies: [
        { say: '기억해 줘서 고마워요', tier: 'great', face: 'shy', remember: 'bday-heard', answer: ['…고맙다는 말은 생일에 들을게요. 지금은 미리 받은 걸로요.', '선물은 이미 골라 뒀어요. 먹는 거예요.'] },
        { say: '선물은 뭐예요?', tier: 'good', face: 'smile', remember: 'bday-heard', answer: '먹는 거예요. 그 이상 말하면 계약 위반이에요.' },
        { say: '생일은 그냥 그래요', tier: 'meh', face: 'calm', remember: 'bday-heard', answer: '그럼 제가 대신 좋아해 둘게요. 그날 꼭 들러요.' },
      ],
    },
    {
      id: 'cb-smell',
      when: { mem: 'smell-me' },
      use: 'smell-me',
      open: '전에 {me} 씨 냄새 이야기를 했죠. 요즘은 거기에 잼 냄새가 하나 더 섞였어요.',
      replies: [
        { say: '마키마 씨 탓이에요', tier: 'great', face: 'smile', answer: '맞아요. 제가 준 상이니까요. 그 냄새, 마음에 들어요.' },
        { say: '좋은 냄새예요?', tier: 'good', face: 'calm', answer: '좋은 냄새예요. 이제 멀리서도 찾을 수 있어요.' },
        { say: '씻고 올게요', tier: 'meh', face: 'think', answer: '안 돼요. 그건 부탁이 아니라 명령이에요. 농담이에요. 반만요.' },
      ],
    },
    {
      id: 'cb-sit',
      when: { mem: 'sit-yes' },
      use: 'sit-yes',
      open: '{me} 씨 의자, 아무도 안 앉혔어요. 오늘도 비어 있어요.',
      replies: [
        { say: '오늘도 앉을게요', tier: 'great', face: 'smile', answer: '착해요. 의자도 기다리는 걸 잘해요. 저처럼요.' },
        { say: '다른 분 앉혀도 돼요', tier: 'meh', face: 'think', answer: '안 돼요. 계약한 자리는 계약한 사람 거예요.' },
      ],
    },
    {
      id: 'cb-jam',
      when: { mem: 'jam-bread' },
      use: 'jam-bread',
      open: '저번에 잼 빵을 상으로 줬죠. 오늘은 잼을 두 겹 발랐어요. 이유는 알죠?',
      replies: [
        { say: '착하게 굴어서요', tier: 'great', face: 'smile', answer: '맞아요. 기억력도 착하네요. 여기요.' },
        { say: '잘 모르겠어요', tier: 'good', face: 'think', answer: '계속 와 줘서요. 그거면 충분해요.' },
      ],
    },
    {
      id: 'cb-cat',
      when: { mem: 'cat-person' },
      use: 'cat-person',
      open: '고양이 쪽이라고 했죠. 항구에 고양이가 한 마리 새로 왔어요. 개랑 사이가 좋아요.',
      replies: [
        { say: '보고 싶어요', tier: 'great', face: 'smile', answer: '같이 가요. 둘이 나란히 앉아 있어요. 계약 없이도 사이가 좋대요.' },
        { say: '개가 이긴 거네요', tier: 'good', face: 'think', answer: '이긴 건 아니에요. 그냥 같이 있는 거예요. 그것도 좋아요.' },
      ],
    },
    {
      id: 'cb-stay',
      when: { mem: 'stay-here' },
      use: 'stay-here',
      open: '이 마을이 돌아올 곳이면 좋겠다고 했죠. 저도 요즘 돌아오는 날을 세요.',
      replies: [
        { say: '마키마 씨 자리도 있어요', tier: 'great', face: 'shy', answer: ['…있어요? 그럼 짐을 조금 덜어 둘게요.', '떠돌이가 짐을 줄이는 건 큰 계약이에요.'] },
        { say: '장날마다 기다릴게요', tier: 'good', face: 'smile', answer: '좋아요. 기다리는 사람이 있으면 길이 짧아져요.' },
      ],
    },
    {
      id: 'cb-market-dusk',
      when: { mem: 'market-dusk' },
      use: 'market-dusk',
      open: '저녁 장터에서 좌판을 같이 지킨 날, 기억해요? 그날 매상이 제일 좋았어요.',
      replies: [
        { say: '또 지켜 드릴게요', tier: 'great', face: 'smile', answer: '좋아요. 몫은 반반이에요. 아니, {me} 씨가 조금 더요.' },
        { say: '제 덕분이에요?', tier: 'good', face: 'think', answer: '그렇다고 해 둘게요. 사실이니까요.' },
      ],
    },
    {
      id: 'cb-jam-night',
      when: { mem: 'jam-night' },
      use: 'jam-night',
      open: '딸기잼 식빵 말이에요. 그 뒤로 혼자 먹으면 맛이 덜해요. 이상하죠.',
      replies: [
        { say: '또 같이 먹어요', tier: 'great', face: 'shy', answer: '…좋아요. 잼은 제가, 식빵은 {me} 씨가요. 계약이에요.' },
        { say: '잼이 달라졌나 봐요', tier: 'meh', face: 'calm', answer: '아니에요. 같은 잼이었어요. 달라진 건 옆자리였어요.' },
      ],
    },
    {
      id: 'cb-auction',
      when: { mem: 'auction-side' },
      use: 'auction-side',
      open: '경매 날 제 편 해 주기로 했죠. 결과는 비겼어요. 쓰레쉬 씨도 웃었어요.',
      replies: [
        { say: '다음엔 이겨요', tier: 'great', face: 'smile', answer: '좋아요. 다음 경매도 제 옆에 앉아요. 그게 이기는 조건이에요.' },
        { say: '비긴 게 좋네요', tier: 'good', face: 'think', answer: '…그러네요. 둘 다 졌다고 생각하지 않으니까요. 좋은 결과예요.' },
      ],
    },
    {
      id: 'cb-small-dream',
      when: { mem: 'small-dream' },
      use: 'small-dream',
      open: '잼 바른 빵을 매일 먹는 게 소원이라고 했죠. 그래서, 오늘 치예요.',
      replies: [
        { say: '정말 매일이에요?', tier: 'great', face: 'wow', answer: ['계약했잖아요. 매일 오면 매일 있어요.', '간단하죠. 어려운 건 오는 쪽이에요.'] },
        { say: '고마워요', tier: 'good', face: 'smile', answer: '착해요. 내일 치도 남겨 둘게요.' },
      ],
    },
    {
      id: 'cb-stamp',
      when: { mem: 'stamp-gift' },
      use: 'stamp-gift',
      open: '개 발바닥 도장 말이에요. 쓰레쉬 씨가 귀엽다고 했어요. 처음 이겼어요.',
      replies: [
        { say: '첫 도장 찍어 주세요', tier: 'great', face: 'smile', answer: ['좋아요. {me} 씨 손등에요. 꾹.', '오늘 하루는 지우지 마요. 부탁이에요.'] },
        { say: '그게 이긴 거예요?', tier: 'good', face: 'think', answer: '그분이 제 물건을 칭찬한 건 처음이에요. 그러니 이긴 거예요.' },
      ],
    },
    {
      id: 'cb-cook',
      when: { mem: 'cook-for' },
      use: 'cook-for',
      open: '요리해 준다고 했죠. 저는 아직 기다리고 있어요. 배를 비워 두고요.',
      replies: [
        { say: '오늘 해 드릴게요', tier: 'great', face: 'smile', answer: '착해요. 남김없이 먹을게요. 그게 제 답례예요.' },
        { say: '뭐 드시고 싶어요?', tier: 'good', face: 'think', answer: '{me} 씨가 제일 잘하는 거요. 그게 제일 맛있어요.' },
      ],
    },
  ],
  chapters: [
    {
      title: '좌판 앞의 첫 계약',
      hint: '한 번 이야기를 나누면 마키마가 작은 계약서 한 장을 내밀어요.',
      need: { days: 1 },
      scene: [
        '장날 아침, 시장 거리 끝 좌판에 붉은빛 머리의 행상인이 앉아 있다.',
        '"어서 와요, {me} 씨. 이름은 묻지 않아도 알아요. 냄새로요."',
        '좌판 위에는 낡은 영화 표, 잼 병, 개 목걸이 방울이 가지런하다.',
        '마키마가 좌판 아래에서 손바닥만 한 종이 한 장을 꺼낸다.',
        '"이건 계약서예요. 아주 작은 거요. 겁먹지 않아도 돼요."',
        '"조건은 하나예요. 다음 장날에도 제 좌판에 들르는 것."',
        '"어기면 어떻게 되냐고요? 아무 일도 없어요. 제가 기억할 뿐이에요."',
        '그녀가 평소처럼 조용히 웃는다. 펜 끝이 이쪽을 향해 있다.',
        '"서명하든 안 하든 {me} 씨는 다시 올 거예요. 그래도 묻는 거예요."',
        '"고르는 건 {me} 씨예요. 정말로요. 적어도 오늘은요."',
      ],
      replies: [
        { say: '서명할게요', tier: 'great', remember: 'keep-promise', face: 'smile', answer: '착해요. 첫 계약 기념으로 잼 바른 빵 반 조각이에요.' },
        { say: '조건이 그게 다예요?', tier: 'good', face: 'think', answer: '지금은요. 계약은 작게 시작하는 거예요. 크게 키우는 건 나중이에요.' },
        { say: '생각해 볼게요', tier: 'meh', face: 'calm', answer: '그래요. 계약서는 여기 둘게요. {me} 씨는 결국 올 거예요.' },
      ],
    },
    {
      title: '저녁 장터의 좌판',
      hint: '저녁 무렵(게임 시각 오후 다섯 시부터 아홉 시) 시장 거리로 와 달래요. 좌판을 같이 지키재요.',
      need: { days: 3, points: 20, visit: { area: 'market', from: 17, to: 21 } },
      scene: [
        '해 질 녘 시장 거리. 등불이 하나둘 켜지고 좌판들이 붉게 물든다.',
        '마키마가 좌판 옆 빈 의자를 손끝으로 가리킨다.',
        '"왔네요. 시간 맞춰 올 줄 알았어요. 앉아요."',
        '손님이 지나갈 때마다 그녀가 작게 말한다. "저 사람은 오늘 살 거예요."',
        '정말로 그 손님이 돌아와 물건을 산다. 세 번 연속이다.',
        '"신기하죠? 냄새예요. 원하는 게 있는 사람은 걸음이 달라요."',
        '건너편 등불 가게에서 쓰레쉬가 후후 웃으며 이쪽을 넘겨다본다.',
        '"맞수도 저녁엔 다정해 보여요. 배가 부르면 다 그래요."',
        '그녀가 붕어빵 한 봉지를 반으로 나눠 이쪽 무릎에 올려놓는다.',
        '"{me} 씨는 처음부터 걸음이 똑같았어요. 그래서 편해요."',
        '"원하는 게 없는 걸음인지, 숨기는 걸음인지. 그건 아직 몰라요."',
      ],
      replies: [
        { say: '저는 뭘 원하는 걸음이에요?', tier: 'great', remember: 'market-dusk', face: 'smile', answer: '…그건 저도 아직 몰라요. 처음이에요. 그래서 계속 보고 싶어요.' },
        { say: '장사 잘하시네요', tier: 'good', remember: 'market-dusk', answer: '오늘은 {me} 씨가 옆에 있어서 더 잘됐어요. 정말이에요.' },
        { say: '조금 무섭네요', tier: 'meh', remember: 'market-dusk', face: 'calm', answer: '무서울 것 없어요. 저는 값을 알 뿐이에요. 사람 값이 아니라요.' },
      ],
    },
    {
      title: '딸기잼과 식빵',
      hint: '마키마가 잼 바른 빵 이야기를 했어요. 딸기잼 하나를 가지고 찾아가 보세요.',
      need: { days: 6, points: 40, bring: { item: 'jam', take: true } },
      scene: [
        '해가 기운 오후, 마키마의 좌판 앞에 손님이 끊겼다.',
        '딸기잼 병을 내밀자 마키마가 잠깐 말을 멈춘다.',
        '"…이건 제가 주는 상이에요. 받는 건 처음이네요."',
        '그녀가 병을 햇빛에 비춰 보더니, 뚜껑을 아주 천천히 연다.',
        '식빵 두 장을 꺼내 잼을 가장자리 끝까지 듬뿍 바른다.',
        '"예전 일터에서는 아무도 저한테 상을 주지 않았어요. 줄 사람만 있었죠."',
        '"착하다는 말도 늘 제가 하는 쪽이었어요."',
        '빵을 반으로 나누는 손이 평소보다 조금 느리다.',
        '한 입 베어 문 그녀가 눈을 감는다. 무언가를 기억해 두려는 얼굴이다.',
        '"맛있어요. 같은 잼인데, 제가 산 것보다 달아요. 이상하죠."',
        '"이 병은 다 먹지 않을래요. 조금은 남겨 두고 싶어요."',
      ],
      replies: [
        { say: '착하게 굴었으니까요', tier: 'great', remember: 'jam-night', face: 'laugh', answer: '…제 말을 저한테 돌려주네요. 좋아요. 착해요, {me} 씨.' },
        { say: '같이 먹으니 더 맛있어요', tier: 'good', remember: 'jam-night', face: 'smile', answer: '그래요. 이상하죠. 똑같은 잼인데요. 기억해 둘게요.' },
        { say: '잼이 너무 많아요', tier: 'meh', remember: 'jam-night', answer: '많은 게 좋은 거예요. 그건 계약서에도 없는 제 원칙이에요.' },
      ],
    },
    {
      title: '두 장의 영화 표',
      hint: '마키마와 영화를 같이 보기로 약속하면 다음 이야기가 열려요.',
      need: { days: 9, points: 60, mem: 'movie-pal' },
      scene: [
        '장이 끝난 밤, 마키마가 영화 표 두 장을 펼쳐 보인다.',
        '"약속했죠. 오늘은 처음부터 끝까지, 자막까지 볼 거예요."',
        '작은 상영관. 손님은 둘뿐인데 그녀는 맨 앞줄 가운데에 앉는다.',
        '"앞자리는 목이 아파요. 그래도 화면 말고는 아무것도 안 보여요."',
        '불이 꺼지자 그녀가 팝콘을 둘 사이에 놓는다. 손은 거의 그녀 쪽이다.',
        '화면 속 개 한 마리가 비를 맞으며 주인을 기다린다.',
        '옆을 보니 그녀가 웃지 않고 화면만 보고 있다. 처음 보는 얼굴이다.',
        '개가 마침내 주인 품에 뛰어드는 장면에서, 팝콘을 쥔 손이 멈춘다.',
        '자막이 끝까지 올라간 뒤에야 불이 켜진다. 그녀는 일어나지 않는다.',
        '"재미없었죠? 저는 좋았어요. 그 한 장면만으로요."',
        '"혼자 볼 때는 몰랐어요. 옆에 누가 있으면 장면이 길어져요."',
      ],
      replies: [
        { say: '저도 좋았어요', tier: 'great', face: 'shy', answer: '…그럼 다음 표도 두 장 살게요. 그건 묻지 않고 정할게요.' },
        { say: '개가 기다려서 슬펐어요', tier: 'good', face: 'think', answer: '기다리는 건 슬픈 게 아니에요. 올 거라고 믿는 거니까요.' },
        { say: '중간에 졸았어요', tier: 'meh', face: 'calm', answer: '알아요. 옆에서 다 들렸어요. 그래도 끝까지 있었으니 착해요.' },
      ],
    },
    {
      title: '목줄 없는 개',
      hint: '마키마와 아주 가까워지면 그녀가 계약서 밖의 이야기를 꺼내요. 그 뒤엔 꽃다발 냄새도 반길지 몰라요.',
      need: { days: 13, points: 96 },
      scene: [
        '새벽 선착장. 바다 위로 옅은 안개가 깔려 있다.',
        '항구 떠돌이 개가 마키마 발치에 엎드려 꼬리를 느리게 흔든다.',
        '"이 아이는 목줄이 없어요. 그런데 매일 여기로 와요."',
        '"처음엔 밥 때문인 줄 알았어요. 이제는 밥을 안 줘도 와요."',
        '"저는 늘 사람들을 계약으로 묶었어요. 그래야 곁에 남는 줄 알았죠."',
        '"예전 일터에서도요. 줄을 세우고, 자리를 정하고, 도장을 찍었어요."',
        '"그런데 {me} 씨는 조건 없이 와요. 매번요. 그게 계산이 안 돼요."',
        '그녀가 개의 머리를 쓰다듬다가, 아주 조금 웃는다. 평소와 다른 웃음이다.',
        '"계산이 안 되는 건 불안한 일이었어요. 지금은… 잘 모르겠어요."',
        '개가 일어나 이쪽 발치로 옮겨 와 다시 눕는다.',
        '"봐요. 이 아이도 알아요. 누가 옆에 있어 주는 사람인지."',
      ],
      replies: [
        { say: '오고 싶어서 오는 거예요', tier: 'great', face: 'shy', answer: ['…그런 계약은 서류가 없어서 불안해요.', '꽃 냄새가 나는 날이 오면, 그때는 받을게요.'] },
        { say: '마키마 씨도 매일 오잖아요', tier: 'good', face: 'wow', answer: '…그러네요. 들켰어요. 이건 기억에서 지워 줄래요? 부탁이에요.' },
        { say: '개가 귀엽네요', tier: 'meh', face: 'calm', answer: '그렇죠. 그 아이도 {me} 씨를 좋아해요. 저처럼… 아니, 그냥요.' },
      ],
    },
    {
      title: '평생 유효한 계약',
      hint: '마키마와 연인이 되면 마지막 이야기가 열려요. 손가락에 맞는 무언가를 기다린대요.',
      need: { days: 16, love: 'dating' },
      scene: [
        '장날이 끝난 좌판. 천막 너머로 저녁 노을이 길게 들어온다.',
        '마키마가 하얀 종이 한 장을 펼친다. 아무것도 적혀 있지 않다.',
        '"{me} 씨와의 계약서예요. 조건은 아직 비어 있어요."',
        '"지금까지 쓴 계약서는 전부 제가 조건을 먼저 적었어요."',
        '"이번엔 아니에요. 펜이 두 자루예요. 한 줄씩 번갈아 써요."',
        '"처음으로 해지 조항을 넣지 않을 거예요. 그러니 천천히 채워요."',
        '"첫 줄은 이거예요. 맛있는 건 같이 먹을 것. 영화는 끝까지 볼 것."',
        '좌판 아래에서 항구 개가 고개를 내밀고, 그녀가 그 머리에 손을 얹는다.',
        '"이 아이 이름도 같이 지어요. 이제는 떠나지 않아도 되니까요."',
        '그녀가 자기 약지를 한 번 쓰다듬는다. "크기는 이미 알고 있죠?"',
        '"…예, 아니면 멍? 이번 질문만은 정말로 {me} 씨가 골라요."',
      ],
      replies: [
        { say: '둘째 줄은 제가 쓸게요', tier: 'great', face: 'laugh', answer: '좋아요. 무엇을 쓰든 서명할게요. …이런 말, 처음 해 봐요.' },
        { say: '반지 이야기예요?', tier: 'good', face: 'shy', answer: '다 알면서 묻는 건 반칙이에요. 기다릴게요. 오래는 말고요.' },
        { say: '아직은 천천히요', tier: 'meh', face: 'smile', answer: '좋아요. 이 계약은 기한이 없으니까요. 저는 기다릴 수 있어요.' },
      ],
    },
  ],
  after: [
    '오늘 이야기는 여기까지 해요. 다음 약속은 제가 정할게요.',
    '또 왔네요. 올 줄 알았어요. 그래도 오늘 계약은 끝났어요.',
    '{me} 씨, 앉아서 구경만 하다 가요. 그건 공짜예요.',
    '영화 시간이에요. 내일 다시 와 볼래요? 예, 아니면 멍?',
    '계약은 하루에 하나예요. 대신 구경은 얼마든지요.',
    '{me} 씨, 또 온 걸 보니 착하네요. 그래도 오늘 이야기는 끝났어요.',
    '개들 밥 줄 시간이에요. 같이 가도 되지만, 이야기는 내일 해요.',
    '할 말이 남은 얼굴이네요. 괜찮아요. 내일까지 기억해 둘게요.',
  ],
};
