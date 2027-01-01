// Every board on the island and in the rooms is lettered in our own font, to the last syllable, and nothing is fetched for it.
//   node godot-forge/check_signs.mjs <chromium> [folder that forge.mjs has just written]
import fs from 'node:fs/promises';
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { strict as assert } from 'node:assert';
const [exe, out] = process.argv.slice(2);
assert(exe, 'which chromium?');
const abs = fileURLToPath(new URL('..', import.meta.url)), forge = path.join(abs, 'godot-forge');
const require = createRequire(path.join(abs, 'package.json'));
const { chromium } = require('playwright-core'), { build } = require('esbuild');
const { installSignFont } = await import(pathToFileURL(path.join(forge, 'sign-font.mjs')));
const browser = await chromium.launch({ executablePath: exe });
const all = [];
try {
  console.log('Offline Chromium', browser.version());
  const page = await browser.newPage({ offline: true });
  const requests = [];
  page.on('request', req => requests.push(req.url()));
  await assert.rejects(installSignFont(page, path.join(forge, 'missing-sign-font.ttf')));
  await assert.rejects(installSignFont(page, path.join(abs, 'package.json')));
  console.log('Missing and invalid font rejected.');
  for (const [group, prefix] of [['moshi', 's'], ['rooms', 'r']]) {
    await installSignFont(page);
    const dir = path.join(forge, group);
    const contents = group === 'moshi'
      ? "import { BUILD } from './build.js'; import { PLACES } from './map.js'; window.parts=PLACES.map(o=>[o.id,BUILD[o.id]]);"
      : (await fs.readFile(path.join(dir, 'forge.js'), 'utf8')).split('window.dump =')[0] +
        '\nwindow.parts=Object.entries(ROOMS);';
    const src = await build({ stdin: {contents, resolveDir: dir}, bundle:true, format:'iife', write:false });
    await page.addScriptTag({ content: src.outputFiles[0].text });
    const data = await page.evaluate(() => {
      const ink = new WeakMap(), ctx = CanvasRenderingContext2D.prototype, write = ctx.fillText;
      ctx.fillText = function(text,x,y,...rest) {
        const m = this.measureText(text);
        const margins = [x-m.actualBoundingBoxLeft,this.canvas.width-x-m.actualBoundingBoxRight,y-m.actualBoundingBoxAscent,this.canvas.height-y-m.actualBoundingBoxDescent];
        ink.set(this.canvas, {text, font:this.font, margin:Math.min(...margins)});
        return write.call(this,text,x,y,...rest);
      };
      const rows = [];
      try {
        for (const [name, factory] of window.parts) {
          const piece = factory();
          for (const sign of piece.signs) {
            const canvas = sign.t.image;
            const item = ink.get(canvas) ?? {text:'', margin:0, font:'', drawing:true};
            const node = document.createElement('span');
            node.id = 'font_' + rows.length;
            node.style.cssText = 'display:block;white-space:pre';
            node.style.font = item.font;
            node.textContent = item.text;
            document.body.append(node);
            rows.push({name, ...item, image:canvas.toDataURL('image/png').split(',')[1]});
          }
        }
      } finally { ctx.fillText = write; }
      return rows;
    });
    const cdp = await page.context().newCDPSession(page);
    await cdp.send('DOM.enable'); await cdp.send('CSS.enable');
    const {root} = await cdp.send('DOM.getDocument');
    for (const [i, line] of data.entries()) {
      const {nodeId} = await cdp.send('DOM.querySelector',{nodeId:root.nodeId,selector:'#font_'+i});
      const {fonts} = await cdp.send('CSS.getPlatformFontsForNode',{nodeId});
      const file = prefix + i + '.png';
      if (out) assert(Buffer.from(line.image,'base64').equals(await fs.readFile(path.join(out,file))), 'PNG mismatch: '+file);
      if (line.drawing) assert(group === 'moshi' && line.name === 'playhouse' && i>=8 && i<=16, 'Unexpected nontext: '+file);
      const ok = !!line.drawing || fonts.length>0 && fonts.every(font => font.isCustomFont && /yeon.?sung/i.test(font.familyName));
      console.log(file, line.name, line.drawing ? '[drawing]' : line.text, fonts.map(f=>f.familyName).join('/'), 'ink inset',line.margin.toFixed(1), ok ? 'OK' : 'VERIFY');
      all.push({file,text:line.text,ok,margin:line.margin});
    }
    await cdp.detach();
    console.log(group,data.length,'textures,',data.filter(t=>!t.drawing).length,'signs,',new Set(data.filter(t=>!t.drawing).map(t=>t.text)).size,'distinct strings');
  }
  console.log('TOTAL',all.length,'signs',all.filter(t=>t.text).length,'distinct strings',new Set(all.filter(t=>t.text).map(t=>t.text)).size,'without fillText',all.filter(t=>!t.text.trim()).length,'other fonts',all.filter(t=>!t.ok).length,'outside',all.filter(t=>t.margin<0).length,'requests',requests.length,'PNG comparison',!!out);
  assert(all.length && all.every(t=>t.ok && t.margin>=0));
  assert.equal(requests.length,0);
  assert.equal(all.length,62,'Check texture inventory for this revision');
  assert.equal(all.filter(t=>t.text).length,53,'Check sign inventory for this revision');
} finally { await browser.close(); }
