import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import { FootprintTrail } from '../app/lounge-footprints.ts';
import { ShoreWater, WATER_SURFACE } from '../app/lounge-shore-water.ts';
import { villageSurface } from '../app/lounge-village-trail.ts';
import { areaSurface } from '../app/lounge-footsteps.ts';

test('only soft ground takes prints, with a separate heel strike on each side', () => {
  const scene = new THREE.Scene();
  const trail = new FootprintTrail(scene, 'village');
  const p = { x: 8, z: 36 };
  const q = { x: 8.7, z: 36 };
  for (const surface of ['stone', 'planks', 'gravel', 'wood'])
    trail.step(1, p, q, surface, true);
  for (const surface of ['grass', 'dirt']) trail.step(1, p, q, surface, false);
  trail.step(1, p, p, 'sand', false);
  trail.step(1, { x: 25, z: 11 }, p, 'sand', false);
  assert.equal(scene.children.length, 0, 'no mesh allocated before the first actual print');

  trail.step(50, p, q, villageSurface(q), false);
  trail.step(150, q, { x: 9.4, z: 36 }, 'sand', false);
  trail.tick(150, true);
  const mesh = scene.children[0];
  assert.ok(mesh.isInstancedMesh);
  assert.equal(mesh.count, 2);
  const left = new THREE.Matrix4(), right = new THREE.Matrix4();
  mesh.getMatrixAt(0, left);
  mesh.getMatrixAt(1, right);
  assert.ok((left.elements[14] - p.z) * (right.elements[14] - p.z) < 0);
  assert.ok(new THREE.Vector3(0, 0, -1).transformDirection(left).x > 0.98);

  trail.tick(4250, true);
  assert.equal(trail.count, 1);
  trail.tick(4350, true);
  assert.equal(trail.count, 0);
  assert.equal(mesh.visible, false, 'idle trail adds no render call');
  trail.dispose();
  assert.equal(scene.children.length, 0);
});

test('outdoor winter trails reuse a fixed pool, expire and clear on effect changes and scene exit', () => {
  const scene = new THREE.Scene();
  const trail = new FootprintTrail(scene, 'woods');
  const step = (i) => {
    const p = { x: 0, z: i * 0.7 };
    trail.step(i * 100, { x: p.x, z: p.z - 0.7 }, p, areaSurface('woods', p), true);
    trail.tick(i * 100, true);
  };
  for (let i = 0; i < 100; i++) step(i);
  assert.equal(scene.children.length, 1);
  assert.equal(trail.count, 18);
  const mesh = scene.children[0];
  assert.equal(mesh.instanceMatrix.count, 18);
  trail.tick(15299, true);
  assert.equal(trail.count, 1);
  trail.tick(15300, true);
  assert.equal(trail.count, 0);
  step(154);
  assert.equal(trail.count, 1);
  trail.tick(15450, false);
  trail.tick(15500, true);
  assert.equal(trail.count, 0);
  step(156);
  assert.equal(trail.count, 1);
  assert.equal(scene.children[0], mesh);
  trail.dispose();
  const next = new FootprintTrail(scene, 'woods');
  next.tick(15601, true);
  assert.equal(next.count, 0);
  assert.equal(scene.children.length, 0);
});

test('water keeps the original geometry, tint and low preset while pausing ambient motion for fishing', () => {
  const scene = new THREE.Group();
  const river = new THREE.Mesh(new THREE.BoxGeometry(), new THREE.MeshStandardMaterial({ map: new THREE.Texture() }));
  river.name = WATER_SURFACE.river;
  river.scale.set(110.8, 0.12, 2.25);
  const pond = new THREE.Mesh(new THREE.CylinderGeometry(), new THREE.MeshStandardMaterial());
  pond.name = WATER_SURFACE.pond;
  pond.scale.set(2.6, 0.06, 2.6);
  const lake = new THREE.Mesh(new THREE.CircleGeometry(4), new THREE.MeshStandardMaterial());
  lake.name = WATER_SURFACE.lake;
  scene.add(river, pond, lake);
  const originals = scene.children.map((m) => m.material);
  const shapes = scene.children.map((m) => m.geometry);
  const waters = new ShoreWater(scene);
  waters.tick(0, false, false, false);
  waters.tick(100, false, false, false);
  assert.equal(river.material, originals[0]);
  const offset = river.material.map.offset.x;
  assert.ok(offset < 0);
  waters.tick(200, false, true, false);
  assert.equal(river.material.map.offset.x, offset);

  waters.tick(300, true, false, false);
  const enhanced = scene.children.map((m) => m.material);
  assert.equal(scene.children.length, 3);
  const uniforms = scene.children.map((m, i) => {
    assert.equal(m.geometry, shapes[i]);
    assert.notEqual(m.material, originals[i]);
    assert.equal(m.material.color, originals[i].color);
    const shader = { ...THREE.ShaderLib.standard, uniforms: {} };
    m.material.onBeforeCompile(shader);
    assert.match(shader.fragmentShader, /float shoal/);
    assert.match(shader.vertexShader, /shorePos =/);
    return shader.uniforms;
  });
  assert.deepEqual(uniforms.map((u) => u.shoreShape.value.toArray()), [[1.125, 1], [2.6, 0], [4, 0]]);
  const { shoreTime, shoreShimmer } = uniforms[1];
  const time = shoreTime.value;
  waters.tick(400, true, false, true);
  assert.equal(shoreTime.value, time);
  assert.ok(shoreShimmer.value < 0.25);
  waters.tick(500, true, true, false);
  assert.equal(shoreTime.value, time);
  waters.tick(600, true, false, false);
  assert.ok(shoreTime.value > time);
  assert.equal(shoreShimmer.value, 1);
  waters.tick(700, false, false, false);
  scene.children.forEach((m, i) => assert.equal(m.material, originals[i]));
  waters.tick(800, true, false, false);
  scene.children.forEach((m, i) => assert.equal(m.material, enhanced[i]));
});
