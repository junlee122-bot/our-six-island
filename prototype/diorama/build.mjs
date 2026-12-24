// node prototype/diorama/build.mjs <out.html> <screenshot of the current plaza>
import { build } from 'esbuild';
import { readFile, writeFile } from 'node:fs/promises';
const here = new URL('.', import.meta.url).pathname, [out = here + 'dist.html', now] = process.argv.slice(2);
const uri = async (p, t) => `data:${t};base64,${(await readFile(p)).toString('base64')}`;
const js = (await build({ entryPoints: [here + 'src/main.js'], bundle: true, minify: true, format: 'esm', target: 'es2022', write: false, legalComments: 'none', charset: 'utf8' })).outputFiles[0].text.replaceAll('</script', '<\\/script');
let html = await readFile(here + 'src/page.html', 'utf8');
for (const [k, v] of Object.entries({ PORTRAIT: await uri(here + '../../public/assets/lounge/npc-gabung-portrait.webp', 'image/webp'), NOW: now ? await uri(now, 'image/webp') : 'data:,', JS: js })) html = html.replace(`%${k}%`, () => v);
await writeFile(out, html); console.log(out, (html.length / 1024).toFixed(0) + ' KB');
