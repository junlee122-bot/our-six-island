'use client';
import {
  Suspense,
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
  useSyncExternalStore,
} from 'react';
import {
  ArrowRight,
  ArrowUpRight,
  Info,
  MessageCircle,
  RotateCcw,
  Settings,
  Shirt,
} from './ui/icons';
import { AvatarView } from './avatar-view';
import { Glyph } from './ui/Glyph';
import { FieldActions } from './lounge-field-actions';
import { FieldFeedback } from './lounge/ActionFeedback';
import {
  villageFromNetwork,
  villageToNetwork,
  VILLAGE_PLACES,
  VILLAGE_START,
  type VillageDestination,
  type VillagePlace,
  type VillagePoint,
} from './lounge-village-layout';
import { villageReturnPoint } from './lounge-village-entrance';
import './lounge-club.css';
import './lounge-village-shell.css';
import './lounge-flow.css';
import './lounge-social.css';
import { sceneSeatPoint, sceneTableSide } from './lounge-scene-layout';
import { SALON_FRONT } from './lounge-salon-layout';
import { LoungePlayHub } from './lounge-play-hub';
import { gameFlow } from './lounge-game-flow';
import {
  AREA_DEFAULTS,
  chatScope,
  GAME_INFO,
  GAME_KINDS,
  TABLE_AREA,
  VIP_FLAG,
  type GameKind,
} from './lounge-games';
import {
  mySeat,
  TABLE_PLACE,
  tableAction,
  tableState,
} from './lounge-table-state';
import { TableSheet, type SheetMode } from './lounge/TableSheet';
import { loungeAudio } from './lounge-audio';
import {
  FarmModal,
  MailModal,
  StatusModal,
} from './lounge/LifePanels';
import { ShopsGuide } from './lounge/ShopGoods';
import { CalendarChip, Hotbar, useHotbar, useHotbarKeys } from './lounge/LifeHud';
import type { FishingPhase } from './lounge/Fishing';
import type { BookTab } from './lounge/Collection';
import { Celebration, useLifeEvents } from './lounge/use-life-events';
import { lifeSfx } from './lounge-audio-life';
import { farmTileAction, farmToolAction, isSoilItem, plantsAnySeason, soilOpen } from './lounge-life-ui';
import { roomUnlocks } from './lounge-bedroom-data';
import { itemName } from './lounge-life-plus';
import { NODE_INFO, type NodeKind, type SkillId } from './lounge-growth-data';
import { useOutdoor } from './lounge/Outdoor';
import { areaSound } from './lounge-music-tracks';
import { DISH_BY_ID, BUFF_INFO, FISH_SPOTS, ITEM_BY_ID, type Spot } from './lounge-items';
import type { Crop } from './lounge-life';
import { BOARD_FRONT, MUSEUM_FRONT, POND_EDGE, feteSpot } from './lounge-village-spots';
import { BIRTHDAY_CAKE_FRONT } from './lounge-birthday';
import { friendDialog, type DialogScript } from './lounge-friend-dialog';
import { AdaptChecklist, FeteBanner, markAdaptLocal } from './lounge/SocialHud';
import { timeOfDay } from './lounge-calendar';
import { farmField, farmHomePlace, farmHouse, houseOutside } from './lounge-farm-layout';
import type { FarmTouch } from './lounge-farm-view';
import type { FarmPage } from './lounge/FarmWorks';
import type { GrowthTab } from './lounge/GrowthPanel';
import type { ReturnBoardDestination, ReturnBoardOpen } from './lounge-return-board';
import { returnBoardNavigation } from './lounge-return-navigation';
import type { GatheringPlaceId } from './lounge-gatherings-data';
import { useGatheringGuide, type GuideTarget } from './lounge/use-gathering-guide';
import { isPortalArea, portalAt, type PortalArea } from './lounge-portals';
import { PortalPanel } from './lounge/PortalPanel';
import type { SiteTarget } from './lounge/FarmSitePanel';
import { othersOnline, SOLO_TABLE_GAME, type SoloKind } from './lounge-solo';
import { FriendVisitScreen, prefetchVisit } from './lounge/FriendVisit';
import type { GameInvite, LoungePlayer } from './lounge-room';
import { CloudRoom, type Area, type CloudRoomView } from './lounge-cloud-room';
import { AccountGate } from './lounge-account-ui';
import { accountLogout, accountLogoutAll } from './lounge-auth';
import { accountSave, type AccountProfile } from './lounge-accounts';
import { useCloudSave } from './lounge-cloud-save';
import { freshLounge, type LoungeSave } from './lounge-look';
import { ACTORS } from './lounge-roster';
import { LOUNGE_ASSETS } from './lounge-assets';
import { ReactionDock } from './lounge-reaction-ui';
import {
  REACTION_TTL,
  type Reaction,
  type ReactionId,
} from './lounge-reactions';
import { formatBeom, josa, NAMES } from './lounge-text';
import { VENUES, isInteriorArea, type InteriorArea } from './lounge-venues';
import { SHOP_INTERIORS, isShopArea, type ShopArea } from './lounge-shop-interiors';
import { atHubCounter, hubCounterDoor } from './lounge-hub-counters';
import { lighthouseDoorOutside, shopDoorOutside, type EnterArea } from './lounge-district-counters';
import { SEA_VIEW_MS, isLighthouseArea, lampLine, seaViewLine, type LighthouseArea } from './lounge-lighthouse';
import { BALCONY_FRONT, LAMP_FRONT, LOGBOOK_FRONT, stairArrival, type LighthouseTouch } from './lounge-lighthouse-layout';
import { LighthouseLogbook, SeaViewCaption } from './lounge/LighthouseLogbook';
import { kstDay } from './lounge-economy';
import { DISTRICTS } from './lounge-districts';
import { venueLook, venuesFromView } from './lounge-venue-data';
import {
  getSettings,
  PASSWORD_WARNING_KEY,
  recall,
  remember,
  useSettings,
} from './lounge-settings';
import { INTERIOR_GO_EVENT, INTERIOR_PLACE_EVENT, interiorArrival } from './lounge-interior-layout';
import { Modal, ConfirmModal } from './lounge/Modal';
import { Toast, useBanners } from './lounge/Toast';
import { dailyOf } from './lounge/WalletModal';
import { ChatPanel } from './lounge/ChatPanel';
import { FriendsModal } from './lounge/FriendsModal';
import { Invitations } from './lounge/Invitations';
import { RequestGameModal } from './lounge/RequestGameModal';
import { WalletModal } from './lounge/WalletModal';
import { FinancePanel } from './lounge/FinancePanel';
import { CasinoLenderPanel } from './lounge/CasinoLenderPanel';
import { NpcRelationsPanel } from './lounge/NpcRelationsPanel';
import { NpcTalkDialog } from './lounge/NpcTalkDialog';
import type { DramaId } from './lounge-town-drama';
import { CompanionHud } from './lounge/CompanionHud';
import { FishFestHud } from './lounge/FishSeason';
// 낚시 FX2: 낚시조합 게시판 window and 가붕 수료 lines in the 등대 일지.
import { GuildBoardModal } from './lounge/FishGuild';
import { guildLogbookStory } from './lounge-fish-guild';
import { NpcTalkVisits } from './lounge/NpcTalkVisits';
import { CompanionTalk } from './lounge/CompanionTalk';
import { migrateNpcTiesSeen } from './lounge/npc-ties-seen';
import { NpcRequestBoard } from './lounge/NpcRequestBoard';
import type { TownPlace, TravelArea } from './lounge/TownPanel';
const TownPanel = lazyRetry(() => import('./lounge/TownPanel').then((m) => ({ default: m.TownPanel })));
const StockPanel = lazyRetry(() => import('./lounge/StockPanel').then((m) => ({ default: m.StockPanel })));
// 우리 농장 F3: facility sites, the 공동 밭 and the 공동 창고.
const FarmSitePanel = lazyRetry(() => import('./lounge/FarmSitePanel').then((m) => ({ default: m.FarmSitePanel })));
import { outdoorReturnPoint } from './lounge-areas';
import type { NpcId } from './lounge-npc-data';
import { AccountModal } from './lounge/AccountModal';
import { SettingsModal, type SettingsTab } from './lounge/SettingsModal';
import { ControlsHelp, SystemMenu, VillageMenu } from './lounge/SystemMenu';
import { useTooltips } from './lounge/tooltips';
import { toggleFullscreen, useDisplaySettings } from './lounge-display';
import { boundAction, globalKeyTarget } from './lounge-scene-keys';
import { keyLabel, type BindAction } from './lounge-keybinds';
import {
  closeDesktopWindow,
  isDesktopApp,
  onDesktopDeepLink,
  takeDesktopLaunchCode,
} from './desktop-bridge';
import { CreditsModal } from './lounge/CreditsModal';
import { WorldHeader, type Tab } from './lounge/WorldHeader';
import { PocketDock } from './lounge/PocketDock';
import { setMinimapOpen, toggleMinimap } from './lounge-minimap-state';
import { GameScreen, myTurn } from './lounge/GameScreen';
import {
  Onboarding,
} from './lounge/Onboarding';
import { WHATS_NEW_KEY } from './lounge/WhatsNew';
import { unseenChanges } from './lounge-changelog';
import { VillageSimple } from './lounge/VillageSimple';
import {
  ErrorState,
  chunkRecovery,
  lazyRetry,
  restartGame,
  ScreenBoundary,
} from './lounge/ErrorBoundary';
import { SaveStatus } from './lounge/SaveStatus';
import { offlineReason, shouldToastError } from './lounge-connection';
import { GAME_COPY } from './lounge/game-copy';
import { inviteEndReason, nameOf } from './lounge/invite-text';
import {
  attention,
  closeAudio,
  friendlyError,
  playCue,
} from './lounge/feedback';

// Heavy screens load on demand (WS5 enables code splitting in the build).
// lazyRetry reloads once when a chunk vanished after a redeploy.
const loadVillage = () => import('./lounge-village');
const loadBedroom = () => import('./lounge-bedroom');
const loadWardrobe = () => import('./lounge-wardrobe');
const loadScene = () => import('./lounge-scene');
const Village3D = lazyRetry(() =>
  loadVillage().then((m) => ({ default: m.Village3D })),
);
const BedroomEditor = lazyRetry(() =>
  loadBedroom().then((m) => ({ default: m.BedroomEditor })),
);
const Wardrobe = lazyRetry(() =>
  loadWardrobe().then((m) => ({ default: m.Wardrobe })),
);
const RoomFloor = lazyRetry(() =>
  loadScene().then((m) => ({ default: m.RoomFloor })),
);
// The walkable 3D hall / casino (the flat RoomFloor stays as 간단 그래픽).
const loadInterior = () => import('./lounge-interior-3d');
const Interior3D = lazyRetry(() =>
  loadInterior().then((m) => ({ default: m.Interior3D })),
);
// Life-expansion panels (LIFE-B) load when first opened.
const InventoryPanel = lazyRetry(() => import('./lounge/Inventory').then((m) => ({ default: m.InventoryPanel })));
const FishingOverlay = lazyRetry(() => import('./lounge/Fishing').then((m) => ({ default: m.FishingOverlay })));
const CollectionBook = lazyRetry(() => import('./lounge/Collection').then((m) => ({ default: m.CollectionBook })));
const KitchenPanel = lazyRetry(() => import('./lounge/Kitchen').then((m) => ({ default: m.KitchenPanel })));
const DayEndPanel = lazyRetry(() => import('./lounge/DayEnd').then((m) => ({ default: m.DayEndPanel })));
const BundleBoard = lazyRetry(() => import('./lounge/Bundles').then((m) => ({ default: m.BundleBoard })));
const CommunityOrdersPanel = lazyRetry(() => import('./lounge/CommunityOrders').then((m) => ({ default: m.CommunityOrdersPanel })));
const FriendGatheringsPanel = lazyRetry(() => import('./lounge/FriendGatherings').then((m) => ({ default: m.FriendGatheringsPanel })));
const loadBonds = () => import('./lounge/Bonds');
const FriendsLife = lazyRetry(() => loadBonds().then((m) => ({ default: m.FriendsLife })));
const MemoriesAlbum = lazyRetry(() => loadBonds().then((m) => ({ default: m.MemoriesAlbum })));
const DigestCard = lazyRetry(() => loadBonds().then((m) => ({ default: m.DigestCard })));
const RequestCard = lazyRetry(() => loadBonds().then((m) => ({ default: m.RequestCard })));
// Friend-life (C-3..C-10): NPC talk box and the festival panel.
const FriendDialog = lazyRetry(() => import('./lounge/FriendDialog').then((m) => ({ default: m.FriendDialog })));
// 내 취향 (lounge-friend-tastes.ts): my gift likes and dislikes.
const TastesWindow = lazyRetry(() => import('./lounge/FriendTastes').then((m) => ({ default: m.TastesWindow })));
const BirthdayCakePanel = lazyRetry(() => import('./lounge/BirthdayCake').then((m) => ({ default: m.BirthdayCakePanel })));
const FestivalPanel = lazyRetry(() => import('./lounge/Festival').then((m) => ({ default: m.FestivalPanel })));
// 성장 P1: the growth journal (T), the blacksmith and the level-up banner.
const GrowthPanel = lazyRetry(() => import('./lounge/GrowthPanel').then((m) => ({ default: m.GrowthPanel })));
const ReturnBoard = lazyRetry(() => import('./lounge/ReturnBoard').then((m) => ({ default: m.ReturnBoard })));
const TownDrama = lazyRetry(() => import('./lounge/TownDrama').then((m) => ({ default: m.TownDrama })));
const ForgePanel = lazyRetry(() => import('./lounge/Forge').then((m) => ({ default: m.ForgePanel })));
// 부동산 · 가구점 counters and the shop upgrade board (lounge/ShopCounter.tsx).
const loadCounter = () => import('./lounge/ShopCounter');
const RealtyCounter = lazyRetry(() => loadCounter().then((m) => ({ default: m.RealtyCounter })));
const FurnitureCounter = lazyRetry(() => loadCounter().then((m) => ({ default: m.FurnitureCounter })));
const TavernUpgrades = lazyRetry(() => loadCounter().then((m) => ({ default: m.TavernUpgrades })));
const TakuNotices = lazyRetry(() => import('./lounge/Aquarium').then((m) => ({ default: m.TakuNotices })));
const GrowthNotices = lazyRetry(() => import('./lounge/GrowthNotices').then((m) => ({ default: m.GrowthNotices })));
// 무드 (U): the HUD chip rides in the header; the panel loads when opened.
import { MoodHud, MoodNotices, MoodShareToggle } from './lounge/MoodHud';
import { useTastesPrompt } from './lounge/tastes-prompt';
import { WalkHints } from './ui/WalkHints';
// 먼바다 낚싯배 (design-sea-fishing.md): boarding window, deck timer, sail-out, catch summary, dawn knock.
import { DawnKnock, SailOut, VoyageBoard, VoyageHud, VoyageSummary, useVoyageFlow } from './lounge/Voyage';
// 낚시 FX7: 여섯섬 항로 배 (the deck reused) and its HUD.
import { IsleHud, useIsleFlow } from './lounge/FishWaters';
const MoodPanel = lazyRetry(() => import('./lounge/MoodPanel').then((m) => ({ default: m.MoodPanel })));

/**
 * Walking up to a door starts loading what is behind it (the lazy chunk and
 * its art), so going in plays the short transition instead of a spinner.
 */
const warmed = new Set<string>();
function preloadTab(tab: Tab, save?: LoungeSave) {
  const quiet = (job: Promise<unknown>) => void job.catch(() => {});
  if (tab === 'village')
    quiet(loadVillage().then((m) => m.preloadVillage()));
  else if (tab === 'bedroom')
    quiet(loadBedroom().then((m) => save && m.preloadBedroom(save)));
  else if (tab === 'wardrobe') quiet(loadWardrobe());
  else if (!getSettings().simpleGraphics) quiet(loadInterior());
  else {
    quiet(loadScene());
    for (const url of [
      tab === 'casino' ? LOUNGE_ASSETS.casino : LOUNGE_ASSETS.room,
      LOUNGE_ASSETS.clubTable,
    ]) {
      if (warmed.has(url)) continue;
      warmed.add(url);
      const image = new Image();
      image.decoding = 'async';
      image.src = url;
    }
  }
}

/**
 * The ~300 ms scene change: an iris closes to black, the place changes, the
 * iris opens again (a quick dim crossfade under reduced motion). Web
 * Animations keep it independent of the reduced-motion CSS reset.
 */
function useSceneFade() {
  const ref = useRef<HTMLDivElement>(null);
  const busy = useRef(false);
  const play = useCallback((run: () => void) => {
    const el = ref.current;
    const iris = el?.firstElementChild as HTMLElement | null;
    if (!el || !iris || busy.current || typeof el.animate !== 'function') {
      run();
      return;
    }
    busy.current = true;
    let reduced = false;
    try {
      reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
    } catch {}
    const half = reduced ? 110 : 150;
    // power1.inOut
    const easing = 'cubic-bezier(0.45, 0, 0.55, 1)';
    el.classList.add('is-active');
    el.classList.toggle('is-plain', reduced);
    el.dataset.state = 'closing';
    const shut = reduced
      ? [{ opacity: 0 }, { opacity: 0.85 }]
      : [{ opacity: 1 }, { opacity: 1 }];
    el.animate(shut, { duration: half, fill: 'forwards', easing });
    const irisFrames = [
      { width: '150vmax', height: '150vmax' },
      { width: '0px', height: '0px' },
    ];
    if (!reduced)
      iris.animate(irisFrames, { duration: half, fill: 'forwards', easing });
    let finished = false;
    const finish = () => {
      if (finished) return;
      finished = true;
      el.dataset.state = 'opening';
      const open = el.animate(
        reduced ? [{ opacity: 0.85 }, { opacity: 0 }] : [{ opacity: 1 }, { opacity: 1 }],
        { duration: half, fill: 'forwards', easing },
      );
      if (!reduced)
        iris.animate([...irisFrames].reverse(), {
          duration: half,
          fill: 'forwards',
          easing,
        });
      let cleaned = false;
      const cleanup = () => {
        if (cleaned) return;
        cleaned = true;
        el.getAnimations().forEach((a) => a.cancel());
        iris.getAnimations().forEach((a) => a.cancel());
        // Hidden (display: none) whenever idle, whatever the animations did.
        el.classList.remove('is-active');
        el.dataset.state = '';
        busy.current = false;
      };
      open.onfinish = cleanup;
      setTimeout(cleanup, half + 400);
    };
    setTimeout(() => {
      try {
        run();
      } finally {
        // Two frames for the new place to paint (its chunk was preloaded).
        requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(finish, 40)));
        setTimeout(finish, 700);
      }
    }, half);
  }, []);
  const node = (
    <div ref={ref} className="l-scene-fade" aria-hidden="true" data-testid="scene-fade">
      <i />
    </div>
  );
  return [node, play] as const;
}

/** Failure screen for a lazily loaded place: retry (or reload) and a way out. */
function ScreenError({
  what,
  retry,
  chunk,
  onBack,
}: {
  what: string;
  retry: () => void;
  chunk: boolean;
  onBack?: () => void;
}) {
  return (
    <ErrorState
      title={`${josa(what, '을/를')} 열지 못했어요.`}
      body={
        chunk
          ? '새 버전이 올라왔을 수 있어요. 다시 불러와도 저장된 내용은 그대로예요.'
          : '잠시 뒤 다시 시도해 주세요. 저장된 내용은 그대로예요.'
      }
      {...(chunk ? chunkRecovery() : { retryLabel: '다시 시도', onRetry: retry })}
      onBack={onBack}
      backLabel="나가기"
    />
  );
}

export { GameScreen };

type ModalName =
  | 'friends'
  | 'credits'
  | 'request'
  | 'games'
  | 'invitations'
  | 'wallet'
  | 'bank'
  | 'lender'
  | 'npc'
  | 'townDrama'
  | 'account'
  | 'menu'
  | 'chat'
  | 'settings'
  | 'farm'
  | 'bag'
  | 'shop'
  | 'mail'
  | 'status'
  // Life expansion (LIFE-B).
  | 'collection'
  | 'kitchen'
  | 'board'
  | 'communityOrders'
  | 'gatherings'
  // 낚시 FX2: 낚시조합 게시판 (lounge/FishGuild.tsx).
  | 'fishGuild'
  | 'portal'
  | 'bonds'
  | 'memories'
  | 'digest'
  | 'lifeRequest'
  | 'fete'
  // 생일 잔치: the plaza cake's 축하 방명록.
  | 'cake'
  // 내 취향: my gift likes and dislikes (lounge/FriendTastes.tsx).
  | 'tastes'
  // 성장 P1 (T): the growth journal and the blacksmith.
  | 'growth'
  | 'forge'
  // 시장 거리: residents' request board (lounge-npc-requests.ts).
  | 'npcRequests'
  // 범마을 증권 (lounge/StockPanel.tsx).
  | 'stocks'
  // 무드 (U): needs, thoughts, inspiration, 응원하기.
  | 'mood'
  // 부동산 · 가구점 counters and the shop upgrade board (샹크스 · 신형만/봉미선 · 발키리).
  | 'realty'
  | 'furniture'
  | 'tavernUp'
  // 시간 체계 P1: my bed (하루 마감 and the 결산 card).
  | 'dayEnd'
  // PC: the Esc menu and 조작 안내.
  | 'system'
  | 'help';
type Confirm = 'leaveRoom' | 'logout' | 'logoutAll' | 'reset';

const TAB_AREA: Record<Tab, Area> = {
  village: 'village',
  lounge: 'lounge',
  casino: 'casino',
  tavern: 'tavern',
  bank: 'bank',
  salon: 'salon',
  wardrobe: 'wardrobe',
  bedroom: 'home',
  bakery: 'bakery',
  coop: 'coop',
  general: 'general',
  fishmarket: 'fishmarket',
  barn: 'barn',
  orchardShop: 'orchardShop',
  smithy: 'smithy',
  clinic: 'clinic',
  broker: 'broker',
  lighthouse: 'lighthouse',
  lighthouseTop: 'lighthouseTop',
};

const VILLAGE_HINT_KEY = 'bumtadew-village-hint-v1';
/**
 * First visit only: a short "how to walk" note under the header for a few
 * seconds (after the coach marks), then never again on this device.
 */
function VillageHint({ paused }: { paused: boolean }) {
  const [show, setShow] = useState(() => {
    try {
      return localStorage.getItem(VILLAGE_HINT_KEY) === null;
    } catch {
      return false;
    }
  });
  useEffect(() => {
    if (!show || paused) return;
    try {
      localStorage.setItem(VILLAGE_HINT_KEY, 'seen');
    } catch {
      // Private mode: the hint simply shows again next time.
    }
    const timer = window.setTimeout(() => setShow(false), 6500);
    return () => window.clearTimeout(timer);
  }, [show, paused]);
  if (!show || paused) return null;
  return (
    <output className="l-world-hint">
      <WalkHints extra={[{ keys: ['map'], does: '마을 안내' }, { keys: ['help'], does: '조작 안내' }]} />
    </output>
  );
}

/** Still loading after the transition: a calm backdrop; the spinner shows only if it takes long. */
function Loading({ text }: { text: string }) {
  return (
    <div className="l-empty l-screen-loading l-scene-wait">
      <p>
        <span className="l-spinner" /> {text}
      </p>
    </div>
  );
}

/** The game I would forfeit or void by leaving the room right now. */
function activeCommitment(view: CloudRoomView): {
  kind: GameKind | null;
  invite: GameInvite | null;
} {
  const kind =
    GAME_KINDS.find((k) => view.tables?.[k]?.members.includes(view.self)) ??
    GAME_KINDS.find((k) => view.seats[k].includes(view.self)) ??
    null;
  const invite =
    view.invites.find(
      (r) => r.status === 'waiting' && r.accepted.includes(view.self),
    ) ?? null;
  return { kind, invite };
}

export default function LoungeGame() {
  // PC layer for every screen (login included): UI size, fullscreen, tooltips.
  useDisplaySettings();
  useTooltips();
  return (
    <AccountGate>
      {(account, onLogout) => (
        <AccountLounge key={account.id} account={account} onLogout={onLogout} />
      )}
    </AccountGate>
  );
}

function AccountLounge({
  account,
  onLogout,
}: {
  account: AccountProfile;
  onLogout: () => void;
}) {
  const cloudSave = useCloudSave(account),
    { save, change: setSave } = cloudSave;
  const [room] = useState(() => new CloudRoom(account)),
    view = useSyncExternalStore(room.subscribe, room.snapshot, room.snapshot),
    [settings, updateSettings] = useSettings(),
    banners = useBanners(),
    { notify, push: pushBanner, drop: dropBanner } = banners,
    // The day starts in my own room, next to the bed.
    [tab, setTab] = useState<Tab>('bedroom'),
    [roomSpawn, setRoomSpawn] = useState<'bed' | 'door'>('bed'),
    // The wardrobe opened from my room ("옷 갈아입기") returns there.
    [wardrobeFrom, setWardrobeFrom] = useState<'village' | 'bedroom' | 'salon'>('village'),
    // 성장 수첩: the skill a level-up banner opens it on.
    [growthSkill, setGrowthSkill] = useState<SkillId | undefined>(undefined),
    [growthTab, setGrowthTab] = useState<GrowthTab>('skills'),
    [modal, setModal] = useState<ModalName | null>(null),
    // Talking to a resident where they stand (hub / 시장 거리), and the notebook's first page.
    [residentTalk, setResidentTalk] = useState<NpcId | null>(null),
    /** 주민 동행: E on my companion opens the companion talk; their usual box once this names them. */
    [usualTalk, setUsualTalk] = useState<NpcId | null>(null),
    [npcBookAt, setNpcBookAt] = useState<NpcId | undefined>(undefined),
    [dramaAt, setDramaAt] = useState<DramaId>(),
    [financeMode, setFinanceMode] = useState<'bank' | 'casino' | 'rob'>('bank'),
    [financePage, setFinancePage] = useState<'bank' | 'notes' | undefined>(undefined),
    [settingsTab, setSettingsTab] = useState<SettingsTab>('graphics'),
    // 설정 / 조작 안내 opened from the Esc menu go back to it on close (Esc stack).
    [fromMenu, setFromMenu] = useState(false),
    [bondsInitial, setBondsInitial] = useState<number | undefined>(undefined),
    [confirm, setConfirm] = useState<Confirm | null>(null),
    [gameScreen, setGameScreen] = useState<GameKind | null>(null),
    // The table sheet I opened by walking up to a table (setup / join). The
    // seated sheet follows my seat instead (see tableSheet below).
    [sheet, setSheet] = useState<{ game: GameKind; call?: string[]; solo?: boolean } | null>(
      null,
    ),
    [request, setRequest] = useState<{
      kind: GameKind | null;
      preselect?: string[];
    }>({
      kind: null,
    }),
    // Offline mode keeps one position per area so the village's coordinates
    // never leak into the hall (where they could start inside a table).
    [localPos, setLocalPos] = useState<Record<'village' | InteriorArea, { x: number; y: number }>>({
      village: AREA_DEFAULTS.village,
      lounge: AREA_DEFAULTS.lounge,
      casino: AREA_DEFAULTS.casino,
      tavern: AREA_DEFAULTS.tavern,
      bank: AREA_DEFAULTS.bank,
      salon: AREA_DEFAULTS.salon,
      bakery: AREA_DEFAULTS.bakery,
      coop: AREA_DEFAULTS.coop,
      general: AREA_DEFAULTS.general,
      fishmarket: AREA_DEFAULTS.fishmarket,
      barn: AREA_DEFAULTS.barn,
      orchardShop: AREA_DEFAULTS.orchardShop,
      smithy: AREA_DEFAULTS.smithy,
      clinic: AREA_DEFAULTS.clinic,
      broker: AREA_DEFAULTS.broker,
      lighthouse: AREA_DEFAULTS.lighthouse,
      lighthouseTop: AREA_DEFAULTS.lighthouseTop,
    }),
    [visiting, setVisiting] = useState<number | null>(null),
    [mailTo, setMailTo] = useState<number | undefined>(undefined),
    [localReaction, setLocalReaction] = useState<Reaction>(),
    [villageSpawn, setVillageSpawn] = useState<VillagePoint>(),
    // WebGL failed in the hall / casino: the flat floor for this session.
    [interiorFlat, setInteriorFlat] = useState(false),
    [coach, setCoach] = useState<'room' | 'village' | null>(null);
  const [fade, playFade] = useSceneFade();
  // Life expansion (LIFE-B): panels, the hotbar and fishing.
  const [bookTab, setBookTab] = useState<BookTab>('fish'),
    [atMuseum, setAtMuseum] = useState(false),
    [mailGift, setMailGift] = useState<string | undefined>(undefined),
    [requestFrom, setRequestFrom] = useState<number | null>(null),
    [talk, setTalk] = useState<{ script: DialogScript; hearts: number } | null>(null),
    [fishing, setFishing] = useState<{ spot: Spot; phase: FishingPhase } | null>(null),
    [voyageOpen, setVoyageOpen] = useState(false),
    // 범마을 등대: the logbook window and the 바다 바라보기 moment (lounge-lighthouse.ts).
    /** The KST day the logbook opened on (null: closed). */
    [logbookDay, setLogbookDay] = useState<number | null>(null),
    [seaView, setSeaView] = useState<{ at: number; line: string; calm: boolean } | null>(null),
    [knockShut, setKnockShut] = useState(false);
  const hotbar = useHotbar();
  const villagePosition = useRef<VillagePoint | undefined>(undefined),
    // Leaving my room at the start of the day comes out of my own front door.
    enteredPlace = useRef<VillagePlace | null>(farmHomePlace(account.actor)),
    lookRef = useRef(save.looks[save.actor]),
    tabRef = useRef(tab);
  const myLook = save.looks[save.actor];
  useEffect(() => {
    lookRef.current = myLook;
    tabRef.current = tab;
  }, [myLook, tab]);
  // 성장 P2: 뒷산 / 숲 깊은 곳 / 광산 replace the village scene while I am out.
  const [townPlace, setTownPlace] = useState<TownPlace | null>(null);
  /** Set below once enter() exists; the district's shop doors call it. */
  const enterShopRef = useRef<(area: EnterArea) => void>(() => {});
  /** A shop room's counter: its town window, or the stock window at 범마을 증권. */
  const openShopCounter = (place: Exclude<TownPlace, 'signpost' | 'tavern'> | 'broker') => (place === 'broker' ? setModal('stocks') : setTownPlace(place));
  /** 우리 농장's E actions (set below once the handlers exist). */
  const farmTouchRef = useRef<(touch: FarmTouch) => void>(() => {});
  const [farmPage, setFarmPage] = useState<FarmPage>('ledger');
  /** 우리 농장 F3: the site / 공동 밭 / 공동 창고 window E opened. */
  const [siteTarget, setSiteTarget] = useState<SiteTarget | null>(null);
  const fields = useMemo(() => new FieldActions((action) => room.life(action)), [room]);
  const outdoorApi = useOutdoor({
    room,
    act: fields.run,
    tools: fields.tools,
    notify,
    fade: playFade,
    onResident: (npc) => setResidentTalk(npc),
    onRequests: () => setModal('npcRequests'),
    onCounter: (place, enter) => {
      // 가게 실내: the shop's door leads into its room (its counter opens the window there).
      if (enter) {
        enterShopRef.current(enter);
        return;
      }
      // 잡화점 and 우체국 open the shop and the mail window; the rest are counters.
      if (place === 'post') {
        setMailGift('none');
        setModal('mail');
      } else if (place === 'broker') setModal('stocks');
      else if (place === 'voyage') setVoyageOpen(true);
      else if (place === 'lighthouse') enterShopRef.current('lighthouse');
      else setTownPlace(place);
    },
    onFish: (spot) => startFishing(spot),
    onSignpost: () => setTownPlace('signpost'),
    onPortal: () => setModal('portal'),
    onFarm: (touch) => farmTouchRef.current(touch),
    onVillage: (at) => {
      setVillageSpawn(at);
      villagePosition.current = at;
      const p = villageToNetwork(at);
      if (room.snapshot().status === 'connected') void room.area('village', p.x, p.y);
    },
  });
  const { outdoorRef, tell: tellOutdoor } = outdoorApi;
  const reactionsHidden = settings.reactionsHidden;
  const setReactionsHidden = useCallback(
    (reactionsHidden: boolean) => updateSettings({ reactionsHidden }),
    [updateSettings],
  );

  // Banner buttons run whatever is current when they are pressed.
  const flowRef = useRef({
    openMail: () => {},
    enterRoom: () => {},
    openGame: (_kind: GameKind) => {},
    openInvites: () => {},
    goToTable: (_kind: GameKind) => {},
    requestTable: () => {},
  });
  // Village music, ambience and UI clicks (start after the first gesture).
  useEffect(() => loungeAudio.attach(), []);

  // 새 소식 on the 마을 게시판 (lounge-changelog.ts): a menu badge until read,
  // and one toast after connecting.
  const [newsUnseen, setNewsUnseen] = useState(() => unseenChanges(recall(WHATS_NEW_KEY)));
  useEffect(() => {
    const seen = () => setNewsUnseen(unseenChanges(recall(WHATS_NEW_KEY)));
    window.addEventListener('bumtadew:whatsnew', seen);
    return () => window.removeEventListener('bumtadew:whatsnew', seen);
  }, []);
  const newsToasted = useRef(false);
  useEffect(() => {
    if (newsToasted.current || view.status !== 'connected' || newsUnseen === 0) return;
    newsToasted.current = true;
    notify('마을 게시판에 새 소식이 있어요.', 'info');
  }, [view.status, newsUnseen, notify]);

  // New letters: a toast and a small chime (count only rises on arrival).
  const unread = view.life?.me.mailUnread ?? 0;
  const lastUnread = useRef<number | null>(null);
  useEffect(() => {
    if (lastUnread.current !== null && unread > lastUnread.current) {
      pushBanner('mail', `새 편지가 ${unread - lastUnread.current}통 왔어요.`, {
        key: 'mail',
        action: { label: '보기', run: () => flowRef.current.openMail() },
      });
      loungeAudio.chime('mail');
    }
    lastUnread.current = unread;
  }, [unread, pushBanner]);

  // Join the always-on village (or the room of an invite link) right after login.
  useEffect(() => {
    let invite: string | null = null;
    try {
      invite = new URLSearchParams(location.hash.slice(1)).get('lounge');
    } catch {}
    // Desktop app: an invite link (beomtadew://lounge/<code>) that opened it.
    invite ??= takeDesktopLaunchCode();
    room.init(lookRef.current, invite);
    const first = setTimeout(() => {
      if (recall(PASSWORD_WARNING_KEY) === account.id) {
        remember(PASSWORD_WARNING_KEY, null);
        setModal('account');
        notify(
          '비밀번호가 받은 코드와 비슷해요. 내 계정에서 비밀번호를 바꿔 주세요.',
          'error',
        );
      }
      // The first-day tutorial no longer opens by itself on every wake-up in
      // the room (friends' feedback); it stays in the menu (처음 안내 다시 보기).
    }, 1200);
    return () => {
      clearTimeout(first);
      room.dispose();
      closeAudio();
    };
  }, [room, account.id, notify]);

  // Server errors → error toast (errorSeq makes repeated messages show again,
  // but the same text is shown once per 20 s so a lost connection does not
  // flash the same red toast over and over; the header shows 연결 끊김).
  const lastErrorToast = useRef<{ text: string; at: number } | null>(null);
  const financeNotice = useRef<{ last: number | null; due: Set<string> }>({ last: null, due: new Set() });
  useEffect(() => {
    if (view.status !== 'connected' || !view.finance) return;
    const memory = financeNotice.current, latest = view.finance.logs[0];
    if (latest && memory.last !== null && latest.id > memory.last) notify(latest.text, 'info');
    if (latest) memory.last = latest.id;
    else memory.last ??= 0;
    const due = view.finance.loans.filter((l) => l.state === 'active' && l.borrower === view.self && l.dueAt <= Date.now() + view.clockOffset && !memory.due.has(l.id));
    if (due.length) {
      due.forEach((l) => memory.due.add(l.id));
      pushBanner('mail', `상환 기한이 지난 차용증이 ${due.length}개 있어요. 은행에서 남은 금액을 확인해 주세요.`, {
        key: 'finance-due', action: { label: '차용증 보기', run: () => { setFinanceMode('bank'); setFinancePage('notes'); setModal('bank'); } },
      });
    }
  }, [view.status, view.finance, view.self, view.clockOffset, notify, pushBanner]);
  useEffect(() => {
    if (!view.errorSeq || !view.error) return;
    const now = Date.now();
    if (!shouldToastError(lastErrorToast.current, view.error, now)) return;
    lastErrorToast.current = { text: view.error, at: now };
    notify(view.error, 'error');
  }, [view.errorSeq, view.error, notify]);
  // "친구가 오면 알려 드릴게요" (invite window while alone): one heads-up.
  const [watchFriends, setWatchFriends] = useState(false);
  useEffect(() => {
    if (!watchFriends) return;
    return room.subscribe(() => {
      const v = room.snapshot();
      if (v.status !== 'connected' || othersOnline(v.players, v.self) === 0) return;
      const first = v.players.find((p) => p.id !== v.self);
      setWatchFriends(false);
      playCue('invite');
      pushBanner(
        'guest',
        first
          ? `${josa(ACTORS[first.actor], '이/가')} 마을에 왔어요. 함께 놀아요!`
          : '친구가 마을에 왔어요.',
        {
          key: 'friend-arrived',
          action: { label: '게임 초대', run: () => flowRef.current.requestTable() },
        },
      );
    });
  }, [watchFriends, room, pushBanner]);
  // Back online after a drop: say so once.
  const linkState = view.link.state;
  const wasOffline = useRef(false);
  useEffect(() => {
    if (linkState === 'offline') wasOffline.current = true;
    else if (linkState === 'ok' && wasOffline.current) {
      wasOffline.current = false;
      lastErrorToast.current = null;
      notify('다시 연결됐어요.', 'success');
    }
  }, [linkState, notify]);

  // Open a game screen when a new match seats me (subscribed to the room store,
  // so state changes happen in the store callback rather than during render).
  useEffect(() => {
    const opened = new Map<GameKind, string>();
    let status = room.snapshot().status;
    const check = () => {
      const v = room.snapshot();
      if (v.status !== status) {
        status = v.status;
        if (v.status !== 'connected') setGameScreen(null);
      }
      if (v.status !== 'connected') return;
      for (const kind of GAME_KINDS) {
        const id = v[kind]?.id;
        if (id && opened.get(kind) !== id && v.seats[kind].includes(v.self)) {
          const first = opened.has(kind) || !!v[kind];
          opened.set(kind, id);
          setSheet(null);
          setModal(null);
          playCue('start');
          // The table's last seat filled: the screen moves into the table view.
          if (first) playFade(() => setGameScreen(kind));
          else setGameScreen(kind);
        }
      }
    };
    check();
    return room.subscribe(check);
  }, [room, playFade]);

  // Invite arrivals (attention) and endings (specific reasons). A table-forming
  // invite that calls me is a banner with [가기]: it walks me to the table.
  const inviteStates = useRef(new Map<string, GameInvite>());
  const previousPlayers = useRef<LoungePlayer[]>([]);
  useEffect(() => {
    for (const invite of view.invites) {
      const prev = inviteStates.current.get(invite.id);
      const involved =
        invite.from === view.self || invite.invited.includes(view.self);
      const game = GAME_INFO[invite.game].name;
      const calledNow =
        invite.status === 'waiting' &&
        invite.invited.includes(view.self) &&
        !invite.accepted.includes(view.self) &&
        !invite.declined.includes(view.self) &&
        invite.from !== view.self;
      const calledBefore =
        !!prev &&
        prev.invited.includes(view.self) &&
        !prev.accepted.includes(view.self) &&
        !prev.declined.includes(view.self);
      if (calledNow && !calledBefore && !(prev && invite.table && prev.accepted.includes(view.self))) {
        const from = nameOf(invite.from, view.players);
        const text = invite.table
          ? `${josa(from, '이/가')} ${TABLE_PLACE[TABLE_AREA[invite.game]]} ${game} 테이블로 불렀어요.`
          : invite.fill
            ? `${josa(from, '이/가')} ${game} 테이블 빈자리로 불렀어요.`
            : `${from}의 ${game} 초대가 왔어요.`;
        attention('invite', text);
        const kind = invite.game;
        pushBanner('invite', text, {
          key: 'invite-' + invite.id,
          action:
            invite.table || invite.fill
              ? { label: '가기', run: () => flowRef.current.goToTable(kind) }
              : { label: '보기', run: () => flowRef.current.openInvites() },
        });
      }
      // Answered / ended: its banner is no longer news.
      if (prev?.status === 'waiting' && !calledNow)
        dropBanner('invite-' + invite.id);
      // Someone sat down at the table I sit at.
      if (
        invite.table &&
        invite.status === 'waiting' &&
        prev &&
        invite.accepted.includes(view.self) &&
        prev.accepted.includes(view.self)
      )
        for (const id of invite.accepted)
          if (!prev.accepted.includes(id) && id !== view.self)
            pushBanner(
              'info',
              `${josa(nameOf(id, view.players), '이/가')} ${game} 테이블에 앉았어요 · ${invite.accepted.length}/${invite.required}명`,
              { key: 'table-' + invite.id },
            );
      if (invite.table) {
        // A forming table: standing up is my own choice; only its expiry is news.
        if (
          prev?.status === 'waiting' &&
          invite.status === 'expired' &&
          prev.accepted.includes(view.self)
        )
          notify(`${game} 테이블에 더 앉는 친구가 없어 자리를 정리했어요. 범은 빠지지 않았어요.`, 'info');
      } else if (
        prev?.status === 'waiting' &&
        (invite.status === 'cancelled' || invite.status === 'expired') &&
        involved
      )
        notify(
          inviteEndReason(
            prev,
            invite,
            view.players,
            previousPlayers.current,
            view.self,
          ),
          'info',
        );
      inviteStates.current.set(invite.id, invite);
    }
    const ids = new Set(view.invites.map((invite) => invite.id));
    for (const id of inviteStates.current.keys())
      if (!ids.has(id)) {
        inviteStates.current.delete(id);
        dropBanner('invite-' + id);
      }
    previousPlayers.current = view.players;
  }, [view.invites, view.players, view.self, notify, pushBanner, dropBanner]);

  // A game screen covers the shell (the village stays mounted and paused), and
  // closing it restores the shell's scroll position (e.g. in the hall).
  const inGame = !!gameScreen && view.status === 'connected';
  // 먼바다: the boat leaves with me when I am at the harbor and brings me back to the pier.
  const voyageFlow = useVoyageFlow({
    view,
    area: outdoorApi.outdoor?.area ?? null,
    busy: inGame || !!fishing || visiting !== null || view.status !== 'connected',
    toDeck: outdoorApi.toDeck,
    toPier: outdoorApi.toPier,
    notify,
  });
  useIsleFlow({ view, area: outdoorApi.outdoor?.area ?? null, busy: inGame || !!fishing || visiting !== null || view.status !== 'connected', toDeck: outdoorApi.toDeck, toPier: outdoorApi.toPier });
  // Music: the casino / hall location track (lounge-music-tracks.ts) inside and
  // at their tables, quieter at a table; the village music box elsewhere.
  // A district (lounge-music-tracks.ts AREA_SOUND) plays its own piece and
  // outdoor bed; its shop rooms hear the same piece through the wall.
  const outdoorArea = outdoorApi.outdoor?.area ?? null;
  const districtSound = !inGame && !isInteriorArea(tab) ? areaSound(outdoorArea) : null;
  // 범마을 등대 hears the harbor's piece through its walls too.
  const shopRoom = !inGame && visiting === null && (isShopArea(tab) || isLighthouseArea(tab));
  const musicPlace =
    inGame && gameScreen
      ? VENUES[TABLE_AREA[gameScreen]].music
      : visiting === null && isInteriorArea(tab)
        ? VENUES[tab].music
        : (districtSound?.music ?? null);
  const ambience = districtSound?.ambience ?? null;
  useEffect(
    () => loungeAudio.setScene({ game: inGame, place: musicPlace, ambience, indoor: shopRoom }),
    [inGame, musicPlace, ambience, shopRoom],
  );
  const appRef = useRef<HTMLElement>(null),
    shellScroll = useRef(0),
    wasInGame = useRef(inGame);
  useEffect(() => {
    appRef.current?.scrollTo({ top: 0 });
  }, [tab]);
  useLayoutEffect(() => {
    const app = appRef.current;
    if (!app || wasInGame.current === inGame) return;
    wasInGame.current = inGame;
    app.scrollTo({ top: inGame ? 0 : shellScroll.current });
  }, [inGame]);

  const me = view.players.find((p) => p.id === view.self);
  const retainedTable = GAME_KINDS.find((kind) =>
    view.tables?.[kind]?.members.includes(view.self),
  );
  const connected = view.status === 'connected';
  // Old-style invites (from older clients) still get the invitations list;
  // tables call friends with a banner and show themselves in the scene.
  const pendingInvites = connected
    ? view.invites.filter(
        (r) =>
          r.status === 'waiting' &&
          !r.table &&
          !r.fill &&
          (r.from === view.self || r.invited.includes(view.self)),
      ).length
    : 0;
  // A friend called me to a table I have not walked up to yet.
  const calledTo = connected
    ? (view.invites.find(
        (r) =>
          r.status === 'waiting' &&
          (!!r.table || !!r.fill) &&
          r.invited.includes(view.self) &&
          !r.accepted.includes(view.self) &&
          !r.declined.includes(view.self),
      ) ?? null)
    : null;
  const seat = connected ? mySeat(view) : null;
  const gatheringBlockedReason = !connected || view.link.state === 'offline'
    ? '마을에 다시 연결되면 모임 장소를 안내할게요.'
    : fishing ? '지금 하던 낚시를 마친 뒤 모임 장소로 가요.'
      : seat || inGame ? '테이블에서 일어난 뒤 모임 장소로 가요.'
        : settings.simpleGraphics ? '간편 화면에서는 모임에 적힌 장소로 직접 이동해 주세요.' : undefined;
  const { start: startGatheringGuide, cancel: cancelGatheringGuide } = useGatheringGuide({
    area: visiting !== null || tab === 'bedroom' ? 'home' : tab === 'village' ? outdoorApi.outdoor?.area ?? 'village' : tab,
    blockedReason: gatheringBlockedReason,
    paused: !!modal || !!townPlace || !!siteTarget || !!residentTalk || !!sheet,
    notify,
  });
  const guideGatheringPlace = (place: GatheringPlaceId | GuideTarget) => {
    if (gatheringBlockedReason) { notify(gatheringBlockedReason, 'info'); return; }
    setModal(null);
    setTownPlace(null);
    setSiteTarget(null);
    setResidentTalk(null);
    startGatheringGuide(place);
  };
  const travelPortal = async (to: PortalArea) => {
    cancelGatheringGuide();
    if (!(await room.action({ kind: 'portal', to }))) return false;
    // The acknowledged portal action already changed area and position on the server.
    const arrival = portalAt(to)!;
    await new Promise<void>((resolve) => playFade(() => {
      setVisiting(null);
      if (to === 'village') {
        outdoorApi.reset();
        setVillageSpawn({ ...arrival.point });
        villagePosition.current = { ...arrival.point };
      } else outdoorApi.enterAt({ area: to, spawn: { ...arrival.point } }, { tell: false });
      setTab('village');
      setModal(null);
      resolve();
    }));
    return true;
  };

  // Contract #1: tell the server where I am whenever the tab changes.
  const sendArea = useCallback(
    (next: Tab, at?: { x: number; y: number }) => {
      if (room.snapshot().status !== 'connected') return;
      if (next === 'village' && outdoorRef.current) tellOutdoor(outdoorRef.current);
      else if (next === 'village') {
        const p = villageToNetwork(villagePosition.current ?? VILLAGE_START);
        void room.area('village', p.x, p.y);
      } else if (at) void room.area(TAB_AREA[next], at.x, at.y);
      else void room.area(TAB_AREA[next]);
    },
    [room, outdoorRef, tellOutdoor],
  );
  // 주민 관계도: pairs an older client kept in this browser go to the account once.
  const tiesMigrated = useRef(false);
  const hasLife = !!view.life;
  useEffect(() => {
    if (!connected || !hasLife || tiesMigrated.current) return;
    tiesMigrated.current = true;
    void migrateNpcTiesSeen(room).then((done) => {
      if (!done) tiesMigrated.current = false;
    });
  }, [connected, hasLife, room]);
  // Also (re)send after (re)connecting, so presence matches the current screen.
  useEffect(() => {
    if (connected) sendArea(tabRef.current);
  }, [connected, view.code, sendArea]);

  const changeSave = (s: LoungeSave) => {
    setSave(s);
    if (connected && s.actor === me?.actor)
      void room.action({ kind: 'look', look: s.looks[s.actor] });
  };
  const move = useCallback(
    (x: number, y: number) => {
      if (room.snapshot().status === 'connected')
        void room.action({ kind: 'move', x, y });
      else {
        const current = tabRef.current,
          key = isInteriorArea(current) ? current : 'village';
        setLocalPos((all) => ({
          ...all,
          [key]: {
            x: Math.max(15, Math.min(85, x)),
            y: Math.max(42, Math.min(88, y)),
          },
        }));
      }
    },
    [room],
  );
  /** Puts me at a spot in the hall / casino (the 3D scene hears it at once). */
  const placeIn = useCallback(
    (p: { x: number; y: number }) => {
      move(p.x, p.y);
      window.dispatchEvent(new CustomEvent(INTERIOR_PLACE_EVENT, { detail: { x: p.x, y: p.y } }));
    },
    [move],
  );
  const enter = (
    target: VillageDestination | 'village' = 'village',
    place?: VillagePlace,
    /** Where to stand inside a hall / casino (e.g. beside a table). */
    at?: { x: number; y: number },
    then?: () => void,
  ) => {
    // 부동산 / 가구점: the door opens the shop's counter (no interior area).
    if (fishing) { notify('낚시를 마치거나 취소한 뒤 이동해 주세요.'); return; }
    if (target === 'realty' || target === 'furniture') {
      // The server sells here only at the shop's door (lounge-hub-counters.ts); a
      // click in the simple village or the 마을 안내 puts me there first.
      if (tabRef.current === 'village' && visiting === null && !outdoorRef.current) {
        const door = hubCounterDoor(target);
        if (!atHubCounter(target, { area: 'village', ...villageToNetwork(villagePosition.current ?? VILLAGE_START) })) {
          villagePosition.current = door;
          setVillageSpawn(door);
        }
        const p = villageToNetwork(villagePosition.current ?? door);
        move(p.x, p.y);
      }
      setModal(target);
      return;
    }
    const destination: Tab | 'village' = target === 'wardrobe' && place?.id === 'wardrobe' ? 'salon' : target;
    const from = visiting !== null ? 'village' : tab;
    // Walking in from the village: a step inside the door (past 나가기's reach).
    if (!at && from === 'village' && isInteriorArea(destination))
      at = interiorArrival(destination);
    // Finishing a style change returns to the stylist, not the entrance.
    if (!at && from === 'wardrobe' && destination === 'salon')
      at = { ...SALON_FRONT };
    const go = () => {
      setVisiting(null);
      setGameScreen(null);
      // Out on 뒷산 / in the mine: any door or menu brings me back first.
      const wasOut = outdoorApi.reset();
      if (wasOut && destination === 'village' && from === 'village') {
        const back = outdoorReturnPoint(wasOut.area);
        setVillageSpawn(back);
        villagePosition.current = back;
        sendArea('village');
      }
      if (place) enteredPlace.current = place;
      if (destination === 'village' && from !== 'village') {
        // 우리 농장: out of a house onto the farm, in front of its door.
        const house = enteredPlace.current?.kind === 'home' && enteredPlace.current.actor !== undefined ? farmHouse(enteredPlace.current.actor) : null;
        if (house) outdoorApi.enterAt({ area: 'farm', spawn: houseOutside(house) });
        else {
          const position = enteredPlace.current
            ? villageReturnPoint(enteredPlace.current)
            : villagePosition.current;
          setVillageSpawn(position);
          villagePosition.current = position;
        }
        enteredPlace.current = null;
      }
      if (destination === 'village' && from === 'wardrobe')
        setSave((s) => ({ ...s, visits: s.visits + 1 }));
      // Walking in from the village: at the door. Back from the wardrobe: by the bed.
      if (destination === 'bedroom')
        setRoomSpawn(from === 'wardrobe' ? 'bed' : 'door');
      if (destination === 'wardrobe')
        setWardrobeFrom(from === 'bedroom' ? 'bedroom' : from === 'salon' ? 'salon' : 'village');
      setModal(null);
      setSheet(null);
      setTab(destination);
      // A door between the village and a house, a shop or a hall (CC0 sample).
      if (destination !== from && (isInteriorArea(destination) || isInteriorArea(from))) loungeAudio.door();
      if (destination !== from || visiting !== null) sendArea(destination, at);
      else if (at) move(at.x, at.y);
      then?.();
    };
    if (destination === from) go();
    else {
      preloadTab(destination, save);
      playFade(go);
    }
  };
  /**
   * 가게 실내: into a shop's room from its door in 시장 거리 / 항구 (standing
   * just inside the door), and back out to the same door.
   */
  const enterShop = (area: EnterArea) => {
    if (fishing) {
      notify('낚시를 마치거나 취소한 뒤 이동해 주세요.');
      return;
    }
    preloadTab(area, save);
    playFade(() => {
      outdoorApi.reset();
      setVisiting(null);
      setGameScreen(null);
      setModal(null);
      setSheet(null);
      setTownPlace(null);
      setTab(area);
      sendArea(area, interiorArrival(area));
    });
  };
  useEffect(() => {
    enterShopRef.current = enterShop;
  });
  const leaveShop = (area: ShopArea) => {
    const out = shopDoorOutside(area);
    preloadTab('village', save);
    playFade(() => {
      setModal(null);
      setSheet(null);
      setTownPlace(null);
      setTab('village');
      outdoorApi.enterAt({ area: out.district, spawn: out.at });
    });
  };
  /** 범마을 등대: out of its door onto the harbor (from either floor). */
  const leaveLighthouse = () => {
    const out = lighthouseDoorOutside();
    preloadTab('village', save);
    playFade(() => {
      setModal(null);
      setSheet(null);
      setTownPlace(null);
      setLogbookDay(null);
      setSeaView(null);
      setTab('village');
      outdoorApi.enterAt({ area: out.district, spawn: out.at });
    });
  };
  /** 범마을 등대's spiral stair: to the other floor, arriving beside the stair. */
  const climb = (to: LighthouseArea) => {
    preloadTab(to, save);
    playFade(() => {
      setModal(null);
      setSheet(null);
      setLogbookDay(null);
      setSeaView(null);
      setTab(to);
      sendArea(to, stairArrival(to));
    });
  };
  const seaViewTimer = useRef(0);
  useEffect(() => () => window.clearTimeout(seaViewTimer.current), []);
  /** The lighthouse's E touches (the stair, the logbook, the lamp, the balcony rail). */
  const onLighthouse = (touch: LighthouseTouch) => {
    if (touch.kind === 'stair') return climb(touch.to);
    const now = Date.now() + view.clockOffset;
    if (touch.kind === 'logbook') return setLogbookDay(kstDay(now));
    if (touch.kind === 'lamp') return notify(lampLine(now), 'info');
    // 바다 바라보기: the camera pans over the sea with a calm line; once a day it also calms the mood a little (server-checked).
    const first = connected && !!view.life?.mood && !view.life.mood.seaView;
    setSeaView({ at: Date.now(), line: seaViewLine(kstDay(now)), calm: false });
    if (first) void room.life({ kind: 'seaView' }).then((ok) => ok && setSeaView((v) => (v ? { ...v, calm: true } : v)));
    window.clearTimeout(seaViewTimer.current);
    seaViewTimer.current = window.setTimeout(() => setSeaView(null), SEA_VIEW_MS + 400);
  };
  /** 나가기 from an interior: the wardrobe opened from my room goes back there; a shop to its street; the lighthouse to the harbor. */
  const leaveInterior = () =>
    isShopArea(tab) ? leaveShop(tab) : isLighthouseArea(tab) ? leaveLighthouse() : enter(tab === 'wardrobe' ? wardrobeFrom : 'village');
  const backTo =
    tab === 'wardrobe' && wardrobeFrom === 'bedroom'
      ? NAMES.home
      : tab === 'wardrobe' && wardrobeFrom === 'salon'
        ? '미용실'
        : isShopArea(tab)
          ? DISTRICTS[SHOP_INTERIORS[tab].district].name
          : isLighthouseArea(tab)
            ? DISTRICTS.harbor.name
            : NAMES.village;
  const moveInVillage = useCallback(
    (x: number, y: number) => {
      if (fishing) return;
      villagePosition.current = villageFromNetwork({ x, y });
      move(x, y);
    },
    [move, fishing],
  );
  const greet = async (value: ReactionId) => {
    const scope =
      visiting !== null || tab === 'bedroom'
        ? 'home'
        : isInteriorArea(tab)
          ? tab
          : tab === 'village'
            ? 'village'
            : 'lounge';
    if (connected) {
      if (!(await room.action({ kind: 'reaction', id: value, scope })))
        return false;
    } else {
      const at = Date.now();
      setLocalReaction({ id: value, scope, at, expiresAt: at + REACTION_TTL });
    }
    playCue('sticker');
    return true;
  };
  // "범타듀의 하루": fruit, friend visits and the mailbox.
  const pickFruit = async (tree: string) => {
    if (gathering.current || fishing) return;
    gathering.current = true;
    try {
    const before = room.snapshot().life?.me.bag.fruit ?? 0;
    if (await fields.run({ kind: 'pick', tree })) {
      const after = room.snapshot().life?.me.bag.fruit ?? before;
      const got = Math.max(0, after - before);
      if (!got) { notify('가방에 더 담을 공간이 없어요.'); return; }
      notify(`과일을 ${got}개 땄어요! 가방에 담았어요.`);
      loungeAudio.chime('harvest');
    }
    } finally { gathering.current = false; }
  };
  /* ---------------------------------------------------------- life expansion */
  const lifeRun = async (
    action: Parameters<typeof room.life>[0],
    done: string,
    sfx?: Parameters<typeof lifeSfx>[0],
  ) => {
    const ok = await fields.run(action);
    if (ok) {
      if (done) notify(done);
      if (sfx) lifeSfx(sfx);
    }
    return ok;
  };
  const openBook = (bookTabNext: BookTab, museum = false) => {
    setBookTab(bookTabNext);
    setAtMuseum(museum);
    setModal('collection');
  };
  // 가게 나누기 (2026-10): the old 범타듀 상점 window is now the 가게 안내 card.
  const openShop = () => setModal('shop');
  const giftItem = (item: string) => {
    setMailTo(undefined);
    setMailGift(item);
    setModal('mail');
  };
  const giftTo = (actor: number) => {
    setMailGift(undefined);
    setMailTo(actor);
    setModal('mail');
  };
  /** E at my farm: ripe crops are gathered first (VILL-2), else the selected hotbar seed / fertilizer / can acts at once. */
  const farmAct = () => {
    const life = room.snapshot().life;
    const now = Date.now() + room.snapshot().clockOffset;
    const ripe = life?.me.farm.filter((p) => p.crop && (p.readyAt ?? Infinity) <= now).length ?? 0;
    if (ripe) {
      void lifeRun({ kind: 'harvest', plot: -1 }, `${ripe}칸을 거뒀어요. 가방에 담았어요.`, 'pop').then((ok) => ok && loungeAudio.chime('harvest'));
      return;
    }
    const quick = life
      ? farmToolAction(life.me.farm, life.me, hotbar.tool, now, life.calendar?.season ?? 'spring', plantsAnySeason(life))
      : null;
    if (!quick) {
      setModal('farm');
      return;
    }
    if (quick.kind === 'water')
      void lifeRun({ kind: 'water', plot: -1 }, `${quick.n}칸에 물을 줬어요. 내일 아침까지 촉촉해요!`).then((ok) => ok && loungeAudio.chime('water'));
    else if (quick.kind === 'till')
      void lifeRun({ kind: 'till', plot: -1 }, `풀밭 ${quick.n}칸을 괭이로 갈았어요. 이제 씨앗을 심어요.`, 'hoe');
    else if (quick.kind === 'plant') {
      const crop = hotbar.tool.slice(5) as Crop;
      void lifeRun({ kind: 'plant', plot: -1, crop }, `${itemName(crop)} ${quick.n}칸을 심었어요.`).then(
        (ok) => ok && loungeAudio.chime('plant'),
      );
    } else
      void lifeRun(
        { kind: 'fertilize', plot: -1, item: hotbar.tool },
        `${quick.n}칸에 ${itemName(hotbar.tool)}를 줬어요.`,
        'pickup',
      );
  };
  /**
   * 우리 농장 F2: E on the tile of my (bigger) field I face — the same choice
   * the prompt showed (lounge-life-ui farmTileAction), on the freshest state;
   * the server works the whole tool reach. Quiet but for harvests: holding E
   * runs this tile after tile.
   */
  const tileAct = (i: number) => {
    const life = room.snapshot().life;
    if (!life) return;
    const now = Date.now() + room.snapshot().clockOffset,
      tool = hotbar.tool;
    const act = farmTileAction(life.me.farm[i], life.me, tool, now, life.calendar?.season ?? 'spring', plantsAnySeason(life));
    if (act.kind === 'harvest') {
      const before = life.me.bag.produce;
      void lifeRun({ kind: 'harvest', plot: i }, '', 'pop').then((ok) => {
        if (!ok) return;
        loungeAudio.chime('harvest');
        const after = room.snapshot().life?.me.bag.produce;
        const got = after ? Object.entries(after).reduce((n, [c, k]) => n + Math.max(0, k - (before[c as Crop] ?? 0)), 0) : 0;
        if (got) notify(`${got}개를 거뒀어요. 가방에 담았어요.`);
      });
    } else if (act.kind === 'till') void lifeRun({ kind: 'till', plot: i }, '', 'hoe');
    else if (act.kind === 'plant') void lifeRun({ kind: 'plant', plot: i, crop: tool.slice(5) as Crop }, '').then((ok) => ok && loungeAudio.chime('plant'));
    else if (act.kind === 'fertilize') void lifeRun({ kind: 'fertilize', plot: i, item: tool }, '', 'pickup');
    else if (act.kind === 'water') void lifeRun({ kind: 'water', plot: i }, '').then((ok) => ok && loungeAudio.chime('water'));
  };
  /** A click on one of my plots in the village (VILL-2): harvest, plant the held seed, water, fertilize, else the ledger. */
  const plotAct = (i: number) => {
    const life = room.snapshot().life;
    const plot = life?.me.farm[i];
    if (!life || !plot) return;
    const now = Date.now() + room.snapshot().clockOffset;
    const tool = hotbar.tool;
    if (plot.crop && (plot.readyAt ?? Infinity) <= now)
      void lifeRun({ kind: 'harvest', plot: i }, '', 'pop').then((ok) => ok && loungeAudio.chime('harvest'));
    else if (!plot.crop && tool.startsWith('seed-') && (life.me.bag.seeds[tool.slice(5) as Crop] ?? 0) > 0)
      void lifeRun({ kind: 'plant', plot: i, crop: tool.slice(5) as Crop }, '').then((ok) => ok && loungeAudio.chime('plant'));
    else if (isSoilItem(tool) && (life.me.inv?.[tool] ?? 0) > 0 && soilOpen(plot, tool, now))
      void lifeRun({ kind: 'fertilize', plot: i, item: tool }, `${itemName(tool)}를 뿌렸어요.`, 'pickup');
    else if (plot.thirsty)
      void lifeRun({ kind: 'water', plot: i }, '').then((ok) => ok && loungeAudio.chime('water'));
    else setModal('farm');
  };
  /** 친구에게 가기: from the hub a district is a gate away; outdoors the area hook fades straight there. */
  const travelTo = (area: TravelArea) => {
    if (area === 'village') {
      if (outdoorApi.outdoor) outdoorApi.travel('village');
      return;
    }
    if (outdoorApi.outdoor) outdoorApi.travel(area);
    else outdoorApi.toDistrict(area);
  };
  // The hub draws only its own spots' bobber (the harbor's belong to 항구 구역).
  const hubFishing = useMemo(() => (fishing && ((FISH_SPOTS as readonly string[]).includes(fishing.spot) || fishing.spot === 'ice') ? fishing : null), [fishing]);
  const startFishing = (spot: Spot) => {
    if (fishing) return;
    setModal(null);
    setFishing({ spot, phase: 'casting' });
  };
  /** 낚시 FX5: cut the ice hole I stand by (the server picks it from my position). */
  const drilling = useRef(false);
  const drillIce = async () => {
    if (drilling.current || fishing) return;
    drilling.current = true;
    try {
      if (await fields.run({ kind: 'iceDrill' })) {
        notify('얼음 구멍을 뚫었어요! 오늘 하루 친구들도 여기서 낚을 수 있어요.');
        lifeSfx('pickup');
      }
    } finally {
      drilling.current = false;
    }
  };
  const fishPhase = useCallback((phase: FishingPhase | null) => {
    setFishing((f) => (f && phase ? (f.phase === phase ? f : { ...f, phase }) : f));
  }, []);
  const gathering = useRef(false);
  const gather = async (spot: string, mode: 'forage' | 'bug', item: string) => {
    if (gathering.current || fishing) return;
    gathering.current = true;
    try {
    const before = room.snapshot().life?.me.inv?.[item] ?? 0;
    const ok = await fields.run({ kind: mode === 'bug' ? 'catch' : 'forage', spot });
    if (!ok) return;
    const got = Math.max(0, (room.snapshot().life?.me.inv?.[item] ?? before) - before);
    if (!got) { notify('가방에 더 담을 공간이 없어요.'); return; }
    notify(`${josa(itemName(item), '을/를')} ${got > 1 ? `${got}개 ` : ''}${mode === 'bug' ? '잡았어요' : '주웠어요'}! 가방에 담았어요.`);
    lifeSfx(mode === 'bug' ? 'catch' : 'pickup');
    } finally { gathering.current = false; }
  };
  /** 성장 P1: chop a bush/log or break a rock at the village edge. */
  const gatherNode = async (id: string, kind: NodeKind) => {
    if (gathering.current || fishing) return;
    gathering.current = true;
    try {
    const inv = () => room.snapshot().life?.me.inv ?? {};
    const before = { ...inv() };
    const ok = await fields.run({ kind: kind === 'rock' ? 'smash' : 'chop', node: id });
    if (!ok) return;
    const after = inv();
    const got = ['wood', 'stone', 'copper']
      .map((item) => [item, (after[item] ?? 0) - (before[item] ?? 0)] as const)
      .filter(([, n]) => n > 0)
      .map(([item, n]) => `${itemName(item)} ${n}`);
    if (!got.length) { notify('가방에 더 담을 공간이 없어요.'); return; }
    notify(`${NODE_INFO[kind].name}${kind === 'rock' ? '를 깼어요' : '를 베었어요'}! ${got.join(' · ')}${got.some((g) => g.startsWith('구리')) ? ' · 반짝!' : ''}`);
    lifeSfx(kind === 'rock' ? 'smash' : 'chop');
    } finally { gathering.current = false; }
  };
  const waterFriend = (actor: number) =>
    void lifeRun(
      { kind: 'waterFriend', owner: actor, plot: -1 },
      `${ACTORS[actor]}의 밭에 물을 줬어요. 추억이 쌓였어요!`,
    ).then((ok) => ok && loungeAudio.chime('water'));
  const wish = async () => {
    const before = room.snapshot().wallet.balance;
    if (await fields.run({ kind: 'wish' })) {
      const got = room.snapshot().wallet.balance - before;
      notify(`분수에 소원을 빌었어요${got > 0 ? ` · ${formatBeom(got)}이 반짝!` : ''}`);
      lifeSfx('donate');
    }
  };
  /** Talking to an offline friend's NPC (C-3): the dialog box with their lines. */
  const talkVisits = useRef(new Map<number, number>());
  const talkTo = (actor: number) => {
    const life = room.snapshot().life;
    if (!life || actor === save.actor) return;
    const now = Date.now() + room.snapshot().clockOffset;
    const visit = (talkVisits.current.get(actor) ?? 0) + 1;
    talkVisits.current.set(actor, visit);
    const tool = hotbar.tool;
    const cal = life.calendar;
    const hearts = life.me.bonds?.find((b) => b.actor === actor)?.level ?? 0;
    const script = friendDialog({
      friend: actor,
      me: save.actor,
      day: Math.floor((now + 9 * 3_600_000) / 86_400_000),
      visit,
      timeOfDay: timeOfDay(now),
      season: cal?.season ?? 'spring',
      weather: life.weather?.today ?? 'sunny',
      hearts,
      doing: fishing ? 'fish' : tool.startsWith('seed-') || tool.startsWith('fertilizer') || tool === 'can' ? 'farm' : null,
      holding: tool && ITEM_BY_ID[tool] && !tool.startsWith('fertilizer') ? itemName(tool) : null,
      news: life.digest?.lines ?? [],
      birthdayFriend: !!cal?.events.some((e) => e.kind === 'birthday' && e.actor === actor),
      birthdayMe: !!cal?.events.some((e) => e.kind === 'birthday' && e.actor === save.actor),
      fete: life.social?.fete?.active ? life.social.fete.kind : null,
      holiday: cal?.events.find((e) => e.kind === 'holiday')?.name ?? null,
      custom: life.social?.lines?.[actor] ?? [],
      talked: !!life.social?.talked?.includes(actor),
      request: !!life.me.requests?.some((r) => r.from === actor && !r.done),
    });
    setTalk({ script, hearts });
  };
  /** A second press on a selected hotbar dish eats it. */
  const eatFromSlot = (ref: string) => {
    const dish = DISH_BY_ID[ref];
    if (!dish?.buff) return;
    void lifeRun({ kind: 'eat', item: ref }, `${josa(dish.name, '을/를')} 먹었어요. 오늘은 ${BUFF_INFO[dish.buff].name}!`, 'eat');
  };
  /** 요리·만들기 happens at the kitchen counter in my room: walk there (going home first). */
  const openKitchen = () => {
    setModal(null);
    const go = () => {
      window.dispatchEvent(new CustomEvent('bumtadew:room-go', { detail: 'cook' }));
      notify('부엌 조리대로 걸어가요. 도착하면 E로 요리하고 만들어요.', 'info');
    };
    if (tabRef.current === 'bedroom' && visiting === null) go();
    else enter('bedroom', farmHomePlace(save.actor) ?? undefined, undefined, () => setTimeout(go, 900));
  };
  /**
   * 우리 농장: to `actor`'s field (just south of it, on the lane) — walking if I
   * am on the farm already, else in by its road first.
   */
  const goFarm = (actor: number) => {
    setModal(null);
    const f = farmField(actor);
    const at = f ? { x: f.x0 + f.w / 2, z: f.z0 + f.d + 0.8 } : null;
    const walk = () => at && window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: at }));
    const into = () => {
      if (outdoorRef.current?.area === 'farm') walk();
      else {
        outdoorApi.toDistrict('farm');
        setTimeout(walk, 900);
      }
    };
    if (tabRef.current === 'village' && visiting === null) into();
    else enter('village', undefined, undefined, () => setTimeout(into, 600));
  };
  const walkTo = (point: VillagePoint) => {
    setModal(null);
    const go = () => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: point }));
    if (tabRef.current === 'village' && visiting === null) go();
    else enter('village', undefined, undefined, () => setTimeout(go, 600));
  };
  const guideReturnItem = (target: ReturnBoardDestination) => {
    if (fishing || inGame) {
      notify('지금 하던 낚시나 게임을 마친 뒤 길을 안내할게요.', 'info');
      return;
    }
    const life = room.snapshot().life;
    if (!life) return;
    setModal(null);
    setTownPlace(null);
    setSiteTarget(null);
    setResidentTalk(null);
    if (target.kind === 'bed') {
      const go = () => {
        if (settings.simpleGraphics) { setModal('dayEnd'); return; }
        const navigation = returnBoardNavigation(target, room.snapshot().life ?? life, save.bedroom, Date.now() + view.clockOffset);
        if (navigation.kind !== 'bed') {
          if (navigation.kind === 'unavailable') notify(navigation.message, 'info');
          return;
        }
        window.dispatchEvent(new CustomEvent('bumtadew:room-go', { detail: navigation.point }));
        notify(`${navigation.label}으로 걸어가요. 도착하면 E로 침대를 사용해요.`, 'info');
      };
      if (tabRef.current === 'bedroom' && visiting === null) go();
      else enter('bedroom', farmHomePlace(save.actor) ?? undefined, undefined, () => setTimeout(go, 900));
      return;
    }
    const navigation = returnBoardNavigation(target, life, save.bedroom, Date.now() + view.clockOffset);
    if (navigation.kind === 'unavailable') { notify(navigation.message, 'info'); return; }
    if (navigation.kind === 'bed') return;
    if (navigation.kind === 'interior') {
      const go = () => window.dispatchEvent(new CustomEvent(INTERIOR_GO_EVENT, { detail: navigation.point }));
      if (tabRef.current === navigation.area && visiting === null) setTimeout(go, 80);
      else if (isShopArea(navigation.area)) { enterShop(navigation.area); setTimeout(go, 1_000); }
      else enter(navigation.area, undefined, undefined, () => setTimeout(go, 900));
    } else {
      const walk = () => window.dispatchEvent(new CustomEvent('bumtadew:go', { detail: navigation.point }));
      const into = () => {
        if (navigation.area === 'village') {
          if (outdoorRef.current) { outdoorApi.travel('village'); setTimeout(walk, 900); }
          else setTimeout(walk, 80);
        } else if (outdoorRef.current?.area === navigation.area) setTimeout(walk, 80);
        else { outdoorApi.toDistrict(navigation.area); setTimeout(walk, 900); }
      };
      if (tabRef.current === 'village' && visiting === null) into();
      else enter('village', undefined, undefined, () => setTimeout(into, 600));
    }
    notify(`${navigation.label} 쪽으로 길을 안내해요. 도착하면 E로 살펴보세요.`, 'info');
  };
  const openReturnItem = (target: ReturnBoardOpen) => {
    if (target.kind === 'farm') { setFarmPage(target.page); setModal('farm'); }
    else if (target.kind === 'site') { setModal(null); setSiteTarget({ kind: 'site', id: target.site }); }
    else if (target.kind === 'commonField') { setModal(null); setSiteTarget({ kind: 'common' }); }
    else if (target.kind === 'npc') { setNpcBookAt(target.npc); setModal('npc'); }
    else guideReturnItem({ kind: 'bed', actor: save.actor });
  };
  const lifeEvents = useLifeEvents({
    view,
    room,
    push: pushBanner,
    notify,
    selfActor: save.actor,
    onAchievements: () => openBook('achievements'),
    onGiftTo: giftTo,
    // 생일 잔치: walk to the plaza cake (E opens its 방명록); simple graphics opens it at once.
    onCake: () => (settings.simpleGraphics ? setModal('cake') : walkTo(BIRTHDAY_CAKE_FRONT)),
  });
  // Friends' rooms are shared: everyone in 'home' + owner sees each other.
  const visitHouse = (actor: number) => {
    if (actor === save.actor) {
      setVisiting(null);
      enter('bedroom', farmHomePlace(actor) ?? undefined);
      return;
    }
    if (view.life?.rooms?.[actor]?.access === 'closed') {
      notify(`${josa(ACTORS[actor] + '의 방', '은/는')} 지금 방문을 닫아 두었어요.`, 'info');
      return;
    }
    setModal(null);
    if (connected) void prefetchVisit(actor).catch(() => {});
    playFade(() => {
      // Out of 우리 농장 (its scene) into their room.
      outdoorApi.reset();
      setVisiting(actor);
      if (connected)
        void room
          .area('home', AREA_DEFAULTS.home.x, AREA_DEFAULTS.home.y, actor)
          .then((ok) => {
            if (!ok) leaveVisit(actor);
          });
    });
  };
  const leaveVisit = (owner = visiting) => {
    playFade(() => {
      setVisiting(null);
      // Back out through their front door on 우리 농장.
      const house = owner === null ? null : farmHouse(owner);
      if (house) outdoorApi.enterAt({ area: 'farm', spawn: houseOutside(house) });
      if (tabRef.current !== 'village') setTab('village');
      sendArea('village');
    });
  };
  // Walking up to a door: load what is behind it (chunk, art, a friend's room).
  const preloadPlace = (place: VillagePlace | null) => {
    if (!place) return;
    if (place.kind === 'home' && place.actor !== save.actor) {
      if (place.actor !== undefined && room.snapshot().status === 'connected')
        void prefetchVisit(place.actor).catch(() => {});
      return;
    }
    if (place.destination !== 'realty' && place.destination !== 'furniture') preloadTab(place.id === 'wardrobe' ? 'salon' : place.destination, save);
  };
  // Who is inside each building, for the door prompt ("회관 · 안에 2명").
  const areaCounts: Record<string, number> = {};
  if (connected)
    for (const p of view.players) {
      if (p.id === view.self) continue;
      const id = isInteriorArea(p.area)
        ? VENUES[p.area].place
        : p.area === 'wardrobe'
              ? 'wardrobe'
              : p.area === 'home'
                ? `home-${p.home ?? p.actor}`
                : null;
      if (id) areaCounts[id] = (areaCounts[id] ?? 0) + 1;
    }
  // Someone walked into my room / wrote in my guestbook: tell me.
  const roomGuests = useRef<Set<string> | null>(null);
  useEffect(() => {
    const here = view.players.filter(
      (p) => p.id !== view.self && p.area === 'home' && p.home === save.actor,
    );
    const known = roomGuests.current;
    if (known)
      for (const p of here)
        if (!known.has(p.id))
          pushBanner('guest', `${josa(ACTORS[p.actor], '이/가')} 내 방에 놀러 왔어요.`, {
            key: 'guest-' + p.id,
            action:
              tabRef.current === 'bedroom'
                ? undefined
                : { label: '가기', run: () => flowRef.current.enterRoom() },
          });
    roomGuests.current = new Set(here.map((p) => p.id));
  }, [view.players, view.self, save.actor, pushBanner]);
  const guestbookUnread = view.life?.me.guestbookUnread ?? 0;
  const lastGuestbook = useRef<number | null>(null);
  useEffect(() => {
    if (lastGuestbook.current !== null && guestbookUnread > lastGuestbook.current)
      pushBanner('guest', `방명록에 새 글이 ${guestbookUnread}개 있어요.`, {
        key: 'guestbook',
        action:
          tabRef.current === 'bedroom'
            ? undefined
            : { label: '가기', run: () => flowRef.current.enterRoom() },
      });
    lastGuestbook.current = guestbookUnread;
  }, [guestbookUnread, pushBanner]);
  // Visitors refetch my room shortly after I save a decoration change.
  const decoratedTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const roomDecorated = () => {
    if (decoratedTimer.current) clearTimeout(decoratedTimer.current);
    decoratedTimer.current = setTimeout(() => {
      if (room.snapshot().status === 'connected') void room.life({ kind: 'room' });
    }, 2500);
  };
  const openMail = (to?: number) => {
    setMailTo(to);
    setModal('mail');
  };
  // 우리 농장: E on my field works like the hub's yard did (F1 keeps the old E);
  // a friend's field is today's watering; doors go in; the yard opens its windows.
  useLayoutEffect(() => {
    farmTouchRef.current = (t) => {
      if (t.kind === 'field') farmAct();
      else if (t.kind === 'tile') tileAct(t.tile);
      else if (t.kind === 'friendField') waterFriend(t.actor);
      else if (t.kind === 'home') {
        if (t.actor === save.actor) enter('bedroom', farmHomePlace(t.actor) ?? undefined);
        else visitHouse(t.actor);
      } else if (t.kind === 'bin' || t.kind === 'board') {
        setFarmPage(t.kind === 'bin' ? 'market' : 'layout');
        setModal('farm');
      } else if (t.kind === 'mailbox') openMail();
      else if (t.kind === 'site' || t.kind === 'common' || t.kind === 'store') setSiteTarget(t);
    };
  });
  // Opens a table screen (banner [가기], retained-table button).
  const openGame = (kind: GameKind) => {
    setModal(null);
    setGameScreen(kind);
  };
  // Closing a table started in the hall/casino puts me beside that table there.
  const closeGame = () => {
    const kind = gameScreen;
    setGameScreen(null);
    const area = isInteriorArea(tab) ? tab : null;
    if (kind && area && TABLE_AREA[kind] === area) {
      const side = sceneTableSide(area, kind);
      placeIn(side);
    }
  };
  /**
   * Go to a game's table (banner [가기], the old "게임 초대" menu, 다시 초대하기):
   * into its hall / casino with the iris transition, beside the table, with
   * the table's sheet open (setup at an empty table, join at a forming one).
   */
  const goToTable = (game: GameKind, call?: string[], solo?: boolean) => {
    const area = TABLE_AREA[game];
    const side = sceneTableSide(area, game);
    const state = tableState(room.snapshot(), game);
    const kind = tableAction(state);
    setModal(null);
    const open = () => {
      if (kind === 'watch' || kind === 'resume') setGameScreen(game);
      else if (kind !== 'stand') setSheet({ game, call, ...(solo ? { solo } : {}) });
    };
    if (connected && seat && seat.game !== game) {
      // Going to another table stands me up from the one I sit at.
      void room.action({ kind: 'cancel', id: seat.id });
      notify(`${GAME_INFO[seat.game].name} 테이블에서 일어났어요.`, 'info');
    }
    if (tab === area && visiting === null) {
      setGameScreen(null);
      placeIn(side);
      open();
      return;
    }
    enter(
      area,
      VILLAGE_PLACES.find((p) => p.id === VENUES[area].place),
      side,
      open,
    );
  };
  /** Beside a table after standing up from a forming seat. */
  const standBeside = (game: GameKind) => {
    const area = TABLE_AREA[game];
    if (tabRef.current !== area) return;
    const side = sceneTableSide(area, game);
    placeIn(side);
  };
  /** The action button / E next to a table in the scene. */
  const tableAct = (game: GameKind) => {
    const state = tableState(room.snapshot(), game);
    const kind = tableAction(state);
    if (kind === 'watch' || kind === 'resume') {
      setSheet(null);
      playFade(() => {
        setModal(null);
        setGameScreen(game);
      });
    } else if (kind === 'stand') {
      if (state.invite)
        void room
          .action({ kind: 'cancel', id: state.invite.id })
          .then((ok) => ok && standBeside(game));
    } else
      setSheet((current) => ({
        game,
        call: current?.game === game ? current.call : undefined,
      }));
  };
  // Sitting at a forming table puts me on a seat around it.
  const seatIndex = seat ? seat.accepted.indexOf(view.self) : -1,
    seatGame = seat?.game ?? null,
    seatRequired = seat?.required ?? 0,
    seatId = seat?.id ?? '';
  useEffect(() => {
    if (!seatId || !seatGame || seatIndex < 0) return;
    const area = TABLE_AREA[seatGame];
    if (tabRef.current !== area) return;
    const p = sceneSeatPoint(area, seatGame, seatIndex, seatRequired);
    placeIn(p);
  }, [seatId, seatGame, seatIndex, seatRequired, placeIn]);
  useLayoutEffect(() => {
    flowRef.current = {
      openMail: () => openMail(),
      enterRoom: () => {
        if (visiting !== null) leaveVisit();
        if (tabRef.current !== 'bedroom')
          enter('bedroom', farmHomePlace(save.actor) ?? undefined);
      },
      openGame,
      openInvites: () => setModal('invitations'),
      goToTable: (kind) => goToTable(kind),
      requestTable: flowRef.current.requestTable,
    };
  });
  // The table came on screen (e.g. after the start transition): its turn
  // banner is no longer news.
  useEffect(() => {
    if (inGame && gameScreen) dropBanner('turn-' + gameScreen);
  }, [inGame, gameScreen, dropBanner]);
  // "내 차례": a banner with [가기] when the table is not on screen.
  const turnsRef = useRef(new Set<GameKind>());
  useEffect(() => {
    for (const kind of GAME_KINDS) {
      const seat = view.seats[kind].indexOf(view.self);
      const now = connected && seat >= 0 && myTurn(kind, view, seat);
      const was = turnsRef.current.has(kind);
      if (now && !was) {
        turnsRef.current.add(kind);
        if (!(inGame && gameScreen === kind)) {
          const text = `${GAME_INFO[kind].name} · 내 차례예요.`;
          attention('turn', text);
          pushBanner('turn', text, {
            key: 'turn-' + kind,
            action: { label: '가기', run: () => flowRef.current.openGame(kind) },
          });
        }
      } else if (!now && was) {
        turnsRef.current.delete(kind);
        dropBanner('turn-' + kind);
      }
    }
  });
  // The day starts in my room: one line about today's grant / new mail.
  const greeted = useRef(false);
  useEffect(() => {
    // Queued behind the first-day tutorial: its card sits where banners go.
    if (greeted.current || !connected || coach) return;
    const timer = setTimeout(() => {
      if (greeted.current) return;
      greeted.current = true;
      const v = room.snapshot();
      const daily = dailyOf(v),
        letters = v.life?.me.mailUnread ?? 0;
      const parts: string[] = [];
      if (daily?.available) parts.push(`오늘의 범 ${josa(formatBeom(daily.amount), '이/가')} 기다려요`);
      if (letters) parts.push(`새 편지 ${letters}통`);
      if (daily?.available)
        pushBanner('daily', parts.join(' · '), {
          key: 'daily',
          action: {
            label: '받기',
            run: () =>
              void room.daily().then((ok) => {
                if (ok)
                  notify(`오늘의 범 ${josa(formatBeom(daily.amount), '을/를')} 받았어요.`);
              }),
          },
        });
      else if (letters)
        pushBanner('mail', parts.join(' · ') + '이 와 있어요.', {
          key: 'mail',
          action: { label: '보기', run: () => flowRef.current.openMail() },
        });
    }, 900);
    return () => clearTimeout(timer);
  }, [connected, room, pushBanner, notify, coach]);
  // 내 취향: once per device, a gentle nudge for a friend who has not chosen yet.
  const openTastes = useCallback(() => setModal('tastes'), []);
  useTastesPrompt(view, save.actor, !connected || !!coach, pushBanner, openTastes);
  // Warm the life panels' chunks shortly after connecting, so I / K / L and
  // the first cast open without a wait.
  useEffect(() => {
    if (!connected) return;
    const timer = setTimeout(() => {
      for (const load of [
        () => import('./lounge/Inventory'),
        () => import('./lounge/Fishing'),
        () => import('./lounge/Collection'),
        () => import('./lounge/Kitchen'),
        () => import('./lounge/Bundles'),
        loadBonds,
      ])
        void load().catch(() => {});
    }, 2500);
    return () => clearTimeout(timer);
  }, [connected]);
  // PC keys (설정 → 조작, lounge-keybinds.ts) in the village, my room, the hall and the casino:
  // Esc 메뉴, F1 조작 안내, I 가방, K 도감, L 친구 사이, J 오늘의 부탁,
  // M 마을 안내(지도), B 게시판. 1–9 (핫바) and moving are the scenes' own.
  const pcKeys = useRef<{ run: (a: BindAction) => boolean }>({ run: () => false });
  useLayoutEffect(() => {
    pcKeys.current = {
      run: (a) => {
        const place = tabRef.current;
        // The wardrobe takes only the menu and the help (see below).
        if (visiting === null && place === 'wardrobe' && a !== 'menu' && a !== 'help')
          return false;
        switch (a) {
          case 'menu': {
            // Open panels on the scene (마을 안내, a place card) close first.
            const panel = new Event('bumtadew:escape', { cancelable: true });
            if (!window.dispatchEvent(panel)) return true;
            setModal('system');
            return true;
          }
          case 'help':
            setFromMenu(false);
            setModal('help');
            return true;
          case 'inventory':
            setModal('bag');
            return true;
          case 'collection':
            setAtMuseum(false);
            setModal('collection');
            return true;
          case 'bonds':
            setBondsInitial(undefined);
            setModal('bonds');
            return true;
          case 'tasks': {
            const open = view.life?.me.requests?.find((r) => !r.done);
            if (!open) notify('오늘은 남은 부탁이 없어요. 친구 사이에서 하트를 확인해 봐요.', 'info');
            setBondsInitial(open?.from);
            setModal('bonds');
            return true;
          }
          case 'map':
            // HUD 다이어트 (D2): M folds and opens the one map (hub and districts);
            // from a room it walks out and opens it.
            if (settings.simpleGraphics) return false;
            if (place === 'village' && visiting === null) toggleMinimap();
            else enter('village', undefined, undefined, () => setMinimapOpen(true));
            return true;
          case 'board':
            if (settings.simpleGraphics) setModal('board');
            else walkTo(BOARD_FRONT);
            return true;
          case 'growth':
            setGrowthSkill(undefined);
            setGrowthTab('skills');
            setModal((m) => (m === 'growth' ? null : 'growth'));
            return true;
          case 'mood':
            setModal((m) => (m === 'mood' ? null : 'mood'));
            return true;
          default:
            return false;
        }
      },
    };
  });
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if (e.defaultPrevented || e.ctrlKey || e.metaKey || e.altKey || e.repeat) return;
      // At a game table only Esc (menu) and F1 (help) apply: the menu has
      // 일어나기, and no other key reaches the table (nothing acts by accident).
      // An open dialog closes itself first (Modal handles its own Esc).
      if (document.querySelector('.l-in-game')) {
        if (document.querySelector('dialog[open], .l-coach')) return;
        const t = e.target instanceof HTMLElement ? e.target : null;
        if (t?.closest('input, textarea, select, [contenteditable]:not([contenteditable="false"])'))
          return;
        const action = boundAction(e);
        if ((action === 'menu' || action === 'help') && pcKeys.current.run(action))
          e.preventDefault();
        return;
      }
      // Coach marks and the fishing overlay keep their own keys (Esc included).
      if (document.querySelector('.l-coach, [data-testid=fishing]')) return;
      if (document.querySelector('.b3-room[data-editing]')) return;
      if (!globalKeyTarget(e)) return;
      const action = boundAction(e);
      if (!action || /^(up|down|left|right|action|hotbar\d)$/.test(action)) return;
      if (pcKeys.current.run(action)) e.preventDefault();
    };
    window.addEventListener('keydown', key);
    return () => window.removeEventListener('keydown', key);
  }, []);
  // The wardrobe has no walkable scene, so the PC keys above never reach it:
  // here Esc opens the same Esc menu as everywhere else (its 나가기 leaves)
  // and F1 the controls help. Typing in a colour field keeps its keys.
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if (e.defaultPrevented || e.ctrlKey || e.metaKey || e.altKey || e.repeat) return;
      if (
        tabRef.current !== 'wardrobe' ||
        document.querySelector('dialog[open], .l-coach')
      )
        return;
      const t = e.target as HTMLElement | null;
      if (t?.closest('input, textarea, select, [contenteditable]:not([contenteditable="false"])')) return;
      if (document.querySelector('.l-in-game, [data-testid=friend-visit]')) return;
      const action = boundAction(e);
      if ((action === 'menu' || action === 'help') && pcKeys.current.run(action))
        e.preventDefault();
    };
    window.addEventListener('keydown', key);
    return () => window.removeEventListener('keydown', key);
  }, []);
  // The Esc menu: my walk stops and the music steps back (the world goes on).
  const paused =
    modal === 'system' || (fromMenu && (modal === 'settings' || modal === 'help'));
  useEffect(() => {
    loungeAudio.setScene({ paused });
    window.dispatchEvent(new CustomEvent('bumtadew:pause', { detail: paused }));
    document.documentElement.dataset.paused = String(paused);
  }, [paused]);
  // Desktop app: an invite link (beomtadew://lounge/<code>) opened while playing.
  const deepLink = useRef((_code: string) => {});
  useLayoutEffect(() => {
    deepLink.current = (code) => {
      if (code === view.code) {
        notify('이미 그 마을에 있어요.', 'info');
        return;
      }
      if (inGame || activeCommitment(view).kind) {
        notify('게임 중이라 초대 링크를 바로 열 수 없어요. 게임을 마친 뒤 다시 열어 주세요.', 'error');
        return;
      }
      notify('초대받은 마을로 가는 중이에요…', 'info');
      void room.switchTo(code, lookRef.current);
    };
  });
  useEffect(() => onDesktopDeepLink((code) => deepLink.current(code)), []);
  useHotbarKeys(hotbar, tab === 'village' && visiting === null && !inGame && !fishing, eatFromSlot);
  // "어제 마을 소식" once on the first login of the day.
  const digestDue = lifeEvents.digestDue;
  const markDigest = useRef(lifeEvents.markDigest);
  useLayoutEffect(() => {
    markDigest.current = lifeEvents.markDigest;
  });
  useEffect(() => {
    if (!digestDue || modal || coach || !connected || inGame) return;
    const timer = setTimeout(() => {
      markDigest.current();
      setModal('digest');
    }, 1800);
    return () => clearTimeout(timer);
  }, [digestDue, modal, coach, connected, inGame]);
  // 마을 적응하기: the board and a table are only seen on this device.
  useEffect(() => {
    if (modal === 'board') markAdaptLocal('board');
  }, [modal]);
  useEffect(() => {
    if (inGame) markAdaptLocal('table');
  }, [inGame]);

  // Life loop entries for the simple / fallback village (no 3D scene).
  const simpleLife = {
    life: view.life,
    clockOffset: view.clockOffset,
    onFarm: () => setModal('farm'),
    onShop: () => setModal('shop'),
    onBag: () => setModal('bag'),
    onMail: () => openMail(),
    onPick: (tree: string) => void pickFruit(tree),
    onVisit: visitHouse,
  };
  /**
   * "게임 초대" (menu, header, play hub, 다시 초대하기): games start at a table,
   * so this picks a game and walks me to its table. Only "빈자리에 친구 초대"
   * (a short retained table I keep a seat at) still opens the invite dialog.
   */
  const requestGame = (kind: GameKind | null, preselect?: string[]) => {
    // Offline: the picker still opens (tables off with the reason, solo
    // things on); a table shortcut says why it cannot go there now.
    const off = offlineReason(view.link.state, view.status);
    if (off && kind) {
      notify(off, 'info');
      return;
    }
    if (!connected && view.link.state !== 'offline') {
      setModal('friends');
      return;
    }
    const retained = kind ? view.tables?.[kind] : undefined;
    if (
      kind &&
      retained?.members.includes(view.self) &&
      retained.members.length < retained.required
    ) {
      setRequest({ kind, preselect });
      setModal('request');
    } else if (kind) goToTable(kind, preselect);
    else {
      setRequest({ kind: null });
      setModal('request');
    }
  };
  useLayoutEffect(() => {
    flowRef.current.requestTable = () => requestGame(null);
  });
  /** "혼자 할 수 있는 것" in the invite window. */
  const goSolo = (kind: SoloKind) => {
    setModal(null);
    // 혼자 하기 at a table: walk to it with its sheet leading with 혼자 하기.
    const soloGame = SOLO_TABLE_GAME[kind as keyof typeof SOLO_TABLE_GAME];
    if (soloGame) {
      goToTable(soloGame, undefined, true);
      return;
    }
    if (kind === 'farm') goFarm(save.actor);
    else if (kind === 'fish') walkTo(POND_EDGE);
    else if (kind === 'museum') walkTo(MUSEUM_FRONT);
    else if (kind === 'requests') {
      const open = view.life?.me.requests?.find((r) => !r.done);
      setBondsInitial(open?.from);
      setModal('bonds');
    } else if (kind === 'decorate') {
      const decorate = () =>
        window.dispatchEvent(new Event('bumtadew:room-decorate'));
      if (tabRef.current === 'bedroom' && visiting === null) decorate();
      else
        enter(
          'bedroom',
          farmHomePlace(save.actor) ?? undefined,
          undefined,
          () => setTimeout(decorate, 900),
        );
    }
  };
  const openTable = (kind: GameKind) => {
    const flow = gameFlow(view, kind);
    if (flow.canOpen && (flow.ownTable || flow.ownSeat)) {
      setModal(null);
      setGameScreen(kind);
    } else goToTable(kind);
  };

  const commitment = activeCommitment(view);
  const consequences = [
    ...(commitment.kind ? [GAME_COPY[commitment.kind].leaveActive] : []),
    ...(commitment.invite
      ? [`수락한 ${GAME_INFO[commitment.invite.game].name} 초대가 취소돼요.`]
      : []),
  ];
  const guarded = (what: Confirm, run: () => void) => {
    if (consequences.length || what === 'reset') {
      if (what === 'reset') setModal(null);
      setConfirm(what);
    } else run();
  };
  const leaveRoom = async () => {
    if (!(await room.leave())) {
      notify('방에서 나가지 못했어요. 다시 시도해 주세요.', 'error');
      return false;
    }
    setModal(null);
    notify('방에서 나왔어요. 모두의 마을로 다시 들어갈 수 있어요.', 'info');
    return true;
  };
  const logout = async () => {
    try {
      if (!(await cloudSave.flush())) {
        notify(
          '저장을 마치지 못했어요. 다른 창의 변경 사항을 먼저 확인해 주세요.',
          'error',
        );
        return false;
      }
      if (!(await room.leave())) {
        notify(
          '마을에서 나가지 못했어요. 연결을 확인한 뒤 다시 시도해 주세요.',
          'error',
        );
        return false;
      }
      await accountLogout(account.id);
      onLogout();
      return true;
    } catch (e) {
      notify(friendlyError(e, '로그아웃하지 못했어요.'), 'error');
      return false;
    }
  };
  const logoutAll = async () => {
    try {
      if (!(await cloudSave.flush())) {
        notify(
          '저장을 마치지 못했어요. 다른 창의 변경 사항을 먼저 확인해 주세요.',
          'error',
        );
        return false;
      }
      await room.leave();
      await accountLogoutAll(account.id);
      onLogout();
      return true;
    } catch (e) {
      notify(friendlyError(e, '로그아웃하지 못했어요.'), 'error');
      return false;
    }
  };
  const reset = () => {
    // Only the outfit resets; staying in the room means no game is forfeited.
    const next = {
      ...accountSave(freshLounge(), account.actor),
      bedroom: save.bedroom,
    };
    setSave(next);
    if (connected)
      void room.action({ kind: 'look', look: next.looks[next.actor] });
    setModal(null);
    notify('코디를 초기화했어요.');
    return true;
  };

  const self = connected ? view.self : 'local';
  // My own figure and avatar wear the outfit saved on this device. The
  // server's echo lags a wardrobe change and an older server build may drop a
  // newer accessory (e.g. the 응원 머리띠); friends still see the server's.
  const serverPlayers = useMemo(
    () =>
      view.players.map((p) =>
        p.id === view.self && p.actor === save.actor && p.look !== myLook
          ? { ...p, look: myLook }
          : p,
      ),
    [view.players, view.self, save.actor, myLook],
  );
  const players: LoungePlayer[] = connected
    ? serverPlayers
    : [
        {
          id: 'local',
          actor: save.actor,
          look: save.looks[save.actor],
          ...localPos[isInteriorArea(tab) ? tab : 'village'],
          emote: '',
          emoteAt: 0,
          balance: 0,
          area: (isInteriorArea(tab)
            ? tab
            : tab === 'village'
              ? 'village'
              : 'lounge') as LoungePlayer['area'],
          reaction: localReaction,
        },
      ];

  // Chat follows my server-side area (contract #1): village / hall / casino.
  const myArea = (me?.area as string | undefined) ?? TAB_AREA[tab];
  const chatTitle =
    myArea === 'home'
      ? '이 방 수다'
      : chatScope(myArea as Area) === 'village'
      ? NAMES.chatVillage
      : isInteriorArea(myArea)
        ? VENUES[myArea].chat
        : NAMES.chatHall;
  // The table sheet over the hall / casino: my seat (seated) wins; otherwise
  // the table I walked up to (setup at an empty one, join at a forming one).
  const interior = isInteriorArea(tab) ? tab : null;
  // 공연 밤 (Tue/Fri 20–22 KST): 봇치 is on the tavern stage (lounge-town.ts SHOW_*); say so once per night.
  const showOn = interior === 'tavern' && !!view.life?.town?.show.on;
  const showNotified = useRef('');
  useEffect(() => {
    if (!showOn) return;
    const night = String(Math.floor(((view.life?.serverNow ?? 0) + 9 * 3_600_000) / 86_400_000));
    if (showNotified.current === night) return;
    showNotified.current = night;
    notify('공연 밤이에요. 봇치가 무대에서 기타를 쳐요.');
  }, [showOn, view.life?.serverNow, notify]);
  let tableSheet: {
    game: GameKind;
    mode: SheetMode;
    call?: string[];
    solo?: boolean;
  } | null = null;
  if (interior && !inGame && visiting === null && connected) {
    if (seat && TABLE_AREA[seat.game] === interior)
      tableSheet = { game: seat.game, mode: 'seated' };
    else if (sheet && TABLE_AREA[sheet.game] === interior) {
      const st = tableState(view, sheet.game);
      const mode: SheetMode | null =
        st.phase === 'empty'
          ? 'setup'
          : (st.phase === 'forming' && !st.seated) ||
              (st.phase === 'retained' && st.fill)
            ? 'join'
            : null;
      if (mode)
        tableSheet = { game: sheet.game, mode, call: sheet.call, solo: sheet.solo };
    }
  }
  const sheetNode = tableSheet && (
    <TableSheet
      key={tableSheet.game + ':' + tableSheet.mode}
      room={room}
      view={view}
      game={tableSheet.game}
      mode={tableSheet.mode}
      preselect={tableSheet.call}
      solo={tableSheet.solo}
      notify={notify}
      onClose={() => setSheet(null)}
      onStand={() => {
        setSheet(null);
        standBeside(tableSheet.game);
      }}
      onSat={() => {
        const game = tableSheet.game;
        // Filling a retained table's empty seat: its screen shows the ready check.
        if (tableState(room.snapshot(), game).phase === 'retained') {
          setSheet(null);
          setGameScreen(game);
        }
      }}
    />
  );
  // The hall and the casino are walkable 3D rooms like the village (the flat
  // floor stays for 간단 그래픽 and when WebGL is not available).
  const interior3d = !!interior && visiting === null && !settings.simpleGraphics && !interiorFlat;
  // 허풍 주점's props follow its finished upgrades (venueLook).
  // 낚시 FX2: 가붕's 수료 lines for the 등대 일지 (one per friend who finished).
  const guildLog = view.life?.fishGuild?.logbook;
  const guildStory = useMemo(() => guildLogbookStory({ logbook: guildLog ?? [] }), [guildLog]);
  const tavernProps = useMemo(() => venueLook(venuesFromView(view.life?.venues), 'tavern').props, [view.life?.venues]);
  // 간단 그래픽: the flat floor of the interior I am in (hall when elsewhere).
  const flatArea: InteriorArea = interior ?? 'lounge';
  const flatGames = GAME_KINDS.filter((k) => TABLE_AREA[k] === flatArea);
  return (
    <main
      ref={appRef}
      className={
        inGame
          ? 'l-app l-in-game'
          : `l-app ${
              visiting !== null
                ? // A friend's room fills the window like mine.
                  'l-immersive l-room-full l-visit-full'
                : tab === 'wardrobe'
                  ? 'l-immersive l-wardrobe-full'
                  : tab === 'village' || interior3d
                  ? 'l-immersive'
                  : // My room fills the window like the village (꾸미기 already did).
                    tab === 'bedroom'
                    ? 'l-immersive l-room-full'
                    : 'l-interior'
            }`
      }
      data-space={inGame ? 'game' : visiting === null ? tab : 'visit'}
      // 계절 UI 색 (D14): the date sign and the hotbar rail take the season's tint (app/ui/tokens.css).
      data-season={view.life?.calendar?.season}
      onScroll={
        inGame
          ? undefined
          : (e) => {
              shellScroll.current = e.currentTarget.scrollTop;
            }
      }
    >
      {inGame && gameScreen && (
        <GameScreen
          key={gameScreen + ':' + (view[gameScreen]?.id ?? 'waiting')}
          kind={gameScreen}
          room={room}
          view={view}
          onBack={closeGame}
          place={VENUES[TABLE_AREA[gameScreen]].name}
          onRequest={requestGame}
          reactionsHidden={reactionsHidden}
          onReactionsHidden={setReactionsHidden}
          notify={notify}
        />
      )}
      <WorldHeader
        tab={tab}
        save={save}
        room={room}
        view={view}
        onBrand={() =>
          visiting !== null ? leaveVisit() : tab === 'village' ? setModal('menu') : leaveInterior()
        }
        backTo={backTo}
        visiting={visiting !== null ? (ACTORS[visiting] ?? '친구') : undefined}
        onPresence={() => setModal('friends')}
        onInvite={() => requestGame(null)}
        onWallet={() => setModal('wallet')}
        onAccount={() => setModal('account')}
        onMenu={() => setModal('menu')}
        mood={
          connected && !inGame ? (
            <MoodHud life={view.life} clockOffset={view.clockOffset} onOpen={() => setModal('mood')} />
          ) : undefined
        }
      />
      <SaveStatus
        status={cloudSave.status}
        onRetry={() => void cloudSave.flush()}
      />
      {connected && !inGame && (
        // 주민 동행: the companion chip (face, effect, time left, 보내기) under the camera buttons.
        <div className="l-companion-dock">
          <NpcTalkVisits room={room} view={view} notify={notify} />
          <CompanionHud
            room={room}
            view={view}
            notify={notify}
            onTalk={() => {
              const npc = view.life?.companion?.me.out?.npc;
              if (npc) setResidentTalk(npc);
            }}
            onBank={() => {
              setFinanceMode('bank');
              setModal('bank');
            }}
          />
        </div>
      )}
      <div className="l-world-alerts">
        {(view.status === 'error' || view.lost) && (
          <aside className="l-connection-alert" role="alert">
            <span>
              <strong>마을과 연결이 끊겼어요.</strong>
              <small>{view.error || '잠시 뒤 다시 들어가 주세요.'}</small>
            </span>
            <button
              className="l-primary"
              onClick={() => void room.rejoin(myLook)}
            >
              <RotateCcw size={15} /> 다시 들어가기
            </button>
          </aside>
        )}
        {retainedTable && connected && (
          <aside
            className="l-retained-table"
            aria-label="유지 중인 게임 테이블"
          >
            <span>
              <strong>
                {GAME_INFO[retainedTable].name} 테이블에 자리가 있어요
              </strong>
              <small>둘러봐도 자리는 유지돼요.</small>
            </span>
            <button
              className="l-primary"
              onClick={() => openGame(retainedTable)}
            >
              게임으로 돌아가기 <ArrowRight size={15} />
            </button>
          </aside>
        )}
        {cloudSave.blocked && (
          <div className="l-save-alert" role="alert">
            <p>{cloudSave.blocked}</p>
            <button onClick={restartGame}>다시 시작</button>
          </div>
        )}
        {cloudSave.conflict && (
          <div className="l-save-alert" role="alert">
            <p>다른 창에서 저장 내용이 바뀌었어요. 어떤 내용을 간직할까요?</p>
            <button onClick={() => cloudSave.resolve(false)}>
              서버의 저장 불러오기
            </button>
            <button onClick={() => cloudSave.resolve(true)}>
              지금 내용으로 덮어쓰기
            </button>
          </div>
        )}
        {cloudSave.draft && (
          <div className="l-save-alert">
            <p>이 기기에 아직 저장하지 못한 코디나 방 꾸미기가 있어요.</p>
            <button onClick={cloudSave.restoreDraft}>저장 내용 복구하기</button>
            <button onClick={cloudSave.dismissDraft}>서버의 저장 유지</button>
          </div>
        )}
        {calledTo && !inGame && !(tab === TABLE_AREA[calledTo.game] && visiting === null) && (
          // Called to a table: the banner said so once; this line keeps it in view.
          <aside className="l-retained-table l-invite-pill" aria-label="친구가 부른 테이블" data-testid="called-pill">
            <span>
              <strong>
                {josa(nameOf(calledTo.from, view.players), '이/가')}{' '}
                {TABLE_PLACE[TABLE_AREA[calledTo.game]]} {GAME_INFO[calledTo.game].name} 테이블로 불렀어요
              </strong>
              <small>가면 테이블 옆에서 바로 앉을 수 있어요.</small>
            </span>
            <button className="l-primary" onClick={() => goToTable(calledTo.game)}>
              가기 <ArrowRight size={15} />
            </button>
          </aside>
        )}
        {!isInteriorArea(tab) && pendingInvites > 0 && (
          // Arrivals come as a banner; this line only keeps the status in view.
          <aside className="l-retained-table l-invite-pill" aria-label="진행 중인 초대">
            <span>
              <strong>진행 중인 초대 {pendingInvites}건</strong>
              <small>친구들의 답을 기다리고 있어요.</small>
            </span>
            <button className="l-secondary" onClick={() => setModal('invitations')}>
              보기 <ArrowRight size={15} />
            </button>
          </aside>
        )}
      </div>
      {!inGame && (tab === 'village' || tab === 'bedroom' || interior3d) && connected && view.life?.calendar && (
        <div className="l-life-hud" data-place={(tab === 'village' && visiting === null) || interior3d ? 'village' : 'interior'}>
          <CalendarChip life={view.life} clockOffset={view.clockOffset} onOpen={() => setModal('digest')} />
        </div>
      )}
      {!inGame && tab === 'village' && visiting === null && connected && !modal && !residentTalk && !fishing && (
        <FieldFeedback actions={fields} />
      )}
      {!inGame && tab === 'village' && visiting === null && !settings.simpleGraphics && connected && view.life && (
        <div className="l-village-hotbar">
          <Hotbar hotbar={hotbar} life={view.life} onUse={eatFromSlot} />
        </div>
      )}
      {!inGame && tab !== 'wardrobe' && connected && (
        // HUD 다이어트 (D2): 가방 · 우편 beside the hotbar, the same spot in every space.
        <PocketDock unread={view.life?.me.mailUnread ?? 0} onBag={() => setModal('bag')} onMail={() => openMail()} />
      )}
      {fishing && tab === 'village' && visiting === null && !inGame && (
        <Suspense fallback={null}>
        <FishingOverlay
          room={room}
          view={view}
          spot={fishing.spot}
          notify={notify}
          onClose={() => setFishing(null)}
          onPhase={fishPhase}
        />
        </Suspense>
      )}
      {lifeEvents.celebration && (
        <Celebration name={lifeEvents.celebration.name} text={lifeEvents.celebration.text} />
      )}
      {view.life?.mood && (
        <MoodNotices life={view.life} uid={view.self} notify={notify} paused={inGame || !!fishing} onOpen={() => setModal('mood')} />
      )}
      {view.life?.aqua && (
        <Suspense fallback={null}>
          <TakuNotices taku={view.life.aqua.me.taku} notify={notify} />
        </Suspense>
      )}
      {view.life?.growth && (
        <Suspense fallback={null}>
          <GrowthNotices
            life={view.life}
            uid={view.self}
            notify={notify}
            paused={inGame || !!fishing}
            onOpen={(skill) => {
              setGrowthSkill(skill);
              setGrowthTab('skills');
              setModal('growth');
            }}
          />
        </Suspense>
      )}
      {visiting !== null ? (
        <FriendVisitScreen
          room={room}
          view={view}
          save={save}
          owner={visiting}
          notify={notify}
          onBack={() => leaveVisit()}
          onChat={() => setModal('chat')}
          stickers={
            <ReactionDock
              players={players}
              self={self}
              scope="home"
              connected={connected}
              hidden={reactionsHidden}
              onHidden={setReactionsHidden}
              onSend={greet}
            />
          }
          onMail={(actor) => openMail(actor)}
        />
      ) : tab === 'village' ? (
        <section className="l-village">
          <div className="l-village-content">
            {outdoorApi.outdoor ? (
              outdoorApi.render({
                view,
                players,
                self,
                me: { actor: save.actor, look: myLook },
                paused: !!modal || !!coach || !!talk || !!residentTalk || !!townPlace || !!siteTarget || !!fishing,
                fishing: fishing?.phase ?? null,
                onChat: () => setModal('chat'),
                axeTier: view.life?.growth?.tools.find((t) => t.id === 'axe')?.tier ?? 1,
                farmTool: hotbar.tool,
              })
            ) : settings.simpleGraphics ? (
              <VillageSimple
                actor={save.actor}
                players={players}
                self={self}
                onEnter={enter}
                onChat={() => setModal('chat')}
                {...simpleLife}
              />
            ) : (
              <div className="l-village-world">
                <ScreenBoundary
                  name="village"
                  fallback={
                    <VillageSimple
                      actor={save.actor}
                      players={players}
                      self={self}
                      onEnter={enter}
                      onChat={() => setModal('chat')}
                      {...simpleLife}
                    />
                  }
                >
                  <Suspense
                    fallback={<Loading text="마을에 햇살을 들이는 중…" />}
                  >
                    <Village3D
                      save={save}
                      tools={fields.tools}
                      players={players}
                      self={self}
                      initialPosition={villageSpawn}
                      onMove={moveInVillage}
                      onEnter={enter}
                      onFriends={() => setModal('friends')}
                      onRequest={() => requestGame(null)}
                      chat={view.chat.filter(
                        (line) => !line.scope || line.scope === 'village',
                      )}
                      life={view.life}
                      clockOffset={view.clockOffset}
                      dayNight={settings.dayNight}
                      onFarm={farmAct}
                      onPlot={plotAct}
                      onShop={() => openShop()}
                      onMail={() => openMail()}
                      onPick={(tree) => void pickFruit(tree)}
                      onVisit={visitHouse}
                      areaCounts={areaCounts}
                      onNear={preloadPlace}
                      onFish={startFishing}
                      onIceDrill={() => void drillIce()}
                      onSpawn={(spot, mode, item) => void gather(spot, mode, item)}
                      onMuseum={() => openBook('museum', true)}
                      onBoard={() => setModal('board')}
                      onWaterFriend={waterFriend}
                      onWish={() => void wish()}
                      onFete={() => setModal('fete')}
                      onCake={() => setModal('cake')}
                      onForge={() => setModal('forge')}
                      onNode={(id, kind) => void gatherNode(id, kind)}
                      onGate={outdoorApi.toHill}
                      onDistrict={outdoorApi.toDistrict}
                      onSignpost={() => setTownPlace('signpost')}
                      onPortal={() => setModal('portal')}
                      onResident={setResidentTalk}
                      onTalk={talkTo}
                      tool={hotbar.tool}
                      fishing={hubFishing}
                      seasonFx={settings.seasonFx && settings.quality !== 'low'}
                    />
                  </Suspense>
                </ScreenBoundary>
                <div className="l-world-social">
                  <button
                    className="l-world-chat-button"
                    aria-label={`${NAMES.chatVillage} 열기`}
                    onClick={() => setModal('chat')}
                  >
                    <MessageCircle size={19} />
                    <span>수다</span>
                  </button>
                  <ReactionDock
                    players={players}
                    self={self}
                    scope="village"
                    connected={connected}
                    hidden={reactionsHidden}
                    onHidden={setReactionsHidden}
                    onSend={greet}
                  />
                </div>
                <VillageHint paused={!!coach || !!modal} />
                {/* 낚시 FX5: the fishing festival's live ranking. */}
                {!modal && !coach && (
                  <FishFestHud life={view.life} clockOffset={view.clockOffset} actor={view.life?.actors?.[view.self] ?? -1} onGo={walkTo} onLife={(a) => room.life(a)} />
                )}
                {!modal && !coach && !talk && !residentTalk && (
                  <FeteBanner
                    view={view}
                    onOpen={() => setModal('fete')}
                    onGo={() => walkTo(feteSpot(view.life?.flags ?? []))}
                  />
                )}
              </div>
            )}
          </div>
        </section>
      ) : tab === 'bedroom' ? (
        <ScreenBoundary
          name="bedroom"
          fallback={(retry, chunk) => (
            <ScreenError
              what={NAMES.home}
              retry={retry}
              chunk={chunk}
              onBack={() => enter('village')}
            />
          )}
        >
          <Suspense
            fallback={
              <Loading text={`${josa(NAMES.home, '을/를')} 여는 중…`} />
            }
          >
            <BedroomEditor
              key={roomSpawn}
              spawn={roomSpawn}
              onExit={() => enter('village')}
              onDress={() => enter('wardrobe')}
              onCook={() => setModal('kitchen')}
              onSleep={() => setModal('dayEnd')}
              onNearDoor={() => preloadTab('village')}
              save={save}
              onChange={setSave}
              notice={(s) => notify(s)}
              unlocks={roomUnlocks({
                unlocks: view.life?.me.unlocks,
                house: view.life?.me.house,
                styles: view.life?.me.styles,
                furniture: view.life?.me.furniture,
              })}
              presence={{
                players: connected ? view.players : [],
                self: view.self,
                chat: view.chat,
                onMove: (x, y) => {
                  if (connected) void room.action({ kind: 'move', x, y });
                },
              }}
              onDecorated={roomDecorated}
              onAccess={(access) => void room.life({ kind: 'room', access })}
              onNpcTalk={() => setModal('npc')}
              room={room}
              view={view}
              onChat={() => setModal('chat')}
              stickers={
                <ReactionDock
                  players={players}
                  self={self}
                  scope="home"
                  connected={connected}
                  hidden={reactionsHidden}
                  onHidden={setReactionsHidden}
                  onSend={greet}
                />
              }
            />
          </Suspense>
        </ScreenBoundary>
      ) : tab === 'wardrobe' ? (
        <ScreenBoundary
          name="wardrobe"
          fallback={(retry, chunk) => (
            <ScreenError
              what={NAMES.wardrobe}
              retry={retry}
              chunk={chunk}
              onBack={leaveInterior}
            />
          )}
        >
          <Suspense
            fallback={
              <Loading text={`${josa(NAMES.wardrobe, '을/를')} 여는 중…`} />
            }
          >
            <Wardrobe
              save={save}
              onChange={changeSave}
              locked
              entry={false}
              onEnter={leaveInterior}
              notice={(s) => notify(s)}
              unlocks={view.life?.me.unlocks}
            />
          </Suspense>
        </ScreenBoundary>
      ) : interior3d && interior ? (
        <section className="l-hall3d" data-testid="hall-3d">
          <ScreenBoundary
            name="interior-3d"
            fallback={(retry, chunk) => (
              <ScreenError
                what={VENUES[interior].name}
                retry={retry}
                chunk={chunk}
                onBack={leaveInterior}
              />
            )}
          >
            <Suspense fallback={<Loading text="들어가는 중…" />}>
              <Interior3D
                key={interior}
                area={interior}
                players={players}
                self={self}
                me={{ actor: save.actor, look: myLook }}
                view={view}
                chat={view.chat.filter((line) => line.scope === interior)}
                onMove={move}
                onTable={tableAct}
                onExit={leaveInterior}
                onHost={interior === 'tavern' ? () => setTownPlace('tavern') : interior === 'casino' ? () => { setFinanceMode('casino'); setModal('bank'); } : undefined}
                onLender={() => setModal('lender')}
                onBanker={() => { setFinanceMode('bank'); setFinancePage('bank'); setModal('bank'); }}
                onSalon={() => enter('wardrobe')}
                onCounter={isShopArea(interior) ? () => openShopCounter(SHOP_INTERIORS[interior].counter) : undefined}
                onLighthouse={isLighthouseArea(interior) ? onLighthouse : undefined}
                seaViewAt={seaView?.at ?? 0}
                onResident={setResidentTalk}
                onNearDoor={() => preloadTab('village')}
                seatedAt={tableSheet?.mode === 'seated' ? tableSheet.game : null}
                sheetOpen={!!tableSheet || !!modal || !!residentTalk || !!townPlace || logbookDay !== null || !!seaView}
                vip={!!view.life?.flags?.includes(VIP_FLAG)}
                props={interior === 'tavern' ? tavernProps : undefined}
                onUnavailable={() => {
                  setInteriorFlat(true);
                  notify('이 기기에서는 입체 화면을 열 수 없어 간단한 화면으로 보여 드려요.', 'info');
                }}
              />
            </Suspense>
          </ScreenBoundary>
          {sheetNode}
          {seaView && interior === 'lighthouseTop' && <SeaViewCaption line={seaView.line} calm={seaView.calm} />}
          <div className="l-world-social">
            {interior === 'casino' && <button className="l-world-chat-button" data-testid="casino-lumi-ledger" onClick={() => { setFinanceMode('casino'); setModal('bank'); }} aria-label="미쿠 장부 열기"><Glyph name="coin" size={19} /><span>미쿠 장부</span></button>}
            <button
              className="l-world-chat-button"
              aria-label={`${chatTitle} 열기`}
              onClick={() => setModal('chat')}
              data-testid="interior-chat"
            >
              <MessageCircle size={19} />
              <span>수다</span>
            </button>
            <ReactionDock
              players={players}
              self={self}
              scope={interior}
              connected={connected}
              hidden={reactionsHidden}
              onHidden={setReactionsHidden}
              onSend={greet}
            />
          </div>
        </section>
      ) : (
        <section className={'l-lounge' + (flatArea !== 'lounge' ? ` l-${flatArea}` : '')}>
          <div className="l-section-title">
            <div>
              <h1>{VENUES[flatArea].name}</h1>
              <p>
                {flatArea === 'lounge'
                  ? '고스톱 · 섯다 · 친구들과 수다'
                  : flatGames.length ? flatGames.map((k) => GAME_INFO[k].name).join(' · ') : VENUES[flatArea].tagline}
              </p>
            </div>
            {flatGames.length > 0 && <button
              className="l-primary l-new-game"
              onClick={() => requestGame(null)}
            >
              <span aria-hidden="true">＋</span>게임 초대
            </button>}
          </div>
          <div className="l-lounge-grid">
            <div className="l-room-wrap">
              <ScreenBoundary
                name="room-floor"
                fallback={(retry, chunk) => (
                  <ScreenError
                    what={VENUES[flatArea].name}
                    retry={retry}
                    chunk={chunk}
                  />
                )}
              >
                <Suspense fallback={<Loading text="들어가는 중…" />}>
                  <RoomFloor
                    players={players}
                    self={self}
                    onMove={move}
                    onTable={tableAct}
                    onLender={() => setModal('lender')}
                    onBanker={() => { setFinanceMode('bank'); setFinancePage('bank'); setModal('bank'); }}
                    onSalon={() => enter('wardrobe')}
                    onCounter={isShopArea(flatArea) ? () => openShopCounter(SHOP_INTERIORS[flatArea].counter) : undefined}
                    view={view}
                    area={flatArea}
                    seatedAt={tableSheet?.mode === 'seated' ? tableSheet.game : null}
                    sheetOpen={!!tableSheet || !!modal || !!residentTalk}
                  />
                </Suspense>
              </ScreenBoundary>
              {sheetNode}
              <ReactionDock
                players={players}
                self={self}
                scope={flatArea}
                connected={connected}
                hidden={reactionsHidden}
                onHidden={setReactionsHidden}
                onSend={greet}
              />
            </div>
            <aside className="l-lounge-sidebar">
              {isLighthouseArea(flatArea) && (
                <div className="l-play-list" data-testid="lighthouse-flat">
                  <h2>{flatArea === 'lighthouse' ? '등대지기의 방' : '등명실'}</h2>
                  {flatArea === 'lighthouse' ? (
                    <button onClick={() => { placeIn(LOGBOOK_FRONT); onLighthouse({ kind: 'logbook' }); }}>등대 일지 읽기</button>
                  ) : (
                    <>
                      <button onClick={() => { placeIn(LAMP_FRONT); onLighthouse({ kind: 'lamp' }); }}>큰 등불 살펴보기</button>
                      <button onClick={() => { placeIn(BALCONY_FRONT); onLighthouse({ kind: 'seaView' }); }}>바다 바라보기</button>
                    </>
                  )}
                  <button onClick={() => climb(flatArea === 'lighthouse' ? 'lighthouseTop' : 'lighthouse')}>
                    {flatArea === 'lighthouse' ? '나선 계단으로 꼭대기에 올라가기' : '나선 계단으로 1층에 내려가기'}
                  </button>
                  {seaView && <p className="l-muted" aria-live="polite">{seaView.line}{seaView.calm ? ' · 마음이 잔잔해졌어요' : ''}</p>}
                </div>
              )}
              {flatGames.length > 0 && <div className="l-play-list">
                <h2>오늘의 한 판</h2>
                {flatGames.map((kind) => (
                  <button key={kind} onClick={() => openTable(kind)}>
                    <span
                      className={
                        'l-game-symbol' + (flatArea === 'casino' ? ' chess' : '')
                      }
                    >
                      {kind === 'gostop' || kind === 'seotda' ? (
                        // oxlint-disable-next-line nextjs/no-img-element -- Local decorative card art.
                        <img
                          src={
                            LOUNGE_ASSETS[
                              kind === 'gostop' ? 'm03-01' : 'm01-01'
                            ]
                          }
                          alt=""
                        />
                      ) : kind === 'yacht' || kind === 'liar' || kind === 'liarsbar' ? (
                        GAME_INFO[kind].symbol
                      ) : kind === 'chess' ? (
                        '♞'
                      ) : kind === 'poker' ? (
                        '♠'
                      ) : (
                        '♣'
                      )}
                    </span>
                    <span>
                      <strong>{GAME_INFO[kind].name}</strong>
                      <small>
                        {GAME_COPY[kind].players} · {GAME_COPY[kind].tagline}
                      </small>
                    </span>
                    <ArrowUpRight size={19} />
                  </button>
                ))}
              </div>}
              <ChatPanel room={room} view={view} title={chatTitle} />
            </aside>
          </div>
          <button
            className="l-closet-invitation"
            onClick={() => enter('village')}
          >
            <Shirt size={29} />
            <span>
              <small>{NAMES.app}</small>
              <strong>다음에는 어디로 걸어갈까요?</strong>
            </span>
            <span>
              나가기
              <ArrowRight size={18} />
            </span>
          </button>
        </section>
      )}
      <footer className="l-footer">
        <span>{NAMES.app} · 여덟 친구가 사는 마을</span>
        <div>
          <button
            onClick={() => {
              setSettingsTab('graphics');
              setFromMenu(false);
              setModal('settings');
            }}
          >
            <Settings size={12} /> 설정
          </button>
          <button onClick={() => setModal('credits')}>
            <Info size={12} /> 만든 이야기
          </button>
        </div>
      </footer>
      {modal === 'chat' && (
        <Modal title={chatTitle} onClose={() => setModal(null)}>
          <ChatPanel
            room={room}
            view={view}
            title={chatTitle}
            className="l-village-chat"
          />
        </Modal>
      )}
      {modal === 'menu' && (
        <VillageMenu
          title={NAMES.app}
          onClose={() => setModal(null)}
          summary={
            <div className="l-world-menu-summary">
              <AvatarView actor={save.actor} look={save.looks[save.actor]} portrait />
              <div>
                <strong>{ACTORS[save.actor]}</strong>
                <small>
                  {account.username} · {cloudSave.status}
                </small>
              </div>
            </div>
          }
          intro={settings.simpleGraphics ? undefined : '건물이나 이름을 클릭하면 문 앞까지 걸어가요. 방향키로도 고를 수 있어요.'}
          groups={[
            {
              title: '내 마을',
              items: [
                { id: 'bag', label: '가방', glyph: 'bag', kbd: keyLabel(settings.keys.inventory), onClick: () => setModal('bag') },
                { id: 'mail', label: '우편함', glyph: 'letter', badge: unread, onClick: () => openMail() },
                { id: 'shop', label: '가게 안내', glyph: 'store', onClick: () => setModal('shop') },
                { id: 'stocks', label: '주식 · 범마을 증권', glyph: 'chart', onClick: () => setModal('stocks') },
                { id: 'bank', label: '은행 · 차용증', glyph: 'coin', onClick: () => { setFinanceMode('bank'); setFinancePage('bank'); setModal('bank'); } },
                { id: 'farm', label: '내 텃밭', glyph: 'sprout', onClick: () => setModal('farm') },
                { id: 'kitchen', label: '요리·만들기', glyph: 'pot', onClick: openKitchen },
                { id: 'book', label: '도감 · 박물관', glyph: 'book', kbd: keyLabel(settings.keys.collection), onClick: () => openBook('fish') },
                { id: 'board', label: '마을 게시판', glyph: 'board', kbd: keyLabel(settings.keys.board), badge: newsUnseen, onClick: () => walkTo(BOARD_FRONT) },
                { id: 'communityOrders', label: '친구 공동 주문서', glyph: 'checklist', onClick: () => setModal('communityOrders') },
                { id: 'gatherings', label: '친구가 여는 모임', glyph: 'people', onClick: () => setModal('gatherings') },
                { id: 'fishGuild', label: '낚시조합 의뢰', glyph: 'clipboard', onClick: () => setModal('fishGuild') },
                { id: 'growth', label: '성장 수첩', glyph: 'spark', kbd: keyLabel(settings.keys.growth), onClick: () => setModal('growth') },
                { id: 'mood', label: '기분', glyph: 'sticker', kbd: keyLabel(settings.keys.mood), onClick: () => setModal('mood') },
                { id: 'digest', label: '어제 마을 소식', glyph: 'news', onClick: () => setModal('digest') },
                { id: 'today', label: '돌아온 오늘 · 할 일', glyph: 'checklist', onClick: () => setModal('digest') },
                { id: 'memories', label: '추억 앨범', glyph: 'camera', onClick: () => setModal('memories') },
              ],
            },
            {
              title: '친구',
              items: [
                { id: 'friends', label: '마을 친구들', glyph: 'people', onClick: () => setModal('friends') },
                { id: 'bonds', label: '친구 사이', glyph: 'heart', kbd: keyLabel(settings.keys.bonds), onClick: () => setModal('bonds') },
                { id: 'tastes', label: '내 취향', glyph: 'gift', onClick: () => setModal('tastes') },
                { id: 'npc', label: '주민 수첩', glyph: 'heart', onClick: () => { setNpcBookAt(undefined); setModal('npc'); } },
                { id: 'townDrama', label: '마을 극장', glyph: 'book', onClick: () => setModal('townDrama') },
                { id: 'invite', label: '게임 초대', glyph: 'dice', onClick: () => requestGame(null) },
                { id: 'status', label: '오늘의 한마디', glyph: 'quote', onClick: () => setModal('status') },
              ],
            },
            {
              title: '설정 · 도움말',
              items: [
                {
                  id: 'settings',
                  label: '설정',
                  glyph: 'gear',
                  onClick: () => {
                    setSettingsTab('graphics');
                    setFromMenu(false);
                    setModal('settings');
                  },
                },
                {
                  id: 'help',
                  label: '조작 안내',
                  glyph: 'keyboard',
                  kbd: keyLabel(settings.keys.help),
                  onClick: () => {
                    setFromMenu(false);
                    setModal('help');
                  },
                },
                {
                  id: 'tutorial',
                  label: '처음 안내 다시 보기',
                  glyph: 'cap',
                  onClick: () => {
                    setModal(null);
                    setCoach(tab === 'bedroom' ? 'room' : 'village');
                  },
                },
                { id: 'credits', label: '만든 이야기', glyph: 'info', onClick: () => setModal('credits') },
              ],
            },
            {
              title: '계정',
              items: [
                { id: 'account', label: '내 계정', glyph: 'house', onClick: () => setModal('account') },
                { id: 'save', label: '지금 저장', glyph: 'check', onClick: () => void cloudSave.flush() },
              ],
            },
          ]}
          danger={[
            {
              id: 'reset',
              label: '코디 초기화',
              note: '모든 친구의 옷과 보관한 코디를 처음 모습으로 되돌려요. 누르면 한 번 더 확인해요.',
              onClick: () => guarded('reset', reset),
            },
          ]}
        />
      )}
      {modal === 'account' && (
        <AccountModal
          account={account}
          save={save}
          setSave={setSave}
          saveStatus={cloudSave.status}
          flush={cloudSave.flush}
          notify={notify}
          onLogout={() => guarded('logout', () => void logout())}
          onLogoutAll={() => setConfirm('logoutAll')}
          onReset={() => guarded('reset', reset)}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'friends' && (
        <FriendsModal
          room={room}
          view={view}
          look={myLook}
          onClose={() => setModal(null)}
          notify={notify}
          onLeaveRoom={() => guarded('leaveRoom', () => void leaveRoom())}
          onInvite={() => requestGame(null)}
          onRobbery={() => { setFinanceMode('rob'); setModal('bank'); }}
          onVisit={visitHouse}
          onMail={(actor) => openMail(actor)}
          selfActor={save.actor}
          onGatherings={() => setModal('gatherings')}
        />
      )}
      {modal === 'bank' && <FinancePanel key={`${financeMode}:${financePage ?? 'bank'}`} room={room} view={view} mode={financeMode} onClose={() => { setModal(null); setFinancePage(undefined); }} initial={financePage ?? 'bank'} />}
      {modal === 'lender' && <CasinoLenderPanel room={room} view={view} onClose={() => setModal(null)} />}
      {modal === 'stocks' && (
        <Suspense fallback={null}>
          <StockPanel
            room={room}
            view={view}
            notify={notify}
            onClose={() => setModal(null)}
            onTalk={() => {
              setModal(null);
              setResidentTalk('muzan');
            }}
          />
        </Suspense>
      )}
      {modal === 'npc' && <NpcRelationsPanel room={room} view={view} notify={notify} initial={npcBookAt} onClose={() => setModal(null)} />}
      {modal === 'npcRequests' && <NpcRequestBoard room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
      {outdoorApi.outdoor?.area === 'offshore' && tab === 'village' && !inGame && (
        <VoyageHud view={view} onLeave={() => void room.life({ kind: 'voyageLeave' })} />
      )}
      {outdoorApi.outdoor?.area === 'offshore' && tab === 'village' && !inGame && !fishing && <IsleHud room={room} view={view} />}
      {voyageFlow.sailing && <SailOut back={voyageFlow.sailing === 'back'} />}
      {voyageOpen && !modal && <VoyageBoard room={room} view={view} notify={notify} onClose={() => setVoyageOpen(false)} />}
      {logbookDay !== null && !modal && isLighthouseArea(tab) && (
        <LighthouseLogbook
          today={logbookDay}
          catches={view.life?.angling?.cup.standings}
          sailing={view.life?.voyage?.sailing}
          flags={view.life?.flags}
          story={guildStory}
          onClose={() => setLogbookDay(null)}
        />
      )}
      {voyageFlow.summaryOpen && !modal && !voyageOpen && !inGame && (
        <VoyageSummary room={room} view={view} notify={notify} onClose={voyageFlow.closeSummary} />
      )}
      {view.life?.voyage?.knock && !knockShut && !modal && !inGame && tab === 'village' && visiting === null && !fishing && !voyageOpen && (
        <DawnKnock
          room={room}
          view={view}
          notify={notify}
          onClose={() => setKnockShut(true)}
          onAccepted={() => {
            // The captain walks me to the boat: off to the harbor if I am not there.
            if (outdoorApi.outdoor?.area !== 'harbor') travelTo('harbor');
          }}
        />
      )}
      {townPlace && !modal && (
        <Suspense fallback={null}>
          <TownPanel
            room={room}
            view={view}
            notify={notify}
            place={townPlace}
            onClose={() => setTownPlace(null)}
            onTravel={(area) => travelTo(area)}
            onOpen={(what) => {
              setTownPlace(null);
              setModal(what);
            }}
          />
        </Suspense>
      )}
      {residentTalk && !modal && usualTalk !== residentTalk && residentTalk === view.life?.companion?.me.out?.npc && (
        <CompanionTalk
          key={`companion-${residentTalk}`}
          npc={residentTalk}
          room={room}
          view={view}
          onClose={() => setResidentTalk(null)}
          onUsual={() => setUsualTalk(residentTalk)}
        />
      )}
      {residentTalk && !modal && (usualTalk === residentTalk || residentTalk !== view.life?.companion?.me.out?.npc) && (
        <NpcTalkDialog
          key={residentTalk}
          npc={residentTalk}
          room={room}
          view={view}
          onClose={() => {
            setResidentTalk(null);
            setUsualTalk(null);
          }}
          onBook={() => {
            setNpcBookAt(residentTalk);
            setResidentTalk(null);
            setModal('npc');
          }}
          onDrama={(id) => {
            setResidentTalk(null);
            setUsualTalk(null);
            setDramaAt(id);
            setModal('townDrama');
          }}
          onBoard={view.players.find((p) => p.id === view.self)?.area === 'market' ? () => { setResidentTalk(null); setModal('npcRequests'); } : undefined}
          // 신이치's tent travels to the plaza on festival days (lounge-stage3-data.ts): 운세 from the talk.
          shop={residentTalk === 'shinichi' ? { label: '운세 보기', open: () => { setResidentTalk(null); setTownPlace('fortune'); } } : undefined}
        />
      )}
      {modal === 'wallet' && (
        <WalletModal
          room={room}
          view={view}
          username={account.username}
          notify={notify}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'games' && (
        <Modal title="게임 현황" onClose={() => setModal(null)}>
          <LoungePlayHub
            view={view}
            onOpen={openTable}
            onRequest={requestGame}
            onWaiting={() => setModal('invitations')}
          />
        </Modal>
      )}
      {modal === 'invitations' && (
        <Modal title="초대와 참가 현황" onClose={() => setModal(null)}>
          <Invitations room={room} view={view} />
          <p className="l-help-text">
            필요한 친구가 모두 수락하면 함께 게임으로 이동해요.
          </p>
          <button className="l-secondary" onClick={() => setModal('games')}>
            게임 현황 보기
          </button>
        </Modal>
      )}
      {modal === 'request' && (
        <RequestGameModal
          room={room}
          view={view}
          initial={request.kind}
          preselect={request.preselect}
          onPick={(game) => goToTable(game)}
          onSolo={goSolo}
          watching={watchFriends}
          onWatch={(on) => {
            setWatchFriends(on);
            if (on) notify('친구가 들어오면 알려 드릴게요.', 'info');
          }}
          onClose={() => setModal(null)}
          notify={notify}
        />
      )}
      {modal === 'settings' && (
        <SettingsModal
          key={settingsTab}
          initialTab={settingsTab}
          moodShare={<MoodShareToggle room={room} life={view.life} />}
          onClose={() => {
            // Back to the Esc menu it was opened from (one Esc = one layer).
            setModal(fromMenu ? 'system' : null);
            setFromMenu(false);
          }}
        />
      )}
      {modal === 'system' && (
        <SystemMenu
          onClose={() => setModal(null)}
          onSettings={() => {
            setSettingsTab('graphics');
            setFromMenu(true);
            setModal('settings');
          }}
          onHelp={() => {
            setFromMenu(true);
            setModal('help');
          }}
          table={
            inGame && gameScreen
              ? {
                  place: VENUES[TABLE_AREA[gameScreen]].name,
                  onBack: () => {
                    setModal(null);
                    closeGame();
                  },
                  onStand: () => {
                    setModal(null);
                    // GameScreen asks first (or just stops watching).
                    window.dispatchEvent(new Event('bumtadew:game-stand'));
                  },
                }
              : undefined
          }
          onFullscreen={() => void toggleFullscreen()}
          onVillageMenu={() => setModal('menu')}
          onGrowth={inGame ? undefined : () => setModal('growth')}
          onMood={inGame ? undefined : () => setModal('mood')}
          onLeaveRoom={
            inGame
              ? undefined
              : visiting !== null
                ? () => {
                    // A friend's room: 나가기 back to the village.
                    setModal(null);
                    leaveVisit();
                  }
                : isShopArea(tab)
                  ? () => {
                      // A shop's room: back out to its door in the street.
                      setModal(null);
                      leaveShop(tab);
                    }
                  : isLighthouseArea(tab)
                  ? () => {
                      // 범마을 등대 (either floor): out of its door onto the harbor.
                      setModal(null);
                      leaveLighthouse();
                    }
                  : tab === 'bedroom' || isInteriorArea(tab)
                  ? () => {
                      setModal(null);
                      enter('village');
                    }
                  : tab === 'wardrobe'
                    ? () => {
                        setModal(null);
                        leaveInterior();
                      }
                    : undefined
          }
          leaveLabel={
            tab === 'wardrobe' && visiting === null && !inGame
              ? `${josa(backTo, '으로/로')} 나가기`
              : isShopArea(tab) && visiting === null && !inGame
                ? `${josa(DISTRICTS[SHOP_INTERIORS[tab].district].name, '으로/로')} 나가기`
                : isLighthouseArea(tab) && visiting === null && !inGame
                  ? `${josa(DISTRICTS.harbor.name, '으로/로')} 나가기`
                  : undefined
          }
          onLogout={() => {
            setModal(null);
            setConfirm('logout');
          }}
          onQuit={
            isDesktopApp()
              ? () => {
                  setModal(null);
                  void cloudSave.flush().finally(() => void closeDesktopWindow());
                }
              : undefined
          }
        />
      )}
      {modal === 'help' && (
        <ControlsHelp
          onClose={() => {
            setModal(fromMenu ? 'system' : null);
            setFromMenu(false);
          }}
          onEdit={() => {
            setSettingsTab('controls');
            setModal('settings');
          }}
        />
      )}
      {modal === 'farm' && (
        <FarmModal
          room={room}
          view={view}
          notify={notify}
          onClose={() => {
            setModal(null);
            setFarmPage('ledger');
          }}
          onShop={() => setModal('shop')}
          onBag={() => setModal('bag')}
          onFriendField={goFarm}
          actor={save.actor}
          initialPage={farmPage}
        />
      )}
      <Suspense fallback={null}>
      {siteTarget && (
        <FarmSitePanel room={room} view={view} notify={notify} target={siteTarget} onClose={() => setSiteTarget(null)} />
      )}
      {modal === 'bag' && (
        <InventoryPanel
          room={room}
          view={view}
          notify={notify}
          onClose={() => setModal(null)}
          hotbar={hotbar}
          onGift={giftItem}
          onShop={() => openShop()}
        />
      )}
      {modal === 'shop' && (
        <ShopsGuide
          view={view}
          onTravel={(area) => {
            setModal(null);
            travelTo(area);
          }}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'collection' && (
        <CollectionBook
          room={room}
          view={view}
          notify={notify}
          initialTab={bookTab}
          atMuseum={atMuseum}
          onGo={() => walkTo(MUSEUM_FRONT)}
          selfActor={save.actor}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'dayEnd' && <DayEndPanel room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
      {modal === 'kitchen' && (
        <KitchenPanel room={room} view={view} notify={notify} onClose={() => setModal(null)} />
      )}
      {modal === 'board' && (
        <BundleBoard room={room} view={view} notify={notify} onClose={() => setModal(null)} onGatheringNavigate={settings.simpleGraphics ? undefined : guideGatheringPlace} />
      )}
      {modal === 'communityOrders' && <CommunityOrdersPanel room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
      {modal === 'fishGuild' && <GuildBoardModal room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
      {modal === 'gatherings' && <FriendGatheringsPanel room={room} view={view} notify={notify} onClose={() => setModal(null)} onNavigate={settings.simpleGraphics ? undefined : guideGatheringPlace} />}
      {modal === 'portal' && isPortalArea(outdoorApi.outdoor?.area ?? 'village') && <PortalPanel
        area={(outdoorApi.outdoor?.area ?? 'village') as PortalArea}
        context={{ flags: view.life?.flags, pass: view.life?.districts?.pass, regions: view.life?.growth?.regions }}
        blockedReason={!connected || view.link.state === 'offline' ? '마을에 다시 연결되면 이용할 수 있어요.' : fishing ? '낚시를 마친 뒤 이용해 주세요.' : seat || inGame ? '테이블에서 일어난 뒤 이용해 주세요.' : undefined}
        onTravel={travelPortal} onClose={() => setModal(null)} />}
      {modal === 'bonds' && (
        <FriendsLife
          room={room}
          view={view}
          notify={notify}
          selfActor={save.actor}
          initial={bondsInitial}
          onGift={giftTo}
          onVisit={visitHouse}
          onTastes={() => setModal('tastes')}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'tastes' && (
        <TastesWindow room={room} view={view} notify={notify} selfActor={save.actor} onClose={() => setModal(null)} />
      )}
      {modal === 'memories' && (
        <MemoriesAlbum view={view} selfActor={save.actor} onClose={() => setModal(null)} />
      )}
      {modal === 'townDrama' && (
        <TownDrama
          initial={dramaAt}
          record={view.life?.me.drama ?? {}}
          onSave={(chapter, choice) => room.life({ kind: 'townDrama', chapter, choice })}
          onClose={() => { setDramaAt(undefined); setModal(null); }}
        />
      )}
      {modal === 'digest' && <DigestCard view={view} onClose={() => setModal(null)}>
        <ReturnBoard life={view.life} actor={save.actor} clockOffset={view.clockOffset} onOpen={openReturnItem} onDrama={() => setModal('townDrama')} onNavigate={settings.simpleGraphics ? undefined : guideReturnItem} onTargets={() => { setGrowthTab('targets'); setGrowthSkill(undefined); setModal('growth'); }} onOrders={() => setModal('communityOrders')} onGatherings={() => setModal('gatherings')} onFishBoss={settings.simpleGraphics ? undefined : (fishSpot) => guideGatheringPlace({ fishSpot })} onFishGuild={() => setModal('fishGuild')} />
      </DigestCard>}
      {modal === 'lifeRequest' && requestFrom !== null && (
        <RequestCard room={room} view={view} notify={notify} from={requestFrom} onClose={() => setModal(null)} />
      )}
      {modal === 'cake' && <BirthdayCakePanel room={room} view={view} notify={notify} selfActor={save.actor} onClose={() => setModal(null)} />}
      {modal === 'fete' && (
        <FestivalPanel room={room} view={view} notify={notify} selfActor={save.actor} onClose={() => setModal(null)} />
      )}
      {modal === 'growth' && (
        <GrowthPanel
          room={room}
          view={view}
          notify={notify}
          simple={settings.simpleGraphics}
          initialSkill={growthSkill}
          initialTab={growthTab}
          onWalk={settings.simpleGraphics ? undefined : walkTo}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'mood' && (
        <MoodPanel
          room={room}
          view={view}
          notify={notify}
          onClose={() => setModal(null)}
          onSticker={() => void greet('cheer')}
          onTip={(tip) => {
            if (tip.action === 'invite') requestGame(null);
            else if (tip.action === 'visit') setModal('friends');
            else {
              setModal(null);
              if (tip.action === 'talk') notify('마을에서 친구에게 다가가 말을 걸어 봐요.', 'info');
              if (tip.action === 'fish') notify('물가에서 낚시하거나 숲에서 채집해 봐요.', 'info');
            }
          }}
        />
      )}
      {modal === 'forge' && (
        <ForgePanel room={room} view={view} notify={notify} onGrowth={() => setModal('growth')} onClose={() => setModal(null)} />
      )}
      {talk && !modal && (
        <FriendDialog
          script={talk.script}
          hearts={talk.hearts}
          onTalk={(choice) => {
            const first = !room.snapshot().life?.social?.talked?.includes(talk.script.friend);
            void room.life({ kind: 'npcTalk', to: talk.script.friend }).then((ok) => {
              if (ok && first) notify(`${ACTORS[talk.script.friend]}와 이야기를 나눴어요. 추억이 조금 쌓였어요.`);
            });
            void choice;
          }}
          onRequest={() => {
            const from = talk.script.friend;
            setTalk(null);
            setRequestFrom(from);
            setModal('lifeRequest');
          }}
          onClose={() => setTalk(null)}
        />
      )}
      </Suspense>
      <Suspense fallback={null}>
        {modal === 'realty' && (
          <RealtyCounter
            room={room}
            view={view}
            notify={notify}
            save={save}
            onClose={() => setModal(null)}
            onTalk={(npc) => {
              setModal(null);
              setResidentTalk(npc);
            }}
          />
        )}
        {modal === 'furniture' && <FurnitureCounter room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
        {modal === 'tavernUp' && <TavernUpgrades room={room} view={view} notify={notify} onClose={() => setModal(null)} />}
      </Suspense>
      {modal === 'mail' && (
        <MailModal
          room={room}
          view={view}
          notify={notify}
          selfActor={save.actor}
          initialTo={mailTo}
          initialGift={mailGift}
          onClose={() => {
            setMailGift(undefined);
            setModal(null);
          }}
        />
      )}
      {modal === 'status' && (
        <StatusModal
          room={room}
          view={view}
          notify={notify}
          onClose={() => setModal(null)}
        />
      )}
      {modal === 'credits' && <CreditsModal onClose={() => setModal(null)} />}
      {confirm === 'leaveRoom' && (
        <ConfirmModal
          title="방에서 나갈까요?"
          body="지금 나가면 진행 중인 게임에 이런 일이 생겨요."
          consequences={consequences}
          confirmLabel="그래도 나가기"
          busyLabel="나가는 중…"
          cancelLabel="남아 있기"
          danger
          onClose={() => setConfirm(null)}
          onConfirm={leaveRoom}
        />
      )}
      {confirm === 'logout' && (
        <ConfirmModal
          title="저장하고 로그아웃할까요?"
          body="로그아웃하면 마을에서도 나가요."
          consequences={consequences}
          confirmLabel="저장하고 로그아웃"
          busyLabel="저장 후 나가는 중…"
          cancelLabel="계속 놀기"
          danger
          onClose={() => setConfirm(null)}
          onConfirm={logout}
        />
      )}
      {confirm === 'logoutAll' && (
        <ConfirmModal
          title="모든 기기에서 로그아웃할까요?"
          body="이 기기와 다른 기기의 로그인이 모두 해제돼요. 다시 들어오려면 비밀번호가 필요해요."
          consequences={consequences}
          confirmLabel="모든 기기에서 로그아웃"
          busyLabel="로그아웃하는 중…"
          cancelLabel="취소"
          danger
          onClose={() => setConfirm(null)}
          onConfirm={logoutAll}
        />
      )}
      {confirm === 'reset' && (
        <ConfirmModal
          title="코디 초기화"
          body="내 코디와 보관한 의상이 처음 상태로 돌아가요. 범 지갑, 내 방 꾸미기, 게임 자리는 그대로예요."
          confirmLabel="코디 초기화"
          cancelLabel="계속 간직하기"
          danger
          onClose={() => setConfirm(null)}
          onConfirm={reset}
        />
      )}
      {!coach && visiting === null && !inGame && tab === 'village' && (
        // 마을 적응하기 (C-10): optional follow-up steps after the first-day tutorial.
        <AdaptChecklist room={room} view={view} notify={notify} hidden={!!modal || !!talk || !!residentTalk} />
      )}
      {coach && visiting === null && !inGame && (
        // Hands-on first day: walk → door → bag → one seed (Onboarding.tsx).
        <Onboarding
          place={tab}
          bagOpen={modal === 'bag'}
          hidden={!!modal}
          planted={(view.life?.me.farm ?? []).filter((plot) => plot.crop).length}
          onGoFarm={() => goSolo('farm')}
          onDone={() => setCoach(null)}
        />
      )}
      <Toast banners={banners} />
      {fade}
    </main>
  );
}
