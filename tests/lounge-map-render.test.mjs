import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { VillageTransforms, DistrictShadow, mapAntialias } from '../app/lounge-map-render.ts';
import { trackVillageInstances, updateVillageInstances, renderVillage } from '../app/lounge-village-instances.ts';

test('quality controls context antialiasing without reducing the default preset', () => {
  assert.equal(mapAntialias('low'), false);
  assert.equal(mapAntialias('mid'), true);
  assert.equal(mapAntialias('high'), true);
});

test('walks update actors, water, weather and ice without recomputing fixed buildings', () => {
  const scene = new THREE.Scene(), world = new THREE.Group(), prop = new THREE.Mesh();
  const actor = new THREE.Group(), water = new THREE.Group(), weather = new THREE.Group(), ice = new THREE.Group();
  scene.add(world, actor);
  world.add(water, weather, prop, ice);
  world.position.y = 2;
  prop.position.x = 8;
  const transforms = new VillageTransforms(scene, world);
  let count = 0;
  prop.updateMatrix = function () { count++; THREE.Mesh.prototype.updateMatrix.call(this); };
  transforms.prepare(water);
  assert.equal(count, 1);
  assert.equal(prop.matrixWorld.elements[12], 8);
  actor.position.x = 4;
  water.scale.setScalar(2);
  weather.position.z = 12;
  ice.position.y = 1;
  transforms.prepare(water, weather, ice);
  assert.equal(count, 1);
  assert.equal(actor.matrixWorld.elements[12], 4);
  assert.equal(water.matrixWorld.elements[0], 2);
  assert.equal(weather.matrixWorld.elements[14], 12);
  assert.equal(ice.matrixWorld.elements[13], 3);
  const fresh = new THREE.Group();
  fresh.position.x = 9;
  world.add(fresh);
  transforms.invalidate();
  transforms.prepare(water);
  assert.equal(fresh.matrixWorld.elements[12], 9);
  assert.equal(count, 2);
});

test('district sun follows jumps and changes immediately and reuses the shadow map between', () => {
  const sun = new DistrictShadow();
  assert.ok(sun.due(0, 1, 1, false));
  for (let t = 1; t < 125; t++) assert.equal(sun.due(t, 1 + t / 125, 1, false), false);
  assert.ok(sun.due(125, 2, 1, false));
  assert.ok(sun.due(129, -6, 1, false));
  sun.invalidate();
  assert.ok(sun.due(130, -6, 1, false));
  assert.ok(sun.due(131, -6, 1, true));
});

test('empty camera batches still cast shadows, and render failures leave visibility intact', () => {
  const scene = new THREE.Scene(), root = new THREE.Group();
  const mesh = new THREE.InstancedMesh(new THREE.BoxGeometry(), new THREE.MeshBasicMaterial(), 2);
  const camera = new THREE.OrthographicCamera(-5, 5, 5, -5, 0.1, 100);
  scene.add(root);
  root.add(mesh);
  for (let i = 0; i < 2; i++) mesh.setMatrixAt(i, new THREE.Matrix4().makeTranslation(50 + i, 0, -2));
  trackVillageInstances(root, mesh);
  updateVillageInstances(root, camera);
  assert.equal(mesh.count, 0);
  const shadowMap = { enabled: true, autoUpdate: false, needsUpdate: false };
  const draw = render => renderVillage({ shadowMap, render }, scene, camera, root);
  draw(() => assert.equal(mesh.visible, false));
  assert.throws(() => draw(() => { throw new Error('context lost'); }), /context lost/);
  assert.equal(mesh.visible, true);
  shadowMap.needsUpdate = true;
  draw(() => {
    assert.equal(mesh.visible, true);
    mesh.onBeforeShadow();
    assert.equal(mesh.count, 2);
    mesh.onAfterShadow();
  });
  shadowMap.enabled = false;
  mesh.visible = false;
  draw(() => assert.equal(mesh.visible, false));
  assert.equal(mesh.visible, false);
  mesh.dispose();
});
