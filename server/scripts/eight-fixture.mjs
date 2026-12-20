// Isolated test village only. No credentials or live accounts are needed to seed it.
import { newLoungeLedger } from '../../app/lounge-economy.ts';
import { openTiles } from '../../app/lounge-farm-data.ts';
import { legacyWet } from '../../app/lounge-farm-soil.ts';
import { CROP_INFO, ensureLifeMember, readLife } from '../../app/lounge-life.ts';

export const ROUNDS = 6;
export const PLOTS = openTiles(24).slice(0, 1 + 2 * ROUNDS);

export function eightFixture(now = Date.now()) {
  const players = Array.from({ length: 8 }, (_, actor) => ({
    uid: '80000000-0000-4000-8000-00000000000' + (actor + 1),
    username: 'fixture' + (actor + 1),
    actor,
  }));
  let life = readLife(undefined);
  const grow = CROP_INFO.carrot.growMs;
  for (const { uid, actor } of players) {
    life = ensureLifeMember(life, uid, actor);
    for (const tile of PLOTS) {
      // Stagger plantings so harvesting a single plot never triggers a giant bed.
      const plantedAt = now - grow - 60_000 - tile * 1000;
      life.farms[uid][tile] = { t: 1, crop: 'carrot', plantedAt, ...legacyWet(plantedAt, plantedAt, grow) };
    }
  }
  // Opening the room credits each wallet through the normal game engine.
  return { players, state: { schema: 1, ledger: newLoungeLedger(), rooms: {}, receipts: {}, life } };
}
