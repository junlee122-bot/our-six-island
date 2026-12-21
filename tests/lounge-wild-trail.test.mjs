import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import { trailMap, signMap, mineMap } from '../app/lounge-wild-trail.ts';
import { addVillageCopies } from '../app/lounge-village-instances.ts';

test('static grove preserves per-tree scale, yaw and ground contact without changing shared sources', () => {
  const root = new THREE.Group(), source = new THREE.Group();
  const trunk = new THREE.Mesh(new THREE.BoxGeometry(1, 3, 1), new THREE.MeshStandardMaterial());
  trunk.position.set(0.2, 1.25, -0.1);
  source.add(trunk);
  const transforms = [0.5, 2, 3].map((s, i) => new THREE.Matrix4()
    .makeRotationY(i * 2.4).scale(new THREE.Vector3(s, s, s)).setPosition(i, 0.25 * s, -i));
  const originals = transforms.map(m => m.clone());
  const [copies] = addVillageCopies(root, source, transforms, 'grove', true);
  assert.equal(copies.material, trunk.material);
  assert.equal(copies.castShadow && copies.receiveShadow, true);
  assert.equal(trunk.castShadow, false);
  for (const [i, t] of originals.entries()) {
    const value = new THREE.Matrix4();
    copies.getMatrixAt(i, value);
    assert.deepEqual(transforms[i], t);
    assert.deepEqual(value.elements, t.multiply(trunk.matrixWorld).elements.map(Math.fround));
  }
  copies.dispose();
});

test('trails use bounded deterministic canvases, mine bands differ and signs point to exits', (t) => {
  const ops = [];
  const ctx = new Proxy({}, {
    set(target, key, value) { ops.push([key, value]); target[key] = value; return true; },
    get(target, key) {
      if (key === 'createRadialGradient') return () => ({addColorStop() {}});
      return (...args) => { ops.push([key, ...args]); };
    },
  });
  const previous = Object.getOwnPropertyDescriptor(globalThis, 'document');
  t.after(() => {
    if (previous) Object.defineProperty(globalThis, 'document', previous);
    else Reflect.deleteProperty(globalThis, 'document');
  });
  let context = ctx;
  const mock = {createElement: () => ({getContext: () => context})};
  Object.defineProperty(globalThis, 'document', {value: mock, configurable: true});
  const paths = [{width: 2.4, points: [{x: 0, z: 20}, {x: 0, z: 4}]}];
  const draw = () => {
    ops.length = 0;
    const map = trailMap(56, 40, '#7fa05a', true, paths);
    assert.equal(map.colorSpace, THREE.SRGBColorSpace);
    assert.deepEqual([map.image.width, map.image.height], [1344, 960]);
    assert.ok(ops.some(([op, x, z]) => op === 'lineTo' && x === 0 && z === 20));
    map.dispose();
    return JSON.stringify(ops);
  };
  assert.equal(draw(), draw());
  const bands = new Set();
  for (let i = 0; i < 4; i++) {
    ops.length = 0;
    const floor = mineMap(18, 14, '#444', i, {x: 0, z: 5.9});
    assert.deepEqual([floor.image.width, floor.image.height], [864, 672]);
    bands.add(ops.filter(([key]) => key === 'strokeStyle').at(-1)[1]);
    floor.dispose();
  }
  assert.equal(bands.size, 4);
  signMap('← 숲').dispose();
  assert.ok(ops.some(([op, label]) => op === 'fillText' && label === '← 숲'));
  context = null;
  assert.equal(trailMap(44, 36, '#5d7d43', false, []), null);
  assert.equal(signMap('마을 ↓'), null);
});
