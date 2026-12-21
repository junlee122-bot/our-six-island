import * as THREE from 'three';

// These groups are built synchronously, before the first draw. Only the
// whole group's visibility changes later (e.g. an unfinished project).
// Never cross a group boundary, or touch a cached GLB or a streamed asset.
const STATIC_GROUPS = new Set([
  'karchive-site', 'hill-gate', 'village-building-casino', 'village-farmland',
  'village-market', 'village-beach', 'village-falls', 'village-harbor-dock',
  'village-project-lights', 'village-project-festival',
  'mine-ladder', 'mine-exit', 'mine-lift',
]);

type Paint = THREE.MeshStandardMaterial | THREE.MeshBasicMaterial;
type Piece = THREE.Mesh<THREE.BufferGeometry, Paint>;

function plainPiece(child: THREE.Object3D, seasonal: ReadonlySet<THREE.Material>): child is Piece {
  if (!(child instanceof THREE.Mesh) || child.type !== 'Mesh' || child instanceof THREE.InstancedMesh ||
      child.name || !child.visible || child.layers.mask !== 1 ||
      child.children.length || child.morphTargetInfluences || child.customDepthMaterial) return false;
  const geometry = child.geometry, paint = child.material;
  if (!geometry.getAttribute('normal') || !geometry.getAttribute('position') ||
      geometry.drawRange.start || geometry.drawRange.count !== Infinity) return false;
  // Only solid, uniform paint. Keep sign textures, animated foam, lamp
  // glow, seasonal leaves and existing instances independently addressable.
  if (!(paint instanceof THREE.MeshStandardMaterial || paint instanceof THREE.MeshBasicMaterial) ||
      paint instanceof THREE.MeshPhysicalMaterial || paint.wireframe || !paint.depthWrite || !paint.depthTest ||
      !paint.visible || paint.transparent || paint.opacity !== 1 || paint.vertexColors ||
      seasonal.has(paint) || Object.values(paint).some(x => x instanceof THREE.Texture)) return false;
  if (paint instanceof THREE.MeshStandardMaterial && paint.emissive.getHex() !== 0) return false;
  if (child.matrixAutoUpdate) child.updateMatrix();
  return child.matrix.determinant() > 0;
}

function style(piece: Piece) {
  const m = piece.material;
  const lighting = m instanceof THREE.MeshStandardMaterial
    ? [m.roughness, m.metalness, m.flatShading] : ['basic'];
  return [...lighting, m.side, m.toneMapped, piece.castShadow, piece.receiveShadow, piece.renderOrder].join('/');
}

/** Bake local positions, normals and linear colors once. Keep indexed
 * geometry indexed, even when earlier per-material batches had no index. */
function join(pieces: Piece[], paint: Paint) {
  let vertices = 0, indices = 0;
  for (const { geometry } of pieces) {
    const n = geometry.getAttribute('position').count;
    vertices += n;
    indices += geometry.index?.count ?? n;
  }
  const position = new Float32Array(vertices * 3);
  const normal = new Float32Array(vertices * 3);
  const color = new Float32Array(vertices * 3);
  const index = vertices < 65535 ? new Uint16Array(indices) : new Uint32Array(indices);
  const v = new THREE.Vector3(), n = new THREE.Matrix3();
  let vertex = 0, cursor = 0;
  for (const { geometry, matrix, material } of pieces) {
    const p = geometry.getAttribute('position'), normals = geometry.getAttribute('normal');
    const count = geometry.index?.count ?? p.count;
    for (let i = 0; i < count; i++)
      index[cursor++] = vertex + (geometry.index ? geometry.index.getX(i) : i);
    n.getNormalMatrix(matrix);
    for (let i = 0; i < p.count; i++, vertex++) {
      v.fromBufferAttribute(p, i).applyMatrix4(matrix).toArray(position, 3 * vertex);
      v.fromBufferAttribute(normals, i).applyNormalMatrix(n).toArray(normal, 3 * vertex);
      material.color.toArray(color, 3 * vertex);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setIndex(new THREE.BufferAttribute(index, 1));
  geometry.setAttribute('position', new THREE.BufferAttribute(position, 3));
  geometry.setAttribute('normal', new THREE.BufferAttribute(normal, 3));
  geometry.setAttribute('color', new THREE.BufferAttribute(color, 3));
  const mesh = new THREE.Mesh(geometry, paint);
  mesh.castShadow = pieces[0].castShadow;
  mesh.receiveShadow = pieces[0].receiveShadow;
  mesh.renderOrder = pieces[0].renderOrder;
  mesh.matrixAutoUpdate = false;
  return mesh;
}

/** Run once during village construction. The cached world owns the new
 * geometry and materials. Inputs can share geometry with other props, so
 * detach them before their first GPU upload without disposing shared data. */
export function batchVillageScenery(root: THREE.Object3D, seasonal: Readonly<Record<string, THREE.Material>> = {}) {
  const tints = new Set(Object.values(seasonal));
  const paints = new Map<string, Paint>();
  const groups: THREE.Group[] = [];
  root.traverse(node => {
    if (node instanceof THREE.Group && (STATIC_GROUPS.has(node.name) ||
        node.name.startsWith('waystone-') || node.name.startsWith('mine-floor-'))) groups.push(node);
  });
  for (const group of groups) {
    const batches = new Map<string, Piece[]>();
    for (const child of group.children) {
      if (!plainPiece(child, tints)) continue;
      const key = style(child);
      const batch = batches.get(key);
      if (batch) batch.push(child);
      else batches.set(key, [child]);
    }
    for (const [key, pieces] of batches) {
      if (pieces.length < 2) continue;
      let paint = paints.get(key);
      if (!paint) {
        paint = pieces[0].material.clone();
        paint.color.setScalar(1);
        paint.vertexColors = true;
        paints.set(key, paint);
      }
      const mesh = join(pieces, paint);
      for (const piece of pieces) piece.removeFromParent();
      group.add(mesh);
    }
  }
}
