// 귀 달린 두건과 모래색 로브. Cut first for 나세라; the operator liked it and asked to keep it. For a villager still to
// come, or for the shop once there is a slot for hats.
import * as T from 'three'; import { shell } from '../shell.mjs';
export const name = '귀 두건 로브';
export default async (K) => {
  const { C, TAU, people, coat, band, collar, crew, pants, shoes, mul, mix, hex, noise, out, lerp, ss, Trim, bones } = K, sand = hex('#d9c5a2'), deep = hex('#b99f78'), gold = C.gold;
  const linen = (c) => (q) => mul(c, 0.95 + 0.04 * noise(q.u * 26, q.v * 240) + 0.04 * noise(q.u * 240, q.v * 26));
  await coat('x_robe', name, 0, '', linen(sand), sand, { y1: 0.2, flare: 0.05, trims: (t, S) => {
    crew(t, S, C.ecru, 0.03); collar(t, S, mul(sand, 1.03), (a) => lerp(0.092, 0.06, ss(20, 100, a)), { gap: 4, o: 0.012 });
    band(t, S, C.navy, { y: [0.512, 0.592], o: 0.008, h: 0.014, paint: (u, w) => mul(C.navy, 0.9 + 0.14 * Math.abs(Math.sin(w * Math.PI * 3))), px: [64, 48] });
    const p = S.P(0.32, 0.553, 0.026); for (const [r, s] of [[0.5, 1], [-0.45, 0.8]]) t.add(new T.SphereGeometry(1, 14, 10).scale(0.011 * s, 0.024 * s, 0.005).rotateZ(r), gold, { p: [p[0] + r * 0.024, p[1], p[2]], look: [0.32, 0, 1] });
  } });
  await pants('y_robe', name, 0, '', 'seungjun', linen(C.ecru));
  await shoes('z_robe', name, 0, '', 'minseo', (q) => mul(hex(q.y < 0.022 ? '#4a3429' : '#7a5842'), 0.97 + 0.05 * noise(q.x * 90, q.z * 90 + q.y * 60)), null, 0.96);
  const hair = K.dyed(people.minseo.filter((p) => p.kind === 'hair'), { of: 34, to: [88, 60, 46] });
  const H = shell(K, hair), t = new Trim(); t.sheet(120, 44, (u, w) => H.at(u * TAU - Math.PI / 2, w), (u, w) => (w < 0.1 ? mul(sand, 0.9) : Math.abs(w - 0.115) < 0.012 ? mul(sand, 0.84) : mul(sand, 0.98 + 0.035 * noise(u * 260, w * 60) * ss(1, 0.75, w))), { ring: true, px: [512, 360] });
  H.ears(t, [sand, mix(sand, deep, 0.5), mix(sand, deep, 0.75)], { w: 0.074, h: 0.112, tip: 0.42 });
  const hat = t.piece('hat', hair.map((p) => ({ ...p, kind: 'hat' })), bones);
  return [hair, people.minseo.filter((p) => p.kind === 'head'), hat, out.x_robe, out.y_robe, out.z_robe];
};
