import assert from 'node:assert/strict';
import test from 'node:test';
import { NPC_IDS, NPCS } from '../app/lounge-npc-data.ts';
import { npcChibi } from '../app/lounge-npc-chibi.ts';
import { DRAMA_IDS, DRAMA_INDEX, dramaMemory, nextDrama, readDrama } from '../app/lounge-town-drama.ts';
import { dramaScript } from '../app/lounge-town-drama-script.ts';

test('the festival has two playable endings per chapter and every resident has a speaking role', () => {
  const speakers = new Set();
  for (const id of DRAMA_IDS) {
    const chapter = DRAMA_INDEX[id];
    const { opening, conflict, routes, prompt } = dramaScript(id, {});
    assert.ok(opening.length >= 5 && conflict.length >= 5 && prompt.length);
    assert.equal(routes.length, 2);
    assert.notEqual(routes[0].choice, routes[1].choice);
    assert.notEqual(routes[0].ending, routes[1].ending);
    assert.notEqual(chapter.memory[0], chapter.memory[1]);
    for (const { lines } of routes) {
      assert.ok(lines.length >= 5);
      const cast = new Set();
      for (const [npc, text] of [...opening, ...conflict, ...lines]) {
        assert.ok(text.trim().length > 0 && text.length <= 80, text);
        if (npc === null) continue;
        assert.ok(NPCS[npc] && npcChibi(npc)?.asset && chapter.cast.includes(npc), id + ' ' + npc);
        speakers.add(npc);
        cast.add(npc);
      }
      assert.deepEqual(cast, new Set(chapter.cast));
    }
  }
  assert.deepEqual(speakers, new Set(NPC_IDS));
});

test('the next opening remembers the previous route, and all 32 histories give distinct finale openings', () => {
  for (let i = 1; i < DRAMA_IDS.length; i++) {
    const id = DRAMA_IDS[i];
    const previous = DRAMA_IDS[i - 1];
    assert.notDeepEqual(dramaScript(id, { [previous]: 0 }).opening, dramaScript(id, { [previous]: 1 }).opening);
  }
  const openings = new Set();
  for (let mask = 0; mask < 32; mask++) {
    const record = Object.freeze(Object.fromEntries(DRAMA_IDS.slice(0, -1).map((id, i) => [id, (mask >> i) & 1])));
    openings.add(JSON.stringify(dramaScript('lights', record).opening));
    assert.equal(nextDrama(record), 'lights');
    assert.equal(dramaMemory(record, 'mercy'), undefined);
    for (const lights of [0, 1]) {
      const all = { ...record, lights };
      assert.equal(nextDrama(all), undefined);
      assert.equal(dramaMemory(all, 'gabung'), DRAMA_INDEX.lights.memory[lights]);
      assert.equal(dramaMemory(all, 'volibas'), DRAMA_INDEX.bell.memory[record.bell]);
      assert.ok(NPC_IDS.every((npc) => dramaMemory(all, npc)));
    }
  }
  assert.equal(openings.size, 32);
});

test('only the contiguous, own choices of a story can appear as memories', () => {
  assert.deepEqual(readDrama([0, 1]), {});
  assert.deepEqual(readDrama(Object.create({ bell: 1 })), {});
  assert.deepEqual(readDrama({ bell: 0, orchard: false, stage: 1 }), { bell: 0 });
  assert.deepEqual(readDrama({ bell: 1, orchard: 0, extra: 1 }), { bell: 1, orchard: 0 });
  assert.equal(nextDrama({ bell: 0, lights: 1 }), 'orchard');
  assert.equal(dramaMemory({ bell: 1, lights: 0 }, 'gabung'), DRAMA_INDEX.bell.memory[1]);
  assert.equal(dramaMemory({ lights: 0 }, 'mercy'), undefined);
});
