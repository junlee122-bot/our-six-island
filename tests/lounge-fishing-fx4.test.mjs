// 낚시 대확장 FX4: 보여 주는 수집 (살아 있는 수족관, 어탁·대물 트로피).
import test from 'node:test';
import assert from 'node:assert/strict';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife, packLife } from '../app/lounge-life.ts';
import { newLoungeLedger, registerWallet, validateLedger, kstDay } from '../app/lounge-economy.ts';
import { FISH_BY_ID, FURNITURE_BY_REF } from '../app/lounge-items.ts';
import { catalogEntry } from '../app/lounge-bedroom-catalog.ts';
import { TICK_MS, botPlay } from '../app/lounge-fish-minigame.ts';
import { fishQualitySplit } from '../app/lounge-fish-quality.ts';
import {
  AQUA_LARGE,
  AQUA_MAX,
  AQUA_MID,
  AQUA_SLOTS,
  AQUA_SMALL,
  FRESH_MAX,
  GYOTAKU,
  TAKU_MAX,
  TROPHY_BOSS,
  isAquaAction,
} from '../app/lounge-fish-aqua-data.ts';
import { AQUA_REJECT, aquaCap, fx4AfterCatch, fx4Granted, readAqua, registerGuildAquariumBonus } from '../app/lounge-fish-aqua.ts';
import { bossHp, bossSlotOfDay } from '../app/lounge-fish-together.ts';

const UIDS = [0, 1, 2, 3].map((i) => `${i}${i}${i}${i}${i}${i}${i}${i}-1111-4111-8111-11111111111${i}`);
const T0 = Date.UTC(2026, 11, 1, 3); // 2026-12-01 12:00 KST

function world(n = 1) {
  const members = UIDS.slice(0, n).map((id, actor) => ({ id, actor }));
  let ledger = newLoungeLedger();
  let life = emptyLife();
  for (const m of members) {
    ledger = registerWallet(ledger, `wallet-${m.id}`);
    life = ensureLifeMember(life, m.id, m.actor);
  }
  const s = { members, life, ledger };
  s.act = (m, a, now) => {
    const next = lifeAction(s.life, s.ledger, m, a, now);
    s.life = next.life;
    s.ledger = next.ledger;
    validateLedger(s.ledger);
    return next;
  };
  s.fails = (m, a, now, message) => assert.throws(() => s.act(m, a, now), { message });
  s.view = (m, now) => lifeView(s.life, m.id, m.actor, now);
  s.inv = (m, id) => s.life.ext?.[m.id]?.inv?.[id] ?? 0;
  s.furn = (m, ref, n) => {
    const x = ((s.life.ext ??= {})[m.id] ??= {});
    (x.furn ??= {})[ref] = n;
  };
  s.give = (m, id, n, silver = 0, gold = 0) => {
    const x = ((s.life.ext ??= {})[m.id] ??= {});
    (x.inv ??= {})[id] = n;
    const u = (((s.life.angling ??= {}).u ??= {})[m.id] ??= {});
    if (silver || gold) (u.fq ??= {})[id] = [silver, gold];
  };
  return s;
}
/** One ordinary catch at a water (cast, hook at the bite, a good player, land). */
function landOne(s, m, spot, at) {
  s.act(m, { kind: 'anglerCast', spot }, at);
  const cast = s.view(m, at).angling.me.cast;
  const hookAt = cast.biteAt + 120;
  s.act(m, { kind: 'anglerHook', token: cast.token }, hookAt);
  const fight = s.view(m, hookAt).angling.me.fight;
  const play = botPlay(fight.setup);
  const landAt = hookAt + play.result.ticks * TICK_MS + 50;
  s.act(m, { kind: 'anglerLand', token: fight.token, runs: play.runs }, landAt);
  return { landAt, last: s.view(m, landAt).angling.me.last };
}

// ------------------------------------------------------------ data
test('pieces: 작은 어항·중간 수족관 on the 기본 가구 shelf, 어탁·트로피 unsold wall pieces, slots 3·6·12', () => {
  assert.deepEqual([AQUA_SLOTS[AQUA_SMALL], AQUA_SLOTS[AQUA_MID], AQUA_SLOTS[AQUA_LARGE]], [3, 6, 12]);
  assert.equal(AQUA_LARGE, 'furn-aquarium', '대형 수족관 is the old piece');
  for (const ref of [AQUA_SMALL, AQUA_MID]) {
    assert.ok(FURNITURE_BY_REF[ref].basic, `${ref} is always for sale`);
    assert.ok(FURNITURE_BY_REF[ref].price >= 10_000 && FURNITURE_BY_REF[ref].price <= FURNITURE_BY_REF[AQUA_LARGE].price);
    assert.equal(catalogEntry(ref).kind, 'prop');
  }
  assert.ok(FURNITURE_BY_REF[AQUA_SMALL].price < FURNITURE_BY_REF[AQUA_MID].price);
  for (const ref of [GYOTAKU, TROPHY_BOSS]) {
    assert.ok(FURNITURE_BY_REF[ref].unsold, `${ref} is a reward`);
    assert.equal(catalogEntry(ref).mount, 'wall');
    assert.ok(catalogEntry(ref).premium, 'counted against ownership like other premium pieces');
  }
  assert.ok(isAquaAction({ kind: 'aquaPut', fish: 'carp' }));
  assert.ok(!isAquaAction({ kind: 'sell' }));
});

// ------------------------------------------------------------ C1 put / take
test('aquarium: no tank, no fish; slots follow the owned aquariums and cap at AQUA_MAX', () => {
  const s = world();
  const [a] = s.members;
  s.give(a, 'carp', 2);
  s.fails(a, { kind: 'aquaPut', fish: 'carp' }, T0, AQUA_REJECT.noTank);
  s.furn(a, AQUA_SMALL, 1);
  assert.equal(aquaCap(s.life, a.id), 3);
  s.furn(a, AQUA_MID, 1);
  s.furn(a, AQUA_LARGE, 1);
  assert.equal(aquaCap(s.life, a.id), 21);
  s.furn(a, AQUA_LARGE, 9);
  assert.equal(aquaCap(s.life, a.id), AQUA_MAX);
  assert.equal(s.view(a, T0).aqua.cap, AQUA_MAX);
});

test('aquarium: a fish goes in out of the bag (quality kept), cannot be sold, comes back out with its quality', () => {
  const s = world();
  const [a] = s.members;
  s.furn(a, AQUA_SMALL, 1);
  s.give(a, 'carp', 3, 1, 1); // normal 1, silver 1, gold 1
  s.act(a, { kind: 'aquaPut', fish: 'carp', q: 2 }, T0);
  assert.equal(s.inv(a, 'carp'), 2);
  assert.deepEqual(fishQualitySplit(s.life, a.id, 'carp'), [1, 1, 0], 'the gold one went in');
  s.fails(a, { kind: 'aquaPut', fish: 'carp', q: 2 }, T0 + 1, AQUA_REJECT.fish);
  s.act(a, { kind: 'aquaPut', fish: 'carp', q: 0 }, T0 + 2);
  s.act(a, { kind: 'aquaPut', fish: 'carp', q: 1 }, T0 + 3);
  assert.equal(s.inv(a, 'carp'), 0, 'the bag is empty: nothing left to sell or give');
  const tank = s.view(a, T0 + 3).aqua.me.tank;
  assert.deepEqual(tank.map((t) => t.q), [2, 0, 1]);
  // Full (3 slots).
  s.give(a, 'crucian', 1);
  s.fails(a, { kind: 'aquaPut', fish: 'crucian' }, T0 + 4, AQUA_REJECT.full);
  // Out again: the gold one returns gold.
  s.act(a, { kind: 'aquaTake', id: tank[0].id }, T0 + 5);
  assert.deepEqual(fishQualitySplit(s.life, a.id, 'carp'), [0, 0, 1]);
  s.fails(a, { kind: 'aquaTake', id: tank[0].id }, T0 + 6, AQUA_REJECT.gone);
  s.fails(a, { kind: 'aquaPut', fish: 'not-a-fish' }, T0 + 7, AQUA_REJECT.fish);
  s.fails(a, { kind: 'aquaPut', fish: 'carp', q: 7 }, T0 + 8, AQUA_REJECT.invalid);
  // A tank fish cannot be sold: selling more than the bag holds fails.
  assert.throws(() => s.act(a, { kind: 'sellItem', item: 'carp', n: 2 }, T0 + 9));
});

test('aquarium: a fish keeps the size and day of its catch; an older bag fish reads as size unknown', () => {
  const s = world();
  const [a] = s.members;
  s.furn(a, AQUA_MID, 1);
  // Three remembered catches of 잉어 (normal), two still in the bag.
  fx4AfterCatch(s.life, a.id, a.actor, 'carp', 41, 0, false, false, T0 - 3_000);
  fx4AfterCatch(s.life, a.id, a.actor, 'carp', 66, 0, false, false, T0 - 2_000);
  fx4AfterCatch(s.life, a.id, a.actor, 'carp', 52, 0, false, false, T0 - 1_000);
  s.give(a, 'carp', 2);
  const row = s.view(a, T0).aqua.bag.find((r) => r.fish === 'carp' && r.q === 0);
  assert.equal(row.cm, 66, 'the bag row shows the size it would bring');
  s.act(a, { kind: 'aquaPut', fish: 'carp' }, T0);
  let tank = s.view(a, T0).aqua.me.tank;
  assert.equal(tank[0].cm, 66);
  assert.equal(tank[0].at, T0 - 2_000, 'caught day, not the day it went in');
  s.act(a, { kind: 'aquaPut', fish: 'carp' }, T0 + 1);
  tank = s.view(a, T0 + 1).aqua.me.tank;
  assert.equal(tank[1].cm, 52, 'next best recent catch');
  // A fish from before FX4: no size.
  s.give(a, 'crucian', 1);
  s.act(a, { kind: 'aquaPut', fish: 'crucian' }, T0 + 2);
  const old = s.view(a, T0 + 2).aqua.me.tank[2];
  assert.equal(old.est, true);
  assert.equal(old.cm, 0);
  // Taken out and put back: same size.
  s.act(a, { kind: 'aquaTake', id: tank[0].id }, T0 + 3);
  s.act(a, { kind: 'aquaPut', fish: 'carp' }, T0 + 4);
  assert.equal(s.view(a, T0 + 4).aqua.me.tank.at(-1).cm, 66);
});

test('aquarium: a real catch is remembered (FRESH_MAX newest) and friends see my tank by actor', () => {
  const s = world(2);
  const [a, b] = s.members;
  s.furn(a, AQUA_SMALL, 1);
  const r = landOne(s, a, 'pond', T0);
  assert.ok(r.last.ok, 'landed');
  const fresh = s.life.aqua.u[a.id].fresh;
  assert.equal(fresh.at(-1).f, r.last.fish);
  assert.equal(fresh.at(-1).cm, r.last.cm);
  s.act(a, { kind: 'aquaPut', fish: r.last.fish, q: Math.min(2, r.last.quality) }, r.landAt + 1_000);
  const seen = s.view(b, r.landAt + 1_000).aqua.rooms[String(a.actor)];
  assert.equal(seen.tank.length, 1);
  assert.equal(seen.tank[0].cm, r.last.cm);
  for (let i = 0; i < FRESH_MAX + 5; i++) fx4AfterCatch(s.life, a.id, a.actor, 'crucian', 10 + i, 0, false, false, T0 + i);
  assert.equal(s.life.aqua.u[a.id].fresh.length, FRESH_MAX);
});

test('aquarium: FX2 guild bonus slots once registered; a broken hook reads as 0', () => {
  const s = world();
  const [a] = s.members;
  assert.equal(aquaCap(s.life, a.id), 0);
  registerGuildAquariumBonus(() => 4);
  try {
    assert.equal(aquaCap(s.life, a.id), 0, 'no bonus without a tank');
    s.furn(a, AQUA_SMALL, 1);
    assert.equal(aquaCap(s.life, a.id), 7);
    registerGuildAquariumBonus(() => {
      throw new Error('x');
    });
    assert.equal(aquaCap(s.life, a.id), 3);
    registerGuildAquariumBonus(() => -5);
    assert.equal(aquaCap(s.life, a.id), 3);
  } finally {
    registerGuildAquariumBonus(() => 0);
  }
});

// ------------------------------------------------------------ C2 어탁
test('어탁: a village record carves one (species, size, day, catcher); only a bigger catch re-carves it', () => {
  const s = world(2);
  const [a, b] = s.members;
  const r = landOne(s, a, 'pond', T0);
  assert.ok(r.last.record, 'first of its kind is a village record');
  assert.equal(s.life.ext[a.id].furn[GYOTAKU], 1, 'one 어탁 piece');
  const t = s.view(a, r.landAt).aqua.me.taku[0];
  assert.deepEqual(
    { kind: t.kind, fish: t.fish, cm: t.cm, actor: t.actor, why: t.why },
    { kind: 'gyotaku', fish: r.last.fish, cm: r.last.cm, actor: a.actor, why: 'record' },
  );
  // Smaller (no record): nothing new.
  fx4AfterCatch(s.life, a.id, a.actor, r.last.fish, r.last.cm - 1, 0, false, false, T0 + 10);
  assert.equal(s.life.aqua.u[a.id].taku[0].cm, r.last.cm);
  // Bigger record: re-carved, still one piece.
  fx4AfterCatch(s.life, a.id, a.actor, r.last.fish, r.last.cm + 5, 0, true, false, T0 + 20);
  assert.equal(s.life.aqua.u[a.id].taku[0].cm, r.last.cm + 5);
  assert.equal(s.life.aqua.u[a.id].taku[0].at, T0 + 20);
  assert.equal(s.life.ext[a.id].furn[GYOTAKU], 1);
  // A legend (any size) carves one for that species; b sees a's 어탁 on a visit.
  fx4AfterCatch(s.life, a.id, a.actor, 'koi', 60, 2, false, true, T0 + 30);
  assert.equal(s.life.ext[a.id].furn[GYOTAKU], 2);
  assert.equal(s.view(b, T0 + 30).aqua.rooms[String(a.actor)].taku.length, 2);
  assert.equal(s.view(b, T0 + 30).aqua.rooms[String(a.actor)].taku[1].why, 'legend');
  // The pieces are unsold rewards (never for debts) and the list is bounded.
  for (let i = 0; i < TAKU_MAX + 5; i++) fx4AfterCatch(s.life, a.id, a.actor, Object.keys(FISH_BY_ID)[i], 10, 0, true, false, T0 + 40 + i);
  assert.ok(s.life.aqua.u[a.id].taku.length <= TAKU_MAX);
});

test('대물 트로피: every fighter of a won 협동 대물 round gets one, re-carved only when bigger', () => {
  const s = world(2);
  const [a, b] = s.members;
  let slot;
  for (let d = kstDay(T0); !slot; d++) slot = bossSlotOfDay(d);
  // A won round: FX3's grant path (grantFishCatch) for each fighter.
  s.life.fishx = { boss: [{ key: slot.key, fish: slot.fish, spot: slot.spot, startsAt: slot.startsAt, hits: { [a.id]: { a: 0, d: bossHp(2), n: 3 }, [b.id]: { a: 1, d: 100, n: 1 } } }] };
  fx4Granted(s.life, b.id, slot.fish, 120, 1, true, slot.startsAt + 60_000);
  assert.equal(s.life.ext[b.id].furn[TROPHY_BOSS], 1);
  const t = s.view(b, slot.startsAt).aqua.me.taku[0];
  assert.equal(t.kind, 'boss');
  assert.equal(t.actor, 1, 'catcher from the round when no catch of mine was seen yet');
  fx4Granted(s.life, b.id, slot.fish, 100, 1, true, slot.startsAt + 70_000);
  assert.equal(s.life.aqua.u[b.id].taku[0].cm, 120);
  fx4Granted(s.life, b.id, 'carp', 50, 0, false, slot.startsAt + 80_000);
  assert.equal(s.life.ext[b.id].furn[TROPHY_BOSS], 1, 'an ordinary grant gives no trophy');
});

// ------------------------------------------------------------ saves
test('saves: old worlds read empty, the round trip is exact, hostile data is bounded', () => {
  assert.deepEqual(readAqua(undefined), {});
  assert.deepEqual(readLife({}).aqua, undefined);
  const s = world();
  const [a] = s.members;
  s.furn(a, AQUA_SMALL, 1);
  s.give(a, 'carp', 1);
  s.act(a, { kind: 'aquaPut', fish: 'carp' }, T0);
  fx4AfterCatch(s.life, a.id, a.actor, 'carp', 70, 1, true, false, T0 + 1);
  const back = readLife(JSON.parse(JSON.stringify(packLife(s.life))));
  assert.deepEqual(back.aqua, s.life.aqua);
  const hostile = readAqua({
    u: {
      [a.id]: {
        a: 99,
        tank: [...Array(500)].map((_, i) => ({ id: `t-${i}`, f: 'carp', cm: 10, q: 0, at: 1, in: 1 })).concat([{ id: 'x', f: 'carp' }]),
        fresh: [...Array(500)].map(() => ({ f: 'carp', cm: 9_999, q: 0, at: 1 })),
        taku: [{ k: 't', f: 'carp', cm: 10, at: 1, a: 0 }, { k: 't', f: 'carp', cm: 20, at: 1, a: 0 }, { k: 'z', f: 'carp', cm: 1, at: 1, a: 0 }],
      },
      'not-a-uid': { tank: [] },
    },
  });
  const u = hostile.aqua.u[a.id];
  assert.equal(u.a, undefined);
  assert.equal(u.tank.length, AQUA_MAX);
  assert.equal(u.fresh, undefined, 'impossible sizes dropped');
  assert.equal(u.taku.length, 1, 'one per kind and species');
  assert.equal(Object.keys(hostile.aqua.u).length, 1);
});

// ------------------------------------------------------------ cloud: in my own room
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { AQUA_PLACE_REJECT } from '../app/lounge-fish-aqua-data.ts';

test('cloud: the aquarium is tended in my own room only (not outside, not in a friend\'s room)', async () => {
  const s = { w: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} }, now: T0 };
  const p = { id: crypto.randomUUID(), actor: 0, username: ACCOUNT_IDS[0], connection: crypto.randomUUID(), sequence: 0, epoch: 0, code: '' };
  const run = async (op, extra = {}) => {
    const command = {
      op,
      connection: p.connection,
      ...(p.code ? { code: p.code } : {}),
      ...(!['read', 'wallet'].includes(op) ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
      ...(['open', 'join'].includes(op) ? { epoch: p.epoch } : {}),
      ...extra,
    };
    const r = cloudTransition(s.w, p, command, await commandHash(command), s.now);
    s.w = r.state;
    p.epoch = r.response.epoch;
    if (r.response.code) p.code = r.response.code;
    return r.response;
  };
  assert.equal((await run('open')).ok, true);
  const x = ((s.w.life.ext ??= {})[p.id] ??= {});
  x.furn = { [AQUA_SMALL]: 1 };
  x.inv = { carp: 1 };
  const outside = await run('action', { action: { kind: 'aquaPut', fish: 'carp' } });
  assert.equal(outside.error, AQUA_PLACE_REJECT);
  assert.equal((await run('action', { action: { kind: 'area', area: 'home', home: 0 } })).ok, true);
  s.now += 1_000;
  const put = await run('action', { action: { kind: 'aquaPut', fish: 'carp' } });
  assert.equal(put.ok, true, put.error);
  assert.equal(put.life.aqua.me.tank.length, 1);
  assert.equal(s.w.life.ext[p.id].inv?.carp ?? 0, 0);
});
