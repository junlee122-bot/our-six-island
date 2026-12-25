'use client';

// This application surface must receive keyboard focus for directional walking.
/* oxlint-disable jsx-a11y/no-noninteractive-tabindex */

import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import {
  LoaderCircle,
  RotateCcw,
} from './ui/icons';
import * as THREE from 'three';
import { AvatarView } from './avatar-view';
import { PostBubbles, ResidentLayer } from './lounge-npc-figures';
import { newBehaviorMemory, residentFrames } from './lounge-npc-behavior';
import { companionNpcs } from './lounge-companion-scene';
import { npcAtPost, npcsIn, type NpcSpot } from './lounge-npc-schedule';
import { interiorCanWalk, hostSpot, TABLE_HOST, TAVERN_HOST_AT } from './lounge-interior-layout';
import { CASINO_LENDER_SPOT } from './lounge-casino-lender';
import { BANKER_SPOT } from './lounge-bank-layout';
import { SALON_STYLIST_SPOT } from './lounge-salon-layout';
import {
  SHOP_INTERIORS,
  SHOP_STAFF_RADIUS,
  isShopArea,
  nearShopCounter,
  seatPoint,
  shopCanWalk,
  shopSeatAt,
  standUpSpot,
} from './lounge-shop-interiors';
import { NPCS, type NpcId } from './lounge-npc-data';
import { DISTRICTS } from './lounge-districts';
import { LIGHTHOUSE_FLOOR, LIGHTHOUSE_NAME, SEA_VIEW_MS, isLighthouseArea, lighthouseLampLit } from './lounge-lighthouse';
import { BALCONY_FRONT, LAMP_FRONT, LOGBOOK_FRONT, STAIR_FRONT, lighthouseHover, walksIntoStair, type LighthouseTouch } from './lounge-lighthouse-layout';
import { GAME_KINDS } from './lounge-games';

/** The residents who work here (their scene draws them), as spots for their bubbles. */
function postSpots(area: SceneArea): NpcSpot[] {
  const out: NpcSpot[] = [];
  const add = (id: NpcId, p: { x: number; z: number }) =>
    out.push({ id, area: 'tavern', x: p.x, z: p.z, facing: 0, walking: false, visible: true, activity: 'work', label: NPCS[id].place, place: '' });
  for (const host of ['lumi', 'maehwa'] as const) {
    const game = GAME_KINDS.find((g) => TABLE_HOST[g] === host && hostSpot(area, g));
    const at = game ? hostSpot(area, game) : null;
    if (at) add(host, interiorToWorld(at));
  }
  if (area === 'tavern') add('captain', TAVERN_HOST_AT);
  if (area === 'casino') add('rose', interiorToWorld(CASINO_LENDER_SPOT));
  if (area === 'bank') add('nyamo', interiorToWorld(BANKER_SPOT));
  if (area === 'salon') add('gwen', interiorToWorld(SALON_STYLIST_SPOT));
  return out;
}
/** 미쿠 · 예림이 · 미스 포츈 walk the village on breaks (lounge-npc-schedule.ts); the tables and the desk keep working. */
const ROAMING_POSTS: readonly NpcId[] = ['lumi', 'maehwa', 'rose'];
const onDuty = (id: NpcId, now: number) => !ROAMING_POSTS.includes(id) || npcAtPost(id, now);
const RESIDENT_TALK_REACH = 1.9;
import './lounge-npc-figures.css';
import { loungeSprites } from './lounge-sprites';
import { GAME_INFO, type GameKind } from './lounge-games';
import type { ChatLine, LoungePlayer, LoungeView } from './lounge-room';
import type { Look } from './lounge-look';
import { ACTORS } from './lounge-roster';
import { reactionVisible, reactionInfo } from './lounge-reactions';
import {
  TABLE_ACTION_LABEL,
  tableAction,
  tableLabel,
  tableState,
  type TableState,
} from './lounge-table-state';
import { sceneTableSide, type SceneArea, type ScenePoint } from './lounge-scene-layout';
import {
  INTERIOR_DOOR,
  INTERIOR_ROOM,
  interiorArrival,
  INTERIOR_PLACE_EVENT,
  INTERIOR_GO_EVENT,
  nearDoor,
  TAVERN_BAR_FRONT,
  interiorAction,
  interiorHover,
  interiorPath,
  interiorStep,
  interiorToWorld,
  interiorTables,
  seatChair,
  seatCount,
  tableSeats,
  worldToInterior,
  type InteriorAction,
} from './lounge-interior-layout';
import { createInteriorScene, INTERIOR_FIGURE_TINT, SEAT_HEIGHT, TABLE_HEIGHT, type SeatShow } from './lounge-interior-scene';
import { createInteriorHosts } from './lounge-interior-hosts';
import { createInteriorLender, createInteriorBanker, createInteriorStylist } from './lounge-interior-lender';
import { CASINO_LENDER_FRONT, LENDER_NAME, nearCasinoLender } from './lounge-casino-lender';
import { BANKER_FRONT, BANKER_NAME, nearBanker } from './lounge-bank-layout';
import { SALON_FRONT, SALON_STYLIST_NAME, nearSalon } from './lounge-salon-layout';
import type { TablePhase } from './lounge-table-state';
import { advanceLocomotion, RUN_SPEED_MULTIPLIER, type LocomotionState } from './lounge-locomotion';
import { advanceWalkRoute, walkFrameSeconds } from './lounge-walk-route';
import { ActionButton } from './lounge/ActionButton';
import { DealerAvatar } from './lounge-dealer-host';
import { HOSTS } from './lounge-dealer-lines';
import { boundAction, boundDirection, sceneKeyTarget } from './lounge-scene-keys';
import { getSettings, onSettingsChange, qualityProfile, useSettings } from './lounge-settings';
import { keyLabel } from './lounge-keybinds';
import { josa, NAMES } from './lounge-text';
import { VENUES } from './lounge-venues';
import type { TavernModel } from './lounge-model-assets';
import './lounge-interior-3d.css';
import { WalkHints } from './ui/WalkHints';
import { loungeAudio } from './lounge-audio';
import { INTERIOR_SURFACE } from './lounge-footsteps';
import { doorClock } from './lounge-map-doors';
import { RESIDENT_SCALE, VIEW_DISTANCE, VIEW_LIGHT, VIEW_PITCH, followEase } from './lounge-village-camera';
import { motionOf, newFriendPlay, playFriend, type FriendPlay } from './lounge-friend-motion';
import {
  INTERIOR_FIGURE_CARD,
  INTERIOR_FIGURE_UPRIGHT,
  INTERIOR_HOST_HEIGHT,
  INTERIOR_UP_Y,
  INTERIOR_VIEW_SCALE,
  INTERIOR_WALK_SPEED,
  interiorCameraAim,
  interiorViewHalf,
} from './lounge-interior-view';

// 구역 공통 규격 (lounge-interior-view.ts): walking, camera and figures as outdoors.
/** Server units per second (the floor is 70 × 46 units). */
const WALK_SPEED = INTERIOR_WALK_SPEED;
/** Figure canvas size (px), the market's; loungeSprites.draw puts the soles at 97% of its height. */
const FIGURE_W = 440,
  FIGURE_H = 640;
/** World height (on the upright plane) of a figure-canvas row (y px from the top). */
const rowHeight = (y: number) => ((FIGURE_H * 0.97 - y) / FIGURE_H) * INTERIOR_FIGURE_UPRIGHT;
/** World height of a standing figure's head top (the upright plane's; tags go above it). */
const HEAD_Y = INTERIOR_FIGURE_UPRIGHT * 0.95;
/**
 * Seated figures: below this share of the figure's height are the legs; they
 * are drawn shorter (the thighs point at the table, so only the shins show)
 * and the hips rest on the chair.
 */
const LEG_LINE = 0.75;
const LEG_SQUASH = 0.55;
type Chair = { x: number; z: number; face: number };
/** First and last rows with drawn pixels (null for an empty canvas). */
function opaqueRows(canvas: HTMLCanvasElement) {
  const c = canvas.getContext('2d');
  if (!c) return null;
  const { data, width, height } = c.getImageData(0, 0, canvas.width, canvas.height);
  const filled = (y: number) => {
    for (let x = 3 + y * width * 4, end = x + width * 4; x < end; x += 4) if (data[x] > 40) return true;
    return false;
  };
  let top = 0,
    bottom = height - 1;
  while (top < height && !filled(top)) top++;
  while (bottom > top && !filled(bottom)) bottom--;
  return top < bottom ? { top, bottom } : null;
}
const BUBBLE_MS = 6500;
/**
 * The camera looks straight in (it never turns sideways), so the keys walk
 * along the screen's own axes: right is +x, up is −y on the floor.
 */
const screenToFloor = (h: number, v: number) => ({ x: h, y: v });
/** Horizontal screen movement of a floor step (for which way a figure faces). */
const floorToScreenX = (dx: number, _dy: number) => dx;

/** When each chat line first reached this browser (for speech bubbles). */
const arrivals = new Map<string, number>();
function chatArrival(id: string) {
  let at = arrivals.get(id);
  if (at === undefined) {
    at = Date.now();
    arrivals.set(id, at);
    if (arrivals.size > 400) arrivals.delete(arrivals.keys().next().value!);
  }
  return at;
}

type Props = {
  area: SceneArea;
  players: LoungePlayer[];
  self: string;
  /** My figure while the server has not placed me here yet. */
  me: { actor: number; look: Look };
  view: LoungeView;
  /** Chat lines of this place (speech bubbles). */
  chat: ChatLine[];
  onMove: (x: number, y: number, still?: boolean) => void;
  /** The table's action (앉기 / 자리 잡기 / 구경하기 / 이어하기 / 일어나기). */
  onTable: (game: GameKind) => void;
  /** 나가기 at the door. */
  onExit: () => void;
  /** 허풍 주점: talk to 샹크스 at the bar (the upgrade board). */
  onHost?: () => void;
  /** Talk to the casino lender only after walking within her shared reach. */
  onLender?: () => void;
  /** Talk to 나모 from the public side of the bank's counter. */
  onBanker?: () => void;
  /** Open customization after meeting the stylist in the salon. */
  onSalon?: () => void;
  /** A shop room's counter: the shop's window (the old outdoor counter's). */
  onCounter?: () => void;
  /** 범마을 등대: the stair, the logbook, the lamp, the balcony (lounge-lighthouse-layout.ts). */
  onLighthouse?: (touch: LighthouseTouch) => void;
  /** 바다 바라보기 started at this time (Date.now()): the camera pans over the sea for SEA_VIEW_MS. */
  seaViewAt?: number;
  /** 허풍 주점 evenings: talk to a visiting resident (프리렌, 쓰레쉬, 볼리바스). */
  onResident?: (npc: NpcId) => void;
  /** I am near the door: preload the village. */
  onNearDoor?: () => void;
  /** I sit at this forming table: walking pauses until I stand up. */
  seatedAt?: GameKind | null;
  /** A sheet or modal is open: its controls replace walking and the action button. */
  sheetOpen?: boolean;
  /** The village's '카지노 VIP룸' project is done (the casino shows its VIP corner). */
  vip?: boolean;
  /** 허풍 주점: the kArchive props of its finished upgrades (venueLook). */
  props?: readonly TavernModel[];
  /** WebGL is not available (or the player chose the simple screen). */
  onUnavailable: () => void;
};

type Figure = {
  canvas: HTMLCanvasElement;
  texture: THREE.CanvasTexture;
  mesh: THREE.Mesh;
  shadow: THREE.Mesh;
  actor: number;
  look: Look;
  pos: ScenePoint;
  locomotion: LocomotionState;
  motion: 'walk' | 'run' | 'idle';
  drawnAt: number;
  /** A friend's playback (server M2.1 interpolation). */
  play?: FriendPlay;
  /** The chair this figure sits on (null: standing). */
  chair: Chair | null;
  /** A seated figure is posed from this standing drawing. */
  standing: HTMLCanvasElement | null;
  /** Opaque rows of the standing drawing (measured once per look). */
  rows: { top: number; bottom: number } | null;
  /** How far the figure is lowered (seated) — the name tag follows. */
  lift: number;
};

export function Interior3D({
  area,
  players,
  self,
  me,
  view,
  chat,
  onMove,
  onTable,
  onExit,
  onHost,
  onLender,
  onBanker,
  onSalon,
  onCounter,
  onLighthouse,
  seaViewAt = 0,
  onResident,
  onNearDoor,
  seatedAt = null,
  sheetOpen = false,
  vip = false,
  props,
  onUnavailable,
}: Props) {
  const hostRef = useRef<HTMLDivElement>(null);
  const labelsRef = useRef(new Map<string, HTMLElement>());
  /** Residents' name tags and bubbles (허풍 주점 evenings: 프리렌, 쓰레쉬, 볼리바스). */
  const residentLabelsRef = useRef<HTMLDivElement>(null);
  // The cloud view carries the server clock offset (a plain LoungeView does not).
  const offsetOf = (v: unknown) => (v as { clockOffset?: number }).clockOffset ?? 0;
  const clockRef = useRef(offsetOf(view));
  useLayoutEffect(() => {
    clockRef.current = offsetOf(view);
  });
  const [{ keys }] = useSettings();
  const [state, setState] = useState<'loading' | 'ready' | 'unavailable'>('loading');
  const [attempt, setAttempt] = useState(0);
  const [action, setAction] = useState<InteriorAction | null>(null);
  const [now, setNow] = useState(() => Date.now());
  /** Server time for who is at their post (the labels; the frame loop uses clockRef). */
  const dutyAt = now + offsetOf(view);
  const layout = useMemo(() => interiorTables(area), [area]);

  // Who is here, and where the seated ones sit (their table seat wins over
  // the last reported spot, so seated friends always show at their table).
  const here = useMemo(() => players.filter((p) => p.area === area), [players, area]);
  const meHere = here.find((p) => p.id === self) ?? null;
  const tables = useMemo(
    () =>
      layout.map((t) => {
        const st = tableState(view, t.game);
        const count = seatCount(st, GAME_INFO[t.game].players);
        return { ...t, state: st, seats: tableSeats(area, t.game, count, st.occupants) };
      }),
    [layout, view, area],
  );
  const seatedPoint = useMemo(() => {
    const map = new Map<string, ScenePoint>();
    for (const t of tables)
      if (t.state.phase !== 'empty')
        for (const s of t.seats) if (s.who && s.who !== self) map.set(s.who, s.at);
    return map;
  }, [tables, self]);
  // The chair each seated player sits on (me too, while I sit at a table).
  const seatedChair = useMemo(() => {
    const map = new Map<string, Chair & { at: ScenePoint }>();
    for (const t of tables)
      if (t.state.phase !== 'empty')
        for (const s of t.seats)
          if (s.who && (s.who !== self || t.game === seatedAt)) map.set(s.who, { ...seatChair(t, s.world), at: s.at });
    return map;
  }, [tables, self, seatedAt]);

  // Speech bubbles and stickers over heads.
  const [openedAt] = useState(() => Date.now());
  const bubbles = useMemo(() => {
    const out: Record<number, { text: string; until: number }> = {};
    for (const line of chat) {
      const at = chatArrival(line.id);
      if (at > openedAt + 300) out[line.actor] = { text: line.text, until: at + BUBBLE_MS };
    }
    return out;
  }, [chat, openedAt]);
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);
  const bubbleFor = (p: LoungePlayer) => {
    if (p.reaction && reactionVisible(p.reaction, area, undefined, now))
      return reactionInfo(p.reaction.id)?.label;
    const b = bubbles[p.actor];
    return b && b.until > now ? b.text : undefined;
  };

  // ------------------------------------------------------------ latest values
  const latest = useRef({ here, self, me, meHere, seatedPoint, seatedChair, tables, onMove, onTable, onExit, onHost, onLender, onBanker, onSalon, onCounter, onLighthouse, onResident, onNearDoor, onUnavailable, sheetOpen });
  useLayoutEffect(() => {
    latest.current = { here, self, me, meHere, seatedPoint, seatedChair, tables, onMove, onTable, onExit, onHost, onLender, onBanker, onSalon, onCounter, onLighthouse, onResident, onNearDoor, onUnavailable, sheetOpen };
  });
  const seaViewRef = useRef(seaViewAt);
  useLayoutEffect(() => {
    seaViewRef.current = seaViewAt;
  }, [seaViewAt]);
  const live = useRef({
    point: meHere ? { x: meHere.x, y: meHere.y } : interiorArrival(area),
    adopted: !!meHere,
    held: new Set<'up' | 'down' | 'left' | 'right'>(),
    shift: false,
    /** The waypoint I walk to now, then the rest of the route. */
    target: null as ScenePoint | null,
    route: [] as ScenePoint[],
    /** Where the route ends (the marker on the floor). */
    goal: null as ScenePoint | null,
    lastSent: null as ScenePoint | null,
    moving: false,
    /** Clicked the door: 나가기 runs once I reach it. */
    exitIntent: false,
    approach: null as GameKind | null,
    /** 범마을 등대: clicked the stair, the desk, the lamp or the rail: its action runs on arrival. */
    touch: null as LighthouseTouch | null,
    locked: false,
    paused: false,
  });
  // The casino's VIP corner follows the village project ('vip' flag).
  const vipRef = useRef(vip);
  useLayoutEffect(() => {
    vipRef.current = vip;
  }, [vip]);
  const propsRef = useRef(props);
  useLayoutEffect(() => {
    propsRef.current = props;
  }, [props]);
  const actionRef = useRef<InteriorAction | null>(null);
  const [residentNear, setResidentNear] = useState<NpcId | null>(null);
  /** Shop rooms: which of its staff are behind the counter right now. */
  const [staffHere, setStaffHere] = useState('');
  const staffRef = useRef('');
  const residentNearRef = useRef<NpcId | null>(null);
  const exited = useRef(false);
  /** The door ignores me for a moment after I walk in (no bounce back out). */
  const doors = useRef(doorClock());
  const runAction = (next: InteriorAction | null) => {
    if (!next || live.current.locked || live.current.paused) return;
    if (next.kind === 'door') {
      if (exited.current || !doors.current.ready()) return;
      exited.current = true;
      latest.current.onExit();
    } else if (next.kind === 'lender' || next.kind === 'banker' || next.kind === 'salon') {
      const l = live.current;
      if (!(next.kind === 'salon' ? nearSalon(l.point, area) : next.kind === 'banker' ? nearBanker(l.point, area) : nearCasinoLender(l.point, area))) return;
      l.held.clear();
      l.target = l.goal = null;
      l.route = [];
      l.approach = null;
      latest.current.onMove(l.point.x, l.point.y);
      if (next.kind === 'salon') latest.current.onSalon?.();
      else if (next.kind === 'banker') latest.current.onBanker?.();
      else latest.current.onLender?.();
    } else if (next.kind === 'counter') {
      const l = live.current;
      if (!nearShopCounter(l.point, area)) return;
      l.held.clear();
      l.target = l.goal = null;
      l.route = [];
      l.approach = null;
      latest.current.onMove(l.point.x, l.point.y);
      latest.current.onCounter?.();
    } else if (next.kind === 'seat') {
      // Walk onto the chair's spot: standing there is sitting (everyone sees it).
      const seat = isShopArea(area) ? SHOP_INTERIORS[area].seats.find((q) => q.id === next.seat) : undefined;
      if (seat) {
        const l = live.current,
          goal = seatPoint(seat);
        l.held.clear();
        l.approach = null;
        l.route = interiorPath(l.point, goal, area);
        l.target = l.route.shift() ?? null;
        l.goal = goal;
      }
    } else if (next.kind === 'stand') {
      const l = live.current;
      const off = isShopArea(area) ? standUpSpot(l.point, area) : null;
      if (off) {
        l.point = off;
        window.dispatchEvent(new CustomEvent(INTERIOR_PLACE_EVENT, { detail: off }));
        latest.current.onMove(off.x, off.y);
      }
    } else if (next.kind === 'lighthouse') {
      const l = live.current;
      // The stair is a doorway: not right after arriving, and only once.
      if (next.touch.kind === 'stair' && (exited.current || !doors.current.ready())) return;
      if (next.touch.kind === 'stair') exited.current = true;
      l.held.clear();
      l.target = l.goal = null;
      l.route = [];
      l.approach = null;
      l.touch = null;
      latest.current.onMove(l.point.x, l.point.y);
      latest.current.onLighthouse?.(next.touch);
    } else if (next.kind === 'host') latest.current.onHost?.();
    else latest.current.onTable(next.game);
  };
  const runRef = useRef(runAction);
  useLayoutEffect(() => {
    runRef.current = runAction;
  });
  useLayoutEffect(() => {
    const l = live.current;
    l.locked = !!seatedAt || sheetOpen;
    if (l.locked) {
      l.held.clear();
      l.shift = false;
      l.target = null;
      l.goal = null;
      l.route = [];
      l.approach = null;
    }
  }, [seatedAt, sheetOpen]);
  // The first server position here (walking in at the door or beside a
  // table) is where I stand; later moves arrive as INTERIOR_PLACE_EVENT.
  useEffect(() => {
    if (!meHere) return;
    const l = live.current;
    if (!l.adopted) {
      l.point = { x: meHere.x, y: meHere.y };
      l.adopted = true;
    }
  }, [meHere?.x, meHere?.y, meHere]);

  /** Walk somewhere, around the tables when they are in the way. */
  const walkTo = (goal: ScenePoint, exit = false) => {
    const l = live.current;
    l.exitIntent = exit;
    l.touch = null;
    l.route = interiorPath(l.point, goal, area);
    l.target = l.route.shift() ?? null;
    l.goal = goal;
  };
  const walkToRef = useRef(walkTo);
  useLayoutEffect(() => {
    walkToRef.current = walkTo;
  });
  /** Walk up to a table; its action runs on arrival (as on the flat floor). */
  const approach = (game: GameKind) => {
    const l = live.current;
    if (l.locked || l.paused) return;
    l.held.clear();
    walkTo(sceneTableSide(area, game));
    l.approach = game;
    hostRef.current?.focus({ preventScroll: true });
  };
  const approachRef = useRef(approach);
  useLayoutEffect(() => {
    approachRef.current = approach;
  });
  /** Clicking her sign only walks; E or the nearby action opens the dialogue. */
  const approachLender = () => {
    const l = live.current;
    if (area !== 'casino' || l.locked || l.paused || latest.current.sheetOpen) return;
    l.held.clear();
    l.approach = null;
    walkToRef.current({ ...CASINO_LENDER_FRONT });
    hostRef.current?.focus({ preventScroll: true });
  };
  const lenderApproachRef = useRef(approachLender);
  useLayoutEffect(() => { lenderApproachRef.current = approachLender; });
  const approachBanker = () => {
    const l = live.current;
    if (area !== 'bank' || l.locked || l.paused || latest.current.sheetOpen) return;
    l.held.clear();
    l.approach = null;
    walkToRef.current({ ...BANKER_FRONT });
    hostRef.current?.focus({ preventScroll: true });
  };
  const bankerApproachRef = useRef(approachBanker);
  useLayoutEffect(() => { bankerApproachRef.current = approachBanker; });
  const approachSalon = () => {
    const l = live.current;
    if (area !== 'salon' || l.locked || l.paused || latest.current.sheetOpen) return;
    l.held.clear(); l.approach = null;
    walkToRef.current({ ...SALON_FRONT });
    hostRef.current?.focus({ preventScroll: true });
  };
  const salonApproachRef = useRef(approachSalon);
  useLayoutEffect(() => { salonApproachRef.current = approachSalon; });

  // ------------------------------------------------------------ three.js
  useEffect(() => {
    const host = hostRef.current!;
    const l = live.current;
    let disposed = false,
      frame = 0,
      visible = true,
      contextFailed = false,
      dirty = true;
    let renderer: THREE.WebGLRenderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'low-power' });
    } catch {
      queueMicrotask(() => {
        if (!disposed) latest.current.onUnavailable();
      });
      return () => {
        disposed = true;
      };
    }
    const quality = qualityProfile(getSettings().quality);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, quality.pixelRatio));
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = VENUES[area].exposure * VIEW_LIGHT.exposure;
    renderer.shadowMap.enabled = quality.shadows;
    renderer.shadowMap.type = THREE.PCFShadowMap;
    // Only the room and its furniture cast shadows; figures have contact shadows.
    renderer.shadowMap.autoUpdate = false;
    renderer.shadowMap.needsUpdate = true;
    const canvas = renderer.domElement;
    canvas.className = 'ih-canvas';
    canvas.setAttribute('aria-hidden', 'true');
    host.insertBefore(canvas, host.firstChild);

    const scene = new THREE.Scene();
    // 구역 공통 규격: an orthographic camera pitched VIEW_PITCH straight in
    // (never turned sideways) that eases after me, clamped to the room.
    const camera = new THREE.OrthographicCamera(-10, 10, 6, -6, 0.1, 120);
    const cameraOffset = new THREE.Vector3(0, Math.sin(VIEW_PITCH), Math.cos(VIEW_PITCH)).multiplyScalar(VIEW_DISTANCE);
    const look = new THREE.Vector3();
    const aim = new THREE.Vector3();
    let viewAspect = 16 / 9,
      topShare = 0.08;
    const studio = createInteriorScene(scene, area, {
      lights: quality.effects,
      vip: vipRef.current,
      props: propsRef.current,
    });
    const frameCamera = (aspect: number, height: number) => {
      viewAspect = aspect;
      // Keep ~88 px of the top for the header over the back wall.
      topShare = Math.min(0.14, 88 / Math.max(1, height));
      const half = interiorViewHalf(aspect);
      camera.left = -half * aspect;
      camera.right = half * aspect;
      camera.top = half;
      camera.bottom = -half;
      camera.updateProjectionMatrix();
    };
    /** Eases the camera after me (time-based); true while it still moves. */
    const follow = (p: ScenePoint, snap: boolean, dt = 0) => {
      const w = interiorToWorld(p);
      const a = interiorCameraAim(w, camera.top, viewAspect, topShare);
      aim.set(a.x, 0, -a.u / Math.sin(VIEW_PITCH));
      // 바다 바라보기: a slow pan along the lamp room's windows, a little closer, then back to me.
      const since = Date.now() - seaViewRef.current;
      const panning = area === 'lighthouseTop' && seaViewRef.current > 0 && since >= 0 && since < SEA_VIEW_MS;
      const zoom = panning ? 1.45 : 1;
      if (camera.zoom !== zoom) {
        camera.zoom = zoom;
        camera.updateProjectionMatrix();
      }
      if (panning) {
        const k = since / SEA_VIEW_MS,
          e = k * k * (3 - 2 * k);
        // Screen-up of the windows' middle (2.1 high on the back wall).
        const u = 2.1 * Math.cos(VIEW_PITCH) - (INTERIOR_ROOM.minZ - 0.6) * Math.sin(VIEW_PITCH);
        aim.set(-5 + 10 * e, 0, -u / Math.sin(VIEW_PITCH));
        look.lerp(aim, followEase(dt || 0.016));
        camera.position.copy(look).add(cameraOffset);
        camera.lookAt(look);
        camera.updateMatrixWorld();
        return true;
      }
      const far = look.distanceTo(aim);
      if (snap || far < 0.003) look.copy(aim);
      else look.lerp(aim, followEase(dt));
      camera.position.copy(look).add(cameraOffset);
      camera.lookAt(look);
      camera.updateMatrixWorld();
      return !snap && far >= 0.003;
    };
    frameCamera(16 / 9, 900);
    follow(l.point, true);

    // ---------------------------------------------------------- figures
    const reduced = matchMedia('(prefers-reduced-motion: reduce)');
    // Upright planes facing the camera, stretched by 1 / cos(pitch) so they
    // look like camera-facing cards of the outdoor size (구역 공통 규격).
    const figureGeometry = new THREE.PlaneGeometry(INTERIOR_FIGURE_CARD * (FIGURE_W / FIGURE_H), INTERIOR_FIGURE_UPRIGHT);
    // loungeSprites.draw places the soles at 97% of the texture's height.
    figureGeometry.translate(0, INTERIOR_FIGURE_UPRIGHT * 0.47, 0);
    const shadowCanvas = document.createElement('canvas');
    shadowCanvas.width = shadowCanvas.height = 64;
    {
      const c = shadowCanvas.getContext('2d');
      if (c) {
        const g = c.createRadialGradient(32, 32, 4, 32, 32, 31);
        g.addColorStop(0, 'rgba(50, 36, 24, 0.34)');
        g.addColorStop(0.45, 'rgba(50, 36, 24, 0.17)');
        g.addColorStop(1, 'rgba(50, 36, 24, 0)');
        c.fillStyle = g;
        c.fillRect(0, 0, 64, 64);
      }
    }
    const shadowTexture = new THREE.CanvasTexture(shadowCanvas);
    shadowTexture.colorSpace = THREE.SRGBColorSpace;
    const shadowMaterial = new THREE.MeshBasicMaterial({ map: shadowTexture, transparent: true, depthWrite: false, toneMapped: false });
    const shadowGeometry = new THREE.PlaneGeometry(0.66, 0.5);
    // The table hosts (미쿠 / 예림이) stand at their tables' ends.
    const tint = INTERIOR_FIGURE_TINT[area];
    const figureView = { card: INTERIOR_FIGURE_CARD, upY: INTERIOR_UP_Y, tint };
    const hosts = createInteriorHosts(scene, studio.tables, {
      height: INTERIOR_HOST_HEIGHT,
      upY: INTERIOR_UP_Y,
      tint,
      shadow: { geometry: shadowGeometry, material: shadowMaterial },
      onLoad: () => {
        dirty = true;
      },
    });
    host.dataset.lenderState = area === 'casino' ? 'loading' : '';
    const lender = area === 'casino' ? createInteriorLender(scene, {
      ...figureView,
      shadow: { geometry: shadowGeometry, material: shadowMaterial },
      onLoad: (status) => {
        if (disposed) return;
        host.dataset.lenderState = status;
        dirty = true;
      },
    }) : null;
    host.dataset.bankerState = area === 'bank' ? 'loading' : '';
    const banker = area === 'bank' ? createInteriorBanker(scene, {
      ...figureView,
      shadow: { geometry: shadowGeometry, material: shadowMaterial },
      onLoad: (status) => {
        if (disposed) return;
        host.dataset.bankerState = status;
        dirty = true;
      },
    }) : null;
    host.dataset.salonState = area === 'salon' ? 'loading' : '';
    const stylist = area === 'salon' ? createInteriorStylist(scene, {
      ...figureView,
      shadow: { geometry: shadowGeometry, material: shadowMaterial },
      onLoad: (status) => {
        if (disposed) return;
        host.dataset.salonState = status; dirty = true;
      },
    }) : null;
    const hostTables = new Map<GameKind, { phase: TablePhase; seats: number }>();
    const makeFigure = (actor: number, look: Look, at: ScenePoint): Figure => {
      const c = document.createElement('canvas');
      c.width = FIGURE_W;
      c.height = FIGURE_H;
      const texture = new THREE.CanvasTexture(c);
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.minFilter = THREE.LinearFilter;
      texture.generateMipmaps = false;
      const mesh = new THREE.Mesh(
        figureGeometry,
        new THREE.MeshBasicMaterial({ map: texture, transparent: true, alphaTest: 0.12, toneMapped: false, color: tint }),
      );
      // Upright, facing the camera (which never turns sideways).
      const shadow = new THREE.Mesh(shadowGeometry, shadowMaterial);
      shadow.rotation.x = -Math.PI / 2;
      shadow.renderOrder = 1;
      scene.add(mesh, shadow);
      return {
        canvas: c,
        texture,
        mesh,
        shadow,
        actor,
        look,
        pos: { ...at },
        locomotion: { phase: 0, facing: 1 },
        motion: 'idle',
        drawnAt: -1000,
        chair: null,
        standing: null,
        rows: null,
        lift: 0,
      };
    };
    const dropFigure = (f: Figure) => {
      scene.remove(f.mesh, f.shadow);
      (f.mesh.material as THREE.Material).dispose();
      f.texture.dispose();
      f.canvas.width = f.canvas.height = 0;
      if (f.standing) f.standing.width = f.standing.height = 0;
    };
    const mine = makeFigure(latest.current.me.actor, latest.current.me.look, l.point);
    mine.mesh.name = 'me';
    const others = new Map<string, Figure>();
    const residents = (area === 'tavern' || isShopArea(area)) && residentLabelsRef.current
      ? new ResidentLayer(scene, residentLabelsRef.current, {
          height: INTERIOR_HOST_HEIGHT / INTERIOR_UP_Y,
          billboard: 'upright',
          speed: 2.1 / INTERIOR_VIEW_SCALE,
          chibi: { plane: INTERIOR_FIGURE_UPRIGHT, upY: INTERIOR_UP_Y },
          tint,
          // A resident on a café chair (the far side) sinks behind the table, as if seated.
          sit: isShopArea(area)
            ? (x: number, z: number) => SHOP_INTERIORS[area].seats.some((q) => q.npc && Math.hypot(q.x - x, q.z - z) < 0.3)
            : undefined,
        })
      : null;
    if (residents) residents.onChange = () => {
      dirty = true;
    };
    const residentMemory = newBehaviorMemory();
    const posts = postSpots(area);
    const postBubbles = posts.length && residentLabelsRef.current ? new PostBubbles(residentLabelsRef.current, HEAD_Y) : null;
    const postMemory = newBehaviorMemory();
    let sprites: Awaited<ReturnType<typeof loungeSprites>> | null = null;
    const spritesJob = loungeSprites().then(async (value) => {
      const m = latest.current.me;
      await value.ensure(m.actor, m.look);
      sprites = value;
      for (const p of latest.current.here) void value.ensure(p.actor, p.look).catch(() => {});
    });
    const drawFigure = (f: Figure, t: number, force = false) => {
      if (!sprites || (!force && t - f.drawnAt < (f.motion === 'idle' ? 90 : 40))) return;
      f.drawnAt = t;
      if (!f.chair) {
        if (sprites.draw(f.canvas, f.actor, f.look, f.motion, f.locomotion.phase, false, reduced.matches, { facing: f.locomotion.facing })) {
          f.texture.needsUpdate = true;
          dirty = true;
        }
        return;
      }
      // Seated: pose the standing drawing — the body as drawn, the legs shorter.
      if (!f.standing) {
        f.standing = document.createElement('canvas');
        f.standing.width = FIGURE_W;
        f.standing.height = FIGURE_H;
      }
      const facing = f.locomotion.facing;
      if (!sprites.draw(f.standing, f.actor, f.look, 'idle', 0, false, reduced.matches, { facing }) && !force) return;
      if (!f.rows) {
        // The leg line is measured on the body alone: a headband must not lift it.
        const drawn = opaqueRows(f.standing),
          body = sprites.bodyRows(f.standing);
        f.rows = drawn && body ? { top: Math.max(drawn.top, Math.round(body.top)), bottom: drawn.bottom } : drawn;
      }
      if (!f.rows) return;
      const { top, bottom } = f.rows;
      const cut = Math.round(top + (bottom - top) * LEG_LINE);
      const c = f.canvas.getContext('2d');
      if (!c) return;
      c.clearRect(0, 0, FIGURE_W, FIGURE_H);
      c.drawImage(f.standing, 0, 0, FIGURE_W, cut + 1, 0, 0, FIGURE_W, cut + 1);
      c.drawImage(f.standing, 0, cut, FIGURE_W, bottom + 2 - cut, 0, cut, FIGURE_W, (bottom + 2 - cut) * LEG_SQUASH);
      f.texture.needsUpdate = true;
      // The hips (the cut line) rest on the seat.
      f.lift = SEAT_HEIGHT + 0.015 - rowHeight(cut);
      dirty = true;
    };
    /** A shop's café chair someone standing at `p` sits on (standing there is sitting). */
    const cafeChair = (p: ScenePoint): (Chair & { at: ScenePoint }) | null => {
      const seat = shopSeatAt(p, area);
      return seat ? { x: seat.x, z: seat.z, face: seat.face, at: seatPoint(seat) } : null;
    };
    // The seated figure stands a little in front of its chair's middle (toward
    // the camera), so the backrest stays behind and the table in front.
    const toCamera = { x: 0, z: 0.1 };
    const placeFigure = (f: Figure) => {
      if (f.chair) {
        f.mesh.position.set(f.chair.x + toCamera.x, f.lift, f.chair.z + toCamera.z);
        f.shadow.position.set(f.chair.x, 0.035, f.chair.z);
        return;
      }
      const w = interiorToWorld(f.pos);
      f.mesh.position.set(w.x, 0.03, w.z);
      f.shadow.position.set(w.x, 0.035, w.z);
    };
    /** Sit down on a chair (or stand up with null); the next draw re-poses. */
    const seatFigure = (f: Figure, chair: Chair | null) => {
      const same = f.chair && chair && f.chair.x === chair.x && f.chair.z === chair.z;
      if (same || (!f.chair && !chair)) return false;
      f.chair = chair ? { x: chair.x, z: chair.z, face: chair.face } : null;
      f.lift = chair ? f.lift : 0;
      if (chair) {
        // Face the table's side of the screen (front-on for the far seats).
        const toward = floorToScreenX(Math.sin(chair.face), Math.cos(chair.face));
        f.locomotion = { ...f.locomotion, facing: Math.abs(toward) < 0.3 ? f.locomotion.facing : toward > 0 ? 1 : -1 };
        f.motion = 'idle';
      }
      f.drawnAt = -1000;
      return true;
    };
    void spritesJob.then(
      () => {
        if (!disposed && !contextFailed) setState('ready');
      },
      () => {
        if (!disposed) setState('ready');
      },
    );

    // ---------------------------------------------------------- pointer
    const raycaster = new THREE.Raycaster();
    const pointer = new THREE.Vector2();
    const floor = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const hitPoint = new THREE.Vector3();
    const marker = new THREE.Mesh(
      new THREE.RingGeometry(0.16, 0.22, 32),
      new THREE.MeshBasicMaterial({ color: '#fff4cf', transparent: true, opacity: 0.92, depthWrite: false, side: THREE.DoubleSide }),
    );
    marker.rotation.x = -Math.PI / 2;
    marker.visible = false;
    scene.add(marker);
    const pointAt = (event: PointerEvent): { table: GameKind | null; door: boolean; lender: boolean; banker: boolean; stylist: boolean; floor: ScenePoint | null } => {
      const rect = canvas.getBoundingClientRect();
      pointer.set(((event.clientX - rect.left) / rect.width) * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1);
      raycaster.setFromCamera(pointer, camera);
      const hit = raycaster.intersectObjects([...studio.hits(), ...(lender?.hits() ?? []), ...(banker?.hits() ?? []), ...(stylist?.hits() ?? [])], false)[0];
      const table = (hit?.object.userData.game as GameKind | undefined) ?? null;
      const onFloor = raycaster.ray.intersectPlane(floor, hitPoint);
      return { table, door: !!hit?.object.userData.door, lender: hit?.object.userData.npc === 'casino-lender', banker: hit?.object.userData.npc === 'bank-clerk', stylist: hit?.object.userData.npc === 'salon-stylist', floor: onFloor ? worldToInterior({ x: onFloor.x, z: onFloor.z }) : null };
    };
    const showMarker = (p: ScenePoint | null) => {
      marker.visible = !!p;
      if (p) {
        const w = interiorToWorld(p);
        marker.position.set(w.x, 0.04, w.z);
      }
      dirty = true;
    };
    const onPointerDown = (event: PointerEvent) => {
      if (event.button !== 0 || !event.isPrimary || contextFailed) return;
      host.focus({ preventScroll: true });
      if (l.locked || l.paused) return;
      const at = pointAt(event);
      const hover = at.door ? ({ kind: 'door' } as const) : at.stylist ? ({ kind: 'salon' } as const) : at.banker ? ({ kind: 'banker' } as const) : at.lender ? ({ kind: 'lender' } as const) : at.table ? ({ kind: 'table', game: at.table } as const) : at.floor ? interiorHover(at.floor, area) : null;
      if (hover?.kind === 'salon') {
        salonApproachRef.current(); showMarker(l.goal); return;
      }
      if (hover?.kind === 'banker') {
        bankerApproachRef.current();
        showMarker(l.goal);
        return;
      }
      if (hover?.kind === 'lender') {
        lenderApproachRef.current();
        showMarker(l.goal);
        return;
      }
      if (hover?.kind === 'table') {
        approachRef.current(hover.game);
        showMarker(l.goal);
        return;
      }
      if (hover?.kind === 'lighthouse' && at.floor && isLighthouseArea(area)) {
        const spot = lighthouseHover(at.floor, area);
        if (spot) {
          l.held.clear();
          l.approach = null;
          walkToRef.current(spot.go);
          l.touch = spot.touch;
          showMarker(l.goal);
          return;
        }
      }
      if (!at.floor && hover?.kind !== 'door') return;
      if (at.floor && hover?.kind !== 'door' && (at.floor.y < 36 || at.floor.x < 8 || at.floor.x > 92 || at.floor.y > 96)) return;
      l.held.clear();
      l.approach = null;
      walkToRef.current(
        hover?.kind === 'door'
          ? { x: INTERIOR_DOOR.x + 1, y: INTERIOR_DOOR.y }
          : hover?.kind === 'host'
            ? { ...TAVERN_BAR_FRONT }
            : { x: Math.max(15, Math.min(85, at.floor!.x)), y: Math.max(42, Math.min(88, at.floor!.y)) },
        hover?.kind === 'door',
      );
      showMarker(l.goal);
    };
    let hoverKind = '';
    const onPointerMove = (event: PointerEvent) => {
      if (contextFailed) return;
      const at = pointAt(event);
      const kind = at.door ? 'door' : at.stylist ? 'salon' : at.banker ? 'banker' : at.lender ? 'lender' : at.table ? 'table' : at.floor ? (interiorHover(at.floor, area)?.kind ?? '') : '';
      if (kind !== hoverKind) host.dataset.hover = hoverKind = kind;
    };
    canvas.addEventListener('pointerdown', onPointerDown);
    canvas.addEventListener('pointermove', onPointerMove);

    // ---------------------------------------------------------- keys
    const keydown = (event: KeyboardEvent) => {
      // Heard on window, so WASD keeps working after a dialog closes.
      const at = sceneKeyTarget(event, host);
      if (!at || event.altKey || event.ctrlKey || event.metaKey) return;
      if (l.paused) return;
      if (event.key === 'Shift') l.shift = true;
      const bound = boundAction(event);
      if (bound === 'action' || (event.key === 'Enter' && at === 'scene')) {
        if (latest.current.sheetOpen) return;
        if (actionRef.current && !l.locked) {
          event.preventDefault();
          runRef.current(actionRef.current);
        } else if (residentNearRef.current && !l.locked) {
          event.preventDefault();
          latest.current.onResident?.(residentNearRef.current);
        }
        return;
      }
      const dir = boundDirection(event);
      if (!dir) return;
      event.preventDefault();
      l.shift = event.shiftKey;
      if (l.locked) return;
      l.held.add(dir);
      l.target = null;
      l.approach = null;
      showMarker(null);
    };
    const keyup = (event: KeyboardEvent) => {
      const dir = boundDirection(event);
      if (dir) l.held.delete(dir);
      if (event.key === 'Shift') l.shift = false;
    };
    const release = () => {
      l.held.clear();
      l.shift = false;
    };
    const visibilityChanged = () => {
      if (document.hidden) release();
    };
    const pause = (e: Event) => {
      l.paused = !!(e as CustomEvent<boolean>).detail;
      if (l.paused) {
        release();
        l.target = null;
        l.goal = null;
        l.route = [];
        l.approach = null;
        showMarker(null);
      }
    };
    window.addEventListener('keydown', keydown);
    window.addEventListener('keyup', keyup);
    window.addEventListener('blur', release);
    window.addEventListener('bumtadew:pause', pause);
    document.addEventListener('visibilitychange', visibilityChanged);
    // The game put me somewhere (a seat, beside a table after a game): the
    // server echo can lag behind my own moves, so it tells me directly.
    const place = (e: Event) => {
      const p = (e as CustomEvent<ScenePoint>).detail;
      if (!p || !Number.isFinite(p.x) || !Number.isFinite(p.y)) return;
      l.point = { x: p.x, y: p.y };
      l.lastSent = { ...l.point };
      l.adopted = true;
      l.target = null;
      l.approach = null;
      showMarker(null);
    };
    window.addEventListener(INTERIOR_PLACE_EVENT, place);
    const guide = (event: Event) => {
      const point = (event as CustomEvent<ScenePoint>).detail;
      if (l.locked || l.paused || !point || !Number.isFinite(point.x) || !Number.isFinite(point.y)) return;
      walkToRef.current(point);
    };
    window.addEventListener(INTERIOR_GO_EVENT, guide);

    const contextLost = (event: Event) => {
      event.preventDefault();
      if (disposed) return;
      contextFailed = true;
      cancelAnimationFrame(frame);
      setState('unavailable');
    };
    const contextRestored = () => {
      if (disposed) return;
      contextFailed = false;
      renderer.shadowMap.needsUpdate = true;
      mine.drawnAt = -1000;
      setState('ready');
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(animate);
    };
    canvas.addEventListener('webglcontextlost', contextLost);
    canvas.addEventListener('webglcontextrestored', contextRestored);

    const resize = () => {
      const width = host.clientWidth,
        height = host.clientHeight;
      if (!width || !height) return;
      frameCamera(width / height, height);
      follow(l.point, true);
      renderer.setSize(width, height, false);
      dirty = true;
    };
    const resizeObserver = new ResizeObserver(resize);
    resizeObserver.observe(host);
    // 설정 → 그래픽: pixel ratio, shadows and lamps follow the preset live.
    const applyQuality = () => {
      const q = qualityProfile(getSettings().quality);
      const ratio = Math.min(window.devicePixelRatio || 1, q.pixelRatio);
      if (renderer.getPixelRatio() !== ratio) renderer.setPixelRatio(ratio);
      if (renderer.shadowMap.enabled !== q.shadows) {
        renderer.shadowMap.enabled = q.shadows;
        scene.traverse((object) => {
          const material = (object as THREE.Mesh).material;
          for (const m of Array.isArray(material) ? material : material ? [material] : []) m.needsUpdate = true;
        });
      }
      studio.setLights(q.effects);
      renderer.shadowMap.needsUpdate = true;
      resize();
    };
    applyQuality();
    const offSettings = onSettingsChange(applyQuality);
    const visibilityObserver = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (!visible) release();
      else dirty = true;
    });
    visibilityObserver.observe(host);

    // ---------------------------------------------------------- loop
    const label = new THREE.Vector3();
    const project = (id: string, x: number, y: number, z: number, w: number, h: number, below = false) => {
      const el = labelsRef.current.get(id);
      if (!el) return;
      label.set(x, y, z).project(camera);
      el.style.transform = `translate(${((label.x + 1) / 2) * w}px, ${((1 - label.y) / 2) * h}px) translate(-50%, ${below ? '0' : '-100%'})`;
    };
    const projectLabels = () => {
      const w = host.clientWidth,
        h = host.clientHeight;
      // Over the head: a seated figure's tag drops with it.
      const tag = (id: string, f: Figure) => {
        const p = f.chair ? { x: f.mesh.position.x, z: f.mesh.position.z } : interiorToWorld(f.pos);
        const over = HEAD_Y + 0.12;
        project(id, p.x, over + (f.chair ? f.lift - 0.03 : 0), p.z, w, h);
      };
      tag('self', mine);
      for (const [id, f] of others) tag(id, f);
      if (lender) project('casino-lender', lender.at.x, HEAD_Y + 0.12, lender.at.z, w, h);
      if (banker) project('bank-clerk', banker.at.x, HEAD_Y + 0.12, banker.at.z, w, h);
      if (stylist) project('salon-stylist', stylist.at.x, HEAD_Y + 0.12, stylist.at.z, w, h);
      for (const t of latest.current.tables) {
        // The table's sign hangs from its front edge; the host tag is over the host.
        project('table-' + t.game, t.center.x, TABLE_HEIGHT * 0.55, t.center.z + t.rz + 0.05, w, h, true);
        const stand = hosts.standAt(t.game);
        if (stand) project('host-' + t.game, stand.x, HEAD_Y * RESIDENT_SCALE + 0.12, stand.z, w, h);
        // The host's tag goes with her (one figure per host, see hosts.update).
        const tagEl = labelsRef.current.get('host-' + t.game);
        if (tagEl) tagEl.style.visibility = stand ? '' : 'hidden';
      }
    };
    let previous = performance.now(),
      lastTick = 0,
      lastRender = -100,
      lastData = -100,
      lastSend = 0,
      lastDuty = -2000,
      wasMoving = false;
    const duty = new Map<NpcId, boolean>();
    const animate = (t: number) => {
      if (disposed) return;
      frame = requestAnimationFrame(animate);
      // 프레임 제한 (설정 → 그래픽).
      const cap = getSettings().fpsCap;
      if (cap && t - lastTick < 1000 / cap - 2) return;
      lastTick = t;
      const dt = walkFrameSeconds(t, previous);
      previous = t;
      if (!visible || document.hidden || !host.clientWidth) return;
      const current = latest.current;
      if ((l.locked || l.paused) && marker.visible) showMarker(null);
      // Me: keys first, then a clicked destination.
      const keyed = screenToFloor(
        Number(l.held.has('right')) - Number(l.held.has('left')),
        Number(l.held.has('down')) - Number(l.held.has('up')),
      );
      let dx = keyed.x,
        dy = keyed.y;
      if (l.locked || l.paused) dx = dy = 0;
      const running = l.shift;
      const speed = WALK_SPEED * (running ? RUN_SPEED_MULTIPLIER : 1) * dt;
      if (Math.abs(dx) > 1e-6 || Math.abs(dy) > 1e-6) {
        l.target = null;
        l.approach = null;
        l.exitIntent = false;
        // Walking on into the door (left wall) takes it, like 나가기.
        if (nearDoor(l.point, area) && l.point.x <= INTERIOR_DOOR.x + 4 && dx / Math.hypot(dx, dy) < -0.6 && doors.current.ready())
          queueMicrotask(() => runRef.current({ kind: 'door' }));
        // 범마을 등대: walking on into the stairwell takes the stair.
        if (isLighthouseArea(area) && doors.current.ready() && walksIntoStair(l.point, { x: dx, y: dy }))
          queueMicrotask(() => runRef.current({ kind: 'lighthouse', touch: { kind: 'stair', to: area === 'lighthouse' ? 'lighthouseTop' : 'lighthouse' } }));
      } else if (l.target && !l.locked && !l.paused) {
        dx = l.target.x - l.point.x;
        dy = l.target.y - l.point.y;
      }
      const length = Math.hypot(dx, dy);
      const before = l.point;
      if (l.target && !l.locked && !l.paused) {
        const next = advanceWalkRoute(
          { x: before.x, z: before.y },
          [l.target, ...l.route].map((p) => ({ x: p.x, z: p.y })), speed,
          (p, dx, dz) => { const q = interiorStep({ x: p.x, y: p.z }, dx, dz, area); return { x: q.x, z: q.y }; },
        );
        l.point = { x: next.point.x, y: next.point.z };
        l.route = next.route.map((p) => ({ x: p.x, y: p.z }));
        l.target = l.route.shift() ?? null;
        if (!l.target) showMarker(null);
      } else if (length > 0 && dt > 0) {
        const step = speed;
        const next = interiorStep(before, (dx / length) * step, (dy / length) * step, area);
        if (Math.hypot(next.x - before.x, next.y - before.y) < 0.005 && l.target) {
          l.target = null;
          l.route = [];
          showMarker(null);
        }
        l.point = next;
      }
      const moved = Math.hypot(l.point.x - before.x, l.point.y - before.y);
      l.moving = moved > 0.005;
      if (l.moving) loungeAudio.footstep(running, INTERIOR_SURFACE);
      const loco = advanceLocomotion(mine.locomotion, { distance: moved, horizontal: floorToScreenX(l.point.x - before.x, l.point.y - before.y) }, running ? 'run' : 'walk', WALK_SPEED);
      const changed = loco.motion !== mine.motion || loco.state.facing !== mine.locomotion.facing;
      mine.locomotion = loco.state;
      mine.motion = loco.motion;
      mine.pos = l.point;
      const m = current.meHere ?? current.me;
      if (m.actor !== mine.actor || m.look !== mine.look) {
        mine.actor = m.actor;
        mine.look = m.look;
        mine.drawnAt = -1000;
        mine.rows = null;
      }
      // Sitting at a table: on my chair once the game has put me at my seat.
      const myChair = current.seatedChair.get(current.self) ?? cafeChair(l.point);
      if (seatFigure(mine, myChair && Math.hypot(myChair.at.x - l.point.x, myChair.at.y - l.point.y) < 0.6 ? myChair : null))
        dirty = true;
      placeFigure(mine);
      drawFigure(mine, t, changed);
      if (follow(l.point, false, dt)) dirty = true;
      // Tell the server where I am (throttled, and once more when I stop) —
      // only once it has me in this place, so a move never lands in the village.
      if (current.meHere && ((l.moving && t - lastSend > 150) || (!l.moving && wasMoving))) {
        const sent = l.lastSent;
        // The stop goes out even on the last sample's spot (friends stop playing there).
        if (!sent || Math.hypot(sent.x - l.point.x, sent.y - l.point.y) > 0.05 || !l.moving) {
          current.onMove(l.point.x, l.point.y, !l.moving);
          l.lastSent = { ...l.point };
          lastSend = t;
        }
      }
      wasMoving = l.moving;
      if (!l.target && l.approach) {
        const game = l.approach;
        l.approach = null;
        const a = interiorAction(l.point, area);
        if (a?.kind === 'table' && a.game === game) current.onTable(game);
      }
      // 범마을 등대: a clicked stair, desk, lamp or rail runs once I get there.
      if (!l.target && l.touch) {
        const want = l.touch;
        l.touch = null;
        const a = interiorAction(l.point, area);
        if (a?.kind === 'lighthouse' && a.touch.kind === want.kind) queueMicrotask(() => runRef.current(a));
      }
      // Friends glide to their latest spot (seated ones to their seat).
      const wanted = current.here.filter((p) => p.id !== current.self);
      for (const [id, f] of others)
        if (!wanted.some((p) => p.id === id)) {
          dropFigure(f);
          others.delete(id);
          labelsRef.current.get(id)?.style.setProperty('transform', 'translate(-9999px, 0)');
          dirty = true;
        }
      for (const p of wanted) {
        const goal = current.seatedPoint.get(p.id) ?? { x: p.x, y: p.y };
        let f = others.get(p.id);
        if (!f) {
          f = makeFigure(p.actor, p.look, goal);
          others.set(p.id, f);
          void sprites?.ensure(p.actor, p.look).catch(() => {});
          dirty = true;
        }
        if (f.look !== p.look) {
          f.look = p.look;
          f.drawnAt = -1000;
          f.rows = null;
        }
        const gx = goal.x - f.pos.x,
          gy = goal.y - f.pos.y,
          d = Math.hypot(gx, gy);
        let step = 0;
        let fl;
        if (current.seatedPoint.has(p.id)) {
          // Walking to a seat: glide there (the seat is not a sample of theirs).
          if (d > 30) f.pos = { ...goal };
          else if (d > 0.1) {
            step = Math.min(d, (d > 8 ? WALK_SPEED * RUN_SPEED_MULTIPLIER : WALK_SPEED) * dt);
            f.pos = { x: f.pos.x + (gx / d) * step, y: f.pos.y + (gy / d) * step };
          }
          fl = advanceLocomotion(f.locomotion, { distance: step, horizontal: floorToScreenX(gx, gy) }, d > 8 ? 'run' : 'walk', WALK_SPEED);
          f.play = undefined;
        } else {
          // Played back a little behind now between their own samples (lounge-friend-motion.ts).
          f.play ??= newFriendPlay({ snap: 30, walkSpeed: WALK_SPEED });
          const pf = playFriend(f.play, p.id, { area: p.area ?? 'village', home: p.home }, (q) => ({ x: q.x, z: q.y }), goal, t);
          step = Math.hypot(pf.x - f.pos.x, pf.z - f.pos.y);
          f.pos = { x: pf.x, y: pf.z };
          const mode = motionOf(pf.speed, f.motion, WALK_SPEED);
          fl = advanceLocomotion(f.locomotion, { distance: mode === 'idle' ? 0 : pf.speed * dt, horizontal: floorToScreenX(pf.vx, pf.vz) }, mode === 'idle' ? 'walk' : mode, WALK_SPEED);
        }
        const fc = fl.motion !== f.motion || fl.state.facing !== f.locomotion.facing;
        f.locomotion = fl.state;
        f.motion = fl.motion;
        // Arrived at a seat: sit on its chair.
        const chair = current.seatedChair.get(p.id) ?? cafeChair(goal);
        if (seatFigure(f, chair && Math.hypot(goal.x - f.pos.x, goal.y - f.pos.y) <= 0.1 ? chair : null)) dirty = true;
        placeFigure(f);
        drawFigure(f, t, fc);
        if (step) dirty = true;
      }
      for (const table of current.tables) hostTables.set(table.game, { phase: table.state.phase, seats: table.seats.length });
      if (t - lastDuty > 1000) {
        lastDuty = t;
        const at = Date.now() + clockRef.current;
        for (const id of ROAMING_POSTS) duty.set(id, onDuty(id, at));
        if (lender?.setPresent(duty.get('rose') !== false)) dirty = true;
      }
      if (hosts.update(t, hostTables, reduced.matches, (id) => duty.get(id) !== false)) dirty = true;
      if (t - lastData > 150) {
        // A café chair a friend or a resident is on is not offered.
        const next = interiorAction(
          l.point,
          area,
          isShopArea(area) ? [...[...others.values()].map((f) => f.pos), ...(residents?.positions() ?? []).map((r) => worldToInterior(r))] : [],
        );
        const prev = actionRef.current;
        // A visiting resident within reach (only when nothing else is here to do).
        if (residents) {
          const me = interiorToWorld(l.point);
          let near: NpcId | null = null,
            best = RESIDENT_TALK_REACH;
          if (!next)
            for (const r of residents.positions()) {
              const d = Math.hypot(r.x - me.x, r.z - me.z);
              if (d < best) {
                best = d;
                near = r.id;
              }
            }
          if (near !== residentNearRef.current) {
            residentNearRef.current = near;
            setResidentNear(near);
          }
        }
        if (
          next?.kind !== prev?.kind ||
          (next?.kind === 'table' && prev?.kind === 'table' && next.game !== prev.game) ||
          (next?.kind === 'seat' && prev?.kind === 'seat' && next.seat !== prev.seat) ||
          (next?.kind === 'lighthouse' && prev?.kind === 'lighthouse' && next.touch.kind !== prev.touch.kind)
        ) {
          actionRef.current = next;
          setAction(next);
          if (next?.kind === 'door') current.onNearDoor?.();
        }
        // A click on the door walked me here: out I go.
        if (l.exitIntent && next?.kind === 'door' && !l.target && doors.current.ready()) {
          l.exitIntent = false;
          queueMicrotask(() => runRef.current(next));
        }
        // Seat chairs and rings follow who sits where.
        for (const table of current.tables) {
          const seats: SeatShow[] = table.seats.map((s) => ({
            world: s.world,
            state: !s.who
              ? 'empty'
              : s.who === current.self
                ? 'me'
                : current.here.some((p) => p.id === s.who)
                  ? 'taken'
                  : 'away',
          }));
          if (studio.setSeats(table.game, seats)) {
            renderer.shadowMap.needsUpdate = true;
            dirty = true;
          }
        }
        host.dataset.action = next ? (next.kind === 'table' ? 'table:' + next.game : next.kind) : '';
        host.dataset.avatarX = l.point.x.toFixed(2);
        host.dataset.avatarY = l.point.y.toFixed(2);
        host.dataset.walking = String(l.moving);
        host.dataset.paused = String(l.paused || current.sheetOpen);
        host.dataset.others = String(others.size);
        // Cost of the last frame, for the UI harness (games audit).
        host.dataset.drawCalls = String(renderer.info.render.calls);
        host.dataset.triangles = String(renderer.info.render.triangles);
        host.dataset.nearLender = String(nearCasinoLender(l.point, area));
        host.dataset.nearBanker = String(nearBanker(l.point, area));
        if (area === 'bank') host.dataset.bankModels = String(studio.bankModels());
        host.dataset.nearSalon = String(nearSalon(l.point, area));
        if (area === 'salon') host.dataset.salonModels = String(studio.salonModels());
        if (isLighthouseArea(area)) {
          host.dataset.lighthouseModels = studio.lighthouseModels();
          host.dataset.lampLit = String(studio.lampLit());
          host.dataset.touch = next?.kind === 'lighthouse' ? next.touch.kind : '';
        }
        if (isShopArea(area)) {
          host.dataset.shopModels = studio.shopModels();
          host.dataset.nearCounter = String(nearShopCounter(l.point, area));
          host.dataset.cafeSeat = shopSeatAt(l.point, area)?.id ?? '';
          const ids = residents ? residents.positions().map((r) => r.id) : [];
          host.dataset.residents = ids.join(',');
          const shopDef = SHOP_INTERIORS[area];
          const staff = [shopDef.owner, shopDef.helper].filter((id) => id && ids.includes(id)).join(',');
          if (staff !== staffRef.current) {
            staffRef.current = staff;
            setStaffHere(staff);
          }
        }
        lastData = t;
      }
      // kArchive furniture arriving, or the VIP project finishing.
      studio.tick(t / 1000);
      // 범마을 등대's lamp: lit through the game night, turning with the harbor's beam.
      if (studio.animate(Date.now() + clockRef.current)) dirty = true;
      if (studio.refresh(vipRef.current, propsRef.current)) {
        renderer.shadowMap.needsUpdate = true;
        dirty = true;
      }
      if (residents) {
        const at = Date.now() + clockRef.current;
        const people = [
          { id: 'self', name: ACTORS[latest.current.me.actor] ?? '', ...interiorToWorld(l.point) },
          ...[...others.entries()].map(([id, f]) => ({ id, name: '', ...interiorToWorld(f.pos) })),
        ];
        const shopRoom = isShopArea(area) ? area : null;
        // 주민 동행: a resident walking with a friend waits outside, not at their spot in here.
        const walking = companionNpcs(at);
        const frames = residentFrames(npcsIn(shopRoom ?? 'tavern', at).filter((s) => !walking.has(s.id)), people, at, {
          rain: false,
          night: !shopRoom,
          memory: residentMemory,
          canStand: (p) =>
            shopRoom ? shopCanWalk(worldToInterior(p), shopRoom, SHOP_STAFF_RADIUS, true) : interiorCanWalk(worldToInterior(p), 'tavern'),
        });
        if (residents.update(frames, t, dt, camera)) dirty = true;
      }
      if (postBubbles) {
        const at = Date.now() + clockRef.current;
        const people = [
          { id: 'self', name: ACTORS[latest.current.me.actor] ?? '', ...interiorToWorld(l.point) },
          ...[...others.entries()].map(([id, f]) => ({ id, name: '', ...interiorToWorld(f.pos) })),
        ];
        postBubbles.update(residentFrames(posts.filter((p) => duty.get(p.id) !== false), people, at, { rain: false, night: false, memory: postMemory, social: false }));
      }
      if (l.moving || dirty || t - lastRender > 120) {
        renderer.render(scene, camera);
        projectLabels();
        residents?.project(camera, host.clientWidth, host.clientHeight);
        postBubbles?.project(camera, host.clientWidth, host.clientHeight);
        lastRender = t;
        dirty = false;
      }
    };
    frame = requestAnimationFrame(animate);
    return () => {
      disposed = true;
      cancelAnimationFrame(frame);
      release();
      resizeObserver.disconnect();
      visibilityObserver.disconnect();
      offSettings();
      canvas.removeEventListener('pointerdown', onPointerDown);
      canvas.removeEventListener('pointermove', onPointerMove);
      canvas.removeEventListener('webglcontextlost', contextLost);
      canvas.removeEventListener('webglcontextrestored', contextRestored);
      window.removeEventListener('keydown', keydown);
      window.removeEventListener('keyup', keyup);
      window.removeEventListener('blur', release);
      window.removeEventListener('bumtadew:pause', pause);
      window.removeEventListener(INTERIOR_PLACE_EVENT, place);
      window.removeEventListener(INTERIOR_GO_EVENT, guide);
      document.removeEventListener('visibilitychange', visibilityChanged);
      dropFigure(mine);
      for (const f of others.values()) dropFigure(f);
      others.clear();
      residents?.dispose();
      postBubbles?.dispose();
      hosts.dispose();
      lender?.dispose();
      banker?.dispose();
      stylist?.dispose();
      figureGeometry.dispose();
      shadowGeometry.dispose();
      shadowMaterial.dispose();
      shadowTexture.dispose();
      marker.geometry.dispose();
      (marker.material as THREE.Material).dispose();
      studio.dispose();
      renderer.dispose();
      renderer.forceContextLoss();
      canvas.remove();
    };
    // The scene is rebuilt only for another place or a retry.
  }, [area, attempt]);

  const placeName = VENUES[area].name;
  const shop = isShopArea(area) ? SHOP_INTERIORS[area] : null;
  /** Talking to the shop's staff across the counter (they stand behind it, out of the walk reach). */
  const staffIds = staffHere ? (staffHere.split(',') as NpcId[]) : [];
  const approachCounter = () => {
    const l = live.current;
    if (!shop || l.locked || l.paused || latest.current.sheetOpen) return;
    l.held.clear();
    l.approach = null;
    walkToRef.current({ ...shop.front });
    hostRef.current?.focus({ preventScroll: true });
  };
  /** 범마을 등대: walk to the stair, the desk, the lamp or the rail; its action runs on arrival. */
  const lighthouse = isLighthouseArea(area) ? area : null;
  const approachTouch = (touch: LighthouseTouch, go: ScenePoint) => {
    const l = live.current;
    if (!lighthouse || l.locked || l.paused || latest.current.sheetOpen) return;
    l.held.clear();
    l.approach = null;
    walkToRef.current({ ...go });
    l.touch = touch;
    hostRef.current?.focus({ preventScroll: true });
  };
  const lampLit = lighthouseLampLit(dutyAt);
  const touchLabel = (t: LighthouseTouch) =>
    t.kind === 'stair'
      ? t.to === 'lighthouseTop'
        ? '계단으로 꼭대기에 올라가기'
        : '계단으로 1층에 내려가기'
      : t.kind === 'logbook'
        ? '등대 일지 읽기'
        : t.kind === 'lamp'
          ? '큰 등불 살펴보기'
          : '바다 바라보기';
  const others = here.filter((p) => p.id !== self);
  const myPlayer = meHere;
  const actionState = action?.kind === 'table' ? tableState(view, action.game) : null;
  const actionKind = actionState ? tableAction(actionState) : null;
  return (
    <div
      ref={hostRef}
      className={`ih-scene ih-${area}`}
      tabIndex={0}
      role="application"
      aria-label={`${placeName} 안. 바닥을 클릭하거나 방향키와 ${[keys.up, keys.left, keys.down, keys.right].map(keyLabel).join('')}로 걸어요. ${lighthouse ? `계단 앞에서 ${keyLabel(keys.action)}를 누르거나 계단으로 걸어 들어가면 ${lighthouse === 'lighthouse' ? '꼭대기로 올라가요' : '1층으로 내려가요'}.` : area === 'bank' || area === 'salon' ? `${area === 'bank' ? BANKER_NAME : SALON_STYLIST_NAME}의 이름을 클릭하면 앞으로 걸어가고, 가까이에서 ${keyLabel(keys.action)}를 누르면 이야기해요.` : `테이블을 클릭하면 그 앞까지 걸어가고, 가까이에서 ${keyLabel(keys.action)}를 누르면 앉거나 구경해요.`} Esc로 메뉴를 열어요.`}
      data-testid="interior-3d"
      data-area={area}
      data-load-state={state}
      data-seated={seatedAt ?? ''}
    >
      <div className="ih-labels" aria-hidden="true">
        <div className="ih-residents" ref={residentLabelsRef} />
        <div
          className="ih-label ih-label-self"
          ref={(el) => {
            if (el) labelsRef.current.set('self', el);
            else labelsRef.current.delete('self');
          }}
        >
          {myPlayer && bubbleFor(myPlayer) && <span className="ih-bubble">{bubbleFor(myPlayer)}</span>}
        </div>
        {others.map((p) => {
          const text = bubbleFor(p);
          const seated = seatedPoint.has(p.id);
          return (
            <div
              key={p.id}
              className="ih-label"
              data-player={p.id}
              ref={(el) => {
                if (el) labelsRef.current.set(p.id, el);
                else labelsRef.current.delete(p.id);
              }}
            >
              {text && <span className="ih-bubble">{text}</span>}
              <span className="ih-name">
                <i className="ih-online" />
                {ACTORS[p.actor]}
                {seated && <em>앉아 있어요</em>}
              </span>
            </div>
          );
        })}
        {tables.map((t) =>
          t.host ? (
            <div
              key={'host-' + t.game}
              className={'ih-label ih-host' + (onDuty(t.host as NpcId, dutyAt) ? '' : ' away')}
              data-testid={'interior-host-' + t.game}
              ref={(el) => {
                if (el) labelsRef.current.set('host-' + t.game, el);
                else labelsRef.current.delete('host-' + t.game);
              }}
            >
              <span className="ih-name ih-host-name">
                <DealerAvatar host={t.host} mood={t.state.phase === 'playing' ? 'focus' : 'smile'} />
                {HOSTS[t.host].name}
                <em>{!onDuty(t.host as NpcId, dutyAt) ? '자동 진행' : t.host === 'lumi' ? '딜러' : t.host === 'captain' ? '주인' : '진행자'}</em>
              </span>
            </div>
          ) : null,
        )}
      </div>
      <div className="ih-signs">
        {area === 'salon' && (
          <button type="button" className="ih-label ih-lender-name" data-testid="interior-salon-service"
            onClick={approachSalon} aria-label={`${SALON_STYLIST_NAME} · 미용실 원장에게 걸어가기`}
            ref={(el) => {
              if (el) labelsRef.current.set('salon-stylist', el);
              else labelsRef.current.delete('salon-stylist');
            }}>
            <strong>{SALON_STYLIST_NAME}</strong><span>미용실 원장</span>
          </button>
        )}
        {area === 'bank' && (
          <button type="button" className="ih-label ih-lender-name" data-testid="interior-banker-name"
            onClick={approachBanker} aria-label={`${BANKER_NAME} · 은행 창구로 걸어가기`}
            ref={(el) => {
              if (el) labelsRef.current.set('bank-clerk', el);
              else labelsRef.current.delete('bank-clerk');
            }}>
            <strong>{BANKER_NAME}</strong><span>은행원</span>
          </button>
        )}
        {area === 'casino' && (
          <button
            type="button"
            className="ih-label ih-lender-name"
            data-testid="interior-lender-name"
            onClick={approachLender}
            aria-label={`${LENDER_NAME} · 대출 상담 구역으로 걸어가기`}
            ref={(el) => {
              if (el) labelsRef.current.set('casino-lender', el);
              else labelsRef.current.delete('casino-lender');
            }}
          >
            <strong>{LENDER_NAME}</strong><span>{onDuty('rose', dutyAt) ? '대출 상담' : '자리 비움 · 창구 장부 운영 중'}</span>
          </button>
        )}
        {tables.map((t) => (
          <TableSign
            key={t.game}
            game={t.game}
            state={t.state}
            view={view}
            near={action?.kind === 'table' && action.game === t.game}
            onApproach={() => approach(t.game)}
            refFn={(el) => {
              if (el) labelsRef.current.set('table-' + t.game, el);
              else labelsRef.current.delete('table-' + t.game);
            }}
          />
        ))}
      </div>
      <nav className="ih-tables" aria-label={`${placeName} ${area === 'bank' || area === 'salon' || shop || lighthouse ? '이동 안내' : '테이블'}`}>
        <strong>{lighthouse ? LIGHTHOUSE_NAME : placeName}</strong>
        {lighthouse && (
          <ol className="ih-floors" aria-label="등대 층" data-testid="lighthouse-floors">
            {(['lighthouseTop', 'lighthouse'] as const).map((f) => (
              <li key={f} className={f === lighthouse ? 'is-here' : ''} aria-current={f === lighthouse ? 'location' : undefined}>
                <b>{LIGHTHOUSE_FLOOR[f].short}</b>
                <span>{LIGHTHOUSE_FLOOR[f].name}</span>
                {f === lighthouse && <em>지금 여기</em>}
              </li>
            ))}
          </ol>
        )}
        {lighthouse === 'lighthouse' && (
          <button type="button" data-testid="lighthouse-logbook-route" onClick={() => approachTouch({ kind: 'logbook' }, LOGBOOK_FRONT)}>
            <span>등대 일지</span>
            <small>오늘의 바다 기록 · 걸어가기</small>
          </button>
        )}
        {lighthouse === 'lighthouseTop' && (
          <>
            <button type="button" data-testid="lighthouse-lamp-route" onClick={() => approachTouch({ kind: 'lamp' }, LAMP_FRONT)}>
              <span>큰 등불</span>
              <small>{lampLit ? '불이 켜져 있어요' : '18시에 켜져요'} · 걸어가기</small>
            </button>
            <button type="button" data-testid="lighthouse-view-route" onClick={() => approachTouch({ kind: 'seaView' }, BALCONY_FRONT)}>
              <span>바다 바라보기</span>
              <small>난간으로 걸어가기</small>
            </button>
          </>
        )}
        {lighthouse && (
          <button
            type="button"
            data-testid="lighthouse-stair-route"
            onClick={() => approachTouch({ kind: 'stair', to: lighthouse === 'lighthouse' ? 'lighthouseTop' : 'lighthouse' }, STAIR_FRONT)}
          >
            <span>나선 계단</span>
            <small>{lighthouse === 'lighthouse' ? '꼭대기로 올라가기' : '1층으로 내려가기'}</small>
          </button>
        )}
        {tables.map((t) => (
          <button
            type="button"
            key={t.game}
            data-testid={'interior-table-' + t.game}
            className={`is-${t.state.phase}${t.state.called || t.state.fill ? ' is-called' : ''}`}
            onClick={() => approach(t.game)}
            aria-label={`${tableLabel(t.state).text} · 클릭하면 테이블로 걸어가요`}
          >
            <span>{GAME_INFO[t.game].name}</span>
            <small>{tableLabel(t.state).status}</small>
          </button>
        ))}
        {area === 'casino' && (
          <button type="button" data-testid="interior-lender-route" onClick={approachLender}>
            <span>{LENDER_NAME}</span><small>대출 상담 · 걸어가기</small>
          </button>
        )}
        {area === 'bank' && (
          <button type="button" data-testid="interior-banker-route" onClick={approachBanker}>
            <span>{BANKER_NAME}</span><small>은행 창구 · 걸어가기</small>
          </button>
        )}
        {area === 'salon' && (
          <button type="button" data-testid="interior-salon-route" onClick={approachSalon}>
            <span>{SALON_STYLIST_NAME}</span><small>미용실 원장 · 걸어가기</small>
          </button>
        )}
        {shop && (
          <button type="button" data-testid="interior-counter-route" onClick={approachCounter}>
            <span>{shop.short} {shop.owner ? (shop.deskWord ?? '계산대') : '창구'}</span>
            <small>{shop.owner && staffIds.includes(shop.owner) ? `${NPCS[shop.owner].name} · 걸어가기` : '걸어가기'}</small>
          </button>
        )}
        {shop &&
          staffIds.map((id) => (
            <button type="button" key={id} data-testid={`interior-talk-${id}`} onClick={() => onResident?.(id)}>
              <span>{NPCS[id].name}</span>
              <small>{id === shop.owner ? (shop.ownerWord ?? '주인') : '일손'} · 말 걸기</small>
            </button>
          ))}
      </nav>
      {state === 'loading' && (
        <output className="ih-loading">
          <LoaderCircle size={19} />
          {placeName}에 불을 켜는 중…
        </output>
      )}
      {state === 'unavailable' && (
        <div className="ih-fallback" aria-live="polite">
          <strong>입체 화면 연결이 잠시 끊겼어요</strong>
          <p>다시 시도하면 {josa(placeName, '으로/로')} 돌아가요. 간단한 화면으로 볼 수도 있어요.</p>
          <div>
            <button
              type="button"
              onClick={() => {
                setState('loading');
                setAttempt((n) => n + 1);
              }}
            >
              <RotateCcw size={16} /> 다시 시도
            </button>
            <button type="button" onClick={onUnavailable}>
              간단한 화면으로 보기
            </button>
          </div>
        </div>
      )}
      {!seatedAt && !sheetOpen && state !== 'unavailable' && action && (
        <ActionButton
          className="ih-action"
          kind={
            action.kind === 'door'
              ? 'exit'
              : action.kind === 'lighthouse'
                ? action.touch.kind === 'stair'
                  ? 'enter'
                  : action.touch.kind === 'logbook'
                    ? 'board'
                    : 'look'
              : action.kind === 'seat'
                ? 'sit'
                : action.kind === 'stand'
                  ? 'stand'
                  : action.kind === 'host' || action.kind === 'lender' || action.kind === 'banker' || action.kind === 'salon' || action.kind === 'counter'
                    ? 'talk'
                    : actionKind
          }
          label={
            action.kind === 'door'
              ? `${josa(shop ? DISTRICTS[shop.district].name : lighthouse ? DISTRICTS.harbor.name : NAMES.village, '으로/로')} 나가기`
              : action.kind === 'lighthouse'
                ? touchLabel(action.touch)
              : action.kind === 'counter' && shop
                ? `${shop.short} 이용하기`
                : action.kind === 'seat'
                  ? '의자에 앉기'
                  : action.kind === 'stand'
                    ? '일어나기'
              : action.kind === 'host'
                ? '샹크스와 이야기 · 주점 꾸미기'
                : action.kind === 'lender'
                  ? `${LENDER_NAME}와 대출 상담`
                  : action.kind === 'banker'
                    ? `${BANKER_NAME}와 은행 업무`
                    : action.kind === 'salon'
                      ? `${SALON_STYLIST_NAME}과 이야기 · 스타일 바꾸기`
                : action.kind === 'table'
                  ? `${GAME_INFO[action.game].name} ${TABLE_ACTION_LABEL[actionKind!]}`
                  : ''
          }
          detail={
            actionState
              ? tableLabel(actionState).text
              : action.kind === 'lighthouse' && action.touch.kind === 'lamp'
                ? lampLit ? '불이 켜져 있어요' : '해 질 녘에 켜져요'
              : action.kind === 'counter' && shop
                ? shop.owner && staffIds.includes(shop.owner)
                  ? `${NPCS[shop.owner].name} · ${shop.name}`
                  : shop.name
                : undefined
          }
          shortcut={keyLabel(keys.action)}
          onPress={() => runAction(action)}
        />
      )}
      {!seatedAt && !sheetOpen && state !== 'unavailable' && !action && residentNear && (
        <ActionButton
          className="ih-action"
          kind="talk"
          label={`${NPCS[residentNear].name}에게 말 걸기`}
          shortcut={keyLabel(keys.action)}
          onPress={() => onResident?.(residentNear)}
        />
      )}
      <WalkHints act={area === 'bank' || area === 'salon' ? '이야기' : shop ? '이용' : lighthouse ? '살펴보기' : '앉기'} className="ih-hint" />
    </div>
  );
}

/** A table's sign: name, status, who sits there (portraits) and the next step. */
function TableSign({
  game,
  state,
  view,
  near,
  onApproach,
  refFn,
}: {
  game: GameKind;
  state: TableState;
  view: LoungeView;
  near: boolean;
  onApproach: () => void;
  refFn: (el: HTMLButtonElement | null) => void;
}) {
  const label = tableLabel(state);
  const shown = state.phase === 'empty' ? 0 : Math.min(7, Math.max(state.required, state.occupants.length));
  return (
    <button
      type="button"
      ref={refFn}
      className={`ih-sign is-${state.phase}${state.seated || state.member ? ' is-mine' : ''}${state.called || state.fill ? ' is-called' : ''}${near ? ' is-near' : ''}`}
      data-table={game}
      data-phase={state.phase}
      onClick={onApproach}
      tabIndex={-1}
      aria-label={`${label.text} · 클릭하면 테이블로 걸어가요`}
    >
      <strong>{GAME_INFO[game].name}</strong>
      <span className="ih-sign-status">
        <i />
        {label.status}
      </span>
      {shown > 0 && (
        <span className="ih-sign-seats">
          {Array.from({ length: shown }, (_, i) => {
            const id = state.occupants[i];
            const p = id ? view.players.find((q) => q.id === id) : undefined;
            return p ? (
              <span key={p.id} className={'ih-seat' + (p.id === view.self ? ' is-me' : '')} title={p.id === view.self ? '나' : ACTORS[p.actor]}>
                <AvatarView actor={p.actor} look={p.look} portrait />
              </span>
            ) : (
              <span key={'seat-' + i} className={'ih-seat ' + (id ? 'is-away' : 'is-empty')} title={id ? '자리 비움' : '빈자리'} />
            );
          })}
        </span>
      )}
    </button>
  );
}
