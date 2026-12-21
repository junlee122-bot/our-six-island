'use client';
/* oxlint-disable jsx-a11y/no-noninteractive-tabindex */
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import {
  ArrowRight,
  DoorOpen,
  Dices,
  Footprints,
  House,
  Landmark,
  Compass,
  Map as MapIcon,
  Minus,
  Plus,
  LocateFixed,
  RotateCcw,
  Sun,
  Moon,
  Sunrise,
  Sunset,
  X,
  Send,
  Trees,
  Sprout,
  Shirt,
  Apple,
  Store,
  Mail,
  MessageCircle,
  Leaf,
  Bug,
  ClipboardList,
  Droplets,
  Sparkles,
  Anvil,
  Axe,
  Pickaxe,
  Wine,
  KeyRound,
  Armchair,
} from './ui/icons';
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import type { LoungeSave } from './lounge-look';
import type { LoungePlayer } from './lounge-room';
import { ACTORS } from './lounge-roster';
import { loungeSprites } from './lounge-sprites';
import { reactionInfo, REACTION_TTL } from './lounge-reactions';
import {
  advanceLocomotion,
  advanceRemoteLocomotion,
  initialLocomotion,
  RUN_SPEED_MULTIPLIER,
  type LocomotionState,
} from './lounge-locomotion';
import { applyTalkPose, facePartner, talkPose, talkStance } from './lounge-talk-stance';
import { walkFrameSeconds } from './lounge-walk-route';
import { TravelResolution } from './lounge-travel-resolution';
import { FrameSchedule } from './lounge-frame-schedule';
import { LOUNGE_MODELS } from './lounge-model-assets';
import {
  VILLAGE_ACTOR_HEIGHT,
  advanceCameraFocus,
  villageCameraFrame,
} from './lounge-village-camera';
import {
  buildVillageWorld,
  VILLAGE_LAMP_GLOW,
  VILLAGE_SEASON_MATERIALS,
  type VillageWorld,
} from './lounge-village-world';
import { batchVillageScenery } from './lounge-village-static';
import { VillageTransforms, mapAntialias } from './lounge-map-render';
import { VillageLifeLayer } from './lounge-village-life-3d';
import { addVillageCopies, renderVillage, updateVillageInstances } from './lounge-village-instances';
import { VillageWatersLayer } from './lounge-village-waters';
import { VillageValleyLayer } from './lounge-village-valley';
import { onVillageBridge, villageSurface } from './lounge-village-trail';
import { FootprintTrail } from './lounge-footprints';
import { ToolLayer } from './lounge-tool-layer';
import type { ToolActions } from './lounge-tool-pose';
import { VillageSeasonLayer } from './lounge-village-season-3d';
import { VillageIceLayer } from './lounge-village-ice-3d';
import { VillageBackdrop } from './lounge-village-backdrop';
import { wetWord } from './lounge-life-ui';
import { VillageKarchiveLayer } from './lounge-village-karchive';
import { VillageGrowthLayer } from './lounge-village-growth-3d';
import { VillageShopsLayer } from './lounge-village-shops';
import { VillageDistrictGates } from './lounge-village-districts-3d';
import { portalAt } from './lounge-portals';
import { addPortalStone } from './lounge-portal-3d';
import { ResidentLayer } from './lounge-npc-figures';
import { newBehaviorMemory, residentFrames } from './lounge-npc-behavior';
import { companionBubbles, companionNpcs, companionSpots, companionStep } from './lounge-companion-scene';
import { npcsIn, npcSpot } from './lounge-npc-schedule';
import { VILLAGE_CAMERA_OFFSET, VILLAGE_CHIBI, VILLAGE_FIGURE_BODY, VILLAGE_RESIDENT_HEIGHT, applyVillageLight, clampFollowTarget, figureNearView, villageFigureGeometry, villageFigureTint, villageLightAt, villageSkyBackground } from './lounge-village-view';
import { VIEW_PITCH, VILLAGE_FIGURE_HEIGHT } from './lounge-village-camera';
import { NPCS, type NpcId } from './lounge-npc-data';
import { BUILT_DISTRICTS, DISTRICTS, DISTRICT_IDS, DISTRICT_PREFETCH_RADIUS, districtOpen, gateDistance, goalProgressText, type DistrictId } from './lounge-districts';
import { REGIONS, VILLAGE_GATE } from './lounge-areas';
import { LOCKED_NOTICE_MS, arrivalPoint, doorClock, inward, routeGoesThrough, walksInto, type Doorway } from './lounge-map-doors';
import { prefetchDistrict } from './lounge-district-models';
import { weatherOf } from './lounge-calendar';
// 낚시 FX8: the rod and its 꾸미기 in the hand of whoever is fishing.
import { fishingActors, makeRodHold, setRodHold, type RodHold } from './lounge-fish-rod-3d';
import './lounge-npc-figures.css';
import { venuesFromView } from './lounge-venue-data';
import { NODE_INFO, type NodeKind } from './lounge-growth-data';
import {
  BOARD_FRONT,
  FISH_STAND,
  MUSEUM_FRONT,
  SPAWN_POINTS,
  bobberPoint,
  feteSpot,
} from './lounge-village-spots';
import { birthdayNames } from './lounge-birthday';
import { FISH_SPOTS, SPAWN_SPOTS, SPOT_INFO, type Spot } from './lounge-items';
import { fishCandidates, itemName, spotBlock } from './lounge-life-plus';
import {
  DAY_PHASE_LABEL,
  FRUIT_TREE_POINTS,
  FARM_REACH,
  farmBed,
  farmBedRect,
  farmBeds,
  farmDistance,
  farmFront,
  plotAt,
  npcLine,
  npcPose,
  plotsForActor,
  plotExtras,
  type DayPhase,
} from './lounge-village-life';
import {
  CROP_INFO,
  FRUIT_TREES,
  plotStage,
  type LifeView,
} from './lounge-life';
// 텃밭 확장: growth stages and yard fixtures / machines for the 3D farm.
import { growthStage } from './lounge-farm';
import { yardFarms } from './lounge-farm-3d';
import { loungeAudio } from './lounge-audio';
import {
  villageAction,
  villageActionKey,
  type VillageAction,
  type VillageSpot,
} from './lounge-village-actions';
import { TalkBookPreload } from './lounge/npc-talk-books';
import { ActionButton } from './lounge/ActionButton';
import { CropStageArt, ItemIcon, QualityStar } from './lounge/ItemIcon';
import { Glyph } from './lounge/field-glyphs';
import { KeyHint } from './ui/KeyHint';
import { moodTagStyle } from './lounge/mood-glyphs';
import './lounge/farm-fish.css';
import { lookFor, rememberLook } from './lounge/friend-looks';
import { useServerClock } from './lounge/use-server-clock';
import { boundAction, boundDirection, sceneKeyTarget } from './lounge-scene-keys';
import { getSettings, onSettingsChange, qualityProfile, useSettings } from './lounge-settings';
import { keyLabel } from './lounge-keybinds';
import {
  villageHoverTarget,
  villagePlaceOnRay,
  type VillageHover,
} from './lounge-village-hover';
import { VillageLifeList } from './lounge/VillageSimple';
import {
  villageCanEnterPlace,
  villageNearbyEntrance,
  type NearbyVillageEntrance,
} from './lounge-village-entrance';
import {
  VILLAGE_BOUNDS,
  VILLAGE_DECOR,
  VILLAGE_DISTRICTS,
  VILLAGE_RIVER,
  VILLAGE_PATHS,
  VILLAGE_DOOR_HEIGHT,
  VILLAGE_PLACES,
  VILLAGE_START,
  VILLAGE_ORCHARD,
  VILLAGE_FURNISHINGS,
  VILLAGE_MARKET,
  VILLAGE_POND,
  VILLAGE_BEACH,
  VILLAGE_FALLS,
  VILLAGE_HARBOR,
  VILLAGE_LAKE,
  VILLAGE_PIER,
  VILLAGE_ROCKS,
  VILLAGE_YARDS,
  villageYard,
  yardPlotCenter,
  VILLAGE_MUSEUM,
  VILLAGE_BOARD,
  villageCanWalk,
  villageFromNetwork,
  villageHouseScale,
  villageToNetwork,
  villagePath,
  villageStep,
  type VillageDestination,
  type VillagePlace,
  type VillagePoint,
} from './lounge-village-layout';
import { villageFriendPins, villageFriendGroups, type VillageFriendPin } from './lounge-village-minimap';
import { FrameCost, fishingFrameDue } from './lounge-fishing-frames';
import { useMinimapOpen } from './lounge-minimap-state';
import './lounge-minimap.css';
import './lounge-village.css';
import './lounge/birthday.css';
import './lounge/day-end.css';
import { ZZZ_MS } from './lounge-myday';
import { RemoteTrack } from './lounge-remote-track';
import { WorldPops, useWorldPops, type WorldPopBirth } from './lounge/WorldPops';
import { farmViewFx } from './lounge-world-pops';

type ChatLine = { id: string; actor: number; text: string };

/** Forage spots by id (재능 산나물 눈 minimap markers). */
const SPAWN_BY_ID = Object.fromEntries(SPAWN_SPOTS.map((s) => [s.id, s]));
/** Compact overview / minimap name: "도원", "회관", "카지노", "분장실". */
const PLACE_SHORT: Record<VillagePlace['kind'], string> = {
  home: '',
  hall: '회관',
  casino: '카지노',
  wardrobe: '미용실',
  bank: '은행',
  tavern: '주점',
  realty: '부동산',
  furniture: '가구점',
};
function placeShortName(place: VillagePlace) {
  return place.kind === 'home' ? ACTORS[place.actor ?? 0] : PLACE_SHORT[place.kind];
}
function PlaceIcon({ place, size = 12 }: { place: VillagePlace; size?: number }) {
  const Icon =
    place.kind === 'home'
      ? House
      : (place.kind === 'hall' || place.kind === 'bank')
        ? Landmark
        : place.kind === 'casino'
          ? Dices
          : place.kind === 'tavern'
            ? Wine
            : place.kind === 'realty'
              ? KeyRound
              : place.kind === 'furniture'
                ? Armchair
                : Shirt;
  return (
    <Icon
      className="hv-place-icon"
      size={size}
      aria-hidden="true"
      style={{ color: place.roofColor }}
    />
  );
}
/**
 * The minimap keeps framing the lived-in hub (100 × 80, as before the hub
 * grew to 112 × 88) so the homes' pins do not crowd each other; the district
 * gates on the rim are pinned at the map's edge (miniEdge).
 */
const MINI_BOX = { x: -50, y: -40, w: 100, h: 80 };
const miniEdge = (p: { x: number; z: number }) => ({
  x: Math.max(MINI_BOX.x + 1.5, Math.min(MINI_BOX.x + MINI_BOX.w - 1.5, p.x)),
  z: Math.max(MINI_BOX.y + 1.5, Math.min(MINI_BOX.y + MINI_BOX.h - 1.5, p.z)),
});
/** Building labels (walking): only the nearest place within this many world
 *  units of its footprint is named; the next one takes over past HANDOFF. */
const LABEL_NEAR = 4.2,
  LABEL_HANDOFF = 0.8;
type Props = {
  tools?: ToolActions;
  save: LoungeSave;
  players: LoungePlayer[];
  self: string;
  initialPosition?: VillagePoint;
  /** Village-scope chat; the newest line per friend floats above their head. */
  chat?: readonly ChatLine[];
  onMove: (x: number, y: number) => void;
  onEnter: (destination: VillageDestination, place: VillagePlace) => void;
  /** Kept for compatibility; the header now owns the friends list. */
  onFriends?: () => void;
  onRequest: () => void;
  /** Life state (farms, fruit timers, mail, statuses) from the latest response. */
  life?: LifeView | null;
  /** Server clock minus local clock (NPC schedule and timers agree across clients). */
  clockOffset?: number;
  /** Village lighting follows the game clock (settings toggle). */
  dayNight?: boolean;
  onFarm?: () => void;
  onShop?: () => void;
  onMail?: () => void;
  onPick?: (tree: string) => void;
  /** '놀러 가기' at a friend's door. */
  onVisit?: (actor: number) => void;
  /** People inside each building (place id → count), for "회관 · 안에 N명". */
  areaCounts?: Readonly<Record<string, number>>;
  /** The door within reach changed: preload that building's scene. */
  onNear?: (place: VillagePlace | null) => void;
  // Life expansion (LIFE-B).
  /** 낚시하기 at the river, the pond or the sea pier. */
  onFish?: (spot: Spot) => void;
  /** 낚시 FX5: 얼음 끌로 구멍 뚫기 on the frozen 호수·연못. */
  onIceDrill?: () => void;
  /** 줍기 / 잡기 at today's forage or bug spawn. */
  onSpawn?: (spot: string, mode: 'forage' | 'bug', item: string) => void;
  onMuseum?: () => void;
  onBoard?: () => void;
  onWaterFriend?: (actor: number) => void;
  /** VILL-2: a click on one of my plots within reach tends that plot. */
  onPlot?: (index: number) => void;
  onWish?: () => void;
  /** The festival booth (C-6). */
  onFete?: () => void;
  /** 생일 잔치: the plaza cake (its 축하 방명록). */
  onCake?: () => void;
  /** 성장 P1: the blacksmith's door (ruined before 대장간 재건). */
  onForge?: () => void;
  /** 성장 P1: chop / smash one of today's material nodes. */
  onNode?: (id: string, kind: NodeKind) => void;
  /** 성장 P2: the north gate up to 뒷산. */
  onGate?: () => void;
  /** A district gate on the rim (시장 거리 open; the rest say what opens them). */
  onDistrict?: (id: DistrictId) => void;
  /** 친구에게 가기 signpost by the plaza board. */
  onSignpost?: () => void;
  onPortal?: () => void;
  /** Talking to a resident walking about the hub. */
  onResident?: (npc: NpcId) => void;
  /** Talking to an offline friend: true when they had something to ask (request card). */
  onTalk?: (actor: number) => void;
  /** The selected hotbar item (the farm action follows it). */
  tool?: string;
  /** The fishing bobber: where and in which phase. */
  fishing?: { spot: Spot; phase: 'casting' | 'wait' | 'bite' | 'reeling' | 'fight' | 'result' } | null;
  /** Weather particles and falling leaves (settings + reduced motion). */
  seasonFx?: boolean;
};
/** " · 박물관 물고기 7/12종" for a locked gate's hint (lounge-district-unlocks.ts). */
function goalText(id: DistrictId, life: LifeView | null | undefined) {
  const g = life?.districts?.goals;
  if (!g) return '';
  return id === 'market' || id === 'farm' || !g[id] ? '' : ` · ${goalProgressText(id, g)}`;
}
type Direction = 'up' | 'down' | 'left' | 'right';
const WALK_SPEED = 5.2;
const CAMERA_OFFSET = VILLAGE_CAMERA_OFFSET;
const BUBBLE_MS = 5000;

/* ------------------------------------------------------------------ */
/* Module-level caches: re-entering the village reuses parsed models,  */
/* the built world and one WebGL renderer instead of rebuilding all.   */
/* ------------------------------------------------------------------ */

let gltfLoader: GLTFLoader | null = null;
const modelCache = new Map<string, Promise<THREE.Group>>();
/** Zone-owned assets must never resolve from the shared source cache. */
function loadUncached(url: string) {
  gltfLoader ??= new GLTFLoader();
  return gltfLoader.loadAsync(url).then((gltf) => gltf.scene);
}
function loadModel(url: string) {
  let job = modelCache.get(url);
  if (!job) {
    job = loadUncached(url);
    job.catch(() => modelCache.delete(url));
    modelCache.set(url, job);
  }
  return job;
}

type WorldState = {
  root: THREE.Group;
  world: VillageWorld;
  /** Terrain + resident homes: the first frame waits only for these. */
  houses: Promise<void>;
  /** Everything else, added progressively; false when any prop failed. */
  props: Promise<boolean>;
  loaded: Record<string, string>;
  listeners: Set<() => void>;
  hemi: THREE.HemisphereLight;
  sun: THREE.DirectionalLight;
  life: VillageLifeLayer;
  season: VillageSeasonLayer;
  /** 낚시 FX5: winter ice on the 호수·연못, ice holes, 어군 거품. */
  ice: VillageIceLayer;
  /** kArchive civic set (greenhouse, museum, hall, stage, pier…). */
  karchive: VillageKarchiveLayer;
  /** VILL-2 fishing waters (falls, lake, rapids, beach, rocks, harbor). */
  waters: VillageWatersLayer;
  /** VILL-2 kArchive valley set (yard props, spot props, nature, 팔각정). */
  valley: VillageValleyLayer;
  /** 성장 P1: the blacksmith and today's material nodes. */
  growth: VillageGrowthLayer;
  /** 허풍 주점 · 범마을 부동산 · 나무결 가구점 buildings. */
  shops: VillageShopsLayer;
  /** D17: forest floor, pines and hills past the rim (no sky band at the top). */
  backdrop: VillageBackdrop;
  /** The five district gates on the rim (2026-09-30). */
  gates: VillageDistrictGates;
};
let villageWorld: WorldState | null = null;

function fitModel(
  source: THREE.Group,
  point: VillagePoint,
  size: { w: number; d: number; h: number },
  baseY: number,
  rotation = 0,
) {
  const object = source.clone(true);
  object.rotation.y = rotation;
  object.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(object),
    measured = bounds.getSize(new THREE.Vector3());
  const scale = Math.min(
    size.w / measured.x,
    size.h / measured.y,
    size.d / measured.z,
  );
  if (!Number.isFinite(scale) || scale <= 0)
    throw new Error('Invalid village model bounds');
  object.scale.multiplyScalar(scale);
  return placeOnGround(object, point, baseY);
}
function placeOnGround(
  object: THREE.Object3D,
  point: VillagePoint,
  baseY: number,
) {
  object.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(object);
  const center = bounds.getCenter(new THREE.Vector3());
  object.position.x += point.x - center.x;
  object.position.y += baseY - bounds.min.y;
  object.position.z += point.z - center.z;
  object.traverse((child) => {
    if (child instanceof THREE.Mesh) {
      child.castShadow = true;
      child.receiveShadow = true;
    }
  });
  return object;
}

/** Grass top is ~0.026; props rest on it instead of floating at path height. */
const GROUND_Y = 0.03;

/** Starts building the village (models, terrain) before it is shown. */
export function preloadVillage() {
  getVillageWorld();
}

function getVillageWorld(): WorldState {
  if (villageWorld) return villageWorld;
  const root = new THREE.Group();
  root.name = 'village-root';
  const hemi = new THREE.HemisphereLight('#fff4d9', '#81936d', 2.25);
  root.add(hemi);
  const sun = new THREE.DirectionalLight('#fff3d3', 3.0);
  sun.position.set(-20, 34, 25);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  // Covers the 112 × 88 hub (2026-09-30) from the sun's slant.
  Object.assign(sun.shadow.camera, {
    left: -74,
    right: 74,
    top: 64,
    bottom: -64,
    near: 1,
    far: 130,
  });
  // Instance culling runs before Three allocates the first shadow map.
  sun.shadow.camera.updateProjectionMatrix();
  sun.shadow.bias = -0.0005;
  sun.shadow.normalBias = 0.06;
  root.add(sun);
  const world = buildVillageWorld(root);
  const backdrop = new VillageBackdrop(root);
  const life = new VillageLifeLayer(root);
  life.setLampGlowMaterial(VILLAGE_LAMP_GLOW);
  const season = new VillageSeasonLayer(root);
  const ice = new VillageIceLayer(root);
  const karchive = new VillageKarchiveLayer(root);
  const waters = new VillageWatersLayer(root);
  const valley = new VillageValleyLayer(root);
  const growth = new VillageGrowthLayer(root);
  const shops = new VillageShopsLayer(root);
  const gates = new VillageDistrictGates(root);
  addPortalStone(root, 'village');
  batchVillageScenery(root, VILLAGE_SEASON_MATERIALS);
  const listeners = new Set<() => void>();
  const loaded: Record<string, string> = {};
  const changed = (id: string) => {
    loaded[id] = 'loaded';
    for (const listener of listeners) listener();
  };
  const add = (object: THREE.Object3D, id: string) => {
    root.add(object);
    changed(id);
  };

  // Resident homes: every model is scaled so its door is VILLAGE_DOOR_HEIGHT.
  const houseUrls = {
    cottage: LOUNGE_MODELS.cottage,
    cornerHouse: LOUNGE_MODELS.cornerHouse,
    courtyardHouse: LOUNGE_MODELS.courtyardHouse,
  } as const;
  const houseJobs = VILLAGE_PLACES.filter(
    (place) => place.kind === 'home' && place.model,
  ).map(async (place) => {
    const source = await loadModel(houseUrls[place.model!]);
    const object = source.clone(true);
    object.scale.setScalar(villageHouseScale(place.model!));
    placeOnGround(object, place, GROUND_Y);
    add(object, `house${place.actor}`);
    const fallback = root.getObjectByName('village-building-' + place.id);
    if (fallback) fallback.visible = false;
  });
  const houses = Promise.allSettled(houseJobs).then(() => undefined);

  // Everything else streams in after the first frame.
  const terrace = [
    { id: 'sofa', url: LOUNGE_MODELS.sofa, x: -8.7, z: 7.1, y: 0.39, w: 2.6, h: 1.65, d: 1.15 },
    { id: 'table', url: LOUNGE_MODELS.coffeeTable, x: -8.7, z: 8.55, y: 0.39, w: 1.65, h: 0.76, d: 0.8 },
    { id: 'tulips', url: LOUNGE_MODELS.tulips, x: -8.95, z: 8.55, y: 1.01, w: 0.46, h: 0.6, d: 0.45 },
    { id: 'chair', url: LOUNGE_MODELS.chair, x: -6.4, z: 8, y: 0.39, w: 0.85, h: 1.4, d: 0.85, r: -Math.PI / 2 },
    { id: 'bookshelf', url: LOUNGE_MODELS.bookshelf, x: -6.1, z: 6.9, y: 0.39, w: 0.85, h: 1.75, d: 0.5 },
  ];
  // Fit a static model once per footprint, preserving individual IDs for
  // loading diagnostics and the original layout for picking and collision.
  const repeated = new Map<string, {
    url: string; size: { w: number; d: number; h: number };
    points: (VillagePoint & { id: string })[];
  }>();
  const copy = (url: string, at: VillagePoint, id: string, w: number, d: number, h: number) => {
    const key = [url, w, d, h].join('|');
    const point = { x: at.x, z: at.z, id };
    const group = repeated.get(key);
    if (group) group.points.push(point);
    else repeated.set(key, { url, size: { w, d, h }, points: [point] });
  };
  for (const item of VILLAGE_DECOR)
    if (item.kind === 'hydrangea') copy(LOUNGE_MODELS.hydrangea, item, `garden${item.home}`, 0.9, 0.8, 0.85);
  VILLAGE_ORCHARD.forEach((p, i) => copy(LOUNGE_MODELS.fruitTree, p, `fruitTree${i}`, 2.8, 2.8, 4));
  for (const prop of VILLAGE_FURNISHINGS)
    copy(LOUNGE_MODELS[prop.model], prop, prop.id, prop.width, prop.depth, prop.height);
  const propJobs = houses.then(() =>
    Promise.allSettled([
      ...terrace.map(async (item) => {
        const source = await loadModel(item.url);
        add(
          fitModel(source, item, { w: item.w, d: item.d, h: item.h }, item.y, item.r),
          item.id,
        );
      }),
      ...Array.from(repeated.values(), async ({ url, size, points }) => {
        const source = await loadModel(url);
        const object = fitModel(source, { x: 0, z: 0 }, size, GROUND_Y);
        addVillageCopies(root, object, points, points[0].id);
        for (const p of points) changed(p.id);
      }),
      ...karchive.load(loadModel, changed),
      ...valley.loadAll(loadModel, changed, loadUncached),
      ...life.loadFarm(loadModel, changed),
      ...growth.load(loadModel, changed),
      ...shops.loadAll(loadModel, changed),
    ]),
  );
  const props = propJobs.then((results) =>
    results.every((result) => result.status === 'fulfilled'),
  );
  villageWorld = {
    root,
    world,
    houses,
    props,
    loaded,
    listeners,
    hemi,
    sun,
    life,
    season,
    ice,
    karchive,
    waters,
    valley,
    growth,
    shops,
    gates,
    backdrop,
  };
  return villageWorld;
}

let sharedRenderer: THREE.WebGLRenderer | null = null;
let sharedAntialias = true;
function acquireRenderer() {
  const antialias = mapAntialias(getSettings().quality);
  if (sharedRenderer && sharedAntialias === antialias && !sharedRenderer.getContext().isContextLost())
    return sharedRenderer;
  if (sharedRenderer) {
    sharedRenderer.dispose();
    sharedRenderer = null;
  }
  const renderer = new THREE.WebGLRenderer({
    antialias,
    alpha: true,
    powerPreference: 'low-power',
  });
  const quality = qualityProfile(getSettings().quality);
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, quality.pixelRatio));
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.12;
  renderer.shadowMap.enabled = quality.shadows;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.shadowMap.autoUpdate = false;
  renderer.shadowMap.needsUpdate = true;
  const canvas = renderer.domElement;
  canvas.className = 'hv-canvas';
  canvas.setAttribute('aria-hidden', 'true');
  sharedRenderer = renderer;
  sharedAntialias = antialias;
  return renderer;
}

/* Upright character plane (yaw only), like the bedroom walk room: a
   screen-facing Sprite leans back ~0.9 units and sinks into walls. Shared
   with the districts (lounge-village-view.ts). */
const FIGURE_CANVAS = VILLAGE_FIGURE_BODY;
/** How high above the soles a head is, as a vertical offset the camera sees (labels, bubbles). */
const FIGURE_HEIGHT = VILLAGE_FIGURE_HEIGHT / Math.cos(VIEW_PITCH);
const getFigureGeometry = villageFigureGeometry;

function disposeObject(root: THREE.Object3D) {
  const shared = getFigureGeometry();
  root.traverse((object) => {
    const mesh = object as THREE.Mesh;
    if (mesh.geometry && mesh.geometry !== shared) mesh.geometry.dispose();
    if (mesh.material)
      for (const material of Array.isArray(mesh.material)
        ? mesh.material
        : [mesh.material]) {
        for (const value of Object.values(material))
          if (value instanceof THREE.Texture) value.dispose();
        material.dispose();
      }
  });
}

/** NPC friends wait beside (not on) their own front step. */
function npcPoint(actor: number): VillagePoint {
  const place = VILLAGE_PLACES.find((item) => item.actor === actor);
  if (!place) return { ...VILLAGE_START };
  for (const dx of [1.3, -1.3, 2])
    for (const dz of [0.4, 0.9]) {
      const point = { x: place.entry.x + dx, z: place.entry.z + dz };
      if (villageCanWalk(point)) return point;
    }
  return { ...place.entry };
}


/** Village presence uses the 'village' area; its coordinates map onto the island. */
export function Village3D(props: Props) {
  const latest = useRef(props);
  useLayoutEffect(() => {
    latest.current = props;
  }, [props]);
  const hostRef = useRef<HTMLDivElement>(null),
    labelsRef = useRef<HTMLDivElement>(null);
  const miniSelfRef = useRef<SVGCircleElement>(null);
  const routeRef = useRef<HTMLOutputElement>(null);
  const requestedPlace = useRef<VillagePlace | null>(null);
  const directions = useRef(new Set<Direction>());
  const shiftHeld = useRef(false);
  const controls = useRef<{
    go: (place: VillagePlace) => void;
    enter: (place: VillagePlace) => void;
    zoom: (delta: number) => void;
    home: () => void;
    overview: () => void;
    visit: (point: VillagePoint) => void;
    stop: () => void;
    act: (action: VillageAction) => void;
  } | null>(null);
  const [state, setState] = useState<
    'loading' | 'ready' | 'partial' | 'unavailable' | 'lost'
  >('loading');
  const [attempt, setAttempt] = useState(0);
  const [selected, setSelected] = useState<VillagePlace | null>(null),
    [directory, setDirectory] = useState(false),
    [nearby, setNearby] = useState<NearbyVillageEntrance | null>(null);
  const [district, setDistrict] = useState<string | null>(null);
  const panels = useRef({ directory: false, selected: false });
  useLayoutEffect(() => {
    panels.current = { directory, selected: !!selected };
  });
  const nearbyId = useRef<string | null>(null);
  const [action, setAction] = useState<VillageAction | null>(null);
  const [phase, setPhase] = useState<DayPhase>('day');
  const [miniOpen, setMiniOpen] = useMinimapOpen();
  const [miniExpanded, setMiniExpanded] = useState(false);
  const friendPins = villageFriendPins(props.players, props.self);
  // 생일 잔치: "오늘 생일" next to today's birthday friends on the map.
  const bdayToday = props.life?.birthday?.today ?? [];
  const bdayNote = (actor: number) => (bdayToday.includes(actor) ? ' · 오늘 생일' : '');
  const friendGroups = villageFriendGroups(friendPins, (miniExpanded ? 400 : 260) / MINI_BOX.w);
  const [friendGroup, setFriendGroup] = useState<string | null>(null);
  const shownFriends = friendGroups.find((group) => group.key === friendGroup);
  const onFriendKey = (e: { key: string; preventDefault: () => void; stopPropagation: () => void }) => {
    if (e.key === 'Escape' && shownFriends) { e.preventDefault(); e.stopPropagation(); setFriendGroup(null); }
  };
  /** The plot under the mouse (wooden tag) and the harvest pops (VILL-2). */
  const [plotTag, setPlotTag] = useState<{ actor: number; index: number } | null>(null);
  const plotTagRef = useRef<HTMLDivElement>(null);
  const [pops, pushPops] = useWorldPops();
  const uiFns = useRef({ setPlotTag, pushPops });
  const [{ keys }] = useSettings();
  const actionKey = keyLabel(keys.action);
  /** Nearest building (minimap highlight), updated only when it changes. */
  const [nearestPlace, setNearestPlace] = useState<string | null>(null);
  // Ready crops / ripe trees for the farm label and the directory, refreshed
  // exactly when the next one becomes ready (server clock).
  const lifeClock = useServerClock(
    props.clockOffset ?? 0,
    [
      ...(props.life?.me.farm.map((p) => p.readyAt) ?? []),
      ...FRUIT_TREES.map((t) => props.life?.me.fruitReadyAt?.[t] ?? 0),
    ],
    60_000,
  );
  const readyCount = (props.life?.me.farm ?? []).filter(
    (p) => p.crop && (p.readyAt ?? Infinity) <= lifeClock,
  ).length;
  const ripeTrees = props.life
    ? FRUIT_TREES.filter((t) => (props.life?.me.fruitReadyAt?.[t] ?? 0) <= lifeClock).length
    : 0;
  // Keep a friend's outfit for when they are offline (NPCs, mail avatars).
  useEffect(() => {
    for (const p of props.players)
      if (!p.id.startsWith('friend-')) rememberLook(p.actor, p.look);
  }, [props.players]);
  // Onboarding / directory "내 텃밭으로 가 보기".
  useEffect(() => {
    const guide = () => {
      const bed = farmBed(latest.current.save.actor);
      if (bed) controls.current?.visit(farmFront(bed));
    };
    window.addEventListener('bumtadew:guide-farm', guide);
    // "가 보기" from the life panels (museum, board, fishing spots…).
    const go = (e: Event) => {
      const p = (e as CustomEvent<VillagePoint>).detail;
      if (p && Number.isFinite(p.x) && Number.isFinite(p.z)) controls.current?.visit(p);
    };
    window.addEventListener('bumtadew:go', go);
    // Esc closes an open panel here before the Esc menu opens.
    const escape = (e: Event) => {
      const open = panels.current;
      if (!open.directory && !open.selected) return;
      e.preventDefault();
      if (open.directory) setDirectory(false);
      else setSelected(null);
    };
    window.addEventListener('bumtadew:escape', escape);
    return () => {
      window.removeEventListener('bumtadew:escape', escape);
      window.removeEventListener('bumtadew:guide-farm', guide);
      window.removeEventListener('bumtadew:go', go);
    };
  }, []);
  // The door prompt ("회관 · 안에 2명") and the action button's context.
  const doorPlace =
    action?.target.type === 'door'
      ? action.target.entrance.place
      : !action
        ? (nearby?.place ?? null)
        : null;
  const doorCount =
    doorPlace && props.areaCounts ? (props.areaCounts[doorPlace.id] ?? 0) : undefined;
  const actionDetail = doorPlace
    ? doorPlace.name + (doorCount ? ` · 안에 ${doorCount}명` : '')
    : action?.target.type === 'spot' && action.target.spot.kind === 'npc'
      ? ACTORS[action.target.spot.actor]
      : undefined;
  const actionDisabled =
    action?.target.type === 'spot' &&
    action.target.spot.kind === 'tree' &&
    (!props.life ||
      (props.life.me.fruitReadyAt?.[action.target.spot.id] ??
        action.target.spot.readyAt) > lifeClock);
  // Preload the building I am about to enter (chunk + art).
  const nearPlaceId = nearby?.place.id ?? null;
  useEffect(() => {
    latest.current.onNear?.(
      nearPlaceId ? (VILLAGE_PLACES.find((p) => p.id === nearPlaceId) ?? null) : null,
    );
  }, [nearPlaceId]);
  const select = (place: VillagePlace) => {
    if (latest.current.fishing) return;
    requestedPlace.current = place;
    setDistrict(null);
    setSelected(place);
    setDirectory(false);
    controls.current?.go(place);
  };
  const followFriend = (friend: VillageFriendPin) => {
    const place = VILLAGE_PLACES.find((p) => p.id === friend.placeId);
    if (place) select(place); else controls.current?.visit(friend.point);
    setFriendGroup(null);
  };

  useEffect(() => {
    const frame = requestAnimationFrame(() => {
      const active = document.activeElement;
      if (
        !document.querySelector('dialog[open]') &&
        (!active || active === document.body || !active.isConnected)
      )
        hostRef.current?.focus({ preventScroll: true });
    });
    return () => cancelAnimationFrame(frame);
  }, []);

  useEffect(() => {
    const host = hostRef.current!;
    const labels = labelsRef.current!;
    const activeDirections = directions.current;
    let disposed = false,
      frame = 0,
      visible = true,
      contextLost = false,
      assetsReady = false;
    let renderer: THREE.WebGLRenderer;
    try {
      renderer = acquireRenderer();
    } catch {
      queueMicrotask(() => {
        if (!disposed) setState('unavailable');
      });
      return () => {
        disposed = true;
      };
    }
    const canvas = renderer.domElement;
    host.insertBefore(canvas, host.firstChild);
    const world = getVillageWorld();
    const scene = new THREE.Scene();
    scene.add(world.root);
    const transforms = new VillageTransforms(scene, world.root);
    const prints = new FootprintTrail(scene, 'village');
    renderer.shadowMap.needsUpdate = true;
    let assetsChanged = true, shadowPending = false, nextShadow = 0;
    const syncLoaded = () => {
      if (disposed) return;
      // Several copies of the same model can finish in one turn.
      // Flush labels once and coalesce the expensive whole-island shadow.
      assetsChanged = shadowPending = true;
      transforms.invalidate();
      needsRender = true;
    };
    world.listeners.add(syncLoaded);
    const camera = new THREE.OrthographicCamera(-36, 36, 24, -24, 0.1, 180);
    const target = new THREE.Vector3(0, 0, 0),
      startTarget = target.clone(),
      desiredTarget = target.clone();
    let followZoom = villageCameraFrame(
      host.clientWidth,
      host.clientHeight,
      VILLAGE_BOUNDS.width,
      VILLAGE_BOUNDS.depth,
    ).followZoom;
    let zoom = followZoom,
      desiredZoom = zoom;
    let follow = true;
    const aimAt = (out: THREE.Vector3, at: VillagePoint) => {
      out.set(at.x, 0, at.z - 1.2);
      clampFollowTarget(out, at, camera.right / desiredZoom, camera.top / desiredZoom);
    };
    const zoomLimit = () => Math.max(8, followZoom * 1.7);
    const safePosition = (point: VillagePoint): VillagePoint =>
      villageCanWalk(point)
        ? { ...point }
        : (villagePath(VILLAGE_START, point).at(-1) ?? { ...VILLAGE_START });
    // Spawn on the plaza, or just outside the building we are leaving; the
    // server's stale presence coordinates are never used for our own start.
    let position: VillagePoint = safePosition(
      latest.current.initialPosition ?? VILLAGE_START,
    );
    target.set(position.x, 0, position.z - 1.2);
    desiredTarget.copy(target);
    let path: VillagePoint[] = [];
    let entryIntent: VillagePlace | null = null;
    let lastEntranceCheck = -1000;
    let width = host.clientWidth,
      height = host.clientHeight;
    let needsRender = true;
    const reduced = matchMedia('(prefers-reduced-motion: reduce)');

    const marker = new THREE.Mesh(
      new THREE.RingGeometry(0.33, 0.43, 40),
      new THREE.MeshBasicMaterial({
        color: '#fff2b5',
        transparent: true,
        opacity: 0.95,
        side: THREE.DoubleSide,
        depthWrite: false,
      }),
    );
    marker.rotation.x = -Math.PI / 2;
    marker.visible = false;
    scene.add(marker);
    const goTo = (
      point: VillagePoint,
      enterWhenNear: VillagePlace | null = null,
    ) => {
      if (latest.current.fishing) return;
      entryIntent = enterWhenNear;
      path = villagePath(position, point);
      const end = path.at(-1);
      if (!end) entryIntent = null;
      marker.visible = !!end;
      if (end) marker.position.set(end.x, 0.2, end.z);
      follow = true;
      desiredZoom = Math.max(desiredZoom, followZoom);
      host.focus({ preventScroll: true });
    };
    const setZoom = (value: number) => {
      desiredZoom = THREE.MathUtils.clamp(value, 0.8, zoomLimit());
    };
    controls.current = {
      visit: (point) => {
        if (latest.current.fishing) return;
        requestedPlace.current = null;
        goTo(point);
      },
      stop: () => {
        path = [];
        entryIntent = null;
        requestedPlace.current = null;
        marker.visible = false;
      },
      go: (place) => {
        if (latest.current.fishing) return;
        requestedPlace.current = place;
        goTo(place.entry);
      },
      enter: (place) => {
        if (latest.current.fishing) return;
        requestedPlace.current = place;
        if (villageCanEnterPlace(place, latest.current.save.actor))
          goTo(place.entry, place);
        else goTo(place.entry);
      },
      zoom: (delta) => setZoom(desiredZoom + delta),
      home: () => {
        follow = true;
        desiredZoom = followZoom;
      },
      overview: () => {
        follow = false;
        desiredTarget.set(0, 0, 0);
        desiredZoom = 1;
      },
      act: (target) => act(target),
    };

    type Figure = {
      group: THREE.Group;
      bodyMesh: THREE.Mesh;
      body: THREE.MeshBasicMaterial;
      texture: THREE.CanvasTexture;
      canvas: HTMLCanvasElement;
      point: VillagePoint;
      drawn: number;
      walking: boolean;
      motion: 'walk' | 'run' | 'idle';
      locomotion: LocomotionState;
      remote?: RemoteTrack;
      network: { x: number; y: number; point: VillagePoint } | null;
      tag: HTMLElement | null;
      bubble: HTMLElement;
      bubbleText: string;
      rod?: RodHold;
    };
    const figures = new Map<string, Figure>();
    // Residents walking about the hub (lounge-npc-schedule.ts) with this screen's idle behaviour.
    const residentLayer = new ResidentLayer(scene, labels, { height: VILLAGE_RESIDENT_HEIGHT, billboard: 'upright', y: GROUND_Y, chibi: VILLAGE_CHIBI });
    residentLayer.onChange = () => {
      needsRender = true;
    };
    const residentMemory = newBehaviorMemory();
    const residentPositions: { id: NpcId; x: number; z: number }[] = [];
    const prefetched = new Set<string>();
    let sprites: Awaited<ReturnType<typeof loungeSprites>> | null = null;
    const spritesJob = loungeSprites().then(async (value) => {
      if (disposed) return;
      sprites = value;
      const save = latest.current.save;
      await value.ensure(save.actor, save.looks[save.actor]);
      if (!disposed && !reduced.matches)
        void value.warmMotion(save.actor, save.looks[save.actor]).catch(() => {
          /* The existing wardrobe remains usable when optional motion art is offline. */
        });
    });
    // First frame = terrain + resident homes + my own character's atlas.
    void Promise.allSettled([world.houses, spritesJob]).then((results) => {
      if (disposed || contextLost) return;
      assetsReady = true;
      needsRender = true;
      renderer.shadowMap.needsUpdate = true;
      setState(results[1]?.status === 'rejected' ? 'unavailable' : 'ready');
      void world.props.then((complete) => {
        if (!disposed && !complete) setState('partial');
      });
    });
    syncLoaded();

    // Offline friends appear as NPCs that wander on a shared, time-based schedule.
    const npcPlayers = new Map<number, LoungePlayer>();
    const npcPlayer = (actor: number): LoungePlayer => {
      let player = npcPlayers.get(actor);
      if (!player) {
        player = {
          id: `friend-${actor}`,
          actor,
          look: lookFor(actor),
          x: 50,
          y: 60,
          emote: '',
          emoteAt: 0,
          balance: 0,
          area: 'village',
        };
        npcPlayers.set(actor, player);
      }
      // The friend's last seen outfit (cached per device), else the default.
      player.look = lookFor(actor);
      return player;
    };
    const npcTalk = new Map<number, { text: string; until: number }>();
    const serverNow = () => Date.now() + (latest.current.clockOffset ?? 0);
    let currentAction: VillageAction | null = null,
      actionKey = '';
    const act = (action: VillageAction) => {
      const current = latest.current;
      if (current.fishing) return;
      const t = action.target;
      const doorway = t.type === 'door' || t.spot.kind === 'district' || t.spot.kind === 'gate';
      if (doorway && !doors.ready()) return;
      if (t.type === 'door') {
        const { place, canEnter } = t.entrance;
        entryIntent = null;
        requestedPlace.current = place;
        if (canEnter) current.onEnter(place.destination, place);
        else if (place.kind === 'home' && place.actor !== undefined)
          current.onVisit?.(place.actor);
        return;
      }
      const target = t.spot;
      if (target.kind === 'district') return current.onDistrict?.(target.id);
      if (target.kind === 'signpost') return current.onSignpost?.();
      if (target.kind === 'portal') {
        const portal = portalAt('village')!;
        if (Math.hypot(position.x - portal.point.x, position.z - portal.point.z) > portal.reach) return;
        const n = villageToNetwork(position);
        current.onMove(n.x, n.y);
        return current.onPortal?.();
      }
      if (target.kind === 'resident') return current.onResident?.(target.npc);
      if (action.disabled) return;
      if (target.kind === 'fish') current.onFish?.(target.spot);
      else if (target.kind === 'iceDrill') current.onIceDrill?.();
      else if (target.kind === 'spawn') current.onSpawn?.(target.spot, target.mode, target.item);
      else if (target.kind === 'museum') current.onMuseum?.();
      else if (target.kind === 'board') current.onBoard?.();
      else if (target.kind === 'friendFarm') current.onWaterFriend?.(target.actor);
      else if (target.kind === 'fountain') current.onWish?.();
      else if (target.kind === 'fete') current.onFete?.();
      else if (target.kind === 'cake') current.onCake?.();
      else if (target.kind === 'forge') current.onForge?.();
      else if (target.kind === 'node') current.onNode?.(target.id, target.node);
      else if (target.kind === 'gate') current.onGate?.();
      else if (target.kind === 'farm') current.onFarm?.();
      else if (target.kind === 'market') current.onShop?.();
      else if (target.kind === 'mailbox') current.onMail?.();
      // 우리 농장: my field is on the farm now; the plaza's plot points the way there.
      else if (target.kind === 'commons') current.onDistrict?.('farm');
      else if (target.kind === 'tree') {
        const readyAt = current.life?.me.fruitReadyAt?.[target.id] ?? target.readyAt;
        if (current.life && readyAt <= serverNow()) current.onPick?.(target.id);
      } else if (target.kind === 'npc') {
        const status = Object.values(current.life?.statuses ?? {}).find(
          (s) => s.actor === target.actor,
        );
        npcTalk.set(target.actor, {
          text: npcLine(target.actor, status?.text, serverNow()).slice(0, 48),
          until: Date.now() + 6000,
        });
        host.dataset.talk = String(target.actor);
        needsRender = true;
        current.onTalk?.(target.actor);
      }
    };
    let lastFishKey = '',
      fishFrom: VillagePoint = { x: 0, z: 0 };
    let lastFarmMe: LifeView['me'] | null = null;
    let lastLife: LifeView | null | undefined = undefined,
      lastLight = -1e9,
      lastAudio = -1e9,
      lastElevation = -1;
    const updateLife = () => {
      transforms.invalidate();
      const current = latest.current,
        life = current.life,
        me = current.save.actor,
        at = serverNow();
      const plots: Record<number, ReturnType<typeof plotsForActor>> = {};
      for (let a = 0; a < ACTORS.length; a++)
        plots[a] = plotsForActor(life, a, me);
      if (life?.me.farm?.length)
        plots[me] = life.me.farm.map((plot) => ({
          crop: plot.crop,
          stage: plot.crop ? plotStage(plot, at) : 0,
          ...plotExtras({ ...plot, growth: plot.crop ? growthStage(plot, at) : undefined }),
        }));
      // 생일 잔치: 🎂 on today's birthday friends' name tags (birthday.css).
      const bdayTags = (life?.birthday?.today ?? []).join(' ');
      if ((labels.dataset.bday ?? '') !== bdayTags) labels.dataset.bday = bdayTags;
      // 시간 체계 P1: 💤 over a friend who just ended their day (30 seconds, day-end.css).
      const zz = Object.entries(life?.myday?.zz ?? {})
        .filter(([, t]) => at - t < ZZZ_MS)
        .map(([a]) => a)
        .join(' ');
      if ((labels.dataset.zz ?? '') !== zz) labels.dataset.zz = zz;
      const seasonChanged = life?.calendar
        ? world.season.update({
            season: life.calendar.season,
            weather: life.weather?.today ?? 'sunny',
            flags: life.flags ?? [],
            spawns: life.me.spawns ?? [],
            effects: current.seasonFx !== false,
            bundlesDone: (life.bundles ?? []).map((b) => b.done),
            houses: life.houses,
            fete: life.social?.fete?.active
              ? { kind: life.social.fete.kind, lanterns: life.social.fete.lanterns.length, at: feteSpot(life.flags ?? []) }
              : null,
            cake: life.birthday?.today.length ? { names: birthdayNames(life.birthday.today) } : null,
          })
        : false;
      // 낚시 FX5: ice sheets and today's open holes.
      if (world.ice.update(!!life?.fishSeason?.ice.frozen, (life?.fishSeason?.ice.holes ?? []).filter((h) => h.by !== undefined).map((h) => h.id))) needsRender = true;
      const civicChanged = world.karchive.update({
        season: life?.calendar?.season ?? null,
        flags: life?.flags ?? [],
      });
      const growthChanged = world.growth.update({
        forgeOpen: !!life?.growth?.forgeOpen,
        forgeReady: !!life?.growth?.forge?.ready,
        nodes: life?.growth?.nodes ?? [],
      });
      if (growthChanged) host.dataset.nodes = String((life?.growth?.nodes ?? []).filter((n) => !n.taken).length);
      const shopsChanged = world.shops.update({ venues: venuesFromView(life?.venues) ?? {}, night });
      // Opened districts and the locked gates' live progress (lounge-district-unlocks.ts).
      const dv = life?.districts;
      const gatesChanged = world.gates.setState(
        dv
          ? {
              market: { open: true, progress: '' },
              ...Object.fromEntries(
                DISTRICT_IDS.filter((id) => id !== 'market' && (dv.goals as Partial<Record<DistrictId, unknown>>)[id]).map((id) => [id, { open: dv.open.includes(id), progress: goalProgressText(id, dv.goals) }]),
              ),
            }
          : {},
      );
      world.gates.setNight(night);
      const backdropChanged = world.backdrop.setSeason(life?.calendar?.season ?? null);
      if (gatesChanged || backdropChanged) needsRender = true;
      if ((civicChanged || growthChanged || shopsChanged) && !seasonChanged) {
        renderer.shadowMap.needsUpdate = true;
        needsRender = true;
      }
      if (seasonChanged) {
        host.dataset.season = life?.calendar?.season ?? '';
        host.dataset.weather = life?.weather?.today ?? '';
        host.dataset.spawns = String((life?.me.spawns ?? []).filter((sp) => !sp.taken).length);
        renderer.shadowMap.needsUpdate = true;
        needsRender = true;
      }
      // Share the farm scene's confirmed yields and quality. A lighting
      // refresh or the first snapshot after returning must not replay them.
      const changes = life?.me && lastFarmMe && life.me !== lastFarmMe
        ? farmViewFx(lastFarmMe, life.me, at)
        : [];
      lastFarmMe = life?.me ?? null;
      if (changes.length) {
        const born: WorldPopBirth[] = [];
        const yard = villageYard(me);
        for (const fx of changes) {
          if (fx.kind !== 'harvest' || !yard || !host.isConnected) continue;
          const c = yardPlotCenter(yard, fx.tile);
          const v = new THREE.Vector3(c.x, 0.7, c.z).project(camera);
          if (Math.abs(v.x) > 1.1 || Math.abs(v.y) > 1.1) continue;
          born.push({
            ...fx,
            x: ((v.x + 1) / 2) * host.clientWidth,
            y: ((1 - v.y) / 2) * host.clientHeight,
          });
        }
        if (born.length) uiFns.current.pushPops(born);
      }
      const sizes: Record<number, number> = {};
      for (const [a, list] of Object.entries(plots)) sizes[Number(a)] = list.length;
      if (life?.me.plots) sizes[me] = life.me.plots;
      if (world.valley.update({ plots: sizes, season: life?.calendar?.season ?? null })) {
        renderer.shadowMap.needsUpdate = true;
        needsRender = true;
      }
      const changed = world.life.update({
        plots,
        farms: yardFarms(life),
        watered: life?.me.farm?.map((plot) => plot.wateredAt !== null) ?? [],
        selfActor: me,
        ripeTrees: life
          ? FRUIT_TREES.filter((t) => (life.me.fruitReadyAt?.[t] ?? 0) <= at)
          : [],
        unreadMail: (life?.me.mailUnread ?? 0) > 0,
      });
      if (!changed) return;
      host.dataset.plots = String(
        Object.values(plots).reduce(
          (n, list) => n + list.filter((plot) => plot.crop).length,
          0,
        ),
      );
      needsRender = true;
    };
    const figureTint = new THREE.Color('#ffffff');
    let lastSky = '';
    const applyLight = () => {
      const light = applyVillageLight(
        { hemi: world.hemi, sun: world.sun },
        renderer,
        villageLightAt(serverNow(), latest.current.dayNight),
        latest.current.life?.weather?.today,
      );
      // One island-wide shadow (static, redrawn only when the sun moves).
      world.sun.position.set(-20, 12 + 22 * light.elevation, 25);
      if (Math.abs(light.elevation - lastElevation) > 0.01) {
        lastElevation = light.elevation;
        renderer.shadowMap.needsUpdate = true;
      }
      world.life.setNight(light.lamps);
      world.waters.setNight(light.lamps);
      world.valley.setNight(light.lamps);
      if (light.sky !== lastSky) {
        lastSky = light.sky;
        host.style.background = villageSkyBackground(light.sky);
        needsRender = true;
      }
      host.dataset.phase = light.phase;
      host.dataset.lamps = light.lamps.toFixed(2);
      setPhase(light.phase);
      const tint = villageFigureTint(light.lamps);
      if (!tint.equals(figureTint)) {
        figureTint.copy(tint);
        for (const figure of figures.values()) figure.body.color.copy(figureTint);
        residentLayer.setTint(figureTint);
        needsRender = true;
      }
      return light;
    };
    let night = false;

    const createFigure = (p: LoungePlayer): Figure => {
      const own = p.id === latest.current.self;
      const c = document.createElement('canvas');
      c.width = FIGURE_CANVAS.width;
      c.height = FIGURE_CANVAS.height;
      const texture = new THREE.CanvasTexture(c);
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.minFilter = THREE.LinearFilter;
      texture.generateMipmaps = false;
      const bodyMaterial = new THREE.MeshBasicMaterial({
        map: texture,
        color: figureTint,
        transparent: true,
        alphaTest: 0.12,
        depthWrite: true,
        toneMapped: false,
      });
      const body = new THREE.Mesh(getFigureGeometry(), bodyMaterial);
      const group = new THREE.Group();
      group.add(body);
      if (own) {
        // Occluded silhouette: drawn only where something nearer hides the
        // figure (GreaterDepth), so the player never vanishes behind a roof.
        const ghost = new THREE.Mesh(
          getFigureGeometry(),
          new THREE.MeshBasicMaterial({
            map: texture,
            color: '#3d5a86',
            transparent: true,
            opacity: 0.42,
            alphaTest: 0.12,
            depthWrite: false,
            depthFunc: THREE.GreaterDepth,
            toneMapped: false,
          }),
        );
        ghost.renderOrder = 10;
        group.add(ghost);
      }
      const shadow = new THREE.Mesh(
        new THREE.CircleGeometry(0.32, 20),
        new THREE.MeshBasicMaterial({
          color: '#45573c',
          transparent: true,
          opacity: 0.2,
          depthWrite: false,
        }),
      );
      shadow.rotation.x = -Math.PI / 2;
      // Above the paving insets (top 0.19) so the shadow never disappears.
      shadow.position.y = 0.205;
      shadow.scale.y = 0.65;
      group.add(shadow);
      if (own) {
        const ring = new THREE.Mesh(
          new THREE.RingGeometry(0.4, 0.5, 40),
          new THREE.MeshBasicMaterial({
            color: '#ffe4a0',
            transparent: true,
            opacity: 0.95,
            depthWrite: false,
          }),
        );
        ring.rotation.x = -Math.PI / 2;
        ring.position.y = 0.21;
        group.add(ring);
      }
      scene.add(group);
      const npc = p.id.startsWith('friend-');
      const point = own
        ? position
        : safePosition(npc ? npcPoint(p.actor) : villageFromNetwork(p));
      let tag: HTMLElement | null = null;
      const bubble = document.createElement('span');
      bubble.className = 'hv-bubble';
      bubble.hidden = true;
      bubble.setAttribute('aria-hidden', 'true');
      if (!own) {
        // Online friends get a green dot; friends who are not logged in walk
        // their daily round as dimmed "쉬는 중" figures (not counted as online).
        const el = document.createElement('span');
        el.className = npc ? 'hv-tag is-away' : 'hv-tag is-online';
        const dot = document.createElement('i');
        dot.setAttribute('aria-hidden', 'true');
        el.appendChild(dot);
        el.appendChild(document.createTextNode(ACTORS[p.actor] ?? '친구'));
        if (npc) {
          const away = document.createElement('small');
          away.textContent = '쉬는 중';
          el.appendChild(away);
        }
        el.dataset.player = p.id;
        el.dataset.presence = npc ? 'away' : 'online';
        // 무드: the tier face (mood.css reads --mood-a{actor} from .hv-labels).
        el.dataset.actor = String(p.actor);
        labels.appendChild(el);
        tag = el;
      }
      if (npc) {
        bodyMaterial.opacity = 0.72;
      }
      labels.appendChild(bubble);
      return {
        group,
        bodyMesh: body,
        body: bodyMaterial,
        texture,
        canvas: c,
        point,
        drawn: -1000,
        walking: false,
        motion: 'idle',
        locomotion: initialLocomotion(),
        network: own || npc ? null : { x: p.x, y: p.y, point },
        tag,
        bubble,
        bubbleText: '',
      };
    };
    const removeFigure = (id: string, figure: Figure) => {
      scene.remove(figure.group);
      disposeObject(figure.group);
      figure.tag?.remove();
      figure.bubble.remove();
      figures.delete(id);
    };

    // Newest chat line per friend becomes a speech bubble for a few seconds.
    const seenChat = new Set<string>(
      (latest.current.chat ?? []).map((line) => line.id),
    );
    const chatBubbles = new Map<number, { text: string; until: number; at: number }>();
    let lastChat: readonly ChatLine[] | undefined = latest.current.chat;

    const raycaster = new THREE.Raycaster(),
      pointer = new THREE.Vector2();
    const floor = new THREE.Plane(new THREE.Vector3(0, 1, 0), -0.16),
      hit = new THREE.Vector3();
    let press: {
      id: number;
      x: number;
      y: number;
      startX: number;
      startY: number;
      dragged: boolean;
    } | null = null;
    // The rim's gates (districts, 뒷산): walk on into one to take it.
    const gates: { gate: Doorway; go: () => void }[] = [
      ...DISTRICT_IDS.map((id) => ({ gate: DISTRICTS[id].gate, go: () => latest.current.onDistrict?.(id) })),
      { gate: VILLAGE_GATE, go: () => latest.current.onGate?.() },
    ];
    // Doors and gates rest a moment after I arrive (no bounce back out).
    const doors = doorClock();
    let lastWalkInto = -1e9;
    // Back through a gate: a step in from it, facing into the village.
    const cameThrough = gates.find(({ gate }) => {
      const a = arrivalPoint(gate);
      return Math.hypot(a.x - position.x, a.z - position.z) < 1.5;
    });
    let locomotion = initialLocomotion(cameThrough && inward(cameThrough.gate));
    /** Floor point under the mouse (or null off the village). */
    const floorAt = (clientX: number, clientY: number) => {
      const r = canvas.getBoundingClientRect();
      pointer.set(
        ((clientX - r.left) / r.width) * 2 - 1,
        (-(clientY - r.top) / r.height) * 2 + 1,
      );
      raycaster.setFromCamera(pointer, camera);
      return raycaster.ray.intersectPlane(floor, hit) &&
        Math.abs(hit.x) <= VILLAGE_BOUNDS.width / 2 + 1 &&
        Math.abs(hit.z) <= VILLAGE_BOUNDS.depth / 2 + 1
        ? { x: hit.x, z: hit.z }
        : null;
    };
    /**
     * What the mouse is over: friends first (at the floor point), then the
     * building the camera ray enters (roof and walls included, so a click on
     * a roof never walks to the house behind it), then village spots.
     */
    const hoverAt = (clientX: number, clientY: number): VillageHover | null => {
      const point = floorAt(clientX, clientY);
      if (point)
        for (const [id, figure] of figures)
          if (
            id !== latest.current.self &&
            Math.hypot(point.x - figure.point.x, point.z - figure.point.z) < 0.7
          )
            return { kind: 'person' };
      const building = villagePlaceOnRay(raycaster.ray.origin, raycaster.ray.direction);
      if (building) return { kind: 'place', id: building };
      return point ? villageHoverTarget(point) : null;
    };
    let hoverKind = '';
    /** The building under the mouse: its name chip shows while hovered. */
    let hoverPlace: string | null = null;
    const setCursor = (target: VillageHover | 'drag' | null) => {
      const kind = target === 'drag' ? 'drag' : (target?.kind ?? '');
      const place = target && target !== 'drag' && target.kind === 'place' ? target.id : null;
      if (place !== hoverPlace) {
        hoverPlace = place;
        host.dataset.hoverPlace = place ?? '';
        needsRender = true;
      }
      if (kind === hoverKind) return;
      hoverKind = kind;
      host.dataset.hover = kind;
    };
    const down = (e: PointerEvent) => {
      if (e.button !== 0 || !e.isPrimary) return;
      host.focus({ preventScroll: true });
      canvas.setPointerCapture(e.pointerId);
      press = {
        id: e.pointerId,
        x: e.clientX,
        y: e.clientY,
        startX: e.clientX,
        startY: e.clientY,
        dragged: false,
      };
    };
    let hoverPlot = '';
    /** Highlights the plot under the mouse and moves its wooden tag along. */
    const plotHover = (clientX: number, clientY: number) => {
      const point = floorAt(clientX, clientY);
      const target = point ? plotAt(point) : null;
      const tag = plotTagRef.current;
      if (tag && target) {
        const r = host.getBoundingClientRect();
        tag.style.left = `${clientX - r.left}px`;
        tag.style.top = `${clientY - r.top}px`;
      }
      const key = target ? `${target.actor}:${target.index}` : '';
      if (key !== hoverPlot) {
        hoverPlot = key;
        if (world.life.setHover(target)) {
          transforms.invalidate();
          needsRender = true;
        }
        uiFns.current.setPlotTag(target);
      }
      return target;
    };
    const drag = (e: PointerEvent) => {
      if (!press || e.pointerId !== press.id) {
        if (!press) {
          setCursor(hoverAt(e.clientX, e.clientY));
          plotHover(e.clientX, e.clientY);
        }
        return;
      }
      if (Math.hypot(e.clientX - press.startX, e.clientY - press.startY) > 6)
        press.dragged = true;
      if (press.dragged) {
        setCursor('drag');
        follow = false;
        const units = (camera.top - camera.bottom) / camera.zoom / height;
        const right = new THREE.Vector3().setFromMatrixColumn(
          camera.matrixWorld,
          0,
        );
        const up = new THREE.Vector3().setFromMatrixColumn(
          camera.matrixWorld,
          1,
        );
        desiredTarget.addScaledVector(right, -(e.clientX - press.x) * units);
        desiredTarget.addScaledVector(up, (e.clientY - press.y) * units * 1.4);
        desiredTarget.y = 0;
        desiredTarget.x = THREE.MathUtils.clamp(
          desiredTarget.x,
          -VILLAGE_BOUNDS.width / 2,
          VILLAGE_BOUNDS.width / 2,
        );
        desiredTarget.z = THREE.MathUtils.clamp(
          desiredTarget.z,
          -VILLAGE_BOUNDS.depth / 2,
          VILLAGE_BOUNDS.depth / 2,
        );
      }
      press.x = e.clientX;
      press.y = e.clientY;
    };
    const up = (e: PointerEvent) => {
      if (!press || e.pointerId !== press.id) return;
      if (!press.dragged && !latest.current.fishing) {
        entryIntent = null;
        requestedPlace.current = null;
        const target = hoverAt(e.clientX, e.clientY);
        const point = floorAt(e.clientX, e.clientY);
        const place =
          target?.kind === 'place'
            ? VILLAGE_PLACES.find((p) => p.id === target.id)
            : undefined;
        const plot = point ? plotAt(point) : null;
        const me = latest.current.save.actor;
        // A click on a building walks to its door (like its name tag).
        if (place) {
          requestedPlace.current = place;
          goTo(place.entry);
        } else if (plot) {
          // A plot: tend it when it is mine and in reach, water a thirsty
          // friend's bed when in reach, otherwise walk to that bed.
          const near = farmDistance(position, plot.actor) <= FARM_REACH;
          const bed = farmBeds(plot.actor)[plot.index < 6 ? 0 : 1];
          if (near && plot.actor === me) latest.current.onPlot?.(plot.index);
          else if (near) latest.current.onWaterFriend?.(plot.actor);
          else if (bed) goTo(farmFront(bed));
        } else if (point) goTo(point);
      }
      press = null;
      setCursor(hoverAt(e.clientX, e.clientY));
    };
    const cancel = () => {
      press = null;
      setCursor(null);
    };
    const leave = () => {
      if (!press) setCursor(null);
      hoverPlot = '';
      if (world.life.setHover(null)) needsRender = true;
      uiFns.current.setPlotTag(null);
    };
    const lostCapture = (e: PointerEvent) => {
      if (press?.id === e.pointerId) press = null;
    };
    const wheel = (e: WheelEvent) => {
      e.preventDefault();
      // Trackpad pinch arrives as ctrl+wheel with small deltas.
      const scale = Math.exp(-e.deltaY * (e.ctrlKey ? 0.01 : 0.0015));
      setZoom(desiredZoom * scale);
      needsRender = true;
    };
    const keydown = (e: KeyboardEvent) => {
      // Heard on window (focus may be on body or a dock button after a dialog).
      const at = sceneKeyTarget(e, host);
      if (!at || e.altKey || e.ctrlKey || e.metaKey || latest.current.fishing) return;
      const bound = boundAction(e);
      if (e.code === 'Enter' || e.code === 'NumpadEnter' || bound === 'action') {
        // The one action button: its key (E) always presses it (Enter on a
        // focused button stays that button's).
        if (currentAction && (at === 'scene' || bound === 'action')) {
          e.preventDefault();
          act(currentAction);
        }
        return;
      }
      const direction = boundDirection(e);
      if (direction) {
        e.preventDefault();
        entryIntent = null;
        requestedPlace.current = null;
        directions.current.add(direction);
        path = [];
        marker.visible = false;
        follow = true;
        desiredZoom = Math.max(desiredZoom, followZoom);
      }
    };
    const keyup = (e: KeyboardEvent) => {
      const d = boundDirection(e);
      if (d) directions.current.delete(d);
      if (e.key === 'Shift') shiftHeld.current = false;
    };
    const blur = (event?: Event) => {
      if (
        event?.type === 'focusout' &&
        event instanceof FocusEvent &&
        event.relatedTarget instanceof Node &&
        host.contains(event.relatedTarget)
      )
        return;
      activeDirections.clear();
      shiftHeld.current = false;
      path = [];
      entryIntent = null;
      requestedPlace.current = null;
      marker.visible = false;
      press = null;
    };
    const keyrun = (e: KeyboardEvent) => {
      if (e.key !== 'Shift' || e.repeat || latest.current.fishing || !sceneKeyTarget(e, host)) return;
      shiftHeld.current = true;
    };
    const visibilityChanged = () => {
      if (document.hidden) blur();
    };
    const loss = (e: Event) => {
      // preventDefault allows the browser to restore the context later.
      e.preventDefault();
      contextLost = true;
      cancelAnimationFrame(frame);
      setState('lost');
    };
    const restored = () => {
      if (disposed) return;
      contextLost = false;
      transforms.invalidate();
      renderer.shadowMap.needsUpdate = true;
      for (const figure of figures.values()) {
        figure.texture.needsUpdate = true;
        figure.drawn = -1000;
      }
      needsRender = true;
      setState(assetsReady ? 'ready' : 'loading');
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(animate);
    };
    canvas.addEventListener('pointerdown', down);
    canvas.addEventListener('pointermove', drag);
    canvas.addEventListener('pointerup', up);
    canvas.addEventListener('pointercancel', cancel);
    canvas.addEventListener('lostpointercapture', lostCapture);
    canvas.addEventListener('pointerleave', leave);
    canvas.addEventListener('wheel', wheel, { passive: false });
    canvas.addEventListener('webglcontextlost', loss);
    canvas.addEventListener('webglcontextrestored', restored);
    window.addEventListener('keydown', keydown);
    window.addEventListener('keydown', keyrun);
    host.addEventListener('focusout', blur);
    window.addEventListener('keyup', keyup);
    window.addEventListener('blur', blur);
    document.addEventListener('visibilitychange', visibilityChanged);
    const travel = new TravelResolution();
    const resize = () => {
      width = host.clientWidth;
      height = host.clientHeight;
      if (!width || !height) return;
      const aspect = width / height;
      const framing = villageCameraFrame(
        width,
        height,
        VILLAGE_BOUNDS.width,
        VILLAGE_BOUNDS.depth,
      );
      const half = framing.half;
      const wasDefault = Math.abs(desiredZoom - followZoom) < 0.01;
      followZoom = framing.followZoom;
      if (follow && wasDefault) zoom = desiredZoom = followZoom;
      Object.assign(camera, {
        left: -half * aspect,
        right: half * aspect,
        top: half,
        bottom: -half,
      });
      camera.updateProjectionMatrix();
      const ratio = Math.min(devicePixelRatio || 1, qualityProfile(getSettings().quality).pixelRatio);
      travel.reset(ratio, width, height);
      renderer.setDrawingBufferSize(width, height, ratio);
      host.dataset.renderRatio = ratio.toFixed(2);
      needsRender = true;
    };
    const observer = new ResizeObserver(resize);
    observer.observe(host);
    // 설정 → 그래픽: pixel ratio and shadows follow the quality preset live.
    const applyQuality = () => {
      const q = qualityProfile(getSettings().quality);
      if (renderer.shadowMap.enabled !== q.shadows) {
        renderer.shadowMap.enabled = q.shadows;
        // Shadow support is compiled into each material's program.
        scene.traverse((object) => {
          const material = (object as THREE.Mesh).material;
          for (const m of Array.isArray(material) ? material : material ? [material] : [])
            m.needsUpdate = true;
        });
      }
      renderer.shadowMap.needsUpdate = true;
      resize();
    };
    applyQuality();
    const offSettings = onSettingsChange(applyQuality);
    // The Esc menu stops my walk (the shared world itself keeps going).
    const pause = (e: Event) => {
      if (!(e as CustomEvent<boolean>).detail) return;
      activeDirections.clear();
      shiftHeld.current = false;
      path = [];
      entryIntent = null;
      marker.visible = false;
      press = null;
    };
    window.addEventListener('bumtadew:pause', pause);
    const visibility = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (!visible) blur();
    });
    visibility.observe(host);
    // Tell friends where I actually am right away (not the server's default).
    queueMicrotask(() => {
      if (disposed) return;
      const net = villageToNetwork(position);
      latest.current.onMove(net.x, net.y);
    });

    const selfTag = labels.querySelector<HTMLElement>('[data-self-label]');
    const myBed = farmBed(latest.current.save.actor);
    /**
     * Building name chips. While walking only the building you are about to
     * enter, the one you are heading to and the nearest one within LABEL_NEAR
     * are named (fading in/out); the zoomed-out map names every place with a
     * compact chip. Nothing is named while the camera sweeps fast.
     */
    type PlaceLabel = {
      id: string;
      element: HTMLElement | null;
      /** Footprint centre and half extents (world units). */
      x: number;
      z: number;
      hw: number;
      hd: number;
      /** Anchor above the roof. */
      ax: number;
      ay: number;
      az: number;
      shown: boolean;
      fadeUntil?: number;
      w: number;
      h: number;
    };
    const placeLabels: PlaceLabel[] = VILLAGE_PLACES.map((place) => ({
      id: place.id,
      element: labels.querySelector<HTMLElement>(`[data-place="${place.id}"]`),
      x: place.x,
      z: place.z,
      hw: place.width / 2,
      hd: place.depth / 2,
      ax: place.x,
      ay: place.kind === 'home' ? 3.4 : 4.4,
      az: place.z,
      shown: false,
      w: 0,
      h: 0,
    }));
    const villagePortal = portalAt('village')!;
    placeLabels.push({
      id: 'portal', element: labels.querySelector<HTMLElement>('[data-place="portal"]'),
      x: villagePortal.point.x, z: villagePortal.point.z, hw: 1.3, hd: 1.3,
      ax: villagePortal.point.x, ay: 1.6, az: villagePortal.point.z,
      shown: false, w: 0, h: 0,
    });
    placeLabels.push({
      id: 'museum', element: labels.querySelector<HTMLElement>('[data-place="museum"]'),
      x: VILLAGE_MUSEUM.x, z: VILLAGE_MUSEUM.z,
      hw: VILLAGE_MUSEUM.width / 2, hd: VILLAGE_MUSEUM.depth / 2,
      ax: VILLAGE_MUSEUM.x, ay: 3.6, az: VILLAGE_MUSEUM.z,
      shown: false, w: 0, h: 0,
    });
    if (myBed) {
      const r = farmBedRect(myBed);
      placeLabels.push({
        id: 'farm',
        element: labels.querySelector<HTMLElement>('[data-farm-label]'),
        x: r.x,
        z: r.z,
        hw: r.w / 2,
        hd: r.d / 2,
        ax: r.x,
        ay: 1.1,
        az: r.z - r.d / 2,
        shown: false,
        w: 0,
        h: 0,
      });
    }
    /**
     * Small fixed signs over each door (the owner's name on a house, the full
     * name on the hall, casino and 분장실). They never pop in or out while
     * walking: they are painted on the building and simply scroll with it.
     * Hidden on the overview map (its chips name everything) and while that
     * building's own name chip is up.
     */
    type Sign = {
      id: string;
      element: HTMLElement | null;
      ax: number;
      ay: number;
      az: number;
      shown: boolean;
      w: number;
      h: number;
    };
    const signs: Sign[] = VILLAGE_PLACES.map((place) => ({
      id: place.id,
      element: labels.querySelector<HTMLElement>(`[data-sign="${place.id}"]`),
      ax: place.entry.x,
      ay: VILLAGE_DOOR_HEIGHT + (place.kind === 'home' ? 0.42 : 0.95),
      az: place.z + place.depth / 2 + 0.05,
      shown: false,
      w: 0,
      h: 0,
    }));
    signs.push({ id: 'museum', element: labels.querySelector<HTMLElement>('[data-sign="museum"]'),
      ax: VILLAGE_MUSEUM.x, ay: 2.2, az: VILLAGE_MUSEUM.z + VILLAGE_MUSEUM.depth / 2,
      shown: false, w: 0, h: 0 });
    const signPointer = new THREE.Vector2();
    const order = [...placeLabels];
    let orderKey = '';
    let labelMode: 'walk' | 'overview' | '' = '',
      labelNearest: string | null = null,
      reportedNearest: string | null = null,
      labelsMeasured = -1e9,
      cameraCalmSince = 0,
      cameraSpeed = 0;
    const measureLabels = () => {
      for (const label of [...placeLabels, ...signs])
        if (label.element) {
          label.w = label.element.offsetWidth;
          label.h = label.element.offsetHeight;
        }
    };
    const footprintDistance = (label: PlaceLabel) =>
      Math.hypot(
        Math.max(0, Math.abs(position.x - label.x) - label.hw),
        Math.max(0, Math.abs(position.z - label.z) - label.hd),
      );
    // Bottom edge of the floating header card, in scene pixels (L1).
    let topLimit = 10;
    /** On-screen HUD controls (scene pixels) that name chips keep clear of. */
    let hud: { l: number; r: number; t: number; b: number }[] = [];
    const measureTop = () => {
      const origin = host.getBoundingClientRect();
      hud = [
        ...document.querySelectorAll(
          '.hv-camera, .hv-minimap, .l-world-social, .l-village-hotbar, .l-pocket-dock',
        ),
      ]
        .map((element) => element.getBoundingClientRect())
        .filter((r) => r.width > 0)
        .map((r) => ({
          l: r.left - origin.left - 4,
          r: r.right - origin.left + 4,
          t: r.top - origin.top - 4,
          b: r.bottom - origin.top + 4,
        }));
      const header = document.querySelector('.l-world-header');
      if (!header) return;
      const bottom = header.getBoundingClientRect().bottom - origin.top;
      topLimit = Math.max(10, Math.min(height / 2, bottom));
    };
    measureTop();
    const projected = new THREE.Vector3();
    const project = (x: number, y: number, z: number) => {
      projected.set(x, y, z).project(camera);
      return {
        x: ((projected.x + 1) * width) / 2,
        y: ((1 - projected.y) * height) / 2,
        inFront: projected.z < 1,
      };
    };
    let previous = 0,
      lastRender = -1000,
      lastSend = -1000,
      lastData = -1000;
    let lastSent = { ...position },
      wasWalking = false;
    const tools = new ToolLayer(host, latest.current.tools);
    const displayFrames = new FrameSchedule();
    const behaviorFrames = new FrameSchedule();
    let residentTargets: ReturnType<typeof residentFrames> = [];
    let listed: Props['players'] | undefined;
    let residents: LoungePlayer[] = [];
    const drawCost = new FrameCost();
    const animate = (now: number) => {
      if (disposed || contextLost) return;
      frame = requestAnimationFrame(animate);
      drawCost.frame(now);
      // 프레임 제한: skip display frames; dt below still covers the whole gap.
      const graphics = getSettings();
      const cap = graphics.fpsCap;
      if (!displayFrames.ready(now, cap)) return;
      // Movement is substepped by villageStep, so a long frame (slow phone)
      // moves the right distance instead of slowing the world down.
      const dt = walkFrameSeconds(now, previous);
      previous = now;
      if (!assetsReady || !visible || document.hidden) return;
      // Clear both manual and queued walking throughout the cast, including its result.
      // keyup stays active; closing fishing cannot resume a stale held direction.
      if (latest.current.fishing) {
        activeDirections.clear();
        shiftHeld.current = false;
        path = [];
        entryIntent = null;
        requestedPlace.current = null;
        marker.visible = false;
        // Behind the overlay the village draws (and updates) only now and then.
        const phase = latest.current.fishing.phase;
        const changed = latest.current.fishing.spot + ':' + phase !== lastFishKey;
        if (!fishingFrameDue(phase, now, lastRender, drawCost.ms, changed)) return;
        needsRender = true;
      }
      const before = position;
      const h =
        Number(directions.current.has('right')) -
        Number(directions.current.has('left'));
      const v =
        Number(directions.current.has('down')) -
        Number(directions.current.has('up'));
      const run = shiftHeld.current;
      if (h || v) {
        entryIntent = null;
        requestedPlace.current = null;
        path = [];
        marker.visible = false;
        follow = true;
        desiredZoom = Math.max(desiredZoom, followZoom);
        const len = Math.hypot(h, v),
          speed =
            ((run ? WALK_SPEED * RUN_SPEED_MULTIPLIER : WALK_SPEED) * companionStep() * dt) / len;
        // The camera never turns sideways: arrow keys move along the screen's axes.
        position = villageStep(position, h * speed, v * speed);
      } else if (path.length) {
        let budget = WALK_SPEED * (run ? RUN_SPEED_MULTIPLIER : 1) * companionStep() * dt;
        while (path.length && budget > 0) {
          const to = path[0],
            dx = to.x - position.x,
            dz = to.z - position.z,
            distance = Math.hypot(dx, dz);
          if (distance < 0.06) {
            path.shift();
            continue;
          }
          const step = Math.min(distance, budget);
          const next = villageStep(
            position,
            (dx / distance) * step,
            (dz / distance) * step,
          );
          budget -= step;
          // Blocked only when the step made no headway (a tiny leftover
          // budget at a bend is not a wall).
          if (
            Math.hypot(next.x - position.x, next.z - position.z) <
            Math.min(1e-4, step * 0.5)
          ) {
            path = [];
            break;
          }
          position = next;
        }
        if (!path.length) marker.visible = false;
      }
      // Walking on into a gate (keys, or a click on it) takes it, like E.
      const pushX = h || v ? h : position.x - before.x,
        pushZ = h || v ? v : position.z - before.z;
      if ((pushX || pushZ) && doors.ready() && now - lastWalkInto > LOCKED_NOTICE_MS && !latest.current.fishing) {
        const goal = h || v ? null : path.at(-1);
        const into = gates.find(({ gate }) => walksInto(position, { x: pushX, z: pushZ }, gate) && (h || v || routeGoesThrough(goal, gate)));
        if (into) {
          lastWalkInto = now;
          path = [];
          directions.current.clear();
          queueMicrotask(into.go);
        }
      }
      const movedX = position.x - before.x,
        movedZ = position.z - before.z,
        moved = Math.hypot(movedX, movedZ),
        walking = moved > 0.0001,
        playerMotion = advanceLocomotion(
          locomotion,
          { distance: moved, horizontal: movedX, vertical: movedZ },
          run ? 'run' : 'walk',
          WALK_SPEED,
        );
      locomotion = playerMotion.state;
      if ((walking && now - lastSend > 180) || (!walking && wasWalking)) {
        if (
          Math.hypot(position.x - lastSent.x, position.z - lastSent.z) > 0.01
        ) {
          const net = villageToNetwork(position);
          latest.current.onMove(net.x, net.y);
          lastSent = { ...position };
          lastSend = now;
        }
      }
      wasWalking = walking;
      if (now - lastEntranceCheck > 80) {
        lastEntranceCheck = now;
        const entrance = villageNearbyEntrance(
          position,
          latest.current.save.actor,
        );
        if ((entrance?.place.id ?? null) !== nearbyId.current) {
          nearbyId.current = entrance?.place.id ?? null;
          setNearby(entrance);
        }
        const npcs: { actor: number; point: VillagePoint }[] = [];
        for (const [id, figure] of figures)
          if (id.startsWith('friend-'))
            npcs.push({ actor: Number(id.slice(7)), point: figure.point });
        // Walking up to an open district's gate starts fetching its models (before the fade).
        for (const id of BUILT_DISTRICTS)
          if (!prefetched.has(id) && districtOpen(id, { flags: latest.current.life?.flags, pass: latest.current.life?.districts?.pass }) && gateDistance(id, position) < DISTRICT_PREFETCH_RADIUS) {
            prefetched.add(id);
            void prefetchDistrict(id);
          }
        const nextAction = villageAction(position, latest.current.save.actor, {
          life: latest.current.life,
          now: serverNow(),
          npcs,
          residents: residentPositions,
          canVisit: !!latest.current.onVisit,
          tool: latest.current.tool,
        });
        const nextKey = villageActionKey(nextAction);
        currentAction = nextAction;
        if (nextKey !== actionKey) {
          actionKey = nextKey;
          setAction(nextAction);
        }
        // The minimap highlights the nearest building (any distance).
        let near: string | null = null,
          nearDistance = Infinity;
        for (const label of placeLabels) {
          if (label.id === 'farm') continue;
          const d = footprintDistance(label);
          if (d < nearDistance) {
            nearDistance = d;
            near = label.id;
          }
        }
        if (near !== reportedNearest) {
          reportedNearest = near;
          setNearestPlace(near);
        }
        host.dataset.spot =
          nextAction?.target.type === 'spot' ? nextAction.target.spot.kind : '';
        host.dataset.fishSpot =
          nextAction?.target.type === 'spot' && nextAction.target.spot.kind === 'fish'
            ? nextAction.target.spot.spot
            : '';
        host.dataset.action = nextAction?.kind ?? '';
        host.dataset.nearbyPlace = entrance?.place.id ?? '';
        host.dataset.entryReady = String(entrance?.canEnter ?? false);
        host.dataset.destination =
          entryIntent?.destination ??
          requestedPlace.current?.destination ??
          entrance?.place.destination ??
          '';
        if (
          entryIntent &&
          entrance?.canEnter &&
          entrance.place.id === entryIntent.id
        ) {
          const place = entryIntent;
          entryIntent = null;
          latest.current.onEnter(place.destination, place);
        }
      }
      // Camera: follow with a clamp so the island edge never fills half the view.
      if (follow) aimAt(desiredTarget, position);
      if (follow && walking) aimAt(startTarget, before);
      const cameraMoving =
        Math.abs(zoom - desiredZoom) > 0.002 ||
        target.distanceToSquared(desiredTarget) > 0.00001;
      const beforeX = target.x,
        beforeZ = target.z,
        beforeZoom = zoom;
      advanceCameraFocus(target, desiredTarget, dt, reduced.matches, follow && walking ? startTarget : desiredTarget);
      zoom +=
        (desiredZoom - zoom) * (reduced.matches ? 1 : Math.min(1, dt * 6));
      if (dt > 0) {
        // Screen-space camera speed (px/s) plus relative zoom speed; smoothed
        // so one long frame does not flash the labels.
        const pixels = (zoom * height) / (camera.top - camera.bottom);
        const pan = (Math.hypot(target.x - beforeX, target.z - beforeZ) * pixels) / dt;
        const scale = (Math.abs(zoom - beforeZoom) / zoom / dt) * 400;
        cameraSpeed += (pan + scale - cameraSpeed) * Math.min(1, dt * 12);
        // Faster than a run (the follow camera's top speed) counts as a sweep.
        const fast = cameraSpeed > WALK_SPEED * RUN_SPEED_MULTIPLIER * pixels * 1.3 + 40;
        if (fast) cameraCalmSince = now;
      }
      camera.position.copy(target).add(CAMERA_OFFSET);
      camera.lookAt(target);
      camera.zoom = zoom;
      camera.updateProjectionMatrix();
      camera.updateMatrixWorld();

      const current = latest.current;
      // Contract: the village shows only village presences (plus me and NPCs).
      // Presence changes at network cadence. Interpolate the same actors
      // on intervening display frames without rebuilding the roster.
      if (listed !== current.players) {
        listed = current.players;
        const present = new Set(listed.filter(p => !p.id.startsWith('friend-')).map(p => p.actor));
        residents = listed.filter(
          (p) => p.id === current.self || (p.area as string) === 'village',
        );
        for (let actor = 0; actor < ACTORS.length; actor++)
          if (actor !== current.save.actor && !present.has(actor)) residents.push(npcPlayer(actor));
        const residentIds = new Set(residents.map((p) => p.id));
        for (const [id, figure] of figures)
          if (!residentIds.has(id)) removeFigure(id, figure);
      }
      const relight = now - lastLight > 1500;
      if (relight) {
        lastLight = now;
        measureTop();
        const light = applyLight();
        night = light.phase === 'night' || light.phase === 'evening';
      }
      if (relight || current.life !== lastLife) {
        lastLife = current.life;
        updateLife();
      }
      if (now - lastAudio > 700) {
        lastAudio = now;
        loungeAudio.setScene({
          village: true,
          night,
          water: Math.max(
            0,
            1 -
              Math.abs(position.z - (VILLAGE_RIVER.minZ + VILLAGE_RIVER.maxZ) / 2) /
                9,
          ),
        });
      }
      const ratio = travel.sample(now, walking || cameraMoving, cap, graphics.smoothTravel && !current.fishing);
      if (ratio !== renderer.getPixelRatio()) {
        renderer.setPixelRatio(ratio);
        host.dataset.renderRatio = ratio.toFixed(2);
        needsRender = true;
      }
      const detailed = graphics.quality !== 'low';
      const trails = detailed && current.seasonFx !== false && !reduced.matches;
      if (playerMotion.footfall) {
        const surface = villageSurface(position);
        loungeAudio.footstep(run, surface);
        if (trails) prints.step(now, before, position, surface, current.life?.calendar?.season === 'winter');
      }
      if (current.chat !== lastChat) {
        lastChat = current.chat;
        for (const line of current.chat ?? [])
          if (!seenChat.has(line.id)) {
            seenChat.add(line.id);
            chatBubbles.set(line.actor, {
              text: line.text.slice(0, 40),
              at: Date.now(),
              until: Date.now() + BUBBLE_MS,
            });
          }
      }
      let anyWalking = walking;
      const fishers = fishingActors(current.life?.angling?.anglers);
      const stance = talkStance();
      const speaker = stance?.npc
        ? residentLayer.pointOf(stance.npc)
        : stance?.friend !== undefined ? figures.get('friend-' + stance.friend)?.point : undefined;
      const gaze = walking ? locomotion : facePartner(locomotion, position, speaker);
      for (const p of residents) {
        let figure = figures.get(p.id);
        if (!figure) {
          figure = createFigure(p);
          figures.set(p.id, figure);
        }
        const own = p.id === current.self;
        const resting = p.id.startsWith('friend-');
        const answering = resting && stance?.friend === p.actor;
        const previousMotion = figure.motion;
        if (own) {
          figure.point = position;
          figure.walking = walking;
          figure.motion = walking ? playerMotion.motion : 'idle';
          figure.locomotion = locomotion;
        } else if (resting) {
          const pose = npcPose(p.actor, serverNow());
          const beforeNpc = figure.point;
          figure.point = pose.point;
          const npcX = pose.point.x - beforeNpc.x,
            npcZ = pose.point.z - beforeNpc.z,
            npcDistance = Math.hypot(npcX, npcZ);
          const npcMotion = advanceLocomotion(
            figure.locomotion,
            {
              // A teleport (first frame, clock jump) is not a stride.
              distance: npcDistance < 2 ? npcDistance : 0,
              horizontal: npcX,
              vertical: npcZ,
            },
            'walk',
            WALK_SPEED,
          );
          figure.locomotion = npcMotion.state;
          figure.walking = pose.walking && npcDistance < 2;
          figure.motion = figure.walking ? 'walk' : 'idle';
        } else if (figure.network) {
          if (figure.network.x !== p.x || figure.network.y !== p.y) {
            figure.network = { x: p.x, y: p.y, point: villageFromNetwork(p) };
          }
          const goal = figure.network.point;
          figure.remote ??= new RemoteTrack(figure.point.x, figure.point.z, WALK_SPEED, 12);
          const travel = figure.remote.step(goal.x, goal.z, now);
          if (travel.distance || travel.snapped) figure.point = { x: travel.x, z: travel.z };
          const remoteMotion = advanceRemoteLocomotion(
            figure.locomotion, travel, dt, WALK_SPEED, travel.snapped,
          );
          figure.locomotion = remoteMotion.state;
          figure.motion = remoteMotion.motion;
          if (travel.snapped) needsRender = true;
          figure.walking = figure.motion !== 'idle';
        }
        if (figure.walking) anyWalking = true;
        const onBridge = onVillageBridge(figure.point);
        const elevation = onBridge
          ? Math.min(
              1,
              (figure.point.z - (VILLAGE_RIVER.minZ - 0.7)) / 0.5,
              (VILLAGE_RIVER.maxZ + 0.7 - figure.point.z) / 0.5,
            ) * 0.53
          : 0;
        figure.group.position.set(figure.point.x, elevation, figure.point.z);
        if (resting) {
          const pose = answering ? talkPose(stance, now, position.x - figure.point.x, reduced.matches) : undefined;
          if (applyTalkPose(figure.bodyMesh, pose)) needsRender = true;
        }
        {
          const rodOn = own ? !!current.fishing : !resting && fishers.has(p.actor);
          if (rodOn && !figure.rod) figure.group.add((figure.rod = makeRodHold()).group);
          if (figure.rod && setRodHold(figure.rod, rodOn, current.life?.fishGear?.rods?.[p.actor], figure.locomotion.facing)) needsRender = true;
        }
        // Redraw on the gait clock while moving (draw() skips unchanged
        // poses), and a few times a second at rest for idle breathing.
        if (!own && !figureNearView(camera, figure.group.position)) {
          // Refresh even a standing pose on the first frame back in view.
          figure.drawn = -Infinity;
        } else if (sprites && (figure.walking || previousMotion !== figure.motion || now - figure.drawn > 140)) {
          const changed = sprites.draw(
            figure.canvas,
            p.actor,
            p.look,
            figure.motion,
            figure.locomotion.phase,
            false,
            reduced.matches,
            own
              ? gaze
              : answering && !figure.walking
                ? facePartner(figure.locomotion, figure.point, position, stance.reaction)
                : figure.locomotion,
          );
          if (changed) {
            figure.texture.needsUpdate = true;
            needsRender = true;
          }
          figure.drawn = now;
        }
        if (own && tools.update(now, figure.bodyMesh, figure.canvas, p.look, gaze, reduced.matches || !!current.fishing))
          needsRender = true;
        // Speech bubble: newest of chat line or sticker reaction.
        let text = '';
        let startedAt = 0;
        const reaction = p.reaction;
        if (reaction) {
          const expires = reaction.expiresAt ?? reaction.at + REACTION_TTL;
          if (Date.now() < expires) {
            text = reactionInfo(reaction.id)?.label ?? '';
            startedAt = reaction.at;
          }
        }
        const said = chatBubbles.get(p.actor);
        if (said && Date.now() < said.until && said.at >= startedAt)
          text = said.text;
        if (resting) {
          const talk = npcTalk.get(p.actor);
          if (talk && !answering && Date.now() < talk.until) text = talk.text;
          else if (talk) npcTalk.delete(p.actor);
        }
        if (text !== figure.bubbleText) {
          figure.bubbleText = text;
          figure.bubble.textContent = text;
          figure.bubble.hidden = !text;
        }
      }
      // Fishing bobber follows the overlay's phase (cast from where I stand).
      const fishing = current.fishing ?? null;
      const fishKey = fishing ? fishing.spot + ':' + fishing.phase : '';
      if (fishKey !== lastFishKey) {
        if (!fishing) world.season.setFishing(null);
        else {
          if (!lastFishKey) fishFrom = { ...position };
          world.season.setFishing({
            phase:
              fishing.phase === 'bite'
                ? 'bite'
                : fishing.phase === 'fight'
                  ? 'fight'
                  : fishing.phase === 'result'
                  ? 'caught'
                  : 'wait',
            from: fishFrom,
            to: bobberPoint(fishing.spot, fishFrom),
          });
        }
        lastFishKey = fishKey;
        transforms.invalidate();
        host.dataset.fishing = fishing?.phase ?? '';
        needsRender = true;
      }
      // Decisions run at 30 Hz, while walk interpolation, gestures, camera
      // and hit targets stay on the display clock.
      if (behaviorFrames.ready(now, 30)) {
        const at = serverNow();
        const people = [...figures.entries()].map(([id, f]) => ({
          id,
          name: id === current.self ? ACTORS[current.save.actor] ?? '' : '',
          x: f.point.x,
          z: f.point.z,
        }));
        const w = weatherOf(Math.floor((at + 9 * 3_600_000) / 86_400_000));
        // 주민 동행: companions walk beside their friend (lounge-companion-scene.ts).
        residentTargets = companionBubbles(residentFrames(companionSpots(npcsIn('village', at), people, 'village', at), people, at, {
          rain: w === 'rain' || w === 'storm',
          night,
          memory: residentMemory,
          canStand: villageCanWalk,
        }), at);
      }
      if (residentLayer.update(residentTargets, now, dt, camera, position, reduced.matches)) {
        needsRender = true;
        anyWalking = true;
      }
      residentLayer.positions(residentPositions);
      const seasonal = world.season.tick(now, dt, target);
      const iceMoved = world.ice.tick(now, Date.now() + (latest.current.clockOffset ?? 0));
      if (seasonal || iceMoved) needsRender = true;
      if (shadowPending && now >= nextShadow && renderer.shadowMap.enabled) {
        renderer.shadowMap.needsUpdate = true;
        needsRender = true;
      }
      const shouldRender =
        needsRender ||
        anyWalking ||
        cameraMoving ||
        !!press ||
        // Idle frames only move the river ripple; a slower tick saves battery.
        now - lastRender > 250;
      if (shouldRender) {
        prints.tick(now, trails);
        world.waters.tick(now, detailed, !!current.fishing);
        // Use the camera footprint, including free pan and overview.
        for (const job of world.valley.near(target, camera, now)) job.catch(() => {});
        if (assetsChanged) {
          assetsChanged = false;
          for (const id in world.loaded)
            if (host.dataset[id] !== world.loaded[id]) host.dataset[id] = world.loaded[id];
          host.dataset.modelsLoaded = String(Object.keys(world.loaded).length);
        }
        if (renderer.shadowMap.needsUpdate) {
          shadowPending = false;
          nextShadow = now + 220;
        }
        updateVillageInstances(world.root, camera);
        transforms.prepare(world.waters.root, seasonal ? world.season.root : undefined, iceMoved ? world.ice.root : undefined);
        renderVillage(renderer, scene, camera, world.root);
        drawCost.drew(now);
        residentLayer.project(camera, width, height);
        lastRender = now;
        needsRender = false;
        // Labels are projected on every rendered frame so they never lag.
        const mode = zoom < 1.5 ? 'overview' : 'walk';
        if (mode !== labelMode) {
          labelMode = mode;
          labels.dataset.mode = mode;
          labelsMeasured = -1e9;
        }
        if (now - labelsMeasured > 1500) {
          labelsMeasured = now;
          measureLabels();
        }
        const calm = now - cameraCalmSince > 160;
        const door = nearbyId.current,
          heading = requestedPlace.current?.id ?? null;
        if (mode === 'walk') {
          // Nearest building within reach, with a little hand-off margin.
          let best: PlaceLabel | null = null,
            bestDistance = LABEL_NEAR;
          for (const label of placeLabels) {
            const d = footprintDistance(label);
            if (d < bestDistance) {
              best = label;
              bestDistance = d;
            }
          }
          const held = placeLabels.find((label) => label.id === labelNearest);
          if (
            held &&
            best !== held &&
            footprintDistance(held) < LABEL_NEAR + LABEL_HANDOFF &&
            footprintDistance(held) < bestDistance + LABEL_HANDOFF
          )
            best = held;
          // At a door that building is the one worth naming.
          labelNearest = door ?? best?.id ?? null;
        }
        const bottomLimit = height - (width < 600 ? 150 : 90),
          // The zoom / locate column sits on the right edge.
          rightLimit = width - (width < 600 ? 60 : 74);
        const mine = `home-${current.save.actor}`;
        const rank = (label: PlaceLabel) =>
          label.id === door
            ? 0
            : label.id === hoverPlace
              ? 0.5
              : label.id === heading
              ? 1
              : label.id === labelNearest
                ? 2
                : label.id === mine
                  ? 3
                  : label.id.startsWith('home-')
                    ? 6
                    : label.id === 'farm'
                      ? 5
                      : 4;
        // Chips never overlap each other or my own name tag: higher-priority
        // ones win, the rest wait (hidden) until there is room.
        // On the whole-village map chips sit centred on their anchor and may
        // touch; while walking they sit above the roof, clear of my name tag.
        const overview = mode === 'overview';
        const selfAt = project(position.x, FIGURE_HEIGHT * 0.98, position.z);
        const taken = overview
          ? [...hud]
          : [...hud, { l: selfAt.x - 34, r: selfAt.x + 34, t: selfAt.y - 28, b: selfAt.y }];
        const nextOrderKey = [door, hoverPlace, heading, labelNearest, mine].join('|');
        if (orderKey !== nextOrderKey) {
          orderKey = nextOrderKey;
          // Start with map order every time to preserve ties.
          order.length = 0;
          order.push(...placeLabels);
          order.sort((a, b) => rank(a) - rank(b));
        }
        for (const label of order) {
          const element = label.element;
          if (!element) continue;
          const eligible = label.id === door || label.id === hoverPlace ||
            (calm && ((overview && label.id !== 'farm') || label.id === heading || label.id === labelNearest));
          // Hidden chips have no hit area. Keep projecting only through the
          // CSS fade so the trailing chip doesn't freeze while walking.
          if (!eligible && !label.shown && now >= (label.fadeUntil ?? 0)) continue;
          const at = project(label.ax, label.ay, label.az);
          const inView =
            at.inFront &&
            at.x > -20 &&
            at.x < width + 20 &&
            at.y > topLimit &&
            at.y < height + 10;
          let want = eligible && inView;
          // Keep the whole chip inside the scene (below the header card).
          const halfW = label.w / 2 + 6;
          let x = Math.min(Math.max(at.x, halfW), Math.max(halfW, rightLimit - halfW));
          const baseY = Math.min(
            Math.max(at.y, topLimit + label.h + 6),
            Math.max(topLimit + label.h + 6, bottomLimit),
          );
          let y = baseY;
          if (want) {
            // On the map a crowded chip may shift a little to make room.
            const pad = overview ? -3 : 3,
              v = label.h * 0.75,
              u = label.w * 0.6,
              shifts: [number, number][] = overview
                ? [[0, 0], [0, -v], [0, v], [u, 0], [-u, 0]]
                : [[0, 0]];
            let placed = false;
            for (const [dx, shift] of shifts) {
              const top = (overview ? baseY - label.h / 2 : baseY - label.h) + shift;
              const box = {
                l: x + dx - label.w / 2 - pad,
                r: x + dx + label.w / 2 + pad,
                t: top - pad,
                b: top + label.h + pad,
              };
              const hits = (o: { l: number; r: number; t: number; b: number }) =>
                o.l < box.r && box.l < o.r && o.t < box.b && box.t < o.b;
              // The door's own chip may touch other chips, never the controls.
              if (label.id === door ? !hud.some(hits) : !taken.some(hits)) {
                taken.push(box);
                x += dx;
                y = baseY + shift;
                placed = true;
                break;
              }
            }
            want = placed;
          }
          if (want !== label.shown) {
            label.shown = want;
            if (!want) label.fadeUntil = now + 400;
            element.dataset.show = String(want);
          }
          if (!want && now >= (label.fadeUntil ?? 0)) continue;
          element.style.transform = `translate3d(${x.toFixed(1)}px,${y.toFixed(1)}px,0) translate(-50%,${overview ? -50 : -100}%)`;
        }
        for (const sign of signs) {
          const element = sign.element;
          if (!element) continue;
          const at = project(sign.ax, sign.ay, sign.az);
          const box = {
            l: at.x - sign.w / 2,
            r: at.x + sign.w / 2,
            t: at.y - sign.h / 2,
            b: at.y + sign.h / 2,
          };
          const hits = (o: { l: number; r: number; t: number; b: number }) =>
            o.l < box.r && box.l < o.r && o.t < box.b && box.t < o.b;
          let want =
            !overview &&
            at.inFront &&
            box.l > 0 &&
            box.r < width &&
            box.t > topLimit &&
            box.b < height - 10 &&
            !placeLabels.find((label) => label.id === sign.id)?.shown &&
            !hud.some(hits);
          if (want) {
            // A house hidden behind another building keeps its sign hidden
            // too (it would float on the wrong roof).
            signPointer.set(projected.x, projected.y);
            raycaster.setFromCamera(signPointer, camera);
            const first = villagePlaceOnRay(raycaster.ray.origin, raycaster.ray.direction);
            if (first && first !== sign.id) want = false;
          }
          if (want !== sign.shown) {
            sign.shown = want;
            element.dataset.show = String(want);
          }
          if (want)
            element.style.transform = `translate3d(${at.x.toFixed(1)}px,${at.y.toFixed(1)}px,0) translate(-50%,-50%)`;
        }
        const headY = FIGURE_HEIGHT * 0.98;
        if (selfTag) {
          const at = project(position.x, headY, position.z);
          selfTag.style.transform = `translate(${at.x}px,${at.y}px) translate(-50%,-100%)`;
        }
        for (const [id, figure] of figures) {
          const own = id === current.self;
          const at = project(
            figure.point.x,
            figure.group.position.y + headY,
            figure.point.z,
          );
          const show =
            at.inFront && at.x > -40 && at.x < width + 40 && at.y > -20 && at.y < height + 20;
          if (figure.tag) {
            if (show) figure.tag.style.transform = `translate(${at.x}px,${at.y}px) translate(-50%,-100%)`;
            const visibility = show ? 'visible' : 'hidden';
            if (figure.tag.style.visibility !== visibility) figure.tag.style.visibility = visibility;
          }
          if (!figure.bubble.hidden)
            figure.bubble.style.transform = `translate(${at.x}px,${at.y - (own ? 30 : 26)}px) translate(-50%,-100%)`;
        }
      }
      if (now - lastData > 300) {
        miniSelfRef.current?.setAttribute('cx', String(position.x));
        miniSelfRef.current?.setAttribute('cy', String(position.z));
        if (routeRef.current) {
          const message = path.length
            ? '길을 따라 이동 중 · 방향키로 직접 걷기'
            : '도착했어요 · 주변을 자유롭게 둘러보세요';
          if (routeRef.current.textContent !== message) routeRef.current.textContent = message;
        }
        const debug = {
          follow: String(follow),
          actorPixels: (
            (VILLAGE_ACTOR_HEIGHT * zoom * height) /
            (camera.top - camera.bottom)
          ).toFixed(1),
          avatarX: position.x.toFixed(3),
          avatarZ: position.z.toFixed(3),
          surface: villageSurface(position),
          footprints: String(prints.count),
          walking: String(walking),
          motion: playerMotion.motion,
          facing: String(gaze.facing),
          direction: gaze.direction,
          zoom: zoom.toFixed(2),
          targetX: target.x.toFixed(3),
          targetZ: target.z.toFixed(3),
          overview: String(zoom < 1.5),
          labelNearest: labelNearest ?? '',
          labelsShown: placeLabels.filter((l) => l.shown).map((l) => l.id).join(','),
          signsShown: signs.filter((l) => l.shown).map((l) => l.id).join(','),
          residents: String(residents.length),
          valleyTextures: String(Math.round(world.valley.textureBytes() / 1048576)),
          valleyKinds: String(world.valley.loadedKinds()),
          valleyCells: String(world.valley.activeCells()),
          valleyLoading: String(world.valley.pendingKinds()),
          valleyFailed: String(world.valley.failedKinds()),
          drawCalls: String(renderer.info.render.calls),
          triangles: String(renderer.info.render.triangles),
        };
        for (const [key, value] of Object.entries(debug))
          if (host.dataset[key] !== value) host.dataset[key] = value;
        lastData = now;
      }
    };
    frame = requestAnimationFrame(animate);
    return () => {
      disposed = true;
      loungeAudio.setScene({ village: false });
      cancelAnimationFrame(frame);
      controls.current = null;
      activeDirections.clear();
      observer.disconnect();
      offSettings();
      window.removeEventListener('bumtadew:pause', pause);
      visibility.disconnect();
      world.listeners.delete(syncLoaded);
      if (!world.listeners.size) world.valley.pause();
      canvas.removeEventListener('pointerdown', down);
      canvas.removeEventListener('pointermove', drag);
      canvas.removeEventListener('pointerleave', leave);
      canvas.removeEventListener('pointerup', up);
      canvas.removeEventListener('pointercancel', cancel);
      canvas.removeEventListener('lostpointercapture', lostCapture);
      canvas.removeEventListener('wheel', wheel);
      canvas.removeEventListener('webglcontextlost', loss);
      canvas.removeEventListener('webglcontextrestored', restored);
      window.removeEventListener('keydown', keydown);
      window.removeEventListener('keydown', keyrun);
      host.removeEventListener('focusout', blur);
      window.removeEventListener('keyup', keyup);
      window.removeEventListener('blur', blur);
      document.removeEventListener('visibilitychange', visibilityChanged);
      tools.dispose();
      prints.dispose();
      for (const [id, figure] of figures) removeFigure(id, figure);
      residentLayer.dispose();
      scene.remove(world.root);
      disposeObject(marker);
      canvas.remove();
      // The renderer and the built world are kept for a fast return; a lost
      // context is discarded so the next visit (or retry) starts cleanly.
      if (contextLost || renderer.getContext().isContextLost()) {
        renderer.dispose();
        if (sharedRenderer === renderer) sharedRenderer = null;
      } else renderer.renderLists.dispose();
    };
  }, [attempt]);

  const retry = () => {
    if (sharedRenderer?.getContext().isContextLost()) {
      sharedRenderer.dispose();
      sharedRenderer = null;
    }
    setState('loading');
    setAttempt((value) => value + 1);
  };

  const minimapRoads = VILLAGE_PATHS.map(([x1, z1, x2, z2, w]) => (
    <line
      key={`${x1},${z1},${x2},${z2}`}
      x1={x1}
      y1={z1}
      x2={x2}
      y2={z2}
      stroke="#f7efd1"
      strokeWidth={Math.max(0.9, w * 0.8)}
      strokeLinecap="round"
    />
  ));

  return (
    <section className="hv-village" aria-label="범타듀 밸리 마을">
      <div className="hv-heading">
        <div>
          <span className="hv-eyebrow">
            <Trees size={15} /> 우리들의 마을
          </span>
          <h1>범타듀 밸리</h1>
          <p>여덟 친구의 골목에서 숲과 강 너머까지.</p>
        </div>
        <span className="hv-weather" data-phase={phase}>
          {phase === 'night' ? (
            <Moon size={20} />
          ) : phase === 'morning' ? (
            <Sunrise size={20} />
          ) : phase === 'evening' ? (
            <Sunset size={20} />
          ) : (
            <Sun size={20} />
          )}
          <span>
            {props.dayNight === false ? '산책하기 좋은 날' : DAY_PHASE_LABEL[phase]}
            <small>우리들의 범타듀 밸리</small>
          </span>
        </span>
      </div>
      <div className="hv-frame">
        <div
          ref={hostRef}
          className="hv-scene"
          role="application"
          tabIndex={0}
          aria-label="범타듀 밸리. 클릭해서 걷기, 방향키와 WASD로 이동, Shift로 달리기, 드래그로 지도 둘러보기, Esc로 메뉴"
          data-testid="village-3d"
          data-load-state={state}
          data-nearby-place=""
          data-entry-ready="false"
          data-destination=""
        >
          <div ref={plotTagRef} className="hv-plot-anchor" aria-hidden={!plotTag}>
            {plotTag && (
              <PlotTag
                actor={plotTag.actor}
                index={plotTag.index}
                me={props.save.actor}
                life={props.life}
                now={lifeClock}
              />
            )}
          </div>
          <WorldPops pops={pops} />
          <div ref={labelsRef} className="hv-labels" style={moodTagStyle(props.life?.mood?.faces)}>
            <button type="button" data-place="portal" data-show="false" className="hv-place hv-place-museum"
              aria-label="마을 포탈까지 걸어가기" onClick={() => controls.current?.visit(portalAt('village')!.point)}>
              <Glyph name="compass" size={18} /><span>포탈</span>
            </button>
            {VILLAGE_PLACES.map((place) => (
              <button
                key={place.id}
                type="button"
                data-place={place.id}
                data-owned={String(place.actor === props.save.actor)}
                className={`hv-place hv-place-${place.kind}${selected?.id === place.id ? ' is-selected' : ''}`}
                onClick={() => select(place)}
                aria-label={`${place.name} 둘러보기`}
                data-show="false"
              >
                <PlaceIcon place={place} />
                <span className="hv-place-full">{place.name}</span>
                <span className="hv-place-short">{placeShortName(place)}</span>
                {place.actor === props.save.actor && <small>내 집</small>}
              </button>
            ))}
            <button type="button" data-place="museum" className="hv-place hv-place-museum"
              onClick={() => controls.current?.visit(MUSEUM_FRONT)}
              aria-label="마을 박물관으로 걸어가기" data-show="false">
              <Landmark size={12} aria-hidden="true" />
              <span className="hv-place-full">마을 박물관</span>
              <span className="hv-place-short">박물관</span>
            </button>
            <span className="hv-sign" data-sign="museum" data-show="false" aria-hidden="true">마을 박물관</span>
            {farmBed(props.save.actor) && (
              <button
                type="button"
                className="hv-place hv-farm-label"
                data-farm-label="mine"
                onClick={() => {
                  const bed = farmBed(props.save.actor);
                  if (bed) controls.current?.visit(farmFront(bed));
                }}
                aria-label={`${ACTORS[props.save.actor]}의 텃밭으로 걸어가기`}
                data-show="false"
              >
                <Sprout size={12} aria-hidden="true" />
                <span className="hv-place-full">{ACTORS[props.save.actor]}의 텃밭</span>
                <span className="hv-place-short">텃밭</span>
                {readyCount > 0 && <small>수확 {readyCount}</small>}
              </button>
            )}
            {VILLAGE_PLACES.map((place) => (
              <span
                key={'sign-' + place.id}
                className={`hv-sign hv-sign-${place.kind}`}
                data-sign={place.id}
                data-show="false"
                aria-hidden="true"
              >
                {place.kind === 'home' ? placeShortName(place) : place.name}
              </span>
            ))}
            <span className="hv-self" data-self-label>
              {ACTORS[props.save.actor]}
              <small>나</small>
            </span>
          </div>
          {state === 'loading' && (
            <output className="hv-loading" aria-live="polite" aria-busy="true">
              <span className="l-spinner" />
              마을에 햇살을 들이는 중…
            </output>
          )}
          {(state === 'unavailable' || state === 'lost') && (
            <section
              className="hv-fallback"
              aria-live="polite"
              aria-labelledby="hv-fallback-title"
            >
              <Trees size={32} />
              <h2 id="hv-fallback-title">마을 안내소</h2>
              <p>
                {state === 'lost'
                  ? '입체 화면 연결이 잠시 끊겼어요. 다시 시도하면 마을로 돌아가요.'
                  : '이 브라우저에서 입체 그래픽(WebGL)을 켜지 못했어요.'}
                <br />
                아래에서 원하는 장소로 바로 들어갈 수도 있어요.
              </p>
              <button type="button" className="hv-retry" onClick={retry}>
                <RotateCcw size={16} /> 다시 시도
              </button>
              <div>
                {VILLAGE_PLACES.filter((place) =>
                  villageCanEnterPlace(place, props.save.actor),
                ).map((place) => (
                  <button
                    key={place.id}
                    onClick={() => props.onEnter(place.destination, place)}
                  >
                    {place.name}
                    <DoorOpen size={16} />
                  </button>
                ))}
              </div>
              <VillageLifeList
                actor={props.save.actor}
                life={props.life}
                clockOffset={props.clockOffset}
                onFarm={props.onFarm}
                onShop={props.onShop}
                onMail={props.onMail}
                onPick={props.onPick}
                onVisit={props.onVisit}
                online={props.players
                  .filter((p) => !p.id.startsWith('friend-'))
                  .map((p) => p.actor)}
              />
            </section>
          )}
        </div>
        <nav
          aria-label="친구와 마을 지도"
          className={`hv-minimap${miniOpen ? ' is-open' : ''}${miniExpanded ? ' is-expanded' : ''}`}
          data-testid="minimap"
        >
          <button
            type="button"
            className="hv-minimap-toggle"
            data-testid="minimap-toggle"
            aria-expanded={miniOpen}
            aria-controls="hv-minimap-body"
            onClick={() => { setMiniOpen(!miniOpen); setFriendGroup(null); }}
            aria-label={miniOpen ? '미니맵 접기' : '미니맵 펼치기'}
          >
            <Compass size={17} aria-hidden="true" />
            <span>{miniOpen ? '지도 접기' : '지도'}</span>
            {miniOpen ? <X size={14} aria-hidden="true" /> : <KeyHint action="map" />}
          </button>
          {miniOpen && (
            <div id="hv-minimap-body" className="hv-minimap-body">
              <div className="hv-minimap-tools">
                <strong>범타듀 밸리</strong>
                {/* HUD 다이어트 (D2): the place list (마을 안내) opens from the one map. */}
                <button type="button" onClick={() => { setSelected(null); setDirectory(true); setFriendGroup(null); }}
                  aria-expanded={directory} data-testid="minimap-places">
                  <MapIcon size={14} aria-hidden="true" />
                  장소
                </button>
                <button type="button" onClick={() => { setMiniExpanded(!miniExpanded); setFriendGroup(null); }}
                  aria-expanded={miniExpanded} aria-label={miniExpanded ? '미니맵 축소' : '미니맵 확대'}
                  data-testid="minimap-resize">
                  {miniExpanded ? <Minus size={14} /> : <Plus size={14} />}
                  {miniExpanded ? '축소' : '확대'}
                </button>
              </div>
              <div className="hv-minimap-map">
                <button
                  type="button"
                  className="hv-minimap-overview"
                  onClick={() => controls.current?.overview()}
                  aria-label="미니맵으로 전체 보기"
                >
                  <svg
                    viewBox={[
                      MINI_BOX.x,
                      MINI_BOX.y,
                      MINI_BOX.w,
                      MINI_BOX.h,
                    ].join(' ')}
                    aria-hidden="true"
                  >
                    <rect
                      x={-VILLAGE_BOUNDS.width / 2}
                      y={-VILLAGE_BOUNDS.depth / 2}
                      width={VILLAGE_BOUNDS.width}
                      height={VILLAGE_BOUNDS.depth}
                      rx="3"
                      fill="#dce3ba"
                    />
                    <rect
                      x={-VILLAGE_BOUNDS.width / 2}
                      y={VILLAGE_BEACH.z0}
                      width={VILLAGE_BOUNDS.width}
                      height={VILLAGE_BOUNDS.depth / 2 - VILLAGE_BEACH.z0}
                      fill="#ecdcae"
                    />
                    {VILLAGE_YARDS.map((y) => (
                      <rect
                        key={'yard-' + y.actor}
                        x={y.x0 + 0.25}
                        y={y.z0}
                        width={y.x1 - y.x0 - 0.5}
                        height={y.z1 - y.z0}
                        rx="0.5"
                        fill={y.actor === props.save.actor ? '#e9d48f' : '#cfd9a6'}
                      />
                    ))}
                    {minimapRoads}
                    <rect
                      x={-VILLAGE_BOUNDS.width / 2}
                      y={VILLAGE_RIVER.minZ}
                      width={VILLAGE_BOUNDS.width}
                      height={VILLAGE_RIVER.maxZ - VILLAGE_RIVER.minZ}
                      fill="#96c9c2"
                    />
                    {[VILLAGE_POND, VILLAGE_LAKE, VILLAGE_FALLS].map((w) => (
                      <circle key={w.id} cx={w.x} cy={w.z} r={w.radius} fill="#96c9c2" />
                    ))}
                    <circle cx={VILLAGE_ROCKS.x} cy={VILLAGE_ROCKS.z} r={VILLAGE_ROCKS.radius} fill="#9b958a" />
                    <rect
                      x={VILLAGE_HARBOR.x - VILLAGE_HARBOR.width / 2}
                      y={VILLAGE_BOUNDS.depth / 2 - 1.2}
                      width={VILLAGE_HARBOR.width}
                      height={1.2}
                      fill="#b58d58"
                    />
                    <rect
                      x={VILLAGE_PIER.x - 1.2}
                      y={VILLAGE_PIER.z - VILLAGE_PIER.width / 2}
                      width={1.2}
                      height={VILLAGE_PIER.width}
                      fill="#b58d58"
                    />
                    {[VILLAGE_MUSEUM, VILLAGE_BOARD].map((b) => (
                      <rect
                        key={b.id}
                        x={b.x - b.width / 2}
                        y={b.z - b.depth / 2 - (b.id === 'board' ? 0.3 : 0)}
                        width={b.width}
                        height={Math.max(0.8, b.depth)}
                        rx="0.3"
                        fill={b.id === 'museum' ? '#6f8fa3' : '#c9a06a'}
                      />
                    ))}
                    {VILLAGE_RIVER.bridges.map((b) => (
                      <rect
                        key={b.x}
                        x={b.x - b.halfWidth}
                        y={VILLAGE_RIVER.minZ - 0.4}
                        width={b.halfWidth * 2}
                        height={VILLAGE_RIVER.maxZ - VILLAGE_RIVER.minZ + 0.8}
                        fill="#b58d58"
                      />
                    ))}
                    {VILLAGE_PLACES.map((p) => (
                      <rect
                        key={p.id}
                        x={p.x - p.width / 2}
                        y={p.z - p.depth / 2}
                        width={p.width}
                        height={p.depth}
                        rx="0.6"
                        fill={p.roofColor}
                        stroke={p.id === nearestPlace ? '#fff7d6' : 'none'}
                        strokeWidth="0.9"
                      />
                    ))}
                    <rect
                      x={VILLAGE_MARKET.x - VILLAGE_MARKET.width / 2}
                      y={VILLAGE_MARKET.z - VILLAGE_MARKET.depth / 2}
                      width={VILLAGE_MARKET.width}
                      height={VILLAGE_MARKET.depth}
                      rx="0.4"
                      fill="#e56b5d"
                    />
                    {VILLAGE_DISTRICTS.map((d) => (
                      <circle
                        key={d.id}
                        cx={d.point.x}
                        cy={d.point.z}
                        r="1.6"
                        fill={d.color}
                      />
                    ))}
                    {/* 재능 산나물 눈: today's forage still to pick. */}
                    {props.life?.growth?.mods.forageMap &&
                      (props.life.me.spawns ?? [])
                        .filter((sp) => sp.kind === 'forage' && !sp.taken)
                        .map((sp) => {
                          const at = SPAWN_BY_ID[sp.spot];
                          return at ? (
                            <circle key={'forage-' + sp.spot} cx={at.x} cy={at.z} r="1.1" fill="#7fae4f" stroke="#fff7d6" strokeWidth="0.4" data-testid="minimap-forage" />
                          ) : null;
                        })}
                    <circle cx={portalAt('village')!.point.x} cy={portalAt('village')!.point.z} r="2.2" fill="#dfc68c" stroke="#88623d" strokeWidth="0.7" />
                    <circle
                      ref={miniSelfRef}
                      cx={VILLAGE_START.x}
                      cy={VILLAGE_START.z}
                      r="2"
                      fill="#fff6dd"
                      stroke="#536642"
                      strokeWidth="1"
                    />
                  </svg>
                </button>
                {VILLAGE_PLACES.map((p) => {
                  const named =
                    miniExpanded || p.kind !== 'home' ||
                    p.actor === props.save.actor ||
                    p.id === nearestPlace ||
                    p.id === selected?.id;
                  return (
                    <button
                      key={p.id}
                      type="button"
                      className="hv-minimap-place"
                      data-minimap-place={p.id}
                      data-named={String(named)}
                      data-nearest={String(p.id === nearestPlace)}
                      style={{
                        left: `${((p.x - MINI_BOX.x) / MINI_BOX.w) * 100}%`,
                        top: `${((p.z - MINI_BOX.y) / MINI_BOX.h) * 100}%`,
                      }}
                      onClick={() => {
                        select(p);
                        if (miniExpanded) setMiniExpanded(false);
                      }}
                      aria-label={`${p.name}${p.id === nearestPlace ? ' (가장 가까운 곳)' : ''} 걸어가기`}
                    >
                      <span aria-hidden="true">
                        {p.actor === props.save.actor ? '내 집' : placeShortName(p)}
                      </span>
                    </button>
                  );
                })}
                <button type="button" className="hv-minimap-place" data-minimap-place="museum"
                  data-named="true" data-nearest={String(nearestPlace === 'museum')}
                  style={{ left: `${((VILLAGE_MUSEUM.x - MINI_BOX.x) / MINI_BOX.w) * 100}%`, top: `${((VILLAGE_MUSEUM.z - MINI_BOX.y) / MINI_BOX.h) * 100}%` }}
                  onClick={() => controls.current?.visit(MUSEUM_FRONT)} aria-label="마을 박물관으로 걸어가기">
                  <span aria-hidden="true">박물관</span>
                </button>
                {DISTRICT_IDS.map((id) => {
                  const d = DISTRICTS[id];
                  const open = districtOpen(id, { flags: props.life?.flags, pass: props.life?.districts?.pass });
                  const pin = miniEdge(d.gate.stand);
                  return (
                    <button type="button" key={id} className="hv-minimap-place" data-minimap-place={'district-' + id}
                      data-named={String(open || miniExpanded)} data-nearest="false"
                      style={{ left: `${((pin.x - MINI_BOX.x) / MINI_BOX.w) * 100}%`, top: `${((pin.z - MINI_BOX.y) / MINI_BOX.h) * 100}%` }}
                      onClick={() => controls.current?.visit(d.gate.stand)} aria-label={`${d.name}${open ? '' : ' (아직 닫힘)'} 입구로 걸어가기`}>
                      {/* The north gates sit close together: the compact map uses the short names. */}
                      <span aria-hidden="true">{open ? (miniExpanded ? d.name : REGIONS[id].short) : `${miniExpanded ? d.name : REGIONS[id].short} · 닫힘`}</span>
                    </button>
                  );
                })}
                {friendGroups.map((group) => {
                  const friend = group.friends[0], clustered = group.friends.length > 1;
                  const label = clustered
                    ? group.friends.map((p) => ACTORS[p.actor]).join(' · ') + ' 위치 목록'
                    : `${ACTORS[friend.actor]}${bdayNote(friend.actor)} · ${friend.location}${friend.indoor ? ' 안' : ''}`;
                  return <button type="button" key={group.key} className="hv-minimap-friend"
                    data-minimap-friend={clustered ? undefined : friend.actor}
                    data-minimap-cluster={clustered ? group.friends.length : undefined}
                    data-indoor={String(group.friends.every((p) => p.indoor))}
                    aria-label={clustered ? label : label + ' 위치로 걸어가기'} title={label}
                    aria-expanded={clustered ? friendGroup === group.key : undefined}
                    aria-controls={clustered ? 'hv-minimap-peers' : undefined}
                    onKeyDown={onFriendKey}
                    style={{ left: `${((miniEdge(group.point).x - MINI_BOX.x) / MINI_BOX.w) * 100}%`, top: `${((miniEdge(group.point).z - MINI_BOX.y) / MINI_BOX.h) * 100}%` }}
                    onClick={() => clustered ? setFriendGroup(friendGroup === group.key ? null : group.key) : followFriend(friend)}>
                    <b aria-hidden="true">{clustered ? group.friends.length : ACTORS[friend.actor].slice(0, 1)}</b>
                    <span>{clustered ? `친구 ${group.friends.length}명` : ACTORS[friend.actor] + bdayNote(friend.actor) + (friend.indoor ? ' · 실내' : '')}</span>
                    {group.friends.some((p) => bdayToday.includes(p.actor)) && <i className="l-bday-pin" aria-hidden="true" data-testid="minimap-bday">🎂</i>}
                  </button>;
                })}
              </div>
              <button type="button" className="hv-minimap-portal" data-minimap-place="portal"
                onClick={() => { controls.current?.visit(portalAt('village')!.point); if (miniExpanded) setMiniExpanded(false); }}
                aria-label="마을 포탈까지 걸어가기"><Glyph name="compass" size={16} /> 포탈까지 걸어가기</button>
              <small className="hv-minimap-note">
                {nearestPlace
                  ? `가까운 곳 · ${nearestPlace === 'museum' ? '마을 박물관' : (VILLAGE_PLACES.find((p) => p.id === nearestPlace)?.name ?? '내 텃밭')}`
                  : '건물을 클릭하면 걸어가요'}
              </small>
              <small className="hv-minimap-legend">나: 빈 원 · 친구 {friendPins.length}명 · 숫자: 모여 있는 친구</small>
              {shownFriends && shownFriends.friends.length > 1 && (
                <section id="hv-minimap-peers" className="hv-minimap-peers" aria-label="모여 있는 친구들">
                  <header><strong>여기 있는 친구들</strong><button type="button" aria-label="친구 위치 목록 닫기" onKeyDown={onFriendKey} onClick={() => setFriendGroup(null)}><X size={16} /></button></header>
                  {shownFriends.friends.map((friend) => <button type="button" key={friend.id}
                    data-minimap-friend={friend.actor} data-indoor={String(friend.indoor)}
                    onKeyDown={onFriendKey} onClick={() => followFriend(friend)}>
                    <strong>{ACTORS[friend.actor]}{bdayToday.includes(friend.actor) && <em className="l-bday-badge">오늘 생일</em>}</strong>
                    <small>{friend.location}{friend.indoor ? ' 안' : ''}</small>
                    <Footprints size={15} aria-hidden="true" />
                  </button>)}
                </section>
              )}
            </div>
          )}
        </nav>
        {directory && (
          <aside className="hv-directory" aria-label="마을 장소">
            <header>
              <strong>어디로 가볼까요?</strong>
              <button
                onClick={() => setDirectory(false)}
                aria-label="마을 안내 닫기"
              >
                <X size={17} />
              </button>
            </header>
            <span className="hv-directory-sub">범타듀의 하루</span>
            {farmBed(props.save.actor) && (
              <button
                data-district="farm"
                onClick={() => {
                  const bed = farmBed(props.save.actor);
                  setSelected(null);
                  setDirectory(false);
                  setDistrict(`${ACTORS[props.save.actor]}의 텃밭`);
                  if (bed) controls.current?.visit(farmFront(bed));
                }}
              >
                <span className="hv-place-dot" style={{ background: '#8a6242' }} />
                <span>
                  <strong>{ACTORS[props.save.actor]}의 텃밭</strong>
                  <small>
                    내 집 앞 {props.life?.me.farm.length ?? 6}칸 · {readyCount ? `수확할 작물 ${readyCount}개` : '씨앗 심기 · 물 주기'}
                  </small>
                </span>
                <ArrowRight size={15} />
              </button>
            )}
            <button
              data-district="orchard"
              onClick={() => {
                setSelected(null);
                setDirectory(false);
                setDistrict('과일나무');
                const ripe = FRUIT_TREES.find(
                  (t) => (props.life?.me.fruitReadyAt?.[t] ?? 0) <= lifeClock,
                );
                const p = FRUIT_TREE_POINTS[ripe ?? FRUIT_TREES[0]];
                // Stand on the tree's village side: south of the riverside
                // tree the river bank is in reach and E would fish instead.
                if (p) controls.current?.visit({ x: p.x + 1.2, z: p.z + (p.z > 0 ? -1.4 : 1.4) });
              }}
            >
              <span className="hv-place-dot" style={{ background: '#e04a3a' }} />
              <span>
                <strong>과일나무</strong>
                <small>
                  {ripeTrees ? `지금 딸 수 있는 나무 ${ripeTrees}그루` : '6시간마다 다시 익어요'}
                </small>
              </span>
              <ArrowRight size={15} />
            </button>
            {(
              [
                ...FISH_SPOTS.map((spot) => {
                  const block = spotBlock(spot, props.life?.flags ?? [], props.life?.me.fishing?.rod ?? 1, lifeClock);
                  return [
                    'fish-' + spot,
                    `${SPOT_INFO[spot].name} 낚시`,
                    block === 'flag'
                      ? '데크 수리가 필요해요'
                      : block === 'rod'
                        ? '낚싯대 2단계부터'
                        : block === 'night'
                          ? '저녁 7시~새벽 5시'
                          : SPOT_INFO[spot].note,
                    block ? '#9aa8ad' : '#4f8aa6',
                    FISH_STAND[spot],
                  ] as const;
                }),
                ['museum', '마을 박물관', '기증하고 이름을 남겨요', '#6f8fa3', MUSEUM_FRONT],
                ['board', '마을 게시판', '함께 채우는 꾸러미', '#c9a06a', BOARD_FRONT],
              ] as const
            ).map(([id, name, sub, color, point]) => (
              <button
                key={id}
                data-district={id}
                onClick={() => {
                  setSelected(null);
                  setDirectory(false);
                  setDistrict(name);
                  controls.current?.visit(point);
                }}
              >
                <span className="hv-place-dot" style={{ background: color }} />
                <span>
                  <strong>{name}</strong>
                  <small>{sub}</small>
                </span>
                <ArrowRight size={15} />
              </button>
            ))}
            {(props.life?.me.spawns ?? []).some((sp) => !sp.taken) && (
              <button
                data-district="spawns"
                onClick={() => {
                  setSelected(null);
                  setDirectory(false);
                  setDistrict('오늘의 채집');
                  const open = (props.life?.me.spawns ?? []).find((sp) => !sp.taken);
                  const p = open ? SPAWN_POINTS[open.spot] : null;
                  if (p) controls.current?.visit(p);
                }}
              >
                <span className="hv-place-dot" style={{ background: '#6aa84f' }} />
                <span>
                  <strong>오늘의 채집 · 곤충</strong>
                  <small>
                    남은 곳 {(props.life?.me.spawns ?? []).filter((sp) => !sp.taken).length}군데 · 가까운 곳으로
                  </small>
                </span>
                <ArrowRight size={15} />
              </button>
            )}
            <span className="hv-directory-sub">함께 노는 곳</span>
            {VILLAGE_PLACES.filter((p) => p.kind !== 'home').map((p) => (
              <button key={p.id} onClick={() => select(p)}>
                <span
                  className="hv-place-dot"
                  style={{ background: p.roofColor }}
                />
                <span>
                  <strong>{p.name}</strong>
                  <small>{p.subtitle}</small>
                </span>
                <ArrowRight size={15} />
              </button>
            ))}
            <button
              data-district="market"
              onClick={() => {
                setSelected(null);
                setDirectory(false);
                setDistrict(VILLAGE_MARKET.name);
                controls.current?.visit({
                  x: VILLAGE_MARKET.x,
                  z: VILLAGE_MARKET.z + VILLAGE_MARKET.depth / 2 + 0.8,
                });
              }}
            >
              <span className="hv-place-dot" style={{ background: '#e56b5d' }} />
              <span>
                <strong>{VILLAGE_MARKET.name}</strong>
                <small>씨앗 · 희귀 소품 · 수확물 팔기</small>
              </span>
              <ArrowRight size={15} />
            </button>
            <span className="hv-directory-sub">강 너머, 숲 가까이</span>
            {VILLAGE_DISTRICTS.map((d) => (
              <button
                key={d.id}
                data-district={d.id}
                onClick={() => {
                  setSelected(null);
                  setDirectory(false);
                  setDistrict(d.name);
                  controls.current?.visit(d.point);
                }}
              >
                <span
                  className="hv-place-dot"
                  style={{ background: d.color }}
                />
                <span>
                  <strong>{d.name}</strong>
                  <small>{d.description}</small>
                </span>
                <ArrowRight size={15} />
              </button>
            ))}
            <span className="hv-directory-sub">친구들의 골목</span>
            <div className="hv-home-list">
              {VILLAGE_PLACES.filter((p) => p.kind === 'home').map((p) => (
                <button key={p.id} onClick={() => select(p)}>
                  <House size={14} />
                  {ACTORS[p.actor!]}
                  {p.actor === props.save.actor && <small>나</small>}
                </button>
              ))}
            </div>
          </aside>
        )}
        <div className="hv-camera" aria-label="마을 화면 조절">
          <button
            onClick={() => controls.current?.zoom(0.45)}
            aria-label="마을 확대"
          >
            <Plus size={18} />
          </button>
          <button
            onClick={() => controls.current?.zoom(-0.45)}
            aria-label="마을 축소"
          >
            <Minus size={18} />
          </button>
          <span />
          <button
            onClick={() => controls.current?.home()}
            aria-label="내 위치 보기"
          >
            <LocateFixed size={18} />
          </button>
        </div>
        {district && !nearby && !action && (
          <section className="hv-route" aria-label="산책 목적지">
            <Trees size={18} />
            <div>
              <strong>{district}</strong>
              <output ref={routeRef}>길을 따라 이동 중</output>
            </div>
            <button
              aria-label="산책 경로 닫기"
              onClick={() => {
                controls.current?.stop();
                setDistrict(null);
              }}
            >
              <X size={16} />
            </button>
          </section>
        )}
        {(action || nearby) && state !== 'unavailable' && state !== 'lost' && (
          // The place and what E does there hang together as one sign (UI audit P1-6).
          <div className="hv-action-sign">
            <section
              className={
                'hv-entry-prompt' +
                (action?.target.type === 'spot' ? ' hv-spot-prompt' : '')
              }
              aria-live="polite"
              data-testid={
                action?.target.type === 'spot'
                  ? 'village-spot-prompt'
                  : 'village-entry-prompt'
              }
              data-place={doorPlace?.id}
              data-spot={
                action?.target.type === 'spot' ? action.target.spot.kind : undefined
              }
              data-entry-ready={doorPlace ? String(!!nearby?.canEnter) : undefined}
            >
              {action?.target.type === 'spot' ? (
                <SpotPrompt
                  spot={action.target.spot}
                  life={props.life ?? null}
                  clockOffset={props.clockOffset ?? 0}
                  actionKey={actionKey}
                  actor={props.save.actor}
                />
              ) : doorPlace ? (
                <div>
                  <strong>
                    {doorPlace.name}
                    {doorCount !== undefined && (
                      <span className="hv-inside" data-testid="door-count">
                        {' · '}
                        {doorCount > 0 ? `안에 ${doorCount}명` : '안에 아무도 없어요'}
                      </span>
                    )}
                  </strong>
                  <small>
                    {action
                      ? doorPlace.kind === 'home' &&
                        doorPlace.actor !== props.save.actor
                        ? `놀러 가서 방명록을 남겨요 · ${actionKey}`
                        : `${actionKey} 또는 옆 버튼으로 들어가요`
                      : '주민의 집이에요. 집 앞에서 인사해요.'}
                  </small>
                </div>
              ) : null}
            </section>
            <ActionButton
              className="hv-action"
              kind={action?.kind ?? null}
              label={action?.label}
              detail={actionDetail}
              shortcut={actionKey}
              disabled={actionDisabled || !!action?.disabled}
              onPress={() => {
                if (action) controls.current?.act(action);
              }}
            />
          </div>
        )}
        {selected && !nearby && !action && (
          <section className="hv-place-card" aria-label="선택한 장소">
            <div
              className="hv-place-monogram"
              style={{ background: selected.color }}
            >
              {selected.kind === 'home' ? (
                <House size={25} />
              ) : (
                <DoorOpen size={25} />
              )}
            </div>
            <div>
              <small>
                {selected.kind === 'home'
                  ? '친구들의 골목'
                  : selected.kind === 'tavern'
                    ? '밤 항구 옆 해변 언덕'
                    : selected.kind === 'realty' || selected.kind === 'furniture'
                      ? '서쪽 다리 건너 상점가'
                      : '광장 옆 작은 아지트'}
              </small>
              <h2>{selected.name}</h2>
              <p>{selected.subtitle}</p>
            </div>
            <button
              className="hv-enter"
              onClick={() => {
                if (!villageCanEnterPlace(selected, props.save.actor)) {
                  controls.current?.go(selected);
                } else controls.current?.enter(selected);
              }}
            >
              {!villageCanEnterPlace(selected, props.save.actor)
                ? '집 앞에서 만나기'
                : '걸어서 들어가기'}
              <ArrowRight size={16} />
            </button>
            <button
              className="hv-card-close"
              aria-label="장소 안내 닫기"
              onClick={() => setSelected(null)}
            >
              <X size={16} />
            </button>
          </section>
        )}
        <div className="hv-map-caption" aria-hidden="true">
          <span>범타듀</span>
          <small>작은 집들이 모여, 우리의 동네</small>
        </div>
      </div>
      <div className="hv-bottom">
        <span>
          <Footprints size={15} />
          클릭해서 걷기 <i>·</i> 드래그로 둘러보기 <i>·</i> 휠로 확대{' '}
          <i>·</i> 방향키 / {[keys.up, keys.left, keys.down, keys.right].map(keyLabel).join('')}{' '}
          <i>·</i> Esc 메뉴
        </span>
        <button onClick={props.onRequest}>
          <Send size={14} />
          함께할 게임 초대
        </button>
      </div>
      {state === 'partial' && (
        <output
          className="hv-partial"
          aria-live="polite"
          style={{ display: 'block' }}
        >
          일부 마을 소품을 불러오지 못했어요. 마을 산책과 건물 입장은 이용할 수
          있어요.
        </output>
      )}
      <p className="hv-credit">
        주택·과일나무·수국·소파·튤립·회관·온실·박물관·게시판·무대·쉼터·울타리·데크
        원본 모델:{' '}
        <a
          href="https://karchive.vibeline.co.kr/models"
          target="_blank"
          rel="noreferrer"
        >
          kArchive
        </a>{' '}
        · 출처: 쓰레드 dogfooter. 테라스 가구: 3DAssets.dev (CC0).
      </p>
    </section>
  );
}

function remaining(ms: number) {
  const minutes = Math.max(1, Math.ceil(ms / 60_000));
  return minutes >= 60
    ? `${Math.floor(minutes / 60)}시간 ${minutes % 60 ? (minutes % 60) + '분' : ''}`.trim()
    : `${minutes}분`;
}

/** What the action button will do here (farm, market, trees, mailbox, friends). */
function SpotPrompt({
  spot,
  life,
  clockOffset,
  actionKey,
  actor,
}: {
  spot: VillageSpot;
  life: LifeView | null;
  clockOffset: number;
  /** Label of the action key (E unless rebound). */
  actionKey: string;
  actor: number;
}) {
  // Server clock that also wakes exactly when a crop or this tree is ready.
  const clock = useServerClock(
    clockOffset,
    spot.kind === 'farm'
      ? (life?.me.farm.map((p) => p.readyAt) ?? [])
      : spot.kind === 'tree'
        ? [life?.me.fruitReadyAt?.[spot.id] ?? spot.readyAt]
        : [],
  );
  const key = ' · ' + actionKey;
  if (spot.kind === 'farm') {
    const farm = life?.me.farm ?? [];
    const ready = farm.filter((p) => p.crop && (p.readyAt ?? Infinity) <= clock).length;
    const empty = farm.filter((p) => !p.crop && !p.locked && !p.fixture).length;
    const thirsty = farm.filter(
      (p) => p.crop && p.wateredAt === null && !p.rained && (p.readyAt ?? Infinity) > clock,
    ).length;
    return (
      <div>
        <strong>
          <Sprout size={14} /> {ACTORS[actor]}의 텃밭
        </strong>
        <small>
          {!life
            ? '마을에 연결되면 돌볼 수 있어요'
            : ready
              ? `수확할 작물 ${ready}개${key}`
              : empty
                ? `빈 밭 ${empty}칸${key}`
                : thirsty
                  ? `물 줄 작물 ${thirsty}칸${key}`
                  : '물을 다 줬어요 · 쑥쑥 자라는 중'}
        </small>
      </div>
    );
  }
  if (spot.kind === 'commons')
    return (
      <div>
        <strong>
          <Sprout size={14} /> 마을 공동 밭
        </strong>
        <small>함께 가꾸는 밭이에요 · {ACTORS[actor]}의 밭은 우리 농장의 집 앞에 있어요{key}</small>
      </div>
    );
  if (spot.kind === 'market')
    return (
      <div>
        <strong>
          <Store size={14} /> 가게 안내판
        </strong>
        <small>어느 가게에서 무엇을 사고파는지{key}</small>
      </div>
    );
  if (spot.kind === 'mailbox') {
    const unread = life?.me.mailUnread ?? 0;
    return (
      <div>
        <strong>
          <Mail size={14} /> {ACTORS[actor]}의 우편함
        </strong>
        <small>
          {unread ? `읽지 않은 편지 ${unread}통` : '새 편지가 없어요'}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'tree') {
    const readyAt = life?.me.fruitReadyAt?.[spot.id] ?? spot.readyAt;
    const ready = !readyAt || readyAt <= clock;
    const index = Object.keys(FRUIT_TREE_POINTS).indexOf(spot.id) + 1;
    return (
      <div>
        <strong>
          <Apple size={14} /> {index}번 과일나무
        </strong>
        <small>
          {!life
            ? '마을에 연결되면 딸 수 있어요'
            : ready
              ? `잘 익은 과일이 달렸어요${key}`
              : `${remaining(readyAt - clock)} 뒤에 다시 익어요`}
        </small>
      </div>
    );
  }
  if (spot.kind === 'fish') {
    const info = SPOT_INFO[spot.spot];
    const block = spotBlock(spot.spot, life?.flags ?? [], life?.me.fishing?.rod ?? 1, clock);
    const biting = life?.calendar
      ? fishCandidates(spot.spot, life.calendar.season, life.weather?.today ?? 'sunny', clock)
          .slice()
          .sort((a, b) => b.weight - a.weight)
          .slice(0, 6)
      : [];
    const dex = life?.me.dex ?? [];
    return (
      <div className="hv-fish-prompt" data-spot={spot.spot}>
        <strong>
          <Glyph name="hook" size={15} /> {info.name}
        </strong>
        <small>
          {block === 'flag'
            ? '데크가 부서져 있어요 · 마을 게시판의 봄나물 꾸러미로 고칠 수 있어요'
            : block === 'rod'
              ? '물살이 세요 · 상점에서 낚싯대를 2단계로 바꿔 주세요'
              : block === 'night'
                ? '항구는 저녁 7시부터 새벽 5시까지 열려요'
                : `${info.note}${key}`}
        </small>
        {!block && biting.length > 0 && (
          <span className="hv-fish-now" aria-label="지금 무는 물고기">
            {biting.map((f) => (
              <span key={f.id} data-known={dex.includes(f.id) || undefined} data-rare={f.weight < 10 || undefined} title={dex.includes(f.id) ? f.name : '아직 못 만난 물고기'}>
                <ItemIcon id={f.id} size={24} />
              </span>
            ))}
          </span>
        )}
      </div>
    );
  }
  if (spot.kind === 'spawn') {
    const Icon = spot.mode === 'bug' ? Bug : Leaf;
    return (
      <div>
        <strong>
          <Icon size={14} /> {itemName(spot.item)}
        </strong>
        <small>
          {spot.mode === 'bug' ? '살금살금 다가가서 잡아요' : '오늘 여기서 주울 수 있어요'}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'museum')
    return (
      <div>
        <strong>
          <Landmark size={14} /> 마을 박물관
        </strong>
        <small>
          처음 기증하면 이름이 남아요 · 기증 {Object.keys(life?.museum ?? {}).length}종{key}
        </small>
      </div>
    );
  if (spot.kind === 'signpost') {
    return (
      <div>
        <strong>
          <Store size={14} /> 친구에게 가기
        </strong>
        <small>
          친구가 있는 구역 입구로 바로 가요 · 가 본 곳만{key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'board') {
    const done = (life?.bundles ?? []).filter((b) => b.done).length;
    return (
      <div>
        <strong>
          <ClipboardList size={14} /> 마을 게시판
        </strong>
        <small>
          함께 채우는 꾸러미 · {done}/{life?.bundles?.length ?? 8} 완성{key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'friendFarm') {
    const done = !!life?.me.waterFriend?.includes(spot.actor);
    return (
      <div>
        <strong>
          <Droplets size={14} /> {ACTORS[spot.actor]}의 텃밭
        </strong>
        <small>{done ? '오늘은 이미 물을 줬어요 · 내일 또 도와줘요' : `친구 밭에 물 주기 · 하루 한 번 추억이 쌓여요${key}`}</small>
      </div>
    );
  }
  if (spot.kind === 'fountain')
    return (
      <div>
        <strong>
          <Sparkles size={14} /> 광장 분수
        </strong>
        <small>하루 한 번 소원을 빌 수 있어요{key}</small>
      </div>
    );
  if (spot.kind === 'forge') {
    const g = life?.growth;
    return (
      <div>
        <strong>
          <Anvil size={14} /> {g?.forgeOpen ? '대장간 · 오른' : '무너진 공방'}
        </strong>
        <small>
          {!g?.forgeOpen
            ? '마을 개척 “대장간 재건”으로 다시 세워요'
            : g.forge?.ready
              ? '맡긴 도구가 다 됐대요'
              : g.forge
                ? '맡긴 도구를 두드리는 중 · 내일 아침 6시'
                : '도구를 맡기면 다음 날 아침에 찾아요'}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'node') {
    const Icon = spot.node === 'rock' ? Pickaxe : Axe;
    return (
      <div>
        <strong>
          <Icon size={14} /> {NODE_INFO[spot.node].name}
        </strong>
        <small>
          {spot.node === 'rock' ? '돌 · 가끔 구리 광석' : '나무'} · 오늘 한 번{key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'gate') {
    const open = !!life?.growth?.regions?.hill.open;
    return (
      <div>
        <strong>
          <Axe size={14} /> 뒷산 가는 길
        </strong>
        <small>
          {open ? '나무꾼의 능선 · 곰바위 동굴 광산' : '마을 개척 “산길 정비”로 길을 닦아요'}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'district') {
    const d = DISTRICTS[spot.id];
    return (
      <div>
        <strong>
          <Store size={14} /> {d.no ? `${d.no}. ` : ''}{d.name}
        </strong>
        <small>
          {districtOpen(spot.id, { flags: life?.flags, pass: life?.districts?.pass }) ? `${d.gate.road} · ${d.tagline}` : `${d.hint}${goalText(spot.id, life)}`}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'resident') {
    const s = life ? npcSpot(spot.npc, life.serverNow) : null;
    return (
      <div>
        <TalkBookPreload npc={spot.npc} />
        <strong>
          <MessageCircle size={14} /> {NPCS[spot.npc].name}
        </strong>
        <small>
          {NPCS[spot.npc].role}
          {companionNpcs(life?.serverNow ?? 0).has(spot.npc) ? ' · 같이 다니는 중' : s ? ` · ${s.label}` : ''}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'portal') return <div><strong><Glyph name="compass" size={16} /> 마을 포탈</strong><small>열린 구역의 포탈로 무료 이동{key}</small></div>;
  if (spot.kind === 'fete') {
    const fete = life?.social?.fete;
    return (
      <div>
        <strong>
          <Sparkles size={14} /> {fete?.name ?? '마을 축제'}
        </strong>
        <small>
          {fete ? `${fete.game} · ${fete.extra}` : '오늘의 축제'}
          {key}
        </small>
      </div>
    );
  }
  if (spot.kind === 'iceDrill')
    return (
      <div className="hv-fish-prompt" data-spot="ice-drill">
        <strong>
          <Glyph name="hook" size={15} /> 꽁꽁 언 물
        </strong>
        <small>{life?.fishSeason?.ice.chisel ? `얼음 끌로 낚시 구멍을 뚫어요 · 오늘 하루 친구들도 함께 써요${key}` : '얼음 끌이 있어야 구멍을 뚫어요 · 마을 대장간에서 팔아요'}</small>
      </div>
    );
  if (spot.kind === 'cake') {
    const today = life?.birthday?.today ?? [];
    return (
      <div>
        <strong>
          <Sparkles size={14} /> {birthdayNames(today)} 생일 케이크
        </strong>
        <small>
          축하 방명록에 이름 남기기 · 한 사람에 한 번{key}
        </small>
      </div>
    );
  }
  return (
    <div>
      <strong>
        <MessageCircle size={14} /> {ACTORS[spot.actor]}
      </strong>
      <small>
        {life?.me.requests?.some((r) => r.from === spot.actor && !r.done) ? '부탁이 있는 것 같아요' : life?.social?.talked?.includes(spot.actor) ? '오늘 이야기 나눴어요' : '쉬는 중 · 말을 걸어 봐요'}
        {key}
      </small>
    </div>
  );
}

const STAGE_WORD = ['씨앗', '새싹', '자라는 중', '다 자랐어요'] as const;
/** The wooden tag that follows the mouse over a plot (VILL-2). */
function PlotTag({
  actor,
  index,
  me,
  life,
  now,
}: {
  actor: number;
  index: number;
  me: number;
  life?: LifeView | null;
  now: number;
}) {
  const mine = actor === me;
  const owner = ACTORS[actor] ?? '친구';
  const where = `${mine ? '내 밭' : owner + '네 밭'} · ${index < 6 ? '앞' : '뒤'} 두둑 ${(index % 6) + 1}`;
  const plots = mine
    ? life?.me.farm
    : (() => {
        const uid = Object.entries(life?.actors ?? {}).find(([, a]) => a === actor)?.[0];
        return uid ? life?.housesPlotsPublic?.[uid] : undefined;
      })();
  if (!plots || index >= plots.length)
    return (
      <div className="hv-plot-tag" data-testid="plot-tag">
        <strong>풀밭</strong>
        <span>{where}</span>
        <span>{index < 9 ? '9칸' : '12칸'}으로 넓히면 갈아요</span>
      </div>
    );
  const plot = plots[index];
  if (!plot.crop)
    return (
      <div className="hv-plot-tag" data-testid="plot-tag">
        <strong>빈 칸</strong>
        <span>{where}</span>
        {mine && <em>씨앗을 들고 클릭하면 심어요</em>}
      </div>
    );
  const stage = mine && 'plantedAt' in plot ? plotStage(plot as LifeView['me']['farm'][number], now) : plot.stage;
  const full = mine ? (plot as LifeView['me']['farm'][number]) : null;
  const thirsty = full
    ? stage < 3 && full.wateredAt === null && !full.rained
    : 'needsWater' in plot && !!plot.needsWater;
  return (
    <div className="hv-plot-tag" data-testid="plot-tag" data-thirsty={thirsty || undefined}>
      <strong>
        <CropStageArt crop={plot.crop} stage={stage} size={26} />
        {CROP_INFO[plot.crop].name}
        {full?.quality ? <QualityStar quality={full.quality} size={12} /> : null}
      </strong>
      <span>
        {where} · {STAGE_WORD[stage]}
      </span>
      {full && stage < 3 && full.readyAt ? <span>{remaining(full.readyAt - now)} 뒤 수확</span> : null}
      {full?.fert ? <span>{full.fert === 2 ? '고급 비료' : '비료'} 줬어요</span> : null}
      <em>
        {stage === 3
          ? mine
            ? '클릭하면 거둬요'
            : '다 익었어요'
          : thirsty
            ? mine
              ? '목말라요 · 클릭해서 물 주기'
              : '목말라요 · 가까이서 물 줄 수 있어요'
            : full
              ? wetWord(full)
              : '오늘 물 먹었어요'}
      </em>
    </div>
  );
}
