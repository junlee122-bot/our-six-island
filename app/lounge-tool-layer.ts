import * as THREE from 'three';
import { TOP_COLORS } from './character-style.ts';
import type { Look } from './lounge-look';
import type { LocomotionState } from './lounge-locomotion';
import { toolPose, type ToolActions, type ToolPose } from './lounge-tool-pose.ts';

const WIDTH = 480;
const HEIGHT = 384;
const BODY = 320;
const INK = '#372939';
type View = Pick<LocomotionState, 'direction' | 'facing'>;
type Pen = CanvasRenderingContext2D;

function line(ctx: Pen, color: string, width: number, x1: number, y1: number, x2: number, y2: number) {
  ctx.beginPath();
  ctx.moveTo(x1, y1);
  ctx.lineTo(x2, y2);
  ctx.lineWidth = width;
  ctx.strokeStyle = color;
  ctx.stroke();
}

function shape(ctx: Pen, path: string, fill: string, width = 3, stroke = INK) {
  const p = new Path2D(path);
  ctx.fillStyle = fill;
  ctx.fill(p);
  if (width) {
    ctx.lineWidth = width;
    ctx.strokeStyle = stroke;
    ctx.stroke(p);
  }
}

function drawCan(ctx: Pen) {
  shape(ctx, 'M-9 30 Q-27 -16 8 -6 Q28 -2 32 29 L23 29 Q16 2 3 2 Q-11 4 0 27Z', '#86d7c5');
  shape(ctx, 'M36 43 L87 -1 L96 7 L48 59 Z', '#78c8c3');
  shape(ctx, 'M83 3 L80 -11 Q100 -12 104 11 L90 10Z', '#f9ce70');
  shape(ctx, 'M-13 19 Q18 13 50 19 L48 61 Q20 72 -11 62 Z', '#5badad');
  shape(ctx, 'M-7 22 L1 22 L4 59 L-5 57Z', '#b1e6df', 0);
  shape(ctx, 'M36 20 L48 19 L46 60 L35 63Z', '#39818d', 0);
  shape(ctx, 'M-15 16 Q19 11 52 16 L51 23 L-15 23Z', '#f5ce7e');
  shape(ctx, 'M20 48 Q8 47 8 34 Q23 34 20 48 Q17 30 33 30 Q36 42 20 48', '#d5f0a3', 2);
}

function drawHead(ctx: Pen, tool: ToolPose['tool']) {
  line(ctx, INK, 15, -23, 0, 108, 0);
  line(ctx, '#bb7046', 9, -23, 0, 108, 0);
  line(ctx, '#fad598', 3, 10, -2, 97, -2);
  if (tool === 'axe') {
    shape(ctx, 'M89 -15 L110 -17 Q112 6 125 27 Q104 42 78 34 Q91 13 89 -15Z', '#778ca2');
    shape(ctx, 'M84 23 Q103 29 120 17 L125 27 Q104 42 78 34Z', '#d6ecf4', 2);
  } else if (tool === 'hoe') {
    shape(ctx, 'M91 -8 L106 -8 L111 25 L121 35 L88 41 L84 33 L96 26Z', '#7991a8');
    shape(ctx, 'M84 33 L113 28 L121 35 L88 41Z', '#e4f4f7', 2);
  } else {
    shape(ctx, 'M84 -45 Q132 0 84 47 L95 11 L95 -11 Z', '#7d94ae');
    shape(ctx, 'M101 19 L90 39 L99 10 L100 -10 L90 -36 Q112 0 101 19Z', '#d4ebf6', 0);
  }
  shape(ctx, 'M83 -9 L92 -10 L93 10 L83 9Z', '#edb55d', 2);
}

function drawArm(ctx: Pen, p: ToolPose, color: string) {
  const { shoulderX: sx, shoulderY: sy, elbowX: ex, elbowY: ey, handX: x, handY: y } = p;
  // The sleeve follows the equipped dye. A rolled cuff and leather gauntlet
  // let short and long sleeves share the same wrist and grip.
  line(ctx, INK, 25, sx, sy, ex, ey);
  line(ctx, color, 21, sx, sy, ex, ey);
  line(ctx, INK, 23, ex, ey, x, y);
  line(ctx, '#b9724d', 18, ex, ey, x, y);
  line(ctx, '#f8c379', 5, ex, ey - 4, x, y - 4);
  line(ctx, INK, 26, ex, ey, ex + (x - ex) * 0.12, ey + (y - ey) * 0.12);
  line(ctx, '#e4ad67', 21, ex, ey, ex + (x - ex) * 0.12, ey + (y - ey) * 0.12);
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(p.angle);
  if (p.tool === 'can') drawCan(ctx);
  else drawHead(ctx, p.tool);
  shape(ctx, 'M-13 -4 Q-12 -14 -3 -13 L8 -10 Q16 -7 12 6 Q9 17 -6 12 Q-15 10 -13 -4Z', '#dd965c');
  shape(ctx, 'M-11 -4 Q-9 -16 2 -13 L7 -7 Q7 1 -1 -2Z', '#ffcd88', 2);
  line(ctx, '#975037', 2, 3, 4, 12, 5);
  ctx.restore();
  if (p.pour > 0) {
    // Gravity stays vertical even as the spout tilts.
    const spoutX = x + Math.cos(p.angle) * 99;
    const spoutY = y + Math.sin(p.angle) * 99;
    for (let i = 0; i < 6; i++) {
      const t = (p.pour * 1.8 - i / 6) % 1;
      if (t <= 0) continue;
      const dx = spoutX + t * (12 + (i % 3) * 12);
      const dy = spoutY + 83 * t * t;
      line(ctx, '#478ac7', 8, dx, dy, dx + 2, dy + 6);
      line(ctx, '#c5faff', 5, dx, dy, dx + 2, dy + 6);
    }
  }
}

function compose(ctx: Pen, source: HTMLCanvasElement, look: Look, view: View, pose: ToolPose) {
  const side = view.direction === 'side';
  const back = view.direction === 'back';
  const sign = side ? view.facing : back ? -1 : 1;
  const width = (BODY * source.width) / source.height;
  const color = TOP_COLORS.find((c) => c.id === (look.layers?.color ?? look.top))?.hex ?? '#758ba2';
  ctx.clearRect(0, 0, WIDTH, HEIGHT);
  ctx.save();
  ctx.lineCap = ctx.lineJoin = 'round';
  ctx.translate(WIDTH / 2, 0);
  ctx.scale(sign, 1);
  if (back) drawArm(ctx, pose, color);
  // Cover the resting arm with the adjacent strip of the same outfit.
  // The canvas from loungeSprites remains intact for idle and other views.
  const start = side ? -19 : 31;
  const end = side ? 9 : 65;
  const h = 61;
  ctx.save();
  ctx.beginPath();
  ctx.rect(-width / 2, 0, width, BODY);
  ctx.rect(start, 175, end - start, h);
  ctx.clip('evenodd');
  ctx.scale(sign, 1);
  ctx.drawImage(source, -width / 2, 0, width, BODY);
  ctx.restore();
  ctx.save();
  ctx.scale(sign, 1);
  const ratio = source.height / BODY;
  const left = side ? 9 : 25;
  const span = side ? 19 : 6;
  const from = sign > 0 ? left : -left - span;
  const fill = side ? end - start : 4;
  const to = sign > 0 ? start : -start - fill;
  ctx.drawImage(source, source.width / 2 + from * ratio, 175 * ratio, span * ratio, h * ratio,
    to, 175, fill, h);
  // Long hair can fall *outside* both arms. Continue that lock over the
  // resting hand, leaving transparent pixels transparent on shorter cuts.
  if (!side) {
    const outer = sign > 0 ? end : -end - 14;
    ctx.drawImage(source, source.width / 2 + outer * ratio, 175 * ratio, 14 * ratio, h * ratio,
      sign > 0 ? start + fill : -end, 175, end - start - fill, h);
  }
  ctx.restore();
  if (!back) drawArm(ctx, pose, color);
  ctx.restore();
}

/** Only the active player's plane changes. It inherits the figure's exact
 * projection, transform and night tint, including on a moving carrier. */
export class ToolLayer {
  private host: HTMLElement;
  private actions?: ToolActions;
  private ignored?: ToolActions['current'];
  private mesh?: THREE.Mesh<THREE.PlaneGeometry, THREE.MeshBasicMaterial>;
  private pen?: Pen;
  private original?: THREE.MeshBasicMaterial;
  private stamp = '';

  constructor(host: HTMLElement, actions?: ToolActions) {
    this.host = host;
    this.actions = actions;
    this.ignored = actions?.current;
  }

  update(now: number, body: THREE.Mesh, canvas: HTMLCanvasElement, look: Look, view: View, disabled: boolean) {
    const swing = this.actions?.current;
    if (!swing || swing === this.ignored) return false;
    const pose = !disabled && toolPose(swing, now, view.direction === 'side', view.direction === 'back');
    if (!pose) {
      this.ignored = swing;
      return this.hide();
    }
    if (this.mesh && this.mesh.parent !== body) this.dispose();
    const material = body.material as THREE.MeshBasicMaterial;
    if (!this.mesh) {
      const c = document.createElement('canvas');
      c.width = WIDTH;
      c.height = HEIGHT;
      this.pen = c.getContext('2d')!;
      const texture = new THREE.CanvasTexture(c);
      texture.colorSpace = THREE.SRGBColorSpace;
      texture.minFilter = THREE.LinearFilter;
      texture.generateMipmaps = false;
      const { width, height } = (body.geometry as THREE.PlaneGeometry).parameters;
      const geo = new THREE.PlaneGeometry((width * WIDTH * canvas.height) / (BODY * canvas.width), (height * HEIGHT) / BODY);
      geo.translate(0, height * (0.97 - HEIGHT / (2 * BODY)), 0);
      const mat = new THREE.MeshBasicMaterial({ map: texture, transparent: true, alphaTest: 0.12, toneMapped: false });
      this.mesh = new THREE.Mesh(geo, mat);
      body.add(this.mesh);
    }
    const mesh = this.mesh;
    mesh.visible = true;
    mesh.material.color.copy(material.color);
    this.original = material;
    material.visible = false;
    const frame = pose.phase === 'ready' ? 0 : Math.floor((now - swing.start) * 0.03);
    const stamp = [swing.start, pose.tool, pose.phase, frame, material.map?.version, view.direction, view.facing].join(':');
    if (stamp === this.stamp) return false;
    this.stamp = stamp;
    compose(this.pen!, canvas, look, view, pose);
    mesh.material.map!.needsUpdate = true;
    this.host.dataset.tool = pose.tool;
    this.host.dataset.toolPose = pose.phase;
    return true;
  }

  private hide() {
    if (!this.original) return false;
    this.original.visible = true;
    this.original = undefined;
    this.mesh!.visible = false;
    this.stamp = '';
    delete this.host.dataset.tool;
    delete this.host.dataset.toolPose;
    return true;
  }

  dispose() {
    this.hide();
    this.mesh?.removeFromParent();
    this.mesh?.geometry.dispose();
    this.mesh?.material.map?.dispose();
    this.mesh?.material.dispose();
    this.mesh = undefined;
    this.pen = undefined;
  }
}
