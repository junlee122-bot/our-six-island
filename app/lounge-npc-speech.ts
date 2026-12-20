// The resident speech box (app/lounge/NpcTalkDialog.tsx) as pure functions:
// hearts from relation points, the small status on the right of the name,
// and the choices offered after the lines. The rules themselves (one talk
// and one gift a day, where they can be met) stay in lounge-romance.ts;
// this only says what the box shows.
import { NPCS, NPC_DATING_DAYS, NPC_DATING_POINTS, NPC_POINTS_MAX, NPC_PROPOSE_POINTS, type NpcId, type NpcLove } from './lounge-npc-data.ts';
import type { NpcSpot } from './lounge-npc-schedule.ts';

/** Relation points (0–120) as the ten hearts a friend shows: one heart per 12 points. */
export function npcHearts(points: number) {
  if (!Number.isFinite(points)) return 0;
  return Math.max(0, Math.min(10, Math.floor(points / (NPC_POINTS_MAX / 10))));
}

/**
 * "빵집 카페 사장 · 광장 벤치에서 별 보는 중": their job, then what they are
 * doing. A label that only repeats their workplace ("빵집 카페" for the
 * bakery owner) reads "일하는 중" instead.
 */
export function npcTalkStatus(npc: NpcId, spot: Pick<NpcSpot, 'label' | 'activity'>) {
  const role = NPCS[npc].role;
  const label = spot.label.trim();
  if (!label) return role;
  if (!role.includes(label) && !label.startsWith(role)) return `${role} · ${label}`;
  return spot.activity === 'work' || spot.activity === 'stall' ? `${role} · 일하는 중` : role;
}

export type NpcTalkChoiceId = 'talk' | 'story' | 'keepsake' | 'drama' | 'gift' | 'overhear' | 'join' | 'ask' | 'propose' | 'wedding' | 'homeGift' | 'bdayGift' | 'companion' | 'book' | 'request' | 'shop' | 'pill' | 'bye';
export type NpcTalkChoice = { id: NpcTalkChoiceId; label: string; disabled: boolean; /** Today's talk is done (a later one is a single line). */ done?: boolean };

/**
 * The choices after the lines, in this order: the next story chapter (when it
 * is open), talk, gift, 주민 수첩, today's request (only where the board can
 * be opened), leave. Once today's talk is done, talking again is a single
 * line ("가볍게 한마디", it does not count again); a gift stays listed but
 * cannot be picked. No label shows points (주민과 진짜 대화).
 */
export function npcTalkChoices(o: {
  talked: boolean;
  /** The couple still has their private conversation after today's ceremony. */
  vows?: boolean;
  gifted: boolean;
  /** A talk or gift is on its way to the server. */
  busy: boolean;
  /** Why talking and giving are not possible right now ('' when they are). */
  blocked: string;
  /** Today's request ("당근 3개") when it is open and the board is reachable. */
  request?: string | null;
  /** 연애·결혼 choices that apply right now (npcLoveChoices). */
  love?: readonly NpcLoveChoice[];
  /** Their own counter opened from the talk (신이치's "운세 보기" on the festival plaza). */
  shop?: string | null;
  /** 먼바다 낚싯배: this resident sells the 멀미약 (the label with its price). */
  pill?: string | null;
  /**
   * 주민끼리 어울리기 (lounge-npc-social.ts): they are with another resident —
   * overhear them, or join in (`joinOff`: why not, '' when possible).
   */
  social?: { /** "닐라와" */ other: string; joined: boolean; joinOff: string } | null;
  /**
   * 주민 동행 (lounge-companion.ts): "같이 다닐래요?" with the short reason
   * when they cannot come now ('' when they can). Picking it anyway shows
   * their answer (the reason), so it stays pickable unless out of reach.
   */
  companion?: { why: string } | null;
  /** 주민과 진짜 대화: the next chapter is open ("이야기 2장 · 뒷산의 노을"). */
  story?: { label: string } | null;
  /** A private scene never replaces the usual daily talk or wedding vows. */
  keepsake?: string;
  drama?: string;
}): NpcTalkChoice[] {
  const off = o.busy || !!o.blocked;
  const loveLabel: Record<NpcLoveChoice, string> = { ask: '꽃다발 건네기', propose: '청혼 반지 건네기', wedding: '결혼식 올리기', homeGift: '아침 선물 받기', bdayGift: '생일 선물 받기' };
  return [
    ...(o.story ? [{ id: 'story' as const, label: o.story.label, disabled: off }] : []),
    { id: 'talk', label: o.vows ? '우리 결혼식 이야기' : o.talked ? '가볍게 한마디' : '이야기 나누기', disabled: off, ...(o.talked && !o.vows ? { done: true } : {}) },
    ...(o.keepsake ? [{ id: 'keepsake' as const, label: o.keepsake, disabled: off }] : []),
    { id: 'gift', label: o.gifted ? '오늘 선물 완료' : '선물 주기', disabled: off || o.gifted },
    ...(o.social
      ? [
          { id: 'overhear' as const, label: `${o.social.other} 나누는 이야기 엿듣기`, disabled: false },
          { id: 'join' as const, label: o.social.joined ? '오늘 함께 이야기함' : '둘 이야기에 끼어들기', disabled: o.busy || o.social.joined || !!o.social.joinOff },
        ]
      : []),
    ...(o.love ?? []).map((id) => ({ id, label: loveLabel[id], disabled: o.busy || (id !== 'wedding' && !!o.blocked) })),
    ...(o.companion ? [{ id: 'companion' as const, label: o.companion.why ? `같이 다닐래요? · ${o.companion.why}` : '같이 다닐래요?', disabled: off }] : []),
    { id: 'book', label: '주민 수첩', disabled: false },
    ...(o.drama ? [{ id: 'drama' as const, label: `마을 극장 · ${o.drama}`, disabled: o.busy }] : []),
    ...(o.request ? [{ id: 'request' as const, label: `부탁 보기 · ${o.request}`, disabled: false }] : []),
    ...(o.shop ? [{ id: 'shop' as const, label: o.shop, disabled: false }] : []),
    ...(o.pill ? [{ id: 'pill' as const, label: o.pill, disabled: o.busy }] : []),
    { id: 'bye', label: '그만 가기', disabled: false },
  ];
}

/**
 * Where the cursor starts when the choices appear. Holding E through a talk
 * should never hand over an item or open another window: the cursor starts
 * on talking while that is possible, else on leaving; after a reply it goes
 * to leaving (like a friend's box, which closes after their reply), and back
 * from the gift picker it returns to "선물 주기".
 */
export function npcTalkFocus(choices: readonly NpcTalkChoice[], after: 'open' | 'reply' | 'picker' = 'open') {
  const at = (id: NpcTalkChoiceId) => choices.findIndex((c) => c.id === id && !c.disabled && !c.done);
  if (after === 'picker' && at('gift') >= 0) return at('gift');
  if (after === 'open' && at('story') >= 0) return at('story');
  if (after === 'open' && at('talk') >= 0) return at('talk');
  return choices.findIndex((c) => c.id === 'bye');
}

export type NpcLoveChoice = 'ask' | 'propose' | 'wedding' | 'homeGift' | 'bdayGift';
type LoveRow = { npc: NpcId; points: number; love?: NpcLove; since?: number; weddingDay?: number; atHome?: boolean; homeGifted?: boolean; bdayGiftDay?: number };
/**
 * The love choices in a resident's box: a 꽃다발 while I have one and no
 * partner, a 청혼 반지 to my partner while I have one, the wedding once its
 * day has come, the spouse's morning present at home. Whether they say yes is
 * the server's call (lounge-romance.ts); a box shows their answer either way.
 */
export function npcLoveChoices(o: { npc: NpcId; rows: readonly LoveRow[]; day: number; bouquets: number; rings: number; area: string; /** It is my birthday today. */ birthday?: boolean }): NpcLoveChoice[] {
  const row = o.rows.find((r) => r.npc === o.npc);
  const partner = o.rows.find((r) => r.love);
  const out: NpcLoveChoice[] = [];
  if (!partner && o.bouquets > 0) out.push('ask');
  if (row?.love === 'dating' && o.rings > 0) out.push('propose');
  if (row?.love === 'engaged' && o.day >= (row.weddingDay ?? o.day) && o.area === 'village') out.push('wedding');
  if (row?.love === 'married' && row.atHome && o.area === 'home' && !row.homeGifted) out.push('homeGift');
  // 생일 잔치: my partner has a present for me, once on my birthday.
  if (o.birthday && row?.love && row.bdayGiftDay !== o.day) out.push('bdayGift');
  return out;
}
export type NpcLoveRefusal = 'ask-cool' | 'ask-taken' | 'ask-decline' | 'propose-decline';
/**
 * Whether a resident turns down my 꽃다발 or 청혼 반지 and why, checked in
 * the server's order (lounge-romance.ts): my breakup cooldown, then a
 * resident already promised to another friend, then too few hearts (or, for
 * the ring, too few days together). null: they say yes. Their answer is a
 * line in their own voice (npcLoveLine), and the item stays with me.
 */
export function npcLoveRefusal(o: {
  op: 'ask' | 'propose';
  points: number;
  /** KST day the dating began (the ring). */
  since?: number;
  day: number;
  /** The latest coolUntil over my rows (0: none). */
  coolUntil: number;
  /** Engaged or married to another friend. */
  takenByOther: boolean;
}): NpcLoveRefusal | null {
  if (o.op === 'ask') {
    if (o.coolUntil > o.day) return 'ask-cool';
    if (o.takenByOther) return 'ask-taken';
    return o.points < NPC_DATING_POINTS ? 'ask-decline' : null;
  }
  if (o.takenByOther) return 'ask-taken';
  return o.points < NPC_PROPOSE_POINTS || o.day - (o.since ?? o.day) < NPC_DATING_DAYS ? 'propose-decline' : null;
}
/** What a talk needs about my love life with `npc` (npcTalk's love fields). */
export function npcLoveTalk(rows: readonly LoveRow[], npc: NpcId, day: number) {
  const row = rows.find((r) => r.npc === npc);
  const partner = rows.find((r) => r.love && r.npc !== npc);
  const love = row?.love;
  const from = love === 'married' ? row?.weddingDay : row?.since;
  return {
    ...(love ? { love, days: Math.max(0, day - (from ?? day)), atHome: !!row?.atHome } : {}),
    ...(partner ? { otherPartner: NPCS[partner.npc].name, otherNpc: partner.npc, otherLove: partner.love } : {}),
  };
}
/** "연인 · 3일째", "약혼 · 결혼식까지 2일", "결혼 · 함께한 지 40일" (null: friends). */
export function npcLoveStatus(row: LoveRow | undefined, day: number): string | null {
  if (!row?.love) return null;
  if (row.love === 'dating') return `연인 · ${Math.max(0, day - (row.since ?? day)) + 1}일째`;
  if (row.love === 'engaged') {
    const left = (row.weddingDay ?? day) - day;
    return left > 0 ? `약혼 · 결혼식까지 ${left}일` : '약혼 · 오늘 광장에서 결혼식을 올릴 수 있어요';
  }
  if (row.weddingDay === day) return '결혼 · 오늘 결혼식을 올렸어요';
  return `결혼 · 함께한 지 ${Math.max(0, day - (row.weddingDay ?? day))}일`;
}
