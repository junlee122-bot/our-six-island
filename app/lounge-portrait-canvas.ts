import type { NpcId } from './lounge-npc-data.ts';
import type { Reaction } from './lounge-reaction.ts';
import { portraitCrop, type portraitArt } from './lounge-expression-marks.ts';
import { portraitMotion, type PortraitPose } from './lounge-portrait-motion.ts';

type Art = NonNullable<ReturnType<typeof portraitArt>>;
type C = CanvasRenderingContext2D;
type Pt = { x: number; y: number };
function surface(w: number, h: number) {
  const el = document.createElement('canvas');
  el.width = Math.ceil(w);
  el.height = Math.ceil(h);
  return el;
}

/** The original line art and an underpainting for a single eye or mouth.
 * Sample below the lashes or either side of the lips. A soft edge keeps
 * shadows, glasses and bangs outside that feature on the original layer. */
function feature(
  image: HTMLImageElement,
  art: Art,
  center: Pt,
  angle: number,
  w: number,
  h: number,
  lip = false,
) {
  const width = Math.ceil(1.7 * w),
    height = Math.ceil(Math.max(1.95 * h, w * 0.86));
  const texture = surface(width, height);
  const t = texture.getContext('2d', { willReadFrequently: true })!;
  t.translate(width / 2, height / 2);
  t.rotate(-angle);
  t.drawImage(
    image,
    art.x,
    art.y,
    art.w,
    art.h,
    -center.x,
    -center.y,
    art.w,
    art.h,
  );
  const colors = t.getImageData(0, 0, width, height).data;
  const r = Math.max(h * 0.63, w * (lip ? 0.14 : 0.3));
  const skin = surface(width, height);
  const g = skin.getContext('2d')!;
  const row = (x: number) => {
    const samples = [];
    for (let i = -2; i <= 2; i++) {
      const s = Math.min(
        width - 1,
        Math.max(0, Math.round(width / 2 + x * w + i)),
      );
      const y = Math.min(height - 1, Math.round(height / 2 + r + 1));
      const k = (s + width * y) * 4;
      if (colors[k + 3] > 180)
        samples.push([colors[k], colors[k + 1], colors[k + 2]]);
    }
    samples.sort((a, b) => a[1] - b[1]);
    return samples[Math.floor(samples.length * 0.65)] ?? [240, 192, 161];
  };
  const left = row(-0.26),
    middle = row(0),
    right = row(0.26);
  const base = [left, middle, right].sort((a, b) => a[1] - b[1])[1];
  const tone = (rgb: number[]) =>
    'rgb(' +
    rgb.map((n, i) => Math.round((n + base[i] * 3) / 4)).join(',') +
    ')';
  const shade = g.createLinearGradient(0, 0, width, 0);
  shade.addColorStop(0, tone(left));
  shade.addColorStop(0.5, tone(middle));
  shade.addColorStop(1, tone(right));
  g.fillStyle = shade;
  g.fillRect(0, 0, width, height);
  for (const ctx of [t, g]) {
    ctx.setTransform(1, 0, 0, 1, width / 2, height / 2);
    ctx.scale(w * 0.78, r * 1.33);
    const mask = ctx.createRadialGradient(0, 0, 0.66, 0, 0, 1);
    mask.addColorStop(0, '#000');
    mask.addColorStop(1, '#0000');
    ctx.globalCompositeOperation = 'destination-in';
    ctx.fillStyle = mask;
    ctx.fillRect(-3, -3, 6, 6);
  }
  return { center, angle, w, h, texture, skin, width, height };
}
type Feature = ReturnType<typeof feature>;

function wash(
  c: C,
  x: number,
  y: number,
  w: number,
  h: number,
  opacity: number,
  hot = false,
) {
  if (opacity < 0.01) return;
  c.save();
  c.translate(x, y);
  c.scale(w, h);
  const gradient = c.createRadialGradient(0, 0, 0.07, 0, 0, 1);
  gradient.addColorStop(0, hot ? '#ffdb87' : '#ec4a58');
  gradient.addColorStop(1, hot ? '#ff7f1300' : '#ff627100');
  c.globalAlpha = opacity;
  c.fillStyle = gradient;
  c.fillRect(-1, -1, 2, 2);
  c.restore();
}
function eye(c: C, f: Feature, pose: PortraitPose, side: number, r: Reaction) {
  const { w, h, angle, center, width, height } = f;
  c.save();
  c.translate(center.x, center.y);
  c.rotate(angle);
  const openness = pose.eye;
  if (openness < 0.985 || openness > 1.02 || Math.abs(pose.glance) > 0.015) {
    if (openness < 0.98) c.drawImage(f.skin, -width / 2, -height / 2);
    if (openness > 0.22) {
      c.save();
      const down =
        r.face === 'shy' || r.face === 'sorry' || r.face === 'worried';
      const drop = down
        ? h * 0.1
        : r.face === 'think' && side === 1
          ? -h * 0.08
          : 0;
      c.translate(w * pose.glance * 0.67, drop + (1 - openness) * h * 0.16);
      if (r.face === 'worried' || r.face === 'sorry') c.rotate(side * 0.14);
      if (r.face === 'jealous') c.rotate(-side * 0.12);
      c.scale(1, openness);
      c.drawImage(f.texture, -width / 2, -height / 2);
      c.restore();
    } else {
      const happy =
        r.face === 'laugh' || r.face === 'fond' || r.face === 'smile';
      c.scale(side, 1);
      c.beginPath();
      c.moveTo(-0.45 * w, 0.06 * h);
      c.quadraticCurveTo(
        0.04 * w,
        h * (happy ? -0.42 : 0.58),
        0.55 * w,
        -0.08 * h,
      );
      c.strokeStyle = '#33222a';
      c.lineWidth = Math.max(1.35, w * 0.085);
      c.lineCap = 'round';
      c.stroke();
    }
  }
  c.restore();
}

function mouth(c: C, f: Feature, face: Reaction['face'], pose: PortraitPose) {
  const { w, center, angle, width, height } = f;
  const happy =
    face === 'laugh' || face === 'smile' || face === 'fond' || face === 'shy';
  // Hold a thoughtful, closed mouth even on paintings with a broad grin.
  if (face === 'calm' && pose.jaw < 0.08 && f.h < 10) return;
  c.save();
  c.translate(center.x, center.y);
  c.rotate(angle);
  c.drawImage(f.skin, -width / 2, -height / 2);
  const stretch =
    face === 'wow' ? 0.46 : face === 'laugh' ? 1.02 : happy ? 0.93 : 0.77;
  const size = Math.max(7, w * stretch);
  const arc = (face === 'calm' ? 0.075 : pose.curve) * size;
  const open = Math.min(
    w * 0.68,
    (face === 'wow' ? 0.4 : face === 'laugh' ? 0.36 : 0) * w +
      pose.jaw * Math.max(2.8, w * 0.22),
  );
  const top = face === 'wow' ? -open * 0.74 : arc * 0.68 - open * 0.38;
  const bottom = top + 2 * open;
  c.beginPath();
  c.moveTo(-size * 0.5, 0);
  c.quadraticCurveTo(0, top, size * 0.5, 0);
  if (open > 0.62) {
    c.quadraticCurveTo(0, bottom, -size * 0.5, 0);
    c.closePath();
    c.fillStyle = '#803435';
    c.fill();
    c.save();
    c.clip();
    c.fillStyle = '#ee897a';
    c.beginPath();
    c.ellipse(0, bottom * 0.5, size * 0.34, open * 0.46, 0, 0, Math.PI * 2);
    c.fill();
    if (happy && open > 3) {
      c.strokeStyle = '#fff6e5';
      c.lineWidth = Math.min(3, open * 0.68);
      c.beginPath();
      c.moveTo(-size * 0.5, 0);
      c.quadraticCurveTo(0, top, size * 0.5, 0);
      c.stroke();
    }
    c.restore();
  } else {
    c.beginPath();
    c.moveTo(-size * 0.5, 0);
    c.quadraticCurveTo(0, arc * 1.42, size * 0.5, 0);
  }
  c.strokeStyle = '#73342f';
  c.lineWidth = Math.max(1.1, Math.min(1.8, w * 0.055));
  c.lineCap = 'round';
  c.stroke();
  c.restore();
}

/** One rig per open conversation. Only small feature patches are sampled
 * when changing artwork. The animation loop never reads the canvas back. */
export function createSpeaker(
  canvas: HTMLCanvasElement,
  image: HTMLImageElement,
  art: Art,
  npc: NpcId,
  compact = false,
) {
  const c = canvas.getContext('2d')!;
  const [lx, ly, rx, ry, w, h, mx, my, mw, mh] = art.marks;
  const angle = Math.atan2(ry - ly, rx - lx);
  const crop = portraitCrop(art.marks, compact);
  const sx = canvas.width / crop.w,
    sy = canvas.height / crop.h;
  const eyeL = feature(image, art, { x: lx, y: ly }, angle, w, h);
  const eyeR = feature(image, art, { x: rx, y: ry }, angle, w, h);
  const lips = feature(image, art, { x: mx, y: my }, angle, mw, mh, true);
  const gap = Math.hypot(rx - lx, ry - ly);
  const drawnSmile = npc === 'lumi' && art.mood === 'smile';
  return function paint(
    r: Reaction,
    elapsed: number,
    talking: boolean,
    reduced: boolean,
  ) {
    const pose = portraitMotion(npc, r, elapsed, talking, reduced);
    c.clearRect(0, 0, canvas.width, canvas.height);
    c.save();
    c.scale(sx, sy);
    c.translate(-crop.x, -crop.y);
    const pivotX = (lx + rx) * 0.5,
      pivotY = my + gap * 1.85;
    c.translate(pivotX + pose.dx * crop.w, pivotY + pose.dy * crop.h);
    c.rotate(pose.rotation);
    c.scale(pose.scale, pose.scale);
    c.translate(-pivotX, -pivotY);
    c.drawImage(image, art.x, art.y, art.w, art.h, 0, 0, art.w, art.h);
    if (npc === 'ornn') {
      // The beard covers the jaw and these eyes are glowing embers.
      for (const { center } of [eyeL, eyeR])
        wash(
          c,
          center.x,
          center.y,
          gap * 0.54,
          gap * 0.38,
          Math.max(0.06, pose.eye * 0.28 + pose.cheek),
          true,
        );
    } else {
      for (const [feature, side] of [
        [eyeL, -1],
        [eyeR, 1],
      ] as const) {
        if (!drawnSmile) eye(c, feature, pose, side, r);
        const { x, y } = feature.center;
        wash(
          c,
          x + side * gap * 0.024,
          y + Math.max(h * 0.8, gap * 0.27),
          gap * 0.43,
          gap * 0.27,
          pose.cheek,
        );
      }
      // Preserve inked details: a moustache, a cigarette, and the hand-drawn
      // host poses. Their eyes, cheek colour and posture still react.
      if (
        npc !== 'yanineko' &&
        npc !== 'volibas' &&
        !(npc === 'lumi' && art.mood !== 'calm')
      )
        mouth(c, lips, r.face, pose);
    }
    c.restore();
  };
}
