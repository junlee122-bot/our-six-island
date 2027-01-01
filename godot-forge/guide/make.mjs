// The friends' guide as one file that opens anywhere, with its pictures and letters inside: to send along with the game, or to put up as a page.
//   node godot-forge/guide/make.mjs <안내서.html>
// The words are in index.html, the pictures of the game in pics/ (godot/look_guide.gd takes them, pics.mjs cuts them). What is made does not belong in the repository.
// What the guide puts in quotation marks is what stands on the screen: if the game or the installer no longer says it, nothing is made.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import subset from 'subset-font';
import { ART, W, scenes } from '../brand/scene.mjs';

const here = dirname(fileURLToPath(import.meta.url)), root = resolve(here, '../..');
const inside = (type, b) => `data:${type};base64,${Buffer.from(b).toString('base64')}`;
const THEIRS = ['추가 정보', '실행', '그래도 열기', '손상되었다']; // the words of Windows and of the Mac
function gone(page) {
  const said = ['godot', 'godot/boot'].flatMap((d) => readdirSync(join(root, d)).filter((f) => /^(?!check|look_).*\.gd$/.test(f)).map((f) => join(root, d, f))).concat(join(root, 'godot-forge/installer/windows.nsi')).map((f) => readFileSync(f, 'utf8')).join('\n');
  return [...new Set([...page.replace(/<style>[\s\S]*?<\/style>|<[^>]*>/g, '').matchAll(/"([^"]+)"/g)].map((q) => q[1]))].filter((q) => !THEIRS.includes(q) && !said.includes('"' + q));
}
export async function guide() {
  const page = readFileSync(join(here, 'index.html'), 'utf8'), lost = gone(page);
  if (lost.length) throw new Error('안내서에는 있는데 게임 화면에는 없는 말: ' + lost.join(' / '));
  const words = [...new Set(page.replace(/<style>[\s\S]*?<\/style>/, ''))].join('') + '0123456789'; // the steps count themselves
  const face = async ([name, weight, file]) => `@font-face{font-family:${name};font-weight:${weight};font-display:swap;src:url(${inside('font/woff2', await subset(readFileSync(join(root, 'app/ui/fonts', file)), words, { targetFormat: 'woff2' }))}) format("woff2")}`;
  const fonts = await Promise.all([['Jua', 400, 'jua-400-core.woff2'], ['Jua2', 400, 'jua-400-ext.woff2'], ['Pretendard', 400, 'pretendard-400.woff2'], ['Pretendard', 600, 'pretendard-600.woff2']].map(face)); // Jua2: its rarer letters are kept in a file of their own
  const svg = { 'name.svg': readFileSync(join(here, '../brand/name.svg')), 'night.svg': `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${ART - 24}">${scenes.night()}</svg>` };
  return page.replace('/*fonts*/', () => fonts.join('\n')).replace(/pics\/[\w-]+\.webp/g, (f) => inside('image/webp', readFileSync(join(here, f)))).replace(/src="(\w+\.svg)"/g, (_, f) => `src="${inside('image/svg+xml', svg[f])}"`);
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const out = process.argv[2];
  if (!out) { console.error('이렇게 써요: node godot-forge/guide/make.mjs <안내서.html>'); process.exit(1); }
  if (resolve(out).startsWith(root + sep)) { console.error('만든 안내서는 저장소 밖에 두어 주세요.'); process.exit(1); }
  const page = await guide().catch((e) => { console.error(e.message); process.exit(1); });
  writeFileSync(out, page);
  console.log(`다 됐어요: ${out} (${Math.round(Buffer.byteLength(page) / 1024)}KB)`);
}
