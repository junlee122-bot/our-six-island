import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import { addVillageCopies, trackVillageInstances, updateVillageInstances } from '../app/lounge-village-instances.ts';
import { VillageBackdrop } from '../app/lounge-village-backdrop.ts';
import { VILLAGE_ORCHARD } from '../app/lounge-village-layout.ts';
import { VIEW_DIR } from '../app/lounge-village-camera.ts';

function camera(x, z, half = 10) {
  const c = new THREE.OrthographicCamera(-half, half, half, -half, 0.1, 250);
  c.position.set(x, VIEW_DIR.y * 70, z + VIEW_DIR.z * 70);
  c.lookAt(x, 0, z);
  c.updateMatrixWorld();
  return c;
}
function matrices(mesh) {
  const m = new THREE.Matrix4();
  return Array.from({ length: mesh.count }, (_, i) => {
    mesh.getMatrixAt(i, m);
    return m.elements.slice();
  });
}
function batch(root, xs) {
  const m = new THREE.InstancedMesh(new THREE.BoxGeometry(2, 3, 4), new THREE.MeshBasicMaterial(), xs.length);
  xs.forEach((x, i) => m.setMatrixAt(i, new THREE.Matrix4().makeTranslation(x, 1, 0)));
  m.castShadow = true;
  root.add(m);
  trackVillageInstances(root, m);
  return m;
}

test('camera compaction preserves the source coordinates, bounding sphere and offscreen shadows', () => {
  const root = new THREE.Group();
  const m = batch(root, [-40, 10.99, 0, 40]);
  const full = matrices(m), radius = m.boundingSphere.radius;
  const cam = camera(0, 0);
  updateVillageInstances(root, cam);
  assert.deepEqual(matrices(m), [full[1], full[2]], 'keep an overhanging edge');
  const version = m.instanceMatrix.version;
  updateVillageInstances(root, cam);
  updateVillageInstances(root, camera(.2, 0));
  assert.equal(m.instanceMatrix.version, version, 'unchanged subset was not reuploaded');
  m.onBeforeShadow();
  const byX = (a, b) => a[12] - b[12];
  assert.deepEqual(matrices(m).sort(byX), full.slice().sort(byX));
  m.onAfterShadow();
  assert.equal(m.count, 2);
  updateVillageInstances(root, camera(0, 60));
  assert.equal(m.count, 0);
  assert.equal(m.boundingSphere.radius, radius);
  m.onBeforeShadow();
  assert.equal(m.count, 4, 'empty camera subset still casts shadows');
  m.onAfterShadow();
  assert.equal(m.count, 0);
  updateVillageInstances(root, camera(40, 0));
  assert.deepEqual(matrices(m), [full[3]]);
  updateVillageInstances(root, camera(0, 0, 55));
  assert.deepEqual(matrices(m), full);
});

test('a moving district shadow camera keeps nearby casters without drawing the entire housing row', () => {
  const root = new THREE.Group(), m = batch(root, [-66, -16, 0, 18, 65]);
  const light = new THREE.DirectionalLight();
  light.castShadow = true;
  Object.assign(light.shadow.camera, { left: -21, right: 21, top: 21, bottom: -21, far: 90 });
  light.shadow.camera.updateProjectionMatrix();
  light.position.set(0, 22, 10);
  updateVillageInstances(root, camera(0, 0), light);
  assert.equal(m.count, 1);
  m.onBeforeShadow();
  assert.deepEqual(matrices(m).map(a => a[12]).sort((a, b) => a - b), [-16, 0, 18]);
  m.onAfterShadow();
  assert.equal(m.count, 1);
  light.position.x = light.target.position.x = 65;
  updateVillageInstances(root, camera(65, 0), light);
  m.onBeforeShadow();
  assert.deepEqual(matrices(m).map(a => a[12]), [65]);
  m.onAfterShadow();
  updateVillageInstances(root, camera(65, 0));
  m.onBeforeShadow();
  assert.equal(m.count, 5);
  m.onAfterShadow();
  assert.equal(m.count, 1);
});

test('late loads use the same camera; eviction restores original matrices and drops registration', () => {
  const root = new THREE.Group(), cam = camera(0, 0);
  const a = batch(root, [-41, 0, 41]);
  updateVillageInstances(root, cam);
  const b = batch(root, [21, 22]);
  updateVillageInstances(root, cam);
  assert.equal(a.count, 1);
  assert.equal(b.count, 0);
  a.dispose();
  assert.deepEqual(matrices(a).map(m => m[12]), [-41, 0, 41]);
  updateVillageInstances(root, camera(20, 0));
  assert.equal(a.count, 3);
  assert.equal(b.count, 2);
});

test('eight fruit trees use one fitted model, preserving nested transforms, shadows and shared materials', () => {
  const root = new THREE.Group(), source = new THREE.Group();
  source.scale.setScalar(1.5);
  source.position.y = .2;
  const trunk = new THREE.Mesh(new THREE.BoxGeometry(), new THREE.MeshStandardMaterial());
  trunk.position.set(.25, 2, .5);
  trunk.rotation.y = .3;
  trunk.castShadow = true;
  source.add(trunk);
  const [m] = addVillageCopies(root, source, VILLAGE_ORCHARD, 'trees');
  assert.equal(root.children.length, 1);
  assert.equal(m.count, VILLAGE_ORCHARD.length);
  assert.equal(m.geometry, trunk.geometry);
  assert.equal(m.material, trunk.material);
  assert.equal(m.castShadow, true);
  for (const [i, p] of VILLAGE_ORCHARD.entries()) {
    const expected = new THREE.Matrix4().makeTranslation(p.x, 0, p.z).multiply(trunk.matrixWorld);
    assert.deepEqual(matrices(m)[i], expected.elements.map(Math.fround));
  }
});

test('the village rim avoids all distant pines in the plaza and brings them back in the overview', () => {
  const root = new THREE.Group(), layer = new VillageBackdrop(root);
  const parts = layer.root.children.filter(o => o.isInstancedMesh);
  const count = () => parts.reduce((n, m) => n + m.count, 0);
  const all = count();
  assert.ok(all > 500);
  updateVillageInstances(root, camera(0, 0));
  assert.equal(count(), 0);
  updateVillageInstances(root, camera(0, -45));
  assert.ok(count() > 0 && count() < all / 3);
  updateVillageInstances(root, camera(0, 0, 130));
  assert.equal(count(), all);
  layer.dispose();
});
