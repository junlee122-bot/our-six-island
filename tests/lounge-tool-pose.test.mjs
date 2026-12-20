import assert from 'node:assert/strict';
import test from 'node:test';
import { FieldActions } from '../app/lounge-field-actions.ts';
import { ToolActions, toolPose } from '../app/lounge-tool-pose.ts';
import { ToolLayer } from '../app/lounge-tool-layer.ts';

test('only the matching tool is raised and mushroom logs are still picked by hand', () => {
  const actions = new ToolActions();
  for (const [kind, tool] of Object.entries({
    till: 'hoe', water: 'can', waterFriend: 'can', chop: 'axe', clearGate: 'axe', smash: 'pickaxe', mineRock: 'pickaxe',
  })) {
    actions.begin({ kind }, 0);
    assert.equal(actions.current.tool, tool);
    assert.equal(toolPose(actions.current, 0).phase, 'lift');
  }
  const before = actions.current;
  assert.equal(actions.begin({ kind: 'chop', node: 'wm1' }, 0), undefined);
  assert.equal(actions.begin({ kind: 'harvest', plot: 1 }, 0), undefined);
  assert.equal(actions.current, before);
});

test('a pour needs a reply and a minimum wind-up, then runs once and settles', () => {
  for (const reply of [1, 860]) {
    const actions = new ToolActions();
    const finish = actions.begin({ kind: 'water', plot: 3 }, 0);
    const sample = (t) => toolPose(actions.current, t);
    assert.equal(sample(20).phase, 'lift');
    if (reply > 125) assert.equal(sample(reply - 1).phase, 'ready');
    finish(true, reply);
    const at = Math.max(125, reply);
    assert.equal(sample(at + 50).phase, 'strike');
    assert.equal(sample(at + 50).pour, 0);
    assert.equal(sample(at + 155).phase, 'pour');
    assert.ok(sample(at + 155).pour > 0);
    assert.equal(sample(at + 340).phase, 'recover');
    assert.equal(sample(at + 480), null);
  }
});

test('rejects retract without impact, missing replies time out, and stale replies do not replay', () => {
  const actions = new ToolActions();
  const first = actions.begin({ kind: 'till', plot: 1 }, 0);
  const second = actions.begin({ kind: 'water', plot: 2 }, 50);
  first(true, 180);
  assert.equal(toolPose(actions.current, 350).phase, 'ready');
  second(false, 360);
  assert.equal(toolPose(actions.current, 380).phase, 'cancel');
  assert.equal(toolPose(actions.current, 380).pour, 0);
  assert.equal(toolPose(actions.current, 500), null);
  const late = actions.begin({ kind: 'chop' }, 0);
  assert.equal(toolPose(actions.current, 5001), null);
  late(true, 7000);
  assert.equal(toolPose(actions.current, 7110), null);
});

test('reduced motion and changing scenes retire existing swings without allocating a texture or replaying them', () => {
  const actions = new ToolActions();
  const host = { dataset: {} };
  const view = { direction: 'side', facing: -1 };
  const here = new ToolLayer(host, actions);
  const finish = actions.begin({ kind: 'water', plot: 1 }, 0);
  const next = new ToolLayer(host, actions);
  assert.equal(here.update(50, null, null, null, view, true), false);
  finish(true, 60);
  for (const scene of [here, next]) {
    assert.equal(scene.update(230, null, null, null, view, false), false);
    scene.dispose();
    assert.deepEqual(host.dataset, {});
  }
});

test('the arm keeps its segment lengths and tool heads fit inside the padded plane', () => {
  for (const kind of ['smash', 'chop', 'till', 'water']) {
    const actions = new ToolActions();
    actions.begin({ kind }, 0)(true, 160);
    for (const [side, back] of [[false, false], [true, false], [false, true]]) {
      for (let t = 0; t < 620; t += 4) {
        const p = toolPose(actions.current, t, side, back);
        if (!p) break;
        assert.ok(Math.abs(Math.hypot(p.shoulderX - p.elbowX, p.shoulderY - p.elbowY) - 34) < 1e-6);
        assert.ok(Math.abs(Math.hypot(p.handX - p.elbowX, p.handY - p.elbowY) - 39) < 1e-6);
        const x = p.handX + 106 * Math.cos(p.angle);
        const y = p.handY + 106 * Math.sin(p.angle);
        assert.ok(x < 218 && y > 18 && y < 344, kind + ' at ' + t);
      }
    }
  }
});

test('using the same tile twice creates one pose and one request, even on network failure', async () => {
  let reject, calls = 0;
  const fields = new FieldActions(() => new Promise((_, fail) => { calls++; reject = fail; }));
  const command = { kind: 'mineRock', floor: 2, rock: 3 };
  const first = fields.run(command);
  const pose = fields.tools.current;
  assert.equal(await fields.run(command), false);
  assert.equal(calls, 1);
  assert.equal(fields.tools.current, pose);
  reject(new Error('offline'));
  await assert.rejects(first, /offline/);
  assert.equal(pose.result.accepted, false);
});
