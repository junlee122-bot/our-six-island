import test from 'node:test';
import assert from 'node:assert/strict';
import { FieldActions, fieldActionsFor } from '../app/lounge-field-actions.ts';

function fixture() {
  const sends = [];
  const actions = new FieldActions((action) =>
    new Promise((resolve, reject) => sends.push({ action, resolve, reject })),
  );
  const events = [];
  const stop = actions.subscribe(() => events.push(actions.latest()?.kind));
  return { actions, sends, events, stop };
}

test('show the pending tool immediately and suppress duplicate presses until rejection or acknowledgement', async () => {
  const { actions, sends, events, stop } = fixture();
  const forage = { kind: 'forage', spot: 'woods' };
  const first = actions.run(forage);
  assert.deepEqual(events, ['forage']);
  assert.equal(actions.latest().glyph, 'leaf');
  assert.equal(await actions.run({ ...forage }), false);
  assert.equal(sends.length, 1);
  sends[0].resolve(false);
  assert.equal(await first, false);
  assert.equal(actions.latest(), undefined);
  const second = actions.run(forage);
  sends[1].resolve(true);
  assert.equal(await second, true);
  assert.deepEqual(events, ['forage', undefined, 'forage', undefined]);
  stop();
  const third = actions.run(forage);
  sends[2].reject(new Error('offline'));
  await assert.rejects(third, /offline/);
  assert.equal(actions.latest(), undefined);
  assert.equal(events.length, 4);
});

test('walking over new plots with E held stays responsive and an older response cannot clear the new icon', async () => {
  const { actions, sends } = fixture();
  const first = actions.run({ kind: 'harvest', plot: 6 });
  const second = actions.run({ kind: 'harvest', plot: 7 });
  assert.equal(sends.length, 2);
  assert.equal(await actions.run({ kind: 'harvest', plot: 7 }), false);
  const latest = actions.latest();
  assert.equal(latest.glyph, 'basket');
  sends[0].resolve(true);
  await first;
  assert.equal(actions.latest(), latest);
  sends[1].resolve(true);
  await second;
  assert.equal(actions.latest(), undefined);
});

test('finishing a newer action restores the previous indicator, unrelated travel is passed through', async () => {
  const { actions, sends } = fixture();
  const tree = actions.run({ kind: 'chop', node: 'wood-2' });
  const rock = actions.run({ kind: 'mineRock', floor: 1, rock: 4 });
  const travel = actions.run({ kind: 'mineGo', floor: 1 });
  assert.equal(actions.latest().glyph, 'pickaxe');
  sends[1].resolve(false);
  await rock;
  assert.equal(actions.latest().glyph, 'axe');
  sends[0].resolve(true);
  await tree;
  assert.equal(actions.latest(), undefined);
  sends[2].resolve(true);
  assert.equal(await travel, true);
});

test('a purchase starts immediately, shows a check only on success, and expires independently of input', async (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const { actions, sends, stop } = fixture();
  const order = { kind: 'buy', at: 'general', item: 'seed-carrot', n: 2 };
  const first = actions.panel(order);
  const cue = actions.cue();
  assert.equal(cue.phase, 'pending');
  assert.equal(cue.glyph, 'coin');
  assert.equal(cue.panel, true);
  assert.equal(cue.action.n, 2);
  assert.equal(await actions.panel({ ...order, n: 1 }), false);
  assert.equal(sends.length, 1);
  t.mock.timers.tick(2000);
  assert.equal(actions.cue(), cue);
  sends[0].resolve(true);
  assert.ok(await first);
  assert.equal(actions.cue().phase, 'confirmed');
  assert.equal(actions.latest(), undefined);
  const second = actions.panel(order);
  t.mock.timers.tick(1000);
  assert.equal(actions.cue().phase, 'pending', 'old stamp must not clear the next purchase');
  sends[1].resolve(false);
  assert.equal(await second, false);
  assert.equal(actions.cue().phase, 'failed');
  t.mock.timers.tick(1000);
  assert.equal(actions.cue(), undefined);
  stop();
});

test('field and ledger share the same harvest guard, including collect-all and a reopened panel', async () => {
  const pending = [];
  const room = { life: () => new Promise(resolve => pending.push(resolve)) };
  const actions = fieldActionsFor(room);
  const stop = actions.subscribe(() => {});
  const harvest = plot => ({ kind: 'harvest', plot });
  const first = actions.run(harvest(5));
  assert.equal(actions.cue().panel, false);
  assert.equal(await fieldActionsFor(room).panel(harvest(5)), false);
  assert.equal(await fieldActionsFor(room).panel(harvest(-1)), false);
  assert.equal(pending.length, 1);
  pending[0](true);
  assert.ok(await first);
  assert.equal(actions.cue().phase, 'confirmed');
  const bulk = actions.panel(harvest(-1));
  assert.equal(await actions.run(harvest(3)), false);
  assert.equal(actions.cue().panel, true);
  stop();
  pending[1](true);
  assert.ok(await bulk);
  assert.equal(actions.cue(), undefined, 'no old reward appears when reopening the dialog');
  assert.notEqual(fieldActionsFor({ ...room }), actions);
});

test('a late harvest cannot replace a newer result, and a rejected order never claims the purchase', async () => {
  const { actions, sends, stop } = fixture();
  const first = actions.run({ kind: 'harvest', plot: 4 });
  const newer = actions.run({ kind: 'harvest', plot: 5 });
  sends[0].resolve(true);
  await first;
  assert.equal(actions.cue().phase, 'pending');
  assert.equal(actions.cue().action.plot, 5);
  sends[1].resolve(false);
  await newer;
  assert.equal(actions.cue().phase, 'failed');
  const order = actions.panel({ kind: 'buyFurniture', ref: 'chair', n: 1 });
  sends[2].reject(new Error('offline'));
  await assert.rejects(order, /offline/);
  assert.equal(actions.cue().phase, 'failed');
  stop();
  assert.equal(actions.cue(), undefined);
});

test('an out-of-order result restores the still-pending target without replaying an old check', async () => {
  const { actions, sends, stop } = fixture();
  const older = actions.run({ kind: 'harvest', plot: 10 });
  const newer = actions.run({ kind: 'harvest', plot: 11 });
  sends[1].resolve(true);
  assert.ok(await newer);
  assert.equal(actions.cue().phase, 'pending');
  assert.equal(actions.cue().action.plot, 10);
  sends[0].resolve(true);
  assert.ok(await older);
  assert.equal(actions.cue(), undefined);
  stop();
});
