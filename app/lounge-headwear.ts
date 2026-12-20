import type { Look } from './lounge-look.ts';

type View = 'front' | 'side' | 'back';
type Ctx = CanvasRenderingContext2D;
type Paint = string | CanvasGradient;

export function wearsHat(look: Look) {
  return look.hat === 'berry-beret' || look.hat === 'harbor-cap';
}

// Sample the hair roughly at the band. The full width includes shoulders,
// flowing locks and costume sleeves, none of which should move the crown.
// The original front sheet already has this pixel buffer for hair dyeing.
export function crownFit(
  image: ImageData,
  top: number,
  standingHeight: number,
  buns: boolean,
  view: View,
) {
  const unit = standingHeight / 300;
  const y = Math.round(top + 33 * unit);
  const alpha = (x: number) => image.data[4 * (y * image.width + x) + 3];
  let left = 0,
    right = image.width - 1;
  while (left < right && alpha(left) < 100) left++;
  while (right > left && alpha(right) < 100) right--;
  const width = (right - left + 1) / unit;
  const center = right > left ? (right + left + 1) / 2 : image.width / 2;
  // A smaller crown sits between the two knots. In profile only the near
  // knot is visible and the band tucks behind it toward the ear.
  const side = view === 'side';
  const size = buns
    ? side
      ? 109
      : 91
    : Math.max(111, Math.min(139, width + 5));
  return {
    x: center + (buns && side ? 14 * unit : 0),
    y: top + (buns ? (view === 'front' ? 2 : 8) : 0) * unit,
    sx: (size / 120) * unit,
    sy: (buns ? 0.87 : 1) * unit,
  };
}

// This pass runs once per cached look, before the rig cuts the figure into
// moving parts. The cap and hair therefore share even the side run's lean.
export function drawHeadwear(
  c: Ctx,
  look: Look,
  view: View,
  fit: ReturnType<typeof crownFit>,
) {
  const side = view === 'side',
    back = view === 'back';
  c.save();
  c.translate(fit.x, fit.y);
  c.scale(fit.sx, fit.sy);
  c.lineJoin = 'round';
  c.lineCap = 'round';
  function path(d: string, fill?: Paint, stroke?: Paint, width = 1.5) {
    const shape = new Path2D(d);
    if (fill) {
      c.fillStyle = fill;
      c.fill(shape);
    }
    if (stroke) {
      c.lineWidth = width;
      c.strokeStyle = stroke;
      c.stroke(shape);
    }
  }
  function sheen(...stops: string[]) {
    const g = c.createLinearGradient(-56, -12, 50, 48);
    stops.forEach((color, i) => g.addColorStop(i / (stops.length - 1), color));
    return g;
  }
  function button(x: number, y: number, r: number) {
    c.beginPath();
    c.arc(x, y, r, 0, Math.PI * 2);
    c.fillStyle = '#f4bd60';
    c.fill();
    c.lineWidth = 1.2;
    c.strokeStyle = '#693c35';
    c.stroke();
    c.beginPath();
    c.arc(x - r * 0.22, y - r * 0.32, r * 0.48, Math.PI, 1.85 * Math.PI);
    c.strokeStyle = '#ffefaf';
    c.stroke();
  }

  if (look.hairstyle === 'buns') {
    // Keep the foreground bun and the bow on top of the headwear.
    c.clip(
      new Path2D(
        side
          ? 'M-49 -20Q-16 14 -36 29L-31 36L-54 57V78H94V-20Z'
          : 'M-98 -20Q-36 -2 -43 21L-60 43V72H60V43L43 21Q36 -2 98 -20Z',
      ),
    );
  }
  const shadow = 'rgba(40,14,34,.24)';
  if (look.hat === 'berry-beret') {
    if (back) c.scale(-1, 1);
    const ink = '#532038';
    // Tilted wool crown, folded rim and a small stem on top.
    path('M-57 36Q-17 23 54 30L53 42Q4 38 -53 53Z', shadow);
    path(
      'M-56 30Q-10 19 55 27L54 39Q4 33 -54 49Z',
      sheen('#b34e65', '#9d3356', '#67203e'),
      ink,
    );
    path(
      'M-58 44C-73 40 -68 21 -48 11C-21 -3 18 -5 44 5Q74 16 55 34C27 26 -12 33 -58 44Z',
      sheen('#d96d77', '#e98487', '#bd465f', '#86223f'),
      ink,
      1.8,
    );
    path(
      'M-64 36Q-55 40 -29 32Q-50 35 -53 32C-38 32 12 16 41 22Q51 24 58 18L58 23L62 19Q62 25 54 33C19 26 -16 36 -57 43Q-63 42 -64 36Z',
      '#932b4b99',
    );
    path('M-48 22C-33 6 -2 4 21 5Q6 5 -9 10L-6 8Q-32 12 -48 22Z', '#ffb3a9b8');
    path('M-28 36Q-27 10 4 2M28 29Q33 10 7 2', undefined, '#85254080', 1);
    path('M2 3Q0 -4 4 -4L7 -3L7 3Q4 5 2 3Z', '#a83454', ink, 1.2);
    path('M-48 45Q-2 33 46 36', undefined, '#ed9290a6', 1);
    if (!back) {
      // Gold leaf pin above the temple.
      c.translate(side ? 23 : -39, side ? 16 : 24);
      path(
        'M-6 6Q-9 -4 0 -9Q4 -1 -6 6ZM-4 6Q0 -3 10 -2Q7 7 -4 6Z',
        '#efb359',
        '#783e38',
        1.1,
      );
      path('M-5 5L-1 -5M-4 6L6 1', undefined, '#ffecae', 1.2);
      button(-5, 7, 2.7);
    }
  } else {
    const ink = '#22223a';
    // Navy harbour cap. The visor disappears in the back view.
    path('M-55 30Q-5 20 55 32L55 49Q-10 43 -55 49Z', shadow);
    path(
      'M-58 35C-79 16 -51 -2 -4 -2C43 -3 79 11 58 35Q3 23 -58 35Z',
      sheen('#a1b4c8', '#657e9e', '#465e82', '#2a3855'),
      ink,
      1.8,
    );
    path('M-63 23Q-48 16 -2 16Q47 16 62 23L57 34Q10 24 -57 34Z', '#2837579e');
    path('M-52 14Q-28 -1 17 3Q-15 4 -33 11L-30 8Z', '#c1dcef8c');
    path('M-30 21Q-29 6 -5 -1M28 21Q21 4 1 -1', undefined, '#25335488', 1.1);
    path(
      'M-58 30Q0 17 58 30L56 45Q0 34 -56 45Z',
      sheen('#f4dcb7', '#fff6dc', '#ceb798'),
      ink,
    );
    path('M-57 34Q0 22 57 34L56 42Q0 30 -56 42Z', '#283755');
    if (back) {
      path('M-15 39L-15 31Q0 28 15 31L15 39Z', '#516788', ink, 1.2);
      button(-10, 35, 2.4);
      button(10, 35, 2.4);
    } else {
      path(
        side
          ? 'M1 40Q32 36 56 41Q90 43 79 49C64 57 26 47 1 40Z'
          : 'M-51 42Q-1 32 51 42C42 56 25 50 0 49C-25 50 -42 56 -51 42Z',
        sheen('#43546b', '#37435b', '#1e2132'),
        ink,
      );
      path(
        side ? 'M24 43Q48 50 71 48' : 'M-40 45Q-31 49 -16 47',
        undefined,
        '#afcddd88',
        1.5,
      );
      path(
        side ? 'M0 35Q22 29 53 35' : 'M-44 36Q0 26 44 36',
        undefined,
        '#fbc770',
        2,
      );
      button(side ? 0 : -44, 36, 3);
      if (!side) button(44, 36, 3);
      c.translate(side ? 48 : 0, side ? 28 : 22);
      if (side) c.scale(0.6, 1);
      button(0, 0, 9);
      path('M0 -7L2 -2L6 0L2 2L0 7L-2 2L-6 0L-2 -2Z', '#753f36');
      path('M0 -5L1 0L0 5L-1 0Z', '#fff5c4');
    }
  }
  c.restore();
}
