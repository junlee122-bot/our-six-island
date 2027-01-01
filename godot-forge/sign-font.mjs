// A single local font must be ready before Work.sign measures any canvas.
import { readFile } from 'node:fs/promises';

export async function installSignFont(page, source = new URL('../godot/fonts/YeonSung.ttf', import.meta.url)) {
  const data = (await readFile(source)).toString('base64');
  await page.setContent('<!doctype html><meta charset="utf-8"><body></body>');
  await page.evaluate(async (encoded) => {
    const bytes = Uint8Array.from(atob(encoded), ch => ch.charCodeAt(0));
    const face = new FontFace('Yeon Sung', bytes.buffer, { style: 'normal', weight: '400' });
    await face.load();
    document.fonts.add(face);
    await document.fonts.ready;
    if (face.status !== 'loaded' || !document.fonts.has(face))
      throw new Error('Cannot load the local Yeon Sung sign font');
  }, data);
}
