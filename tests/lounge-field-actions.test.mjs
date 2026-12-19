import test from 'node:test';
import assert from 'node:assert/strict';
import { FieldActions } from '../app/lounge-field-actions.ts';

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
