import test from 'node:test';
import assert from 'node:assert/strict';
import { NPC_IDS, VISIBLE_NPC_IDS } from '../app/lounge-npc-data.ts';
import { gameClockText, gameDay, gameTimeOnDay, GAME_MINUTE_MS } from '../app/lounge-calendar.ts';
import { ROUTINES } from '../app/lounge-npc-routines.ts';
import { npcDaybook } from '../app/lounge-npc-daybook.ts';
import { NPC_PLACES, npcSpot, npcTimeline, dayKind, setNpcWorld } from '../app/lounge-npc-schedule.ts';
import { residentFrames, newBehaviorMemory } from '../app/lounge-npc-behavior.ts';
import { npcSocialNow, npcSocialScene } from '../app/lounge-npc-social.ts';
import { npcTalkStatus } from '../app/lounge-npc-speech.ts';

const open = { hill: true, ranch: true, foothill: true };
const today = (h, m = 0, d = 20700) => gameTimeOnDay(d, h, m);

test('two personal tasks per resident are reachable, unique, and confined to real stops', () => {
  const seen = new Set();
  assert.deepEqual(Object.keys(ROUTINES).sort(), [...NPC_IDS].sort());
  for (const id of NPC_IDS) {
    assert.equal(ROUTINES[id].length, 2);
    for (const routine of ROUTINES[id]) {
      assert.ok(routine.places.every((p) => NPC_PLACES[p]), id);
      assert.ok(!/\p{Extended_Pictographic}|[A-Za-z]/u.test(routine.line), routine.line);
    }
    for (let d = 0; d < 14; d++) {
      const events = npcTimeline(id, gameDay(today(0, 0, 20700 + d)), open);
      for (const [i, e] of events.entries()) {
        if (i) assert.equal(e.t0, events[i - 1].t1);
        if (!e.routine) continue;
        assert.ok(e.k === 'stay' && e.routine.places.includes(e.place), id);
        const spot = npcSpot(id, e.t0, open);
        assert.equal(spot.routine, e.routine);
        assert.ok(npcTalkStatus(id, spot).length <= 40, spot.label);
        assert.ok(e.t1 - e.t0 >= 5 * GAME_MINUTE_MS);
        seen.add(e.routine.line);
      }
    }
  }
  assert.equal(seen.size, NPC_IDS.length * 2);
});

test('daily errands use the weather, leave time to meet, and do not open a locked district', () => {
  const sun = today(7, 50), rain = today(7, 50, 20704);
  assert.ok(!dayKind(gameDay(sun)).rain && dayKind(gameDay(rain)).rain);
  assert.equal(npcSpot('nilah', sun, open).place, 'rc.stream-w');
  assert.equal(npcSpot('nilah', rain, open).place, 'rc.coop');
  assert.equal(npcSpot('nilah', sun, open).routine, npcSpot('nilah', rain, open).routine);
  for (const id of ['nilah', 'haku', 'ornn', 'mercy', 'shinichi']) {
    const book = npcDaybook(id, sun, {});
    assert.equal(book.current.routine, undefined);
    assert.deepEqual(book.next, []);
  }
  for (const day of [20700, 20704]) {
    const tea = npcSpot('beatrice', today(13, 25, day), open);
    assert.equal(tea.routine, ROUTINES.beatrice[0]);
    assert.equal(tea.activity, 'eat');
  }
});

test('notebook lists public arrivals not exits, skips missed tasks, and rolls over on the game clock', () => {
  const atNight = npcDaybook('nyamo', today(23, 59), open);
  assert.equal(atNight.next[0].clock, '오전 7:30');
  assert.equal(atNight.next[0].tomorrow, true);
  for (const id of NPC_IDS) for (const now of [today(1), today(12, 12), today(23, 59)]) {
    const list = npcDaybook(id, now, open).next;
    assert.ok(list.length <= 3);
    for (const [i, stop] of list.entries()) {
      assert.ok(stop.start > (list[i - 1]?.start ?? now));
      assert.equal(stop.clock, gameClockText(stop.start));
      const s = npcSpot(id, stop.start, open);
      assert.equal(stop.place, s.place);
      assert.ok(!s.walking && !NPC_PLACES[s.place].hidden);
      assert.ok(!['sleep', 'transit'].includes(s.activity));
      assert.equal(stop.tomorrow, gameDay(stop.start) !== gameDay(now));
    }
  }
});

test('visitors hear the routine after their greeting, not while walking or from an unnamed remote player', () => {
  const now = today(7, 50);
  const s = npcSpot('nilah', now, open);
  const ctx = { memory: newBehaviorMemory(), rain: false, night: false };
  const visitor = { id: '1', x: s.x + 1, z: s.z, name: '유찬' };
  const frame = (t) => residentFrames([s], [visitor], now + t, ctx)[0];
  assert.notEqual(frame(0).bubble, s.routine.line);
  assert.equal(frame(4600).bubble, s.routine.line);
  assert.equal(frame(4600).gesture, s.routine.gesture);
  assert.equal(frame(8000).bubble, null);
  visitor.name = '';
  assert.equal(frame(4600).bubble, null);
  const walk = npcTimeline(s.id, gameDay(now), open).find((e) => e.k === 'walk');
  assert.equal(npcSpot(s.id, walk.t0, open).routine, undefined);
});

test('indoor counters keep their scene coordinates but speak about their real current task', () => {
  const now = today(9, 40);
  const desk = { ...npcSpot('gwen', now, open), x: 2, z: 3, place: '', routine: undefined };
  const people = [{ id: '1', x: 3, z: 3, name: '유찬' }];
  const ctx = { social: false, memory: newBehaviorMemory(), rain: false, night: false };
  residentFrames([desk], people, now, ctx);
  const [frame] = residentFrames([desk], people, now + 5000, ctx);
  assert.deepEqual([frame.x, frame.z], [2, 3]);
  assert.equal(frame.bubble, ROUTINES.gwen[0].line);
});

test('a meeting updates immediately at a schedule boundary within one real minute and respects clock rewind', () => {
  const arrival = today(21, 30);
  assert.equal(Math.floor((arrival - 1) / 60000), Math.floor(arrival / 60000));
  const fresh = (t, w) => npcSocialScene(VISIBLE_NPC_IDS.map((id) => npcSpot(id, t, w)), t);
  const before = fresh(arrival - 1, open);
  const after = fresh(arrival, open);
  assert.notDeepEqual(before, after);
  assert.deepEqual(npcSocialNow(arrival - 1, open), before);
  assert.deepEqual(npcSocialNow(arrival, open), after);
  assert.deepEqual(npcSocialNow(arrival - 1, open), before);
  try {
    for (const w of [open, {}]) {
      setNpcWorld(w);
      assert.deepEqual(npcSocialNow(arrival), fresh(arrival, w));
    }
  } finally { setNpcWorld({}); }
});
