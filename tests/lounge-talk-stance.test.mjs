import test from 'node:test';
import assert from 'node:assert/strict';
import {
  applyTalkPose,
  facePartner,
  poseStandingNpc,
  showTalkStance,
  talkPose,
  talkStance,
} from '../app/lounge-talk-stance.ts';

const reaction = { face: 'fond', gesture: 'lean', warmth: 3 };

test('the current line owns the stance, including friend zero and overlapping unmounts', () => {
  assert.equal(talkStance(), undefined);
  const closePrevious = showTalkStance({ npc: 'lumi' }, reaction, 3);
  const closeNext = showTalkStance({ friend: 0 }, reaction, 10);
  closePrevious();
  assert.deepEqual(talkStance(), { friend: 0, reaction, started: 10 });
  closeNext();
  assert.equal(talkStance(), undefined);
});

test('conversation turns the rendered figure without touching its last movement or another player', () => {
  const normal = Object.freeze({
    phase: 1.9,
    mode: 'run',
    direction: 'side',
    facing: 1,
    speed: 2,
  });
  const me = { x: 2, z: 5 };
  const left = facePartner(normal, me, { x: 1, z: 5 }, reaction);
  assert.deepEqual(left, { ...normal, facing: -1, reaction });
  assert.equal(facePartner(normal, me, { x: 3, z: 5 }).facing, 1);
  assert.equal(facePartner(normal, me, { x: 2, z: 4 }).direction, 'back');
  assert.equal(facePartner(normal, me, { x: 2, z: 6 }).direction, 'front');
  assert.equal(facePartner(normal, me, { x: 2.001, z: 5 }).direction, 'side');
  assert.equal(facePartner(normal, me), normal);
  assert.equal(normal.facing, 1);
  assert.equal(normal.reaction, undefined);
});

test('each gesture plays once, stays small, mirrors the listener and respects reduced motion', () => {
  for (const gesture of [
    'nod',
    'tilt',
    'laugh',
    'recoil',
    'shy',
    'lean',
    'bow',
  ]) {
    const cue = {
      npc: 'lumi',
      started: 100,
      reaction: { ...reaction, gesture },
    };
    assert.equal(talkPose(cue, 99, -1, false), undefined);
    assert.equal(talkPose(cue, 350, -1, true), undefined);
    assert.equal(talkPose(cue, 1100, -1, false), undefined);
    const left = talkPose(cue, 350, -1, false);
    const right = talkPose(cue, 350, 1, false);
    assert.equal(left.tilt, -right.tilt);
    assert.notEqual(left.tilt, 0);
    for (let t = 100; t < 1100; t += 10) {
      const pose = talkPose(cue, t, 1, false);
      if (!pose) break;
      assert.ok(Math.abs(pose.tilt) < 0.08);
      assert.ok(Math.abs(1 - pose.height) < 0.07);
    }
  }
  const cue = { npc: 'lumi', started: 0, reaction };
  const warmer = talkPose(cue, 485, -1, false);
  assert.ok(
    warmer.tilt >
      talkPose({ ...cue, reaction: { ...reaction, warmth: 1 } }, 485, -1, false)
        .tilt,
  );
  assert.equal(
    talkPose(
      { ...cue, reaction: { ...reaction, gesture: 'still' } },
      350,
      -1,
      false,
    ),
    undefined,
  );
});

test('only the addressed standing resident turns, then clears mid-gesture and stops dirtying frames', () => {
  const mesh = {
    position: { x: 2 },
    rotation: { y: 0.3, z: 0 },
    scale: { x: 1, y: 1 },
  };
  const close = showTalkStance({ npc: 'lumi' }, reaction, 0);
  assert.equal(poseStandingNpc(mesh, 'maehwa', 1, 400, false), false);
  assert.equal(poseStandingNpc(mesh, 'lumi', 1, 400, false), true);
  assert.equal(mesh.scale.x, -1);
  assert.ok(mesh.rotation.z > 0);
  assert.ok(mesh.scale.y < 1);
  close();
  assert.equal(poseStandingNpc(mesh, 'lumi', 1, 410, false), true);
  assert.equal(mesh.scale.x, 1);
  assert.equal(mesh.rotation.z, 0);
  assert.equal(mesh.rotation.y, 0.3);
  assert.equal(mesh.scale.y, 1);
  assert.equal(poseStandingNpc(mesh, 'lumi', 1, 420, false), false);
  assert.equal(applyTalkPose(mesh, undefined, 1.005), true);
  assert.equal(mesh.scale.y, 1.005);
});
