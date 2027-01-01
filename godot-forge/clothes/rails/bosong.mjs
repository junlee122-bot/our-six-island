// 보송 옷집의 새 옷 85점 (설계 46장). 무엇을 어떤 색으로 짓고 언제 거는지는 옆의 bosong.json 한 줄씩이고, 여기는 재단만 안다.
// 값과 파는 때(sold)는 그 표가 정한다: spring·summer·autumn·winter는 그 철에, shoes는 날마다 두 켤레씩 돌아가며, gift는 from이 적힌 주민에게서만. 선물은 값이 없다.
// 그림만 볼 때 ALL=1을 붙이면 85점을 모두 세워 본다.
import { readFile } from 'node:fs/promises';
export const season = 'always';
const all = JSON.parse(await readFile(new URL('../bosong.json', import.meta.url), 'utf8'));
const ready = all.map((q) => q.id);
/** Shown together: who, top, bottom, shoes. */
export const looks = process.env.ALL ? all.filter((q) => q.id[0] === 't' || q.id[0] === 'b').flatMap((q, i) => { const of = (k, or) => all.find((x) => x.id[0] === k && x.style === q.style)?.id ?? or, who = ['gangjae', 'chaerin', 'seungjun', 'minseo', 'hohyeon', 'minjae', 'yuchan', 'jaemin'][i % 8]; return q.id[0] === 't' ? [[who, q.id, of('b', 'b_roll'), of('s', 's_pier')]] : all.some((x) => x.id[0] === 't' && x.style === q.style) && q.id === of('b') ? [] : [[who, of('t', 't_smock'), q.id, of('s', 's_pier')]]; }) : [['gangjae', 't_vb01a', 'b_roll', 's_pier'], ['chaerin', 't_vb12a', 'b_shade', 's_tide'], ['minseo', 't_vb13a', 'b_gore', 's_letter'], ['chaerin', 't_vb13b', 'b_tier', 's_night'], ['hohyeon', 't_vb14c', 'b_vb14d', 's_vb14e']];
const SHORT = ['tee', 'open', 'box', 'pocket', 'smock', 'sport'], LOOSE = ['box', 'hood', 'smock', 'bow', 'sweat', 'utility'], COLLAR = ['shirt', 'open', 'jacket', 'double', 'sport', 'sail', 'card', 'bow'];
export default async (K) => {
  const { hex, W, C, hood, sweat, tee, crew, pocket, button, hem, front, zip, collar, bow, puff, top, pants, bottom, under, skirt, Trim, strap, shoes, clamp, mul, mix, noise } = K;
  const cloth = (p, a, b) => {
    const c = mix(a, b, 0.4), d = C.ecru;
    const star = (q) => { const v = q.y - 0.686; return q.z > 0 && Math.hypot(q.x, v) < 0.083 * (0.73 + 0.27 * Math.cos(5 * (Math.atan2(v, q.x) - Math.PI / 2))); };
    // one sprig low on the front, away from where a pattern may be sewn (the breast and the cuff), and the rest of the cloth plain
    const sprig = (k, ring, eye, cup) => (q) => { const x = q.x + 0.088, v = q.y - 0.566, at = (X, Y, R) => { const e = x - X, f = v - Y, l = Math.hypot(e, f), o = Math.atan2(f, e); if (cup) return Math.abs(e) < R * 0.72 * Math.min(1, (f + R * 1.1) / R) && f > -R && f < R * (0.45 + 0.5 * Math.abs(((Math.abs(e) / R) * 2.8) % 2 - 1)) ? b : null; return l < R * (1 - ring + ring * Math.cos(k * (o - Math.PI / 2))) ? (l < R * 0.3 ? eye : b) : null; }; if (q.part === 'arm' || q.z < 0) return a; const green = hex('#7f9163'); return at(0, 0.012, 0.021) ?? at(0.033, -0.006, 0.015) ?? at(-0.031, -0.004, 0.015) ?? ([[0, 0], [0.033, -0.018], [-0.031, -0.016]].some(([X, Y]) => Math.abs(x - X * (1 - (Y - v) * 9)) < 0.0021 && v < Y && v > -0.046) ? green : a); };
    return {
      plain: W.plain(a), fine: W.stripes(a, b, 0.052, 0.17), raglan: (q) => (q.part === 'arm' ? b : a), tulip: sprig(3, 0.2, b, true), sun: sprig(11, 0.14, hex('#7a5535')), cosmos: sprig(8, 0.17, hex('#d3a94f')), pansy: sprig(5, 0.16, hex('#e2c878')), stripe: W.stripes(a, b, 0.078, 0.28), rib: W.rib(W.plain(a), 0.012), fleece: W.fleece(W.plain(a)), pin: (q) => ((q.u + 1.2) % 0.045 < 0.003 ? mix(a, b, 0.55) : a), tweed: W.tweed(a, mul(a, 0.92), mix(a, b, 0.14), mix(a, b, 0.42)),
      denim: W.denim(a, 0.18), plaid: W.plaid(a, mix(a, b, 0.7), mul(a, 0.72), 0.07), argyle: W.argyle(a, mix(a, b, 0.5), mix(a, b, 0.2), mix(a, d, 0.5), 0.085, 0.11), satin: W.satin(a), dot: W.dots(a, b, 0.045, 0.21),
      // a few small flowers of the tea bush on the sleeves and along the hem, and none over the chest: the cloth itself stays quiet
      tea: (q) => { const edge = q.part === 'arm' ? q.y < 0.66 : q.y < 0.585; return edge ? W.floral(a, [b, mix(b, d, 0.5)], hex('#c9a04e'), mix(a, hex('#7e9155'), 0.5), 0.062, 0.8)(q) : mul(a, 0.96 + 0.06 * noise(q.u * 40, q.v * 220)); },
      // two leaves that face one another across the buttons, and nothing else
      leaves: (q) => { const r = W.rib(W.plain(a), 0.012)(q), x = Math.abs(q.x) - 0.072, v = q.y - 0.672 - Math.abs(x) * 0.25; return q.part !== 'arm' && q.z > 0 && Math.abs(x) / 0.03 + Math.abs(v) / 0.043 < 1 ? (Math.abs(x) < 0.0022 ? mix(a, b, 0.35) : b) : r; },
            split: (q) => (q.y > (q.part === 'arm' ? 0.69 : 0.7) ? b : a), yoke: (q) => (q.y > 0.733 || (q.part === 'arm' && q.y < 0.61) ? b : a), diagonal: (q) => { const t = q.y + q.x * 0.64; return (t > 0.645 && t < 0.684) || (t > 0.695 && t < 0.703) ? b : a; },
      baseball: (q) => (q.part === 'arm' ? b : W.stripes(a, b, 0.105, 0.28)({ ...q, v: q.u })), vest: (q) => (q.part === 'arm' ? b : a), side: (q) => (Math.abs(q.x) > 0.183 && Math.abs(q.z) < 0.025 ? b : a), knee: (q) => (q.z > 0.035 && q.y > 0.18 && q.y < 0.3 ? b : a),
      hem: (q) => (q.y < 0.29 && q.y > 0.272 ? b : a), band: (q) => (Math.floor(q.y * 26) % 3 === 0 ? b : a), star: (q) => (star(q) ? b : a),
    }[p];
  };
  for (const { id, name, style, cut: k, pattern, base, trim, price = 0, sold, from } of all) {
    if (!ready.includes(id)) continue;
    const a = hex(base), b = hex(trim), c = mix(a, b, 0.4), fn = cloth(pattern, a, b), note = style;
    if (id[0] === 't') {
      let ps = SHORT.includes(k) ? tee() : sweat();
      if (LOOSE.includes(k)) ps = puff(ps, k === 'smock' ? 0.27 : 0.13);
      await top(id, name, price, note, ps, fn, (t, S) => {
        if (COLLAR.includes(k)) collar(t, S, k === 'jacket' ? c : b, (x) => (k === 'sail' ? 0.097 + 0.045 * Math.min(1, x / 90) : k === 'bow' ? 0.068 + 0.017 * Math.cos(x * 0.03) : 0.038 + 0.072 * (1 - clamp(x / 68))), { gap: k === 'jacket' || k === 'double' ? 14 : 6, stand: 0.004 });
        else crew(t, S, ['tee', 'neck', 'half'].includes(k) ? b : a, k === 'neck' ? 0.05 : 0.024);
        if (k === 'hood') hood(t, S, a, { big: 1.24, cord: b, len: 0.108 });
        if (['card', 'shirt', 'open', 'jacket'].includes(k)) front(t, S, k === 'open' ? b : mul(a, 0.87), { n: k === 'jacket' ? 3 : 5, but: k === 'shirt' ? C.ecru : b, w: k === 'open' ? 16 : 6, y: [0.528, 0.773] });
        if (k === 'double') for (const e of [-1, 1]) for (let j = 0; j < 3; j++) button(t, S, e * 0.31, 0.695 - 0.064 * j, 0.013, b);
        if (['utility', 'zip', 'half'].includes(k)) zip(t, S, [k === 'half' ? 0.672 : 0.535, 0.818], b);
        if (['pocket', 'shirt', 'box'].includes(k)) pocket(t, S, k === 'box' ? b : c, 34, 0.717, 36, 0.083, { o: 0.009 });
        if (k === 'utility' || k === 'jacket') for (const e of [-1, 1]) pocket(t, S, mix(a, b, 0.24), e * 34, k === 'utility' ? 0.726 : 0.644, 38, 0.09, { flap: b, o: 0.009 });
        if (k === 'bow' || k === 'sail') bow(t, S.P(0, 0.74, 0.022), [0, 0.1, 1], k === 'bow' ? 0.053 : 0.037, b, { tails: 1.48 });
        if (k === 'smock' || k === 'sport') for (let j = 0; j < 3; j++) button(t, S, 0, 0.752 - j * 0.044, 0.009, C.ecru, 0.011);
        if (['sweat', 'neck', 'tee', 'box', 'hood', 'sport', 'half', 'card'].includes(k)) hem(t, S, b, k === 'box' ? 0.04 : 0.02, 0.004);
      }, SHORT.includes(k) ? 'seungjun' : 'minjae');
    } else if (id[0] === 'b') {
      if (['pleat', 'maxi', 'flare'].includes(k)) {
        const t = new Trim(), y = k === 'maxi' ? 0.176 : k === 'flare' ? 0.222 : 0.212;
        skirt(t, { y1: y, flare: k === 'flare' ? 0.092 : 0.061, pleats: k === 'pleat' ? 13 : 0, depth: 0.012, wave: k === 'pleat' ? 0.003 : 0.009, waves: 10, fn });
        under(t, y + 0.015, 0.19, a); bottom(id, name, price, note, [], t, true);
      } else await pants(id, name, price, note, 'seungjun', fn, (x, y, z) => { const mid = Math.sign(x) * 0.11, u = clamp((0.4 - y) / 0.32), f = 1 + (k === 'bell' ? 0.37 * u * u : k === 'taper' || k === 'jog' ? -0.23 * u : k === 'wide' ? 0.13 * u : k === 'bag' ? 0.21 * Math.sin(u * 2.3) : 0); return [mid + (x - mid) * f, y, z * f]; });
    } else await shoes(id, name, price, note, k === 'strap' || k === 'slip' ? 'minseo' : 'seungjun', (q) => (q.y > 0.12 ? C.ecru : q.y < 0.021 ? b : k === 'lace' && q.y > 0.06 && q.z > 0.026 && Math.abs(Math.abs(q.x) - 0.108) < 0.026 && ((q.z * 73) % 1) < 0.29 ? b : a), k === 'strap' ? (t, at) => strap(t, b, C.pearl, at) : null, k === 'sole' ? 1.05 : 0.95, k === 'slip');
    Object.assign(K.cat[id], { sold }, from ? { from } : {}, ['spring', 'summer', 'autumn', 'winter'].includes(sold) ? { season: sold } : {});
  }
};
