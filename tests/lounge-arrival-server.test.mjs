import test from 'node:test';
import assert from 'node:assert/strict';
import { cloudTransition, commandHash, CloudError } from '../app/lounge-cloud-engine.ts';
import { kstDay, newLoungeLedger, validateLedger } from '../app/lounge-economy.ts';
import { gameTimeOnDay } from '../app/lounge-calendar.ts';
import { portalNetwork } from '../app/lounge-portals.ts';
import { ACCOUNT_IDS } from '../app/lounge-roster.ts';
import { villageToNetwork } from '../app/lounge-village-layout.ts';
import { npcMeetAt } from '../app/lounge-romance.ts';
import { VillageCore } from '../server/src/core.ts';

const code = 'BEMTADUVLY';
// Friday at 14:00 game time. The realtor is at the hub counter.
const now = gameTimeOnDay(kstDay(Date.UTC(2026, 9, 2, 3)), 14);
const atPad = { area: 'village', ...portalNetwork('village') };
const portal = { kind: 'portal', to: 'farm' };
const pos = ({ area, x, y }) => ({ area, x, y });
const makeMember = (actor) => ({ id: crypto.randomUUID(), actor, username: ACCOUNT_IDS[actor] });

async function fixture() {
  const me = makeMember(0), connection = crypto.randomUUID();
  let state = { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {} };
  let sequence = 0;
  const action = (action, arrival) => ({ op: 'action', code, connection, requestId: crypto.randomUUID(), sequence: ++sequence, action, arrival });
  const send = async (command, member = me) => {
    const result = cloudTransition(state, member, structuredClone(command), await commandHash(command), now);
    validateLedger(result.state.ledger);
    state = result.state;
    return result.response;
  };
  const open = await send({ op: 'open', code, epoch: 0, requestId: crypto.randomUUID(), connection, sequence: ++sequence });
  assert.ok(open.ok && open.arrivalV1);
  const result = await send(action({ kind: 'area', area: 'village', x: 20, y: 20 }));
  assert.equal(result.ok, true);
  const self = () => state.rooms[code].snapshot.players.find(p => p.id === me.id);
  return { me, connection, get state() { return state; }, self, send, action };
}

test('one arrival and portal use one receipt, the destination stays server chosen, and retry is idempotent', async () => {
  const h = await fixture();
  const command = h.action({ ...portal, x: 1, y: 1 }, atPad);
  const before = h.state.receipts[h.me.id].length;
  const result = await h.send(command);
  assert.equal(result.ok, true, result.error);
  assert.deepEqual(pos(h.self()), { area: 'farm', ...portalNetwork('farm') });
  assert.ok((await h.send(command)).ok);
  assert.equal(h.state.receipts[h.me.id].length, before + 1);
  assert.equal(h.state.rooms[code].leases[h.me.id].sequence, command.sequence);
  await assert.rejects(h.send({ ...command, arrival: { ...atPad, x: 31 } }), CloudError);
});

test('a final step can reach a resident, with distance and rewards still decided on the server', async () => {
  const h = await fixture(), action = { kind: 'npcSocial', op: 'talk', npc: 'realtor' };
  const meet = npcMeetAt(action.npc, now);
  assert.equal(meet.area, 'village');
  const far = await h.send(h.action(action, { area: 'village', x: 2, y: 2 }));
  assert.equal(far.ok, false);
  assert.match(far.error, /가까이/);
  const here = { area: meet.area, ...villageToNetwork(meet.point) };
  const command = h.action(action, here);
  const ok = await h.send(command);
  assert.equal(ok.ok, true, ok.error);
  assert.deepEqual(pos(h.self()), here);
  const points = () => h.state.life.ext[h.me.id].npcRelations.realtor.points;
  const got = points();
  assert.ok(got > 0);
  await h.send(h.action({ kind: 'move', x: 25, y: 30 }));
  assert.equal((await h.send(command)).ok, true);
  assert.equal(points(), got);
  assert.equal(h.self().x, 25, 'a late retry never rewinds a newer walk');
});

test('a refused action preserves the final legal step in the packet and the world, including bounds', async () => {
  const h = await fixture();
  const bad = h.action({ kind: 'portal', to: 'mine' }, atPad);
  const failure = await h.send(bad);
  assert.equal(failure.ok, false);
  assert.deepEqual(pos(h.self()), atPad);
  assert.deepEqual(pos(failure.packet.players[0]), atPad);
  const miss = await h.send(h.action(portal, { area: 'village', x: -15, y: 924 }));
  assert.equal(miss.ok, false);
  assert.deepEqual(pos(h.self()), { area: 'village', x: 0, y: 100 });
  assert.equal((await h.send(bad)).ok, false);
  assert.equal(h.self().x, 0);
});

test('invalid final steps, other areas, unsupported commands and obsolete sessions never reposition the caller', async () => {
  const h = await fixture(), start = pos(h.self());
  for (const a of [null, [], {}, { ...atPad, x: '51' }, { ...atPad, y: NaN }, { ...atPad, x: Infinity },
    { ...atPad, area: 'farm' }, { ...atPad, home: 0 }, { x: 21, y: 44 }]) {
    const result = await h.send(h.action(portal, a));
    assert.equal(result.ok, false);
    assert.deepEqual(pos(h.self()), start);
  }
  assert.equal((await h.send(h.action({ kind: 'daily' }, atPad))).ok, false);
  assert.equal((await h.send({ ...h.action(portal, atPad), connection: crypto.randomUUID() })).ok, false);
  assert.equal((await h.send({ ...h.action(portal, atPad), sequence: 1 })).ok, false);
  assert.equal((await h.send({ ...h.action({ kind: 'rerollShop' }, atPad), code: '' })).ok, false);
  assert.deepEqual(pos(h.self()), start);
});

test('home owner and fishing locks apply before a bundled walk', async () => {
  const h = await fixture();
  const action = { kind: 'npcSocial', op: 'invite', npc: 'realtor' };
  assert.ok((await h.send(h.action({ kind: 'area', area: 'home', home: 0 }))).ok);
  const start = pos(h.self());
  const here = { area: 'home', x: 21, y: 53 };
  const wrong = await h.send(h.action(action, { ...here, home: 2 }));
  assert.equal(wrong.ok, false);
  assert.deepEqual(pos(h.self()), start);
  await h.send(h.action(action, here));
  assert.deepEqual(pos(h.self()), here);
  const life = h.state.life;
  life.ext ??= {};
  const ext = (life.ext[h.me.id] ??= {});
  ext.pending = { token: 'test', spot: 'river', castAt: now - 2000, biteAt: now + 1000, windowMs: 500, expiresAt: now + 1500, fish: 'carp', cm: 10 };
  const fishing = await h.send(h.action(action, { ...here, y: 62 }));
  assert.match(fishing.error, /낚시/);
  assert.deepEqual(pos(h.self()), here);
});

test('a legacy client still sends a move and a separate portal command', async () => {
  const h = await fixture();
  assert.equal((await h.send(h.action(portal))).ok, false);
  assert.ok((await h.send(h.action({ kind: 'move', x: atPad.x, y: atPad.y }))).ok);
  assert.ok((await h.send(h.action(portal))).ok);
});

test('Worker peers see the final step even when an invalid portal destination leaves only a volatile position', async t => {
  const h = await fixture(), friend = makeMember(1);
  const connection = crypto.randomUUID();
  const join = await h.send({ op: 'join', code, connection, epoch: 0, sequence: 1, requestId: crypto.randomUUID() }, friend);
  assert.ok(join.ok);
  const move = await h.send({ op: 'action', code, connection, sequence: 2, requestId: crypto.randomUUID(), action: { kind: 'area', area: 'village' } }, friend);
  assert.ok(move.ok);
  const inbox = [];
  let commits = 0;
  const core = new VillageCore({
    now: () => now,
    rpc: async name => {
      if (name === 'hh_world_commit') return 1 + ++commits;
      assert.equal(name, 'hh_world_read');
      return { revision: 1, state: h.state };
    },
    broadcast: async () => {},
    peers: () => [{ key: 'friend', code, uid: friend.id, send: message => inbox.push(message) }],
    setTimer: () => null,
    log: () => {},
  });
  t.mock.method(core, 'member', async () => ({ ...h.me, user_id: h.me.id, save: null }));
  const command = h.action({ ...portal, to: 'mine' }, atPad);
  const result = await core.handle({ op: 'world', command }, null, undefined, 'self');
  assert.equal(result.status, 200);
  assert.equal(result.data.ok, false);
  assert.ok(result.data.arrivalV1);
  assert.equal(commits, 1, 'only the initial revision bump on Worker cold start');
  assert.equal(inbox.length, 1);
  assert.equal(inbox[0].t, 'pos');
  assert.deepEqual(pos(inbox[0]), atPad);
});
