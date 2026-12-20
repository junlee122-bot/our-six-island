import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { VillageValleyLayer } from '../app/lounge-village-valley.ts';
import { VILLAGE_VALLEY_PROPS } from '../app/lounge-village-layout.ts';

const clustered = ['broadleafTree', 'smallPine', 'cobbleWall', 'meadowGrass', 'shrub', 'stonePaver', 'treeStump', 'graniteBoulder'];
async function village() {
  const layer = new VillageValleyLayer(new THREE.Scene());
  const load = async () => new THREE.Group().add(new THREE.Mesh(
    new THREE.BoxGeometry(1.2, 2, 1.5), new THREE.MeshStandardMaterial(),
  ));
  await Promise.all(layer.loadAll(load, () => {}));
  return layer;
}
const xy = (x, z) => [Math.fround(x), Math.fround(z)].join(',');

test('every village instance is kept exactly once with its geometry inside its cell bounds', async () => {
  const { root } = await village();
  for (const model of [...clustered, 'pavilion']) {
    const expected = VILLAGE_VALLEY_PROPS
      .filter((p) => p.zone === 'village' && !p.yard && p.model === model && p.s !== 0)
      .map((p) => xy(p.x, p.z));
    const cells = root.getObjectByName('valley-village-' + model).children;
    assert.equal(cells.length > 1, clustered.includes(model));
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
  const visible = cells.filter((m) => frustum.intersectsObject(m));
  assert.ok(visible.length > 0 && visible.length < cells.length / 2);
  const leaves = layer.root.getObjectByName('valley-village-broadleafTree').children;
  for (const [season, color] of [['winter', 'd6e2df'], ['autumn', 'ffcf6a'], ['spring', 'ffffff']]) {
    layer.update({ season, plots: {} });
    assert.ok(leaves.every((m) => m.material.color.getHexString() === color));
  }
  const fishingProps = layer.near({ x: 0, z: 15 });
  assert.ok(fishingProps.length);
  await Promise.all(fishingProps);
  assert.deepEqual(layer.near({ x: 0, z: 15 }), []);
});
