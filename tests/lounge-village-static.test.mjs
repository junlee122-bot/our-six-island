import assert from 'node:assert/strict';
import test from 'node:test';
import * as THREE from 'three';
import { batchVillageScenery } from '../app/lounge-village-static.ts';

function group(parent, name = 'karchive-site') {
  const g = new THREE.Group();
  g.name = name;
  parent.add(g);
  return g;
}

const box = new THREE.BoxGeometry(1, 1, 1);
const paint = (color, options) => new THREE.MeshStandardMaterial({ color, ...options });
test('mine walls and rungs batch without coupling rocks, ladder or lift visibility', () => {
  const floor = group(new THREE.Group(), 'mine-floor-3');
  const rock = group(floor, 'mine-rock-4');
  const ladder = group(floor, 'mine-ladder'), lift = group(floor, 'mine-lift');
  const timber = paint('#783e1c');
  for (const g of [floor, ladder, lift, rock]) {
    add(g, timber);
    add(g, timber);
  }
  batchVillageScenery(floor);
  assert.equal(floor.children.filter(x => x.isMesh).length, 1);
  assert.equal(ladder.children.length, 1);
  assert.equal(lift.children.length, 1);
  assert.equal(rock.children.length, 2);
  ladder.visible = false;
  rock.visible = false;
  assert.equal(lift.visible, true);
  assert.equal(ladder.children[0].parent, ladder);
  assert.equal(rock.children[0].parent, rock);
});

function add(parent, material, geometry = box) {
  const mesh = new THREE.Mesh(geometry, material);
  parent.add(mesh);
  return mesh;
}

test('static groups preserve indexed and unindexed geometry, local normals and linear paint', () => {
  const root = new THREE.Group(), g = group(root, 'village-farmland');
  root.position.set(1, -2, 8);
  g.position.set(-7, 2, 3);
  g.rotation.y = 0.15;
  const a = add(g, paint('#cf4b3d'), new THREE.SphereGeometry(1, 8, 6));
  a.rotation.z = 0.25;
  a.position.set(5, 0, -1);
  a.scale.set(0.6, 1.2, 2);
  const b = add(g, paint('#14976f'), box.toNonIndexed());
  b.position.set(3, 0, 4);
  root.updateMatrixWorld(true);
  batchVillageScenery(root, {});
  assert.equal(g.children.length, 1);
  const mesh = g.children[0], out = mesh.geometry;
  assert.equal(mesh.material.vertexColors, true);
  assert.equal(mesh.material.color.getHex(), 0xffffff);
  let at = 0;
  for (const part of [a,b]) {
    const source = part.geometry;
    const norm = new THREE.Matrix3().getNormalMatrix(part.matrix);
    for (let i = 0; i < (source.index?.count ?? source.attributes.position.count); ++i) {
      const oldIndex = source.index?.getX(i) ?? i;
      const newIndex = out.index.getX(at++);
      const pos = new THREE.Vector3().fromBufferAttribute(source.attributes.position, oldIndex).applyMatrix4(part.matrix);
      const normal = new THREE.Vector3().fromBufferAttribute(source.attributes.normal, oldIndex).applyNormalMatrix(norm);
      assert.ok(pos.distanceTo(new THREE.Vector3().fromBufferAttribute(out.attributes.position, newIndex)) < 1e-5);
      assert.ok(normal.distanceTo(new THREE.Vector3().fromBufferAttribute(out.attributes.normal, newIndex)) < 1e-5);
      const color = new THREE.Color().fromBufferAttribute(out.attributes.color, newIndex);
      assert.equal(color.getHex(), part.material.color.getHex());
    }
  }
  assert.equal(out.index.count, at);
  assert.equal(mesh.matrixAutoUpdate, false);
});

test('the two project sites keep independent visibility and separate shadow passes', () => {
  const root = new THREE.Group(), first = group(root), second = group(root);
  second.visible = false;
  for (const site of [first,second]) for (let i = 0; i < 23; i++) {
    const m = add(site, paint(i % 2 ? '#ffd086' : '#8c4927'));
    m.castShadow = i % 3 !== 0;
    m.receiveShadow = true;
    m.position.set(i / 4, 0, 0);
  }
  batchVillageScenery(root, {});
  batchVillageScenery(root, {});
  assert.equal(first.children.length, 2);
  assert.equal(second.children.length, 2);
  assert.ok(second.children.every(m => m.receiveShadow));
  assert.deepEqual(second.children.map(m => m.castShadow), [false,true]);
  assert.equal(second.visible, false);
  first.visible = false;
  second.visible = true;
  const visible = [];
  root.traverseVisible(m => { if (m.isMesh) visible.push(m); });
  assert.deepEqual(visible, second.children);
});

test('leave seasonal colors, textured signs, transparent water, instances and unrelated groups untouched', () => {
  const root = new THREE.Group(), g = group(root, 'village-beach'), dynamic = group(root, 'village-valley');
  const leaf = paint('#338844');
  const untouched = [
    add(g, leaf), add(g, paint('#aabbcc', { transparent: true })),
    add(g, paint('#ffffff', { map: new THREE.Texture() })), add(g, paint('#735448')),
    add(g, paint('#404040', { emissive: '#ff8000' })),
    new THREE.InstancedMesh(box, paint('#445566'), 3),
  ];
  untouched[3].name = 'village-surf';
  g.add(untouched.at(-1));
  for (let i = 0; i < 4; i++) {
    add(g, paint('#ffeecc', { roughness: i % 2 ? 0.5 : 1 }));
    add(dynamic, paint('#eeeeee'));
  }
  let disposed = false;
  box.addEventListener('dispose', () => { disposed = true; });
  batchVillageScenery(root, { leaf });
  for (const o of untouched) assert.equal(o.parent, g);
  assert.equal(dynamic.children.length, 4);
  assert.equal(g.children.length, untouched.length + 2);
  assert.equal(disposed, false);
  assert.equal(box.getAttribute('color'), undefined);
  leaf.color.set('#eeffee');
  assert.equal(untouched[0].material.color.getHex(), 0xeeffee);
});
