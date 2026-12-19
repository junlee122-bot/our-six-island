// Check the actual read protocol, including the client's previous lifeHash.
import test from 'node:test';
import assert from 'node:assert/strict';
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { newLoungeLedger } from '../app/lounge-economy.ts';
import { ACCOUNT_IDS } from '../app/lounge-accounts.ts';
import { touchGrowth } from '../app/lounge-growth.ts';
import { ensureLifeMember, readLife, packLife } from '../app/lounge-life.ts';

test('rain, sprinkler and retaining soil do not resend a whole life view on idle reads', async () => {
  // 19:00 KST on a fixed rainy day. Water-source precedence lets us
  // exercise a sprinkler and retaining soil next to the rain-fed carrot.
  const t = Date.UTC(2026, 7, 25, 10);
  const id = crypto.randomUUID(), connection = crypto.randomUUID();
  const member = { id, actor: 0, username: ACCOUNT_IDS[0] };
  const life = ensureLifeMember(readLife({}), id, 0);
  touchGrowth(life, id, t - 1000);
  const plantedAt = t - 1000;
  const plot = { crop: 'carrot', t: 1, plantedAt };
  life.farms[id][0] = plot;
  life.farms[id][1] = { ...plot, sp: plantedAt };
  life.farms[id][2] = { ...plot, rs: 1 };
  life.farmx = { [id]: { fx: { 11: { k: 'sprinkler', at: plantedAt } } } };
  let state = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {}, life: packLife(life) };
  async function call(command, now) {
    const c = { connection, ...command };
    const result = cloudTransition(state, member, c, await commandHash(c), now);
    state = result.state;
    assert.ok(result.response.ok, result.response.error);
    return result.response;
  }
  const first = await call({ op: 'open', code: '', epoch: 0, sequence: 1, requestId: crypto.randomUUID() }, t);
  const tiles = first.life.me.farm;
  assert.ok(tiles[0].rained && !tiles[1].rained && !tiles[2].rained);
  assert.ok(tiles.slice(0, 3).every((p) => p.wateredAt !== null));
  const read = { op: 'read', code: first.code, lifeHash: first.lifeHash };
  for (const elapsed of [500, 1000, 1500, 2000, 2500]) {
    const next = await call(read, t + elapsed);
    assert.equal(next.lifeHash, first.lifeHash);
    assert.equal(next.life, undefined);
  }
  // A real change must still be sent to the same client.
  const changed = readLife(state.life);
  changed.farms[id][0] = { crop: null, t: 1 };
  state = { ...state, life: packLife(changed) };
  assert.equal((await call(read, t + 3000)).life.me.farm[0].crop, null);
});
