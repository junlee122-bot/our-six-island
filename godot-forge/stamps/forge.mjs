// Prints the stamps: node godot-forge/stamps/forge.mjs <chromium> [out]
// Two pictures each, white on nothing, so that the notebook may choose the ink: what has been stamped, and the same outline in dots for what has not.
import { createRequire } from 'node:module'
import { mkdirSync, writeFileSync } from 'node:fs'
import { LEAF, MARKS } from './marks.mjs'
const { chromium } = createRequire(import.meta.url)('playwright')
const out = process.argv[3] ?? 'godot/stamps'
mkdirSync(out, { recursive: true })
const b = await chromium.launch({ executablePath: process.argv[2] })
const p = await b.newPage()
const px = 224
for (const [id, mark] of Object.entries(MARKS)) for (const done of [true, false]) {
  const url = await p.evaluate(async ({ mark, done, px, seed }) => {
    const draw = async svg => {
      const i = new Image()
      i.src = 'data:image/svg+xml;utf8,' + encodeURIComponent(svg)
      await i.decode()
      const c = Object.assign(document.createElement('canvas'), { width: px, height: px })
      const g = c.getContext('2d', { willReadFrequently: true })
      g.drawImage(i, 0, 0, px, px)
      return [c, g, g.getImageData(0, 0, px, px)]
    }
    const wrap = s => `<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}" viewBox="-6 -6 112 112">${s}</svg>`
    const [c, g, a] = await draw(wrap(mark))
    const ink = new Float32Array(px * px) // how black it is
    for (let i = 0; i < ink.length; i++) ink[i] = a.data[i * 4 + 3] / 255 * (1 - a.data[i * 4] / 255)
    const v = new Float32Array(px * px)
    if (done) { // wood takes the ink a little unevenly, and the rims print darker
      const [, , n] = await draw(wrap(`<filter id="f" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".16" numOctaves="3" seed="${seed}"/><feColorMatrix values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 2.200 0 0 0 -.55"/></filter><rect x="-6" y="-6" width="112" height="112" filter="url(#f)"/>`))
      for (let i = 0; i < v.length; i++) { const k = n.data[i * 4 + 3] / 255; v[i] = ink[i] * (k < .06 ? .62 + k * 4 : .87 + .13 * Math.min(1, k * 1.5)) }
    } else { // the outer edge alone: what is reached from outside, walked along in dots
      const open = new Uint8Array(px * px), q = [0]
      open[0] = 1
      while (q.length) { const i = q.pop(), x = i % px, y = i / px | 0; for (const [u, w] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + u, Y = y + w, j = Y * px + X; if (X >= 0 && Y >= 0 && X < px && Y < px && !open[j] && ink[j] < .5) { open[j] = 1; q.push(j) } } }
      const left = []
      for (let y = 1; y < px - 1; y++) for (let x = 1; x < px - 1; x++) { const i = y * px + x; if (!open[i] && (open[i - 1] || open[i + 1] || open[i - px] || open[i + px])) left.push([x, y]) }
      const dots = []
      for (const o of left) if (dots.every(d => (d[0] - o[0]) ** 2 + (d[1] - o[1]) ** 2 > 10.5 ** 2)) dots.push(o)
      for (const [X, Y] of dots) for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) { const i = (Y + y) * px + X + x; if (X + x >= 0 && X + x < px && v[i] !== undefined) v[i] = Math.max(v[i], Math.min(1, Math.max(0, 3.1 - Math.hypot(x, y)))) }
    }
    for (let i = 0; i < v.length; i++) { a.data[i * 4] = a.data[i * 4 + 1] = a.data[i * 4 + 2] = 255; a.data[i * 4 + 3] = v[i] * 255 }
    g.putImageData(a, 0, 0)
    return c.toDataURL('image/png')
  }, { mark, done, px, seed: +id.slice(1) })
  writeFileSync(`${out}/${id}${done ? '' : '-dots'}.png`, Buffer.from(url.split(',')[1], 'base64'))
}
writeFileSync(`${out}/leaf.png`, Buffer.from((await p.evaluate(async svg => {
  const i = new Image()
  i.src = 'data:image/svg+xml;utf8,' + encodeURIComponent(svg)
  await i.decode()
  const c = Object.assign(document.createElement('canvas'), { width: 300, height: 600 })
  c.getContext('2d').drawImage(i, 0, 0)
  return c.toDataURL('image/png')
}, LEAF)).split(',')[1], 'base64'))
await b.close()
console.log(Object.keys(MARKS).length, 'stamps')
