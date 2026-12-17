import test from 'node:test';
import assert from 'node:assert/strict';
import { NPC_IDS } from '../app/lounge-npc-data.ts';
import { portraitArt, portraitCrop } from '../app/lounge-expression-marks.ts';
import {
  portraitMotion,
  reactionLabel,
} from '../app/lounge-portrait-motion.ts';
import { reactionFor } from '../app/lounge-reaction.ts';

const reactions = Object.keys(reactionLabel);
const calm = { face: 'calm', gesture: 'still', warmth: 0 };
const pose = (r, t, speaking = true, reduced = false) =>
  portraitMotion('maehwa', r, t, speaking, reduced);

test('every actor in the registry has eyes and a mouth inside both portrait formats', () => {
  for (const npc of NPC_IDS)
    for (const face of reactions) {
      const art = portraitArt(npc, face);
      assert.ok(art?.url, npc + ' ' + face);
      const [lx, ly, rx, ry, ew, eh, mx, my, mw, mh] = art.marks;
      assert.ok(lx < rx && mx > lx && mx < rx && my > Math.max(ly, ry), npc);
      for (const compact of [true, false]) {
        const { x, y, w, h } = portraitCrop(art.marks, compact);
        assert.ok(Math.abs(h / w - (compact ? 1 : 1.5)) < 1e-6);
        for (const [fx, fy, fw, fh] of [
          [lx, ly, ew, eh],
          [rx, ry, ew, eh],
          [mx, my, mw, mh],
        ]) {
          assert.ok(
            fx - fw / 2 >= Math.max(0, x) &&
              fx + fw / 2 < Math.min(x + w, art.w),
            npc,
          );
          assert.ok(
            fy - fh / 2 >= Math.max(0, y) &&
              fy + fh / 2 < Math.min(y + h, art.h),
            npc,
          );
        }
      }
    }
});

test('reduced motion preserves expression while stopping breathing, blinking, speech and gesture', () => {
  for (const face of reactions) {
    const r = { face, gesture: 'shy', warmth: 3 };
    assert.deepEqual(pose(r, 0, false, true), pose(r, 3.1, true, true));
    assert.equal(pose(r, 0.07, true, true).jaw, 0);
  }
  assert.ok(pose({ ...calm, face: 'shy' }, 1, true, true).cheek > 0);
});

test('the speakers blink independently and stop articulating immediately on skip', () => {
  const speech = pose(calm, 0.06);
  assert.ok(speech.jaw > 0);
  assert.deepEqual({ ...speech, jaw: 0 }, pose(calm, 0.06, false));
  const blinks = NPC_IDS.map((npc) => {
    for (let i = 0; i < 520; i++) {
      if (portraitMotion(npc, calm, i / 100, false, false).eye < 0.1) return i;
    }
    assert.fail(npc + ' did not blink');
  });
  assert.ok(new Set(blinks).size > 5);
});

test('a shy glance returns, a surprise subsides and a negative answer never gains a romantic blush', () => {
  const shy = reactionFor({ text: '', event: 'ask' });
  assert.ok(
    Math.abs(pose(shy, 0.25).glance) > Math.abs(pose(shy, 1.25).glance),
  );
  assert.ok(pose(shy, 0.35).eye < 0.1);
  const wow = reactionFor({ text: '', face: 'wow' });
  assert.ok(pose(wow, 0.18).scale < pose(wow, 0.5).scale);
  const smile = { ...calm, face: 'smile' };
  assert.ok(pose({ ...smile, warmth: 3 }, 1).cheek > pose(smile, 1).cheek);
  for (const event of ['refusal', 'breakup']) {
    const reaction = reactionFor({ event, love: 'married', text: '고마워.' });
    assert.equal(pose(reaction, 1).cheek, 0);
    assert.ok(pose(reaction, 1).curve < 0);
  }
});
