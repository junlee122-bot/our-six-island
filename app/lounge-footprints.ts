// A scene-local trail. Reuse the audio footfall (including its stride and
// terrain tests), never add a simulation timer or save positions to a profile.
import * as THREE from 'three';
import type { Surface } from './lounge-footsteps.ts';

type Point = { x: number; z: number };
const CAPACITY = 18;

function createStamps() {
  const shape = new THREE.PlaneGeometry(0.36, 0.56).rotateX(-Math.PI / 2);
  // Each print carries its birth time, lifetime, foot and ground type. Only
  // the clock uniform changes as it fades, even with a full trail.
  const marks = new THREE.InstancedBufferAttribute(new Float32Array(CAPACITY * 4), 4);
  shape.setAttribute('stamp', marks.setUsage(THREE.DynamicDrawUsage));
  const ink = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, toneMapped: false,
    // Modulate the lit ground underneath the sole, including the thin
    // raised edge. The same print falls into shadow as night arrives.
    blending: THREE.CustomBlending,
    blendSrc: THREE.DstColorFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
    blendSrcAlpha: THREE.ZeroFactor, blendDstAlpha: THREE.OneFactor,
    uniforms: { clockMs: { value: 0 } },
    vertexShader: `
      uniform float clockMs;
      attribute vec4 stamp;
      varying vec2 sole;
      varying vec2 strength;
      void main() {
        sole = (uv - 0.5) * vec2(2.0 * stamp.z, 2.0);
        float age = (clockMs - stamp.x) / max(1.0, stamp.y);
        strength = vec2(1.0 - smoothstep(0.25, 1.0, age), stamp.w);
        gl_Position = projectionMatrix * modelViewMatrix * instanceMatrix * vec4(position, 1.0);
      }`,
    fragmentShader: `
      varying vec2 sole;
      varying vec2 strength;
      // Rounded toe and a shorter heel, mirrored on alternate steps.
      float tread(vec2 p) {
        float toe = length((p - vec2(-0.06, 0.31)) / vec2(0.68, 0.54));
        float heel = length((p - vec2(0.09, -0.52)) / vec2(0.55, 0.33));
        return 1.0 - smoothstep(0.80, 1.08, min(toe, heel));
      }
      void main() {
        float imprint = tread(sole);
        float rim = max(tread(sole + vec2(0.11, 0.11)) - imprint, 0.0);
        vec3 shade = mix(vec3(0.59, 0.40, 0.24), vec3(0.31, 0.45, 0.61), strength.y);
        float depth = imprint * 0.46;
        gl_FragColor = vec4(shade * depth + vec3(0.13 * rim), depth) * strength.x;
      }`,
  });
  const mesh = new THREE.InstancedMesh(shape, ink, CAPACITY);
  mesh.name = 'footprints';
  mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  mesh.frustumCulled = false;
  mesh.renderOrder = -1;
  mesh.count = 0;
  return { mesh, marks };
}

export class FootprintTrail {
  private readonly scene: THREE.Object3D;
  private readonly area: string;
  private readonly expires = new Float64Array(CAPACITY);
  private readonly transform = new THREE.Matrix4();
  private stamps?: ReturnType<typeof createStamps>;
  private next = 0;
  count = 0;

  constructor(scene: THREE.Object3D, area: string) {
    this.scene = scene;
    this.area = area;
  }

  step(now: number, before: Point, point: Point, surface: Surface, winter: boolean) {
    if (this.area === 'mine' || this.area === 'offshore') return;
    const snow = winter && (surface === 'grass' || surface === 'dirt');
    if (!snow && surface !== 'sand') return;
    const dx = point.x - before.x, dz = point.z - before.z;
    const distance = Math.hypot(dx, dz);
    if (!distance || distance > 1.5) return; // never stamp a teleport
    if (!this.stamps) {
      this.stamps = createStamps();
      this.scene.add(this.stamps.mesh);
    }
    const { mesh, marks } = this.stamps;
    const i = this.next, side = i % 2 ? -1 : 1;
    const offset = side * 0.115 / distance;
    // Paths crossing the village beach top out at 0.105 + 0.11 / 2.
    const height = this.area === 'village' ? (surface === 'grass' ? 0.034 : 0.167) : 0.022;
    this.transform.makeRotationY(Math.atan2(-dx, -dz) - side * 0.08);
    this.transform.setPosition(point.x - dz * offset, height, point.z + dx * offset);
    mesh.setMatrixAt(i, this.transform);
    mesh.instanceMatrix.needsUpdate = true;
    const lifetime = snow ? 5400 : 4200;
    marks.setXYZW(i, now, lifetime, side, Number(snow));
    marks.needsUpdate = true;
    this.expires[i] = now + lifetime;
    this.next = (i + 1) % CAPACITY;
    mesh.count = Math.min(CAPACITY, mesh.count + 1);
  }

  tick(now: number, enabled: boolean) {
    if (!this.stamps?.mesh.count) return;
    const { mesh } = this.stamps;
    this.count = 0;
    if (enabled) {
      for (let i = 0; i < mesh.count; i++) if (this.expires[i] > now) this.count++;
    }
    mesh.visible = this.count > 0;
    if (!mesh.visible) this.next = mesh.count = 0;
    mesh.material.uniforms.clockMs.value = now;
  }

  dispose() {
    if (!this.stamps) return;
    const { mesh } = this.stamps;
    mesh.removeFromParent();
    mesh.geometry.dispose();
    mesh.material.dispose();
    mesh.dispose();
    this.stamps = undefined;
    this.next = this.count = 0;
  }
}
