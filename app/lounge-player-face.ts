import type { Look } from './lounge-look.ts';
import type { Reaction } from './lounge-reaction.ts';
import type { FrameBox } from './lounge-figure-frame.ts';
import type { PortraitPose } from './lounge-portrait-motion.ts';

type C = CanvasRenderingContext2D;
// Measured on undressed faces in the 300-unit standing coordinate space.
// [left pupil x,y, right pupil x,y, lip centre x,y] from crown centre.
// All separate garments share the same classic landmarks; no per-color data.
type Pins = readonly [number, number, number, number, number, number];
const landmarks: Readonly<Record<string, Pins>> = {
  '0-classic': [-20, 79, 19, 79.5, -1.5, 101.5],
  '0-street': [-19.5, 76.5, 18.5, 77.5, -1.5, 97.5],
  '0-smart': [-19.5, 78, 19.5, 79, -2, 100.5],
  '0-wide-pants': [-19, 74.5, 19, 75.5, -1, 95.5],
  '0-denim': [-19, 74.5, 19, 75.5, -1.5, 95.5],
  '0-miku': [-17, 65, 17.5, 65, -0.5, 83],
  '0-shampoo': [-17.5, 64, 17.5, 64.5, 0, 83],
  '0-akatsuki': [-20.5, 79, 19, 79.5, 0, 102.5],
  '0-gold-braid': [-20.5, 79, 19, 79, 0, 101],
  '0-cape-coat': [-20.5, 79, 19, 79.5, 0, 101],
  '0-maid': [-20.5, 78.5, 18.5, 78.5, 0, 101],
  '1-classic': [-19, 78, 20, 75, 2, 100],
  '1-street': [-18, 75.5, 19.5, 74, 3, 95.5],
  '1-smart': [-20, 78, 18.5, 75, 0, 98],
  '1-akatsuki': [-19.5, 78, 19.5, 75.5, 2, 100],
  '1-maid': [-20, 77, 19.5, 75, 1, 99],
  '2-classic': [-20, 79.5, 19.5, 77, 1.5, 101],
  '2-street': [-19.5, 78, 18, 74.5, 1.5, 97],
  '2-smart': [-21.5, 79, 17, 77, -0.5, 99.5],
  '2-akatsuki': [-20.5, 79.5, 19.5, 77.5, 2, 102],
  '2-gold-braid': [-20, 79, 19.5, 77, 1, 101],
  '2-cape-coat': [-20, 79, 19.5, 77, 1, 101],
  '2-maid': [-20, 78.5, 19.5, 76, 1, 100],
  '3-classic': [-19, 81.5, 20.5, 78.5, 2, 102],
  '3-street': [-18.5, 79.5, 19.5, 76.5, 1.5, 98.5],
  '3-smart': [-19.5, 80.5, 19.5, 77, 2.5, 100],
  '3-akatsuki': [-19, 82, 20.5, 78.5, 2, 103],
  '3-maid': [-19, 81.5, 20, 78, 1, 102],
  '4-classic': [-20, 81, 20.5, 79, 0, 101.5],
  '4-street': [-19.5, 79, 19.5, 76, 1.5, 98.5],
  '4-smart': [-20.5, 77.5, 18.5, 75.5, 1, 98.5],
  '4-akatsuki': [-20.5, 81.5, 20, 79.5, 0, 103],
  '4-maid': [-21, 80, 19, 78, 0, 101],
  '5-classic': [-19, 83.5, 21, 80, 2, 103],
  '5-street': [-17, 82.5, 20.5, 79.5, 4, 101.5],
  '5-smart': [-18, 81.5, 20.5, 79, 3, 101.5],
  '5-akatsuki': [-19, 84, 21, 80.5, 2, 105],
  '5-maid': [-19, 82.5, 20.5, 79, 1, 104],
  '6-original': [-17, 67.5, 18, 65, 2, 88],
  '6-classic': [-18.5, 84, 20.5, 80, 3, 103.5],
  '6-street': [-18, 81.5, 19.5, 78.5, 3.5, 100.5],
  '6-smart': [-18.5, 81, 19, 78, 1.5, 101],
  '6-akatsuki': [-19, 84.5, 20.5, 81, 2, 105],
  '6-maid': [-19, 83, 20.5, 79.5, 2, 103],
  '7-classic': [-19, 75.5, 20.5, 75.5, 1, 98.5],
  '7-street': [-20, 75, 19.5, 74.5, 0, 98],
  '7-smart': [-19.5, 76.5, 20, 75.5, 1, 98],
  '7-akatsuki': [-21, 75, 18, 74.5, -2, 97],
  '7-maid': [-19.5, 76, 20, 75.5, 2, 98],
  '0-classic-buns': [-20.5, 86, 20.5, 86, -1.5, 107.5],
  '0-street-buns': [-20.5, 85.5, 20.5, 85.5, -0.5, 107.5],
  '0-smart-buns': [-20.5, 85.5, 20, 85.5, -1, 107.5],
  '0-wide-pants-buns': [-19, 79, 18.5, 79, -1.5, 99.5],
  '0-denim-buns': [-18.5, 79, 18.5, 79, -1.5, 99.5],
  '0-miku-buns': [-17.5, 68, 17, 68, -0.5, 85.5],
  '0-shampoo-buns': [-17, 68.5, 17, 68.5, 0, 86],
  '0-akatsuki-buns': [-19, 81.5, 20.5, 80.5, 0, 102],
  '0-gold-braid-buns': [-18, 78, 18.5, 77.5, 0.5, 97],
  '0-cape-coat-buns': [-17.5, 78, 18.5, 77.5, 0, 98],
  '0-maid-buns': [-18.5, 80, 19.5, 79.5, 0, 101],
};
export function playerLandmarks(
  actor: number,
  look: Pick<Look, 'collection' | 'hairstyle'>,
): Pins | undefined {
  return landmarks[
    actor + '-' + look.collection + (look.hairstyle === 'buns' ? '-buns' : '')
  ];
}

type Color = readonly [number, number, number];
export type PlayerFace = {
  pins: Pins;
  cheeks: readonly [Color, Color];
  lip: Color;
  shades: boolean;
};

/** Sample the dyed art while its row data is already available. Use median
 * samples beside the eyes and mouth so specular highlights and
 * isolated edge pixels don't tint the skin when the eyes close. */
export function faceColors(
  actor: number,
  look: Look,
  p: ImageData,
  b: FrameBox,
): PlayerFace | undefined {
  const pins = playerLandmarks(actor, look);
  if (!pins) return;
  function sample(x: number, y: number): Color {
    const u = Math.round(b.x + b.w / 2 + (x * b.h) / 300),
      v = Math.round(b.y + (y * b.h) / 300);
    const pixels: number[] = [];
    for (let dy = -2; dy <= 2; dy++)
      for (let dx = -3; dx <= 3; dx++) {
        const k = ((v + dy) * p.width + u + dx) * 4;
        if (p.data[k + 3] > 170) pixels.push(k);
      }
    pixels.sort((a, b) => p.data[a + 1] - p.data[b + 1]);
    const mid = pixels[Math.floor(pixels.length / 2)];
    return mid === undefined
      ? [250, 207, 166]
      : [p.data[mid], p.data[mid + 1], p.data[mid + 2]];
  }
  const [lx, ly, rx, ry, x, y] = pins;
  // Sample both sides above the smile: directly below, some paintings
  // already include a strong lower-lip shadow.
  const left = sample(x - 8, y - 4),
    right = sample(x + 8, y - 4);
  const average = (i: number) => Math.round((left[i] + right[i]) / 2);
  return {
    pins,
    cheeks: [sample(lx + 2, ly + 12), sample(rx - 2, ry + 12)],
    lip: [average(0), average(1), average(2)],
    shades: look.glasses === 'sun',
  };
}

export function playerBlink(actor: number, seconds: number) {
  // Alternate a shorter and a longer natural pause. Different phases prevent
  // a row of friends from blinking together when a room first opens.
  const period = 6.9 + (actor % 4) * 0.29;
  const t = (Math.max(0, seconds) + actor * 1.37) % period;
  return (t > 2.6 && t < 2.75) || (t > period - 0.63 && t < period - 0.48);
}
function oval(
  c: C,
  x: number,
  y: number,
  a: number,
  b: number,
  ink: string | CanvasGradient,
) {
  c.fillStyle = ink;
  c.beginPath();
  c.ellipse(x, y, a, b, 0, 0, Math.PI * 2);
  c.fill();
}
function blend(
  c: C,
  color: Color,
  x: number,
  y: number,
  w: number,
  h: number,
  center: number,
) {
  c.save();
  c.translate(x, y);
  c.scale(w, h);
  const g = c.createRadialGradient(0, 0, 0, 0, 0, 1);
  const value = 'rgba(' + color.join(',') + ',';
  g.addColorStop(0, value + '1)');
  g.addColorStop(center, value + '1)');
  g.addColorStop(1, value + '0)');
  oval(c, 0, 0, 1, 1, g);
  c.restore();
}
function line(c: C, path: string, color: string, width: number) {
  c.lineWidth = width;
  c.strokeStyle = color;
  c.stroke(new Path2D(path));
}
type Source = { c: HTMLCanvasElement; body: FrameBox };

/** The lens rim and lashes lie outside this small oval. Moving just the
 * painted iris keeps each friend's original eye colour and highlights. */
function glance(
  c: C,
  source: Source,
  x: number,
  y: number,
  look: number,
  down: boolean,
) {
  if (Math.abs(look) < 0.025 && !down) return;
  const b = source.body,
    scale = b.h / 300;
  const sx = b.x + b.w / 2 + (x - 10) * scale,
    sy = b.y + (y - 9) * scale;
  c.save();
  c.beginPath();
  c.ellipse(0, 0, 8.6, 6.7, 0, 0, Math.PI * 2);
  c.clip();
  c.drawImage(
    source.c,
    sx,
    sy,
    20 * scale,
    18 * scale,
    -10 + look * 13,
    down ? -8 : -9,
    20,
    18,
  );
  c.restore();
}

const cheekTints: Partial<Record<Reaction['face'], number>> = {
  shy: 1,
  fond: 0.84,
  jealous: 0.62,
  laugh: 0.65,
  smile: 0.45,
};

function eyes(
  c: C,
  source: Source,
  data: PlayerFace,
  mood: Reaction['face'] | undefined,
  closed: boolean,
  warmth: number,
  pose?: PortraitPose,
) {
  const [lx, ly, rx, ry] = data.pins;
  const lash = data.lip[1] < 135 ? '#2e1919' : '#49302a';
  const blush = mood ? cheekTints[mood] : undefined;
  for (const i of [0, 1] as const) {
    const x = i === 0 ? lx : rx,
      y = i === 0 ? ly : ry;
    c.save();
    c.translate(x, y);
    if (pose && !closed && !data.shades)
      glance(c, source, x, y, pose.glance, mood === 'shy' || mood === 'sorry');
    c.scale(i === 0 ? -1 : 1, 1);
    if (closed) {
      const happy = mood === 'laugh';
      blend(c, data.cheeks[i], 0, 1.1, 17, 13, 0.72);
      line(c, happy ? 'M-9 3Q1 -6 11 2' : 'M-9 1 Q1 7 11 0', lash, 2.6);
      line(c, happy ? 'M9 1L12 0' : 'M8 2L12 2', lash, 1.2);
    } else if (
      !data.shades &&
      (mood === 'wow' || mood === 'fond' || mood === 'smile')
    ) {
      oval(
        c,
        3,
        3,
        mood === 'wow' ? 2 : 1.25,
        mood === 'wow' ? 1.9 : 1.15,
        '#fff9d9ec',
      );
      oval(c, 1, 5, 0.7, 0.6, '#fffbe4');
    } else if (!data.shades && mood === 'sorry') {
      line(c, 'M-8 6Q0 10 7 7', '#e986705a', 2.6);
    } else if (!data.shades && mood === 'worried') {
      line(c, 'M2 9Q6 10 9 7', '#fcf9e8', 1.5);
      oval(c, 8, 8.5, 1.15, 1.45, '#eefbff');
    } else if (!data.shades && mood === 'jealous') {
      line(c, 'M-10 -5Q0 -7 10 -10', '#402b29', 2.1);
    }
    if (blush) {
      c.save();
      c.globalAlpha =
        Math.min(1, blush + warmth * 0.044) *
        (pose ? Math.min(1, pose.cheek * 8) : 1);
      const g = c.createRadialGradient(0, 0, 0, 0, 0, 1);
      g.addColorStop(0, '#f57172bd');
      g.addColorStop(0.6, '#f8787973');
      g.addColorStop(1, '#ff747300');
      c.translate(3.6, data.shades ? 19 : 13.5);
      c.scale(13, 6.5);
      oval(c, 0, 0, 1, 1, g);
      c.restore();
      if (mood === 'shy' || mood === 'fond')
        line(c, 'M0 15L2 12M4 15L6 12M8 15L10 12', '#b646516d', 1);
    }
    c.restore();
  }
}
function mouth(c: C, data: PlayerFace, mood: Reaction['face'], jaw: number) {
  const [, , , , x, y] = data.pins;
  c.save();
  c.translate(x, y);
  blend(c, data.lip, 0, 0.2, 16, 5.5, 0.76);
  const dark = data.lip[1] < 135 ? '#462126' : '#873e3b';
  const smile = mood === 'laugh' || mood === 'smile' || mood === 'fond';
  if (mood === 'laugh' || (smile && jaw > 0.15)) {
    if (mood !== 'laugh') c.scale(0.81, 0.35 + 0.45 * jaw);
    else c.scale(1, 0.88 + 0.24 * jaw);
    c.fillStyle = dark;
    c.fill(new Path2D('M-10 -2Q0 1 10 -2 Q7 8 0 8Q-7 8 -10 -2'));
    c.fillStyle = '#f99484';
    c.fill(new Path2D('M-6 5Q0 1 6 5Q0 10 -6 5'));
    c.fillStyle = '#fffbe8';
    c.fill(new Path2D('M-8 -1Q0 1 8 -1L7 1Q0 3 -7 1Z'));
  } else if (mood === 'wow' || jaw > 0.18) {
    const r = mood === 'wow' ? 4.1 + 1.2 * jaw : 1.4 + 2.3 * jaw;
    oval(c, 0, 0.7, r - 0.5, r, dark);
    oval(c, 0, 0.8 + 0.5 * r, 0.57 * r, 0.32 * r, '#e18a77');
  } else if (mood === 'sorry' || mood === 'worried') {
    line(c, 'M-7 2Q0 -2 7 2', dark, 1.5);
  } else if (mood === 'jealous') {
    line(c, 'M-6 1Q-3 -2 0 0Q3 -2 6 1', dark, 1.55);
  } else if (mood === 'think') {
    line(c, 'M-1 0Q2 1 8 -1', dark, 1.6);
  } else if (mood === 'calm') {
    line(c, 'M-7 0Q0 2 7 0', dark, 1.25);
  } else if (mood === 'shy') {
    line(c, 'M-6 0Q0 4 6 -1', dark, 1.6);
  } else {
    line(c, 'M-10 -1Q0 6 10 -1', dark, 1.7);
  }
  c.restore();
}

/** Paint directly on the destination in crown coordinates, never into a
 * cached body or outfit. Only front-facing, stationary figures use this. */
export function drawPlayerFace(
  c: C,
  source: Source,
  data: PlayerFace,
  reaction: Reaction | undefined,
  closed: boolean,
  pose?: PortraitPose,
) {
  c.lineCap = 'round';
  eyes(c, source, data, reaction?.face, closed, reaction?.warmth ?? 0, pose);
  if (reaction) mouth(c, data, reaction.face, pose?.jaw ?? 0);
}
