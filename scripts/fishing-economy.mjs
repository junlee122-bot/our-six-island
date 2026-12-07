// 낚시 수익 점검 (design-fishing-upgrade.md §10): plays one hour of fishing
// through the real engine (cast → hook → fight with the reference player →
// land), sells the catch through the real sell path (demand curves, market
// taper, quality) and compares it with farming per hour.
//
//   node --experimental-strip-types --no-warnings scripts/fishing-economy.mjs
import { emptyLife, ensureLifeMember, lifeAction, lifeView, CROP_INFO, CROPS } from '../app/lounge-life.ts';
import { newLoungeLedger, registerWallet, validateLedger, kstDay } from '../app/lounge-economy.ts';
import { seasonOf, weatherOf, gameHour, GAME_HOUR_MS } from '../app/lounge-calendar.ts';
import { botPlay, TICK_MS } from '../app/lounge-fish-minigame.ts';
import { LURE_DEFS } from '../app/lounge-fish-gear-data.ts';

const HOUR = 3_600_000;
const UID = '11111111-1111-4111-8111-111111111111';
const M = { id: UID, actor: 0 };
/** Seconds around each fish that are not the bite wait or the fight. */
const OVERHEAD_MS = 1_000 + 400 + 2_500; // cast swing, reaction, reading the card

/** The first dry day of `season` at game hour `hour` (an hour of fishing then runs through a whole game day). */
function findTime(season, hour) {
  const T0 = Date.UTC(2026, 8, 24, 3);
  for (let t = T0; t < T0 + 28 * 24 * HOUR; t += GAME_HOUR_MS)
    if (seasonOf(t) === season && gameHour(t) === hour && !['rain', 'storm'].includes(weatherOf(kstDay(t)))) return t;
  throw new Error('no time');
}

function hourOfFishing({ spot, season, hour, rod = 1, level = 0, bait, bot = { react: 7, look: 3 }, gear = {}, place }) {
  let ledger = registerWallet(newLoungeLedger(), `wallet-${UID}`);
  let life = ensureLifeMember(emptyLife(), UID, 0);
  life.flags = ['bridge', 'lights'];
  life.growth = { u: { [UID]: { xp: { fish: [0, 60, 160, 320, 560, 900, 1400, 2100, 3100, 4500][Math.max(0, level - 1)] ?? 0 }, tools: { rod } } } };
  if (bait) ((life.ext ??= {})[UID] ??= {}).inv = { [bait]: 999 };
  // 낚시 FX8 gear: a lure (re-armed when worn out), a 찌 in slot 0, armed 표적 미끼.
  const inv0 = ((life.ext ??= {})[UID] ??= {}).inv ??= {};
  if (gear.lure) inv0[gear.lure] = 99;
  if (gear.tackle) inv0[gear.tackle] = 1;
  if (gear.target) life.fishGear = { u: { [UID]: { t: { [gear.target]: 30 }, arm: gear.target } } };
  const act = (a, at) => {
    const next = lifeAction(life, ledger, M, a, at);
    life = next.life;
    ledger = next.ledger;
  };
  const start = findTime(season, hour);
  if (gear.tackle) act({ kind: 'anglerTackle', slot: 0, item: gear.tackle }, start - 1);
  let at = start,
    tries = 0,
    caught = 0,
    lures = 0;
  while (at < start + HOUR) {
    if (gear.lure && !life.fishGear?.u?.[UID]?.l) {
      act({ kind: 'lureSet', item: gear.lure }, at);
      lures++;
    }
    if (gear.target && !(life.fishGear?.u?.[UID]?.t?.[gear.target] > 0)) life.fishGear.u[UID] = { ...life.fishGear.u[UID], t: { [gear.target]: 30 }, arm: gear.target };
    // FX7: puts me where the new waters are (aboard the 여섯섬 ferry, on a lake floor).
    place?.(life, at);
    try {
      act({ kind: 'anglerCast', spot, ...(bait ? { bait } : {}) }, at);
    } catch (e) {
      // 밤 항구 closes at game dawn: wait for it to open again (the hour still counts).
      if (e?.status !== 409) throw e;
      at += GAME_HOUR_MS / 4;
      continue;
    }
    const cast = lifeView(life, UID, 0, at).angling.me.cast;
    const hookAt = cast.biteAt + 400;
    act({ kind: 'anglerHook', token: cast.token }, hookAt);
    const fight = lifeView(life, UID, 0, hookAt).angling.me.fight;
    const play = botPlay(fight.setup, bot);
    const landAt = hookAt + play.result.ticks * TICK_MS + 50;
    act({ kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
    tries++;
    if (lifeView(life, UID, 0, landAt).angling.me.last.ok) caught++;
    at = landAt + OVERHEAD_MS;
  }
  // Sell everything that is a fish, one species at a time (the way a player would).
  const inv = lifeView(life, UID, 0, at).me.inv;
  const before = ledger.accounts[`wallet-${UID}`];
  let baitCost = 0;
  for (const [id, n] of Object.entries(inv)) {
    if (id.startsWith('bait') || id.startsWith('lure-') || id.startsWith('tackle-')) continue;
    try {
      act({ kind: 'sellItem', item: id, n }, at);
    } catch {
      /* seeds/food parcels are not sold here */
    }
  }
  if (bait) baitCost = (999 - (lifeView(life, UID, 0, at).me.inv[bait] ?? 0)) * (bait === 'bait-shrimp' ? 80 : bait === 'bait-dough' ? 40 : 150);
  validateLedger(ledger);
  const earned = ledger.accounts[`wallet-${UID}`] - before;
  return { tries, caught, earned, net: earned - baitCost - lures * (gear.lure ? LURE_DEFS[gear.lure].price : 0) };
}

/** The pre-upgrade flow (cast → reel on the bite, no fight) for comparison. */
function hourOfLegacy({ spot, season, hour }) {
  let ledger = registerWallet(newLoungeLedger(), `wallet-${UID}`);
  let life = ensureLifeMember(emptyLife(), UID, 0);
  const act = (a, at) => {
    const next = lifeAction(life, ledger, M, a, at);
    life = next.life;
    ledger = next.ledger;
  };
  const start = findTime(season, hour);
  let at = start,
    tries = 0;
  while (at < start + HOUR) {
    act({ kind: 'cast', spot }, at);
    const p = lifeView(life, UID, 0, at).me.fishing.pending;
    act({ kind: 'reel', token: p.token, timingMs: 300 }, p.biteAt + 400);
    tries++;
    at = p.biteAt + 400 + OVERHEAD_MS;
  }
  const before = ledger.accounts[`wallet-${UID}`];
  for (const [id, n] of Object.entries(lifeView(life, UID, 0, at).me.inv)) {
    try {
      act({ kind: 'sellItem', item: id, n }, at);
    } catch {
      /* not sellable */
    }
  }
  return { tries, earned: ledger.accounts[`wallet-${UID}`] - before };
}

const rows = [
  ['강 · 봄 낮 · 낚싯대 1단', { spot: 'river', season: 'spring', hour: 12 }],
  ['연못 · 여름 낮 · 낚싯대 1단', { spot: 'pond', season: 'summer', hour: 12 }],
  ['갯바위 · 가을 낮 · 3단 · 새우 미끼 · Lv6', { spot: 'rocks', season: 'autumn', hour: 12, rod: 3, level: 6, bait: 'bait-shrimp' }],
  ['밤 항구 · 가을 22시 · 3단 · Lv6', { spot: 'harbor', season: 'autumn', hour: 22, rod: 3, level: 6 }],
  ['바다 데크 · 겨울 낮 · 4단 · Lv10 · 잘하는 친구', { spot: 'sea', season: 'winter', hour: 12, rod: 4, level: 10, bot: { react: 3, look: 6 } }],
];
// 낚시 FX7 새 물 (design-fishing-expansion §5, §8): the same hour at the new
// waters, against the 바다 데크 row above (the same rod and friend). The ferry
// trip is 30 minutes and costs ISLE_FARE once a day; the hour rate is what counts.
const aboard = (life, at) => {
  life.flags = [...new Set([...(life.flags ?? []), 'ferry', 'lift'])];
  const u = ((life.fishWaters ??= {}).u ??= {});
  if (!u[UID]?.isle || at >= u[UID].isle.dep + 30 * 60_000) u[UID] = { isle: { dep: at, fare: 0 } };
};
const onFloor = (floor) => (life) => {
  life.flags = [...new Set([...(life.flags ?? []), 'lift'])];
  life.growth.u[UID].mine = { at: floor, deep: 20 };
};
/** [name, the new water, the 바다 데크 hour it is measured against (same season, rod and friend)]. */
const pro = { level: 10, bot: { react: 3, look: 6 } };
const fx7Rows = [
  ['여섯섬 바다 · 겨울 낮 · 4단', { spot: 'tropic', season: 'winter', hour: 12, rod: 4, ...pro, place: aboard }, { spot: 'sea', season: 'winter', hour: 12, rod: 4, ...pro }],
  ['여섯섬 바다 · 여름 낮 · 4단', { spot: 'tropic', season: 'summer', hour: 12, rod: 4, ...pro, place: aboard }, { spot: 'sea', season: 'summer', hour: 12, rod: 4, ...pro }],
  ['여섯섬 바다 · 여름 낮 · 5단', { spot: 'tropic', season: 'summer', hour: 12, rod: 5, ...pro, place: aboard }, { spot: 'sea', season: 'summer', hour: 12, rod: 5, ...pro }],
  ['지하호수 13층 · 겨울 · 4단', { spot: 'cave', season: 'winter', hour: 12, rod: 4, ...pro, place: onFloor(13) }, { spot: 'sea', season: 'winter', hour: 12, rod: 4, ...pro }],
  ['지하호수 18층 · 겨울 · 4단', { spot: 'cave', season: 'winter', hour: 12, rod: 4, ...pro, place: onFloor(18) }, { spot: 'sea', season: 'winter', hour: 12, rod: 4, ...pro }],
];
console.log('낚시 1시간 (첫 판매, 하루 수요 곡선 적용 · 물고기는 같은 어종 4마리까지 제값, 시장 포화·하루 한도 없음)');
for (const [name, opts] of rows) {
  const r = hourOfFishing(opts);
  console.log(`  ${name.padEnd(34)} 시도 ${String(r.tries).padStart(3)} · 낚음 ${String(r.caught).padStart(3)} · 판매 ${r.earned.toLocaleString('en-US').padStart(7)}범 · 미끼 뺀 ${r.net.toLocaleString('en-US').padStart(7)}범`);
}
console.log('');
console.log('낚시 FX7 새 물 (같은 한 시간, 같은 계절·낚싯대·친구의 바다 데크 대비 · ±15% 안이어야 함)');
let fx7Worst = 0;
for (const [name, opts, base] of fx7Rows) {
  const r = hourOfFishing(opts),
    deck = hourOfFishing(base).earned,
    d = (r.earned / deck - 1) * 100;
  fx7Worst = Math.max(fx7Worst, Math.abs(d));
  console.log(`  ${name.padEnd(24)} 시도 ${String(r.tries).padStart(3)} · 판매 ${r.earned.toLocaleString('en-US').padStart(7)}범 · 바다 데크 ${deck.toLocaleString('en-US').padStart(7)}범 · ${d >= 0 ? '+' : ''}${d.toFixed(1)}%`);
}
console.log(`  가장 큰 차이 ${fx7Worst.toFixed(1)}% (${fx7Worst <= 15 ? '±15% 안' : '±15% 밖!'}) · 여섯섬 배는 하루 한 번 30분, 뱃삯 20,000범`);
// 낚시 FX8 (design-fishing-expansion §6, §8): the same hour with each new piece
// of gear. Lures are charged at their shop price per 30 casts; 표적 미끼 is
// not costed (it is made from a fish or 어란 the player already has). The design
// keeps the catch income (판매) within ±15% of the hour without gear; 미끼 뺀
// also takes off what the worn-out lures cost.
console.log('\n낚시 FX8 장비 (같은 한 시간, 장비 없는 값 대비 · 판매 변화가 ±15% 안이어야 함)');
const fx8Rows = [
  ['강 · 여름 · 웜', { spot: 'river', season: 'summer', hour: 12 }, { lure: 'lure-worm' }],
  ['강 · 봄 · 스피너', { spot: 'river', season: 'spring', hour: 12 }, { lure: 'lure-spinner' }],
  ['갯바위 · 가을 · 3단 · Lv6 · 에기', { spot: 'rocks', season: 'autumn', hour: 12, rod: 3, level: 6 }, { lure: 'lure-egi' }],
  ['밤 항구 · 3단 · Lv6 · 고요 찌', { spot: 'harbor', season: 'autumn', hour: 22, rod: 3, level: 6 }, { tackle: 'tackle-calm' }],
  ['밤 항구 · 3단 · Lv6 · 쌍둥이 찌', { spot: 'harbor', season: 'autumn', hour: 22, rod: 3, level: 6 }, { tackle: 'tackle-twin' }],
  ['연못 · 표적 미끼(잉어)', { spot: 'pond', season: 'summer', hour: 12 }, { target: 'carp' }],
];
const fx8Worst = [];
const pctOf = (a, b) => (b ? ((a - b) / b) * 100 : 0);
const signed = (x) => `${x >= 0 ? '+' : ''}${x.toFixed(1)}%`;
for (const [name, opts, gear] of fx8Rows) {
  const base = hourOfFishing(opts),
    withGear = hourOfFishing({ ...opts, gear });
  const gross = pctOf(withGear.earned, base.earned);
  fx8Worst.push(Math.abs(gross));
  console.log(
    `  ${name.padEnd(28)} 판매 ${base.earned.toLocaleString('en-US').padStart(7)} → ${withGear.earned.toLocaleString('en-US').padStart(7)}범 ${signed(gross).padStart(7)} · 미끼 뺀 ${signed(pctOf(withGear.net, base.net)).padStart(7)}`,
  );
}
const worst = Math.max(...fx8Worst);
console.log(`  판매 변화 가장 큰 것 ${worst.toFixed(1)}% ${worst <= 15 ? '(±15% 안)' : '(±15% 넘음!)'}`);
if (worst > 15) process.exitCode = 1;
const legacy = hourOfLegacy({ spot: 'river', season: 'spring', hour: 12 });
console.log(`  (업그레이드 전) 강 · 봄 낮 · 1단               시도 ${legacy.tries} · 판매 ${legacy.earned.toLocaleString('en-US')}범`);
console.log('\n농사 (12칸, 씨앗값 뺀 이익, 수확 품질·계절 가산 없음)');
for (const c of CROPS) {
  const info = CROP_INFO[c],
    hours = info.growMs / HOUR,
    profit = info.sell - info.seed;
  console.log(`  ${info.name.padEnd(6)} ${hours.toFixed(1).padStart(4)}시간 · 칸당 ${profit.toLocaleString('en-US').padStart(6)} · 12칸 시간당 ${Math.round((profit * 12) / hours).toLocaleString('en-US').padStart(7)}범 (손 쓰는 시간 몇 분)`);
}
