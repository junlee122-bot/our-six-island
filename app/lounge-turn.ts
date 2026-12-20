import { LOUNGE_ASSETS } from './lounge-assets.ts';
import { colorRgb, dyeSkinPixel } from './lounge-color.ts';
import {
  HAIR_COLORS,
  TOP_COLORS,
  defaultLook,
  type Look,
} from './lounge-look.ts';
import { depthStep, RIG_POSES } from './lounge-gait.ts';
import { crownFit, drawHeadwear, wearsHat } from './lounge-headwear.ts';

export type Turn = 'side' | 'back';
type Ctx = CanvasRenderingContext2D;
type Gait = 'walk' | 'run' | 'idle';
type MakeCanvas = (width: number, height: number) => HTMLCanvasElement;
const W = 240,
  H = 320;
export const TURN_HEIGHT = 300;
export const TURN_FLOOR = 310;
export const TURN_WIDTH = W;
const paths = {
  classic: LOUNGE_ASSETS.turnClassic,
  street: LOUNGE_ASSETS.turnStreet,
  smart: LOUNGE_ASSETS.turnSmart,
  akatsuki: LOUNGE_ASSETS.turnCoat,
  maid: LOUNGE_ASSETS.turnMaid,
  mix: LOUNGE_ASSETS.turnMix,
  buns: LOUNGE_ASSETS.turnBuns,
};
type Outfit = keyof typeof paths;
const bunOrder: Look['collection'][] = [
  'classic',
  'street',
  'smart',
  'wide-pants',
  'denim',
  'miku',
  'shampoo',
  'akatsuki',
  'gold-braid',
  'cape-coat',
  'maid',
];

/** The extra cell next to the 11 buns is Dowon's regular cape. */
export function turnCell(
  actor: number,
  look: Look,
): { name: Outfit; index: number } | undefined {
  const name = look.collection;
  if (actor === 0 && look.hairstyle === 'buns') {
    const index = bunOrder.indexOf(name);
    return index < 0 ? undefined : { name: 'buns', index };
  }
  if (
    name === 'classic' ||
    name === 'street' ||
    name === 'smart' ||
    name === 'akatsuki' ||
    name === 'maid'
  )
    return { name, index: actor };
  if (actor === 0 && name === 'cape-coat') return { name: 'buns', index: 11 };
  if (actor === 6 && name === 'original') return { name: 'mix', index: 7 };
  const extras =
    actor === 0
      ? ['wide-pants', 'denim', 'miku', 'shampoo', 'gold-braid']
      : actor === 2
        ? ['gold-braid', 'cape-coat']
        : [];
  const slot = extras.indexOf(name);
  if (slot < 0) return;
  return { name: 'mix', index: slot + (actor === 2 ? 5 : 0) };
}

// Optional art is streamed once per outfit. A failed page must never block the
// original front view, or replace a costume with the friend's default clothes.
export function turnSheets(load: (url: string) => Promise<HTMLImageElement>) {
  const pending = new Map<Outfit, Promise<void>>();
  const loaded = new Map<Outfit, HTMLImageElement>();
  function get(name: Outfit) {
    if (!pending.has(name)) {
      pending.set(
        name,
        load(paths[name])
          .then((img) => {
            if (
              img.width === W * 4 &&
              img.height === H * (name === 'buns' ? 6 : 4)
            )
              loaded.set(name, img);
          })
          .catch(() => undefined),
      );
    }
    return pending.get(name)!;
  }
  function prefetch(actor: number, look: Look) {
    const name = turnCell(actor, look)?.name;
    if (!name) return Promise.resolve();
    const p = get(name);
    if (needsBareProfile(actor, look)) return Promise.all([p, get('street')]);
    return p;
  }
  return {
    prefetch,
    read(actor: number, look: Look, view: Turn) {
      const cell = turnCell(actor, look);
      if (!cell) return;
      const { name, index } = cell;
      const atlas = loaded.get(name);
      const bare = view === 'side' && needsBareProfile(actor, look);
      const alternate = bare ? loaded.get('street') : undefined;
      if (!atlas || (bare && !alternate)) {
        if (!pending.has(name) || (bare && !pending.has('street')))
          void prefetch(actor, look);
        return;
      }
      return { atlas, alternate, index };
    },
  };
}

function hasGlasses(actor: number) {
  return actor === 1 || actor === 2 || actor === 4;
}
function needsBareProfile(actor: number, look: Look) {
  return (
    look.collection === 'classic' &&
    hasGlasses(actor) &&
    look.glasses !== defaultLook(actor).glasses
  );
}

// 240x320 cells. Odd rows are profiles, even rows are backs. Both rows use
// the same hip centre x=120 and sole y=310. Profiles face screen right.
export function prepareTurn(
  make: MakeCanvas,
  images: {
    atlas: HTMLImageElement;
    alternate?: HTMLImageElement;
    index: number;
  },
  actor: number,
  look: Look,
  view: Turn,
  clip?: { c: HTMLCanvasElement; x: number; y: number; w: number; h: number },
) {
  const canvas = make(W, H);
  const c = canvas.getContext('2d', { willReadFrequently: true })!;
  const sx = (images.index % 4) * W;
  const sy = ((images.index >> 2) * 2 + (view === 'back' ? 1 : 0)) * H;
  c.drawImage(images.atlas, sx, sy, W, H, 0, 0, W, H);
  // The classic turnaround already wears its owner's default glasses.
  // Other eyewear choices use the matching bare head above the collar.
  if (images.alternate) {
    c.clearRect(0, 0, W, 140);
    c.drawImage(images.alternate, sx, sy, W, 140, 0, 0, W, 140);
  }
  const hair =
    look.hairColor || look.hair !== defaultLook(actor).hair
      ? colorRgb(
          look.hairColor ?? HAIR_COLORS.find((h) => h.id === look.hair)!.hex,
        )
      : null;
  const skin = look.skinColor ? colorRgb(look.skinColor) : null;
  const top =
    look.collection === 'original'
      ? colorRgb(TOP_COLORS.find((t) => t.id === look.top)!.hex)
      : null;
  const p =
    skin || hair || top || wearsHat(look) ? c.getImageData(0, 0, W, H) : null;
  if (p && (skin || hair || top)) {
    for (let i = 0; i < p.data.length; i += 4) {
      if (p.data[i + 3] < 8) continue;
      const r = p.data[i],
        g = p.data[i + 1],
        b = p.data[i + 2];
      const y = Math.floor(i / (W * 4)),
        x = (i / 4) % W;
      const longHair =
        actor === 2 &&
        y < 256 &&
        (view === 'back' ? y < 235 : x < 100 || (x > 140 && b > r));
      const crown = y < (actor === 0 || actor === 1 ? 156 : 138) || longHair;
      const redHair = actor === 0 && r > g * 1.3 && b > g && b > r * 0.42;
      const darkHair =
        actor !== 0 &&
        r < 148 &&
        b >= r * 0.84 &&
        Math.abs(g - r) < 40 &&
        (y < 136 || b > g);
      if (top && y > 135 && y < 230 && b > r * 1.4 && g > r * 1.4) {
        const shade = Math.min(1.3, (0.21 * r + 0.72 * g + 0.07 * b) / 145);
        for (let j = 0; j < 3; j++) p.data[i + j] = top[j] * shade;
      } else if (hair && crown && (redHair || darkHair)) {
        const value = 0.25 * r + 0.65 * g + 0.1 * b;
        const shade = Math.min(1.42, value / (actor === 0 ? 86 : 60));
        for (let j = 0; j < 3; j++)
          p.data[i + j] = Math.min(255, hair[j] * shade);
      } else if (
        skin &&
        r > 118 &&
        r - g > 20 &&
        g - b > 9 &&
        (y < 152 ||
          (y > 175 && y < 237) ||
          (look.collection === 'classic' &&
            [0, 1, 2, 5].includes(actor) &&
            y >= 236 &&
            y < 287))
      ) {
        p.data.set(dyeSkinPixel(r, g, b, skin, 205), i);
      }
    }
    c.putImageData(p, 0, 0);
  }
  if (p && wearsHat(look)) {
    const fit = crownFit(
      p,
      TURN_FLOOR - TURN_HEIGHT,
      TURN_HEIGHT,
      look.hairstyle === 'buns',
      view,
    );
    drawHeadwear(c, look, view, fit);
  }
  if (
    view === 'side' &&
    look.glasses !== 'none' &&
    !(look.collection === 'classic' && hasGlasses(actor) && !images.alternate)
  ) {
    const x = [163, 163, 154, 158, 155, 155, 160, 156][actor];
    const y = [101, 103, 100, 98, 101, 100, 100, 96][actor];
    c.strokeStyle = look.glasses === 'silver' ? '#a49179' : '#33251f';
    c.lineWidth = look.glasses === 'silver' ? 2.5 : 4;
    c.beginPath();
    c.moveTo(x - 53, y - 3);
    c.lineTo(x - 7, y - 5);
    c.stroke();
    c.beginPath();
    c.ellipse(x, y, 10, 18, 0.02, 0, Math.PI * 2);
    if (look.glasses === 'sun') {
      c.fillStyle = '#302e39';
      c.fill();
    }
    c.stroke();
  }
  if (look.hat === 'hachimaki') {
    c.save();
    c.globalCompositeOperation = 'source-atop';
    c.strokeStyle = '#f8efe2';
    c.lineWidth = 19;
    c.beginPath();
    c.moveTo(20, 62);
    c.quadraticCurveTo(120, 85, 210, 58);
    c.stroke();
    c.strokeStyle = '#decac5';
    c.lineWidth = 2;
    c.stroke();
    if (view === 'side') {
      c.fillStyle = '#be3e42';
      c.beginPath();
      c.ellipse(175, 65, 7, 9, 0, 0, Math.PI * 2);
      c.fill();
    }
    c.restore();
    const knot = view === 'side' ? 63 : 120;
    c.fillStyle = '#fff8ed';
    c.strokeStyle = '#aa8f83';
    c.lineWidth = 1.3;
    for (const sign of [-1, 1]) {
      c.beginPath();
      c.moveTo(knot, 69);
      c.lineTo(knot + sign * 18, 93);
      c.lineTo(knot + sign * 9, 91);
      c.closePath();
      c.fill();
      c.stroke();
    }
    c.beginPath();
    c.ellipse(knot, 70, 9, 7, 0, 0, Math.PI * 2);
    c.fill();
    c.stroke();
  }
  if (clip && look.clip && view === 'side') {
    c.drawImage(
      clip.c,
      clip.x,
      clip.y,
      clip.w,
      clip.h,
      99,
      46,
      32,
      (32 * clip.h) / clip.w,
    );
  }
  return canvas;
}

function rect(c: Ctx, x: number, y: number, w: number, h: number) {
  c.beginPath();
  c.rect(x, y, w, h);
  c.clip();
}
function backPose(
  c: Ctx,
  img: HTMLCanvasElement,
  actor: number,
  look: Look,
  mode: Gait,
  u: number,
) {
  const hip = hemline(actor, look) ?? 239;
  const bob = depthStep(mode, u, 0).bob * TURN_HEIGHT;
  // Opposite sides of the same body are visible after a half-turn.
  for (const side of [0, 1]) {
    const step = depthStep(mode, u, 1 - side);
    c.save();
    c.translate(0, hip - bob);
    c.scale(1, 1 + (bob - step.rise * TURN_HEIGHT) / (TURN_FLOOR - hip));
    c.translate(0, -hip);
    rect(c, side * 120, hip - 3, 120, H - hip + 3);
    c.drawImage(img, 0, 0);
    c.restore();
  }
  c.save();
  c.translate(0, -bob);
  // Rotate around the pelvis so even wide sleeves stay attached to the
  // apron or hair. Each contact has a small opposite shoulder turn.
  c.translate(120, hip);
  c.rotate(Math.cos(2 * Math.PI * u) * (mode === 'run' ? 0.036 : 0.018));
  c.translate(-120, -hip);
  rect(c, 0, 0, W, hip + 2);
  c.drawImage(img, 0, 0);
  c.restore();
}

function hemline(actor: number, look: Look): number | undefined {
  switch (look.collection) {
    case 'akatsuki':
      return 273;
    case 'maid':
      return actor === 0 || actor === 2 ? 286 : 258;
    case 'cape-coat':
      return 259;
    case 'gold-braid':
    case 'miku':
      return 242;
    case 'shampoo':
      return 239;
  }
}

/** A long garment keeps its trim. Only the boots and legs below the hem
 * separate, with a short overlap hidden under the moving skirt. */
function coatProfile(
  c: Ctx,
  img: HTMLCanvasElement,
  hem: number,
  mode: Gait,
  u: number,
) {
  const a = u * Math.PI * 2;
  const run = mode === 'run',
    bob = (run ? 4 : 2) * Math.sin(a) ** 2;
  const stride = (run ? 29 : 19) * Math.cos(a);
  for (const side of [-1, 1]) {
    const lift = Math.max(0, -side * Math.sin(a)) * (run ? 12 : 7);
    c.save();
    c.translate(120, hem - bob);
    c.transform(
      0.84,
      0,
      (side * stride) / (TURN_FLOOR - hem),
      1 + (bob - lift) / (TURN_FLOOR - hem),
      0,
      0,
    );
    c.translate(-120, -hem);
    rect(c, 84, hem - 4, 67, 320 - hem);
    c.drawImage(img, 0, 0);
    c.restore();
    if (side === -1) {
      c.save();
      c.globalCompositeOperation = 'source-atop';
      c.fillStyle = 'rgba(28,24,44,.30)';
      c.fillRect(0, 0, W, H);
      c.restore();
    }
  }
  c.save();
  c.translate(120, hem - bob);
  c.rotate(run ? 0.062 : 0.015);
  c.translate(-120, -hem);
  rect(c, 0, 0, W, hem + 3);
  c.drawImage(img, 0, 0);
  c.restore();
}

// Profile joints are measured in atlas pixels. Each profile has one visible
// arm and shoe. Mirror the stride in time, not the art, for the far limbs.
function profile(
  c: Ctx,
  img: HTMLCanvasElement,
  actor: number,
  look: Look,
  mode: 'walk' | 'run',
  u: number,
) {
  const classic = look.collection === 'classic',
    street = look.collection === 'street';
  const bare =
    (classic && [0, 1, 2, 5].includes(actor)) || look.collection === 'original';
  const hip = classic
    ? [218, 218, 222, 222, 220, 219, 222, 221][actor]
    : street
      ? 230
      : 222;
  const armX = (
    classic
      ? [114, 113, 111, 113, 112, 112, 113, 110]
      : street
        ? [113, 113, 115, 115, 113, 114, 110, 107]
        : [110, 112, 113, 110, 111, 111, 110, 110]
  )[actor];
  const run = mode === 'run',
    a = u * 2 * Math.PI;
  const bob = (run ? 4.8 : 2.8) * Math.sin(a) ** 2;
  const shoulder = 160,
    elbow = 199,
    knee = 261;
  const lean = run ? 0.085 : 0.018;
  function rotate(x: number, y: number, angle: number) {
    c.translate(x, y);
    c.rotate(angle);
    c.translate(-x, -y);
  }
  function leg(far: boolean) {
    const phase = a + (far ? Math.PI : 0);
    const swing = Math.max(0, -Math.sin(phase));
    // Art includes both shoes side-by-side. Trace only the near shoe and
    // make a second articulated leg with the opposite footfall.
    const x = bare ? 115 : 111;
    const reach = (run ? 41 : 26) * Math.cos(phase);
    const lift = swing * (run ? 28 : 14);
    const toe = swing * (run ? 0.55 : 0.24);
    const sole = TURN_FLOOR - lift;
    const ankleY = sole - 16;
    const ankleX = x + reach;
    const kneeX = x + 0.51 * reach + swing * (run ? 24 : 13);
    const kneeY = (hip + ankleY - bob) * 0.5;
    const width = bare ? 26 : 46;
    const start = bare ? 103 : 89;
    const shoeRight = classic
      ? [145, 143, 142, 146, 145, 144, 145, 146][actor]
      : 144;
    c.save();
    c.translate(far ? 2 : 0, 0);
    // Slice the shin down to the ankle and shear along the tibia. The two
    // rounded overlaps at the knee keep dark seams and gaps out of the bend.
    c.save();
    c.translate(kneeX, kneeY);
    const shin = 294 - knee;
    c.transform(1, 0, (ankleX - kneeX) / shin, (ankleY - kneeY) / shin, 0, 0);
    c.translate(-x, -knee);
    c.beginPath();
    c.roundRect(start - 1, knee - 9, width + 2, 294 - knee + 13, [8, 8, 3, 3]);
    c.clip();
    c.drawImage(img, 0, 0);
    c.restore();
    c.save();
    c.translate(ankleX, ankleY);
    c.rotate(toe);
    c.translate(-x, -294);
    c.beginPath();
    c.roundRect(74, 282, shoeRight - 74, 29, [9, 19, 7, 6]);
    c.clip();
    c.drawImage(img, 0, 0);
    c.restore();
    c.save();
    c.translate(118, hip - bob - 3);
    const femur = knee - hip;
    c.transform(1, 0, (kneeX - 118) / femur, (kneeY - hip + bob) / femur, 0, 0);
    c.translate(-x, -hip);
    const thigh = bare ? 101 : 90;
    c.beginPath();
    c.roundRect(thigh, hip - 8, bare ? 31 : 47, femur + 18, [8, 8, 10, 10]);
    c.clip();
    if (bare) {
      // Keep a clean strip of shorts above the exposed knee.
      const end = actor === 5 ? 246 : 240;
      c.drawImage(img, 104, end - 5, 28, 3, thigh, hip - 8, 31, end - hip + 10);
      c.drawImage(img, 101, end, 31, 40, 101, end, 31, 40);
    } else {
      c.drawImage(img, 94, 241, 39, 31, thigh, hip - 8, 47, femur + 18);
    }
    c.restore();
    c.restore();
  }
  function arm(far: boolean) {
    const t = Math.cos(a) * (far ? -1 : 1);
    const bend = run ? 0.93 : 0.29;
    const half = classic && [0, 1, 3, 4, 5].includes(actor) ? 12 : 16;
    c.save();
    c.translate(far ? 8 : 0, 0);
    rotate(armX, shoulder, t * (run ? 0.59 : 0.35) + bend * 0.4);
    c.save();
    rotate(armX, elbow, -bend);
    const wrist = classic && [0, 1, 3, 4, 5].includes(actor) ? 9 : half;
    const cuff = street
      ? 219
      : classic && [6, 7, 2].includes(actor)
        ? 214
        : classic
          ? 205
          : 215;
    c.beginPath();
    c.moveTo(armX - wrist, elbow - 7);
    c.lineTo(armX + wrist, elbow - 7);
    c.lineTo(armX + wrist, cuff);
    c.lineTo(armX + 10, cuff + 1);
    c.lineTo(armX + 11, 229);
    c.quadraticCurveTo(armX + 10, 236, armX, 235);
    c.quadraticCurveTo(armX - 11, 235, armX - 11, 229);
    c.lineTo(armX - 10, cuff + 1);
    c.lineTo(armX - wrist, cuff);
    c.closePath();
    c.clip();
    c.drawImage(img, 0, 0);
    c.restore();
    c.beginPath();
    c.roundRect(armX - half, shoulder - 5, 2 * half, elbow - shoulder + 11, [
      half,
      half,
      9,
      9,
    ]);
    c.clip();
    c.drawImage(img, 0, 0);
    c.restore();
  }
  function upper() {
    c.translate(0, -bob);
    rotate(120, hip, lean);
  }
  leg(true);
  c.save();
  upper();
  arm(true);
  c.restore();
  c.save();
  c.globalCompositeOperation = 'source-atop';
  c.fillStyle = 'rgba(28,24,44,.26)';
  c.fillRect(-80, -50, 400, 450);
  c.restore();
  leg(false);
  c.save();
  upper();
  c.save();
  rect(c, 0, 0, W, hip + 4);
  c.drawImage(img, 0, 0);
  c.restore();
  if (actor === 2) {
    c.save();
    rect(c, 0, hip, 93, 50);
    c.drawImage(img, 0, 0);
    c.restore();
  }
  // A narrow strip of the same shirt fills the space exposed by the sleeve.
  const panel = classic ? [131, 130, 130, 134, 133, 130, 130, 131][actor] : 132;
  c.drawImage(
    img,
    panel,
    171,
    5,
    hip - 167,
    armX - 14,
    171,
    panel - armX + 14,
    hip - 167,
  );
  arm(false);
  c.restore();
}

export function drawTurn(
  ctx: Ctx,
  img: HTMLCanvasElement,
  actor: number,
  look: Look,
  view: Turn,
  mode: Gait,
  frame: number,
) {
  const u = frame / RIG_POSES;
  if (mode === 'idle') ctx.drawImage(img, 0, 0);
  else if (view === 'back') backPose(ctx, img, actor, look, mode, u);
  else {
    const hem = hemline(actor, look);
    if (hem) coatProfile(ctx, img, hem, mode, u);
    else profile(ctx, img, actor, look, mode, u);
  }
}
