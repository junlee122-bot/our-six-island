// The pictures of the installer: one crossing. The name waits by the quay, a small boat goes over the sea, and it lies at the island's pier.
// Taking the game away is the same island at night, its light still on: what you made there stays.
import { C, name, head } from './mark.mjs';
export const W = 760, ART = 336; // as wide as the window; below it lies the paper with the words
const DAY = { sky: ['#a9d6d9', '#fbe6c4'], sun: C.sun, cloud: '#fffaf0', far: '#8fc0b4', sea: ['#57aeb0', '#3b8f92', C.sea], crest: '#cdebe4', grass: ['#9dbd6b', '#83a95b'], sand: '#f0dcae', wood: ['#b9784a', '#8f5836'], tree: ['#f4b6c2', '#ea9db0'], pine: ['#5f8f63', '#4b7a57'], wall: '#fdf3df', trunk: '#8a5a3c', rock: '#a9a08f' };
const NIGHT = { sky: ['#1c3350', '#4b5f86'], sun: '#fdf1cf', cloud: '#5d7098', far: '#31496b', sea: ['#2d5f78', '#234c66', '#183a52'], crest: '#6d9fb0', grass: ['#4d7263', '#3d6056'], sand: '#a59c8b', wood: ['#7a5547', '#5d4039'], tree: ['#a88aa8', '#8f7395'], pine: ['#345a58', '#2a4b4d'], wall: '#d9d2c8', trunk: '#54403c', rock: '#686f7c' };
const p = (d, f, more = '') => `<path d="${d}" fill="${f}" ${more}/>`, l = (d, c, w, more = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${more}/>`;
const waves = (y, step, high, from = -40) => { let d = `M${from} ${y}`; for (let x = from; x < W + 80; x += step) d += `q${step / 4} ${-high} ${step / 2} 0t${step / 2} 0`; return d + 'V600H-60Z'; };
const cloud = (x, y, k, c) => `<g transform="translate(${x} ${y}) scale(${k})">${p('M-62 20C-84 20-84-8-60-9C-58-34-22-40-12-22C0-40 34-34 34-12C62-16 70 20 46 20Z', c)}</g>`;
const ripples = (c, l_) => l_.map(([x, y, w]) => l(`M${x} ${y}q${w / 4} -5 ${w / 2} 0t${w / 2} 0`, c, 3)).join('');
const cherry = (x, y, k, t) => `<g transform="translate(${x} ${y}) scale(${k})">${l('M0 0Q3 -22 0 -40M0 -24L12 -36', t.trunk, 8)}<circle cx="-17" cy="-52" r="20" fill="${t.tree[1]}"/><circle cx="18" cy="-50" r="21" fill="${t.tree[1]}"/><circle cx="0" cy="-66" r="24" fill="${t.tree[0]}"/><circle cx="-14" cy="-56" r="13" fill="${t.tree[0]}"/></g>`;
const pine = (x, y, k, t) => `<g transform="translate(${x} ${y}) scale(${k})">${l('M0 0V-14', t.trunk, 7)}${p('M-22 -12Q0 -2 22 -12L0 -46Z', t.pine[1], `stroke="${t.pine[1]}" stroke-width="5" stroke-linejoin="round"`)}${p('M-17 -34Q0 -26 17 -34L0 -66Z', t.pine[0], `stroke="${t.pine[0]}" stroke-width="5" stroke-linejoin="round"`)}</g>`;
const house = (x, y, k, t, roof, lit) => `<g transform="translate(${x} ${y}) scale(${k})"><rect x="-22" y="-30" width="44" height="30" rx="3" fill="${t.wall}"/>${p('M-30 -28L0 -54L30 -28Z', roof, `stroke="${roof}" stroke-width="7" stroke-linejoin="round"`)}<rect x="-15" y="-20" width="12" height="20" rx="5" fill="${t.wood[1]}"/><circle cx="10" cy="-15" r="6" fill="${lit ? C.sun : t.sea[1]}"/></g>`;
const lighthouse = (x, y, k, t, lit) => `<g transform="translate(${x} ${y}) scale(${k})">${lit ? p('M0 -176L-1100 -300V-76Z', C.sun, 'opacity=".26"') + p('M0 -176L-1100 -244V-122Z', C.sun, 'opacity=".22"') : ''}
  ${p('M-27 0L-16 -150H16L27 0Q0 8 -27 0Z', t.wall)}${[[-24.5, -24, 22.5, -42], [-21.5, -66, 19.5, -84], [-18.5, -108, 16.7, -126]].map(([a, b, c, d]) => p(`M${a} ${b}Q0 ${b + 2} ${c} ${d}L${c - 1} ${d - 13}Q0 ${b - 12} ${a + 1} ${b - 14}Z`, lit ? '#b8604a' : C.tiger)).join('')}
  <rect x="-22" y="-160" width="44" height="11" rx="5.5" fill="${lit ? '#1d4a50' : C.sea}"/><rect x="-13" y="-188" width="26" height="29" rx="4" fill="${lit ? C.sun : '#fff6dc'}"/>${l('M-4 -187V-160M5 -187V-160', lit ? C.burnt : C.sea, 2)}${p('M-21 -186Q0 -192 21 -186L0 -212Z', lit ? '#1d4a50' : C.sea, `stroke="${lit ? '#1d4a50' : C.sea}" stroke-width="6" stroke-linejoin="round"`)}<rect x="-8" y="-24" width="16" height="26" rx="8" fill="${lit ? '#1d4a50' : C.sea}"/></g>`;
const quay = (x0, x1, y, t) => { let s = ''; for (let x = x0 + 14; x < x1; x += 46) s += `<rect x="${x}" y="${y}" width="11" height="74" rx="5" fill="${t.wood[1]}"/>`; return s + `<rect x="${x0}" y="${y - 8}" width="${x1 - x0}" height="17" rx="5" fill="${t.wood[0]}"/>` + l(Array.from({ length: Math.floor((x1 - x0) / 24) }, (_, i) => `M${x0 + 20 + i * 24} ${y - 5}v10`).join(''), t.wood[1], 2); };
// the small boat, the tiger looking out over its side; `way` turns it about
const boat = (x, y, k, t, way = 1) => `<g transform="translate(${x} ${y}) scale(${k * way} ${k})">${l('M6 -30V-176', t.wood[1], 8)}${p('M16 -172C66 -140 84 -96 82 -56H16Z', t.wall)}${p('M-4 -160C-36 -126 -50 -92 -50 -60H-4Z', C.sea)}
  ${l('M17 -112Q52 -106 78 -106', t.sand, 3)}<g transform="translate(-90 -108) scale(.52)">${way < 0 ? '<g transform="translate(148 0) scale(-1 1)">' : '<g>'}${head()}</g></g>
  ${p('M-112 -40Q-10 -26 92 -42Q112 -46 124 -64C128 -22 98 14 60 14H-66C-94 14 -106 -10 -112 -40Z', C.burnt)}${l('M-112 -40Q-10 -26 92 -42Q112 -46 124 -64', C.tiger, 9)}${[-46, -6, 34].map((q) => `<circle cx="${q}" cy="-12" r="7.5" fill="${C.sun}" stroke="${C.cream}" stroke-width="3.5"/>`).join('')}</g>`;
const gull = (x, y, k, c) => l(`M${x - 13 * k} ${y}q${7 * k} ${-9 * k} ${13 * k} 0q${6 * k} ${-9 * k} ${13 * k} 0`, c, 3);

let n = 0;
function page(t, far, near, { sun = [380, 120, 92], clouds = [], rip = [], stars = false } = {}) {
  const g = 's' + n++;
  return `<defs><linearGradient id="${g}" x2="0" y2="1"><stop offset="0" stop-color="${t.sky[0]}"/><stop offset="1" stop-color="${t.sky[1]}"/></linearGradient></defs><rect width="${W}" height="${ART + 40}" fill="url(#${g})"/>
    ${stars ? [[60, 40], [140, 86], [212, 30], [300, 74], [402, 34], [470, 92], [548, 26], [700, 44], [34, 120], [250, 128]].map(([x, y], i) => `<circle cx="${x}" cy="${y}" r="${1.6 + i % 3 * .6}" fill="#fdf1cf"/>`).join('') : ''}
    <circle cx="${sun[0]}" cy="${sun[1]}" r="${sun[2]}" fill="${t.sun}"/>${clouds.map(([x, y, k]) => cloud(x, y, k, t.cloud)).join('')}${far}
    ${p(waves(236, 150, 5), t.sea[0])}${ripples(t.crest, rip)}${near}${p(waves(ART - 20, 96, 11, -70), t.sea[2])}${p(waves(ART - 6, 96, 11, -30), C.cream)}`;
}
const isle = (x, y, k, t) => `<g transform="translate(${x} ${y}) scale(${k})">${p('M-120 0C-96 -34 -40 -30 -8 -52C30 -70 74 -30 128 0Z', t.far)}${p('M62 -28L66 -72H76L82 -24Z', t.far)}${p('M62 -72H80L71 -86Z', t.far)}</g>`;
const shore = (t, lit) => `${p('M330 300C340 246 400 214 470 206C560 192 620 168 800 176V360H330Z', t.sand)}${p('M368 290C380 244 430 222 500 212C580 200 640 176 800 184V360H368Z', t.grass[0])}${p('M520 300C560 240 640 226 800 222V360H520Z', t.grass[1])}
  ${pine(520, 214, .9, t)}${pine(560, 206, 1.1, t)}${lighthouse(654, 196, .86, t, lit)}${pine(742, 200, 1.05, t)}${cherry(602, 232, .95, t)}${house(510, 262, 1.15, t, lit ? '#2a5560' : C.sea, lit)}${cherry(448, 262, 1, t)}${house(700, 272, 1.25, t, lit ? '#a4563f' : C.tiger, lit)}${cherry(614, 292, 1.15, t)}${cherry(762, 296, 1.1, t)}`;

export const scenes = {
  hello: () => page(DAY, isle(672, 240, .62, DAY), `${quay(-20, 132, 262, DAY)}${l('M104 254V196', DAY.wood[1], 7)}<rect x="92" y="170" width="24" height="28" rx="6" fill="${C.sun}" stroke="${DAY.wood[1]}" stroke-width="5"/><rect x="24" y="222" width="34" height="32" rx="4" fill="${DAY.wood[0]}" stroke="${DAY.wood[1]}" stroke-width="4"/>${l('M24 238H58', DAY.wood[1], 4)}
    <g transform="translate(388 20) scale(.462)">${name({ sea: false }).svg}</g>`, { sun: [560, 104, 62], clouds: [[86, 70, .9], [676, 86, .8], [150, 142, .5]], rip: [[170, 274, 44], [610, 262, 52], [680, 292, 40], [580, 300, 30]] }),
  going: () => page(DAY, isle(622, 242, 1.05, DAY), `${boat(330, 290, 1.12, DAY)}${l('M130 296q18 -7 36 0t36 0', DAY.crest, 4)}${l('M86 312q18 -7 36 0t36 0', DAY.crest, 3)}`, { sun: [150, 112, 66], clouds: [[470, 62, 1], [700, 112, .7], [60, 62, .7]], rip: [[520, 274, 50], [640, 296, 44], [40, 270, 40], [480, 304, 30]] }) + gull(500, 130, 1, C.sea) + gull(540, 112, .7, C.sea),
  there: () => page(DAY, '', `${shore(DAY, false)}${quay(252, 420, 284, DAY)}${boat(150, 302, .98, DAY)}`, { sun: [300, 104, 62], clouds: [[86, 60, .9], [430, 70, .8]], rip: [[20, 266, 40], [260, 262, 46], [30, 306, 30]] }),
  night: () => page(NIGHT, '', `${shore(NIGHT, true)}${quay(252, 420, 284, NIGHT)}`, { sun: [120, 84, 40], clouds: [[300, 96, .8], [520, 62, .6]], rip: [[40, 270, 60], [150, 290, 46], [70, 306, 34]], stars: true }),
};
