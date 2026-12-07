'use client';
// 장비 깊이 (낚시 대확장 FX8) screens: the 루어·표적 미끼 slots on the fishing
// board, the 장비 panel (표적 미끼 만들기, 낚싯대 꾸미기), the lure counter at the
// fishing shop, the float bench at the 대장간 and the 쌍둥이 찌 line on the
// catch card. The server decides everything (lounge-fish-gear.ts); these
// only read `life.fishGear` and send its actions.
import { useState } from 'react';
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import type { LifeView } from '../lounge-life';
import { FISH_BY_ID, ITEM_BY_ID } from '../lounge-items';
import { GUILD_RANK_NAMES } from '../lounge-fish-guild-data';
import {
  GEAR_RECIPES,
  LURE_BUY_MAX,
  LURE_DEFS,
  LURE_USES,
  LURES,
  ROD_CHARM_ART,
  ROD_DECO_LOOK,
  ROD_DEFAULT_LOOK,
  ROE_BAIT_ART,
  TARGET_ART,
  TARGET_PER_FISH,
  TARGET_PER_ROE,
  TARGET_ROE,
  targetBaitName,
  type LureId,
} from '../lounge-fish-gear-data';
import { canTarget, rodDecoName } from '../lounge-fish-gear';
import { formatBeom, josa } from '../lounge-text';
import { Modal } from './Modal';
import { FishArt } from './FishArt';
import { ItemIcon } from './ItemIcon';
import { useLifeAction } from './LifePanels';
import type { Notify } from './Toast';
import { GameButton } from '../ui/GameButton';
import './fish-gear.css';

type Gear = NonNullable<LifeView['fishGear']>;
type Base = { room: CloudRoom; view: CloudRoomView; notify: Notify };
const fishName = (id: string) => FISH_BY_ID[id]?.name ?? id;
const itemName = (id: string) => ITEM_BY_ID[id]?.name ?? id;
/** The 조합 등급 that opens a 장비 판매 단계 (tier i opens at rank i). */
const tierRank = (tier: number) => GUILD_RANK_NAMES[Math.max(0, Math.min(GUILD_RANK_NAMES.length - 1, tier))];

/** 루어 칸 and 표적 미끼 칸 on the fishing board (next casts), plus the 장비 button. */
export function FishGearSlots({ room, view, notify }: Base) {
  const life = view.life;
  const [run, busy] = useLifeAction(room, notify);
  const [open, setOpen] = useState(false);
  const g = life?.fishGear;
  if (!life || !g) return null;
  const inv = life.me.inv ?? {};
  const lures = (Object.keys(LURE_DEFS) as LureId[]).filter((id) => (inv[id] ?? 0) > 0 || g.lure?.id === id);
  return (
    <>
      <label data-testid="gear-lure">
        루어
        <select
          value={g.lure?.id ?? ''}
          disabled={busy}
          aria-label="루어 칸"
          onChange={(e) => {
            const item = e.target.value || null;
            void run({ kind: 'lureSet', item }, item ? `${josa(itemName(item), '을/를')} 달았어요.` : '루어를 뺐어요.');
          }}
        >
          <option value="">없이</option>
          {lures.map((id) => (
            <option key={id} value={id}>
              {LURE_DEFS[id].name}
              {g.lure?.id === id ? ` (${g.lure.uses}/${LURE_USES}번)` : ` (가방 ${inv[id] ?? 0})`}
            </option>
          ))}
        </select>
      </label>
      <label data-testid="gear-target">
        표적
        <select
          value={g.armed ?? ''}
          disabled={busy || !g.targets.length}
          aria-label="표적 미끼 칸 (다른 미끼 없이 던질 때)"
          onChange={(e) => {
            const fish = e.target.value || null;
            void run({ kind: 'targetArm', fish }, fish ? `${targetBaitName(fishName(fish))}를 끼웠어요.` : '표적 미끼를 뺐어요.');
          }}
        >
          <option value="">없이</option>
          {g.targets.map((t) => (
            <option key={t.fish} value={t.fish}>
              {fishName(t.fish)} ({t.n})
            </option>
          ))}
        </select>
      </label>
      <GameButton size="s" variant="ghost" onClick={() => setOpen(true)} data-testid="gear-open">
        장비
      </GameButton>
      {open && <FishGearPanel room={room} view={view} notify={notify} onClose={() => setOpen(false)} />}
    </>
  );
}

/** The 장비 panel: lure slot state, 표적 미끼 만들기, 낚싯대 꾸미기. */
export function FishGearPanel({ room, view, notify, onClose }: Base & { onClose: () => void }) {
  const life = view.life;
  const [run, busy] = useLifeAction(room, notify);
  const g = life?.fishGear;
  if (!life || !g) return null;
  const inv = life.me.inv ?? {};
  const log = life.angling?.me.log ?? {};
  const bagFish = Object.entries(inv)
    .filter(([id, n]) => n > 0 && ITEM_BY_ID[id]?.kind === 'fish' && canTarget(id))
    .map(([id]) => id);
  const roe = inv[TARGET_ROE] ?? 0;
  const roeFish = Object.keys(log).filter((id) => canTarget(id));
  return (
    <Modal title="낚시 장비" onClose={onClose} className="fgear-modal">
      <div className="fgear" data-testid="gear-panel">
        <section aria-label="루어 칸">
          <h3>루어 칸</h3>
          {g.lure ? (
            <p className="fgear-line">
              <ItemIcon id={g.lure.id} size={32} />
              <span>
                <span>
                  <b>{LURE_DEFS[g.lure.id].name}</b> · {g.lure.uses}/{LURE_USES}번 남음
                </span>
                <small>{LURE_DEFS[g.lure.id].note}</small>
              </span>
            </p>
          ) : (
            <p className="fgear-note">루어는 미끼와 따로 다는 칸이에요. 던질 때마다 한 번씩 닳고, {LURE_USES}번 쓰면 끝나요.</p>
          )}
        </section>
        <section aria-label="표적 미끼 만들기" data-testid="gear-target-make">
          <h3>
            <img src={TARGET_ART} alt="" width={24} height={24} draggable={false} /> 표적 미끼 만들기
          </h3>
          <p className="fgear-note">
            물고기 한 마리로 {TARGET_PER_FISH}개, 양식장 어란 하나로 {TARGET_PER_ROE}개(수첩에 있는 종만). 그 종이 세 배 잘 물어요. 다른 미끼 없이 던질 때 써요. 전설·대물은 안 돼요.
          </p>
          {g.targets.length > 0 && (
            <ul className="fgear-chips" aria-label="가진 표적 미끼">
              {g.targets.map((t) => (
                <li key={t.fish} data-armed={g.armed === t.fish || undefined}>
                  <FishArt id={t.fish} size={24} />
                  {fishName(t.fish)} {t.n}
                </li>
              ))}
            </ul>
          )}
          <ul className="fgear-list">
            {bagFish.slice(0, 12).map((id) => (
              <li key={id}>
                <FishArt id={id} size={28} />
                <span>
                  {fishName(id)} <small>가방 {inv[id]}</small>
                </span>
                <GameButton size="s" disabled={busy} onClick={() => void run({ kind: 'targetMake', fish: id, from: 'fish' }, `${targetBaitName(fishName(id))} ${TARGET_PER_FISH}개를 만들었어요.`)}>
                  물고기로
                </GameButton>
              </li>
            ))}
            {!bagFish.length && <li className="fgear-note">가방에 미끼로 만들 물고기가 없어요.</li>}
          </ul>
          {roe > 0 && roeFish.length > 0 && (
            <RoeMaker roe={roe} fish={roeFish} busy={busy} onMake={(fish) => void run({ kind: 'targetMake', fish, from: 'roe' }, `${targetBaitName(fishName(fish))} ${TARGET_PER_ROE}개를 만들었어요.`)} />
          )}
        </section>
        <RodDecoPicker g={g} busy={busy} onPick={(deco) => void run({ kind: 'rodDeco', deco }, deco ? `낚싯대에 ${rodDecoName(deco)}을(를) 달았어요.` : '낚싯대를 기본으로 돌렸어요.')} />
      </div>
    </Modal>
  );
}

function RoeMaker({ roe, fish, busy, onMake }: { roe: number; fish: string[]; busy: boolean; onMake: (fish: string) => void }) {
  const [pick, setPick] = useState(fish[0]);
  return (
    <p className="fgear-line" data-testid="gear-roe">
      <img src={ROE_BAIT_ART} alt="" width={28} height={28} draggable={false} />
      <span>
        어란 {roe}개로
        <select value={pick} onChange={(e) => setPick(e.target.value)} aria-label="어란으로 만들 표적 미끼">
          {fish.map((id) => (
            <option key={id} value={id}>
              {fishName(id)}
            </option>
          ))}
        </select>
      </span>
      <GameButton size="s" disabled={busy || !pick} onClick={() => onMake(pick)}>
        어란으로
      </GameButton>
    </p>
  );
}

/** 낚싯대 꾸미기: looks only; what my 조합 등급, 축제, 계절 완성 and 업적 gave. */
function RodDecoPicker({ g, busy, onPick }: { g: Gear; busy: boolean; onPick: (deco: string | null) => void }) {
  return (
    <section aria-label="낚싯대 꾸미기" data-testid="gear-deco">
      <h3>
        <img src={ROD_CHARM_ART} alt="" width={24} height={24} draggable={false} /> 낚싯대 꾸미기
      </h3>
      <p className="fgear-note">색과 장식만 바뀌어요. 마을에서 낚시할 때 친구들에게도 보여요. 조합 등급·낚시 축제·수첩 완성·업적으로 받아요.</p>
      <ul className="fgear-decos">
        <li>
          <button type="button" disabled={busy} aria-pressed={!g.deco} onClick={() => onPick(null)}>
            <RodSwatch deco={null} />
            기본
          </button>
        </li>
        {g.decos.map((d) => (
          <li key={d}>
            <button type="button" disabled={busy} aria-pressed={g.deco === d} onClick={() => onPick(d)} data-testid={`deco-${d}`}>
              <RodSwatch deco={d} />
              {rodDecoName(d)}
            </button>
          </li>
        ))}
      </ul>
      {!g.decos.length && <p className="fgear-note">아직 받은 꾸미기가 없어요. 낚시조합 명인 등급이나 수첩 계절 완성으로 받을 수 있어요.</p>}
    </section>
  );
}
function RodSwatch({ deco }: { deco: string | null }) {
  const look = (deco && ROD_DECO_LOOK[deco]) || ROD_DEFAULT_LOOK;
  return (
    <svg width="28" height="28" viewBox="0 0 28 28" aria-hidden="true" className="fgear-swatch">
      <line x1="4" y1="25" x2="24" y2="4" stroke={look.rod} strokeWidth="3" strokeLinecap="round" />
      <circle cx="21" cy="12" r="4" fill={look.charm} stroke="rgba(0,0,0,.35)" />
    </svg>
  );
}

/** Lures at the fishing counter (어시장, or 잡화점 before the harbor opens); 조합 장비 단계 opens each. */
export function LureShop({ room, view, notify, at }: Base & { at: string }) {
  const life = view.life;
  const [run, busy] = useLifeAction(room, notify);
  const [n, setN] = useState<Record<string, number>>({});
  const g = life?.fishGear;
  if (!life || !g || g.shop !== at) return null;
  const balance = view.wallet.balance;
  return (
    <section aria-label="루어" data-testid="lure-shop">
      <h3 className="l-town-head">낚시조합 루어</h3>
      <p className="l-town-sub">미끼와 따로 다는 루어예요. 닳기 전까지 {LURE_USES}번 던져요. 조합 등급이 오르면 더 열려요.</p>
      <ul className="l-town-list">
        {LURES.map((id) => ({ ...LURE_DEFS[id], open: g.tier >= LURE_DEFS[id].tier })).map((l) => {
          const k = Math.min(LURE_BUY_MAX, n[l.id] ?? 1);
          return (
            <li key={l.id} className="l-town-row" data-testid={`lure-buy-${l.id}`} data-open={l.open || undefined}>
              <ItemIcon id={l.id} size={36} />
              <div>
                <strong>{LURE_DEFS[l.id].name}</strong>
                <small>
                  {LURE_DEFS[l.id].note} · 가진 개수 {life.me.inv?.[l.id] ?? 0}
                </small>
                <small>{l.open ? `${formatBeom(l.price)} × ${k} = ${formatBeom(l.price * k)}` : `조합 ${tierRank(l.tier)} 등급부터`}</small>
              </div>
              <span className="l-town-buttons">
                {l.open && (
                  <>
                    <GameButton size="s" variant="ghost" aria-label={`${LURE_DEFS[l.id].name} 하나 빼기`} disabled={k <= 1} onClick={() => setN((c) => ({ ...c, [l.id]: Math.max(1, k - 1) }))}>
                      −
                    </GameButton>
                    <GameButton size="s" variant="ghost" aria-label={`${LURE_DEFS[l.id].name} 하나 더`} disabled={k >= LURE_BUY_MAX} onClick={() => setN((c) => ({ ...c, [l.id]: Math.min(LURE_BUY_MAX, k + 1) }))}>
                      +
                    </GameButton>
                  </>
                )}
                <GameButton
                  size="s"
                  variant="primary"
                  disabled={busy || !l.open || l.price * k > balance}
                  title={!l.open ? '낚시조합 등급이 더 높아야 해요' : l.price * k > balance ? '범이 모자라요' : undefined}
                  onClick={() => void run({ kind: 'lureBuy', item: l.id, n: k, at }, `${josa(LURE_DEFS[l.id].name, '을/를')} 샀어요.`, 'coin').then((ok) => ok && setN((c) => ({ ...c, [l.id]: 1 })))}
                >
                  {l.open ? '사기' : '잠김'}
                </GameButton>
              </span>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

/** 대장간 찌 제작: the three old floats and 고요 찌·쌍둥이 찌, gated by 조합 등급. */
export function GearForge({ room, view, notify }: Base) {
  const life = view.life;
  const [run, busy] = useLifeAction(room, notify);
  const g = life?.fishGear;
  if (!life || !g) return null;
  const inv = life.me.inv ?? {};
  return (
    <section aria-label="찌 만들기" data-testid="gear-forge">
      <h3 className="l-town-head">찌 만들기</h3>
      <p className="l-town-sub">재료를 가져오면 찌를 만들어 줘요. 고요 찌와 쌍둥이 찌는 낚시조합 등급이 필요해요.</p>
      <ul className="l-town-list">
        {GEAR_RECIPES.map((x) => ({ ...x, open: g.tier >= x.tier })).map((r) => {
          const enough = r.needs.every((x) => (inv[x.item] ?? 0) >= x.n);
          return (
            <li key={r.id} className="l-town-row" data-testid={`gear-craft-${r.id}`} data-open={r.open || undefined}>
              <ItemIcon id={r.makes} size={36} />
              <div>
                <strong>{r.name}</strong>
                <small>{ITEM_BY_ID[r.makes]?.note}</small>
                <small>
                  {r.needs.map((x) => `${itemName(x.item)} ${inv[x.item] ?? 0}/${x.n}`).join(' · ')}
                  {r.open ? '' : ` · 조합 ${tierRank(r.tier)} 등급부터`}
                </small>
              </div>
              <span className="l-town-buttons">
                <GameButton
                  size="s"
                  variant="primary"
                  disabled={busy || !r.open || !enough}
                  title={!r.open ? '낚시조합 등급이 더 높아야 해요' : !enough ? '재료가 모자라요' : undefined}
                  onClick={() => void run({ kind: 'gearCraft', recipe: r.id, at: 'forge' }, `${josa(r.name, '을/를')} 만들었어요.`, 'coin')}
                >
                  {r.open ? '만들기' : '잠김'}
                </GameButton>
              </span>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

/** "쌍둥이 찌 덕분에 한 마리 더!" on the catch card when the float paid off on this landing. */
export function TwinCatchNote({ view }: { view: CloudRoomView }) {
  const life = view.life;
  const last = life?.angling?.me.last;
  const at = life?.fishGear?.twinAt ?? 0;
  if (!last?.ok || !last.fish || !at || at !== last.at) return null;
  return (
    <p className="l-angler-tip fgear-twin" data-testid="gear-twin">
      쌍둥이 찌 덕분에 {josa(fishName(last.fish), '이/가')} 한 마리 더 걸려 왔어요!
    </p>
  );
}
