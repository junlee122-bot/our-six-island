import { colorRgb } from './lounge-color.ts';
import { SEPARATE_WASHES, TOP_COLORS, type Separates } from './lounge-look.ts';
import type { Turn } from './lounge-turn.ts';

export type View = 'front' | Turn;
type C = CanvasRenderingContext2D;
type Fill = string | CanvasGradient;
const outline = '#31232bd4',
  shadow = '#42273132',
  glint = '#fff6d861';
const rib = '#ffefd6';

// One palette for each material. Shadows on the far side of a stride are
// applied to the material, never to a rectangular area of the finished sprite.
function material(hex: string, light: number) {
  const [r, g, b] = colorRgb(hex);
  const tint = (amount: number) =>
    'rgb(' +
    [r, g, b]
      .map((n, i) =>
        Math.round(
          Math.max(
            0,
            Math.min(
              255,
              (amount > 0 ? n + (255 - n) * amount : n * (1 + amount)) * light +
                (i === 2 ? 5 : 0),
            ),
          ),
        ),
      )
      .join(',') +
    ')';
  return {
    edge: tint(-0.5),
    dark: tint(-0.24),
    mid: tint(0),
    lit: tint(0.17),
    shine: tint(0.42),
  };
}
type Cloth = ReturnType<typeof material>;
export function materials(s: Separates, skinColor?: string, light = 1) {
  return {
    skin: material(skinColor ?? '#f6c096', light),
    top: material(TOP_COLORS.find((x) => x.id === s.color)!.hex, light),
    pants: material(SEPARATE_WASHES.find((x) => x.id === s.wash)!.hex, light),
    shoe: material(
      { ivory: '#f1e7d6', black: '#39363a', high: '#344461' }[s.shoes],
      light,
    ),
    cream: material('#fff3da', light),
  };
}
type Palette = ReturnType<typeof materials>;

function path(
  c: C,
  d: string,
  fill?: Fill,
  ink: string | undefined = outline,
  w = 1.25,
) {
  const p = new Path2D(d);
  if (fill) {
    c.fillStyle = fill;
    c.fill(p);
  }
  if (ink) {
    c.strokeStyle = ink;
    c.lineWidth = w;
    c.stroke(p);
  }
}
function line(c: C, d: string, color: string, w = 1) {
  path(c, d, undefined, color, w);
}
function patch(c: C, d: string, color: Fill) {
  path(c, d, color, '');
}
function sheen(c: C, t: Cloth, r: number) {
  const f = c.createLinearGradient(-r, 0, r, 0);
  f.addColorStop(0, t.dark);
  f.addColorStop(0.19, t.mid);
  f.addColorStop(0.61, t.lit);
  f.addColorStop(0.81, t.mid);
  f.addColorStop(1, t.dark);
  return f;
}
function dot(c: C, x: number, y: number, r: number, color: string) {
  c.fillStyle = color;
  c.beginPath();
  c.arc(x, y, r, 0, Math.PI * 2);
  c.fill();
}

/** The same neck and torso connect to the arm and leg pivots for every
 * garment. All wardrobe options cover this neutral undershirt. */
export function trunk(c: C, view: View, p: Palette) {
  c.save();
  if (view === 'side') c.scale(0.77, 1);
  path(
    c,
    'M-12 115L12 115L13 139Q27 143 28 156L25 205L-25 205L-28 156Q-28 143 -13 139Z',
    sheen(c, p.skin, 14),
    p.skin.edge,
  );
  patch(c, 'M-12 120H12V134Q-2 138 -12 133Z', p.skin.dark);
  path(c, 'M-16 144Q0 159 16 144L28 151L25 205H-25L-28 151Z', rib);
  c.restore();
}

/** Sleeves are fitted onto the underlying arm in arm-local space. */
export function upperArm(c: C, s: Separates, p: Palette, view: View) {
  const t = s.upper === 'varsity' ? p.cream : p.top;
  path(
    c,
    'M-9 -2Q0 -12 9 -1L10 36Q0 48 -10 36Z',
    sheen(c, p.skin, 10),
    p.skin.edge,
  );
  if (s.upper === 'tee') {
    path(c, 'M-10 -4Q1 -17 11 -3L15 22Q2 26 -15 23Z', sheen(c, t, 15));
    line(c, 'M-14 19Q0 21 14 18', shadow, 1.3);
    line(c, 'M-8 4Q-6 13 3 15', shadow, 1.5);
    return;
  }
  path(
    c,
    'M-12 -4Q-5 -16 8 -9Q15 -4 14 11L15 27L13 31L15 36Q12 43 1 44Q-11 44 -14 37L-13 30L-15 27Z',
    sheen(c, t, 15),
  );
  patch(c, 'M-14 27L-1 33L-10 33L2 40Q-13 41 -14 35L-12 31Z', shadow);
  line(c, 'M-8 -4Q0 -9 7 -5M11 20L12 25', glint, 1.5);
  if (view === 'side' && s.upper === 'varsity') {
    path(c, 'M-6 6Q0 4 7 6V14Q6 19 0 21Q-6 19 -6 14Z', p.top.mid, p.top.edge);
    line(c, 'M-3 10H4M-3 13H3', rib, 1.35);
  }
}
export function forearm(c: C, s: Separates, p: Palette) {
  const t = s.upper === 'varsity' ? p.cream : p.top;
  path(
    c,
    'M-10 -1L10 -1Q11 14 8 27L7 33L-8 32Z',
    sheen(c, p.skin, 10),
    p.skin.edge,
  );
  // A tucked thumb and curled fingers keep the hand small at game scale.
  path(
    c,
    'M-8 24Q0 21 8 25L10 35Q11 44 6 45Q-3 47 -7 43Q-10 41 -9 36Q-14 34 -11 29Z',
    sheen(c, p.skin, 10),
    p.skin.edge,
  );
  line(c, 'M-10 36Q-6 36 -6 31M-4 40L-3 44M1 41L2 45M6 40L6 44', shadow, 1.3);
  if (s.upper === 'tee') {
    patch(c, 'M-9 -2H9Q9 5 4 7Q-5 6 -9 0Z', sheen(c, p.skin, 10));
    return;
  }
  path(
    c,
    'M-13 -3L13 -2Q17 4 15 9L16 14L13 21Q13 24 9 25L-10 25L-15 18L-14 15L-16 10Z',
    sheen(c, t, 16),
  );
  patch(c, 'M-13 -8Q0 -4 13 -7L13 1L-13 3Z', sheen(c, t, 14));
  patch(c, 'M-15 12L-2 17L-12 17L2 21L-12 21Z', shadow);
  line(c, 'M6 11L14 8M-9 6L1 10', shadow, 1.5);
  path(c, 'M-11 20Q0 23 11 20L10 28Q1 31 -10 28Z', sheen(c, p.top, 11));
  line(c, 'M-10 24Q0 27 10 24', s.upper === 'varsity' ? rib : shadow, 1.5);
}

/** The pivots are shared. Only the seam, hood, fronts and pockets differ. */
export function shirt(c: C, s: Separates, view: View, p: Palette) {
  const t = p.top,
    side = view === 'side',
    back = view === 'back',
    jacket = s.upper === 'varsity';
  c.save();
  if (side) c.scale(0.87, 1);
  if (s.upper === 'tee') {
    path(
      c,
      'M-16 137Q0 153 16 137L31 145Q38 149 35 168L34 192L36 208Q14 214 -5 212L-34 210L-33 196L-35 163Q-39 147 -26 143Z',
      sheen(c, t, 36),
    );
    line(
      c,
      'M-33 205Q-7 210 33 205M-32 174L-26 196M31 186L26 199',
      shadow,
      1.35,
    );
    line(c, 'M-16 138Q0 155 16 138', t.dark, 4);
    line(c, 'M-16 137Q0 152 16 137', glint, 1.4);
    if (view === 'front') {
      line(c, 'M15 173L14 164', '#563e2f', 1.4);
      path(c, 'M14 167Q7 167 7 161Q15 161 14 167Z', '#aec978', '#35492b', 0.85);
      path(
        c,
        'M14 168Q14 160 22 160Q22 167 14 168Z',
        '#e4e795',
        '#35492b',
        0.85,
      );
    }
    c.restore();
    return;
  }
  path(
    c,
    'M-13 136Q0 147 13 136Q37 140 37 153L35 180Q40 187 37 196Q42 201 34 211Q5 218 -34 211Q-41 207 -38 197L-36 193Q-40 184 -35 175L-37 155Q-36 142 -13 136Z',
    sheen(c, t, 38),
  );
  patch(
    c,
    'M-36 158L-26 178L-30 175L-31 196L-18 202L-33 201L-21 209L-35 210L-37 199L-36 194L-38 186L-35 175Z',
    shadow,
  );
  patch(c, 'M37 183L32 195L18 202L32 200L27 205L36 201L36 192Z', shadow);
  path(c, 'M-34 207Q0 212 34 207L34 216Q0 222 -34 216Z', sheen(c, t, 34));
  line(c, 'M-33 211Q0 216 33 211', jacket ? rib : shadow, jacket ? 2 : 1);
  if (jacket) {
    if (view === 'front') {
      // Embroidered letter, snap fasteners and two angled welt pockets.
      line(c, 'M-2 146V218', t.edge, 3);
      line(c, 'M0 146V217', glint, 1.4);
      for (const y of [155, 171, 187, 203, 214]) {
        dot(c, -2, y, 2.4, t.edge);
        dot(c, -2, y - 0.65, 1.65, rib);
      }
      line(c, 'M-29 186L-18 199M28 186L18 199', t.edge, 5);
      line(c, 'M-29 185L-18 198M28 185L18 198', rib, 2.6);
      const badge =
        'M12 176V159H20C27 159 27 167 21 167C28 167 27 176 20 176Z M16 162V166H19Q23 164 19 162Z M16 169V173H20Q24 171 20 169Z';
      path(c, badge, '#fff3cf', t.edge, 0.95);
    }
    path(c, 'M-19 137L-16 132Q0 144 16 132L19 137Q0 157 -19 137Z', t.dark);
    line(c, 'M-16 136Q0 151 16 136', rib, 2);
  } else if (back) {
    path(
      c,
      'M-31 146Q-31 130 -13 132L21 133Q39 139 29 157Q17 178 0 182Q-18 177 -31 152Z',
      sheen(c, t, 32),
    );
    line(c, 'M0 141V179M-25 153Q-4 168 19 158', shadow, 1.3);
  } else if (side) {
    path(
      c,
      'M-12 135Q-41 129 -47 141Q-56 159 -33 175L-12 160L5 146Z',
      sheen(c, t, 35),
    );
    line(c, 'M-42 143Q-23 154 -18 143', shadow, 2);
    line(c, 'M26 183L38 198', t.dark, 2);
  } else {
    path(
      c,
      'M-27 201L-26 195Q-18 193 -17 183H17Q19 193 26 195L27 201Q0 206 -27 201Z',
      sheen(c, t, 27),
      t.dark,
      1.15,
    );
    line(c, 'M-25 197Q-16 194 -15 185M25 197Q16 194 15 185', glint, 1.7);
    path(
      c,
      'M-31 142Q-33 131 -18 129L0 142L18 129Q32 130 31 142Q18 153 1 155Q-24 152 -31 142Z',
      sheen(c, t, 31),
    );
    line(c, 'M-25 139Q-17 148 3 153L24 137', shadow, 1.65);
    for (const k of [-1, 1]) {
      dot(c, k * 10, 150, 2.5, t.edge);
      const d = k === 1 ? 'M10 150Q12 159 10 173' : 'M-10 150Q-13 162 -11 170';
      line(c, d, t.edge, 3.5);
      line(c, d, rib, 1.9);
    }
  }
  c.restore();
}

/** Leg-local coordinates. y=0 is the hip and 84 is the ankle.
 * The knee offset bends the seam and the calf together when the heel lifts. */
export function trousers(
  c: C,
  s: Separates,
  view: View,
  p: Palette,
  knee: number,
) {
  const t = p.pants;
  const skin = p.skin;
  const jeans = s.lower === 'jeans';
  if (s.lower === 'shorts') {
    path(
      c,
      `M-13 0L13 0 Q${13 + knee * 2} 45 9 77L-9 77 Q${-13 + knee * 2} 45 -13 0`,
      sheen(c, skin, 13),
      skin.edge,
    );
    path(
      c,
      `M${knee * 0.75 - 11} 63 Q${knee * 0.75} 65 ${knee * 0.75 + 11} 63 L10 88H-10Z`,
      sheen(c, p.cream, 11),
    );
    line(c, `M${knee * 0.7 - 10} 68h20`, t.mid, 2.4);
    path(
      c,
      `M-16 -4H16L${knee + 19} 32Q${knee} 37 ${knee - 19} 32Z`,
      sheen(c, t, 19),
    );
    line(c, `M${knee - 18} 28Q${knee} 32 ${knee + 18} 28`, t.dark, 1.5);
  } else {
    const w = jeans ? 20 : 14;
    path(
      c,
      `M-16 -4H16L${knee + 17} 36L${knee + 15} 41L${knee + 17} 46L${w - 1} 68L${w + 1} 74L${w} 84Q0 88 ${-w} 84L${-w} 78L${-w - 1} 73L${-w + 1} 67L${knee - 17} 46L${knee - 15} 42L${knee - 17} 36Z`,
      sheen(c, t, 18),
    );
    patch(
      c,
      `M${knee - 17} 36l20 7l-17 -1l8 5l-11 -1l2 -5Z M${-w} 66l19 9l-17 -3l10 7l-12 -3Z`,
      shadow,
    );
    line(c, `M${knee + 14} 41l-10 5M${w} 72l-11 5`, glint, 1.4);
    if (jeans) {
      line(c, `M-13 4L${knee - 13} 41L-16 78`, '#ebcdf274', 0.95);
      path(c, 'M-20 76Q0 81 20 76L20 84Q0 89 -20 84Z', t.lit, t.edge);
      line(c, 'M-18 79Q0 83 18 79', t.shine, 0.9);
    } else {
      line(c, `M-12 7L${knee - 12} 37L-11 69`, p.cream.mid, 2);
      path(c, 'M-14 74Q0 79 14 74L13 84L-13 84Z', t.dark);
    }
  }
  if (view === 'back') {
    path(c, 'M-11 11H10L9 23L0 27L-10 23Z', t.mid, t.edge, 0.9);
    line(c, 'M-9 15L0 19L9 15', t.shine);
  } else if (view === 'front' && s.lower !== 'joggers') {
    line(c, 'M6 8Q6 16 17 17', t.edge, 1.15);
    line(c, 'M7 9Q8 15 16 15', t.shine);
  }
}

/** Centre of sole is y=0 in every shoe, even the taller boot. */
export function sneaker(c: C, s: Separates, view: View, p: Palette) {
  const t = p.shoe,
    side = view === 'side',
    high = s.shoes === 'high',
    black = s.shoes === 'black';
  const sole = black ? '#242329' : p.cream.mid;
  const laces = high ? '#eb6249' : black ? '#a59484' : '#fffaf2';
  path(
    c,
    high ? 'M-13 -30Q0 -26 13 -30L14 -10H-14Z' : 'M-11 -26H11L12 -14H-12Z',
    sheen(c, t, 14),
  );
  if (side) {
    path(
      c,
      'M-18 -5L-17 -20Q-11 -16 -6 -19L5 -23L14 -17L26 -13Q32 -11 32 -5L29 -2H-14Z',
      sheen(c, t, 29),
    );
    path(
      c,
      'M-18 -7Q-4 -6 6 -8Q22 -5 32 -8V-3Q30 -1 22 0H-15Q-19 -1 -18 -7Z',
      sole,
    );
    line(c, 'M-13 -15L-6 -10L5 -15', t.dark, 2);
    line(c, 'M6 -21L4 -17M10 -19L8 -15M14 -16L12 -13', laces, 2.1);
    line(c, 'M20 -13Q17 -11 18 -8', t.edge);
    if (high) {
      dot(c, -10, -17, 4.5, rib);
      dot(c, -10, -17, 2, t.mid);
    }
  } else {
    path(
      c,
      'M-16 -4Q-18 -14 -12 -20L-9 -24Q0 -21 10 -24Q17 -17 17 -6L11 -3H-13Z',
      sheen(c, t, 17),
    );
    if (view === 'front') {
      patch(c, 'M-15 -9Q-12 -14 0 -14Q13 -15 16 -8L9 -6Z', t.lit);
      line(c, 'M-7 -21L7 -19M7 -21L-7 -18M-8 -16H8', laces, 1.65);
      line(c, 'M-13 -10Q0 -15 13 -10', t.dark);
    } else {
      line(c, 'M0 -22V-6', t.dark, 1.5);
      path(c, 'M-9 -20H9V-14H-9Z', high ? laces : t.lit, t.edge, 0.8);
    }
    path(c, 'M-17 -8Q0 -6 17 -8L17 -3Q14 0 0 0Q-16 0 -17 -3Z', sole);
    line(c, 'M-13 -4Q0 -2 13 -4', shadow, 0.85);
  }
}
