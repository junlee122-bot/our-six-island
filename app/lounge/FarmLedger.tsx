'use client';
// 텃밭 장부 (VILL-2): the farm window as a wooden-bound notebook. The left
// page draws my field the way it lies on 우리 농장 (10 × 8 tiles, the house to
// the north, grass beyond the tilled block until it is expanded); the right page is the
// selected plot with the seed pouch (only seeds I own that grow now) and the
// friends whose plots need water. Keyboard: arrows pick a plot, E / Enter /
// Space tends it (grass: till it), 1–9 select a seed packet; on a stage-1
// field (24 tiles) H harvests all and W waters all (우리 농장 F2 §12-1).
import { useEffect, useMemo, useRef, useState, type KeyboardEvent, type MouseEvent } from 'react';
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import {
  CROPS,
  CROP_INFO,
  cropInSeason,
  plotStage,
  type Crop,
  type LifeAction,
  type LifeView,
} from '../lounge-life';
import { FARM_EXPAND_LEVEL, FARM_EXPAND_PRICE, itemName, nextFieldSize, type ExpandSize } from '../lounge-life-plus';
import { FIXTURE_BY_ID, fieldBlock, fieldViewRows, tileAt, tileOpen, tileRC } from '../lounge-farm-data';
import { witherAt } from '../lounge-farm';
import { SOIL_ITEMS, harvestOf, harvestText, plantsAnySeason, soilOpen as soilHelps, type Harvest, type SoilItem } from '../lounge-life-ui';
import { ITEM_BY_ID } from '../lounge-items';
import { SEASON_INFO, WEATHER_INFO } from '../lounge-calendar';
import { ACTORS } from '../lounge-roster';
import { formatBeom, josa } from '../lounge-text';
import { loungeAudio } from '../lounge-audio';
import { lifeSfx } from '../lounge-audio-life';
import { fieldActionsFor } from '../lounge-field-actions';
import { WaitText } from './ActionFeedback';
import { CropStageArt, ItemIcon, QualityStar } from './ItemIcon';
import { Glyph } from './field-glyphs';
import { ConfirmModal, Modal } from './Modal';
import type { Notify } from './Toast';
import { useServerClock } from './use-server-clock';
import { boundAction } from '../lounge-scene-keys';
import { keyLabel } from '../lounge-keybinds';
import { getSettings } from '../lounge-settings';
import './farm-fish.css';

type Plot = LifeView['me']['farm'][number];
const STAGE_NAME = ['씨앗', '새싹', '자라는 중', '수확할 때'] as const;
/** Field rows on the page, north (the house) at the top. */
const SEED_KEY = 'bumtadew-last-seed';
const FERT_NAME: Record<1 | 2 | 3, string> = { 1: '비료', 2: '고급 비료', 3: '별빛 비료' };
const QUALITY_WORD = { 0: '보통', 1: '은별', 2: '금별', 3: '별빛' } as const;
/** "3시간 뒤" / "내일 0시" style time for a future moment. */
function whenAt(at: number, now: number) {
  if (at <= now) return '곧';
  return `${duration(at - now)} 뒤`;
}

function duration(ms: number) {
  const minutes = Math.max(1, Math.ceil(ms / 60_000));
  if (minutes < 60) return `${minutes}분`;
  const h = Math.floor(minutes / 60),
    m = minutes % 60;
  return m ? `${h}시간 ${m}분` : `${h}시간`;
}
const bedName = (i: number) => `${tileRC(i).r + 1}줄 ${tileRC(i).c + 1}칸`;
function rememberSeed(crop: Crop) {
  try {
    globalThis.localStorage?.setItem(SEED_KEY, crop);
  } catch {}
}
function lastSeed(): Crop | null {
  try {
    const v = globalThis.localStorage?.getItem(SEED_KEY);
    return CROPS.includes(v as Crop) ? (v as Crop) : null;
  } catch {
    return null;
  }
}

type LedgerProps = {
  /** My actor (resident index). */
  actor: number;
  room: CloudRoom;
  view: CloudRoomView;
  notify: Notify;
  onClose: () => void;
  onShop: () => void;
  onBag?: () => void;
  /** 우리 농장: walks to a friend's field (onto the farm first). */
  onFriendField?: (actor: number) => void;
  /** 텃밭 확장: opens another page of the farm window (a fixture tile → 밭 배치). */
  onPage?: (page: 'layout' | 'works' | 'market') => void;
};
/** The ledger as its own window (older callers). */
export function FarmLedger(props: LedgerProps) {
  const name = ACTORS[props.actor] ?? '';
  return (
    <Modal title={`${name}네 텃밭 장부`} onClose={props.onClose} className="l-ledger" panel="plain" wide>
      <FarmLedgerBody {...props} />
    </Modal>
  );
}
/** The ledger pages (my yard + the selected plot); FarmModal puts it under its tabs. */
export function FarmLedgerBody({ room, view, notify, onClose, onShop, onBag, onFriendField, actor, onPage }: LedgerProps) {
  const life = view.life;
  const now = useServerClock(view.clockOffset, life?.me.farm.map((p) => p.readyAt) ?? [], 5000);
  const [pending, setPending] = useState<LifeAction | null>(null);
  const busy = !!pending;
  const waiting = (kind: LifeAction['kind'], plot: number) =>
    (pending?.kind === kind && 'plot' in pending && pending.plot === plot) || undefined;
  const busyRef = useRef(false);
  const [sel, setSel] = useState<number | null>(null);
  const [basket, setBasket] = useState<Harvest>([]);
  const [expand, setExpand] = useState(false);
  const [packet, setPacket] = useState<Crop | null>(lastSeed);
  const bookRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    // After the dialog focuses itself (its effect runs after this one).
    const id = requestAnimationFrame(() => bookRef.current?.focus({ preventScroll: true }));
    return () => cancelAnimationFrame(id);
  }, []);
  const run = async (action: LifeAction, done: string, chime?: 'plant' | 'water' | 'harvest') => {
    if (busyRef.current) return false;
    busyRef.current = true;
    setPending(action);
    try {
      const ok = await fieldActionsFor(room).panel(action);
      if (ok) {
        if (done) notify(done);
        if (chime) loungeAudio.chime(chime);
      }
      return ok;
    } finally {
      busyRef.current = false;
      setPending(null);
    }
  };

  const farm: readonly Plot[] = life?.me.farm ?? [];
  const size = life?.me.plots ?? 24;
  const open = (i: number) => tileOpen(size, i);
  const nextSize = nextFieldSize(size) ?? 0;
  const pageRows = fieldViewRows(size);
  const season = life?.calendar?.season ?? 'spring';
  // 온실지기: off-season seeds plant too (same rule as the server and E; greenhouses are their own panel).
  const anySeason = plantsAnySeason(life);
  // F5: in winter the 서리 덮개's quarter takes any seed (the server checks the tile).
  const frostOpen = season === 'winter' && farm.some((p) => p.frost);
  const plantable = (c: Crop) => anySeason || frostOpen || cropInSeason(c, season);
  const seeds = life?.me.bag.seeds;
  const pouch = CROPS.filter((c) => (seeds?.[c] ?? 0) > 0 && plantable(c));
  const offSeason = CROPS.filter((c) => (seeds?.[c] ?? 0) > 0 && !plantable(c));
  const chosen = packet && pouch.includes(packet) ? packet : (pouch[0] ?? null);
  /** The season ends before this crop could ripen even when watered (it would wither). */
  const sheltered = anySeason;
  const withersSoon = (crop: Crop) => {
    const w = witherAt({ crop, plantedAt: now }, sheltered);
    return w !== null && w < now + CROP_INFO[crop].growMs;
  };
  const stageOf = (p: Plot) => (p.crop ? plotStage(p, now) : 0);
  /** F2: a stage-1 field (24 tiles) is still tended all at once; a bigger one tile by tile. */
  const whole = size === 24;
  const ready = farm.filter((p) => p.crop && stageOf(p) === 3).length;
  const grassOf = (p: Plot, i: number) => open(i) && !p.t && !p.crop && !p.dead && !p.fixture;
  const empty = farm.filter((p, i) => !p.crop && open(i) && !p.fixture && !grassOf(p, i) && p.trellis === undefined).length;
  const grass = farm.filter(grassOf).length;
  const thirstyOf = (p: Plot) => !!p.crop && stageOf(p) < 3 && p.wateredAt === null && !p.rained;
  const thirsty = farm.filter(thirstyOf).length;
  const farmLv = life?.growth?.skills.find((s) => s.id === 'farm')?.level ?? 1;
  const needLv = nextSize ? FARM_EXPAND_LEVEL[nextSize as ExpandSize] : 0;
  const inv = life?.me.inv ?? {};
  /** Growing plots a soil item would still help (quality levels 1–3, 성장 촉진제, 보습 흙; lounge-life-ui soilOpen). */
  const soilOpen = (p: Plot, item: SoilItem) => soilHelps(p, item, now);
  const fertOf = (item: SoilItem) => farm.filter((p) => soilOpen(p, item)).length;
  const nextBlock = fieldBlock(nextSize);
  // Default selection: something to do first (ripe, then empty, then thirsty).
  const current =
    sel !== null && open(sel)
      ? sel
      : Math.max(
          0,
          [farm.findIndex((p) => p.crop && stageOf(p) === 3), farm.findIndex((p, i) => !p.crop && open(i)), farm.findIndex(thirstyOf)].find((i) => i >= 0) ?? 0,
        );
  const plot = farm[current];
  /** F2: vines only under a 덩굴 시렁, and nothing else there. */
  const fitsOn = (p: Plot | undefined, c: Crop) => !!CROP_INFO[c].vine === (p?.trellis !== undefined);
  const sown = chosen && fitsOn(plot, chosen) ? chosen : (pouch.find((c) => fitsOn(plot, c)) ?? null);

  const fixtures = life?.farmx?.fixtures ?? [];
  const improved = life?.farmx?.improved ?? [];
  const fixtureAt = (i: number) => fixtures.find((f) => f.tile === i) ?? null;
  const friends = useMemo(() => {
    if (!life) return [];
    const me = life.actors ? Object.entries(life.actors) : [];
    return me
      .filter(([, a]) => a !== actor)
      .map(([uid, actor]) => {
        const plots = life.housesPlotsPublic?.[uid] ?? [];
        return {
          actor,
          need: plots.filter((p) => p.needsWater).length,
          growing: plots.filter((p) => p.crop).length,
          done: !!life.me.waterFriend?.includes(actor),
          ripe: plots.filter((p) => p.crop && p.stage === 3).length,
          helped: !!life.farmx?.helped.includes(actor),
        };
      })
      .filter((f) => f.need > 0 || f.done || (f.ripe > 0 && !f.helped))
      .sort((a, b) => Number(a.done) - Number(b.done) || b.need - a.need);
  }, [life, actor]);

  if (!life) return <p className="l-ledger-empty">마을에 연결되면 장부를 펼칠 수 있어요.</p>;

  const harvest = async (i: number) => {
    const before = room.snapshot().life;
    if (await run({ kind: 'harvest', plot: i }, '', 'harvest')) {
      const after = room.snapshot().life;
      const got = harvestOf(before, after);
      setBasket(got);
      if (got.length) notify(`${harvestText(got)}을 바구니에 담았어요.`);
      lifeSfx(got.some((g) => g.quality >= 2) ? 'sparkle' : 'pop');
      // Keep the next ripe plot selected; holding a key must not accidentally
      // plant a new seed into the freshly emptied plot.
      const next = after?.me.farm.findIndex((p) => p.crop && (p.readyAt ?? Infinity) <= Date.now() + room.snapshot().clockOffset) ?? -1;
      if (next >= 0) setSel(next);
    }
  };
  const harvestAll = () => harvest(-1);
  const till = (i: number) => void run({ kind: 'till', plot: i }, `${bedName(i)}을 괭이로 갈았어요.`, 'plant');
  const harvestOne = (i: number) => harvest(i);
  const plantOne = (i: number, crop: Crop) => {
    setPacket(crop);
    rememberSeed(crop);
    void run({ kind: 'plant', plot: i, crop }, `${bedName(i)}에 ${josa(CROP_INFO[crop].name, '을/를')} 심었어요.`, 'plant');
  };
  /** F5: an improved seed from the 품종 개량소 on this tile (and its reach). */
  const plantImproved = (i: number, crop: Crop) =>
    void run({ kind: 'plant', plot: i, crop, improved: true }, `${bedName(i)}에 개량 ${josa(CROP_INFO[crop].name, '을/를')} 심었어요.`, 'plant');
  const plantAll = (crop: Crop) => {
    const n = Math.min(empty, seeds?.[crop] ?? 0);
    rememberSeed(crop);
    void run({ kind: 'plant', plot: -1, crop }, `${CROP_INFO[crop].name} ${n}칸을 심었어요.`, 'plant');
  };
  const waterAll = () => void run({ kind: 'water', plot: -1 }, `목마른 ${thirsty}칸에 물을 줬어요.`, 'water');
  const onFertilize = (event: MouseEvent<HTMLButtonElement>) => {
    const item = event.currentTarget.dataset.item;
    if (!item || !(SOIL_ITEMS as readonly string[]).includes(item)) return;
    void run({ kind: 'fertilize', plot: current, item }, `${bedName(current)}에 ${ITEM_BY_ID[item].name}를 뿌렸어요.`, 'plant');
  };
  /** The one thing E does for the selected plot. */
  const primary = (i: number) => {
    const p = farm[i];
    if (!p) return;
    if (fixtureAt(i)) {
      onPage?.('layout');
      return;
    }
    if (grassOf(p, i)) {
      till(i);
      return;
    }
    if (!p.crop) {
      const c = chosen && fitsOn(p, chosen) ? chosen : pouch.find((k) => fitsOn(p, k));
      if (c) plantOne(i, c);
      return;
    }
    const st = stageOf(p);
    if (st === 3) void harvestOne(i);
    else if (thirstyOf(p)) void run({ kind: 'water', plot: i }, `${bedName(i)}에 물을 줬어요.`, 'water');
  };
  const move = (dx: number, dy: number) => {
    const b = fieldBlock(size),
      { r, c } = tileRC(current);
    const next = tileAt((r + dy + b.rows) % b.rows, Math.max(0, Math.min(b.cols - 1, c + dx)));
    if (next !== null && open(next)) setSel(next);
  };
  const onKey = (e: KeyboardEvent<HTMLDivElement>) => {
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    const target = e.target as HTMLElement;
    if (e.repeat && !e.key.startsWith('Arrow')) { e.preventDefault(); return; }
    if (target !== e.currentTarget && target.tagName === 'BUTTON' && (e.key === 'Enter' || e.key === ' ')) return;
    const k = e.key.toLowerCase();
    let handled = true;
    if (e.key === 'ArrowLeft') move(-1, 0);
    else if (e.key === 'ArrowRight') move(1, 0);
    else if (e.key === 'ArrowUp') move(0, -1);
    else if (e.key === 'ArrowDown') move(0, 1);
    else if (boundAction(e.nativeEvent) === 'action' || e.key === 'Enter' || e.key === ' ') primary(current);
    else if (k === 'h' && ready && whole) void harvestAll();
    else if (k === 'w' && thirsty && whole) waterAll();
    else if (/^[1-9]$/.test(e.key) && pouch[Number(e.key) - 1]) {
      const crop = pouch[Number(e.key) - 1];
      setPacket(crop);
      rememberSeed(crop);
    } else handled = false;
    if (handled) {
      e.preventDefault();
      e.stopPropagation();
    }
  };

  const actKey = keyLabel(getSettings().keys.action);
  const weather = life.weather?.today;
  const st = plot ? stageOf(plot) : 0;
  const readyAt = plot?.readyAt ?? 0;
  const regrow = plot?.crop ? CROP_INFO[plot.crop].regrow : undefined;
  return (
    <>
      {/* oxlint-disable-next-line jsx-a11y/no-noninteractive-element-interactions -- Arrow keys / 1–9 / H / W move and act inside the ledger. */}
      <div
        ref={bookRef}
        className="l-ledger-book"
        tabIndex={-1}
        role="application"
        aria-roledescription="텃밭 장부"
        onKeyDown={onKey}
        data-testid="farm-ledger"
        aria-busy={busy}
      >
        <section className="l-ledger-page l-ledger-left" aria-label="내 밭 그림">
          <header className="l-ledger-date">
            <span className="l-ledger-stamp">
              {SEASON_INFO[season].name} {life.calendar?.seasonDay ?? ''}일
            </span>
            <span>{weather ? WEATHER_INFO[weather].name : ''}</span>
            <span className="l-ledger-tally">
              <WaitText pending={pending?.kind === 'harvest' || pending?.kind === 'harvestFriend' ? '수확 중…' : busy ? '밭에 반영하는 중…' : undefined}>
                익음 <b>{ready}</b> · 목마름 <b>{thirsty}</b> · 빈 칸 <b>{empty}</b>{grass ? <> · 풀밭 <b>{grass}</b></> : null}
              </WaitText>
            </span>
          </header>
          <div className="l-ledger-yard" role="grid" aria-label={`밭 ${size}칸 (방향키로 고르기)`}>
            <div className="l-ledger-bed l-ledger-field" data-part="field" data-size={size} data-wide={size >= 120 || undefined}>
              <span className="l-ledger-bedname">집 앞 밭 · {size}칸</span>
              {pageRows.map((row, r) => (
                <div key={r} className="l-ledger-row" role="row">
                  {row.map((i) => {
                    const p = farm[i];
                    if (!p || !open(i))
                      return (
                        <span key={i} className="l-ledger-plot" data-state="fallow" data-next={(nextSize && tileOpen(nextSize, i)) || undefined} aria-hidden="true">
                          <span className="l-ledger-fallow" />
                        </span>
                      );
                    const s = stageOf(p);
                    const fixture = fixtureAt(i);
                    const state = fixture ? 'fixture' : !p.crop ? (p.dead ? 'dead' : grassOf(p, i) ? 'grass' : 'empty') : s === 3 ? 'ready' : thirstyOf(p) ? 'thirsty' : 'growing';
                    return (
                      <button
                        key={i}
                        type="button"
                        role="gridcell"
                        className="l-ledger-plot"
                        data-state={state}
                        data-harvesting={state === 'ready' ? waiting('harvest', i) || waiting('harvest', -1) : undefined}
                        data-wet={(p.crop && (p.wateredAt !== null || p.rained)) || undefined}
                        data-trellis={p.trellis !== undefined || undefined}
                        data-frost={p.frost || undefined}
                        aria-selected={current === i}
                        aria-label={`${bedName(i)} · ${fixture ? FIXTURE_BY_ID[fixture.kind].name : p.crop ? `${CROP_INFO[p.crop].name} ${STAGE_NAME[s]}` : p.dead ? '시든 작물' : state === 'grass' ? '풀밭' : '갈아 둔 빈 칸'}${state === 'thirsty' ? ' · 목말라요' : ''}${p.trellis !== undefined ? ' · 덩굴 시렁' : ''}`}
                        data-testid={`plot-${i}`}
                        onClick={() => setSel(i)}
                        onDoubleClick={() => primary(i)}
                      >
                        <span className="l-ledger-soil" />
                        {fixture ? <ItemIcon id={fixture.kind} size={28} /> : p.crop ? <CropStageArt crop={p.crop} stage={s} size={34} /> : null}
                        {!fixture && !p.crop && p.dead ? (
                          <span className="l-ledger-dead" aria-hidden="true">
                            <CropStageArt crop={p.dead} stage={1} size={24} />
                          </span>
                        ) : null}
                        {state === 'thirsty' && (
                          <span className="l-ledger-mark l-ledger-thirst">
                            <Glyph name="drop" size={10} />
                          </span>
                        )}
                        {p.crop && p.quality ? (
                          <span className="l-ledger-mark l-ledger-q">
                            <QualityStar quality={p.quality} size={10} />
                          </span>
                        ) : null}
                      </button>
                    );
                  })}
                </div>
              ))}
            </div>
            {nextSize ? (
              <div className="l-ledger-lock l-ledger-lock-field">
                <Glyph name="lock" size={16} />
                <span>
                  바깥은 아직 풀밭이에요
                  <small>
                    {nextBlock.cols}×{nextBlock.rows} = {nextSize}칸으로 넓히면 괭이로 갈아 쓸 수 있어요 · {formatBeom(FARM_EXPAND_PRICE[nextSize as ExpandSize])}
                    {farmLv < needLv ? ` · 농사 Lv${needLv}부터` : ''}
                  </small>
                </span>
                <button type="button" className="l-ink" disabled={farmLv < needLv} onClick={() => setExpand(true)} data-testid="farm-expand">
                  밭 넓히기
                </button>
              </div>
            ) : null}
            <span className="l-ledger-path" aria-hidden="true">
              농장 마당 쪽
            </span>
          </div>
          <p className="l-ledger-aside">
            칸을 눌러 고르고 {actKey}로 가꿔요 · 두 번 누르면 바로 실행해요.
            {whole ? '' : ' 밭이 넓어져서 한 번에 다 하기는 없어요. 도구 범위만큼씩 가꿔요.'}
          </p>
          {whole ? (
          <footer className="l-ledger-actions">
            <button type="button" className="l-leaf" disabled={!ready || busy} data-responding={waiting('harvest', -1)} onClick={() => void harvestAll()} data-testid="farm-harvest-all">
              <Glyph name="basket" /> {waiting('harvest', -1) ? '모두 수확 중…' : `모두 거두기${ready ? ` ${ready}` : ''}`} <kbd>H</kbd>
            </button>
            <button type="button" className="l-ink" disabled={!thirsty || busy} data-responding={waiting('water', -1)} onClick={waterAll} data-testid="farm-water-all">
              <Glyph name="can" /> 모두 물 주기{thirsty ? ` ${thirsty}` : ''} <kbd>W</kbd>
            </button>
            {SOIL_ITEMS.map((item) => {
              const have = inv[item] ?? 0;
              if (!have) return null;
              const n = Math.min(have, fertOf(item));
              return (
                <button
                  key={item}
                  type="button"
                  className="l-ink"
                  disabled={!n || busy}
                  data-responding={pending?.kind === 'fertilize' && pending.item === item ? waiting('fertilize', -1) : undefined}
                  onClick={() =>
                    void run({ kind: 'fertilize', plot: -1, item }, `${n}칸에 ${ITEM_BY_ID[item].name}를 뿌렸어요.`, 'plant')
                  }
                  data-testid={`farm-fert-${item === 'fertilizer' ? 1 : item === 'fertilizer-deluxe' ? 2 : item}`}
                >
                  <Glyph name="leaf" /> {ITEM_BY_ID[item].name} {n ? n : ''}
                  <small>남은 {have}</small>
                </button>
              );
            })}
          </footer>
          ) : null}
        </section>

        <section className="l-ledger-page l-ledger-right" aria-label="고른 칸">
          {basket.length > 0 && (
            <output className="l-ledger-basket" data-testid="farm-next-step" aria-live="polite">
              <strong>
                <Glyph name="basket" /> {basket.reduce((n, b) => n + b.n, 0)}개를 바구니에 담았어요
              </strong>
              <span className="l-ledger-haul">
                {basket.map((b, k) => (
                  <span key={`${b.crop}${b.quality}`} className="l-ledger-pop" style={{ animationDelay: `${k * 90}ms` }} data-q={b.quality}>
                    <ItemIcon id={b.crop} size={38} quality={b.quality || undefined} />
                    <b>×{b.n}</b>
                    <small>{itemName(b.crop)}{b.quality ? ` · ${QUALITY_WORD[b.quality]}` : ''}</small>
                  </span>
                ))}
              </span>
              <span className="l-ledger-row-actions">
                {onBag && (
                  <button type="button" className="l-leaf" onClick={onBag} data-testid="farm-go-sell">
                    가방 열고 팔기
                  </button>
                )}
                <button type="button" className="l-ink" onClick={() => setBasket([])}>
                  계속 가꾸기
                </button>
              </span>
            </output>
          )}
          {plot && fixtureAt(current) ? (
            <article className="l-ledger-card" data-state="fixture">
              <header>
                <span className="l-ledger-where">{bedName(current)}</span>
                <h3>{FIXTURE_BY_ID[fixtureAt(current)!.kind].name}</h3>
              </header>
              <p className="l-ledger-note">{FIXTURE_BY_ID[fixtureAt(current)!.kind].note}</p>
              {onPage && (
                <div className="l-ledger-row-actions">
                  <button type="button" className="l-ink" onClick={() => onPage('layout')}>
                    <Glyph name="grid" /> 밭 배치에서 옮기기
                  </button>
                </div>
              )}
            </article>
          ) : null}
          {plot && !fixtureAt(current) && grassOf(plot, current) ? (
            <article className="l-ledger-card" data-state="grass">
              <header>
                <span className="l-ledger-where">{bedName(current)}</span>
                <h3>풀밭</h3>
              </header>
              <p className="l-ledger-note">괭이로 갈아야 씨앗을 심을 수 있어요. 한 번 간 칸은 거둔 뒤에도 그대로 갈려 있어요.</p>
              <div className="l-ledger-row-actions">
                <button type="button" className="l-leaf" disabled={busy} data-responding={waiting('till', current)} onClick={() => till(current)} data-testid={`plot-${current}-till`}>
                  <Glyph name="seed" /> 괭이로 갈기 <kbd>{actKey}</kbd>
                </button>
                {whole && grass > 1 ? (
                  <button type="button" className="l-ink" disabled={busy} data-responding={waiting('till', -1)} onClick={() => till(-1)} data-testid="farm-till-all">
                    풀밭 {grass}칸 모두 갈기
                  </button>
                ) : null}
              </div>
            </article>
          ) : null}
          {plot && !fixtureAt(current) && !grassOf(plot, current) && (
            <article className="l-ledger-card" data-state={!plot.crop ? 'empty' : st === 3 ? 'ready' : 'growing'}>
              <header>
                <span className="l-ledger-where">{bedName(current)}</span>
                <h3>{plot.crop ? CROP_INFO[plot.crop].name : plot.trellis !== undefined ? '덩굴 시렁 아래' : '갈아 둔 빈 칸'}</h3>
                {plot.crop ? (
                  <ol className="l-ledger-stages" aria-label={`자란 단계 ${STAGE_NAME[st]}`}>
                    {STAGE_NAME.map((label, k) => (
                      <li key={label} data-on={k <= st || undefined} data-now={k === st || undefined}>
                        <CropStageArt crop={plot.crop!} stage={k} size={30} />
                        <small>{label}</small>
                      </li>
                    ))}
                  </ol>
                ) : null}
              </header>
              {plot.crop ? (
                <>
                  <dl className="l-ledger-facts">
                    <dt>수확</dt>
                    <dd>{st === 3 ? '지금 거둘 수 있어요' : plot.readyAt === null ? '흙이 말라서 쉬는 중이에요' : `${duration(readyAt - now)} 뒤`}</dd>
                    <dt>물</dt>
                    <dd>
                      {st === 3
                        ? '다 자랐어요'
                        : plot.rained
                          ? '비가 적셔 줘서 촉촉해요'
                          : plot.rs
                            ? '보습 흙이라 늘 촉촉해요'
                            : plot.sprinkled && plot.wateredAt !== null
                              ? '스프링클러가 늘 적셔 줘요'
                              : plot.wateredAt !== null
                                ? '내일 아침 6시까지 촉촉해요'
                                : '목말라요 · 젖어 있어야 자라요'}
                    </dd>
                    <dt>거름</dt>
                    <dd>
                      {plot.fert ? FERT_NAME[plot.fert] : '아직 안 줬어요'}
                      {plot.sg ? ' · 성장 촉진제' : ''}
                      {plot.rs ? ' · 보습 흙' : ''}
                    </dd>
                    {plot.giant ? (
                      <>
                        <dt>거대</dt>
                        <dd>두둑 여섯 칸이 하나로 합쳐졌어요 · 한 번에 칸마다 2개</dd>
                      </>
                    ) : null}
                    {plot.witherAt ? (
                      <>
                        <dt>철</dt>
                        <dd>{whenAt(plot.witherAt, now)} 계절이 바뀌면 시들어요</dd>
                      </>
                    ) : null}
                    {plot.sl ? (
                      <>
                        <dt>그늘</dt>
                        <dd>앞 칸 지지대 작물 때문에 {plot.sl}% 늦게 자라요</dd>
                      </>
                    ) : null}
                    {plot.quality ? (
                      <>
                        <dt>예감</dt>
                        <dd>
                          <QualityStar quality={plot.quality} size={13} /> {QUALITY_WORD[plot.quality]}이 나올 것 같아요
                        </dd>
                      </>
                    ) : null}
                    {regrow && plot.harvestsLeft > 1 ? (
                      <>
                        <dt>또 열림</dt>
                        <dd>{plot.harvestsLeft - 1}번 더 거둬요</dd>
                      </>
                    ) : null}
                  </dl>
                  <div className="l-ledger-row-actions">
                    {st === 3 ? (
                      <button type="button" className="l-leaf" disabled={busy} data-responding={waiting('harvest', current)} onClick={() => void harvestOne(current)} data-testid={`plot-${current}-harvest`}>
                        <Glyph name="basket" /> {waiting('harvest', current) ? '수확 중…' : '거두기'} <kbd>{actKey}</kbd>
                      </button>
                    ) : (
                      <button
                        type="button"
                        className="l-ink"
                        disabled={busy || !thirstyOf(plot)}
                        onClick={() => void run({ kind: 'water', plot: current }, `${bedName(current)}에 물을 줬어요.`, 'water')}
                        data-testid={`plot-${current}-water`}
                        data-responding={waiting('water', current)}
                      >
                        <Glyph name="can" /> {plot.rained ? '비가 줬어요' : plot.wateredAt !== null ? '물 줬어요' : '물 주기'} {thirstyOf(plot) ? <kbd>{actKey}</kbd> : null}
                      </button>
                    )}
                    {st < 3 &&
                      SOIL_ITEMS.map((item) =>
                        (inv[item] ?? 0) > 0 && soilOpen(plot, item) ? (
                          <button
                            key={item}
                            type="button"
                            className="l-ink"
                            disabled={busy}
                            data-item={item}
                            data-responding={pending?.kind === 'fertilize' && pending.item === item ? waiting('fertilize', current) : undefined}
                            onClick={onFertilize}
                          >
                            <Glyph name="leaf" /> {ITEM_BY_ID[item].name}
                          </button>
                        ) : null,
                      )}
                  </div>
                </>
              ) : (
                <div className="l-ledger-pouch" data-testid="farm-plant-all-row">
                  <p className="l-ledger-note">
                    <Glyph name="sack" /> 씨앗 주머니 <small>숫자키로 고른 뒤 {actKey}로 심어요</small>
                  </p>
                  {pouch.length ? (
                    <>
                      <ul className="l-ledger-packets" aria-label="심을 수 있는 씨앗">
                        {pouch.slice(0, 9).map((crop, k) => (
                          <li key={crop}>
                            <button
                              type="button"
                              className="l-ledger-packet"
                              aria-pressed={chosen === crop}
                              disabled={busy}
                              onClick={() => { setPacket(crop); rememberSeed(crop); }}
                              data-testid={`farm-seed-${crop}`}
                            >
                              <kbd>{k + 1}</kbd>
                              <ItemIcon id={'seed-' + crop} size={40} />
                              <span>{CROP_INFO[crop].name}</span>
                              <small>
                                {seeds?.[crop]}봉 · {duration(CROP_INFO[crop].growMs)}
                                {withersSoon(crop) ? ' · 곧 시듦' : ''}
                              </small>
                            </button>
                          </li>
                        ))}
                      </ul>
                      {sown && (
                        <button type="button" className="l-leaf" disabled={busy} data-responding={pending?.kind === 'plant' && !pending.improved && pending.crop === sown ? waiting('plant', current) : undefined} onClick={() => plantOne(current, sown)} data-testid="farm-plant-selected">
                          <Glyph name="seed" /> 이 칸에 {itemName(sown)} 심기 <kbd>{actKey}</kbd>
                        </button>
                      )}
                      {whole && empty > 1 && chosen && !CROP_INFO[chosen].vine && (
                        <button
                          type="button"
                          className="l-leaf l-ledger-all"
                          disabled={busy}
                          onClick={() => plantAll(chosen)}
                          data-testid="farm-plant-all"
                          data-responding={waiting('plant', -1)}
                        >
                          <Glyph name="seed" /> 빈 칸 {Math.min(empty, seeds?.[chosen] ?? 0)}곳에 {itemName(chosen)} 심기
                        </button>
                      )}
                    </>
                  ) : (
                    <p className="l-ledger-empty">
                      지금 심을 씨앗이 없어요.
                      <button type="button" className="l-leaf" onClick={onShop} data-testid="farm-need-seeds">
                        상점에서 씨앗 사기
                      </button>
                    </p>
                  )}
                  {offSeason.length > 0 && (
                    <p className="l-ledger-aside">
                      철 지난 씨앗은 넣어 뒀어요 ·{' '}
                      {offSeason.map((c) => `${CROP_INFO[c].name} ${seeds?.[c]}`).join(', ')}
                    </p>
                  )}
                  {improved.length > 0 && (
                    <p className="l-ledger-aside" data-testid="farm-improved">
                      <Glyph name="spark" size={12} /> 개량 씨앗 (금별 잘 나와요) ·{' '}
                      {improved.map((x) => (
                        <button
                          key={x.crop}
                          type="button"
                          className="l-ink"
                          disabled={busy || !fitsOn(plot, x.crop) || !(plantable(x.crop) || plot?.frost)}
                          onClick={() => plantImproved(current, x.crop)}
                          data-testid={`farm-improved-${x.crop}`}
                          data-responding={pending?.kind === 'plant' && pending.improved && pending.crop === x.crop ? waiting('plant', current) : undefined}
                        >
                          {CROP_INFO[x.crop].name} {x.n}
                        </button>
                      ))}
                    </p>
                  )}
                </div>
              )}
            </article>
          )}
          <section className="l-ledger-friends" aria-label="물이 필요한 친구 밭">
            <h4>
              <Glyph name="can" size={16} /> 친구 밭 돕기 <small>물 주기·거들기 하루 한 번씩 · 우정이 쌓여요</small>
            </h4>
            {friends.length ? (
              <ul>
                {friends.slice(0, 6).map((f) => {
                  return (
                    <li key={f.actor} data-done={f.done || undefined}>
                      <span className="l-ledger-friend">{ACTORS[f.actor]}네</span>
                      <span>
                        {f.done ? '오늘 물 줬어요' : f.need ? `목마른 칸 ${f.need}` : ''}
                        {f.ripe > 0 && !f.helped ? `${f.done || f.need ? ' · ' : ''}익은 칸 ${f.ripe}` : ''}
                      </span>
                      {f.ripe > 0 && !f.helped && (
                        <button
                          type="button"
                          className="l-leaf l-small"
                          disabled={busy}
                          onClick={() => void run({ kind: 'harvestFriend', owner: f.actor }, `${ACTORS[f.actor]}네 밭을 거들었어요. 작물은 ${josa(ACTORS[f.actor], '이/가')} 가방에 넣어 둬요.`, 'harvest')}
                          data-testid={`farm-help-${f.actor}`}
                          data-responding={(pending?.kind === 'harvestFriend' && pending.owner === f.actor) || undefined}
                        >
                          <Glyph name="basket" size={14} /> 거들기
                        </button>
                      )}
                      {!f.done && onFriendField && (
                        <button
                          type="button"
                          className="l-ink l-small"
                          onClick={() => {
                            onClose();
                            onFriendField(f.actor);
                          }}
                        >
                          <Glyph name="walk" size={14} /> 가 보기
                        </button>
                      )}
                    </li>
                  );
                })}
              </ul>
            ) : (
              <p className="l-ledger-aside">지금은 도울 친구 밭이 없어요.</p>
            )}
          </section>
          <p className="l-ledger-keys" aria-hidden="true">
            <kbd>←↑↓→</kbd> 칸 고르기 <kbd>{actKey}</kbd> 가꾸기 <kbd>1–9</kbd> 씨앗 <kbd>Esc</kbd> 덮기
          </p>
        </section>
      </div>
      {expand && nextSize ? (
        <ConfirmModal
          title="밭을 넓힐까요?"
          body={
            <>
              밭을 더 갈아 <b>{nextBlock.cols}×{nextBlock.rows} = {nextSize}칸</b>이 돼요. <b>{formatBeom(FARM_EXPAND_PRICE[nextSize as ExpandSize])}</b>이 들어요. 지갑에{' '}
              {formatBeom(view.wallet.balance)}이 있어요.
            </>
          }
          confirmLabel="넓히기"
          busyLabel="밭 가는 중…"
          cancelLabel="다음에"
          onClose={() => setExpand(false)}
          onConfirm={() => run({ kind: 'expandFarm' }, `텃밭이 ${nextSize}칸으로 넓어졌어요!`, 'harvest')}
        />
      ) : null}
    </>
  );
}
