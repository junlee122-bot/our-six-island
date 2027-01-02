// Which drawings something was made from: one mark over the whole of the code that shapes it, as it is bundled, and the signs' font.
// The shapes carry it along (raw/*.json "from"), bake.gd writes it beside what it bakes, and release/build.mjs hands out nothing whose mark is not today's.
//   node godot-forge/from.mjs    says which of the three are still as their code would make them
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { build } from 'esbuild';

const at = (f) => fileURLToPath(new URL(f, import.meta.url));
/** What is baked, where its mark lies, and how it is made again. */
export const PARTS = { island: ['moshi', 'baked/from-island.json'], rooms: ['rooms', 'baked/from-rooms.json'], goods: ['goods', 'goods/from-goods.json'] };
export const mark = async (folder) => { // without names of files or line ends, so that it is the same on every computer
  const r = await build({ entryPoints: [at(`./${folder}/forge.js`)], bundle: true, minify: true, legalComments: 'none', format: 'iife', write: false });
  return createHash('sha256').update(r.outputFiles[0].text).update(readFileSync(at('../godot/fonts/YeonSung.ttf'))).digest('hex').slice(0, 16);
};
/** The parts that are not as their code would make them now: [part, why]. */
export const stale = async (game = at('../godot')) => {
  const l = [];
  for (const [part, [folder, file]] of Object.entries(PARTS)) {
    const has = existsSync(join(game, file)) ? JSON.parse(readFileSync(join(game, file), 'utf8')).from : '';
    if (!has) l.push([part, '무엇으로 구웠는지 적혀 있지 않아요']);
    else if (has !== (await mark(folder))) l.push([part, '굽고 나서 만드는 코드가 바뀌었어요']);
  }
  return l;
};
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const l = await stale();
  for (const [part, why] of l) console.log(`${part}: ${why}. godot-forge/${PARTS[part][0]}/forge.mjs로 만들고 bake.gd -- ${part}로 구워 주세요.`);
  if (!l.length) console.log('섬, 방, 물건 모두 지금 코드로 구운 것이에요.');
  process.exit(l.length ? 1 : 0);
}
