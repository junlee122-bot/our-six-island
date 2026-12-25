'use client';

// This application surface must receive keyboard focus for directional walking.
/* oxlint-disable jsx-a11y/no-noninteractive-tabindex */

import { useEffect, useLayoutEffect, useMemo, useRef, useState, useSyncExternalStore } from 'react';
import {
  LoaderCircle,
  Lock,
  Palette,
  RotateCcw,
  Sun,
} from './ui/icons';
import * as THREE from 'three';
import { loungeSprites } from './lounge-sprites';
import {
  BEDROOM_LIMITS,
  DEFAULT_BED,
  catalogEntry,
  defaultBedroom,
  roomDoorPoint,
  roomOfHouse,
  setActiveRoomShape,
  type RoomShape,
  readBedroom,
  roomConflicts,
  roomFromNetwork,
  roomToNetwork,
  type Bedroom,
  type RoomAccess,
  type RoomItem,
} from './lounge-bedroom-data';
import { bedroomTheme, ROOM_THEMES } from './lounge-bedroom-themes';
import { applyYuchanRoom, canApplyYuchanRoom, withYuchanRoomUnlocks, yuchanRoomSpotAt, yuchanRoomSpots, type YuchanRoomSpotId } from './lounge-yuchan-room';
import { YuchanRoomSet, YuchanRoomStory } from './lounge/YuchanRoom';
import { createBedroomScene, ROOM_LIGHT, type RoomScene } from './lounge-bedroom-scene';
import { FIGURE_CANVAS_RATIO, ROOM_VIEW_HALF, VIEW_DIR, VIEW_DISTANCE, VIEW_PITCH, VIEW_WALK_SPEED, VILLAGE_FIGURE_HEIGHT, followEase, viewHalf } from './lounge-village-camera';
import {
  CONFLICT_TEXT,
  duplicateItem,
  moveFloorItem,
  moveWallItem,
  placeOpen,
  rotateItem,
  scaleItem,
  withItem,
  withoutItem,
} from './lounge-bedroom-edit';
import {
  EditBar,
  EditCatalog,
  EditToolbar,
  ResetRoomDialog,
  RoomSettings,
} from './lounge-bedroom-editor';
import {
  advanceLocomotion,
  RUN_SPEED_MULTIPLIER,
  type LocomotionState,
} from './lounge-locomotion';
import type { Look, LoungeSave } from './lounge-look';
import type { ChatLine, LoungePlayer } from './lounge-room';
import { reactionVisible, reactionInfo } from './lounge-reactions';
import { ACTORS } from './lounge-roster';
import { josa } from './lounge-text';
import {
  ROOM_DOOR_REACH,
  besideBed,
  walkStart,
  roomItemUsable,
  leavingThroughDoor,
  roomAction,
  besideCookTable,
  findWalkPath,
  nearestWalkable,
  roomObstacles,
  setWalkObstacles,
  walkStep,
  type WalkObstacle,
  type WalkPoint,
} from './lounge-bedroom-navigation';
import { ActionButton } from './lounge/ActionButton';
import { EmptyState } from './ui/EmptyState';
import {
  GameButton,
} from './ui/GameButton';
import { KeyHintBar } from './ui/KeyHint';
import type { ActionKind } from './lounge-flow';
import { boundAction, boundDirection, sceneKeyTarget } from './lounge-scene-keys';
import { getSettings, onSettingsChange, qualityProfile, useSettings } from './lounge-settings';
import { keyLabel } from './lounge-keybinds';
import './lounge-bedroom-3d.css';
import './lounge-bedroom-edit-dock.css';
import { WalkHints } from './ui/WalkHints';
import { loungeAudio } from './lounge-audio';
import { INTERIOR_SURFACE } from './lounge-footsteps';
import { doorClock } from './lounge-map-doors';
import { createBedroomNpc } from './lounge-bedroom-npc';
import { advanceWalkRoute, walkFrameSeconds } from './lounge-walk-route';
import { NPCS, type NpcGuest } from './lounge-romance';
// 보여 주는 수집 (FX4): fish swimming in the room's aquariums, 어탁 prints on the wall.
import type { AquaRoomView, TakuView } from './lounge-fish-aqua';
import { AQUA_WINDOW, TAKU_WINDOW } from './lounge-fish-aqua-art';
import { aquaFishPerItem, takuPerItem } from './lounge-fish-aqua-ui';
import { FISH_BY_ID } from './lounge-items';
import { FISH_PAINTED } from './lounge-assets';
import { AquaSwim } from './lounge/Aquarium';
import { motionOf, newFriendPlay, playFriend, type FriendPlay } from './lounge-friend-motion';

type Direction = 'up' | 'down' | 'left' | 'right';

/** A friend's room opened with '놀러 가기' (walk, chat; no decorating). */
export type BedroomVisit = {
  owner: number;
  ownerLook: Look;
  bedroom: Bedroom | null;
  /** false: the owner does not stand in the room (모델하우스 관람). */
  host?: false;
};
/** Everyone in the same room ('home' + owner) as seen from the server. */
export type RoomPresence = {
  players: LoungePlayer[];
  self: string;
  /** Chat lines of this room's scope. */
  chat: ChatLine[];
  /** My position in network coordinates (0..100). */
  onMove: (x: number, y: number, still?: boolean) => void;
};
/** Where the owner likes to stand when a friend visits while they are away (as an NPC). */
const HOST_SPOT = { x: 1.5, z: 1.5 } as const;
/**
 * The ground point the camera looks at so the whole room (front floor edge to
 * the top of the back wall) sits in the middle of the screen. Screen-up of a
 * point is y·cos(pitch) − z·sin(pitch) for the straight-on camera.
 */
function roomLook(shape: RoomShape) {
  const c = Math.cos(VIEW_PITCH),
    s = Math.sin(VIEW_PITCH);
  const lo = -(shape.maxZ + 0.35) * s,
    hi = shape.wallHeight * c - (shape.minZ - 0.35) * s;
  return new THREE.Vector3((shape.minX + shape.maxX) / 2, 0, -(lo + hi) / 2 / s);
}
const HOST_ID = 'host-npc';
const BUBBLE_MS = 6500;
/** Desktop 꾸미기: the room fills the window and the tools sit in a side dock. */
const WIDE_EDIT = '(min-width: 1024px)';
const subscribeWide = (change: () => void) => {
  const query = window.matchMedia?.(WIDE_EDIT);
  query?.addEventListener('change', change);
  return () => query?.removeEventListener('change', change);
};
const wideNow = () => !!window.matchMedia?.(WIDE_EDIT).matches;

type Occupant = { id: string; actor: number; look: Look; npc?: boolean };
type History = { past: Bedroom[]; future: Bedroom[] };
const roomKey = (room: Bedroom) => JSON.stringify(room);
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

export function Bedroom3D({
  save,
  onChange,
  onDecorated,
  onAccess,
  visit,
  presence,
  guest,
  clockOffset = 0,
  onNpcTalk,
  unlocks: baseUnlocks = [],
  notice,
  onExit,
  onDress,
  onCook,
  onSleep,
  spawn = 'door',
  onNearDoor,
  house = 0,
  shape: fixedShape,
  title,
  aqua,
  onAquarium,
  onTaku,
}: {
  save: LoungeSave;
  /** Owner only: saves room edits (꾸미기 모드 is unavailable without it). */
  onChange?: (save: LoungeSave) => void;
  /** Called after each saved edit (visitors refetch the room). */
  onDecorated?: () => void;
  /** Called when the owner changes who may visit. */
  onAccess?: (access: RoomAccess) => void;
  /** Read-only visit: their room and their figure; I walk as myself. */
  visit?: BedroomVisit;
  presence?: RoomPresence;
  /** Server-projected guest, separate from the seven player avatars. */
  guest?: NpcGuest;
  clockOffset?: number;
  onNpcTalk?: () => void;
  unlocks?: readonly string[];
  notice?: (message: string) => void;
  /** Walking out of the door / 나가기 / Esc (my room): back to the village. */
  onExit?: () => void;
  /** 옷 갈아입기 at the wardrobe or mirror (my room). */
  onDress?: () => void;
  /** 요리·만들기 at a table or the hearth (my room). */
  onCook?: () => void;
  /** 시간 체계 P1: 하루 마감 at my bed (my room). */
  onSleep?: () => void;
  /** Where I appear: at the door (walked in) or beside the bed (day start). */
  spawn?: 'door' | 'bed';
  /** I am near the door: preload the village. */
  onNearDoor?: () => void;
  /** 집 확장 tier of the room's owner (the room grows with it). */
  house?: number;
  /** A fixed room shape instead (모델하우스 관람: the old themed rooms). */
  shape?: RoomShape;
  /** Heading shown instead of the room's theme name (모델하우스 관람). */
  title?: string;
  /** FX4: the room owner's tank and 어탁 (fish swim in the placed aquariums). */
  aqua?: AquaRoomView;
  /** FX4: an aquarium in the room was clicked (open the tank list). */
  onAquarium?: () => void;
  /** FX4: an 어탁 / 대물 트로피 on the wall was clicked. */
  onTaku?: (t: TakuView) => void;
}) {
  const shape = useMemo(() => fixedShape ?? roomOfHouse(house), [fixedShape, house]);
  // The pure editing and walking helpers read the active room shape.
  setActiveRoomShape(shape);
  useLayoutEffect(() => {
    setActiveRoomShape(shape);
  });
  const hostRef = useRef<HTMLDivElement>(null);
  const labelsRef = useRef(new Map<string, HTMLDivElement>());
  const aquaRefs = useRef(new Map<string, HTMLElement>());
  const directions = useRef(new Set<Direction>());
  const shiftHeld = useRef(false);
  const roomActor = visit ? visit.owner : save.actor;
  const room = useMemo(
    () =>
      visit
        ? (visit.bedroom ?? defaultBedroom(visit.owner))
        : (save.bedroom ?? defaultBedroom(save.actor)),
    [visit, save.bedroom, save.actor],
  );
  const canEdit = !visit && !!onChange;
  const unlocks = useMemo(() => withYuchanRoomUnlocks(baseUnlocks, visit ? -1 : save.actor), [baseUnlocks, visit, save.actor]);
  const canEditRef = useRef(canEdit);
  useLayoutEffect(() => {
    canEditRef.current = canEdit;
  });
  const [editing, setEditing] = useState(false);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [draft, setDraft] = useState<RoomItem | null>(null);
  const [dragging, setDragging] = useState(false);
  const [panel, setPanel] = useState<'catalog' | 'settings' | null>(null);
  const wideEdit = useSyncExternalStore(subscribeWide, wideNow, () => false);
  const [resetOpen, setResetOpen] = useState(false);
  const [roomSetOpen, setRoomSetOpen] = useState(false);
  const [roomStory, setRoomStory] = useState<YuchanRoomSpotId | null>(null);
  const [history, setHistory] = useState<History>({ past: [], future: [] });
  const [announcement, setAnnouncement] = useState('');
  const [state, setState] = useState<'loading' | 'ready' | 'partial' | 'unavailable'>('loading');
  const [message, setMessage] = useState('방에 햇살을 들이는 중…');
  const [attempt, setAttempt] = useState(0);
  const [now, setNow] = useState(() => Date.now());
  /** The last room this component saved itself (not a replacement from elsewhere). */
  const [ownKey, setOwnKey] = useState('');

  // ------------------------------------------------------------ latest values
  const latest = useRef({ save, room, visit, presence, editing, selectedId, draft, guest, clockOffset });
  useLayoutEffect(() => {
    latest.current = { save, room, visit, presence, editing, selectedId, draft, guest, clockOffset };
  });
  const studioRef = useRef<RoomScene | null>(null);
  const positionRef = useRef<WalkPoint>(
    spawn === 'bed' && !visit
      ? besideBed(save.bedroom ?? defaultBedroom(save.actor))
      : walkStart(shape),
  );
  const [action, setAction] = useState<{ kind: ActionKind; item?: string } | null>(null);
  const [{ keys }] = useSettings();
  const flow = useRef({ onExit, onDress, onNearDoor, onCook, onSleep });
  useLayoutEffect(() => {
    flow.current = { onExit, onDress, onNearDoor, onCook, onSleep };
  });
  const exited = useRef(false);
  /** The doorway ignores me for a moment after I walk in (holding ↓ does not bounce me out). */
  const doors = useRef(doorClock());
  const runAction = (kind: ActionKind | undefined) => {
    if (kind === 'exit') {
      if (exited.current || !doors.current.ready()) return;
      exited.current = true;
      flow.current.onExit?.();
    } else if (kind === 'dress') flow.current.onDress?.();
    else if (kind === 'cook') flow.current.onCook?.();
    else if (kind === 'sleep') flow.current.onSleep?.();
    else if (kind === 'look') {
      const spot = yuchanRoomSpotAt(latest.current.room, roomActor, positionRef.current);
      if (spot && spot.item === actionRef.current?.item) setRoomStory(spot.id);
    }
    else if (kind === 'decorate' && canEditRef.current) {
      setEditing(true);
      hostRef.current?.focus({ preventScroll: true });
    }
  };
  const runActionRef = useRef(runAction);
  useLayoutEffect(() => {
    runActionRef.current = runAction;
  });
  // "혼자 할 수 있는 것 → 방 꾸미기" from the invite window.
  useEffect(() => {
    const decorate = () => runActionRef.current('decorate');
    window.addEventListener('bumtadew:room-decorate', decorate);
    return () => window.removeEventListener('bumtadew:room-decorate', decorate);
  }, []);
  const actionRef = useRef<{ kind: ActionKind; item?: string } | null>(null);
  const historyRef = useRef(history);
  useLayoutEffect(() => {
    historyRef.current = history;
  }, [history]);

  // Everyone in this room: live players, or the owner as an NPC when away.
  const occupants: Occupant[] = useMemo(() => {
    const list: Occupant[] = [];
    const inRoom = (presence?.players ?? []).filter(
      (p) => p.id !== presence?.self && p.area === 'home' && (p.home ?? p.actor) === roomActor,
    );
    for (const p of inRoom) list.push({ id: p.id, actor: p.actor, look: p.look });
    if (visit && visit.host !== false && !inRoom.some((p) => p.actor === visit.owner))
      list.push({ id: HOST_ID, actor: visit.owner, look: visit.ownerLook, npc: true });
    return list;
  }, [presence?.players, presence?.self, roomActor, visit]);
  // The away owner stands on the nearest open spot (clear of this room's furniture).
  const hostSpot = useMemo(
    () => nearestWalkable(HOST_SPOT, roomObstacles(room), 0.45) ?? HOST_SPOT,
    [room],
  );
  const hostSpotRef = useRef(hostSpot);
  const guestSpot = useMemo(() => nearestWalkable({ x: -0.7, z: 1.8 }, roomObstacles(room), 0.45) ?? hostSpot, [room, hostSpot]);
  const guestSpotRef = useRef(guestSpot);
  useLayoutEffect(() => { guestSpotRef.current = guestSpot; }, [guestSpot]);
  const activeGuest = guest && guest.until > now + clockOffset ? guest : null;
  useLayoutEffect(() => {
    hostSpotRef.current = hostSpot;
  }, [hostSpot]);
  const occupantsRef = useRef(occupants);
  useLayoutEffect(() => {
    occupantsRef.current = occupants;
  }, [occupants]);

  // Speech bubbles: the newest chat line per friend for a few seconds after it
  // arrived (lines already there when the room opened are history, not speech).
  const [openedAt] = useState(() => Date.now());
  const bubbles = useMemo(() => {
    const out: Record<number, { text: string; until: number }> = {};
    for (const line of presence?.chat ?? []) {
      const at = chatArrival(line.id);
      if (at > openedAt + 300) out[line.actor] = { text: line.text, until: at + BUBBLE_MS };
    }
    return out;
  }, [presence?.chat, openedAt]);
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);

  // ------------------------------------------------------------ editing ops
  const conflicts = useMemo(() => {
    const shown = draft ? withItem(room, draft) : room;
    return roomConflicts(shown);
  }, [room, draft]);
  const aquaFishMap = useMemo(() => aquaFishPerItem(room.items, aqua?.tank ?? []), [room.items, aqua?.tank]);
  const takuMap = useMemo(() => takuPerItem(room.items, aqua?.taku ?? []), [room.items, aqua?.taku]);
  const selected = selectedId
    ? (draft?.id === selectedId ? draft : room.items.find((i) => i.id === selectedId)) ?? null
    : null;
  const selectedConflict = selected ? conflicts.find((c) => c.id === selected.id) : undefined;
  const conflictCount = new Set(conflicts.map((c) => c.id)).size;

  const apply = (next: Bedroom, text: string) => {
    setOwnKey(roomKey(next));
    const current = latest.current.save;
    onChange?.({ ...current, bedroom: next });
    latest.current = { ...latest.current, room: next, save: { ...current, bedroom: next } };
    setAnnouncement(text);
    onDecorated?.();
  };
  const commit = (value: Bedroom, text: string) => {
    if (!canEdit) return;
    const previous = latest.current.room,
      next = readBedroom(value, save.actor);
    setDraft(null);
    if (roomKey(next) === roomKey(previous)) return;
    setHistory({ past: [...historyRef.current.past, previous].slice(-30), future: [] });
    apply(next, text);
    if ((next.access ?? 'friends') !== (previous.access ?? 'friends')) onAccess?.(next.access ?? 'friends');
  };
  const commitItem = (item: RoomItem, text: string) => commit(withItem(latest.current.room, item), text);
  const undo = () => {
    const h = historyRef.current,
      previous = h.past.at(-1);
    if (!previous) return;
    setDraft(null);
    setHistory({ past: h.past.slice(0, -1), future: [latest.current.room, ...h.future].slice(0, 30) });
    apply(previous, '마지막 변경을 되돌렸어요.');
    if (!previous.items.some((i) => i.id === latest.current.selectedId)) setSelectedId(null);
  };
  const redo = () => {
    const h = historyRef.current,
      next = h.future[0];
    if (!next) return;
    setDraft(null);
    setHistory({ past: [...h.past, latest.current.room].slice(-30), future: h.future.slice(1) });
    apply(next, '변경을 다시 적용했어요.');
    if (!next.items.some((i) => i.id === latest.current.selectedId)) setSelectedId(null);
  };
  /** Premium furniture: owned copies (one unlock entry each) minus placed copies. */
  const premiumLeft = (ref: string, current: { items: readonly { ref: string }[] }) =>
    !catalogEntry(ref)?.premium ||
    unlocks.filter((u) => u === ref).length > current.items.filter((i) => i.ref === ref).length;
  const add = (ref: string) => {
    const current = latest.current.room,
      entry = catalogEntry(ref);
    if (!entry) return;
    if (current.items.length >= BEDROOM_LIMITS.maxItems) {
      notice?.(`소품은 ${BEDROOM_LIMITS.maxItems}개까지 놓을 수 있어요.`);
      return;
    }
    if (!premiumLeft(ref, current)) {
      notice?.(`${josa(entry.name, '은/는')} 가진 만큼 모두 놓았어요.`);
      return;
    }
    // Just in front of me (towards the camera), on the nearest open floor
    // (not on the bed or under my feet, so the next drag grabs this one).
    const p = positionRef.current;
    const item = placeOpen(current, ref, { x: p.x + 0.9, z: p.z + 0.45 }, [p]);
    if (!item) return;
    commitItem(item, `${josa(entry.name, '을/를')} 놓았어요. 끌어서 옮겨 보세요.`);
    setSelectedId(item.id);
    setPanel(null);
  };
  const remove = (id: string) => {
    const entry = catalogEntry(latest.current.room.items.find((i) => i.id === id)?.ref ?? '');
    commit(withoutItem(latest.current.room, id), `${josa(entry?.name ?? '소품', '을/를')} 치웠어요.`);
    setSelectedId(null);
  };
  // Stable entry points for the three.js handlers (setters never change).
  const setters = useRef({ setSelectedId, setDraft, setDragging });
  const stopEditing = () => {
    setEditing(false);
    setSelectedId(null);
    setDraft(null);
    setPanel(null);
  };
  // Esc while decorating steps back one layer: close the open drawer, then
  // let go of the chosen item, then leave decorate mode (= 다 됐어요).
  const escapeEdit = () => {
    if (panel) setPanel(null);
    else if (selectedId) setSelectedId(null);
    else {
      stopEditing();
      hostRef.current?.focus({ preventScroll: true });
    }
  };
  const editOps = useRef({ commitItem, remove, undo, redo, escapeEdit });
  useLayoutEffect(() => {
    editOps.current = { commitItem, remove, undo, redo, escapeEdit };
  });
  // A room replaced from elsewhere (other device, account switch) starts a new history.
  const key = roomKey(room);
  const [trackedKey, setTrackedKey] = useState(key);
  if (key !== trackedKey) {
    setTrackedKey(key);
    if (key !== ownKey) setHistory({ past: [], future: [] });
  }

  // ------------------------------------------------------------ room sync
  useEffect(() => {
    const studio = studioRef.current;
    if (!studio) return;
    studio.setRoom(room);
    studio.setPaint(room.wall, room.floor);
  }, [room]);
  useEffect(() => {
    const obstacles: WalkObstacle[] = roomObstacles(draft ? withItem(room, draft) : room);
    if (occupants.some((o) => o.npc))
      obstacles.push({ id: HOST_ID, x: hostSpot.x, z: hostSpot.z, width: 0.5, depth: 0.4 });
    setWalkObstacles(obstacles);
    // Furniture placed on me: step aside to the nearest free spot.
    const here = nearestWalkable(positionRef.current, obstacles);
    if (here) positionRef.current = here;
  }, [room, draft, occupants, hostSpot]);
  useEffect(() => {
    studioRef.current?.setSelection(editing ? selectedId : null, !!selectedConflict);
  }, [editing, selectedId, selectedConflict, room, draft]);
  useEffect(() => () => setWalkObstacles([]), []);

  // ------------------------------------------------------------ three.js
  useEffect(() => {
    const host = hostRef.current!;
    const pressed = directions.current;
    let disposed = false,
      frame = 0,
      visible = true,
      contextFailed = false,
      dirty = true;
    let renderer: THREE.WebGLRenderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, powerPreference: 'low-power' });
    } catch {
      queueMicrotask(() => {
        if (!disposed) {
          setState('unavailable');
          setMessage('이 기기에서는 입체 방을 열 수 없어요.');
        }
      });
      return () => {
        disposed = true;
      };
    }
    const scene = new THREE.Scene();
    // 구역 공통 규격: straight on, pitched VIEW_PITCH down, VIEW_HALF above the
    // centre; the room sits in the middle, and a room wider than the view
    // eases after me like every district.
    const camera = new THREE.OrthographicCamera(-10, 10, 6, -6, 0.1, 200);
    const cameraOffset = new THREE.Vector3(VIEW_DIR.x, VIEW_DIR.y, VIEW_DIR.z).multiplyScalar(VIEW_DISTANCE);
    const centre = roomLook(shape),
      look = centre.clone(),
      aim = new THREE.Vector3();
    const aimAt = (p: WalkPoint) => {
      const halfW = camera.right,
        halfZ = camera.top / Math.sin(VIEW_PITCH);
      const spanX = Math.max(0, (shape.maxX - shape.minX) / 2 + 0.8 - halfW),
        spanZ = Math.max(0, (shape.maxZ - shape.minZ) / 2 + 1.5 - halfZ);
      aim.set(
        centre.x + Math.max(-spanX, Math.min(spanX, p.x - centre.x)),
        0,
        centre.z + Math.max(-spanZ, Math.min(spanZ, p.z - centre.z)),
      );
      return aim;
    };
    const frameCamera = () => {
      camera.position.copy(look).add(cameraOffset);
      camera.lookAt(look);
      camera.updateMatrixWorld();
    };
    frameCamera();
    const cameraRight = new THREE.Vector3(1, 0, 0);
    const quality = qualityProfile(getSettings().quality);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, quality.pixelRatio));
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.08 * ROOM_LIGHT.exposure;
    renderer.shadowMap.enabled = quality.shadows;
    renderer.shadowMap.type = THREE.PCFShadowMap;
    // Only static geometry casts shadows; a contact shadow follows the sprite.
    renderer.shadowMap.autoUpdate = false;
    renderer.shadowMap.needsUpdate = true;
    const canvas = renderer.domElement;
    canvas.className = 'b3-canvas';
    canvas.setAttribute('aria-hidden', 'true');
    host.insertBefore(canvas, host.firstChild);

    const studio = createBedroomScene(
      scene,
      renderer,
      latest.current.room,
      host,
      () => {
        dirty = true;
      },
      shape,
    );
    studioRef.current = studio;

    // ---------------------------------------------------------- figures
    const reduced = matchMedia('(prefers-reduced-motion: reduce)');
    // Friends as in every district: the market's 440×640 canvas for a body
    // VILLAGE_FIGURE_HEIGHT tall, on an upright plane stretched by
    // 1 / cos(pitch) so it looks camera-facing without leaning into a wall.
    const avatarCanvasHeight = 640,
      avatarBase = VILLAGE_FIGURE_HEIGHT * FIGURE_CANVAS_RATIO,
      avatarPlaneHeight = avatarBase / Math.cos(VIEW_PITCH);
    const avatarGeometry = new THREE.PlaneGeometry(avatarBase * (440 / avatarCanvasHeight), avatarPlaneHeight);
    // loungeSprites.draw places the soles at 97% of the texture's height.
    avatarGeometry.translate(0, avatarPlaneHeight * 0.47, 0);
    const shadowCanvas = document.createElement('canvas');
    shadowCanvas.width = shadowCanvas.height = 64;
    {
      const c = shadowCanvas.getContext('2d')!,
        g = c.createRadialGradient(32, 32, 4, 32, 32, 31);
      g.addColorStop(0, 'rgba(62, 49, 31, 0.3)');
      g.addColorStop(0.45, 'rgba(62, 49, 31, 0.16)');
      g.addColorStop(1, 'rgba(62, 49, 31, 0)');
      c.fillStyle = g;
      c.fillRect(0, 0, 64, 64);
    }
    const shadowTexture = new THREE.CanvasTexture(shadowCanvas);
    shadowTexture.colorSpace = THREE.SRGBColorSpace;
    const shadowMaterial = new THREE.MeshBasicMaterial({ map: shadowTexture, transparent: true, depthWrite: false, toneMapped: false });
    const shadowGeometry = new THREE.PlaneGeometry(0.72, 0.52);
    const npcGuest = createBedroomNpc(scene, camera, shadowGeometry, shadowMaterial, () => { dirty = true; }, avatarPlaneHeight);
    type Figure = {
      canvas: HTMLCanvasElement;
      texture: THREE.CanvasTexture;
      mesh: THREE.Mesh;
      shadow: THREE.Mesh;
      actor: number;
      look: Look;
      pos: WalkPoint;
      target: WalkPoint;
      locomotion: LocomotionState;
      motion: 'walk' | 'run' | 'idle';
      drawnAt: number;
      /** A friend's playback (server M2.1 interpolation). */
      play?: FriendPlay;
    };
    const figure = (actor: number, look: Look, at: WalkPoint): Figure => {
      const c = document.createElement('canvas');
      c.width = 440;
      c.height = avatarCanvasHeight;
      const texture = new THREE.CanvasTexture(c);
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.minFilter = THREE.LinearFilter;
      texture.generateMipmaps = false;
      // Upright in world space; a screen-facing Sprite would lean into furniture.
      const mesh = new THREE.Mesh(
        avatarGeometry,
        new THREE.MeshBasicMaterial({ map: texture, transparent: true, alphaTest: 0.12, toneMapped: false }),
      );
      mesh.rotation.y = 0;
      const shadow = new THREE.Mesh(shadowGeometry, shadowMaterial);
      shadow.rotation.x = -Math.PI / 2;
      scene.add(mesh, shadow);
      return { canvas: c, texture, mesh, shadow, actor, look, pos: { ...at }, target: { ...at }, locomotion: { phase: 0, facing: 1 }, motion: 'idle', drawnAt: -1000 };
    };
    const dropFigure = (f: Figure) => {
      scene.remove(f.mesh, f.shadow);
      (f.mesh.material as THREE.Material).dispose();
      f.texture.dispose();
      f.canvas.width = f.canvas.height = 0;
    };
    const me = figure(latest.current.save.actor, latest.current.save.looks[latest.current.save.actor], positionRef.current);
    me.mesh.name = 'me';
    const others = new Map<string, Figure>();
    let sprites: Awaited<ReturnType<typeof loungeSprites>> | null = null;
    const spritesPromise = loungeSprites().then(async (value) => {
      const current = latest.current.save;
      await value.ensure(current.actor, current.looks[current.actor]);
      sprites = value;
      if (!disposed && !reduced.matches)
        await value.warmMotion(current.actor, current.looks[current.actor]).catch(() => {
          /* Retain the static wardrobe when optional motion art is offline. */
        });
    });
    const drawFigure = (f: Figure, t: number, force = false) => {
      if (!sprites || (!force && t - f.drawnAt < (f.motion === 'idle' ? 90 : 40))) return;
      if (sprites.draw(f.canvas, f.actor, f.look, f.motion, f.locomotion.phase, false, reduced.matches, { facing: f.locomotion.facing })) {
        f.texture.needsUpdate = true;
        dirty = true;
      }
      f.drawnAt = t;
    };

    void Promise.allSettled([studio.ready, spritesPromise]).then(([models, figures]) => {
      if (disposed || contextFailed) return;
      if (figures.status === 'rejected') {
        setState('unavailable');
        setMessage('캐릭터 그림을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.');
      } else if (models.status === 'fulfilled' && models.value > 0) {
        setState('partial');
        setMessage('일부 소품을 불러오지 못했어요. 방은 그대로 둘러볼 수 있어요.');
      } else {
        setState('ready');
        setMessage('바닥을 클릭하면 그곳으로 걸어가요.');
      }
    });

    // ---------------------------------------------------------- pointer
    const floorPlane = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
    const raycaster = new THREE.Raycaster();
    const pointer = new THREE.Vector2();
    const hitPoint = new THREE.Vector3();
    const destination = new THREE.Mesh(
      new THREE.RingGeometry(0.13, 0.17, 32),
      new THREE.MeshBasicMaterial({ color: '#f7f0cd', transparent: true, opacity: 0.92, depthWrite: false, side: THREE.DoubleSide }),
    );
    destination.rotation.x = -Math.PI / 2;
    destination.visible = false;
    scene.add(destination);
    let path: WalkPoint[] = [];
    const rayFrom = (event: PointerEvent) => {
      const rect = canvas.getBoundingClientRect();
      pointer.set(((event.clientX - rect.left) / rect.width) * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1);
      raycaster.setFromCamera(pointer, camera);
      return raycaster.ray;
    };
    type Drag = { pointer: number; id: string; start: RoomItem; offset: { x: number; z: number }; moved: boolean; sx: number; sy: number };
    let drag: Drag | null = null;
    /** Where a wall item under the pointer would hang (the back wall). */
    const wallHit = (ray: THREE.Ray) => {
      const back = ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 0, 1), -shape.minZ), new THREE.Vector3());
      if (back && back.x >= shape.minX - 0.3 && back.x <= shape.maxX + 0.3 && back.y > -0.5 && back.y < shape.wallHeight + 0.6)
        return { wall: 'back' as const, along: back.x, y: back.y };
      // Below the wall (on the floor near it): keep the height, follow x.
      const floor = ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 1, 0), 0), new THREE.Vector3());
      return floor ? { wall: 'back' as const, along: floor.x, y: 1.2 } : null;
    };
    const dragTo = (event: PointerEvent) => {
      if (!drag) return;
      const current = latest.current.room;
      const item = latest.current.draft?.id === drag.id ? latest.current.draft : current.items.find((i) => i.id === drag!.id);
      if (!item) return;
      const entry = catalogEntry(item.ref)!;
      const ray = rayFrom(event);
      let next: RoomItem | null = null;
      if (entry.mount === 'wall') {
        const hit = wallHit(ray);
        if (hit) next = moveWallItem(item, hit.wall, hit.along, hit.y);
      } else {
        floorPlane.constant = -(item.y ?? 0);
        if (ray.intersectPlane(floorPlane, hitPoint))
          next = moveFloorItem(current, item, Math.round((hitPoint.x + drag.offset.x) * 20) / 20, Math.round((hitPoint.z + drag.offset.z) * 20) / 20);
      }
      if (!next) return;
      if (!drag.moved && Math.hypot(event.clientX - drag.sx, event.clientY - drag.sy) < 4) return;
      drag.moved = true;
      latest.current.draft = next;
      studio.preview(next);
      setters.current.setDraft(next);
    };
    const onPointerDown = (event: PointerEvent) => {
      if (event.button !== 0 || !event.isPrimary) return;
      host.focus({ preventScroll: true });
      const ray = rayFrom(event);
      if (latest.current.editing) {
        const id = studio.pick(ray, latest.current.selectedId);
        setters.current.setSelectedId(id);
        if (!id) return;
        const item = latest.current.room.items.find((i) => i.id === id)!;
        const entry = catalogEntry(item.ref)!;
        let offset = { x: 0, z: 0 };
        if (entry.mount !== 'wall') {
          floorPlane.constant = -(item.y ?? 0);
          if (ray.intersectPlane(floorPlane, hitPoint)) offset = { x: item.x - hitPoint.x, z: item.z - hitPoint.z };
        }
        drag = { pointer: event.pointerId, id, start: item, offset, moved: false, sx: event.clientX, sy: event.clientY };
        canvas.setPointerCapture(event.pointerId);
        setters.current.setDragging(true);
        event.preventDefault();
        return;
      }
      floorPlane.constant = 0;
      const hit = ray.intersectPlane(floorPlane, hitPoint);
      if (!hit || hit.x < shape.minX - 0.2 || hit.x > shape.maxX + 0.2 || hit.z < shape.minZ - 0.2 || hit.z > shape.maxZ + 0.4) return;
      path = findWalkPath(positionRef.current, { x: hit.x, z: hit.z });
      const last = path.at(-1);
      destination.visible = Boolean(last);
      if (last) destination.position.set(last.x, 0.07, last.z);
      dirty = true;
    };
    /** Cursor: grab over furniture while decorating, pointer over the door and usable furniture. */
    let hoverKind = '';
    const hoverAt = (event: PointerEvent) => {
      if (contextFailed) return '';
      const ray = rayFrom(event);
      const current = latest.current;
      if (current.editing) return studio.pick(ray, current.selectedId) ? 'grab' : '';
      floorPlane.constant = 0;
      const hit = ray.intersectPlane(floorPlane, hitPoint);
      const door = roomDoorPoint(shape);
      if (hit && Math.hypot(hit.x - door.x, hit.z - door.z) < ROOM_DOOR_REACH && !current.visit)
        return 'place';
      const id = studio.pick(ray, null);
      const ref = id ? current.room.items.find((i) => i.id === id)?.ref : undefined;
      if (!current.visit && hit && shape.fixtures.some((f) => hit.x > f.x0 - 0.3 && hit.x < f.x1 + 0.3 && hit.z > f.z0 - 0.3 && hit.z < f.z1 + 0.5)) return 'spot';
      return (ref && !current.visit && roomItemUsable(ref)) || (id && yuchanRoomSpots(current.room, roomActor).some((s) => s.item === id)) ? 'spot' : '';
    };
    const onPointerMove = (event: PointerEvent) => {
      if (drag && event.pointerId === drag.pointer) {
        dragTo(event);
        if (hoverKind !== 'drag') host.dataset.hover = hoverKind = 'drag';
        return;
      }
      const kind = hoverAt(event);
      if (kind !== hoverKind) host.dataset.hover = hoverKind = kind;
    };
    const endDrag = (event: PointerEvent, cancel = false) => {
      if (!drag || event.pointerId !== drag.pointer) return;
      const d = drag;
      drag = null;
      if (canvas.hasPointerCapture(event.pointerId)) canvas.releasePointerCapture(event.pointerId);
      setters.current.setDragging(false);
      const moved = latest.current.draft;
      if (!cancel && d.moved && moved?.id === d.id) {
        editOps.current.commitItem(moved, `${josa(catalogEntry(moved.ref)?.name ?? '소품', '을/를')} 옮겼어요.`);
      } else {
        latest.current.draft = null;
        setters.current.setDraft(null);
        studio.setRoom(latest.current.room);
      }
    };
    const onPointerUp = (event: PointerEvent) => endDrag(event);
    const onPointerCancel = (event: PointerEvent) => endDrag(event, true);

    // ---------------------------------------------------------- keys
    const keydown = (event: KeyboardEvent) => {
      // Heard on window: after a dialog closes focus may sit on body or on the
      // button that opened it, and WASD / Ctrl+Z should still reach the room.
      const at = sceneKeyTarget(event, host);
      if (!at || event.altKey) return;
      if (latest.current.editing) {
        if ((event.ctrlKey || event.metaKey) && event.code === 'KeyZ') {
          event.preventDefault();
          if (event.shiftKey) editOps.current.redo();
          else editOps.current.undo();
          return;
        }
        if ((event.ctrlKey || event.metaKey) && event.code === 'KeyY') {
          event.preventDefault();
          editOps.current.redo();
          return;
        }
        if (event.key === 'Escape' && !event.ctrlKey && !event.metaKey && !event.shiftKey) {
          event.preventDefault();
          editOps.current.escapeEdit();
          return;
        }
        // Delete / R / arrows on a focused toolbar button stay that button's.
        if (at !== 'scene') return;
        const id = latest.current.selectedId,
          item = id ? latest.current.room.items.find((i) => i.id === id) : undefined;
        if (!item) return;
        if (event.key === 'Delete' || event.key === 'Backspace') {
          event.preventDefault();
          editOps.current.remove(item.id);
        } else if (event.code === 'KeyR') {
          event.preventDefault();
          editOps.current.commitItem(rotateItem(latest.current.room, item, event.shiftKey ? -90 : 90), '방향을 바꿨어요.');
        } else {
          const step = event.shiftKey ? 0.5 : 0.1;
          const offsets: Record<string, [number, number]> = { ArrowLeft: [-step, 0], ArrowRight: [step, 0], ArrowUp: [0, -step], ArrowDown: [0, step] };
          const o = offsets[event.key];
          if (!o || event.ctrlKey || event.metaKey) return;
          event.preventDefault();
          const entry = catalogEntry(item.ref)!;
          const next =
            entry.mount === 'wall'
              ? moveWallItem(item, 'back', item.x + o[0], (item.y ?? 2) - o[1])
              : moveFloorItem(latest.current.room, item, item.x + o[0], item.z + o[1]);
          editOps.current.commitItem(next, '조금 옮겼어요.');
        }
        return;
      }
      const bound = boundAction(event);
      if (bound === 'action' && !event.ctrlKey && !event.metaKey) {
        // The one action button: E always presses it.
        if (actionRef.current) {
          event.preventDefault();
          runActionRef.current(actionRef.current.kind);
        }
        return;
      }
      // Esc (menu) is app-wide now: lounge-game.tsx opens the Esc menu.
      const direction = boundDirection(event);
      if (!direction || event.ctrlKey || event.metaKey) return;
      event.preventDefault();
      pressed.add(direction);
      path = [];
      destination.visible = false;
    };
    const runKeydown = (event: KeyboardEvent) => {
      if (event.key !== 'Shift' || event.repeat || !sceneKeyTarget(event, host)) return;
      shiftHeld.current = true;
    };
    const keyup = (event: KeyboardEvent) => {
      const direction = boundDirection(event);
      if (direction) pressed.delete(direction);
      if (event.key === 'Shift') {
        shiftHeld.current = false;
      }
    };
    const blur = () => {
      pressed.clear();
      shiftHeld.current = false;
      path = [];
      destination.visible = false;
    };
    const visibilityChanged = () => {
      if (document.hidden) blur();
    };
    const contextLost = (event: Event) => {
      event.preventDefault();
      if (!disposed) {
        contextFailed = true;
        cancelAnimationFrame(frame);
        setState('unavailable');
        setMessage('입체 화면 연결이 잠시 끊겼어요. 다시 시도하면 방으로 돌아가요.');
      }
    };
    const contextRestored = () => {
      if (disposed) return;
      contextFailed = false;
      renderer.shadowMap.needsUpdate = true;
      me.drawnAt = -1000;
      setState('ready');
      setMessage('바닥을 클릭하면 그곳으로 걸어가요.');
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(animate);
    };
    canvas.addEventListener('pointerdown', onPointerDown);
    canvas.addEventListener('pointermove', onPointerMove);
    canvas.addEventListener('pointerup', onPointerUp);
    canvas.addEventListener('pointercancel', onPointerCancel);
    canvas.addEventListener('webglcontextlost', contextLost);
    canvas.addEventListener('webglcontextrestored', contextRestored);
    // "요리·만들기" from the menu (and tests): walk to a kitchen table / point.
    const roomGo = (e: Event) => {
      const detail = (e as CustomEvent<{ x: number; z: number } | 'cook'>).detail;
      const target = detail === 'cook' ? besideCookTable(latest.current.room) : detail;
      if (!target || !Number.isFinite(target.x) || !Number.isFinite(target.z)) return;
      path = findWalkPath(positionRef.current, target);
      const last = path.at(-1);
      destination.visible = Boolean(last);
      if (last) destination.position.set(last.x, 0.07, last.z);
      dirty = true;
    };
    window.addEventListener('bumtadew:room-go', roomGo);
    window.addEventListener('keydown', keydown);
    window.addEventListener('keydown', runKeydown);
    window.addEventListener('keyup', keyup);
    window.addEventListener('blur', blur);
    document.addEventListener('visibilitychange', visibilityChanged);
    host.addEventListener('focusout', blur);
    const resize = () => {
      const width = host.clientWidth,
        height = host.clientHeight;
      if (!width || !height) return;
      const aspect = width / height;
      // The room's scale on screen (ROOM_VIEW_HALF over the whole window), also
      // when the room sits in a smaller frame (모델하우스 관람).
      const windowH = Math.max(height, window.innerHeight || height);
      const scaled = viewHalf((window.innerWidth || width) / windowH, ROOM_VIEW_HALF) * (height / windowH);
      // …but never crop the room in a small frame: zoom out until it all fits.
      const fitH = ((shape.maxZ - shape.minZ + 0.7) * Math.sin(VIEW_PITCH) + shape.wallHeight * Math.cos(VIEW_PITCH) + 0.6) / 2,
        fitW = (shape.maxX - shape.minX + 1.2) / 2 / aspect;
      const half = Math.max(scaled, Math.min(ROOM_VIEW_HALF * 1.25, Math.max(fitH, fitW)));
      camera.left = -half * aspect;
      camera.right = half * aspect;
      camera.top = half;
      camera.bottom = -half;
      camera.updateProjectionMatrix();
      look.copy(aimAt(positionRef.current));
      frameCamera();
      renderer.setSize(width, height, false);
      dirty = true;
    };
    const resizeObserver = new ResizeObserver(resize);
    resizeObserver.observe(host);
    // 설정 → 그래픽: pixel ratio and shadows follow the quality preset live.
    const applyQuality = () => {
      const q = qualityProfile(getSettings().quality);
      const ratio = Math.min(window.devicePixelRatio || 1, q.pixelRatio);
      if (renderer.getPixelRatio() !== ratio) renderer.setPixelRatio(ratio);
      if (renderer.shadowMap.enabled !== q.shadows) {
        renderer.shadowMap.enabled = q.shadows;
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
    // The Esc menu stops my walk (friends in the room keep moving).
    const pause = (e: Event) => {
      if ((e as CustomEvent<boolean>).detail) blur();
    };
    window.addEventListener('bumtadew:pause', pause);
    const visibilityObserver = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (!visible) blur();
    });
    visibilityObserver.observe(host);

    // ---------------------------------------------------------- loop
    let previous = performance.now(),
      lastRender = -100,
      lastData = -100,
      lastSent = -1000,
      sentAt: WalkPoint | null = null;
    const label = new THREE.Vector3();
    const projectLabels = () => {
      const w = host.clientWidth,
        h = host.clientHeight;
      const place = (id: string, p: WalkPoint) => {
        const el = labelsRef.current.get(id);
        if (!el) return;
        label.set(p.x, avatarPlaneHeight * 0.86, p.z).project(camera);
        el.style.transform = `translate(${((label.x + 1) / 2) * w}px, ${((1 - label.y) / 2) * h}px) translate(-50%, -100%)`;
      };
      place('self', me.pos);
      place('invited-npc', guestSpotRef.current);
      for (const [id, f] of others) place(id, f.pos);
      // FX4: aquarium windows and 어탁 prints follow their painted cards.
      for (const [id, el] of aquaRefs.current) {
        const box = studio.itemArtBox(id);
        const win = (el.dataset.win ?? '').split(',').map(Number);
        if (!box || win.length !== 4) {
          el.style.visibility = 'hidden';
          continue;
        }
        let x0 = Infinity,
          x1 = -Infinity,
          y0 = Infinity,
          y1 = -Infinity;
        for (const cx of [box.min.x, box.max.x])
          for (const cy of [box.min.y, box.max.y])
            for (const cz of [box.min.z, box.max.z]) {
              label.set(cx, cy, cz).project(camera);
              const sx = ((label.x + 1) / 2) * w,
                sy = ((1 - label.y) / 2) * h;
              x0 = Math.min(x0, sx);
              x1 = Math.max(x1, sx);
              y0 = Math.min(y0, sy);
              y1 = Math.max(y1, sy);
            }
        const cw = x1 - x0,
          ch = y1 - y0;
        el.style.visibility = '';
        el.style.left = `${x0 + win[0] * cw}px`;
        el.style.top = `${y0 + win[2] * ch}px`;
        el.style.width = `${(win[1] - win[0]) * cw}px`;
        el.style.height = `${(win[3] - win[2]) * ch}px`;
      }
    };
    let lastTick = 0;
    const animate = (t: number) => {
      if (disposed) return;
      frame = requestAnimationFrame(animate);
      // 프레임 제한 (설정 → 그래픽).
      const cap = getSettings().fpsCap;
      if (cap && t - lastTick < 1000 / cap - 2) return;
      lastTick = t;
      const dt = walkFrameSeconds(t, previous);
      previous = t;
      if (!visible || document.hidden) return;
      const guest = latest.current.guest;
      if (npcGuest.update(guest && guest.until > Date.now() + latest.current.clockOffset ? guest.npc : undefined, guestSpotRef.current)) dirty = true;
      // Me.
      const before = positionRef.current;
      let position = before;
      const running = shiftHeld.current,
        speed = VIEW_WALK_SPEED * (running ? RUN_SPEED_MULTIPLIER : 1);
      if (!latest.current.editing) {
        let horizontal = Number(pressed.has('right')) - Number(pressed.has('left'));
        let vertical = Number(pressed.has('down')) - Number(pressed.has('up'));
        if (horizontal || vertical) {
          path = [];
          destination.visible = false;
          const length = Math.hypot(horizontal, vertical);
          horizontal /= length;
          vertical /= length;
          // Straight-on camera: the arrow keys move along the screen's axes.
          const stepZ = vertical * speed * dt;
          position = walkStep(position, horizontal * speed * dt, stepZ);
          if (leavingThroughDoor(position, stepZ) && flow.current.onExit)
            queueMicrotask(() => runActionRef.current('exit'));
        } else if (path.length) {
          const next = advanceWalkRoute(position, path, speed * dt, walkStep);
          position = next.point;
          path = next.route;
          if (!path.length) destination.visible = false;
        }
      } else if (path.length) {
        path = [];
        destination.visible = false;
      }
      positionRef.current = position;
      const movedX = position.x - before.x,
        movedZ = position.z - before.z,
        moved = Math.hypot(movedX, movedZ);
      const walking = moved > 0.0001;
      if (moved > 0.004) loungeAudio.footstep(running, INTERIOR_SURFACE);
      const motion = advanceLocomotion(me.locomotion, { distance: moved, horizontal: movedX * cameraRight.x + movedZ * cameraRight.z }, running ? 'run' : 'walk', VIEW_WALK_SPEED);
      const changed = motion.motion !== me.motion || motion.state.facing !== me.locomotion.facing;
      me.locomotion = motion.state;
      me.motion = motion.motion;
      me.pos = position;
      const current = latest.current.save;
      me.actor = current.actor;
      me.look = current.looks[current.actor];
      me.mesh.position.set(position.x, 0.065, position.z);
      me.shadow.position.set(position.x, 0.066, position.z);
      drawFigure(me, t, changed);
      // Tell the room where I am (throttled), and once more when I stop.
      const net = latest.current.presence;
      if (net && (walking ? t - lastSent > 150 : sentAt && (sentAt.x !== position.x || sentAt.z !== position.z))) {
        const p = roomToNetwork(position);
        net.onMove(p.x, p.y, !walking);
        lastSent = t;
        sentAt = { ...position };
      }
      // Friends in the same room glide to their latest reported spot.
      const wanted = occupantsRef.current;
      for (const [id, f] of others)
        if (!wanted.some((o) => o.id === id)) {
          dropFigure(f);
          others.delete(id);
          dirty = true;
        }
      const players = latest.current.presence?.players ?? [];
      for (const o of wanted) {
        const live = players.find((p) => p.id === o.id);
        const target = o.npc ? { ...hostSpotRef.current } : live ? roomFromNetwork(live) : walkStart(shape);
        let f = others.get(o.id);
        if (!f) {
          f = figure(o.actor, o.look, target);
          if (o.npc) f.locomotion.facing = -1;
          others.set(o.id, f);
          void sprites?.ensure(o.actor, o.look).catch(() => {});
        }
        f.look = o.look;
        f.target = target;
        let fm = 0;
        let m;
        if (live) {
          // A friend: played back a little behind now between their own samples (lounge-friend-motion.ts).
          f.play ??= newFriendPlay({ snap: 3.5, walkSpeed: VIEW_WALK_SPEED });
          const pf = playFriend(f.play, o.id, { area: 'home', home: live.home ?? live.actor }, (q) => roomFromNetwork(q), live, t);
          fm = Math.hypot(pf.x - f.pos.x, pf.z - f.pos.z);
          f.pos = { x: pf.x, z: pf.z };
          const mode = motionOf(pf.speed, f.motion, VIEW_WALK_SPEED);
          m = advanceLocomotion(f.locomotion, { distance: mode === 'idle' ? 0 : pf.speed * dt, horizontal: pf.vx * cameraRight.x + pf.vz * cameraRight.z }, mode === 'idle' ? 'walk' : mode, VIEW_WALK_SPEED);
        } else {
          const dx = f.target.x - f.pos.x,
            dz = f.target.z - f.pos.z,
            d = Math.hypot(dx, dz);
          if (d > 3.5) f.pos = { ...f.target };
          else if (d > 0.02) {
            const step = Math.min(d, (d > 1.2 ? VIEW_WALK_SPEED * 1.4 : VIEW_WALK_SPEED) * dt);
            f.pos = { x: f.pos.x + (dx / d) * step, z: f.pos.z + (dz / d) * step };
            fm = step;
          }
          m = advanceLocomotion(f.locomotion, { distance: fm, horizontal: (dx / (d || 1)) * fm * cameraRight.x + (dz / (d || 1)) * fm * cameraRight.z }, d > 1.2 ? 'run' : 'walk', VIEW_WALK_SPEED);
        }
        const fc = m.motion !== f.motion || m.state.facing !== f.locomotion.facing;
        f.locomotion = m.state;
        f.motion = m.motion;
        f.mesh.position.set(f.pos.x, 0.065, f.pos.z);
        f.shadow.position.set(f.pos.x, 0.066, f.pos.z);
        drawFigure(f, t, fc);
        if (fm) dirty = true;
      }
      if (t - lastData > 150) {
        // Screen position of the selected item (tests and assistive overlays).
        const sel = latest.current.editing ? latest.current.selectedId : null;
        const top = sel ? studio.itemTop(sel) : null;
        if (top) {
          top.y = Math.max(0.1, top.y * 0.5);
          top.project(camera);
          host.dataset.selectedAt = `${Math.round(((top.x + 1) / 2) * host.clientWidth)},${Math.round(((1 - top.y) / 2) * host.clientHeight)}`;
        } else delete host.dataset.selectedAt;
        let nextAction = latest.current.editing
          ? null
          : roomAction(position, latest.current.room, {
              own: canEditRef.current,
              canExit: !!flow.current.onExit,
              canDress: !!flow.current.onDress,
              canCook: !!flow.current.onCook,
              canSleep: !!flow.current.onSleep,
            });
        if (!latest.current.editing && !['exit', 'sleep', 'dress'].includes(nextAction?.kind ?? '')) {
          const spot = yuchanRoomSpotAt(latest.current.room, roomActor, position);
          if (spot) nextAction = { kind: 'look', item: spot.item };
        }
        if (
          nextAction?.kind !== actionRef.current?.kind ||
          nextAction?.item !== actionRef.current?.item
        ) {
          if (nextAction?.kind === 'exit') flow.current.onNearDoor?.();
          actionRef.current = nextAction;
          setAction(nextAction);
        }
        host.dataset.action = nextAction?.kind ?? '';
        host.dataset.roomSpot = nextAction?.kind === 'look' ? yuchanRoomSpots(latest.current.room, roomActor).find((s) => s.item === nextAction.item)?.id ?? '' : '';
        host.dataset.avatarX = position.x.toFixed(3);
        host.dataset.avatarZ = position.z.toFixed(3);
        host.dataset.walking = String(walking);
        host.dataset.motion = me.motion;
        host.dataset.others = String(others.size);
        lastData = t;
      }
      // A room wider than the view eases after me (followEase, like the districts).
      aimAt(position);
      const far = look.distanceTo(aim);
      if (far > 0.005) {
        look.lerp(aim, followEase(dt));
        frameCamera();
        dirty = true;
      }
      if (walking || dirty || t - lastRender > 120) {
        renderer.render(scene, camera);
        projectLabels();
        lastRender = t;
        dirty = false;
      }
    };
    frame = requestAnimationFrame(animate);
    return () => {
      disposed = true;
      cancelAnimationFrame(frame);
      pressed.clear();
      studioRef.current = null;
      resizeObserver.disconnect();
      offSettings();
      window.removeEventListener('bumtadew:pause', pause);
      visibilityObserver.disconnect();
      canvas.removeEventListener('pointerdown', onPointerDown);
      canvas.removeEventListener('pointermove', onPointerMove);
      canvas.removeEventListener('pointerup', onPointerUp);
      canvas.removeEventListener('pointercancel', onPointerCancel);
      canvas.removeEventListener('webglcontextlost', contextLost);
      canvas.removeEventListener('webglcontextrestored', contextRestored);
      window.removeEventListener('bumtadew:room-go', roomGo);
      window.removeEventListener('keydown', keydown);
      window.removeEventListener('keydown', runKeydown);
      host.removeEventListener('focusout', blur);
      window.removeEventListener('keyup', keyup);
      window.removeEventListener('blur', blur);
      document.removeEventListener('visibilitychange', visibilityChanged);
      dropFigure(me);
      for (const f of others.values()) dropFigure(f);
      npcGuest.dispose();
      avatarGeometry.dispose();
      shadowGeometry.dispose();
      shadowMaterial.dispose();
      shadowTexture.dispose();
      destination.geometry.dispose();
      (destination.material as THREE.Material).dispose();
      studio.dispose();
      renderer.dispose();
      renderer.forceContextLoss();
      canvas.remove();
    };
  }, [attempt, shape, roomActor]);

  useEffect(() => {
    const host = hostRef.current;
    if (host) host.dataset.editing = String(editing);
  }, [editing, attempt, state]);

  const theme = ROOM_THEMES.find((t) => t.id === room.theme) ?? bedroomTheme(roomActor);
  const ownerName = ACTORS[roomActor];
  const closed = (room.access ?? 'friends') === 'closed';
  const bubbleFor = (actor: number, reaction?: LoungePlayer['reaction']) => {
    if (reaction && reactionVisible(reaction, 'home', undefined, now))
      return reactionInfo(reaction.id)?.label;
    const b = bubbles[actor];
    return b && b.until > now ? b.text : undefined;
  };
  const players = presence?.players ?? [];
  const selfPlayer = players.find((p) => p.id === presence?.self);
  const selfBubble = bubbleFor(save.actor, selfPlayer?.reaction);
  const visitors = occupants.filter((o) => !o.npc);
  const activeRoomStory = yuchanRoomSpots(room, roomActor).find((s) => s.id === roomStory);

  // The open catalog / wall-and-floor panel: over the room on small screens,
  // in the side dock on desktop (so it never covers the room).
  const editPanel =
    editing && panel === 'catalog' ? (
      <EditCatalog room={room} unlocks={unlocks} onAdd={add} onClose={() => setPanel(null)} />
    ) : editing && panel === 'settings' ? (
      <RoomSettings
        room={room}
        unlocks={unlocks}
        onChange={commit}
        onReset={() => setResetOpen(true)}
        onRoomSet={roomActor === 7 && canEdit ? () => setRoomSetOpen(true) : undefined}
        onClose={() => setPanel(null)}
      />
    ) : null;
  return (
    <section className="b3-room" aria-label="입체 방" data-editing={editing || undefined}>
      <header className="b3-heading">
        <div>
          <span className="b3-eyebrow">
            <Sun size={14} /> 좋아하는 것들로 채운 하루
          </span>
          <h1>{title ?? `${ownerName}의 ${theme.title}`}</h1>
          <p>
            {title
              ? `${theme.title} · ${theme.description}`
              : visit
                ? `${ownerName}의 방에 놀러 왔어요. 함께 있는 친구와 이야기해 보세요.`
                : theme.description}
          </p>
          {yuchanRoomSpots(room, roomActor).length > 0 && <p>사진·차 자리·책상 메모 가까이에서 {keyLabel(keys.action)}로 둘러봐요.</p>}
        </div>
        <div className="b3-heading-side">
          <span className="b3-mode-label">
            {title ? '모델하우스 관람 · 구경만 할 수 있어요' : visit ? `${ownerName}의 ${theme.title} · 놀러 왔어요` : theme.tag}
          </span>
          {!visit && (
            <span className="b3-visitors" data-testid="room-visitors">
              {closed ? (
                <>
                  <Lock size={13} /> 방문 닫힘
                </>
              ) : visitors.length ? (
                `지금 내 방에 온 친구 · ${visitors.map((v) => ACTORS[v.actor]).join(', ')}`
              ) : (
                '아직 놀러 온 친구가 없어요'
              )}
            </span>
          )}
        </div>
      </header>
      <div className="b3-scene-frame">
        {/* Keyboard focus is required for directional movement in this application surface. */}
        {/* eslint-disable-next-line jsx-a11y/no-noninteractive-tabindex */}
        <div
          ref={hostRef}
          className="b3-scene"
          tabIndex={0}
          role="application"
          aria-label={
            editing
              ? '꾸미기 모드. 소품을 클릭해 고르고 끌어서 옮겨요. R 회전, Delete 치우기, 방향키로 조금씩 옮기기.'
              : `${ownerName}의 입체 방. 바닥을 클릭하거나 방향키와 WASD로 걸어요. Shift로 달리고 Esc로 메뉴를 열어요.`
          }
          data-testid="bedroom-3d"
          data-load-state={state}
          data-room-actor={roomActor}
        >
          {aqua && !editing && (
            <div className="aq-room-layer" data-testid="aqua-room-layer">
              {room.items.map((it) => {
                const win = AQUA_WINDOW[it.ref] ?? TAKU_WINDOW[it.ref];
                if (!win) return null;
                const keep = (el: HTMLElement | null) => {
                  if (el) aquaRefs.current.set(it.id, el);
                  else aquaRefs.current.delete(it.id);
                };
                if (AQUA_WINDOW[it.ref]) {
                  const fish = aquaFishMap.get(it.id) ?? [];
                  return (
                    <button
                      key={it.id}
                      type="button"
                      ref={keep}
                      className="aq-room-window"
                      data-win={win.join(',')}
                      data-testid="aqua-room-window"
                      style={{ visibility: 'hidden' }}
                      onClick={onAquarium}
                      aria-label={`수족관 · ${fish.length}마리 헤엄치는 중 · 목록 보기`}
                    >
                      <AquaSwim fish={fish} />
                    </button>
                  );
                }
                const t = takuMap.get(it.id);
                if (!t) return null;
                const src = FISH_PAINTED[t.fish];
                return (
                  <button
                    key={it.id}
                    type="button"
                    ref={keep}
                    className="aq-room-print"
                    data-kind={t.kind}
                    data-win={win.join(',')}
                    data-testid={`aqua-room-taku-${t.fish}`}
                    style={{ visibility: 'hidden' }}
                    onClick={() => onTaku?.(t)}
                    aria-label={`${t.kind === 'boss' ? '대물 트로피' : '어탁'} · ${FISH_BY_ID[t.fish]?.name ?? t.fish} ${t.cm}cm`}
                  >
                    {/* oxlint-disable-next-line nextjs/no-img-element -- Ink print of the painted fish. */}
                    {t.kind === 'gyotaku' && src && <img src={src} alt="" draggable={false} />}
                  </button>
                );
              })}
            </div>
          )}
          <div className="b3-labels" aria-hidden="true">
            <div
              className="b3-label b3-label-self"
              ref={(el) => {
                if (el) labelsRef.current.set('self', el);
                else labelsRef.current.delete('self');
              }}
            >
              {selfBubble && <span className="b3-bubble">{selfBubble}</span>}
            </div>
            {occupants.map((o) => {
              const live = players.find((p) => p.id === o.id);
              const text = bubbleFor(o.actor, live?.reaction);
              return (
                <div
                  key={o.id}
                  className="b3-label"
                  data-occupant={o.actor}
                  ref={(el) => {
                    if (el) labelsRef.current.set(o.id, el);
                    else labelsRef.current.delete(o.id);
                  }}
                >
                  {text && <span className="b3-bubble">{text}</span>}
                  <span className="b3-name">
                    {ACTORS[o.actor]}
                    {o.actor === roomActor && <em>{o.npc ? '집주인 · 자리 비움' : '집주인'}</em>}
                  </span>
                </div>
              );
            })}
          </div>
          {activeGuest && (
            <div className="b3-labels">
              <div className="b3-label" ref={(el) => { if (el) labelsRef.current.set('invited-npc', el); else labelsRef.current.delete('invited-npc'); }}>
                {!visit && onNpcTalk ? <button type="button" className="b3-name b3-npc-talk" onClick={onNpcTalk} data-testid="bedroom-npc-talk">{NPCS[activeGuest.npc].name} <em>{activeGuest.spouse ? '배우자' : '손님'} · 이야기하기</em></button> : <span className="b3-name">{NPCS[activeGuest.npc].name} <em>{activeGuest.spouse ? '함께 사는 주민' : '초대된 주민'}</em></span>}
              </div>
            </div>
          )}
          {state === 'loading' && (
            <output className="b3-loading">
              <LoaderCircle size={19} />
              {message}
            </output>
          )}
          {state === 'unavailable' && (
            <div className="b3-fallback" aria-live="polite">
              <strong>잠시 문제가 생겼어요</strong>
              <p>{message}</p>
              <div className="b3-fallback-actions">
                <button
                  type="button"
                  onClick={() => {
                    setState('loading');
                    setMessage('방에 햇살을 들이는 중…');
                    setAttempt((value) => value + 1);
                  }}
                >
                  <RotateCcw size={16} /> 다시 시도
                </button>
              </div>
            </div>
          )}
          {!wideEdit && editPanel}
        </div>
        {editing ? (
          <div className="b3-edit-dock">
            {wideEdit && editPanel}
            {selected && !panel && (
              <EditToolbar
                item={selected}
                conflict={selectedConflict ? CONFLICT_TEXT[selectedConflict.reason] : null}
                busy={dragging}
                onRotate={(deg) => commitItem(rotateItem(room, selected, deg), '방향을 바꿨어요.')}
                onRotation={(deg) => {
                  const next = rotateItem(room, selected, deg - selected.rotY);
                  setDraft(next);
                  studioRef.current?.preview(next);
                }}
                onRotationEnd={() => {
                  const d = latest.current.draft;
                  if (d) commitItem(d, '방향을 바꿨어요.');
                }}
                onScale={(scale) => {
                  const next = scaleItem(room, selected, scale);
                  setDraft(next);
                  studioRef.current?.preview(next);
                }}
                onScaleEnd={() => {
                  const d = latest.current.draft;
                  if (d) commitItem(d, '크기를 바꿨어요.');
                }}
                onDuplicate={() => {
                  if (room.items.length >= BEDROOM_LIMITS.maxItems) {
                    notice?.(`소품은 ${BEDROOM_LIMITS.maxItems}개까지 놓을 수 있어요.`);
                    return;
                  }
                  if (!premiumLeft(selected.ref, room)) {
                    notice?.('가진 가구를 모두 놓았어요. 가구 상점에서 더 살 수 있어요.');
                    return;
                  }
                  const copy = duplicateItem(room, selected);
                  if (copy) {
                    commitItem(copy, '하나 더 놓았어요.');
                    setSelectedId(copy.id);
                  }
                }}
                onDelete={() => remove(selected.id)}
                onDeselect={() => setSelectedId(null)}
              />
            )}
            {wideEdit && !panel && !selected && (
              <EmptyState
                className="b3-edit-empty"
                glyph="armchair"
                title="무엇을 꾸밀까요?"
                hint="방 안의 소품을 클릭하면 여기에서 돌리고, 크기를 바꾸고, 치울 수 있어요. 새 소품은 서랍에서 골라요."
                action={
                  <GameButton variant="primary" glyph="plus" onClick={() => setPanel('catalog')}>
                    놓을 것 고르기
                  </GameButton>
                }
              />
            )}
            {wideEdit && (
              <KeyHintBar
                className="b3-edit-keys"
                label="꾸미기 키 안내"
                items={[
                  { keys: [{ label: 'R' }], does: '돌리기' },
                  { keys: [{ label: 'Delete' }], does: '치우기' },
                  { keys: [{ label: 'Ctrl+Z' }], does: '되돌리기' },
                  { keys: [{ code: 'Escape' }], does: panel ? '서랍 닫기' : selected ? '고르기 풀기' : '다 됐어요' },
                ]}
              />
            )}
            <EditBar
              canUndo={history.past.length > 0 && !dragging}
              canRedo={history.future.length > 0 && !dragging}
              conflicts={conflictCount}
              onUndo={undo}
              onRedo={redo}
              onCatalog={() => setPanel(panel === 'catalog' ? null : 'catalog')}
              onSettings={() => setPanel(panel === 'settings' ? null : 'settings')}
              onDone={() => {
                stopEditing();
                hostRef.current?.focus({ preventScroll: true });
              }}
            />
          </div>
        ) : null}
        {!editing && state !== 'unavailable' && (
          <ActionButton
            className="b3-action"
            kind={action?.kind ?? null}
            label={action?.kind === 'look' ? yuchanRoomSpots(room, roomActor).find((s) => s.item === action.item)?.title : undefined}
            shortcut={keyLabel(keys.action)}
            onPress={() => runAction(action?.kind)}
          />
        )}
        <div className="b3-scene-footer">
          <span>
            {editing ? (
              <>
                <Palette size={15} /> 소품을 클릭해 고르고 끌어서 옮겨요
              </>
            ) : (
              <WalkHints className="b3-walkhints" />
            )}
          </span>
          {/* Model credits: 설정 → 만든 이야기 (and the page's license notice). */}
        </div>
      </div>
      {state === 'partial' && <output className="b3-status">{message}</output>}
      <output className="b3-sr-only" aria-live="polite" aria-atomic="true">
        {announcement}
      </output>
      {resetOpen && (
        <ResetRoomDialog
          onClose={() => setResetOpen(false)}
          onReset={() => {
            commit({ ...latest.current.room, items: [{ ...DEFAULT_BED }] }, '침대만 남기고 가구를 치웠어요. 실행 취소로 돌아갈 수 있어요.');
            setSelectedId(null);
            setResetOpen(false);
            setPanel(null);
            notice?.('처음 배치로 되돌렸어요.');
          }}
        />
      )}
      {roomSetOpen && canEdit && roomActor === 7 && (
        <YuchanRoomSet room={room} canApply={canApplyYuchanRoom(room, roomActor)} onClose={() => setRoomSetOpen(false)} onApply={() => {
          const next = applyYuchanRoom(latest.current.room, roomActor);
          if (!next) { notice?.('이미 꾸민 방은 그대로 간직해요. 소품을 하나씩 골라 놓아 보세요.'); return; }
          commit(next, '유찬의 방 가구를 놓았어요. 실행 취소로 이전 방으로 돌아갈 수 있어요.');
          setSelectedId(null); setRoomSetOpen(false); setPanel(null);
        }} />
      )}
      {activeRoomStory && <YuchanRoomStory key={`${activeRoomStory.item}-${activeRoomStory.id}`} spot={activeRoomStory} own={!visit} onClose={() => setRoomStory(null)} />}
    </section>
  );
}
