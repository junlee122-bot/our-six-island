import test from 'node:test';
import assert from 'node:assert/strict';
import { ACTOR_IDS, ACCOUNT_IDS } from '../app/lounge-roster.ts';
import {
  DEFAULT_SEPARATES,
  SEPARATE_UPPERS,
  SEPARATE_LOWERS,
  SEPARATE_SHOES,
  TOP_COLORS,
  SEPARATE_WASHES,
  canLayer,
  collectionsFor,
  defaultLook,
  freshLounge,
  readLook,
  readLounge,
  readLoungeStrict,
} from '../app/lounge-look.ts';
import {
  friendVisitView,
  jsonbTextBytes,
  PROFILE_SAVE_MAX_BYTES,
  serverAccountSave,
} from '../app/lounge-accounts.ts';
import {
  BEDROOM_LIMITS,
  DEFAULT_BED,
  roomUnlocks,
} from '../app/lounge-bedroom-data.ts';
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { LOOK_THROTTLE_MS } from '../app/lounge-room.ts';
import { newLoungeLedger } from '../app/lounge-economy.ts';

const custom = {
  upper: 'varsity',
  lower: 'joggers',
  shoes: 'high',
  color: 'berry',
  wash: 'navy',
};

test('existing presets and complete costumes never acquire or retain separate clothes', () => {
  assert.deepEqual(ACTOR_IDS.filter(canLayer), ACTOR_IDS);
  for (const actor of [null, -1, 2.5, 8, '2'])
    assert.equal(canLayer(actor), false);
  for (const actor of ACTOR_IDS) {
    for (const { id: collection } of collectionsFor(actor)) {
      const look = { ...defaultLook(actor), collection };
      assert.deepEqual(readLook(look, actor), look);
      assert.equal(Object.hasOwn(look, 'layers'), false);
      const mixed = { ...look, layers: custom };
      assert.deepEqual(
        readLook(mixed, actor),
        collection === 'classic' ? mixed : look,
      );
    }
    const save = freshLounge(actor);
    assert.deepEqual(readLoungeStrict(JSON.stringify(save), actor), save);
  }
});

test('separates accept only known ids and preserve independent colors and accessories', () => {
  for (const actor of ACTOR_IDS) {
    const look = {
      ...defaultLook(actor),
      hairColor: '#3751bf',
      skinColor: '#b48259',
      clip: true,
    };
    for (const layers of [null, 1, [], 'hoodie', {}, { upper: 'unknown' }])
      assert.deepEqual(readLook({ ...look, layers }, actor), look);
    const partial = {
      upper: '<bad>',
      lower: 'shorts',
      color: '#fff',
      wash: 'sand',
      shoes: ['black'],
      extra: 'ignore',
    };
    assert.deepEqual(readLook({ ...look, layers: partial }, actor), {
      ...look,
      layers: { ...DEFAULT_SEPARATES, lower: 'shorts', wash: 'sand' },
    });
    assert.deepEqual(
      readLook({ ...look, collection: 'unknown', layers: custom }, actor),
      look,
    );
    assert.deepEqual(readLook({ ...look, layers: custom }, actor), {
      ...look,
      layers: custom,
    });
  }
});

test('every combination survives the shared look validator', () => {
  for (const actor of ACTOR_IDS) {
    const look = defaultLook(actor);
    for (const { id: upper } of SEPARATE_UPPERS)
      for (const { id: lower } of SEPARATE_LOWERS)
        for (const { id: shoes } of SEPARATE_SHOES)
          for (const { id: color } of TOP_COLORS)
            for (const { id: wash } of SEPARATE_WASHES) {
              const layers = { upper, lower, shoes, color, wash };
              assert.deepEqual(
                readLook({ ...look, layers }, actor).layers,
                layers,
              );
            }
  }
});

test('local and account saves, saved looks and friend visits keep separate clothes', () => {
  for (const actor of ACTOR_IDS) {
    const save = freshLounge(actor);
    const look = {
      ...defaultLook(actor),
      layers: custom,
      clip: true,
      ...(actor === 0 ? { hairstyle: 'buns', hat: 'hachimaki' } : {}),
    };
    save.looks[actor] = look;
    save.saved.push(
      {
        id: 'hoodie',
        actor,
        name: '주말',
        look: { ...look, layers: DEFAULT_SEPARATES },
      },
      {
        id: 'legacy',
        actor,
        name: '약속',
        look: { ...defaultLook(actor), collection: 'smart' },
      },
    );
    const stored = serverAccountSave(save, actor);
    assert.deepEqual(stored, save);
    assert.deepEqual(readLounge(JSON.stringify(stored), actor), save);
    assert.deepEqual(readLoungeStrict(JSON.stringify(stored), actor), save);
    assert.deepEqual(friendVisitView(actor, stored, {}).look, look);
  }
});

test('a full wardrobe and furnished room fit in a profile with only five extra clothing ids per look', () => {
  const save = freshLounge(0);
  const layers = {
    ...custom,
    shoes: 'ivory',
    wash: 'charcoal',
    color: 'lavender',
  };
  save.looks = ACTOR_IDS.map((actor) => ({
    ...defaultLook(actor),
    hairColor: '#ab8871',
    skinColor: '#875844',
    clip: true,
    glasses: 'silver',
    layers,
  }));
  save.saved = Array.from({ length: 28 }, (_, i) => ({
    actor: 0,
    id: String(i).padEnd(80, 'x'),
    name: '옷'.repeat(50),
    look: save.looks[0],
  }));
  save.bedroom.items = Array.from(
    { length: BEDROOM_LIMITS.maxItems },
    (_, i) => ({
      ...DEFAULT_BED,
      ref: i % 2 ? 'desk' : 'chair',
      id: String(i).padEnd(BEDROOM_LIMITS.maxIdLength, 'x'),
    }),
  );
  save.looks[0] = {
    ...save.looks[0],
    layers: { ...layers, rawImage: 'x'.repeat(PROFILE_SAVE_MAX_BYTES) },
  };
  const unlocks = roomUnlocks({ furniture: { desk: 40, chair: 40 } });
  const stored = serverAccountSave(save, 0, undefined, unlocks);
  assert.equal(stored.saved.length, 28);
  assert.equal(stored.bedroom.items.length, BEDROOM_LIMITS.maxItems);
  assert.ok(jsonbTextBytes(stored) < PROFILE_SAVE_MAX_BYTES);
  for (const look of [...stored.looks, ...stored.saved.map((s) => s.look)]) {
    assert.deepEqual(look.layers, layers);
    assert.ok(Buffer.byteLength(JSON.stringify({ layers: look.layers })) < 128);
  }
});

test('eight friends see joined, changed, coalesced and removed clothing across cloud snapshots', async () => {
  const member = (actor) => ({
    actor,
    id: crypto.randomUUID(),
    username: ACCOUNT_IDS[actor],
    connection: crypto.randomUUID(),
    sequence: 0,
  });
  const me = member(7);
  const visitor = member(2);
  let world = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} };
  let code = '';
  let now = 1_800_000_000_000;
  async function send(who, op, fields = {}) {
    const command = {
      op,
      connection: who.connection,
      code,
      ...fields,
      ...(op !== 'read'
        ? { requestId: crypto.randomUUID(), sequence: ++who.sequence }
        : {}),
      ...(op === 'open' || op === 'join' ? { epoch: 0 } : {}),
    };
    const { state, response } = cloudTransition(
      world,
      who,
      command,
      await commandHash(command),
      now,
    );
    assert.equal(response.ok, true, response.error);
    world = JSON.parse(JSON.stringify(state));
    code = response.code ?? code;
    return response.packet;
  }
  const seen = (packet, actor) =>
    packet.players.find((p) => p.actor === actor).look;
  const base = defaultLook(7);
  const outfit = { ...base, layers: DEFAULT_SEPARATES };
  const friendLook = {
    ...defaultLook(2),
    layers: custom,
    hairColor: '#df694a',
  };
  await send(me, 'open', { look: outfit });
  const joined = await send(visitor, 'join', { look: friendLook });
  assert.deepEqual(seen(joined, 7), outfit);
  assert.deepEqual(seen(await send(me, 'read'), 2), friendLook);

  const expected = ACTOR_IDS.map((actor) => ({
    ...defaultLook(actor),
    layers: {
      upper: SEPARATE_UPPERS[actor % 3].id,
      lower: SEPARATE_LOWERS[actor % 3].id,
      shoes: SEPARATE_SHOES[actor % 3].id,
      color: TOP_COLORS[actor].id,
      wash: SEPARATE_WASHES[actor % 4].id,
    },
  }));
  expected[7] = outfit;
  expected[2] = friendLook;
  for (const actor of ACTOR_IDS) {
    if (actor === me.actor || actor === visitor.actor) continue;
    await send(member(actor), 'join', { look: expected[actor] });
  }
  const full = await send(visitor, 'read');
  assert.equal(full.players.length, ACTOR_IDS.length);
  for (const actor of ACTOR_IDS)
    assert.deepEqual(seen(full, actor), expected[actor]);

  const change = (look) =>
    send(me, 'action', { action: { kind: 'look', look } });
  const edited = { ...base, layers: custom };
  await change(edited);
  assert.deepEqual(seen(await send(visitor, 'read'), 7), edited);
  const last = {
    ...base,
    layers: { ...custom, upper: 'tee', wash: 'charcoal' },
  };
  await change(outfit);
  await change(last);
  now += LOOK_THROTTLE_MS + 1;
  assert.deepEqual(seen(await send(visitor, 'read'), 7), last);
  now += LOOK_THROTTLE_MS + 1;
  await change(base);
  const restored = await send(visitor, 'read');
  expected[7] = base;
  for (const actor of ACTOR_IDS)
    assert.deepEqual(seen(restored, actor), expected[actor]);
});
