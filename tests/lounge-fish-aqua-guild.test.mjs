// FX4 × FX2: a higher 낚시조합 rank opens extra aquarium slots once I own a tank.
import test from 'node:test';
import assert from 'node:assert/strict';
import { emptyLife } from '../app/lounge-life.ts';
import { aquaCap } from '../app/lounge-fish-aqua.ts';
import { AQUA_SLOTS } from '../app/lounge-fish-aqua-data.ts';
import { GUILD_AQUARIUM_BONUS } from '../app/lounge-fish-guild-data.ts';
import { guildRank } from '../app/lounge-fish-guild.ts';

test('조합 등급 adds aquarium slots (registered in lounge-life)', () => {
  const uid = '11111111-2222-4333-8444-555555555553';
  const life = emptyLife();
  const [small] = Object.keys(AQUA_SLOTS).filter((ref) => AQUA_SLOTS[ref] === 3);
  life.ext = { [uid]: { furn: { [small]: 1 } } };
  assert.equal(aquaCap(life, uid), 3, 'a 견습 gets the tank alone');
  life.fishGuild = { u: { [uid]: { pts: 1_000_000, rank: 4 } } };
  const rank = guildRank(life, uid);
  assert.ok(rank > 0);
  assert.equal(aquaCap(life, uid), 3 + GUILD_AQUARIUM_BONUS[rank]);
  life.ext[uid].furn = {};
  assert.equal(aquaCap(life, uid), 0, 'no tank, no bonus');
});
