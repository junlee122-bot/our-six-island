import assert from 'node:assert/strict';
import test from 'node:test';
import { KEEPSAKES, keepsakeScene } from '../app/lounge-keepsake-lines.ts';
import { keepsakeStatus } from '../app/lounge-keepsake.ts';
import { NPC_IDS, NPC_HEART_POINTS, npcSpouseOf } from '../app/lounge-npc-data.ts';
import { NPC_TALK } from '../app/npc-talk/index.ts';
import { registerTalkBooks } from '../app/lounge-npc-talk.ts';
import { npcTalkChoices, npcTalkFocus } from '../app/lounge-npc-speech.ts';
import { npcTalkAction } from '../app/lounge-npc-talk-life.ts';
import { readNpcRelations } from '../app/lounge-romance.ts';
import { emptyLife, ensureLifeMember, lifeAction, lifeView, readLife } from '../app/lounge-life.ts';
import { newLoungeLedger, registerWallet, kstDay } from '../app/lounge-economy.ts';

registerTalkBooks(NPC_TALK);
const now = Date.UTC(2026, 9, 15, 14, 59, 59);
const day = kstDay(now);
const member = { id: '11111111-1111-4111-8111-111111111111', actor: 2 };
const action = (npc, step, pick) => ({ kind: 'npcChat', op: 'keepsake', npc, step, pick });

test('all residents have a distinct title and three two-choice scenes with branch-specific future lines', () => {
  assert.deepEqual(Object.keys(KEEPSAKES).sort(), [...NPC_IDS].sort());
  assert.equal(new Set(Object.values(KEEPSAKES).map((arc) => arc.title)).size, NPC_IDS.length);
  for (const npc of NPC_IDS) {
    assert.ok(NPC_TALK[npc], npc);
    const arc = KEEPSAKES[npc];
    assert.equal(arc.scenes.length, 3);
    for (const [step, scene] of arc.scenes.entries()) {
      assert.equal(scene.replies.length, 2);
      for (const line of [scene.open, ...scene.replies.flat()]) {
        assert.ok(line.trim() && line.length <= 60, npc + ' ' + line);
        assert.doesNotMatch(line, /[A-Za-z0-9{}]|\p{Extended_Pictographic}/u);
      }
      const [a, b] = scene.replies;
      a.forEach((v, i) => assert.notEqual(v, b[i]));
      for (const pick of [0, 1]) {
        const history = { picks: Array(step + 1).fill(pick), day };
        const next = keepsakeScene(npc, step + 1, history);
        assert.equal(next.lines[0], scene.replies[pick][2]);
        assert.equal(next.lines[1], arc.scenes[step + 1]?.open);
        assert.ok(!next.lines.includes(scene.replies[1 - pick][2]));
      }
    }
  }
});

test('friendship scenes are restricted to the two realtors; high friendship alone never unlocks romance', () => {
  for (const npc of NPC_IDS) {
    const pair = !!npcSpouseOf(npc);
    const row = { points: 120 };
    assert.equal(keepsakeStatus(npc, row, day).open, pair);
    const life = { ext: { me: { npcRelations: { [npc]: row } } } };
    const play = (step) => npcTalkAction(life, 'me', action(npc, step, 0), now + step * 86400000);
    for (const [step, level] of ['dating', 'engaged', 'married'].entries()) {
      if (pair) row.points = [3, 5, 7][step] * NPC_HEART_POINTS - 1;
      assert.throws(() => play(step), /열려요/);
      if (pair) row.points++;
      else row.love = level;
      assert.deepEqual(play(step), { presents: [] });
      assert.equal(row.keepsake.picks.length, step + 1);
      assert.equal(row.love, pair ? undefined : level);
    }
    assert.throws(() => play(3), /모두/);
  }
});

test('an old marriage catches up in order across KST midnight, independently of gifts, talks and stories', () => {
  const ledger = registerWallet(newLoungeLedger(), 'wallet-' + member.id);
  let life = ensureLifeMember(emptyLife(), member.id, member.actor);
  const row = { points: 113, love: 'married', since: day - 28, weddingDay: day - 20, ch: 1, tc: 11, mem: ['sweet-tooth'], talkedDay: day, giftedDay: day };
  ((life.ext ??= {})[member.id] ??= {}).npcRelations = { frieren: row };
  const send = (step, pick, at = now) => {
    life = lifeAction(life, ledger, member, action('frieren', step, pick), at).life;
  };
  for (const bad of [1.2, '0', -1, null, true, {}, 2]) assert.throws(() => send(0, bad), /대답/);
  assert.throws(() => send(2, 0), /대답/);
  send(0, 1);
  assert.throws(() => send(1, 1), /내일/);
  assert.throws(() => send(0, 1, now + 1000), /대답/);
  send(1, 0, now + 1000);
  life = readLife(JSON.parse(JSON.stringify(life)));
  const at = now + 86401000;
  send(2, 1, at);
  const kept = { picks: [1, 0, 1], day: day + 2 };
  assert.deepEqual(life.ext[member.id].npcRelations.frieren, { ...row, keepsake: kept });
  assert.deepEqual(lifeView(life, member.id, member.actor, at).me.npcRelations.find((r) => r.npc === 'frieren').keepsake, kept);
  assert.throws(() => send(2, 0, at), /모두/);
  life = lifeAction(life, ledger, member, { kind: 'npcSocial', npc: 'frieren', op: 'breakup' }, at).life;
  const ex = life.ext[member.id].npcRelations.frieren;
  assert.equal(ex.keepsake, undefined);
  assert.deepEqual(ex.mem, row.mem);
  assert.equal(ex.ch, row.ch);
  assert.throws(() => send(0, 0, at), /연인/);
});

test('reader ignores malformed, future-stage and orphaned romance choices, including stale saves after a breakup', () => {
  const read = (keepsake, love) => readNpcRelations({ rose: { points: 100, love, keepsake } }).rose.keepsake;
  for (const picks of [[], [0, 1, 1, 0], [1.5], ['0'], [null], true, '1']) assert.equal(read({ picks, day }, 'married'), undefined);
  assert.equal(read({ picks: [0, 1], day }, 'dating'), undefined);
  assert.equal(read({ picks: [0], day: -1 }, 'dating'), undefined);
  assert.equal(read({ picks: [0], day }), undefined);
  assert.deepEqual(read({ picks: [1], day }, 'dating'), { picks: [1], day });
});

test('when an arc opens normal talk and vows still have the safe initial focus', () => {
  const opts = { talked: false, gifted: false, busy: false, blocked: '', keepsake: '연인 · 식빵의 맨 끝' };
  for (const vows of [true, false]) {
    const choices = npcTalkChoices({ ...opts, vows });
    assert.equal(choices[npcTalkFocus(choices)].id, 'talk');
    assert.equal(choices.filter((c) => c.id === 'keepsake').length, 1);
    assert.equal(npcTalkChoices({ ...opts, blocked: '멀어요' }).find((c) => c.id === 'keepsake').disabled, true);
  }
});
