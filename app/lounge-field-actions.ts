import type { LifeAction } from './lounge-life.ts';
import type { GlyphName } from './ui/Glyph';
import { ToolActions } from './lounge-tool-pose.ts';

// The picture acknowledges the input, never a result. Loot, sounds and
// success messages still come from the caller after room.life returns true.
const trades = {
  harvest: ['basket', '수확 중'],
  harvestFriend: ['basket', '수확 돕는 중'],
  buy: ['coin', '구매 중'],
  buyItem: ['coin', '구매 중'],
  buyRoomStyle: ['coin', '구매 중'],
  buyFurniture: ['coin', '구매 중'],
  upgradeRod: ['coin', '구매 중'],
} as const;
const tasks = {
  ...trades,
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

export type ActionCue = {
  id: number;
  kind: keyof typeof tasks;
  action: LifeAction;
  glyph: GlyphName;
  label: string;
  phase: 'pending' | 'confirmed' | 'failed';
  panel: boolean;
};

// A counter may unmount while the server is still processing its order.
// Share the input guard with its next mount and the outdoor shortcuts.
type Room = { life: (action: LifeAction) => Promise<boolean> };
const rooms = new WeakMap<Room, FieldActions>();
export function fieldActionsFor(room: Room) {
  let actions = rooms.get(room);
  if (!actions) {
    actions = new FieldActions(action => room.life(action));
    rooms.set(room, actions);
  }
  return actions;
}

function targetKey(a: LifeAction) {
  switch (a.kind) {
    case 'harvest': return 'plot:' + a.plot;
    case 'buy':
    case 'buyItem': return 'shop:' + a.item;
    case 'buyFurniture': return 'furniture:' + a.ref;
    default: return JSON.stringify(a);
  }
}

/** One per room. Only the little field icon subscribes, not the 3D scene.
 * A held action key can still work successive tiles while the first settles. */
export class FieldActions {
  readonly tools = new ToolActions();
  private requests = new Map<string, ActionCue>();
  private listeners = new Set<() => void>();
  private id = 0;
  private result?: ActionCue;
  private timer?: ReturnType<typeof setTimeout>;
  private readonly send: (action: LifeAction) => Promise<boolean>;

  constructor(send: (action: LifeAction) => Promise<boolean>) {
    this.send = send;
  }

  subscribe = (listener: () => void) => {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
      if (!this.listeners.size) this.clearResult();
    };
  };
  latest = () => Array.from(this.requests.values()).at(-1);
  cue = () => this.latest() ?? this.result;

  private clearResult() {
    clearTimeout(this.timer);
    this.timer = undefined;
    this.result = undefined;
  }

  run = (action: LifeAction) => this.perform(action, false);
  panel = (action: LifeAction) =>
    Object.hasOwn(trades, action.kind) ? this.perform(action, true) : this.send(action);

  private async perform(action: LifeAction, panel: boolean) {
    if (!Object.hasOwn(tasks, action.kind)) return this.send(action);
    const kind = action.kind as ActionCue['kind'];
    // Commands are built locally. Ignore only a second press on the same
    // target. In particular a different plot, floor or rock is a fresh job.
    const key = targetKey(action);
    if (this.requests.has(key)) return false;
    if (action.kind === 'harvest' && (this.requests.has('plot:-1') ||
      (action.plot === -1 && [...this.requests.values()].some(job => job.kind === 'harvest')))) return false;
    const [glyph, label] = tasks[kind];
    this.clearResult();
    const job: ActionCue = { id: ++this.id, kind, glyph, label, panel, action, phase: 'pending' };
    this.requests.set(key, job);
    const finish = this.tools.begin(action);
    let accepted = false;
    try {
      this.listeners.forEach((notify) => notify());
      accepted = await this.send(action);
      return accepted;
    } finally {
      finish?.(accepted);
      this.requests.delete(key);
      // A late answer must not replay an old reward over a newer input.
      if (Object.hasOwn(trades, kind) && this.listeners.size && this.id === job.id && !this.requests.size) {
        this.result = { ...job, phase: accepted ? 'confirmed' : 'failed' };
        this.timer = setTimeout(() => {
          this.clearResult();
          this.listeners.forEach(notify => notify());
        }, 740);
      }
      this.listeners.forEach((notify) => notify());
    }
  }
}
