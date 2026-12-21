import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { VillageValleyLayer } from '../app/lounge-village-valley.ts';
import { VILLAGE_VALLEY_PROPS, VILLAGE_LAKE, VILLAGE_FALLS, VILLAGE_ROCKS } from '../app/lounge-village-layout.ts';
import { updateVillageInstances } from '../app/lounge-village-instances.ts';
import { VALLEY_MODELS } from '../app/lounge-model-assets.ts';

const clustered = ['broadleafTree', 'smallPine', 'cobbleWall', 'meadowGrass', 'shrub', 'stonePaver', 'treeStump', 'graniteBoulder'];
const overview = new THREE.OrthographicCamera(-72, 72, 48, -48, 0.1, 180);
const close = new THREE.OrthographicCamera(-8, 8, 6, -6, 0.1, 180);
const center = { x: 0, z: 0 };
const model = () => new THREE.Group().add(new THREE.Mesh(
  new THREE.BoxGeometry(1.2, 2, 1.5), new THREE.MeshStandardMaterial(),
));
const load = async () => model();
async function settle(layer, point, camera, now) {
  for (let frames = 0; frames < 20; ++frames) {
    const requests = layer.near(point, camera, now);
    assert.ok(requests.length <= 2);
    if (!requests.length) return;
    await Promise.all(requests);
  }
  assert.fail('zone did not finish loading');
}
async function village() {
  const layer = new VillageValleyLayer(new THREE.Scene());
  await Promise.all(layer.loadAll(load, () => {}, load));
  await settle(layer, center, overview, 0);
  return layer;
}
const xy = (x, z) => [Math.fround(x), Math.fround(z)].join(',');

test('every village instance is kept exactly once with its geometry inside the full batch bounds', async () => {
  const { root } = await village();
  for (const model of [...clustered, 'pavilion']) {
    const expected = VILLAGE_VALLEY_PROPS
      .filter((p) => p.zone === 'village' && !p.yard && p.model === model && p.s !== 0)
      .map((p) => xy(p.x, p.z));
    const cells = root.getObjectByName('valley-village-' + model).children;
    assert.equal(cells.length, 1, model);
    const seen = [];
    for (const batch of cells) {
      assert.equal(batch.geometry, cells[0].geometry);
      assert.equal(batch.material, cells[0].material);
      assert.equal(batch.castShadow, !['meadowGrass', 'stonePaver'].includes(model));
      assert.ok(batch.receiveShadow && batch.frustumCulled);
      const bounds = batch.boundingSphere.clone();
      bounds.radius += 1e-5;
      for (let i = 0; i < batch.count; i++) {
        const m = new THREE.Matrix4();
        batch.getMatrixAt(i, m);
        seen.push(xy(m.elements[12], m.elements[14]));
        const sphere = batch.geometry.boundingSphere.clone().applyMatrix4(m);
        assert.ok(bounds.center.distanceTo(sphere.center) + sphere.radius <= bounds.radius, model);
      }
    }
    assert.deepEqual(seen.sort(), expected.sort(), model);
  }
});

test('plaza camera culls distant foliage and all batches keep their season tint on return', async () => {
  const layer = await village();
  const cam = new THREE.OrthographicCamera(-12, 12, 7, -7, 0.1, 180);
  cam.position.set(0, 30, 10);
  cam.up.set(0, 0, -1);
  cam.lookAt(0, 0, 10);
  cam.updateMatrixWorld();
  const frustum = new THREE.Frustum().setFromProjectionMatrix(
    new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse),
  );
  const cells = clustered.flatMap((m) => layer.root.getObjectByName('valley-village-' + m).children);
  const instances = () => cells.reduce((n, m) => n + m.count, 0);
  const total = instances();
  updateVillageInstances(layer.root.parent, cam);
  assert.ok(instances() > 0 && instances() < total / 2);
  assert.ok(cells.every(m => !m.count || frustum.intersectsObject(m)));
  overview.position.set(0, 50, 0);
  overview.up.set(0, 0, -1);
  overview.lookAt(0, 0, 0);
  overview.updateMatrixWorld();
  updateVillageInstances(layer.root.parent, overview);
  assert.equal(instances(), total);
  const leaves = layer.root.getObjectByName('valley-village-broadleafTree').children;
  for (const [season, color] of [['winter', 'd6e2df'], ['autumn', 'ffcf6a'], ['spring', 'ffffff']]) {
    layer.update({ season, plots: {} });
    assert.ok(leaves.every((m) => m.material.color.getHexString() === color));
  }
  assert.deepEqual(layer.near(center, overview, 1), []);
});

test('camera streams nearby kinds, visits all zones at map scale and releases only owned GPU resources', async () => {
  const layer = new VillageValleyLayer(new THREE.Scene());
  const requests = [], disposed = [], closed = [];
  const record = async url => {
    requests.push(url);
    const source = model(), mesh = source.children[0];
    const texture = new THREE.Texture({ width: 512, height: 512, close: () => closed.push(url) });
    mesh.material.map = mesh.material.emissiveMap = texture;
    for (const obj of [mesh.geometry, mesh.material, texture]) obj.addEventListener('dispose', () => disposed.push(url));
    return source;
  };
  await Promise.all(layer.loadAll(record, () => {}, record));
  await settle(layer, VILLAGE_LAKE, close, 10);
  const first = layer.loadedKinds(), firstBytes = layer.textureBytes();
  assert.ok(requests.includes(VALLEY_MODELS.ropeFence));
  assert.ok(!requests.includes(VALLEY_MODELS.valleyRocks));
  assert.equal(layer.pendingKinds(), 0);
  assert.equal(firstBytes, Math.round(first * 512 * 512 * 4 * 4 / 3));
  const fence = layer.root.getObjectByName('valley-lake-ropeFence').children[0];
  let released = 0;
  fence.addEventListener('dispose', () => ++released);
  await settle(layer, center, overview, 20);
  const all = layer.loadedKinds(), allBytes = layer.textureBytes();
  assert.ok(all > first && allBytes > firstBytes);
  assert.equal(all, new Set([...VILLAGE_VALLEY_PROPS.map(p => p.model), 'campChair']).size);
  assert.equal(requests.length, all, 'one source even for repeated chairs, stones and lights');
  assert.equal(layer.failedKinds(), 0);
  assert.ok(layer.activeCells() > all);
  await settle(layer, VILLAGE_FALLS, close, 50);
  await settle(layer, VILLAGE_LAKE, close, 1000);
  assert.equal(layer.root.getObjectByName('valley-lake-ropeFence').children[0], fence);
  assert.equal(disposed.length, 0, 'short trip retained warm resources');
  await settle(layer, VILLAGE_FALLS, close, 1200);
  for (let i = 0; i < all; i++) await settle(layer, VILLAGE_FALLS, close, 4000 + i);
  assert.equal(released, 1);
  assert.ok(!layer.root.getObjectByName('valley-lake-ropeFence'));
  assert.ok(layer.root.getObjectByName('valley-falls-valleyRocks'));
  assert.ok(layer.textureBytes() < allBytes);
  assert.equal(disposed.filter(url => url === VALLEY_MODELS.ropeFence).length, 3);
  assert.equal(closed.filter(url => url === VALLEY_MODELS.ropeFence).length, 1);
  assert.equal(disposed.length, 3 * (all - layer.loadedKinds()));
  for (const key of ['shrub', 'graniteBoulder', 'hanjiLantern'])
    assert.ok(!disposed.includes(VALLEY_MODELS[key]), 'never free a shop or growth layer asset');
  await settle(layer, VILLAGE_LAKE, close, 5100);
  assert.notEqual(layer.root.getObjectByName('valley-lake-ropeFence').children[0], fence);
  assert.equal(requests.filter(url => url === VALLEY_MODELS.ropeFence).length, 2);
  await settle(layer, center, overview, 5200);
  assert.equal(layer.loadedKinds(), all);
  assert.equal(layer.textureBytes(), allBytes);
});

test('leaving the camera while a model is in flight cannot resurrect an old zone', async () => {
  const layer = new VillageValleyLayer(new THREE.Scene());
  const gate = Promise.withResolvers();
  let unloaded = 0;
  const stale = model();
  stale.children[0].geometry.addEventListener('dispose', () => ++unloaded);
  await Promise.all(layer.loadAll(load, () => {}, url => url === VALLEY_MODELS.volcanicRock ? gate.promise : load()));
  const jobs = layer.near(VILLAGE_ROCKS, close, 0);
  assert.ok(jobs.length > 0 && jobs.length <= 2);
  const away = layer.near(VILLAGE_LAKE, close, 100);
  gate.resolve(stale);
  await Promise.all([...jobs, ...away]);
  await settle(layer, VILLAGE_LAKE, close, 200);
  assert.equal(unloaded, 1);
  assert.ok(!layer.root.getObjectByName('valley-rocks-volcanicRock'));
  assert.ok(layer.root.getObjectByName('valley-lake-ropeFence'));
});

test('short indoor visits remain warm, long ones release streamed models and restore the current season', async t => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const layer = await village();
  const all = layer.loadedKinds();
  const leaves = () => layer.root.getObjectByName('valley-village-broadleafTree');
  const first = leaves();
  layer.pause();
  t.mock.timers.tick(29999);
  await settle(layer, center, overview, 30000);
  t.mock.timers.tick(1000);
  assert.equal(leaves(), first);
  layer.pause();
  t.mock.timers.tick(30000);
  assert.equal(layer.loadedKinds(), 3, 'only assets shared with shops and growth remain');
  assert.equal(leaves(), undefined);
  layer.update({ season: 'autumn', plots: {} });
  await settle(layer, center, overview, 61000);
  assert.equal(layer.loadedKinds(), all);
  assert.notEqual(leaves(), first);
  assert.equal(leaves().children[0].material.color.getHexString(), 'ffcf6a');
});

test('transient failures retry only in range and re-entered assets have current lighting', async () => {
  const layer = new VillageValleyLayer(new THREE.Scene());
  let fences = 0;
  await Promise.all(layer.loadAll(load, () => {}, async url => {
    if (url === VALLEY_MODELS.ropeFence && ++fences === 1) throw Error('offline');
    return model();
  }));
  const when = performance.now();
  await assert.rejects(settle(layer, VILLAGE_LAKE, close, when), /offline/);
  assert.equal(layer.failedKinds(), 1);
  await settle(layer, VILLAGE_LAKE, close, when + 200);
  assert.equal(fences, 1);
  await settle(layer, VILLAGE_ROCKS, close, when + 10000);
  assert.equal(fences, 1);
  layer.pause();
  layer.update({ season: 'winter', plots: {} });
  layer.setNight(1);
  await settle(layer, center, overview, when + 11000);
  assert.equal(fences, 2);
  assert.equal(layer.failedKinds(), 0);
  const leaves = layer.root.getObjectByName('valley-village-broadleafTree');
  const lights = layer.root.getObjectByName('valley-harbor-hanjiLantern');
  assert.equal(leaves.children[0].material.color.getHexString(), 'd6e2df');
  assert.equal(lights.children[0].material.emissiveIntensity, 0.9);
});
