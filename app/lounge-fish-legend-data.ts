// 전설 사냥: 소문 → 흔적 → 결전 (낚시 대확장 FX6 · A3,
// handover/design/design-fishing-expansion-2026-12.md §2 A3). One story per
// legend: the residents who know the rumor, the 조합 rank that lets me hear it
// (lounge-fish-guild guildRumorTier: 1 선임, 2 명인, 3 장인), the bait the
// 흔적 points to, the 수첩 lines, and how the fish turns in its 결전.
// The rumor talks are memory callbacks of the resident's talk book, opened by
// the '@rumor-<fish>' virtual memory (lounge-fish-legend.ts legendRumorTags).
// Pure data: types only.
import type { NpcId } from './lounge-npc-data.ts';
import type { BaitId } from './lounge-fish-data.ts';
import type { Behaviour } from './lounge-fish-data.ts';
import type { NpcTalkEntry } from './npc-talk/types.ts';
import { FX7_LEGEND_STORIES } from './lounge-fish-legend-fx7.ts';

export type LegendStory = {
  fish: string;
  /** guildRumorTier needed to hear it (1 선임 · 2 명인 · 3 장인). */
  tier: 1 | 2 | 3;
  /** Who tells it (1–2 residents). */
  npcs: readonly NpcId[];
  /** The bait the 흔적 points to (×LEGEND_BAIT_BOOST in the 결전). */
  bait: BaitId;
  /** 수첩: the rumor in one line (where and when). */
  clue: string;
  /** 수첩: what the 흔적 showed (shown with the bait). */
  sign: string;
  /** 결전 2단계: how it swims after it turns. */
  turn: { behaviour: Behaviour; difficulty: number };
  /** Rumor talks by resident (the entry id is set to `lr-<fish>`). */
  talks: Partial<Record<NpcId, Pick<NpcTalkEntry, 'open' | 'replies'>>>;
};

export const LEGEND_STORIES: readonly LegendStory[] = [
  {
    fish: 'goldcarp',
    tier: 1,
    npcs: ['haku'],
    bait: 'bait-dough',
    clue: '비가 굵게 오는 날, 강물이 금빛으로 일렁인대요.',
    sign: '빗속 강물 아래로 금빛 비늘이 번쩍 스쳐 갔어요.',
    turn: { behaviour: 'dart', difficulty: 93 },
    talks: {
      haku: {
        open: ['비가 많이 오는 날엔 강이 조금 달라 보여요.', '물빛 사이로 금색이 일렁이거든요. 오래된 잉어예요.'],
        replies: [
          { say: '그 잉어, 보고 싶어요', tier: 'great', answer: ['빗줄기가 굵은 날 강가에 서 보세요.', '서두르면 숨어요. 천천히 기다려 주세요.'] },
          { say: '비 오는 날은 좀 귀찮은데', tier: 'good', answer: '그래서 아무도 못 만났나 봐요. 비 오는 강을 한 번만 믿어 보세요.' },
        ],
      },
    },
  },
  {
    fish: 'moonhairtail',
    tier: 1,
    npcs: ['thresh', 'gabung'],
    bait: 'bait-glow',
    clue: '맑은 가을밤 항구에 달빛 같은 갈치가 떠오른대요.',
    sign: '항구 등불 아래로 달빛 같은 은빛 띠가 길게 지나갔어요.',
    turn: { behaviour: 'dart', difficulty: 91 },
    talks: {
      thresh: {
        open: ['가을밤 항구에서 은빛 띠를 봤다는 손님이 있었어요.', '갈치 비늘로 만든 단추를 팔러 왔더라고요. 진짜일까요?'],
        replies: [
          { say: '그 단추, 저도 보고 싶어요', tier: 'great', answer: ['안 팔았어요. 제 선반에 있죠.', '맑은 가을밤 항구에 가 보세요. 달이 밝을수록 좋대요.'] },
          { say: '가짜 아니에요?', tier: 'good', answer: '그럴지도요. 그래도 가을밤 항구엔 뭔가 있어요. 저는 그렇게 믿어요.' },
        ],
      },
      gabung: {
        open: ['가을밤 등대에서 항구를 내려다보면 은빛 줄이 보인다.', '갈치다! 아주 긴 놈이다. 달빛이랑 색이 똑같다.'],
        replies: [
          { say: '언제 가면 볼 수 있어요?', tier: 'great', answer: ['비 안 오는 가을밤이다.', '항구 등불 아래를 지켜봐라. 내가 등불은 밝혀 두겠다!'] },
          { say: '등대지기는 잠 안 자요?', tier: 'meh', answer: '등대지기는 바다를 보는 게 일이다! …가을밤 항구, 꼭 가 봐라.' },
        ],
      },
    },
  },
  {
    fish: 'blossomtrout',
    tier: 1,
    npcs: ['himmel', 'haku'],
    bait: 'bait',
    clue: '봄날 아침 폭포 소에 꽃잎 같은 산천어가 나온대요.',
    sign: '아침 물보라 속에서 분홍 꽃잎 같은 등이 튀어 올랐어요.',
    turn: { behaviour: 'calm', difficulty: 88 },
    talks: {
      himmel: {
        open: ['봄 아침에 폭포 소에서 꽃잎이 거꾸로 올라가는 걸 봤어.', '꽃잎이 아니라 물고기더라. 멋진 장면은 동상감이지.'],
        replies: [
          { say: '그 물고기 낚아 볼래요', tier: 'great', answer: ['좋아, 그럼 봄날 아침 폭포로 가.', '해가 높이 뜨기 전이어야 해. 모험의 시작이다.'] },
          { say: '동상은 좀 많지 않아요?', tier: 'meh', answer: '동상은 많을수록 좋아. …아무튼 봄 아침 폭포 소야.' },
        ],
      },
      haku: {
        open: '봄 아침 폭포 소에 가면 꽃잎이 헤엄쳐요. 벚꽃 산천어라고 불러요.',
        replies: [
          { say: '꽃잎이 헤엄친다니 신기해요', tier: 'great', answer: '비 안 오는 봄날, 아침 일찍이에요. 물이 차가울 때 나와요.' },
          { say: '그냥 꽃잎 아니에요?', tier: 'good', answer: '저도 처음엔 그런 줄 알았어요. 아침에 가서 직접 보세요.' },
        ],
      },
    },
  },
  {
    fish: 'rainbowsunfish',
    tier: 1,
    npcs: ['captain', 'janna'],
    bait: 'bait-shrimp',
    clue: '봄비 내리는 한낮, 먼바다 위로 무지개 등이 떠오른대요.',
    sign: '빗속 먼바다 위로 무지개빛 커다란 등이 둥실 떠올랐다 잠겼어요.',
    turn: { behaviour: 'sink', difficulty: 90 },
    talks: {
      captain: {
        open: ['봄비 오는 한낮에 먼바다 나가면 말이야.', '배만 한 물고기가 무지개를 등에 지고 떠 있더군. 하하!'],
        replies: [
          { say: '저도 배 타고 가 볼래요', tier: 'great', answer: ['좋지! 비 오는 봄날 점심때가 딱이야.', '배 위에서 느긋하게 기다려. 그 녀석도 느긋하거든.'] },
          { say: '또 술 마시고 본 거죠?', tier: 'meh', answer: '하하, 그날은 맨정신이었다! 봄비 오는 한낮 먼바다, 가 보면 알아.' },
        ],
      },
      janna: {
        open: ['봄비 오는 날 먼바다 기사를 쓰다가 들었어요!', '비 그친 틈에 무지개가 바다에서 올라왔대요. 물고기였대요!'],
        replies: [
          { say: '그 기사 제가 마무리할게요', tier: 'great', answer: ['정말요? 봄비 오는 날 한낮에 배를 타 보세요.', '바람이 순할 때 떠오른대요. 사진도 부탁해요!'] },
          { say: '헛소문 아니에요?', tier: 'good', answer: '기자는 확인하는 사람이에요! 그러니까 봄비 오는 한낮에 꼭 확인해 줘요.' },
        ],
      },
    },
  },
  {
    fish: 'icecod',
    tier: 1,
    npcs: ['gabung'],
    bait: 'bait-shrimp',
    clue: '겨울 새벽 갯바위에 얼음처럼 하얀 대구가 다가온대요.',
    sign: '새벽 갯바위 아래로 얼음 조각 같은 커다란 그림자가 지나갔어요.',
    turn: { behaviour: 'sink', difficulty: 90 },
    talks: {
      gabung: {
        open: ['겨울 새벽엔 갯바위가 얼어붙는다.', '그때 하얀 대구가 바위 밑까지 온다. 내가 직접 봤다!'],
        replies: [
          { say: '새벽에 같이 가 줄래요?', tier: 'great', answer: ['나는 등불을 지켜야 한다. 대신 불은 밝혀 두겠다!', '해 뜨기 전 겨울 갯바위다. 손 시리니 장갑 챙겨라.'] },
          { say: '추운 건 싫은데요', tier: 'meh', answer: '대구는 추운 걸 좋아한다! 겨울 새벽 갯바위, 기억해 둬라.' },
        ],
      },
    },
  },
  {
    fish: 'baekdutrout',
    tier: 2,
    npcs: ['haku'],
    bait: 'bait',
    clue: '가을 새벽 맑은 여울에 산에서 내려온 산천어가 있대요.',
    sign: '새벽 여울 물살을 거슬러 붉은 무늬가 번개처럼 올라갔어요.',
    turn: { behaviour: 'mixed', difficulty: 92 },
    talks: {
      haku: {
        open: ['아주 높은 산 호수에서 내려온 산천어 이야기가 있어요.', '가을 새벽, 여울을 거슬러 올라간대요. 물이 맑은 날에요.'],
        replies: [
          { say: '새벽에 여울로 가 볼게요', tier: 'great', answer: ['해 뜨기 전이 좋아요. 물소리가 가장 맑을 때요.', '그 물고기는 기다림을 알아봐요.'] },
          { say: '산에서 물고기가 와요?', tier: 'good', answer: '강은 다 이어져 있어요. 가을 새벽 여울에서 만나 보세요.' },
        ],
      },
    },
  },
  {
    fish: 'lakelord',
    tier: 2,
    npcs: ['frieren'],
    bait: 'bait-glow',
    clue: '여름 비 오는 한밤, 호수 바닥의 주인이 올라온대요.',
    sign: '빗소리 속 한밤 호수가 크게 출렁이고 거대한 그림자가 가라앉았어요.',
    turn: { behaviour: 'dart', difficulty: 94 },
    talks: {
      frieren: {
        open: ['그 호수, 아주 오래전부터 주인이 있어.', '내가 처음 왔을 때도 있었어. 여름비 오는 밤에만 올라와.'],
        replies: [
          { say: '얼마나 오래전이에요?', tier: 'good', answer: ['…꽤. 숫자는 됐고.', '여름에 비가 오면 한밤에 가 봐. 자정 무렵.'] },
          { say: '같이 보러 갈래요?', tier: 'great', answer: ['졸려. 그래도 이야기는 들려줄게.', '여름비 오는 한밤 호수. 반딧불 미끼가 좋았던 것 같아.'] },
        ],
      },
    },
  },
  {
    fish: 'deeplantern',
    tier: 2,
    npcs: ['captain', 'thresh'],
    bait: 'bait-glow',
    clue: '겨울밤 먼바다 깊은 곳에서 등불 하나가 떠오른대요.',
    sign: '겨울밤 먼바다 아래에서 작은 등불이 깜빡이다 사라졌어요.',
    turn: { behaviour: 'sink', difficulty: 93 },
    talks: {
      captain: {
        open: ['겨울밤 먼바다에서 등불을 따라가면 안 된다는 말이 있지.', '근데 나는 따라가 봤다. 물속에서 빛나더군.'],
        replies: [
          { say: '그래서 어떻게 됐어요?', tier: 'great', answer: ['놓쳤지! 하하.', '겨울밤에 배 타고 나가 봐. 네가 잡으면 한잔 사지.'] },
          { say: '위험한 짓 하지 마세요', tier: 'good', answer: '걱정해 주는 거냐? 고맙군. 그래도 겨울밤 먼바다엔 꼭 가 봐.' },
        ],
      },
      thresh: {
        open: ['겨울밤 먼바다에서 건진 등불 비늘을 하나 갖고 있어요.', '아직도 어둠 속에서 희미하게 빛나요. 주인을 찾나 봐요.'],
        replies: [
          { say: '그 주인을 찾아 줄게요', tier: 'great', answer: '겨울밤, 배를 타고 깊은 바다로요. 빛을 좋아하는 미끼가 좋겠어요.' },
          { say: '좀 으스스한데요', tier: 'meh', answer: '아름다운 건 다 조금씩 으스스해요. 겨울밤 먼바다예요.' },
        ],
      },
    },
  },
  {
    fish: 'icekingsalmon',
    tier: 2,
    npcs: ['frieren', 'nilah'],
    bait: 'bait',
    clue: '눈 오거나 흐린 겨울 새벽, 얼음 구멍 아래 왕연어가 지나간대요.',
    sign: '얼음 구멍 아래로 푸른빛 커다란 몸이 천천히 지나갔어요.',
    turn: { behaviour: 'dart', difficulty: 93 },
    talks: {
      frieren: {
        open: ['얼음 밑에도 길이 있어. 왕연어가 다니는 길.', '눈 오는 새벽에 지나가. 아주 조용히.'],
        replies: [
          { say: '구멍을 뚫고 기다려 볼게요', tier: 'great', answer: '응. 흐리거나 눈 오는 겨울 새벽. 기다리는 건 내가 잘하는데.' },
          { say: '추워서 못 가겠어요', tier: 'meh', answer: '그럼 따뜻한 거 마시고 가. 겨울 새벽 얼음 구멍이야.' },
        ],
      },
      nilah: {
        open: ['얼음 위에서 물결 춤 추다가 발밑에서 뭐가 지나갔어!', '엄청 큰 연어였어! 새벽이었고, 눈이 펑펑 왔지!'],
        replies: [
          { say: '그 연어 내가 낚을게!', tier: 'great', answer: '좋아, 그 기세야! 눈 오거나 흐린 겨울 새벽, 얼음 구멍이야!' },
          { say: '얼음 위에서 춤을요?', tier: 'good', answer: '물결 춤은 어디서든 돼! 아무튼 겨울 새벽 얼음 구멍, 기억해!' },
        ],
      },
    },
  },
  {
    fish: 'millcatfish',
    tier: 3,
    npcs: ['thresh', 'frieren'],
    bait: 'bait-dough',
    clue: '여름 비 오는 깊은 밤, 다리 밑에 천 년 묵은 메기가 산대요.',
    sign: '빗속 다리 밑에서 긴 수염 두 가닥이 물 위로 스윽 올라왔어요.',
    turn: { behaviour: 'mixed', difficulty: 95 },
    talks: {
      thresh: {
        open: ['다리 밑 메기 이야기 아세요? 천 년을 살았대요.', '여름 비 오는 깊은 밤에만 수염을 내민대요.'],
        replies: [
          { say: '천 년이라니, 만나 보고 싶어요', tier: 'great', answer: ['자정 지나서예요. 비가 와야 하고요.', '그 수염 한 가닥이면 제 선반이 완성될 텐데요.'] },
          { say: '그냥 큰 메기겠죠', tier: 'good', answer: '그렇게 말한 사람들은 다 못 잡았대요. 여름 비 오는 깊은 밤이에요.' },
        ],
      },
      frieren: {
        open: '다리 밑 메기, 아직 살아 있어? …그럼 천 년쯤 됐겠네.',
        replies: [
          { say: '그 메기를 알아요?', tier: 'great', answer: ['옛날에 떡밥을 훔쳐 먹었어.', '여름비 오는 깊은 밤 다리 밑. 지금도 떡밥을 좋아할걸.'] },
          { say: '천 년은 좀 과장 같아요', tier: 'meh', answer: '나한텐 짧아. 여름비 오는 깊은 밤에 가 봐.' },
        ],
      },
    },
  },
  {
    fish: 'goldtuna',
    tier: 3,
    npcs: ['captain'],
    bait: 'bait-shrimp',
    clue: '맑은 여름 해 뜰 무렵, 먼바다에 금빛 다랑어가 달린대요.',
    sign: '해 뜨는 먼바다 위로 금빛 몸이 번쩍 튀어 올랐다가 사라졌어요.',
    turn: { behaviour: 'mixed', difficulty: 96 },
    talks: {
      captain: {
        open: ['먼바다에서 해 뜰 무렵에 금빛이 달리는 걸 봤나?', '다랑어다. 바다에서 제일 빠른 금덩이지. 하하!'],
        replies: [
          { say: '그 금덩이, 제가 잡을래요', tier: 'great', answer: ['좋은 눈이다! 맑은 여름날 새벽에 배를 띄워.', '해가 뜨면 금방 사라진다. 서둘러야 해.'] },
          { say: '돈 얘기예요?', tier: 'meh', answer: '보물은 돈만이 아니지. 맑은 여름 새벽 먼바다, 직접 보면 안다.' },
        ],
      },
    },
  },
  {
    fish: 'cometray',
    tier: 3,
    npcs: ['frieren', 'gabung'],
    bait: 'bait-glow',
    clue: '유성우 밤 한밤중, 바닷가 아래로 꼬리별이 지나간대요.',
    sign: '별똥이 쏟아지는 바다 아래로 빛나는 꼬리가 길게 스쳐 갔어요.',
    turn: { behaviour: 'dart', difficulty: 94 },
    talks: {
      frieren: {
        open: ['유성우 오는 밤엔 바다에도 별이 떨어져.', '그중 하나는 헤엄쳐. 꼬리가 길어.'],
        replies: [
          { say: '그 별을 낚아 보고 싶어요', tier: 'great', answer: ['다음 유성우 밤, 한밤중 바닷가.', '그때 같이 하늘도 봐. 드문 일이니까.'] },
          { say: '별이 헤엄을 쳐요?', tier: 'good', answer: '응. 이상하지. 유성우 밤 한밤중 바닷가에서 확인해 봐.' },
        ],
      },
      gabung: {
        open: ['유성우 밤엔 등대 불빛보다 바다가 더 밝다.', '바닷가 밑으로 꼬리 달린 별이 지나간다. 가오리다!'],
        replies: [
          { say: '유성우 밤에 꼭 갈게요', tier: 'great', answer: '좋다! 한밤중이 가장 짙다. 나는 등대에서 응원하겠다!' },
          { say: '별 보느라 바빠요', tier: 'meh', answer: '별은 하늘에도 바다에도 있다. 유성우 밤 바닷가, 둘 다 봐라!' },
        ],
      },
    },
  },
  {
    fish: 'stormsail',
    tier: 3,
    npcs: ['janna', 'gabung'],
    bait: 'bait-shrimp',
    clue: '태풍이 지나간 날 밤, 바닷가와 갯바위에 돛새치가 올라온대요.',
    sign: '태풍이 남긴 물결 사이로 번개 같은 돛지느러미가 솟았다 사라졌어요.',
    turn: { behaviour: 'mixed', difficulty: 95 },
    talks: {
      janna: {
        open: ['태풍이 지나간 밤엔 바람이 할 말이 많아요.', '어젯밤엔 돛을 단 물고기가 파도를 탔대요. 특종이죠!'],
        replies: [
          { say: '다음 태풍 뒤에 가 볼게요', tier: 'great', answer: ['역시! 태풍 다음 날 밤이에요.', '바닷가나 갯바위요. 바람이 잦아들 때 와요.'] },
          { say: '바람이 말을 해요?', tier: 'good', answer: '저한텐 해요! 태풍이 지난 날 밤 바닷가, 꼭 확인해 주세요.' },
        ],
      },
      gabung: {
        open: ['태풍이 지나간 밤 등대에서 봤다. 돛 달린 물고기를!', '파도를 칼처럼 가르더라. 무섭지 않다! …조금 무서웠다.'],
        replies: [
          { say: '제가 잡아 올게요', tier: 'great', answer: ['좋다! 태풍 다음 날 밤, 바닷가나 갯바위다.', '내가 등불을 제일 밝게 켜 두겠다!'] },
          { say: '무서웠어요?', tier: 'meh', answer: '아니다! …태풍 다음 날 밤 바닷가다. 그것만 기억해라.' },
        ],
      },
    },
  },
  // FX7: the new waters' legends (여섯섬 바다 ×2, 광산 지하호수).
  ...FX7_LEGEND_STORIES,
];

export const LEGEND_STORY_BY_FISH: Readonly<Record<string, LegendStory>> = Object.fromEntries(LEGEND_STORIES.map((s) => [s.fish, s]));

/** 결전: the gauge where the legend turns, where it falls back to, and how hard it bolts. */
export const LEGEND_TURN_AT = 6_500;
export const LEGEND_TURN_DROP = 4_000;
export const LEGEND_TURN_SURGE = 220;
/** 결전 bite weight with the bait the 흔적 pointed to (else LEGEND_DUEL_BOOST). */
export const LEGEND_BAIT_BOOST = 8;
export const LEGEND_DUEL_BOOST = 2;

/**
 * The books with each teller's rumor talks added to their memory callbacks
 * (id `lr-<fish>`, open while '@rumor-<fish>' holds). Idempotent: a book that
 * already has the talk keeps it once.
 */
export function withLegendRumors<B extends { npc: NpcId; callbacks: readonly NpcTalkEntry[] }>(books: Partial<Record<NpcId, B>>): Partial<Record<NpcId, B>> {
  const out: Partial<Record<NpcId, B>> = { ...books };
  for (const [npc, book] of Object.entries(books) as [NpcId, B][]) {
    if (!book) continue;
    const add: NpcTalkEntry[] = LEGEND_STORIES.flatMap((s) => {
      const t = s.talks[npc];
      const id = `lr-${s.fish}`;
      return t && !book.callbacks.some((c) => c.id === id) ? [{ id, when: { mem: `@rumor-${s.fish}` }, open: t.open, replies: t.replies }] : [];
    });
    if (add.length) out[npc] = { ...book, callbacks: [...book.callbacks, ...add] };
  }
  return out;
}

// ---------------------------------------------------------------- the 수첩 view (client)
/** lounge-fish-legend.ts FishLegendView, as the page reads it (flags only). */
type LegendViewLike = { tier: number; rows: readonly { fish: string; stage?: string }[] };
/** Above my rank and not heard yet. */
export const legendViewLocked = (v: LegendViewLike, r: { fish: string; stage?: string }) => !r.stage && (LEGEND_STORY_BY_FISH[r.fish]?.tier ?? 9) > v.tier;
/** The same '@rumor-<fish>' memories the server opens (legendRumorTags), from the view. */
export const legendViewRumorTags = (v: LegendViewLike | undefined): string[] =>
  v ? v.rows.filter((r) => !r.stage && !legendViewLocked(v, r)).map((r) => `@rumor-${r.fish}`) : [];
