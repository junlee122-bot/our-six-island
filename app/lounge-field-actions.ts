import type { LifeAction } from './lounge-life.ts';
import type { GlyphName } from './ui/Glyph';
import { ToolActions } from './lounge-tool-pose.ts';

// The picture acknowledges the input, never a result. Loot, sounds and
// success messages still come from the caller after room.life returns true.
const tasks = {
  harvest: ['basket', '수확 중'],
  plant: ['seed', '심는 중'],
  till: ['hoe', '밭 가는 중'],
  fertilize: ['sack', '거름 주는 중'],
  water: ['can', '물 주는 중'],
  waterFriend: ['can', '물 주는 중'],
  pick: ['apple', '과일 따는 중'],
  forage: ['leaf', '줍는 중'],
  catch: ['bug', '곤충 잡는 중'],
  chop: ['axe', '채집 중'],
  smash: ['pickaxe', '바위 깨는 중'],
  mineRock: ['pickaxe', '채광 중'],
  clearGate: ['axe', '길 트는 중'],
  driftPick: ['hand', '건지는 중'],
  iceDrill: ['pickaxe', '얼음 뚫는 중'],
  wish: ['star', '소원 비는 중'],
  eat: ['pot', '먹는 중'],
} as const satisfies Partial<Record<LifeAction['kind'], readonly [GlyphName, string]>>;

type Job = { kind: keyof typeof tasks; glyph: GlyphName; label: string };

/** One per room. Only the little field icon subscribes, not the 3D scene.
 * A held action key can still work successive tiles while the first settles. */
export class FieldActions {
  readonly tools = new ToolActions();
  private requests = new Map<string, Job>();
  private listeners = new Set<() => void>();
  private readonly send: (action: LifeAction) => Promise<boolean>;

  constructor(send: (action: LifeAction) => Promise<boolean>) {
    this.send = send;
  }

  subscribe = (listener: () => void) => {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  };
  latest = () => Array.from(this.requests.values()).at(-1);

  run = async (action: LifeAction) => {
    if (!Object.hasOwn(tasks, action.kind)) return this.send(action);
    const kind = action.kind as Job['kind'];
    // Commands are built locally. Ignore only a second press on the same
    // target. In particular a different plot, floor or rock is a fresh job.
    const key = JSON.stringify(action);
    if (this.requests.has(key)) return false;
    const [glyph, label] = tasks[kind];
    this.requests.set(key, { kind, glyph, label });
    const finish = this.tools.begin(action);
    let accepted = false;
    try {
      this.listeners.forEach((notify) => notify());
      accepted = await this.send(action);
      return accepted;
    } finally {
      finish?.(accepted);
      this.requests.delete(key);
      this.listeners.forEach((notify) => notify());
    }
  };
}
