import * as THREE from 'three';

export const WATER_SURFACE = {
  river: 'village-water',
  pond: 'village-pond-water',
  lake: 'village-lake-water',
} as const;

type Surface = {
  mesh: THREE.Mesh<THREE.BufferGeometry, THREE.MeshStandardMaterial>;
  original: THREE.MeshStandardMaterial;
  detailed?: THREE.MeshStandardMaterial;
  river: boolean;
};

// Shade the existing water planes. Distances are in world units relative to
// the water's centre, so the moving glints stay small even on the long river.
// No vertex displacement: the rod, float, ice and lilies keep their heights.
function shade(surface: Surface, time: THREE.IUniform, shimmer: THREE.IUniform) {
  const { mesh, original, river } = surface;
  const material = original.clone();
  material.color = original.color; // the season layer still owns the pond tint
  material.map = null;
  mesh.geometry.computeBoundingBox();
  const axis = river ? 'z' : 'x';
  const radius = mesh.geometry.boundingBox!.max[axis] * mesh.scale[axis];
  material.customProgramCacheKey = () => 'village-shore-v1';
  material.onBeforeCompile = (shader) => {
    shader.uniforms.shoreTime = time;
    shader.uniforms.shoreShimmer = shimmer;
    shader.uniforms.shoreShape = { value: new THREE.Vector2(radius, Number(river)) };
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec2 shorePos;')
      .replace('#include <begin_vertex>', `#include <begin_vertex>
        shorePos = (modelMatrix * vec4(position, 0.0)).xz;`);
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', `#include <common>
        varying vec2 shorePos;
        uniform float shoreTime;
        uniform float shoreShimmer;
        uniform vec2 shoreShape;`)
      .replace('#include <color_fragment>', `#include <color_fragment>
        // Warm, pale shelf over the banks, cool deeper channel in the middle.
        float river = shoreShape.y;
        float edge = shoreShape.x - mix(length(shorePos), abs(shorePos.y), river);
        float shoal = edge + 0.047 * sin(shorePos.x * 3.9 + shorePos.y * 2.1)
                           + 0.022 * sin(shorePos.x * 6.5 - shorePos.y * 7.4);
        float deep = smoothstep(0.02, mix(1.68, 0.95, river), shoal);
        vec3 shallows = diffuseColor.rgb * vec3(1.09, 1.22, 1.06) + vec3(0.13, 0.09, 0.035);
        vec3 channel = diffuseColor.rgb * vec3(0.39, 0.64, 0.84);
        diffuseColor.rgb = mix(shallows, channel, deep);
        // Two currents break up the reflections into short drifting strokes.
        vec2 drift = shorePos - vec2(shoreTime * mix(0.065, 0.31, river), 0.0);
        float crosswave = sin(drift.x * 1.36 - drift.y * 1.17 + shoreTime * 0.39);
        float wind = sin(drift.x * 2.7 + drift.y * 4.2 + shoreTime * 0.52 + crosswave);
        float swell = sin(drift.y * 13.0 + wind * 0.83 - shoreTime * 0.94 + crosswave);
        float glint = smoothstep(0.87, 1.0, swell)
                    * smoothstep(0.32, 0.83, sin(drift.x * 4.1 + drift.y * 2.6 + wind));
        float rim = 1.0 - smoothstep(0.0, 0.07, abs(shoal - 0.115 - wind * 0.028));
        diffuseColor.rgb += (0.032 * swell + 0.22 * glint + 0.16 * rim)
                          * vec3(0.85, 1.0, 0.95) * shoreShimmer;`);
  };
  return material;
}

export class ShoreWater {
  private readonly surfaces: Surface[] = [];
  private readonly time = { value: 0 };
  private readonly shimmer = { value: 1 };
  private last?: number;

  constructor(parent: THREE.Object3D) {
    for (const name of Object.values(WATER_SURFACE)) {
      const mesh = parent.getObjectByName(name);
      if (mesh instanceof THREE.Mesh && mesh.material instanceof THREE.MeshStandardMaterial)
        this.surfaces.push({ mesh, original: mesh.material, river: name === WATER_SURFACE.river });
    }
  }

  tick(now: number, detailed: boolean, reduced: boolean, fishing: boolean) {
    // Hold the current phase (including the simple texture on low graphics)
    // while fishing. On resume the water continues without a jump.
    if (!reduced && !fishing && this.last !== undefined)
      this.time.value += THREE.MathUtils.clamp(now - this.last, 0, 500) / 1000;
    this.last = now;
    this.shimmer.value = fishing ? 0.18 : 1;
    for (const surface of this.surfaces) {
      if (detailed) {
        surface.detailed ??= shade(surface, this.time, this.shimmer);
        surface.mesh.material = surface.detailed;
      } else {
        surface.mesh.material = surface.original;
        if (surface.river && surface.original.map)
          surface.original.map.offset.x = (-this.time.value * 0.05) % 1;
      }
    }
  }
}
