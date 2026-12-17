// Pure presentation only. The caller supplies the line on screen, never the
// next page, an unpicked answer, or an action still waiting for the server.
import { NPC_HEART_POINTS, type GiftReaction } from './lounge-npc-data.ts';
import type { NpcSocialKind } from './lounge-npc-social.ts';
import type { NpcSocialAction } from './lounge-romance.ts';
import type { TalkCond, TalkFace, TalkTier } from './npc-talk/types.ts';

export type Reaction = {
  face: TalkFace | 'fond' | 'worried' | 'jealous';
  gesture:
    | 'still'
    | 'nod'
    | 'tilt'
    | 'laugh'
    | 'recoil'
    | 'shy'
    | 'lean'
    | 'bow';
  warmth: 0 | 1 | 2 | 3;
};
export type ReactionInput = {
  text: string;
  /** Explicit direction on a reply wins even when the text is ambiguous. */
  face?: TalkFace;
  tier?: TalkTier;
  points?: number;
  hearts?: number;
  love?: string;
  page?: number;
  event?:
    | NpcSocialAction['op']
    | 'refusal'
    | 'busy'
    | 'birthday'
    | 'jealous'
    | 'tease'
    | 'companion'
    | 'love'
    | 'lowMood'
    | 'friend'
    | 'story'
    | 'sulk';
  gift?: GiftReaction;
  exchangeKind?: NpcSocialKind;
};

/** Only the context of a visible opener, never a prospective answer. */
export function openingEvent(when?: TalkCond): ReactionInput['event'] {
  if (when?.mood === 'low') return 'lowMood';
  if (when?.sulk) return 'sulk';
  if (when?.bday) return 'birthday';
  if (when?.weddingToday) return 'love';
}

const gestureFor: Record<Reaction['face'], Reaction['gesture']> = {
  calm: 'still',
  think: 'tilt',
  smile: 'nod',
  laugh: 'laugh',
  wow: 'recoil',
  shy: 'shy',
  sorry: 'bow',
  worried: 'tilt',
  jealous: 'tilt',
  fond: 'lean',
};

/** A few strong Korean cues for lines without stage directions. Avoid bare
 * 좋아, 사랑, 미안, 걱정, question marks etc. (e.g. a shop's item tips). */
function readLine(
  text: string,
  partner: boolean,
): Reaction['face'] | undefined {
  const line = text.trim().replace(/^["“「]|["”」]$/gu, '');
  if (
    /(?:미안(?:해|하|했|한데|합|[.,…])|죄송(?:해|하|한|했|합)|사과할게|내가 잘못했|마음만 받|받을 수 없|받긴 어려)/.test(
      line,
    )
  )
    return 'sorry';
  if (
    /(?:안 (?:좋아해|사랑해)|좋아하지 않|사랑하지 않|지금은 혼자 있고 싶|우리 헤어지|그만 만나|아직은 어려워|(?:^|[.?!,…]\s*)싫어(?:요)?[.!…])/.test(
      line,
    )
  )
    return 'worried';
  if (
    /(?:괜찮(?:아|아요|으세요|니|은 거야|은가요|나)\s*[?？]|많이 (?:아프|아파|힘들|다쳤)|무리(?:하지|하진) 마|걱정(?:이? ?(?:돼|되네|됐|했)|이야|이에요)|기운이 없|안색이|힘들었|속상(?:해|했|하)|슬퍼|슬프네|눈물이 나|쓸쓸해|마음이 아|불안해|겁이 나|무서워|무서웠|외로워|외롭네|도망가고 싶|기운 없는|울지 마|서운(?:해|합)|무섭네|읽을수록 겁나|무슨 일 (?:있어|있었|이야))/.test(
      line,
    )
  )
    return 'worried';
  if (/(?:질투(?:가 | )?(?:나|나요|났어|나네|나더라))[.?!…]/.test(line))
    return 'jealous';
  if (
    /(?:부끄러|부끄럽|쑥스럽|쑥스러|민망하|얼굴이 (?:빨개|뜨거)|귀가 빨개|눈 못 마주|떨리네|떨려요|더 떨려|두근거|설레네|설레요|설렌다)/.test(
      line,
    )
  )
    return 'shy';
  if (
    partner &&
    /(?:보고 싶었|사랑해|사랑합|사랑하(?:고|는|네)|(?:너를?|널|당신을?) 좋아해|손(?:을)? (?:잡|내밀)|안아 (?:줘|줄)|입 맞|내 옆에|우리 둘이|평생 (?:같이|함께)|자기야|여보[.,…])/.test(
      line,
    )
  )
    return 'fond';
  if (
    /(?:깜짝[ !,.…]|깜짝이야|놀랐(?:어|네|다)|세상에[!?,…]|이럴 수가|말도 안 돼[!?]|(?:^|\s)(?:어머|우와|헉|앗|와아)[!?,…])/.test(
      line,
    )
  )
    return 'wow';
  if (
    /(?:하하|호호|크크|히히|헤헤|후후|[ㅋㅎ]{2,}|너무 웃겨|신난다|신나네|해냈어|최고야|대단해|굉장해)/.test(
      line,
    )
  )
    return 'laugh';
  if (
    /(?:글쎄|그럴까|어떻게 할|어떨까|어때(?:요)?\s*\?|고민(?:이|돼| 중)|생각(?: 중|하게 됐|해 봤|해 볼|해 보니)|왜일까|그런가|궁금(?:해|한데)|(?:^|\s)(?:흠|음)[…,?!])/.test(
      line,
    )
  )
    return 'think';
  if (
    /(?:고마워|고맙(?:다|네|습니다)|감사(?:해|합)|반가워|반갑(?:다|네|습니다)|어서 (?:와|오)|잘 왔|좋은 아침|안녕(?:하세요|하십니까|[.!…])|기뻐|기쁘|기쁜|축하(?:해|드)|다행이|잘했|기분 좋|마음에 들어)/.test(
      line,
    )
  )
    return 'smile';
}

export function reactionFor(input: ReactionInput): Reaction {
  const { event, gift, tier, page = 0 } = input;
  // In a conversation between neighbours the speaker addresses another
  // resident. A full friendship bar by itself is never a relationship.
  const social = event === 'friend' || event === 'join' || event === 'overhear';
  const points = input.points ?? (input.hearts ?? 0) * NPC_HEART_POINTS;
  const love =
    social || event === 'breakup'
      ? undefined
      : event === 'ask'
        ? 'dating'
        : event === 'propose'
          ? 'engaged'
          : event === 'wedding' || event === 'homeGift'
            ? 'married'
            : input.love;
  // Match the first familiar heart band in npcLoveTier.
  const warmth =
    love === 'married'
      ? 3
      : love === 'dating' || love === 'engaged'
        ? 2
        : points >= 3 * NPC_HEART_POINTS
          ? 1
          : 0;
  const partner = warmth >= 2;
  const show = (
    face: Reaction['face'],
    gesture = gestureFor[face],
  ): Reaction => ({ face, gesture, warmth });
  // A direction may span several pages. Hold the expression, without
  // recoiling or bowing again every time the player advances.
  if (input.face)
    return show(
      input.face,
      page > 0
        ? 'still'
        : input.face === 'smile' && partner
          ? 'lean'
          : undefined,
    );

  // Chapters alternate dialogue with stage directions. Act out the visible
  // stage direction without interpreting a quoted story as a current action.
  const { text } = input;
  if (event === 'story' && !/^\s*["“「]/.test(text)) {
    if (/귀.{0,13}(?:붉|빨)|얼굴을 (?:가린|숨긴)|쑥스럽게|머쓱하게/.test(text))
      return show('shy');
    if (/눈은 웃지|웃지 않고|웃음이 .{0,5}멈춘|울먹/.test(text))
      return show('worried', 'still');
    if (/(?:크게|활짝|킥킥) 웃는다|웃음을 터뜨/.test(text))
      return show('laugh');
    if (/웃는다|미소를 짓/.test(text)) return show('smile', 'still');
    if (/고개를 숙/.test(text)) return show('calm', 'bow');
    if (/고개를 끄덕/.test(text)) return show('calm', 'nod');
    if (/한참 말|고개를 젓/.test(text)) return show('think');
    if (/눈을 감는/.test(text)) return show('calm');
    if (/손(?:끝)?이 (?:조금 )?떨린/.test(text))
      return show(partner ? 'shy' : 'worried', 'shy');
    if (/내민다|건넨다|가까이 다가/.test(text))
      return show(partner ? 'fond' : 'calm', 'lean');
    return show('calm');
  }

  // Outcomes trump polite wording ("고마워요, 하지만…") and motion cues
  // reflect the accepted action even before the next room snapshot arrives.
  switch (event) {
    case 'refusal':
    case 'busy':
      return show('sorry');
    case 'breakup':
      return show('worried', 'bow');
    case 'sulk':
      return show('worried');
    case 'lowMood':
      return show('worried', 'lean');
    case 'jealous':
      return show('jealous');
    case 'tease':
      return show('smile', 'tilt');
    case 'ask':
      return show('shy');
    case 'propose':
      return show('fond', 'shy');
    case 'wedding':
      return page === 0
        ? show('shy')
        : page === 1
          ? show('fond', 'nod')
          : show('fond');
    case 'date':
      return partner ? show('fond') : show('shy');
    case 'homeGift':
      return show('fond', 'nod');
    case 'birthday':
    case 'bdayGift':
      return partner ? show('fond') : show('laugh');
    case 'invite':
      return partner ? show('fond') : show('smile');
    case 'dismiss':
      return show('smile', 'bow');
  }
  switch (gift) {
    case 'disliked':
      return show('sorry');
    case 'neutral':
      return show('calm', 'nod');
    case 'liked':
      return show('smile', partner ? 'lean' : 'nod');
    case 'loved':
      return partner ? show('fond', 'shy') : show('laugh');
  }

  const face = readLine(text, partner);
  if (face) return show(face, face === 'smile' && partner ? 'lean' : undefined);
  // Only the first two pages of a reconciliation or gift exchange are
  // scripted that way. The pair return to ordinary chatter afterwards.
  if (event === 'overhear') {
    if (input.exchangeKind === 'quarrel')
      return show('worried', page % 2 ? 'tilt' : 'still');
    if (input.exchangeKind === 'makeup' && page < 2)
      return page === 0 ? show('sorry') : show('smile', 'nod');
    if (input.exchangeKind === 'gift' && page < 2)
      return page === 0 ? show('smile', 'lean') : show('smile', 'bow');
  }
  if (tier)
    return show(
      tier === 'great' ? 'laugh' : tier === 'good' ? 'smile' : 'calm',
    );
  if (partner && event === 'love') return show('fond');
  if (love === 'married') return show('fond', 'still');
  if (love === 'engaged') return show('smile', 'lean');
  if (love === 'dating') return show('smile', 'shy');
  return warmth ? show('smile', 'still') : show('calm');
}
