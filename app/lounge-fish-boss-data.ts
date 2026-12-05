// 협동 대물 (낚시 대확장 FX3 B1, handover/design/design-fishing-expansion-2026-12.md §3).
//
// Twice a week, at 21:00 KST (real clock), a big fish shows up at one
// village water for 30 minutes. Friends there fight it with the ordinary
// 손맛; the server turns each replayed fight into damage on one shared
// stamina bar (lounge-fish-together.ts). Eight bosses, two per season; which
// one comes depends on the game season of that day and the weekday slot.
//
// Pure data, types only (lounge-fish-packs.ts registers BOSS_FISH as a pack,
// so the shared catalogs list them; `spots: []` keeps them out of every
// ordinary roll: only the boss round puts one on the hook).
import type { FishDef } from './lounge-items.ts';
import type { Season } from './lounge-calendar.ts';
import type { FishProfile } from './lounge-fish-data.ts';

type Row = Omit<FishDef, 'emoji' | 'spots' | 'time' | 'sky' | 'weight' | 'windowMs'> & { windowMs?: number };
/** Weight 2: a "드묾" fish on every list (never a legend, never rolled: no spots). */
const boss = (r: Row): FishDef => ({ emoji: '', spots: [], time: 'any', sky: 'any', weight: 2, windowMs: 900, ...r });

/** The eight bosses (catalog order: spring → winter). Prices stay inside the rare range (§8). */
export const BOSS_FISH: readonly FishDef[] = [
  boss({ id: 'bosskoi', name: '벚꽃 강의 왕잉어', seasons: ['spring'], sell: 2_600, cm: [110, 160], note: '벚꽃잎이 떠내려가는 강을 거슬러 오르는 늙은 잉어. 비늘마다 꽃잎 무늬가 있어요.' }),
  boss({ id: 'bosstrout', name: '여울목 산천어 대장', seasons: ['spring'], sell: 2_400, cm: [70, 110], note: '윗물 여울에서 제일 센 물살만 골라 타는 대장. 등에 붉은 점이 별자리처럼 박혔어요.' }),
  boss({ id: 'bossturtle', name: '호수의 거북 그림자', seasons: ['summer'], sell: 2_800, cm: [120, 180], note: '여름밤 호수 바닥을 천천히 미끄러지는 커다란 그림자. 등딱지 같은 무늬의 늙은 민물고기예요.' }),
  boss({ id: 'bossknifejaw', name: '갯바위 줄무늬 돌돔왕', seasons: ['summer'], sell: 2_700, cm: [80, 120], note: '갯바위 밑 굴을 혼자 차지한 돌돔. 이빨로 소라 껍데기를 와작 깨 먹어요.' }),
  boss({ id: 'bossgizzard', name: '전어 떼 대장', seasons: ['autumn'], sell: 2_300, cm: [60, 90], note: '가을 바다를 은빛으로 덮는 전어 떼의 맨 앞. 대장이 돌면 떼 전체가 따라 돌아요.' }),
  boss({ id: 'bossmandarin', name: '단풍 호수 쏘가리 장군', seasons: ['autumn'], sell: 2_600, cm: [90, 130], note: '단풍이 비치는 호수의 표범 무늬 장군. 미끼를 한 번 노려보고 나서야 덥석 물어요.' }),
  boss({ id: 'bosscod', name: '얼음 아래 대구왕', seasons: ['winter'], sell: 2_800, cm: [130, 190], note: '살얼음 낀 겨울 바다 밑을 지키는 대구. 입이 커서 작은 물고기는 통째로 삼켜요.' }),
  boss({ id: 'bosscatfish', name: '눈 덮인 연못 메기 할멈', seasons: ['winter'], sell: 2_500, cm: [120, 170], note: '눈 내린 연못 진흙 속에서 겨울잠 대신 마을을 지켜본다는 메기. 수염이 하얗게 셌어요.' }),
];

/** Fight profiles: hard, but the ordinary 손맛 (and 쉬운 손맛) can win them. */
export const BOSS_PROFILE: Readonly<Record<string, FishProfile>> = {
  bosskoi: { behaviour: 'calm', difficulty: 68 },
  bosstrout: { behaviour: 'dart', difficulty: 72 },
  bossturtle: { behaviour: 'sink', difficulty: 70 },
  bossknifejaw: { behaviour: 'mixed', difficulty: 74 },
  bossgizzard: { behaviour: 'dart', difficulty: 66 },
  bossmandarin: { behaviour: 'mixed', difficulty: 72 },
  bosscod: { behaviour: 'sink', difficulty: 70 },
  bosscatfish: { behaviour: 'float', difficulty: 68 },
};
export const BOSS_BUILD: Readonly<Record<string, number>> = {
  bosskoi: 1.1, bosstrout: 0.9, bossturtle: 1.4, bossknifejaw: 1.3,
  bossgizzard: 0.8, bossmandarin: 1, bosscod: 0.9, bosscatfish: 0.7,
};

/** Village waters only (no district flag, rod tier or game-night gate), so every friend can come. */
export type BossSpot = 'river' | 'pond' | 'rapids' | 'lake' | 'rocks' | 'bridge';
export type BossSlot = { weekday: number; spot: BossSpot; fish: string };
/**
 * Two rounds a week (weekday: 0 Sun … 6 Sat, KST), one boss each by the game
 * season of that day. Edit here to move a round; the engine reads only this.
 */
export const BOSS_SCHEDULE: Readonly<Record<Season, readonly [BossSlot, BossSlot]>> = {
  spring: [{ weekday: 2, spot: 'river', fish: 'bosskoi' }, { weekday: 6, spot: 'rapids', fish: 'bosstrout' }],
  summer: [{ weekday: 2, spot: 'lake', fish: 'bossturtle' }, { weekday: 6, spot: 'rocks', fish: 'bossknifejaw' }],
  autumn: [{ weekday: 2, spot: 'rocks', fish: 'bossgizzard' }, { weekday: 6, spot: 'lake', fish: 'bossmandarin' }],
  winter: [{ weekday: 2, spot: 'rocks', fish: 'bosscod' }, { weekday: 6, spot: 'pond', fish: 'bosscatfish' }],
};
export const BOSS_WEEKDAYS = [2, 6] as const;
/** Real 21:00 KST (user's choice), open for 30 minutes. */
export const BOSS_HOUR = 21;
export const BOSS_OPEN_MS = 30 * 60_000;
/** Notices start a week ahead (돌아온 오늘, 친구 목록, 마을 게시판). */
export const BOSS_NOTICE_DAYS = 7;
/**
 * Shared stamina: BOSS_HP_BASE + BOSS_HP_PER × fighters. A clean catch
 * deals about 1,300 and each friend may land BOSS_HITS_MAX hits a round, so
 * one friend needs ~9 good fights (of 12), two need ~6 each, eight ~4 each.
 */
export const BOSS_HP_BASE = 7_000;
export const BOSS_HP_PER = 5_000;
export const BOSS_HITS_MAX = 12;
/**
 * Damage: per tick with the fish inside the zone, plus a landing and a
 * perfect bonus; a fight that got away counts BOSS_DMG_ESCAPE of its ticks
 * (holding on matters); one hit at most BOSS_HIT_MAX. A clean fight ≈ 1,300.
 */
export const BOSS_DMG_TICK = 4;
export const BOSS_DMG_LAND = 600;
export const BOSS_DMG_PERFECT = 200;
export const BOSS_DMG_ESCAPE = 0.6;
export const BOSS_HIT_MAX = 2_000;
/** Fishing XP for a boss fight (each hit, landed or not), and the reward size cap with 쉬운 손맛. */
export const BOSS_XP = 40;
export const BOSS_EASY_SIZE = 0.8;
/** 쉬운 손맛 widens the zone 1.4×, so its damage counts ×0.8 (like the weekly cup score). */
export const BOSS_EASY_DMG = 0.8;
/** 조합 점수 for a won round (FX2 guildAward hooks in; recorded until then). */
export const BOSS_GUILD_PTS = 30;
/** Rounds kept for notices and the 수첩 (newest first). */
export const BOSS_HISTORY = 8;
