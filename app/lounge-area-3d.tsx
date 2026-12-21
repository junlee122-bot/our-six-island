'use client';
/* oxlint-disable jsx-a11y/no-noninteractive-tabindex */
// 성장 P2: a walkable outdoor region (뒷산, 숲 깊은 곳) or a 광산 floor.
// The region's set comes from lounge-area-scene.ts (RegionSet); walking from
// lounge-walk-world.ts through lounge-areas.ts (regionWalk). Friends in the
// same region (and, in the mine, on the same floor) walk here too. The camera
// follows me from above like the village's. E (the action key) uses what is
// in reach: a node, a mine rock, the ladder, the lift, a gate or an exit.
import { SeaEventPod } from './lounge-offshore-pod';
import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import {
  LoaderCircle,
  Pickaxe,
} from './ui/icons';
import * as THREE from 'three';
import { loungeSprites } from './lounge-sprites';
import type { LoungePlayer } from './lounge-room';
import type { Look } from './lounge-look';
import { ACTORS } from './lounge-roster';
import { advanceLocomotion, advanceRemoteLocomotion, initialLocomotion, locomotionChanged, RUN_SPEED_MULTIPLIER, type LocomotionState } from './lounge-locomotion';
import { RemoteTrack } from './lounge-remote-track';
import { facePartner, talkStance } from './lounge-talk-stance';
import { ActionButton } from './lounge/ActionButton';
import { boundAction, boundDirection, sceneKeyTarget } from './lounge-scene-keys';
import { getSettings, onSettingsChange, qualityProfile, useSettings } from './lounge-settings';
import { keyLabel } from './lounge-keybinds';
import {
  HILL_LOG,
  MINE_LIFT,
  REGIONS,
  isDistrictArea,
  nearestExit,
  regionFromNetwork,
  regionToNetwork,
  regionWalk,
  type ExitTo,
  type OutdoorArea,
} from './lounge-areas';
import { mineFloor, LIFT_EVERY, type MineFloor } from './lounge-mine';
import { NODE_INFO, GATES, type NodeKind } from './lounge-growth-data';
import type { RegionsView } from './lounge-growth';
import type { ActionKind } from './lounge-flow';
import { RegionSet, type RegionNode } from './lounge-area-scene';
import type { WalkPoint } from './lounge-walk-world';
import './lounge-area-3d.css';
import './lounge-npc-figures.css';
import { WalkHints } from './ui/WalkHints';
import { dayLighting, dayLightingAtHour } from './lounge-village-life';
import { NPC_WALK_AREAS, npcsIn, type NpcArea } from './lounge-npc-schedule';
import { ResidentLayer } from './lounge-npc-figures';
import { newBehaviorMemory, residentFrames } from './lounge-npc-behavior';
import { companionBubbles, companionSpots, companionStep } from './lounge-companion-scene';
import { isCompanionPlace } from './lounge-npc-companion-line-types';
import { NPCS, type NpcId } from './lounge-npc-data';
import { districtProgress } from './lounge-district-models';
import { seasonOfDay, weatherOf } from './lounge-calendar';
// I2-world D1: rain, snow, leaves and petals on every outdoor map (shared with the hub).
import { WeatherParticles } from './lounge-season-world';
import { districtCounters, type DistrictCounter, type EnterArea } from './lounge-district-counters';
import { lighthouseLampLit } from './lounge-lighthouse';
import { josa } from './lounge-text';
import { RESIDENT_SCALE, VIEW_DISTANCE, VIEW_PITCH, VIEW_WALK_SPEED, VILLAGE_FIGURE_HEIGHT, advanceCameraFocus, viewHalf } from './lounge-village-camera';
import { advanceWalkRoute, walkFrameSeconds } from './lounge-walk-route';
import { TravelResolution } from './lounge-travel-resolution';
import { FrameSchedule } from './lounge-frame-schedule';
import { batchVillageScenery } from './lounge-village-static';
import { DistrictShadow, mapAntialias } from './lounge-map-render';
import { applyVillageLight, figureNearView, villageFigureTint } from './lounge-village-view';
import { FrameCost, fishingFrameDue, type FishingFramePhase } from './lounge-fishing-frames';
import { DistrictMinimap } from './lounge/DistrictMinimap';
import { loungeAudio } from './lounge-audio';
import { areaSurface } from './lounge-footsteps';
import { FootprintTrail } from './lounge-footprints';
import { ToolLayer } from './lounge-tool-layer';
import type { ToolActions } from './lounge-tool-pose';
import { LOCKED_NOTICE_MS, arrivalPoint, doorClock, inward, routeGoesThrough, walksInto } from './lounge-map-doors';
// 먼바다 낚싯배 (design-sea-fishing.md): the rails to fish from and the swell.
import { DECK_RAILS, RAIL_REACH } from './lounge-voyage-data';
import { SWELL_AMP, boatMotion } from './lounge-boat-model';
// 우리 농장 (design-our-farm.md): friends' fields and houses, what E reaches there.
import { farmReach, farmSceneState, type FarmTouch } from './lounge-farm-view';
import type { LifeView } from './lounge-life';
// 우리 농장 손맛 (D4): hoe dust, watering drops and harvest pops on my field.
import { farmField, fieldTileCenter } from './lounge-farm-layout';
import { farmViewFx, type ImpactKind } from './lounge-world-pops';
import { WorldPops, useWorldPops } from './lounge/WorldPops';
import { portalAt } from './lounge-portals';
import { addPortalStone, disposePortalStone } from './lounge-portal-3d';
// 낚시 FX7: the 여섯섬 ferry deck, the 지하호수 and the harbor's 표류물.
import { fx7Reach, fx7SceneState, isleDeck } from './lounge-fish-waters-scene';

/** How close you stand to a resident to talk (E). */
const RESIDENT_REACH = 1.9;

// 구역 공통 규격 (lounge-village-camera.ts): the hub walks and looks the same.
const WALK_SPEED = VIEW_WALK_SPEED;
const FIGURE_HEIGHT = VILLAGE_FIGURE_HEIGHT;
const FIGURE_W = 440,
  FIGURE_H = 640,
  FIGURE_BODY_H = 540;
const NODE_REACH = 1.35;
const ROCK_REACH = 1.3;
/** 우리 농장 F2: E held while walking works a new field tile at most this often. */
const FIELD_HOLD_MS = 160;
const PITCH = VIEW_PITCH;
const DAY = 86_400_000;
const kstDayOf = (now: number) => Math.floor((now + 9 * 3_600_000) / DAY);

export type AreaAction =
  | { kind: 'portal'; label: string }
  | { kind: 'node'; id: string; node: NodeKind; label: string; disabled?: boolean }
  | { kind: 'rock'; rock: number; label: string }
  | { kind: 'ladder'; label: string }
  | { kind: 'lift'; label: string }
  | { kind: 'gate'; gate: string; label: string; disabled?: boolean }
  | { kind: 'exit'; to: ExitTo; label: string; disabled?: boolean }
  /** A resident walking about here (lounge-npc-schedule.ts). */
  | { kind: 'npc'; npc: NpcId; label: string }
  /** 시장 거리's request board. */
  | { kind: 'board'; label: string }
  /** A district counter (E at the door): 농협, 잡화점, 빵집, 신문사, 우체국, 파출소, 어시장, 낚시조합, 도서관, 좌판. */
  | { kind: 'counter'; place: DistrictCounter; label: string; disabled?: boolean; enter?: EnterArea }
  /** 방파제 / 큰 선착장: the fishing engine's harbor spots (rod and crab pot); 먼바다: the boat's rails. */
  | { kind: 'fish'; spot: 'breakwater' | 'pier' | 'offshore' | 'tropic' | 'cave'; label: string }
  /** 낚시 FX7: a 표류물 on the harbor quay (the day after a storm). */
  | { kind: 'drift'; point: string; label: string }
  /** 친구에게 가기 signpost by each district's road out. */
  | { kind: 'signpost'; label: string }
  /** 우리 농장: my field, a friend's field, a house door, the bin, the mailbox, the board. */
  | { kind: 'farm'; touch: FarmTouch; label: string; act: ActionKind; disabled?: boolean };
export type { DistrictCounter } from './lounge-district-counters';

type Figure = {
  canvas: HTMLCanvasElement;
  texture: THREE.CanvasTexture;
  mesh: THREE.Mesh;
  shadow: THREE.Mesh;
  actor: number;
  look: Look;
  pos: WalkPoint;
  remote?: RemoteTrack;
  locomotion: LocomotionState;
  motion: 'idle' | 'walk' | 'run';
  drawnAt: number;
};

export type AreaSceneProps = {
  area: OutdoorArea;
  /** Where I arrive (region coordinates). */
  spawn: WalkPoint;
  players: LoungePlayer[];
  self: string | null;
  me: { actor: number; look: Look };
  regions: RegionsView | null;
  /** Server clock minus local (for today's mine floor). */
  clockOffset: number;
  /** Axe tier (the 숲 깊은 곳 log needs 2; stumps 3). */
  axeTier: number;
  /** Paused while a dialog is open. */
  paused?: boolean;
  /** The fishing overlay's phase while it is open (the scene behind it draws only now and then). */
  fishing?: FishingFramePhase | null;
  /** 설정 → 낮밤 변화 (false: always lit like noon). */
  dayNight?: boolean;
  /** 먼바다: the deck holds still (멀미약 taken today). */
  steady?: boolean;
  /** 항구: a voyage is out (the moored boat is gone) and 샹크스 waits at the pier. */
  harborBoat?: { out: boolean; captain: boolean };
  /** 먼바다: a big catch just landed (its time): the fish jumps once by the bobber. */
  bigCatch?: number;
  /** 우리 농장: the life view (fields, house tiers, my farm). */
  life?: LifeView | null;
  /** 우리 농장 F2: the hotbar item in hand (what E does on the tile I face). */
  farmTool?: string;
  tools?: ToolActions;
  onMove: (x: number, y: number) => void;
  onAction: (action: AreaAction, onImpact?: () => void) => void;
};

export function AreaScene({
  area,
  spawn,
  players,
  self,
  me,
  regions,
  clockOffset,
  axeTier,
  paused = false,
  fishing = null,
  dayNight = true,
  steady = false,
  harborBoat,
  bigCatch = 0,
  life = null,
  farmTool = '',
  tools,
  onMove,
  onAction,
}: AreaSceneProps) {
  const hostRef = useRef<HTMLDivElement>(null);
  const labelsRef = useRef(new Map<string, HTMLElement>());
  const labelLayerRef = useRef<HTMLDivElement>(null);
  /** Where residents are drawn right now (talk reach). */
  const residentsRef = useRef<{ id: NpcId; x: number; z: number }[]>([]);
  const districtId = isDistrictArea(area) ? area : null;
  const [loadPct, setLoadPct] = useState(() => (districtId ? districtProgress(districtId) : 1));
  useEffect(() => {
    if (!districtId || loadPct >= 1) return;
    const id = setInterval(() => setLoadPct(districtProgress(districtId)), 150);
    return () => clearInterval(id);
  }, [districtId, loadPct]);
  const [{ keys }] = useSettings();
  const [ready, setReady] = useState(false);
  const [failed, setFailed] = useState(false);
  const [action, setAction] = useState<AreaAction | null>(null);
  const region = REGIONS[area];
  const [day, setDay] = useState(() => kstDayOf(Date.now() + clockOffset));
  useEffect(() => {
    const id = setInterval(() => setDay(kstDayOf(Date.now() + clockOffset)), 30_000);
    return () => clearInterval(id);
  }, [clockOffset]);
  const mine = regions?.mine;
  const floorNo = area === 'mine' ? Math.max(1, mine?.at ?? 1) : 0;
  const [pops, pushPops] = useWorldPops(`${area}:${floorNo}:${day}`);
  const impactRef = useRef<((kind: ImpactKind, point: WalkPoint) => void) | null>(null);
  const lift = !!mine?.lift;
  const floor: MineFloor | null = useMemo(() => (area === 'mine' ? mineFloor(day, floorNo, lift) : null), [area, day, floorNo, lift]);
  const logCleared = !!regions?.woods.cleared;
  const walk = useMemo(() => regionWalk(area, { logCleared, day, floor: floorNo, lift }), [area, logCleared, day, floorNo, lift]);
  const nodes: RegionNode[] = useMemo(
    () => (area === 'hill' ? (regions?.hill.nodes ?? []) : area === 'woods' ? (regions?.woods.nodes ?? []) : []),
    [area, regions],
  );
  const broken = useMemo(() => (area === 'mine' ? (mine?.broken[floorNo] ?? []) : []), [area, mine, floorNo]);
  // Friends here (same region; in the mine, the same floor).
  const here = useMemo(
    () =>
      players.filter(
        (p) => p.id !== self && p.area === area && (area !== 'mine' || (mine?.friends[p.actor] ?? 0) === floorNo),
      ),
    [players, self, area, mine, floorNo],
  );

  const live = useRef({
    point: walk.near(spawn),
    held: new Set<string>(),
    shift: false,
    route: [] as WalkPoint[],
    target: null as WalkPoint | null,
    lastSent: { x: NaN, z: NaN },
    /** Which way I last walked (우리 농장 F2: the tile I face). */
    face: { x: 0, z: 1 } as WalkPoint,
    /** E held down (F2: it keeps working the field tile by tile while I walk). */
    acting: false,
    /** The field tile E last worked while held, and when. */
    actTile: -1,
    actAt: 0,
  });
  const boatOut = !!harborBoat?.out,
    captainHere = !!harborBoat?.captain;
  const farm = useMemo(() => (area === 'farm' ? farmSceneState(life, me.actor) : null), [area, life, me.actor]);
  const latest = useRef({ walk, nodes, broken, floor, here, me, paused, fishing, onMove, onAction, regions, axeTier, logCleared, area, clockOffset, dayNight, steady, boatOut, captainHere, bigCatch, life, farm, farmTool });
  useLayoutEffect(() => {
    latest.current = { walk, nodes, broken, floor, here, me, paused, fishing, onMove, onAction, regions, axeTier, logCleared, area, clockOffset, dayNight, steady, boatOut, captainHere, bigCatch, life, farm, farmTool };
  });
  const actionRef = useRef<AreaAction | null>(null);
  useLayoutEffect(() => {
    actionRef.current = action;
  });
  /** Doorways (exits, shop doors, the ladder) rest a moment after I arrive. */
  const doors = useRef(doorClock());
  /** Runs an action, holding back doorways until they are awake. */
  const act = (a: AreaAction) => {
    if (a.kind === 'portal') {
      const portal = portalAt(latest.current.area), p = live.current.point;
      if (!portal || Math.hypot(p.x - portal.point.x, p.z - portal.point.z) > portal.reach) return;
      const n = regionToNetwork(latest.current.area, p);
      latest.current.onMove(n.x, n.y);
    }
    const doorway = a.kind === 'exit' || a.kind === 'ladder' || (a.kind === 'counter' && !!a.enter) || (a.kind === 'farm' && a.touch.kind === 'home');
    if (doorway && !doors.current.ready()) return;
    // Capture the target before it disappears. Only an accepted action
    // triggers the effect, projected by this area's camera at reply time.
    const s = latest.current;
    const hit = a.kind === 'rock' ? s.floor?.rocks.find((r) => r.i === a.rock)
      : a.kind === 'node' && a.node !== 'shroom' ? s.nodes.find((n) => n.id === a.id) : null;
    const impact = impactRef.current;
    const kind = a.kind === 'rock' || (a.kind === 'node' && a.node === 'rock') ? 'smash' : 'chop';
    s.onAction(a, hit && impact ? () => impact(kind, hit) : undefined);
  };
  const actRef = useRef(act);
  useLayoutEffect(() => {
    actRef.current = act;
  });
  // A new floor / region puts me at its arrival point.
  useEffect(() => {
    const l = live.current;
    l.point = latest.current.walk.near({ x: spawn.x, z: spawn.z });
    l.route = [];
    l.target = null;
    l.lastSent = { x: NaN, z: NaN };
    doors.current.arrive();
  }, [area, floorNo, spawn.x, spawn.z]);

  /** What is in reach at `p` (nearest wins). */
  const findAction = (p: WalkPoint): AreaAction | null => {
    const s = latest.current;
    const found: { d: number; a: AreaAction }[] = [];
    const portal = portalAt(s.area);
    const portalDistance = portal ? Math.hypot(p.x - portal.point.x, p.z - portal.point.z) : Infinity;
    if (portal) {
      if (portalDistance <= portal.reach) found.push({ d: portalDistance, a: { kind: 'portal', label: '마을 포탈 · 목적지 고르기' } });
    }
    for (const n of s.nodes) {
      if (n.taken) continue;
      const d = Math.hypot(p.x - n.x, p.z - n.z);
      if (d <= NODE_REACH) {
        const info = NODE_INFO[n.kind];
        const need = info.tool === 'axe' ? (info.tier ?? 1) : 1;
        found.push({
          d,
          a:
            s.axeTier < need
              ? { kind: 'node', id: n.id, node: n.kind, label: `${info.name} · 도끼 ${need}단계 필요`, disabled: true }
              : { kind: 'node', id: n.id, node: n.kind, label: `${info.name} ${info.verb}` },
        });
      }
    }
    if (s.area === 'mine' && s.floor) {
      const gone = new Set(s.broken);
      for (const r of s.floor.rocks) {
        if (gone.has(r.i)) continue;
        const d = Math.hypot(p.x - r.x, p.z - r.z);
        if (d <= ROCK_REACH) found.push({ d, a: { kind: 'rock', rock: r.i, label: r.vein ? '광맥 바위 깨기' : '바위 깨기' } });
      }
      if (s.regions?.mine.ladder) {
        const d = Math.hypot(p.x - s.floor.ladder.x, p.z - s.floor.ladder.z);
        if (d <= 1.3) found.push({ d: d - 0.2, a: { kind: 'ladder', label: `${s.floor.floor + 1}층으로 내려가기` } });
      }
      if (s.regions?.mine.lift) {
        const d = Math.hypot(p.x - MINE_LIFT.x, p.z - MINE_LIFT.z);
        if (d <= MINE_LIFT.reach) found.push({ d, a: { kind: 'lift', label: '승강기 타기' } });
      }
    }
    for (const r of residentsRef.current) {
      // Like a building's doorstep: the pad centre stays usable if a
      // resident walks across it. A step off the core offers conversation again.
      if (portal && portalDistance <= portal.reach / 2) continue;
      const d = Math.hypot(p.x - r.x, p.z - r.z);
      if (d <= RESIDENT_REACH) found.push({ d: d - 0.3, a: { kind: 'npc', npc: r.id, label: `${josa(NPCS[r.id].name, '과/와')} 이야기하기` } });
    }
    if (s.area === 'offshore')
      for (const r of DECK_RAILS) {
        const d = Math.hypot(p.x - r.x, p.z - r.z);
        if (d <= RAIL_REACH) found.push({ d, a: isleDeck(s.life, Date.now() + s.clockOffset) ? { kind: 'fish', spot: 'tropic', label: '뱃전에서 여섯섬 바다 낚시' } : { kind: 'fish', spot: 'offshore', label: r.label } });
      }
    // 낚시 FX7: the 지하호수 on its floors, the harbor's 표류물.
    found.push(...fx7Reach(s.area, p, s.life, s.floor?.floor));
    if (isDistrictArea(s.area)) {
      const now = Date.now() + s.clockOffset;
      const weekday = new Date(now + 9 * 3_600_000).getUTCDay();
      for (const c of districtCounters(s.area, weekday)) {
        const d = Math.hypot(p.x - c.x, p.z - c.z);
        // A door into a room wins over a resident on its doorstep (as in the hub); other counters yield a little.
        if (d <= c.reach) found.push({ d: d + (c.a.kind === 'counter' ? (c.a.enter ? -0.45 : 0.15) : 0), a: c.a });
      }
    }
    if (s.area === 'farm')
      for (const r of farmReach(p, s.life, s.me.actor, Date.now() + s.clockOffset, live.current.face, s.farmTool))
        found.push({ d: r.d, a: { kind: 'farm', touch: r.touch, label: r.label, act: r.action, ...(r.disabled ? { disabled: true } : {}) } });
    const exit = nearestExit(s.area, p);
    if (exit) {
      // The fallen log stays for everyone until someone splits it; 승준's explorer pass walks him past it.
      if (exit.to === 'woods' && !s.logCleared && !s.regions?.pass) {
        const gate = GATES.woods;
        found.push({
          d: exit.distance,
          a: {
            kind: 'gate',
            gate: 'woods',
            label: s.axeTier >= gate.tier ? '쓰러진 통나무 쪼개기' : `쓰러진 통나무 · 도끼 ${gate.tier}단계 필요`,
            disabled: s.axeTier < gate.tier,
          },
        });
      } else found.push({ d: exit.distance, a: { kind: 'exit', to: exit.to, label: exit.label } });
    }
    found.sort((a, b) => a.d - b.d);
    return found[0]?.a ?? null;
  };

  /** Walk to a district point along the paths (the minimap's places and friends). */
  const walkTo = (p: WalkPoint) => {
    const l = live.current;
    l.held.clear();
    l.route = latest.current.walk.path(l.point, p);
    l.target = l.route.shift() ?? null;
  };

  const findActionRef = useRef(findAction);
  useLayoutEffect(() => {
    findActionRef.current = findAction;
  });

  // ------------------------------------------------------------ three.js
  useEffect(() => {
    const host = hostRef.current!;
    const l = live.current;
    let disposed = false,
      frame = 0,
      dirty = true;
    let renderer: THREE.WebGLRenderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: mapAntialias(getSettings().quality), powerPreference: 'low-power' });
    } catch {
      queueMicrotask(() => !disposed && setFailed(true));
      return () => {
        disposed = true;
      };
    }
    let quality = qualityProfile(getSettings().quality);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, quality.pixelRatio));
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    const light = REGIONS[area].light;
    renderer.toneMappingExposure = light?.exposure ?? (area === 'mine' ? 1.45 : 1.05);
    renderer.shadowMap.enabled = quality.shadows;
    renderer.shadowMap.type = THREE.PCFShadowMap;
    renderer.shadowMap.autoUpdate = false;
    const districtShadow = new DistrictShadow();
    const canvas = renderer.domElement;
    canvas.className = 'ar-canvas';
    canvas.setAttribute('aria-hidden', 'true');
    host.insertBefore(canvas, host.firstChild);

    const scene = new THREE.Scene();
    const prints = new FootprintTrail(scene, area);
    const region = REGIONS[area];
    scene.background = new THREE.Color(region.look.sky);
    // Only a far haze: the camera sits ~50 units away.
    if (area !== 'mine') scene.fog = new THREE.Fog(region.look.fog, 90, 170);
    const hemi = new THREE.HemisphereLight(area === 'mine' ? '#8a7560' : '#fff6e2', area === 'mine' ? '#1d1510' : '#5d7446', light?.hemi ?? (area === 'mine' ? 1.35 : 1.5));
    const sun = new THREE.DirectionalLight(area === 'mine' ? '#ffd9a8' : '#fff1d6', light?.sun ?? (area === 'mine' ? 0.35 : 2.1));
    sun.position.set(-12, 22, 10);
    sun.castShadow = quality.shadows;
    sun.shadow.mapSize.set(2048, 2048);
    // Without a bias the flat ground shadows itself in speckles, and as the
    // light follows me the speckles crawl: paved yards and piers flickered.
    sun.shadow.bias = -0.0005;
    sun.shadow.normalBias = 0.04;
    const sc = sun.shadow.camera as THREE.OrthographicCamera;
    const shadowHalf = light?.shadow ?? 24;
    // The light moves in whole shadow-map texels, so shadow edges hold still.
    const texel = (shadowHalf * 2) / 2048;
    sc.left = -shadowHalf;
    sc.right = shadowHalf;
    sc.top = shadowHalf;
    sc.bottom = -shadowHalf;
    // A district's own day and night (the hub's palettes, lounge-village-life.ts).
    let lastDay = -1e9,
      night = false,
      weather = weatherOf(kstDayOf(Date.now() + latest.current.clockOffset)),
      season = seasonOfDay(kstDayOf(Date.now() + latest.current.clockOffset)),
      tint = new THREE.Color('#ffffff');
    // Weather particles over every outdoor map but the mine (the 먼바다 boat has its own rain).
    const ambience = area !== 'mine' && area !== 'offshore' ? new WeatherParticles(scene) : null;
    /** Particles follow 설정 → 계절 효과 and the graphics quality (none on 낮음, fewer on 중간). */
    const applyAmbience = () => {
      const st = getSettings();
      return !!ambience?.setFor(season, weather, st.seasonFx && st.quality !== 'low', st.quality === 'high' ? 1 : 0.7);
    };
    const applyDay = (t: number) => {
      if (!light?.dayCycle || t - lastDay < 2000) return false;
      lastDay = t;
      const now = Date.now() + latest.current.clockOffset;
      const pal = latest.current.dayNight === false ? dayLightingAtHour(12) : dayLighting(now);
      scene.background = new THREE.Color(pal.sky);
      applyVillageLight({ hemi, sun }, renderer, pal, weatherOf(kstDayOf(now)), light);
      night = pal.lamps > 0.5;
      tint = villageFigureTint(pal.lamps);
      weather = weatherOf(kstDayOf(now));
      season = seasonOfDay(kstDayOf(now));
      applyAmbience();
      set.offshore?.setLook({ sky: pal.sky, sun: pal.sun, lamps: pal.lamps, phase: pal.phase, weather, low: !quality.effects, swell: SWELL_AMP[weather] });
      // The district's piece and bed follow its own clock (night variant, crickets).
      loungeAudio.setScene({ village: false, night });
      return true;
    };
    sc.far = 80;
    sc.updateProjectionMatrix();
    scene.add(hemi, sun, sun.target);
    // My lantern (the mine is dark).
    const lantern = new THREE.PointLight('#ffc27a', 3.2, 10, 1.3);
    if (area === 'mine') scene.add(lantern);

    const set = new RegionSet(area);
    // FX3 배 위 사건: dolphins, a whale, a turtle or a school past the boat (lounge-offshore-pod.ts).
    const seaPod = set.offshore ? new SeaEventPod(set.offshore.root) : null;
    set.onChange = () => {
      districtShadow.invalidate();
      dirty = true;
    };
    scene.add(set.root);
    const portalStone = addPortalStone(scene, area);
    if (portalStone) batchVillageScenery(portalStone);
    const marketDayNow = () => new Date(Date.now() + latest.current.clockOffset + 9 * 3_600_000).getUTCDay() === 0;
    const applyState = () => {
      districtShadow.invalidate();
      const s = latest.current;
      set.update({
        nodes: s.nodes,
        logCleared: s.logCleared,
        floor: s.floor,
        broken: s.broken,
        ladder: !!s.regions?.mine.ladder,
        lift: !!s.regions?.mine.lift,
        marketDay: marketDayNow(),
        night,
        // 범마을 등대's lamp follows the game night (none while 낮밤 is off).
        lamp: area === 'harbor' && latest.current.dayNight !== false && lighthouseLampLit(Date.now() + latest.current.clockOffset),
        boatOut: s.boatOut,
        captain: s.captainHere,
        season,
        weather,
        ...(s.farm ? { farm: s.farm, me: s.me.actor } : {}),
        fx7: fx7SceneState(area, s.life, s.floor?.floor),
      });
      dirty = true;
    };
    applyDay(performance.now());
    applyAmbience();
    applyState();
    // Residents walking about here (the district's shops, their errands).
    // 주민 동행: every outdoor map draws the companion beside its friend.
    const residents = (NPC_WALK_AREAS.includes(area as NpcArea) || isCompanionPlace(area)) && labelLayerRef.current
      ? new ResidentLayer(scene, labelLayerRef.current, {
          height: (FIGURE_HEIGHT * RESIDENT_SCALE) / Math.cos(PITCH),
          billboard: 'upright',
          // Chibi residents on a friend's plane (same height and feet line).
          chibi: { plane: ((FIGURE_HEIGHT * FIGURE_H) / FIGURE_BODY_H) / Math.cos(PITCH), upY: Math.cos(PITCH) },
        })
      : null;
    if (residents) residents.onChange = () => {
      dirty = true;
    };
    // Dusk and night darken them like the friends (the tint below).
    residents?.setTint(tint);
    const memory = newBehaviorMemory();

    // Camera: orthographic, pitched, following me (clamped to the region).
    const camera = new THREE.OrthographicCamera(-10, 10, 6, -6, 0.1, 120);
    const offset = new THREE.Vector3(0, Math.sin(PITCH), Math.cos(PITCH)).multiplyScalar(VIEW_DISTANCE);
    const look = new THREE.Vector3();
    const halfView = REGIONS[area].view ?? (area === 'mine' ? 8.4 : 11);
    const frameCamera = (aspect: number) => {
      const half = viewHalf(aspect, halfView);
      camera.left = -half * aspect;
      camera.right = half * aspect;
      camera.top = half;
      camera.bottom = -half;
      camera.updateProjectionMatrix();
    };
    frameCamera(16 / 9);
    const aim = new THREE.Vector3(), startAim = new THREE.Vector3();
    const reduced = matchMedia('(prefers-reduced-motion: reduce)');
    /** Follows me (time-based easing); true while the camera still moves. */
    const follow = (p: WalkPoint, snap: boolean, dt = 0, before: WalkPoint = p) => {
      const b = region.bounds;
      const aspect = (camera.right - camera.left) / (camera.top - camera.bottom);
      // How much ground the view shows around its centre (x across, z in depth).
      const spanX = Math.max(0, b.w / 2 - camera.top * aspect * 0.8),
        spanZ = Math.max(0, b.d / 2 - (camera.top / Math.sin(PITCH)) * 0.72);
      if (area === 'mine') {
        aim.set(0, 0, 0.4);
        startAim.copy(aim);
      } else {
        aim.set(THREE.MathUtils.clamp(p.x, -spanX, spanX), 0, THREE.MathUtils.clamp(p.z, -spanZ, spanZ));
        startAim.set(THREE.MathUtils.clamp(before.x, -spanX, spanX), 0, THREE.MathUtils.clamp(before.z, -spanZ, spanZ));
      }
      const far = look.distanceTo(aim);
      advanceCameraFocus(look, aim, dt, snap || reduced.matches || far < 0.005, startAim);
      const moving = !snap && far >= 0.005;
      camera.position.copy(look).add(offset);
      camera.lookAt(look);
      return moving;
    };
    follow(l.point, true);
    const cameraUp = new THREE.Vector3(0, Math.cos(PITCH), -Math.sin(PITCH));

    // Figures: sprite canvases on camera-facing planes (the village's look).
    // An upright plane stretched by 1 / cos(pitch) projects exactly like a
    // camera-facing one but never leans back into a wall behind it (구역 공통 규격).
    // 먼바다: friends stand on the boat, so they ride its swell.
    const carrier: THREE.Object3D = set.offshore?.ship ?? scene;
    const planeH = (FIGURE_HEIGHT * FIGURE_H) / FIGURE_BODY_H;
    const figureGeo = new THREE.PlaneGeometry(planeH * (FIGURE_W / FIGURE_H), planeH / Math.cos(PITCH));
    figureGeo.translate(0, (planeH / Math.cos(PITCH)) * 0.47, 0);
    const shadowGeo = new THREE.CircleGeometry(0.34, 20);
    const shadowMat = new THREE.MeshBasicMaterial({ color: '#2d2418', transparent: true, opacity: 0.28, depthWrite: false });
    const makeFigure = (actor: number, lk: Look, at: WalkPoint): Figure => {
      const c = document.createElement('canvas');
      c.width = FIGURE_W;
      c.height = FIGURE_H;
      const texture = new THREE.CanvasTexture(c);
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.minFilter = THREE.LinearFilter;
      texture.generateMipmaps = false;
      const mesh = new THREE.Mesh(figureGeo, new THREE.MeshBasicMaterial({ map: texture, transparent: true, alphaTest: 0.12, toneMapped: false }));
      // Upright, facing the camera (which never turns sideways).
      mesh.rotation.set(0, 0, 0);
      const shadow = new THREE.Mesh(shadowGeo, shadowMat);
      shadow.rotation.x = -Math.PI / 2;
      carrier.add(mesh, shadow);
      return { canvas: c, texture, mesh, shadow, actor, look: lk, pos: { ...at }, locomotion: initialLocomotion(), motion: 'idle', drawnAt: -1000 };
    };
    const dropFigure = (f: Figure) => {
      carrier.remove(f.mesh, f.shadow);
      (f.mesh.material as THREE.Material).dispose();
      f.texture.dispose();
    };
    const mineFig = makeFigure(latest.current.me.actor, latest.current.me.look, l.point);
    const toolLayer = new ToolLayer(host, tools);
    // In through an exit: face into the map.
    const cameThrough = region.exits.find((e) => {
      const p = arrivalPoint(e);
      return Math.hypot(p.x - l.point.x, p.z - l.point.z) < 1.5;
    });
    if (cameThrough) mineFig.locomotion = initialLocomotion(inward(cameThrough));
    host.dataset.direction = mineFig.locomotion.direction;
    host.dataset.facing = String(mineFig.locomotion.facing);
    host.dataset.motion = mineFig.motion;
    host.dataset.walking = 'false';
    host.dataset.avatarX = l.point.x.toFixed(2);
    host.dataset.avatarZ = l.point.z.toFixed(2);
    const others = new Map<string, Figure>();
    let sprites: Awaited<ReturnType<typeof loungeSprites>> | null = null;
    void loungeSprites().then(
      async (value) => {
        await value.ensure(latest.current.me.actor, latest.current.me.look).catch(() => {});
        sprites = value;
        mineFig.drawnAt = -1000;
        if (!disposed) setReady(true);
      },
      () => !disposed && setReady(true),
    );
    let lastGaze = mineFig.locomotion;
    const draw = (f: Figure, t: number, force = false, gaze = f.locomotion) => {
      if (!sprites || (!force && t - f.drawnAt < (f.motion === 'idle' ? 90 : 40))) return;
      f.drawnAt = t;
      if (sprites.draw(f.canvas, f.actor, f.look, f.motion, f.locomotion.phase, false, reduced.matches, gaze)) {
        f.texture.needsUpdate = true;
        dirty = true;
      }
    };
    const place = (f: Figure) => {
      f.mesh.position.set(f.pos.x, 0.02, f.pos.z);
      f.shadow.position.set(f.pos.x, area === 'farm' ? 0.042 : 0.025, f.pos.z);
    };

    // Pointer: click the ground to walk there (around walls).
    const raycaster = new THREE.Raycaster();
    const pointer = new THREE.Vector2();
    const ground = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const hit = new THREE.Vector3();
    const onPointerDown = (event: PointerEvent) => {
      if (event.button !== 0 || !event.isPrimary || latest.current.paused) return;
      host.focus({ preventScroll: true });
      const rect = canvas.getBoundingClientRect();
      pointer.set(((event.clientX - rect.left) / rect.width) * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1);
      raycaster.setFromCamera(pointer, camera);
      // A click on a resident walks up to them (E talks once in reach).
      const who = residents?.hit(raycaster);
      const at = who ? residentsRef.current.find((r) => r.id === who) : null;
      if (at) {
        l.held.clear();
        l.route = latest.current.walk.path(l.point, { x: at.x, z: at.z + 1.1 });
        l.target = l.route.shift() ?? null;
        return;
      }
      if (!raycaster.ray.intersectPlane(ground, hit)) return;
      l.held.clear();
      l.route = latest.current.walk.path(l.point, { x: hit.x, z: hit.z });
      l.target = l.route.shift() ?? null;
    };
    canvas.addEventListener('pointerdown', onPointerDown);
    // "가 보기" (and the harness): walk to a region point.
    const goTo = (e: Event) => {
      const p = (e as CustomEvent<WalkPoint>).detail;
      if (!p || !Number.isFinite(p.x) || !Number.isFinite(p.z)) return;
      l.held.clear();
      l.route = latest.current.walk.path(l.point, p);
      l.target = l.route.shift() ?? null;
    };
    window.addEventListener('bumtadew:go', goTo);

    const keydown = (event: KeyboardEvent) => {
      const at = sceneKeyTarget(event, host);
      if (!at || event.altKey || event.ctrlKey || event.metaKey) return;
      if (event.key === 'Shift') l.shift = true;
      const bound = boundAction(event);
      if (bound === 'action' || (event.key === 'Enter' && at === 'scene')) {
        const a = actionRef.current;
        // 우리 농장 F2: holding E keeps working the field tile by tile (the frame loop), not by key repeat.
        const fieldTile = a?.kind === 'farm' && a.touch.kind === 'tile';
        if (event.repeat && fieldTile) {
          event.preventDefault();
          return;
        }
        if (bound === 'action') l.acting = true;
        l.actTile = fieldTile && a.touch.kind === 'tile' ? a.touch.tile : -1;
        l.actAt = performance.now();
        if (a && !latest.current.paused && !('disabled' in a && a.disabled)) {
          event.preventDefault();
          actRef.current(a);
        }
        return;
      }
      const dir = boundDirection(event);
      if (!dir) return;
      event.preventDefault();
      l.shift = event.shiftKey;
      l.held.add(dir);
      l.target = null;
      l.route = [];
    };
    const keyup = (event: KeyboardEvent) => {
      if (boundAction(event) === 'action') l.acting = false;
      const dir = boundDirection(event);
      if (dir) l.held.delete(dir);
      if (event.key === 'Shift') l.shift = false;
    };
    const release = () => {
      l.held.clear();
      l.shift = false;
      l.acting = false;
    };
    window.addEventListener('keydown', keydown);
    window.addEventListener('keyup', keyup);
    window.addEventListener('blur', release);

    const travel = new TravelResolution();
    let w = 0, h = 0;
    const resize = () => {
      w = host.clientWidth;
      h = host.clientHeight;
      if (!w || !h) return;
      frameCamera(w / h);
      const ratio = Math.min(window.devicePixelRatio || 1, qualityProfile(getSettings().quality).pixelRatio);
      travel.reset(ratio, w, h);
      renderer.setDrawingBufferSize(w, h, ratio);
      host.dataset.renderRatio = ratio.toFixed(2);
      dirty = true;
    };
    const ro = new ResizeObserver(resize);
    ro.observe(host);
    resize();
    const offSettings = onSettingsChange(() => {
      quality = qualityProfile(getSettings().quality);
      if (renderer.shadowMap.enabled !== quality.shadows) {
        renderer.shadowMap.enabled = sun.castShadow = quality.shadows;
        districtShadow.invalidate();
        scene.traverse((object) => {
          const material = (object as THREE.Mesh).material;
          for (const m of Array.isArray(material) ? material : material ? [material] : [])
            m.needsUpdate = true;
        });
      }
      if (applyAmbience()) dirty = true;
      resize();
    });

    const tag = new THREE.Vector3();
    const project = (id: string, p: WalkPoint) => {
      const el = labelsRef.current.get(id);
      if (!el) return;
      tag.set(p.x, 0, p.z).addScaledVector(cameraUp, FIGURE_HEIGHT + 0.3).project(camera);
      if (id === 'portal') el.hidden = Math.abs(tag.x) > 0.85 || Math.abs(tag.y) > 0.75 || tag.z > 1;
      el.style.transform = `translate(${((tag.x + 1) / 2) * w}px, ${((1 - tag.y) / 2) * h}px) translate(-50%, -100%)`;
    };
    let previous = performance.now(),
      lastSend = 0,
      wasMoving = false,
      lastData = -1000,
      lastRender = -1000,
      lastAction = '',
      lastWalkInto = -1e9,
      stateKey = '';
    /** My field as last seen (우리 농장 손맛: what changed since becomes a pop). */
    let fxFarm: LifeView['me'] | null = null;
    const fxAt = new THREE.Vector3();
    impactRef.current = (kind, point) => {
      if (disposed || !host.isConnected || reduced.matches) return;
      fxAt.set(point.x, kind === 'chop' ? 0.9 : 0.5, point.z).project(camera);
      if (Math.abs(fxAt.x) > 1 || Math.abs(fxAt.y) > 1) return;
      pushPops([{ kind, x: ((fxAt.x + 1) / 2) * host.clientWidth, y: ((1 - fxAt.y) / 2) * host.clientHeight }]);
    };
    const drawCost = new FrameCost();
    const displayFrames = new FrameSchedule();
    const behaviorFrames = new FrameSchedule();
    let residentTargets: ReturnType<typeof residentFrames> = [];
    let fishKey: FishingFramePhase | null = null;
    const animate = (t: number) => {
      if (disposed) return;
      frame = requestAnimationFrame(animate);
      drawCost.frame(t);
      const s = latest.current;
      const settings = getSettings();
      const cap = settings.fpsCap;
      if (!displayFrames.ready(t, cap)) return;
      // Behind the fishing overlay this scene draws (and updates) only now and then.
      if (s.fishing) {
        if (!fishingFrameDue(s.fishing, t, lastRender, drawCost.ms, s.fishing !== fishKey)) return;
        dirty = true;
      }
      fishKey = s.fishing;
      const dt = walkFrameSeconds(t, previous);
      previous = t;
      if (document.hidden || !w || !h) return;
      // State from the server (nodes taken, rocks broken, ladder…).
      if (applyDay(t)) {
        dirty = true;
        for (const f of [mineFig, ...others.values()]) (f.mesh.material as THREE.MeshBasicMaterial).color.copy(tint);
        residents?.setTint(tint);
      }
      const lampOn = area === 'harbor' && s.dayNight !== false && lighthouseLampLit(Date.now() + s.clockOffset);
      const key = JSON.stringify([s.nodes.map((n) => n.id + +n.taken), s.broken, s.floor?.floor, s.regions?.mine.ladder, s.regions?.mine.lift, s.logCleared, night, area === 'market' && marketDayNow(), s.boatOut, s.captainHere, s.farm, season, weather, lampOn, fx7SceneState(area, s.life, s.floor?.floor)]);
      if (key !== stateKey) {
        stateKey = key;
        applyState();
      }
      // Me: keys, then a clicked route.
      let dx = Number(l.held.has('right')) - Number(l.held.has('left')),
        dz = Number(l.held.has('down')) - Number(l.held.has('up'));
      if (s.paused) dx = dz = 0;
      const speed = WALK_SPEED * (l.shift ? RUN_SPEED_MULTIPLIER : 1) * companionStep() * dt;
      if (!dx && !dz && l.target && !s.paused) {
        dx = l.target.x - l.point.x;
        dz = l.target.z - l.point.z;
      }
      const before = l.point;
      const len = Math.hypot(dx, dz);
      // Walking on into an exit (keys, or a click past it) takes it, like E.
      if (len > 0 && doors.current.ready() && t - lastWalkInto > LOCKED_NOTICE_MS) {
        const keyed = l.held.size > 0 && !l.target;
        const goal = l.route.at(-1) ?? l.target;
        for (const e of REGIONS[s.area].exits) {
          if (!walksInto(l.point, { x: dx, z: dz }, e) || (!keyed && !routeGoesThrough(goal, e))) continue;
          // The fallen log stays a wall until it is split (E there says so).
          if (e.to === 'woods' && !s.logCleared && !s.regions?.pass) continue;
          lastWalkInto = t;
          l.held.clear();
          l.route = [];
          l.target = null;
          queueMicrotask(() => actRef.current({ kind: 'exit', to: e.to, label: e.label }));
          break;
        }
        // Shop doors face the street (+z): walking up into one at its door goes in.
        if (isDistrictArea(s.area) && s.area !== 'hillside')
          for (const c of districtCounters(s.area, 1)) {
            if (c.a.kind !== 'counter' || !c.a.enter || t - lastWalkInto <= LOCKED_NOTICE_MS) continue;
            const doorway = { x: c.x, z: c.z - 1, stand: { x: c.x, z: c.z }, reach: c.reach };
            // A clicked route goes in only when it ends at the door itself (not anywhere behind its line).
            const atDoor = !!goal && Math.abs(goal.x - c.x) <= c.reach + 0.5;
            if (!walksInto(l.point, { x: dx, z: dz }, doorway) || (!keyed && (!routeGoesThrough(goal, doorway) || !atDoor))) continue;
            lastWalkInto = t;
            l.held.clear();
            l.route = [];
            l.target = null;
            const door = c.a;
            queueMicrotask(() => actRef.current(door));
            break;
          }
      }
      if (l.target && !s.paused) {
        const next = advanceWalkRoute(before, [l.target, ...l.route], speed, (p, dx, dz) => s.walk.step(p, dx, dz));
        l.point = next.point;
        l.target = next.route.shift() ?? null;
        l.route = next.route;
      } else if (len > 0) {
        const stepLen = speed;
        l.point = s.walk.step(before, (dx / len) * stepLen, (dz / len) * stepLen);
        if (l.target && Math.hypot(l.point.x - before.x, l.point.z - before.z) < 0.001) {
          l.target = null;
          l.route = [];
        }
      }
      const mx = l.point.x - before.x,
        mz = l.point.z - before.z,
        moved = Math.hypot(mx, mz);
      if (len > 0) l.face = { x: dx / len, z: dz / len };
      const loco = advanceLocomotion(mineFig.locomotion, { distance: moved, horizontal: mx, vertical: mz }, l.shift ? 'run' : 'walk', WALK_SPEED);
      const changed = locomotionChanged(mineFig, loco);
      mineFig.locomotion = loco.state;
      mineFig.motion = loco.motion;
      mineFig.pos = l.point;
      if (s.me.actor !== mineFig.actor || s.me.look !== mineFig.look) {
        mineFig.actor = s.me.actor;
        mineFig.look = s.me.look;
        mineFig.drawnAt = -1000;
      }
      place(mineFig);
      const speaker = talkStance()?.npc;
      const gaze = mineFig.motion === 'idle' ? facePartner(mineFig.locomotion, l.point, speaker && residents?.pointOf(speaker)) : mineFig.locomotion;
      const turned = gaze.direction !== lastGaze.direction || gaze.facing !== lastGaze.facing;
      lastGaze = gaze;
      draw(mineFig, t, changed || loco.footfall || turned, gaze);
      if (toolLayer.update(t, mineFig.mesh, mineFig.canvas, mineFig.look, gaze, reduced.matches || !!s.fishing)) dirty = true;
      if (moved > 0) dirty = true;
      lantern.position.set(l.point.x, 1.8, l.point.z + 0.4);
      if (follow(l.point, false, dt, before)) dirty = true;
      if (set.offshore) {
        // The swell: the boat and everyone on it roll, pitch and heave; the camera
        // takes half (멀미 방지), nothing with a 멀미약 or reduced motion.
        const amp = s.steady || reduced.matches ? 0 : SWELL_AMP[weather];
        const m = boatMotion(t, amp);
        set.offshore.ship.rotation.set(m.pitch, 0, m.roll);
        set.offshore.ship.position.y = m.heave;
        camera.position.y += m.heave * 0.5;
        camera.rotateZ(m.roll * 0.5);
        set.offshore.onCamera(camera, scene);
        // My line from the nearest rail while the fishing window is open.
        let rail: (typeof DECK_RAILS)[number] | null = null;
        for (const r of DECK_RAILS) if (!rail || Math.hypot(l.point.x - r.x, l.point.z - r.z) < Math.hypot(l.point.x - rail.x, l.point.z - rail.z)) rail = r;
        set.offshore.setFishing(s.fishing, rail, t);
        set.offshore.jump(s.bigCatch, t);
        const ev = s.life?.fishx?.seaEvent;
        seaPod?.update(ev && Date.now() + s.clockOffset < ev.end && !reduced.matches ? ev.kind : null, t);
        // The sea moves all the time (low graphics: about 30 frames a second).
        if (quality.effects || t - lastRender > 33) dirty = true;
      }
      // Labels and farm effects project before renderer.render updates the camera.
      // They must follow this frame's camera (including the boat's roll).
      camera.updateMatrixWorld();
      const moving = moved > 0.0005;
      const ratio = travel.sample(t, moving, cap, settings.smoothTravel && !s.fishing);
      if (ratio !== renderer.getPixelRatio()) {
        renderer.setPixelRatio(ratio);
        host.dataset.renderRatio = ratio.toFixed(2);
        dirty = true;
      }
      const trails = settings.quality !== 'low' && settings.seasonFx && !reduced.matches;
      if (loco.footfall && !s.paused) {
        const surface = areaSurface(s.area, l.point);
        loungeAudio.footstep(l.shift, surface);
        if (trails) prints.step(t, before, l.point, surface, season === 'winter');
      }
      if ((moving && t - lastSend > 180) || (!moving && wasMoving)) {
        if (Math.hypot(l.point.x - l.lastSent.x, l.point.z - l.lastSent.z) > 0.01 || Number.isNaN(l.lastSent.x)) {
          const net = regionToNetwork(s.area, l.point);
          s.onMove(net.x, net.y);
          l.lastSent = { ...l.point };
          lastSend = t;
        }
      }
      wasMoving = moving;
      if (changed || turned || ((moving || moving !== (host.dataset.walking === 'true')) && t - lastData > 120)) {
        lastData = t;
        host.dataset.direction = gaze.direction;
        host.dataset.facing = String(gaze.facing);
        host.dataset.motion = mineFig.motion;
        host.dataset.walking = String(moving);
        host.dataset.avatarX = l.point.x.toFixed(2);
        host.dataset.avatarZ = l.point.z.toFixed(2);
      }
      // Friends here.
      const seen = new Set<string>();
      for (const p of s.here) {
        seen.add(p.id);
        const goal = regionFromNetwork(s.area, p);
        let f = others.get(p.id);
        if (!f) {
          f = makeFigure(p.actor, p.look, goal);
          others.set(p.id, f);
          void sprites?.ensure(p.actor, p.look).catch(() => {});
        }
        f.remote ??= new RemoteTrack(f.pos.x, f.pos.z, WALK_SPEED, 8);
        const travel = f.remote.step(goal.x, goal.z, t);
        if (travel.distance || travel.snapped) f.pos = { x: travel.x, z: travel.z };
        const fl = advanceRemoteLocomotion(f.locomotion, travel, dt, WALK_SPEED, travel.snapped);
        const ch = locomotionChanged(f, fl);
        f.locomotion = fl.state;
        f.motion = fl.motion;
        if (p.look !== f.look) {
          f.look = p.look;
          f.drawnAt = -1000;
        }
        place(f);
        // At sea the mesh is in ship space, not world space.
        if (set.offshore || figureNearView(camera, f.mesh.position, planeH)) draw(f, t, ch);
        else f.drawnAt = -Infinity;
        if (travel.distance || travel.snapped) dirty = true;
      }
      for (const [id, f] of others)
        if (!seen.has(id)) {
          dropFigure(f);
          others.delete(id);
          dirty = true;
        }
      // Residents: their schedule spot, then this screen's idle / greet / chat / step-aside.
      if (residents && behaviorFrames.ready(t, 30)) {
        const now = Date.now() + s.clockOffset;
        const people = [
          { id: 'self', name: ACTORS[s.me.actor] ?? '', x: l.point.x, z: l.point.z },
          ...[...others.entries()].map(([id, f]) => ({ id, name: ACTORS[f.actor] ?? '', x: f.pos.x, z: f.pos.z })),
        ];
        const w = weatherOf(Math.floor((now + 9 * 3_600_000) / DAY));
        const spots = NPC_WALK_AREAS.includes(s.area as NpcArea) ? npcsIn(s.area as NpcArea, now) : [];
        residentTargets = companionBubbles(residentFrames(companionSpots(spots, people, s.area, now), people, now, {
          rain: w === 'rain' || w === 'storm',
          night,
          memory,
          canStand: s.walk.canWalk,
        }), now);
      }
      if (residents) {
        if (residents.update(residentTargets, t, dt, camera, l.point, reduced.matches)) dirty = true;
        residents.positions(residentsRef.current);
      }
      // 우리 농장 손맛 (D4): what changed on my field since the last snapshot pops at its tile.
      const myFarm = s.area === 'farm' ? (s.life?.me ?? null) : null;
      if (myFarm !== fxFarm) {
        const field = fxFarm && myFarm ? farmField(s.me.actor) : null;
        if (field && fxFarm && myFarm) {
          const born = farmViewFx(fxFarm, myFarm, Date.now() + s.clockOffset).flatMap((fx) => {
            const c = fieldTileCenter(field, fx.tile);
            fxAt.set(c.x, fx.kind === 'harvest' ? 0.7 : 0.15, c.z).project(camera);
            if (Math.abs(fxAt.x) > 1.1 || Math.abs(fxAt.y) > 1.1) return [];
            return [{ ...fx, x: ((fxAt.x + 1) / 2) * host.clientWidth, y: ((1 - fxAt.y) / 2) * host.clientHeight }];
          });
          if (born.length) pushPops(born);
        }
        fxFarm = myFarm;
      }
      // What E does here.
      const a = findActionRef.current(l.point);
      // 우리 농장 F2: E held while walking works each new field tile I face.
      if (l.acting && !s.paused && a?.kind === 'farm' && a.touch.kind === 'tile' && !a.disabled && a.touch.tile !== l.actTile && t - l.actAt > FIELD_HOLD_MS) {
        l.actTile = a.touch.tile;
        l.actAt = t;
        actRef.current(a);
      }
      const ak = a ? JSON.stringify(a) : '';
      if (ak !== lastAction) {
        lastAction = ak;
        setAction(a);
        host.dataset.action = a ? (a.kind === 'exit' ? `exit:${a.to}` : a.kind) : '';
      }
      // Rain, snow, leaves or petals drifting (about 30 frames a second).
      if (ambience?.tick(t, dt, look)) dirty = true;
      // Redraw when something changed; otherwise ~4 times a second (the node marks bob),
      // ~10 while the lighthouse beam sweeps the harbor at night.
      if (!dirty && t - lastRender < (lampOn ? 100 : 250)) return;
      lastRender = t;
      set.tick(t);
      prints.tick(t, trails);
      if (host.dataset.footprints !== String(prints.count)) host.dataset.footprints = String(prints.count);
      for (const [id, f] of others) project(id, f.pos);
      project('self', l.point);
      const portal = portalAt(area);
      if (portal) project('portal', portal.point);
      if (quality.shadows && districtShadow.due(t, look.x, look.z, settings.quality === 'high' || !!set.offshore)) {
        const sx = Math.round(look.x / texel) * texel;
        const sz = Math.round(look.z / texel) * texel;
        sun.position.set(sx - 12, 22, sz + 10);
        sun.target.position.set(sx, 0, sz);
        renderer.shadowMap.needsUpdate = true;
      }
      set.prepareView(camera, sun);
      renderer.render(scene, camera);
      drawCost.drew(t);
      residents?.project(camera, w, h);
      dirty = false;
    };
    frame = requestAnimationFrame(animate);

    return () => {
      disposed = true;
      impactRef.current = null;
      cancelAnimationFrame(frame);
      window.removeEventListener('keydown', keydown);
      window.removeEventListener('keyup', keyup);
      window.removeEventListener('blur', release);
      window.removeEventListener('bumtadew:go', goTo);
      canvas.removeEventListener('pointerdown', onPointerDown);
      ro.disconnect();
      offSettings();
      for (const f of others.values()) dropFigure(f);
      toolLayer.dispose();
      dropFigure(mineFig);
      residents?.dispose();
      residentsRef.current = [];
      disposePortalStone(portalStone);
      seaPod?.dispose();
      set.dispose();
      ambience?.dispose();
      prints.dispose();
      figureGeo.dispose();
      shadowGeo.dispose();
      shadowMat.dispose();
      renderer.dispose();
      canvas.remove();
    };
    // The scene is rebuilt per region / floor; everything else flows through refs.
  }, [area, floorNo, day, pushPops, tools]);

  const kind: ActionKind | null = !action
    ? null
    : action.kind === 'farm'
      ? action.act
      : action.kind === 'portal'
        ? 'enter'
      : action.kind === 'npc'
      ? 'talk'
      : action.kind === 'board' || action.kind === 'signpost'
        ? 'board'
        : action.kind === 'fish'
          ? 'fish'
          : action.kind === 'counter'
            ? 'enter'
        : action.kind === 'node'
      ? action.node === 'rock'
        ? 'smash'
        : 'chop'
      : action.kind === 'rock'
        ? 'smash'
        : action.kind === 'gate'
          ? 'chop'
          : action.kind === 'exit' && action.to === 'village'
            ? 'exit'
            : 'enter';
  const tags = here.map((p) => ({ id: p.id, name: ACTORS[p.actor] }));
  const mineInfo = area === 'mine' && floor && mine;
  const brokenHere = broken.length;
  // 재능 사다리 감: one rock fewer (the server decides when the ladder shows).
  const ladderNeed = floor ? Math.max(1, floor.ladderNeed - (mine?.less ?? 0)) : 0;
  return (
    <div
      ref={hostRef}
      className={`ar-scene ar-${area}`}
      tabIndex={0}
      role="application"
      data-testid="area-3d"
      data-area={area}
      data-load-state={failed ? 'unavailable' : ready ? 'ready' : 'loading'}
      data-floor={area === 'mine' ? floorNo : undefined}
      aria-label={`${region.name}${area === 'mine' ? ` ${floorNo}층` : ''} · 방향키로 걷고 ${keyLabel(keys.action)}로 행동해요`}
    >
      <div className="ar-labels" aria-hidden="true" ref={labelLayerRef}>
        {tags.map((t) => (
          <span
            key={t.id}
            className="ar-tag"
            ref={(el) => {
              if (el) labelsRef.current.set(t.id, el);
              else labelsRef.current.delete(t.id);
            }}
          >
            {t.name}
          </span>
        ))}
      </div>
      {portalAt(area) && <button type="button" className="ar-tag ar-portal" data-testid="portal-walk"
        ref={(el) => { if (el) labelsRef.current.set('portal', el); else labelsRef.current.delete('portal'); }}
        onClick={() => walkTo(portalAt(area)!.point)} aria-label="마을 포탈까지 걸어가기">포탈</button>}
      <WorldPops pops={pops} />
      <div className="ar-plate" data-testid="area-plate">
        <strong>{area === 'mine' ? `광산 ${floorNo}층` : region.name}</strong>
        <span>
          {mineInfo
            ? mine.ladder
              ? '사다리가 보여요 · 아래층으로 내려갈 수 있어요'
              : `바위 ${Math.min(brokenHere, ladderNeed)}/${ladderNeed} 깨면 사다리가 나와요`
            : region.tagline}
        </span>
        {mineInfo && (
          <span className="ar-plate-sub">
            <Pickaxe size={12} aria-hidden="true" /> 곡괭이 {mine.pickaxe}단계 · 가장 깊이 {mine.deep}층
            {floor.vein ? ' · 오늘의 광맥 층' : mine.vein ? ` · 오늘의 광맥 ${mine.vein}층` : ''}
            {mine.lift ? ` · 승강기 ${LIFT_EVERY}층마다` : ''}
          </span>
        )}
      </div>
      {!ready && !failed && (
        <output className="ar-loading">
          <LoaderCircle size={17} className="l-spin" aria-hidden="true" /> {josa(region.name, '으로/로')} 가는 중…{loadPct < 1 ? ` ${Math.round(loadPct * 100)}%` : ''}
        </output>
      )}
      {failed && (
        <div className="ar-loading" role="alert">
          이 기기에서는 3D 화면을 열 수 없어요.
        </div>
      )}
      {action && !paused && (
        <ActionButton
          className="ar-action"
          kind={kind}
          label={action.label}
          disabled={'disabled' in action && !!action.disabled}
          shortcut={keyLabel(keys.action)}
          onPress={() => act(action)}
        />
      )}
      <WalkHints className="ar-hint" />
      {(districtId || area === 'hill' || area === 'woods') && (
        <DistrictMinimap
          area={area}
          weekday={(day + 4) % 7}
          players={players}
          self={self}
          where={() => live.current.point}
          residents={() => residentsRef.current}
          onGo={walkTo}
        />
      )}
    </div>
  );
}
/** Where the log gate sits (for the village's "가 보기"). */
export const AREA_LOG = HILL_LOG;
