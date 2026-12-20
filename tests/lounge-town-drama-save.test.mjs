import assert from 'node:assert/strict';
import test from 'node:test';
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { lifeAction, lifeView, packLife, readLife } from '../app/lounge-life.ts';
import { DRAMA_IDS, nextDrama } from '../app/lounge-town-drama.ts';

const now = Date.UTC(2026, 11, 20, 3);
const uid = crypto.randomUUID();
const member = { id: uid, actor: 6 };
const scene = (chapter, choice) => ({ kind: 'townDrama', chapter, choice });
const play = (life, chapter, choice) => lifeAction(life, newLoungeLedger(), member, scene(chapter, choice), now).life;

test('story choices survive a packed save across days without replacing old progress or granting romance points', () => {
  let life = readLife({ ext: { [uid]: { npcRelations: { nasera: { points: 31 } } } } });
  const me = () => lifeView(life, uid, member.actor, now + 86400000).me;
  const original = me().npcRelations;
  assert.deepEqual(me().drama, {});
  const expected = {};
  for (const [i, id] of DRAMA_IDS.entries()) {
    assert.equal(nextDrama(me().drama), id);
    life = play(life, id, i % 2);
    expected[id] = i % 2;
    life = readLife(JSON.parse(JSON.stringify(packLife(life))));
    assert.deepEqual(me().drama, expected);
    life = play(life, id, i % 2);
    assert.throws(() => play(life, id, 1 - i % 2));
    assert.deepEqual(me().drama, expected);
  }
  assert.equal(nextDrama(me().drama), undefined);
  assert.deepEqual(me().npcRelations, original);
  assert.throws(() => play(life, undefined, 1));
});

test('bad choices, skipped chapters, and forged ids are rejected before changing the original state', () => {
  const life = readLife({});
  const before = structuredClone(life);
  for (const [id, pick] of [['bell', '0'], ['bell', false], ['bell', null], ['bell', 2], ['bell', -1], ['orchard', 1], ['__proto__', 0], ['toString', 0], ['unknown', 0]]) {
    assert.throws(() => play(life, id, pick));
  }
  assert.deepEqual(life, before);
});

test('a solo reader can finish on the server and another account sees an independent story', async () => {
  let world = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} };
  const player = (actor) => ({ id: crypto.randomUUID(), actor, username: ACCOUNT_IDS[actor], connection: crypto.randomUUID(), sequence: 0, epoch: 0 });
  const run = async (p, op, action) => {
    const command = {
      op, connection: p.connection, code: 'BEMTADUVLY',
      ...(op !== 'read' ? { requestId: crypto.randomUUID(), sequence: ++p.sequence } : {}),
      ...(op === 'open' ? { epoch: p.epoch } : {}), ...(action ? { action } : {}),
    };
    const r = cloudTransition(world, p, command, await commandHash(command), now);
    world = r.state;
    p.epoch = r.response.epoch;
    return r.response;
  };
  const a = player(7), b = player(2);
  await run(a, 'open');
  for (const id of DRAMA_IDS) {
    const result = await run(a, 'action', scene(id, 0));
    assert.ok(result.ok, result.error);
    assert.equal(result.life.me.drama[id], 0);
  }
  await run(b, 'open');
  assert.deepEqual((await run(b, 'read')).life.me.drama, {});
  assert.deepEqual((await run(b, 'action', scene('bell', 1))).life.me.drama, { bell: 1 });
  assert.equal((await run(a, 'read')).life.me.drama.bell, 0);
});
