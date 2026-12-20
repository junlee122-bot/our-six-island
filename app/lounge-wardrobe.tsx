'use client';
/* Static GitHub Pages serves these versioned game assets without a Next image service. */
/* oxlint-disable next/no-img-element */
import {
  useEffect,
  useId,
  useRef,
  useState,
  type KeyboardEvent as ReactKeyboardEvent,
} from 'react';
import { Check, Bookmark, Download, RotateCcw, ArrowRight } from './ui/icons';
import { AvatarView } from './avatar-view';
import { SeparatePicker, separatesName } from './lounge/SeparatePicker';
import { Glyph } from './ui/Glyph';
import type { LocomotionState } from './lounge-locomotion';
import { ACTORS } from './lounge-roster';
import { GameButton } from './ui/GameButton';
import { Panel } from './ui/Panel';
import { KeyHintBar } from './ui/KeyHint';
import { Tabs, tabPanelProps } from './ui/Tabs';
import { EmptyState } from './ui/EmptyState';
import { PALETTES, SHOP_BY_ID } from './lounge-life';
import {
  COLLECTIONS,
  HAIR_COLORS,
  TOP_COLORS,
  collectionsFor,
  ORIGINAL_ACTORS,
  hatsFor,
  DAOWON_COLLECTIONS,
  COSTUME_COLLECTIONS,
  GLASSES,
  DEFAULT_SEPARATES,
  canLayer,
  type Separates,
  defaultLook,
  readLook,
  type LoungeSave,
  type Look,
} from './lounge-look';
import {
  colorRgb,
  rgbColor,
  readColorHex,
  DEFAULT_SKIN_COLOR,
} from './lounge-color';
import { loungeSprites } from './lounge-sprites';
import type { Motion } from './character-style';
import type { Reaction } from './lounge-reaction';
import './lounge-wardrobe-club.css';

// Only the mirror and the exported photo pose. Dialogue is still free to
// choose its own expression when a player puts on a bookmarked outfit.
const PHOTO_FACES = [
  ['평소대로', undefined],
  ['미소', { face: 'smile', gesture: 'nod', warmth: 1 }],
  ['활짝', { face: 'laugh', gesture: 'laugh', warmth: 2 }],
  ['수줍게', { face: 'shy', gesture: 'shy', warmth: 2 }],
  ['깜짝', { face: 'wow', gesture: 'recoil', warmth: 0 }],
] as const satisfies readonly (readonly [string, Reaction | undefined])[];

const WARDROBE_CATEGORIES = [
  ['outfit', '옷'],
  ['hair', '머리'],
  ['skin', '피부'],
  ['extras', '소품'],
  ['saved', '보관함'],
] as const;

function RgbChannel({
  label,
  value,
  onChange,
}: {
  label: string;
  value: number;
  onChange: (value: number) => void;
}) {
  const [draft, setDraft] = useState<string | null>(null);
  const invalid =
    draft !== null &&
    draft !== '' &&
    (!/^\d{1,3}$/.test(draft) || Number(draft) > 255);
  return (
    <label className="l-rgb-channel">
      <span>{label}</span>
      <input
        type="number"
        min={0}
        max={255}
        step={1}
        inputMode="numeric"
        aria-invalid={invalid || undefined}
        value={draft ?? value}
        onFocus={() => setDraft(String(value))}
        onChange={(event) => {
          const next = event.target.value;
          setDraft(next);
          if (/^\d{1,3}$/.test(next) && Number(next) <= 255)
            onChange(Number(next));
        }}
        onBlur={() => setDraft(null)}
      />
    </label>
  );
}

function ColorEditor({
  label,
  color,
  custom,
  resetLabel,
  onChange,
  onReset,
}: {
  label: string;
  color: string;
  custom: boolean;
  resetLabel: string;
  onChange: (value: string) => void;
  onReset: () => void;
}) {
  const [draft, setDraft] = useState<string | null>(null);
  const rgb = colorRgb(color);
  const validDraft =
    draft === null
      ? color
      : readColorHex(draft.startsWith('#') ? draft : '#' + draft);
  return (
    <fieldset className="l-color-editor">
      <legend>{label}</legend>
      <p>
        {custom
          ? '직접 지정한 색을 입고 있어요.'
          : '원래 색을 입고 있어요. 원하는 색을 직접 골라 보세요.'}
      </p>
      <div className="l-color-inputs">
        <label className="l-color-picker">
          <span>색상</span>
          <input
            type="color"
            value={color}
            onChange={(event) => onChange(event.target.value)}
          />
        </label>
        <label className="l-color-hex">
          <span>HEX</span>
          <input
            type="text"
            value={draft ?? color.toUpperCase()}
            maxLength={7}
            autoComplete="off"
            spellCheck={false}
            aria-invalid={!validDraft || undefined}
            onFocus={() => setDraft(color.toUpperCase())}
            onChange={(event) => {
              const next = event.target.value;
              setDraft(next);
              const valid = readColorHex(
                next.startsWith('#') ? next : '#' + next,
              );
              if (valid) onChange(valid);
            }}
            onBlur={() => setDraft(null)}
          />
        </label>
        {(['R', 'G', 'B'] as const).map((channel, index) => (
          <RgbChannel
            key={channel}
            label={channel}
            value={rgb[index]}
            onChange={(value) => {
              const next = [...rgb];
              next[index] = value;
              onChange(rgbColor(next));
            }}
          />
        ))}
      </div>
      <div className="l-color-editor-footer">
        <span>
          {validDraft
            ? 'R · G · B는 0~255 사이로 입력하세요.'
            : 'HEX는 #과 여섯 자리 숫자·A~F로 입력하세요.'}
        </span>
        <button type="button" disabled={!custom} onClick={onReset}>
          <RotateCcw size={14} />
          {resetLabel}
        </button>
      </div>
    </fieldset>
  );
}

/**
 * Arrow keys move focus through a grid of buttons (outfits, saved looks):
 * left/right by one, up/down by a row. Rows are read from the layout.
 */
function gridArrows(e: ReactKeyboardEvent<HTMLElement>) {
  if (!['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(e.key))
    return;
  const items = [
    ...e.currentTarget.querySelectorAll<HTMLButtonElement>(
      ':scope > button, :scope > div > button:first-child',
    ),
  ];
  const at = items.indexOf(document.activeElement as HTMLButtonElement);
  if (at < 0) return;
  const top = items[0].offsetTop;
  const cols = Math.max(1, items.filter((b) => b.offsetTop === top).length);
  const step = {
    ArrowLeft: -1,
    ArrowRight: 1,
    ArrowUp: -cols,
    ArrowDown: cols,
  }[e.key]!;
  const next = items[Math.min(items.length - 1, Math.max(0, at + step))];
  e.preventDefault();
  next.focus();
  next.scrollIntoView({ block: 'nearest' });
}

export function Wardrobe({
  save,
  onChange,
  locked,
  entry,
  onEnter,
  notice,
  unlocks = [],
}: {
  save: LoungeSave;
  onChange: (save: LoungeSave) => void;
  locked: boolean;
  entry: boolean;
  onEnter: () => void;
  notice: (s: string) => void;
  /** Shop unlocks ('palette-pastel', 'palette-neon' add hair swatch rows). */
  unlocks?: readonly string[];
}) {
  const actor = save.actor,
    look = save.looks[actor],
    currentLookName = look.layers
      ? separatesName(look.layers)
      : COLLECTIONS.find((c) => c.id === look.collection)!.name,
    savedCount = save.saved.filter((s) => s.actor === actor).length,
    tabsId = useId(),
    [category, setCategory] =
      useState<(typeof WARDROBE_CATEGORIES)[number][0]>('outfit'),
    [outfitGroup, setOutfitGroup] = useState(look.layers ? 'layers' : 'all'),
    [direction, setDirection] = useState<LocomotionState['direction']>('front'),
    [motion, setMotion] = useState<Motion>('idle'),
    [photoFace, setPhotoFace] = useState<Reaction>(),
    reaction = direction === 'front' && motion === 'idle' ? photoFace : undefined,
    visibleOutfitGroup =
      (actor !== 0 && outfitGroup === 'pants') ||
      (outfitGroup === 'layers' && !look.layers)
        ? 'all'
        : outfitGroup;
  // Remember a combination while comparing it with full outfits in this fitting session.
  const lastLayers = useRef(new Map<number, Separates>());
  useEffect(() => {
    if (look.layers) lastLayers.current.set(actor, look.layers);
  }, [actor, look.layers]);
  const change = (patch: Partial<Look>) =>
    onChange({
      ...save,
      looks: save.looks.map((l, i) =>
        i === actor ? readLook({ ...l, ...patch }, i) : l,
      ),
    });
  const replaceLook = (next: Look) => {
    setOutfitGroup(next.layers ? 'layers' : 'all');
    change({
      ...next,
      layers: next.layers,
      hairColor: next.hairColor,
      skinColor: next.skinColor,
    });
  };
  // Keyboard first: Q / E switch the closet tabs (Esc opens the menu, see
  // lounge-game.tsx). Typing in a colour field never switches.
  const categoryRef = useRef(category);
  useEffect(() => {
    categoryRef.current = category;
  });
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if (e.defaultPrevented || e.ctrlKey || e.metaKey || e.altKey || e.repeat)
        return;
      if (e.code !== 'KeyQ' && e.code !== 'KeyE') return;
      if (document.querySelector('dialog[open], .l-coach')) return;
      const t = e.target instanceof HTMLElement ? e.target : null;
      if (
        t?.closest(
          'input, textarea, select, [contenteditable]:not([contenteditable="false"])',
        )
      )
        return;
      const ids = WARDROBE_CATEGORIES.map(([id]) => id);
      const at = ids.indexOf(categoryRef.current);
      const next =
        ids[(at + (e.code === 'KeyE' ? 1 : ids.length - 1)) % ids.length];
      e.preventDefault();
      setCategory(next);
      document
        .getElementById(`${tabsId}-tab-${next}`)
        ?.focus({ preventScroll: true });
    };
    window.addEventListener('keydown', key);
    return () => window.removeEventListener('keydown', key);
  }, [tabsId]);
  // Coming in, focus lands on the closet tabs so the keys work at once.
  useEffect(() => {
    if (entry) return;
    const t = setTimeout(() => {
      const active = document.activeElement;
      if (!active || active === document.body)
        document
          .getElementById(`${tabsId}-tab-${categoryRef.current}`)
          ?.focus({ preventScroll: true });
    }, 60);
    return () => clearTimeout(t);
  }, [entry, tabsId]);
  const bookmark = () => {
    if (
      save.saved.some(
        (s) =>
          s.actor === actor && JSON.stringify(s.look) === JSON.stringify(look),
      )
    ) {
      notice('이미 보관한 코디예요.');
      return;
    }
    onChange({
      ...save,
      saved: [
        {
          id: crypto.randomUUID(),
          actor,
          look: { ...look },
          name: look.layers
            ? separatesName(look.layers, true)
            : `${ACTORS[actor]}의 ${currentLookName}`,
        },
        ...save.saved,
      ].slice(0, 28),
    });
    notice('이 코디를 보관했어요.');
  };
  const download = async () => {
    try {
      const c = document.createElement('canvas');
      c.width = 1000;
      c.height = 1200;
      const ctx = c.getContext('2d')!;
      ctx.fillStyle = '#e7e6e0';
      ctx.fillRect(0, 0, 1000, 1200);
      const a = document.createElement('canvas');
      a.width = 780;
      a.height = 900;
      const sprites = await loungeSprites();
      await sprites.warmMotion(actor, look);
      sprites.draw(a, actor, look, motion, 0, false, false, {
        direction,
        reaction,
        blink: false,
      });
      ctx.drawImage(a, 110, 95);
      ctx.fillStyle = '#202c3d';
      ctx.font = 'bold 52px "Malgun Gothic",sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(ACTORS[actor], 500, 1095);
      ctx.font = '22px "Malgun Gothic",sans-serif';
      ctx.fillText('범타듀 밸리 · 오늘의 나', 500, 1140);
      const blob = await new Promise<Blob>((resolve, reject) =>
        c.toBlob(
          (value) =>
            value ? resolve(value) : reject(new Error('PNG export failed')),
          'image/png',
        ),
      );
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `범타듀 밸리-${ACTORS[actor]}-코디.png`;
      link.hidden = true;
      document.body.appendChild(link);
      link.click();
      link.remove();
      setTimeout(() => URL.revokeObjectURL(url), 60000);
      notice('코디 사진을 저장했어요.');
    } catch {
      notice('사진을 저장하지 못했어요. 다시 시도해 주세요.');
    }
  };
  return (
    <section className="l-wardrobe" data-testid="wardrobe-scene">
      <header className="l-wardrobe-heading" data-testid="wardrobe-panel">
        <div>
          <span className="l-wardrobe-eyebrow">그웬의 피팅룸</span>
          <h1>{ACTORS[actor]}의 분장실</h1>
        </div>
        <p>
          {entry
            ? '오늘 입을 옷을 고르면 친구들을 만나러 가요.'
            : '입어 보고, 마음에 드는 코디를 보관하세요.'}
        </p>
        <GameButton
          variant="primary"
          data-testid="wardrobe-exit"
          onClick={onEnter}
        >
          {entry ? '이 모습으로 입장' : '나가기'} <ArrowRight size={18} />
        </GameButton>
      </header>
      <div
        className={
          'l-wardrobe-grid' + (actor === 0 ? ' l-daowon-wardrobe' : '')
        }
      >
        <aside
          className={'l-friend-picker' + (locked ? ' is-locked' : '')}
          aria-label={locked ? '내 캐릭터' : '캐릭터 선택'}
        >
          {ACTORS.map((name, i) => (
            <button
              key={name}
              className={actor === i ? 'selected' : ''}
              aria-pressed={actor === i}
              disabled={locked && actor !== i}
              onClick={() => onChange({ ...save, actor: i })}
            >
              <span className="l-face">
                <AvatarView actor={i} look={save.looks[i]} portrait />
              </span>
              <strong>{name}</strong>
              {actor === i && <Check size={15} />}
            </button>
          ))}
          {locked && (
            <small>이 계정은 {ACTORS[actor]}의 옷장을 사용해요.</small>
          )}
        </aside>
        <Panel as="div" className="l-mirror" variant="journal">
          <div className="l-mirror-top">
            <div className="l-look-angle">
              {(
                [
                  ['front', '정면'],
                  ['side', '옆면'],
                  ['back', '뒷면'],
                ] as const
              ).map(([id, label]) => (
                <button
                  key={id}
                  type="button"
                  aria-pressed={direction === id}
                  onClick={() => setDirection(id)}
                >
                  {label}
                </button>
              ))}
            </div>
            <strong>{currentLookName}</strong>
          </div>
          <div className="l-avatar-stage" data-testid="wardrobe-preview">
            <div className="l-stage-oval" aria-hidden="true" />
            <AvatarView
              actor={actor}
              look={look}
              motion={motion}
              direction={direction}
              reaction={reaction}
              animated
            />
          </div>
          <div className="l-pose-bar">
            {(
              [
                ['idle', '가만히'],
                ['walk', '걸어 보기'],
                ['run', '달리기'],
                ['wave', '인사하기'],
              ] as [Motion, string][]
            ).map(([id, name]) => (
              <button
                key={id}
                aria-pressed={motion === id}
                className={motion === id ? 'selected' : ''}
                onClick={() => setMotion(id)}
              >
                {name}
              </button>
            ))}
          </div>
          <div className="l-look-tools">
            <GameButton onClick={bookmark}>
              <Bookmark size={16} />
              코디 보관
            </GameButton>
            <GameButton onClick={download}>
              <Download size={16} />
              사진 저장
            </GameButton>
            <GameButton
              title="이 친구의 기본 모습"
              aria-label="이 친구의 기본 모습"
              onClick={() => {
                setPhotoFace(undefined);
                replaceLook(defaultLook(actor));
              }}
            >
              <RotateCcw size={16} />
              기본 모습
            </GameButton>
          </div>
        </Panel>
        <Panel as="div" className="l-closet" variant="journal">
          <div className="l-closet-header">
            <h2>내 옷장</h2>
            <span className="l-current-look">
              <small>착용 중</small>
              <strong>{currentLookName}</strong>
            </span>
          </div>
          <div data-testid="wardrobe-tabs">
            <Tabs
              idBase={tabsId}
              className="l-wardrobe-tabs"
              label="옷장 분류"
              value={category}
              onChange={setCategory}
              items={WARDROBE_CATEGORIES.map(([id, label]) => ({
                id,
                label,
                badge:
                  id === 'saved' && savedCount > 0 ? (
                    <small>{savedCount}</small>
                  ) : undefined,
              }))}
            />
          </div>
          <div
            className="l-closet-panel"
            {...tabPanelProps(tabsId, category)}
            role="tabpanel"
            tabIndex={0}
          >
            {category === 'outfit' && (
              <>
                <div className="l-outfit-filters" aria-label="의상 종류">
                  {canLayer(actor) && (
                    <button
                      type="button"
                      className="l-mix-outfit"
                      aria-pressed={visibleOutfitGroup === 'layers'}
                      onClick={() => {
                        if (!look.layers)
                          change({
                            collection: 'classic',
                            layers:
                              lastLayers.current.get(actor) ??
                              DEFAULT_SEPARATES,
                          });
                        setOutfitGroup('layers');
                      }}
                    >
                      <Glyph name="palette" size={20} /> 직접 코디
                    </button>
                  )}
                  {[
                    ['all', '전체'],
                    ['pants', '바지'],
                    ['costume', '코스튬'],
                  ]
                    .filter(([id]) => actor === 0 || id !== 'pants')
                    .map(([id, name]) => (
                      <button
                        key={id}
                        aria-pressed={visibleOutfitGroup === id}
                        onClick={() => setOutfitGroup(id)}
                      >
                        {name}
                      </button>
                    ))}
                </div>
                {visibleOutfitGroup === 'layers' && look.layers ? (
                  <SeparatePicker
                    layers={look.layers}
                    onChange={(layers) => change({ layers })}
                  />
                ) : (
                  <>
                    {/* Arrow keys move between the buttons in this grid (gridArrows). */}
                    {/* oxlint-disable-next-line jsx-a11y/no-noninteractive-element-interactions */}
                    <div
                      className="l-outfits"
                      role="group"
                      aria-label="의상 목록 · 방향키로 고르기"
                      onKeyDown={gridArrows}
                    >
                      {collectionsFor(actor)
                        .filter(
                          (c) =>
                            visibleOutfitGroup === 'all' ||
                            (visibleOutfitGroup === 'pants'
                              ? c.id === 'wide-pants' || c.id === 'denim'
                              : COSTUME_COLLECTIONS.includes(c.id)),
                        )
                        .sort(
                          (a, b) =>
                            Number(DAOWON_COLLECTIONS.includes(b.id)) -
                            Number(DAOWON_COLLECTIONS.includes(a.id)),
                        )
                        .map((c) => (
                          <button
                            key={c.id}
                            className={
                              !look.layers && look.collection === c.id
                                ? 'selected'
                                : ''
                            }
                            aria-pressed={
                              !look.layers && look.collection === c.id
                            }
                            aria-label={`${c.name}${!look.layers && look.collection === c.id ? ' · 착용 중' : ''}`}
                            onClick={() =>
                              change({ collection: c.id, layers: undefined })
                            }
                          >
                            <span className="l-outfit-art" aria-hidden="true">
                              <AvatarView
                                actor={actor}
                                look={{
                                  ...look,
                                  collection: c.id,
                                  layers: undefined,
                                }}
                              />
                            </span>
                            <span className="l-outfit-caption">
                              <strong>{c.name}</strong>
                              <small>{c.note}</small>
                            </span>
                            {!look.layers && look.collection === c.id && (
                              <span className="l-outfit-selected">
                                <Check size={13} /> 착용 중
                              </span>
                            )}
                          </button>
                        ))}
                    </div>
                    {look.collection === 'original' && (
                      <div className="l-colors">
                        <h3>상의 색</h3>
                        {TOP_COLORS.map((c) => (
                          <button
                            key={c.id}
                            aria-label={c.name}
                            title={c.name}
                            aria-pressed={look.top === c.id}
                            style={{ background: c.hex }}
                            onClick={() => change({ top: c.id })}
                          >
                            {look.top === c.id && <Check size={17} />}
                          </button>
                        ))}
                      </div>
                    )}
                    <p className="l-help-text">
                      {actor === 0
                        ? '머리 탭에서 만두머리, 소품 탭에서 응원 머리띠를 함께 골라 보세요.'
                        : ORIGINAL_ACTORS.includes(actor)
                          ? '‘처음 만난 우리’에는 익숙한 원래 그림과 걷기·인사 모션이 담겨 있어요.'
                          : '고른 코디는 마을과 방, 회관과 카지노에서도 그대로 보여요.'}
                    </p>
                  </>
                )}
              </>
            )}
            {category === 'hair' && (
              <>
                {actor === 0 && (
                  <div className="l-hairstyles" aria-label="도원의 머리 모양">
                    {(
                      [
                        ['signature', '기본 단발'],
                        ['buns', '만두머리'],
                      ] as const
                    ).map(([id, name]) => (
                      <button
                        key={id}
                        aria-pressed={look.hairstyle === id}
                        onClick={() => change({ hairstyle: id })}
                      >
                        <AvatarView
                          actor={actor}
                          look={{
                            ...look,
                            hairstyle: id,
                            hat: 'none',
                            glasses: 'none',
                            clip: false,
                          }}
                          portrait
                        />
                        <span>{name}</span>
                        {look.hairstyle === id && <Check size={16} />}
                      </button>
                    ))}
                  </div>
                )}
                <div className="l-hair-options">
                  <h3>머리 색을 골라 주세요</h3>
                  <div>
                    {HAIR_COLORS.map((c) => (
                      <button
                        key={c.id}
                        aria-pressed={!look.hairColor && look.hair === c.id}
                        onClick={() =>
                          change({ hair: c.id, hairColor: undefined })
                        }
                      >
                        <span style={{ background: c.hex }}>
                          {!look.hairColor && look.hair === c.id && (
                            <Check size={18} />
                          )}
                        </span>
                        {c.name}
                      </button>
                    ))}
                  </div>
                </div>
                {(Object.keys(PALETTES) as (keyof typeof PALETTES)[])
                  .filter((id) => unlocks.includes(id))
                  .map((id) => (
                    <div className="l-hair-options l-hair-palette" key={id}>
                      <h3>
                        {SHOP_BY_ID[id]?.name ?? '팔레트'}
                        <small> · 상점에서 산 색</small>
                      </h3>
                      <div>
                        {PALETTES[id].map((hex, i) => (
                          <button
                            key={hex}
                            aria-pressed={look.hairColor?.toLowerCase() === hex}
                            aria-label={`${SHOP_BY_ID[id]?.name ?? '팔레트'} ${i + 1}번 색`}
                            onClick={() => change({ hairColor: hex })}
                          >
                            <span style={{ background: hex }}>
                              {look.hairColor?.toLowerCase() === hex && (
                                <Check size={18} />
                              )}
                            </span>
                            {i + 1}
                          </button>
                        ))}
                      </div>
                    </div>
                  ))}
                <ColorEditor
                  key={`hair-${actor}`}
                  label="나만의 머리 색"
                  color={
                    look.hairColor ??
                    HAIR_COLORS.find((c) => c.id === look.hair)!.hex
                  }
                  custom={!!look.hairColor}
                  resetLabel="선택한 기본 색으로"
                  onChange={(hairColor) => change({ hairColor })}
                  onReset={() => change({ hairColor: undefined })}
                />
              </>
            )}
            {category === 'skin' && (
              <>
                <ColorEditor
                  key={`skin-${actor}`}
                  label="피부 색"
                  color={look.skinColor ?? DEFAULT_SKIN_COLOR}
                  custom={!!look.skinColor}
                  resetLabel="원래 피부색으로"
                  onChange={(skinColor) => change({ skinColor })}
                  onReset={() => change({ skinColor: undefined })}
                />
                <p className="l-help-text">
                  얼굴과 드러난 팔·다리의 색을 함께 바꿔요. 원래 피부색으로
                  돌아가면 그림의 본래 색을 그대로 입어요.
                </p>
              </>
            )}
            {category === 'extras' && (
              <div className="l-extra-options">
                {/* Headwear previews include the current hair, glasses and clip. */}
                <h3>{actor === 0 ? '모자와 머리띠' : '모자'}</h3>
                <fieldset className="l-hat-picker" aria-label="모자">
                  {hatsFor(actor).map(({ id, name }) => (
                    <button
                      key={id}
                      aria-label={id === 'none' ? '모자 벗기' : name}
                      aria-pressed={look.hat === id}
                      onClick={() => change({ hat: id })}
                    >
                      <span aria-hidden="true">
                        <AvatarView
                          actor={actor}
                          look={{ ...look, hat: id }}
                          portrait
                        />
                      </span>
                      {name}
                    </button>
                  ))}
                </fieldset>
                <h3>안경과 머리핀</h3>
                <div>
                  {GLASSES.map((c) => (
                    <button
                      key={c.id}
                      aria-label={c.id === 'none' ? '안경 벗기' : c.name}
                      aria-pressed={look.glasses === c.id}
                      onClick={() => change({ glasses: c.id })}
                    >
                      {c.name}
                    </button>
                  ))}
                  <button
                    aria-pressed={look.clip}
                    onClick={() => change({ clip: !look.clip })}
                  >
                    꽃 머리핀 {look.clip ? '✓' : ''}
                  </button>
                </div>
                <h3>사진 표정</h3>
                <fieldset aria-label="사진 표정">
                  {PHOTO_FACES.map(([label, face]) => (
                    <button
                      key={label}
                      aria-pressed={reaction === face}
                      onClick={() => {
                        setDirection('front');
                        setMotion('idle');
                        setPhotoFace(face);
                      }}
                    >
                      {label}
                    </button>
                  ))}
                </fieldset>
                <p className="l-help-text">
                  표정을 고르면 정면으로 서요. ‘사진 저장’으로 지금 모습을 남겨
                  보세요. 보관한 코디에는 표정이 남지 않아요.
                </p>
              </div>
            )}
            {category === 'saved' && (
              // Arrow keys move between the buttons in this grid (gridArrows).
              // oxlint-disable-next-line jsx-a11y/no-noninteractive-element-interactions
              <div
                className="l-saved-looks"
                role="group"
                aria-label="보관한 코디"
                onKeyDown={gridArrows}
              >
                {!save.saved.some((s) => s.actor === actor) && (
                  <EmptyState
                    glyph="bookmark"
                    className="l-wardrobe-empty"
                    title="아직 보관한 코디가 없어요"
                    hint="지금 모습이 마음에 들면 ‘코디 보관’을 눌러 주세요."
                    action={
                      <GameButton onClick={bookmark}>지금 코디 보관</GameButton>
                    }
                  />
                )}
                {save.saved
                  .filter((s) => s.actor === actor)
                  .map((s) => (
                    <div key={s.id}>
                      <button
                        aria-pressed={
                          JSON.stringify(s.look) === JSON.stringify(look)
                        }
                        onClick={() => replaceLook(s.look)}
                      >
                        <AvatarView actor={actor} look={s.look} />
                        <strong>{s.name}</strong>
                      </button>
                      <button
                        className="l-text"
                        onClick={() =>
                          onChange({
                            ...save,
                            saved: save.saved.filter((v) => v.id !== s.id),
                          })
                        }
                      >
                        삭제
                      </button>
                    </div>
                  ))}
              </div>
            )}
          </div>
          <div className="l-closet-bottom">
            <span>
              <Check size={14} /> 바꾼 모습은 자동으로 저장돼요
            </span>
            <span>보관한 코디 {savedCount}벌</span>
          </div>
        </Panel>
      </div>
      <KeyHintBar
        className="l-wardrobe-keys"
        items={[
          { keys: [{ label: 'Q' }, { label: 'E' }], does: '분류' },
          { keys: [{ label: '←' }, { label: '→' }], does: '고르기' },
          { keys: [{ label: 'Esc' }], does: '메뉴' },
        ]}
      />
    </section>
  );
}
