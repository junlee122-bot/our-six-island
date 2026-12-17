import type { Look, Separates } from './lounge-look.ts';
import { depthStep, RIG_POSES } from './lounge-gait.ts';
import {
  forearm,
  materials,
  shirt,
  sneaker,
  trousers,
  trunk,
  upperArm,
  type View,
} from './lounge-layer-art.ts';
import { TURN_FLOOR, TURN_HEIGHT, TURN_WIDTH } from './lounge-turn.ts';

type C = CanvasRenderingContext2D;
type Pose = 'walk' | 'run' | 'idle';
type Frame = {
  c: HTMLCanvasElement;
  body: { x: number; y: number; w: number; h: number };
};

// Trace each original face just once. Long hair has a second contour behind
// the body, so changing a sleeve cannot cut the hair or expose the old shirt.
const faces: Record<number, Record<View, string>> = {
  0: {
    front: 'M12 0H228V136L150 135L130 127L120 126L110 127L92 135H12Z',
    side: 'M10 0H230V142L155 140L139 141L139 151Q133 151 126 149L119 144L102 149L10 155Z',
    back: 'M10 0H230V144L150 144Q120 148 87 144H10Z',
  },
  1: {
    front:
      'M8 0H232V147H162Q157 135 134 131L126 126L120 127L111 126L104 131Q82 135 80 146H8Z',
    side: 'M8 0H232V140H139L131 136H116L113 143Q105 147 101 157L8 164Z',
    back: 'M8 0H232V156L153 147L140 153L120 155L99 153L87 147L8 156Z',
  },
  3: {
    front: 'M18 0H222V134H145L132 130L120 129L108 131L88 134H18Z',
    side: 'M8 0H232V143H134L126 139L106 142L8 149Z',
    back: 'M8 0H232V136L138 135Q119 141 102 135H8Z',
  },
  4: {
    front: 'M10 0H230V137H147L130 130H111L92 137H10Z',
    side: 'M10 0H230V139H134L127 136L106 141L10 145Z',
    back: 'M10 0H230V141L144 140Q120 146 96 140H10Z',
  },
  5: {
    front: 'M10 0H230V134H142L132 130L120 130L106 131L99 134H10Z',
    side: 'M10 0H230V140H133L127 137L106 140L10 144Z',
    back: 'M10 0H230V140L137 137Q120 142 103 137H10Z',
  },
  6: {
    front: 'M10 0H230V126L132 126Q120 132 108 126L10 126Z',
    side: 'M10 0H230V141H135L128 137L106 139L10 143Z',
    back: 'M10 0H230V136L140 137Q120 142 100 137H10Z',
  },
  7: {
    front: 'M15 0H222V117H154Q118 133 87 117H15Z',
    side: 'M14 0H225V132L147 135L124 132L98 134H14Z',
    back: 'M20 0H220V132L144 132Q120 137 97 132H20Z',
  },
  2: {
    front: 'M5 0H235V128L157 128L132 124Q120 130 110 125L83 128H5Z',
    side: 'M8 0H235V135L140 136L116 132L103 137H8Z',
    back: 'M7 0H235V220L171 216Q165 222 155 224Q120 232 87 224L73 216H7Z',
  },
};
const buns: Record<View, string> = {
  front: 'M0 0H240V137H150L131 134Q120 136 109 134L89 137H0Z',
  side: 'M0 0H240V143H141L137 148L119 142H0Z',
  back: 'M0 0H240V137H136L120 139L103 137H0Z',
};
const longHair = {
  front:
    'M5 100H99L90 136L75 151L60 186L59 215L64 224L5 236Z M235 100H141L150 136L165 151L180 186L181 215L176 224L235 236Z',
  side: 'M0 90H109L105 146L95 164L88 222L90 239Q84 248 71 252Q60 258 36 258H0Z',
};

/** Body coordinates are on the same 240 × 320 grid as the turnaround art.
 * The source may be a high-resolution original or a dyed side/back cell. */
function head(c: C, source: Frame, outline: string) {
  const { body } = source;
  c.save();
  c.clip(new Path2D(outline));
  c.translate(TURN_WIDTH / 2, TURN_FLOOR - TURN_HEIGHT);
  const scale = TURN_HEIGHT / body.h;
  c.scale(scale, scale);
  c.drawImage(source.c, -body.x - body.w / 2, -body.y);
  c.restore();
}

export function drawLayers(
  c: C,
  source: Frame,
  actor: number,
  look: Look,
  s: Separates,
  view: View,
  mode: Pose,
  frame: number,
  nape?: HTMLCanvasElement,
) {
  const side = view === 'side',
    back = view === 'back';
  const u = frame / RIG_POSES,
    run = mode === 'run',
    moving = mode !== 'idle';
  const cycle = 2 * Math.PI * u;
  const stride = moving ? Math.cos(cycle) : 0;
  const bob = depthStep(mode, u, 0).bob * TURN_HEIGHT;
  const hip = 206 - bob;
  const narrow = actor === 2 || actor === 0;
  const width = narrow ? 0.93 : 1;
  const lean = side ? (run ? 0.084 : moving ? 0.03 : 0) : 0;
  const palette = materials(s, look.skinColor);
  const face = (look.hairstyle === 'buns' ? buns : faces[actor])[view];

  c.save();
  c.lineCap = 'round';
  c.lineJoin = 'round';
  function upperSpace() {
    c.translate(120, hip);
    c.rotate(lean);
    c.translate(0, -206);
  }
  function hair(outline: string) {
    c.save();
    upperSpace();
    c.translate(-120, 0);
    head(c, source, outline);
    c.restore();
  }

  // Feet remain locked to the ground through the support part of the cycle.
  // The passing knee flexes independently from the ankle in profile.
  function leg(index: number) {
    const sign = index === 0 ? -1 : 1;
    const step = depthStep(mode, u, back ? 1 - index : index);
    const swing = moving ? Math.max(0, Math.sin(cycle) * sign) : 0;
    const p =
      side && index === 1 ? materials(s, look.skinColor, 0.76) : palette;
    const reach = side ? -sign * stride * (run ? 37 : 23) : sign * 5;
    const lift = side ? swing * (run ? 27 : 15) : step.rise * 300;
    const height = TURN_FLOOR - lift - hip;
    const x = 120 + (side ? sign * 3 : sign * 16.5 * width);
    const angle = side ? swing * (run ? 0.42 : 0.23) : 0;
    const knee = side ? swing * (run ? 16 : 9) : 0;
    c.save();
    c.translate(x, hip);
    function shoe() {
      c.save();
      c.translate(reach, height);
      c.rotate(angle);
      c.scale(width * (side ? 1 : sign), 1);
      sneaker(c, s, view, p);
      c.restore();
    }
    const shorts = s.lower === 'shorts';
    if (!shorts) shoe();
    c.save();
    const dy = height - 23;
    c.transform(
      (side ? 1 : sign) * width,
      0,
      (reach + 23 * Math.sin(angle)) / 84,
      dy / 84,
      0,
      0,
    );
    trousers(c, s, view, p, knee);
    c.restore();
    if (shorts) shoe();
    c.restore();
  }

  function arm(index: number) {
    const sign = index === 0 ? -1 : 1;
    const a = side ? stride * -sign : stride * sign * (back ? -1 : 1);
    const bend = side ? (run ? 1.06 : moving ? 0.42 : 0.08) : 0;
    const swing = side
      ? a * (run ? 0.7 : 0.45) + bend * 0.43
      : -sign * (0.18 + Math.max(a, 0) * (run ? 0.14 : 0.07));
    const p =
      side && index === 1 ? materials(s, look.skinColor, 0.81) : palette;
    c.save();
    upperSpace();
    c.translate(side ? (index === 0 ? -5 : 7) : sign * 31 * width, 156);
    c.rotate(swing);
    c.scale(
      width * (side ? 1 : sign),
      side ? 0.96 : 1 - Math.max(-a, 0) * (run ? 0.19 : 0.1),
    );
    upperArm(c, s, p, view);
    c.translate(0, 34);
    c.rotate(-bend);
    forearm(c, s, p);
    c.restore();
  }

  if (actor === 2 && !back) {
    if (nape) {
      c.save();
      upperSpace();
      if (side) {
        c.translate(-49, 17);
        c.scale(0.6, 1);
      } else c.scale(0.82, 1);
      c.translate(-120, 0);
      c.beginPath();
      c.rect(0, side ? 118 : 111, 240, 135);
      c.clip();
      c.clip(new Path2D(faces[2].back));
      c.drawImage(nape, 0, 0);
      c.restore();
    }
    hair(longHair[view]);
  }
  if (side) {
    leg(1);
    arm(1);
    leg(0);
  } else {
    leg(0);
    leg(1);
    arm(0);
    arm(1);
  }
  c.save();
  upperSpace();
  c.scale(width, 1);
  trunk(c, view, palette);
  shirt(c, s, view, palette);
  c.restore();
  if (side) arm(0);
  hair(face);
  c.restore();
}
