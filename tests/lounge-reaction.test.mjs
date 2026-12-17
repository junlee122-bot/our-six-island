import test from 'node:test';
import assert from 'node:assert/strict';
import { openingEvent, reactionFor } from '../app/lounge-reaction.ts';
import { NPC_TALK } from '../app/npc-talk/index.ts';
import { NPC_HEART_POINTS, NPC_IDS } from '../app/lounge-npc-data.ts';
import { fillNpcLine, npcPartnerAside } from '../app/lounge-npc-dialog.ts';
import {
  NPC_LOVE,
  NPC_LOVE_MARRIED,
  npcLoveLine,
  npcWeddingLines,
} from '../app/lounge-npc-love.ts';

const cue = (text, options = {}) => reactionFor({ text, ...options });
const beat = (text, options) => {
  const { face, gesture } = cue(text, options);
  return [face, gesture];
};

test('the same page stays stable, familiarity alone cannot be a romantic relationship', () => {
  const text = '오늘은 창가 자리를 비워 뒀어요.';
  const stranger = cue(text);
  assert.deepEqual(stranger, { face: 'calm', gesture: 'still', warmth: 0 });
  assert.deepEqual(
    cue(text, { hearts: 3 }),
    cue(text, { points: 3 * NPC_HEART_POINTS }),
  );
  assert.deepEqual(cue(text, { points: 120 }), {
    face: 'smile',
    gesture: 'still',
    warmth: 1,
  });
  assert.deepEqual(cue(text, { love: 'dating' }), {
    face: 'smile',
    gesture: 'shy',
    warmth: 2,
  });
  assert.deepEqual(cue(text, { love: 'engaged' }), {
    face: 'smile',
    gesture: 'lean',
    warmth: 2,
  });
  assert.deepEqual(cue(text, { love: 'married' }), {
    face: 'fond',
    gesture: 'still',
    warmth: 3,
  });
  for (const event of ['join', 'overhear', 'friend']) {
    const social = cue('여보. 내 옆에 앉아.', {
      event,
      love: 'married',
      hearts: 10,
    });
    assert.equal(social.warmth, 1);
    assert.notEqual(social.face, 'fond');
  }
  assert.deepEqual(cue(text), stranger);
});

test('all authored faces are preserved, with a single gesture on multi-page replies', () => {
  for (const book of Object.values(NPC_TALK)) {
    for (const entry of [
      ...book.talks,
      ...book.openers,
      ...book.chapters,
      ...book.callbacks,
    ]) {
      for (const { face, tier, answer } of entry.replies) {
        if (!face) continue;
        for (const [page, text] of [answer].flat().entries()) {
          const reaction = cue(text, { face, tier, page, love: 'married' });
          assert.equal(reaction.face, face, book.npc + ' ' + text);
          if (page > 0) assert.equal(reaction.gesture, 'still');
        }
      }
    }
  }
  assert.equal(cue('괜찮아?', { tier: 'great', face: 'think' }).face, 'think');
  assert.equal(cue('괜찮아?', { tier: 'great' }).face, 'worried');
  assert.deepEqual(
    ['great', 'good', 'meh'].map((tier) => cue('그렇군요.', { tier }).face),
    ['laugh', 'smile', 'calm'],
  );
});

test('a chapter reacts only to the current narration or quotation', () => {
  const stage = (line) => beat(line, { event: 'story', love: 'dating' });
  assert.deepEqual(stage('그녀가 고개를 숙인다.'), ['calm', 'bow']);
  assert.deepEqual(stage('그녀가 펜을 건넨다. 손이 조금 떨린다.'), [
    'shy',
    'shy',
  ]);
  assert.deepEqual(stage('그가 한참 말이 없다.'), ['think', 'tilt']);
  assert.deepEqual(stage('그녀가 조용히 웃는다.'), ['smile', 'still']);
  assert.deepEqual(stage('그녀가 킥킥 웃는다.'), ['laugh', 'laugh']);
  assert.deepEqual(stage('그녀가 웃으려다, 웃음이 중간에 멈춘다.'), [
    'worried',
    'still',
  ]);
  assert.deepEqual(stage('"괜찮아요? 오늘 많이 힘들었죠?"'), [
    'worried',
    'tilt',
  ]);
  assert.deepEqual(stage('"오래 보고 싶었어요."'), ['fond', 'lean']);
});

test('clear emotion takes precedence over romance, without guessing from punctuation or denials', () => {
  for (const text of [
    '질투 안 해.',
    '걱정하지 마세요.',
    '좋아하는 과일이 뭐야?',
    '이제 괜찮아요.',
    '놀라지 마.',
    '이건 사랑초예요!',
    '어디로 가니?',
  ]) {
    assert.equal(cue(text).face, 'calm', text);
  }
  const married = { love: 'married' };
  for (const text of [
    '안 좋아해요.',
    '많이 아파?',
    '마음이 아파요.',
    '기운이 없어 보여요. 괜찮아요?',
    '우리 헤어지자.',
  ]) {
    assert.equal(cue(text, married).face, 'worried', text);
  }
  assert.deepEqual(beat('미안해요. 고마웠어요.', married), ['sorry', 'bow']);
  assert.deepEqual(beat('어머! 깜짝이야.'), ['wow', 'recoil']);
  assert.deepEqual(beat('하하, 진짜요?'), ['laugh', 'laugh']);
  assert.deepEqual(beat('나 얼굴이 빨개졌어?', married), ['shy', 'shy']);
  assert.deepEqual(beat('흠… 내일은 어떨까?'), ['think', 'tilt']);
  assert.deepEqual(beat('고맙습니다.'), ['smile', 'nod']);
});

test('actual jealousy and teasing lines, including those without a name, are distinct from ordinary gossip', () => {
  const me = '유찬';
  const partner = '나세라';
  for (const [npc, set] of Object.entries(NPC_LOVE)) {
    for (const kind of ['jealous', 'tease']) {
      for (const raw of set[kind]) {
        const text = fillNpcLine(raw, { me, partner });
        const event = npcPartnerAside(npc, text, me, partner);
        assert.equal(event, kind, text);
        assert.equal(
          cue(text, { event }).face,
          kind === 'jealous' ? 'jealous' : 'smile',
        );
        assert.equal(npcPartnerAside(npc, text, me), undefined);
      }
    }
    assert.equal(
      npcPartnerAside(npc, partner + '한테 안부 전해 줘.', me, partner),
      undefined,
    );
  }
  for (const npc of Object.keys(NPC_LOVE_MARRIED)) {
    assert.equal(
      npcPartnerAside(npc, '둘이 잘 어울리네.', me, partner),
      undefined,
    );
  }
});

test('romance actions use the actual outcome, including polite refusals and the wedding progression', () => {
  for (const npc of NPC_IDS) {
    for (const refusal of ['ask-decline', 'propose-decline']) {
      assert.deepEqual(
        beat(npcLoveLine(npc, refusal, 'sample'), {
          event: 'refusal',
          points: 120,
        }),
        ['sorry', 'bow'],
      );
    }
    if (NPC_LOVE_MARRIED[npc]) continue;
    assert.deepEqual(
      beat(npcLoveLine(npc, 'ask-accept', 'sample'), { event: 'ask' }),
      ['shy', 'shy'],
    );
    assert.deepEqual(
      beat(npcLoveLine(npc, 'propose-accept', 'sample'), { event: 'propose' }),
      ['fond', 'shy'],
    );
    const vows = npcWeddingLines(npc).map((text, page) =>
      beat(text, { event: 'wedding', page, love: 'engaged' }),
    );
    assert.deepEqual(vows[0], ['shy', 'shy']);
    assert.deepEqual(vows[1], ['fond', 'nod']);
    assert.deepEqual(vows.at(-1), ['fond', 'lean']);
    const goodbye = cue(npcLoveLine(npc, 'breakup', 'sample'), {
      event: 'breakup',
      love: 'married',
    });
    assert.deepEqual(goodbye, { face: 'worried', gesture: 'bow', warmth: 0 });
  }
  assert.deepEqual(beat('고마워요.', { event: 'refusal' }), ['sorry', 'bow']);
  assert.deepEqual(beat('고마워요.', { event: 'date' }), ['shy', 'shy']);
  assert.deepEqual(beat('고마워요.', { event: 'date', love: 'dating' }), [
    'fond',
    'lean',
  ]);
  assert.deepEqual(beat('고마워요.', { event: 'homeGift' }), ['fond', 'nod']);
});

test('gifts respond to actual preferences even if the line says thanks', () => {
  const text = '아, 고마워요.';
  assert.deepEqual(beat(text, { gift: 'disliked', love: 'engaged' }), [
    'sorry',
    'bow',
  ]);
  assert.deepEqual(beat(text, { gift: 'neutral' }), ['calm', 'nod']);
  assert.deepEqual(beat(text, { gift: 'liked' }), ['smile', 'nod']);
  assert.deepEqual(beat(text, { gift: 'loved' }), ['laugh', 'laugh']);
  assert.deepEqual(beat(text, { gift: 'loved', love: 'dating' }), [
    'fond',
    'shy',
  ]);
});

test('choice openings and companion moments react to the current mood', () => {
  assert.equal(openingEvent({ mood: 'low' }), 'lowMood');
  assert.equal(openingEvent({ sulk: true }), 'sulk');
  assert.equal(openingEvent({ bday: true }), 'birthday');
  assert.equal(openingEvent({ weddingToday: true }), 'love');
  assert.equal(openingEvent({ love: 'none' }), undefined);
  assert.deepEqual(
    beat('조금 쉬었다 갈래?', { event: 'lowMood', love: 'married' }),
    ['worried', 'lean'],
  );
  assert.deepEqual(beat('같이 가요.', { event: 'love', love: 'dating' }), [
    'fond',
    'lean',
  ]);
  assert.deepEqual(beat('같이 가요.', { event: 'invite' }), ['smile', 'nod']);
  assert.deepEqual(beat('같이 가요.', { event: 'busy' }), ['sorry', 'bow']);
  assert.deepEqual(beat('고마워요.', { event: 'dismiss' }), ['smile', 'bow']);
  assert.deepEqual(beat('우와!', { event: 'companion' }), ['wow', 'recoil']);
});

test('an overheard quarrel, apology or gift keeps its own tone', () => {
  const conversation = (exchangeKind, page) =>
    beat('저기요.', { event: 'overhear', exchangeKind, page, love: 'married' });
  assert.deepEqual(conversation('quarrel', 1), ['worried', 'tilt']);
  assert.deepEqual(conversation('makeup', 0), ['sorry', 'bow']);
  assert.deepEqual(conversation('makeup', 1), ['smile', 'nod']);
  assert.deepEqual(conversation('gift', 1), ['smile', 'bow']);
  assert.deepEqual(conversation('gift', 2), ['calm', 'still']);
});
