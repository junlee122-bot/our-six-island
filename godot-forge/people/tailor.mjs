// Coats and jackets that more than one villager wears.
/** A suit jacket. `open(y)`: how far round, in radians, each front edge stands from the middle at that height. */
const mul0 = (c) => c.map((v) => Math.min(255, v * 1.05));
export function jacket(K, A, t, S, { suit, dim, open, y1 = 0.4, lapel = 0.42, flare = 0.012, low = 0.51, satin = mul0(suit) }) {
  const { TAU, lerp, ss, clamp, mul, noise } = K;
  // The jacket, front edges falling away; a vent behind.
    A.close(t, () => t.sheet(120, 28, (u, w) => { const y = lerp(0.835, y1, w), lim = open(y), a = lerp(lim, TAU - lim, u), top0 = Math.min(S.top(a) + 0.004, 0.836), yy = lerp(top0, y1 + 0.012 * Math.cos(a), w), o = 0.01 + flare * ss(0.6, 0.42, yy) + 0.006 * Math.sin(a * 5) * ss(0.55, 0.42, yy); const r = Math.min(Math.max(S.R(a, Math.max(0.49, yy)), 0.15) + o, 0.112 + (0.85 - yy) / 1.35); return [Math.sin(a) * r, yy, Math.cos(a) * r]; }, (u, w) => (w > 0.975 || Math.min(u, 1 - u) < 0.006 ? dim : Math.abs(u - 0.5) < 0.002 && w > 0.2 ? dim : mul(suit, 0.965 + 0.05 * noise(u * 210, w * 190))), { px: [620, 220] }));
  // Lapels, a pocket and its flap on each side, two buttons left undone.
    for (const e of [-1, 1]) { t.sheet(14, 20, (u, w) => { const y = lerp(0.79, 0.6, w), lim = open(y), wide = lapel * Math.sin(Math.PI * Math.min(1, 0.16 + w * 0.84)) ** 0.8 * (w < 0.33 ? 1 : 1) + 0.02, a = e * (lim - 0.02 + wide * u); return S.P(a, y + 0.02 * u * ss(0.5, 0.2, w), 0.024 + 0.008 * Math.sin(Math.PI * clamp(u, 0, 1)) ** 0.5 - 0.022 * ss(0.25, 0, w)); }, (u, w) => (u > 0.93 || Math.abs(w - 0.34 - 0.07 * u) < 0.014 ? dim : satin), { px: [60, 90] });
      if (low) t.sheet(12, 6, (u, w) => { const a = e * lerp(0.86, 1.4, u); return S.P(a, lerp(low, low - 0.032, w), 0.028 + 0.006 * Math.sin(Math.PI * clamp(u, 0.01, 0.99)) ** 0.4); }, (u, w) => (w > 0.84 || Math.min(u, 1 - u) < 0.05 ? dim : mul(suit, 1.03)), { px: [48, 20] }); }
}
