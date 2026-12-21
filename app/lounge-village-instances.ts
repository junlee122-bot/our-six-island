// Static scenery only. The game uses its own layout for collision and picking.
// A whole-map InstancedMesh normally submits every copy when even one tree
// is visible. Keep one draw call, with the camera's subset at the front.
import * as THREE from 'three';

type Batch = {
  mesh: THREE.InstancedMesh;
  matrices: Float32Array;
  bounds: THREE.Box3[];
  visible: Uint8Array;
  shadowCount: number;
};

type Window = {
  batches: Set<Batch>;
  skipped: THREE.InstancedMesh[];
  frustum: THREE.Frustum;
  shadow?: THREE.Frustum;
  dirty: boolean;
};
const windows = new WeakMap<THREE.Object3D, Window>();
const viewProjection = new THREE.Matrix4();
const next = new THREE.Frustum();

/** Register once after placement. Matrices are in map coordinates, and
 * neither the batch nor its parent groups move. No per-instance colours,
 * morphs or dynamic visibility. The loader owns the source geometry. */
export function trackVillageInstances(root: THREE.Object3D, mesh: THREE.InstancedMesh) {
  if (mesh.count < 2 || mesh.instanceColor || mesh.morphTexture) return () => {};
  let window = windows.get(root);
  if (!window) {
    window = { batches: new Set(), skipped: [], frustum: new THREE.Frustum(), dirty: true };
    windows.set(root, window);
  }
  if (!mesh.geometry.boundingBox) mesh.geometry.computeBoundingBox();
  // Keep the FULL bounds even when the camera subset is empty: a tree
  // just off screen can still cast a shadow into the view.
  if (!mesh.boundingSphere) mesh.computeBoundingSphere();
  const transform = new THREE.Matrix4();
  const bounds = Array.from({ length: mesh.count }, (_, i) => {
    mesh.getMatrixAt(i, transform);
    return mesh.geometry.boundingBox!.clone().applyMatrix4(transform);
  });
  const batch = {
    mesh, bounds,
    matrices: new Float32Array(mesh.instanceMatrix.array),
    visible: new Uint8Array(mesh.count).fill(1),
    shadowCount: mesh.count,
  };
  window.batches.add(batch);
  window.dirty = true;
  mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);

  // Three uploads the matrices before both passes. The full set remains
  // in the same buffer: only the draw count changes for a shadow pass.
  const before = mesh.onBeforeShadow.bind(mesh), after = mesh.onAfterShadow.bind(mesh);
  let visibleCount = mesh.count;
  mesh.onBeforeShadow = () => {
    visibleCount = mesh.count;
    mesh.count = batch.shadowCount;
  };
  mesh.onAfterShadow = () => { mesh.count = visibleCount; };
  function untrack() {
    if (!window?.batches.delete(batch)) return;
    mesh.removeEventListener('dispose', untrack);
    mesh.onBeforeShadow = before;
    mesh.onAfterShadow = after;
    mesh.count = bounds.length;
    mesh.instanceMatrix.array.set(batch.matrices);
    mesh.instanceMatrix.needsUpdate = true;
  }
  mesh.addEventListener('dispose', untrack);
  return untrack;
}

function moveWindow(current: THREE.Frustum, camera: THREE.OrthographicCamera) {
  next.setFromProjectionMatrix(viewProjection.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse));
  let moved = false;
  for (let i = 0; i < 6; i++) {
    const plane = next.planes[i], old = current.planes[i];
    // Round OUT to half-unit cells, never through a visible instance.
    // Small camera corrections in the same cell require no buffer work.
    plane.constant = Math.ceil(plane.constant * 2) / 2 + 0.0001;
    if (old.constant !== plane.constant || old.normal.distanceToSquared(plane.normal) > 1e-16)
      moved = true;
  }
  if (moved) current.copy(next);
  return moved;
}

/** Run after camera.updateMatrixWorld(), before rendering the map.
 * The village caches a single shadow for the island. Districts instead
 * have a moving sun, so only keep the nearby shadow casters there. */
export function updateVillageInstances(root: THREE.Object3D, camera: THREE.OrthographicCamera, sun?: THREE.DirectionalLight) {
  const window = windows.get(root);
  if (!window) return;
  let moved = moveWindow(window.frustum, camera);
  if (sun?.castShadow) {
    sun.updateWorldMatrix(true, false);
    sun.target.updateWorldMatrix(true, false);
    sun.shadow.updateMatrices(sun);
    window.shadow ??= new THREE.Frustum();
    if (moveWindow(window.shadow, sun.shadow.camera)) moved = true;
  } else if (window.shadow) {
    window.shadow = undefined;
    moved = true;
  }
  if (!moved && !window.dirty) return;
  window.dirty = false;
  for (const batch of window.batches) {
    const { mesh, matrices, bounds, visible } = batch;
    let changed = false, count = 0;
    for (let i = 0; i < bounds.length; i++) {
      const inside = window.frustum.intersectsBox(bounds[i])
        ? 1
        : window.shadow && !window.shadow.intersectsBox(bounds[i]) ? 0 : 2;
      if (inside === 1) count++;
      if (visible[i] !== inside) {
        visible[i] = inside;
        changed = true;
      }
    }
    if (!changed) continue;
    const target = mesh.instanceMatrix.array;
    let front = 0, caster = count;
    for (let i = 0; i < bounds.length; i++) {
      if (!visible[i]) continue;
      const to = (visible[i] === 1 ? front++ : caster++) * 16;
      for (let j = 0; j < 16; j++) target[to + j] = matrices[i * 16 + j];
    }
    mesh.count = front;
    batch.shadowCount = caster;
    mesh.instanceMatrix.needsUpdate = true;
  }
}

/** Three still sorts and sets up the material of an empty batch. Skip
 * those submissions on color-only frames. During a shadow refresh the
 * original batch remains visible to the directional light. */
export function renderVillage(
  renderer: THREE.WebGLRenderer, scene: THREE.Scene, camera: THREE.OrthographicCamera, root: THREE.Object3D,
) {
  const window = windows.get(root);
  const shadow = renderer.shadowMap;
  if (!window || (shadow.enabled && (shadow.autoUpdate || shadow.needsUpdate))) {
    renderer.render(scene, camera);
    return;
  }
  const skipped = window.skipped;
  for (const { mesh } of window.batches) {
    if (mesh.count || !mesh.visible || mesh.children.length) continue;
    mesh.visible = false;
    skipped.push(mesh);
  }
  try {
    renderer.render(scene, camera);
  } finally {
    for (const mesh of skipped) mesh.visible = true;
    skipped.length = 0;
  }
}

/** One static model at the origin, repeated at these points or transforms.
 * The model cache owns the materials and geometry. Its callers own only
 * the instance matrices (dispose each returned mesh on district exit). */
export function addVillageCopies(
  root: THREE.Object3D,
  object: THREE.Object3D,
  points: readonly ({ x: number; z: number } | THREE.Matrix4)[],
  name: string,
  shadows?: boolean,
) {
  const copies: THREE.InstancedMesh[] = [];
  const m = new THREE.Matrix4();
  object.updateMatrixWorld(true);
  object.traverse((source) => {
    if (!(source instanceof THREE.Mesh)) return;
    const mesh = new THREE.InstancedMesh(source.geometry, source.material, points.length);
    mesh.name = name;
    mesh.castShadow = shadows ?? source.castShadow;
    mesh.receiveShadow = shadows ?? source.receiveShadow;
    points.forEach((p, i) => {
      if (p instanceof THREE.Matrix4) m.copy(p);
      else m.makeTranslation(p.x, 0, p.z);
      m.multiply(source.matrixWorld);
      mesh.setMatrixAt(i, m);
    });
    trackVillageInstances(root, mesh);
    root.add(mesh);
    copies.push(mesh);
  });
  return copies;
}
