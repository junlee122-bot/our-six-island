// The little of .zip that is needed: to wrap a game up, and to look into the Mac's without unpacking it.
import { crc32, deflateRawSync, inflateRawSync } from 'node:zlib';
import { writeFileSync } from 'node:fs';
export function zip(file, l) {
  const parts = [], dir = []; let at = 0; const d = new Date(), time = (d.getHours() << 11) | (d.getMinutes() << 5) | (d.getSeconds() >> 1), day = ((d.getFullYear() - 1980) << 9) | ((d.getMonth() + 1) << 5) | d.getDate();
  for (const [n, b] of l) {
    const nm = Buffer.from(n), z = deflateRawSync(b, { level: 6 }), h = Buffer.alloc(30), c = Buffer.alloc(46), crc = crc32(b);
    h.writeUInt32LE(0x04034b50, 0); for (const [v, o] of [[20, 4], [0x800, 6], [8, 8], [time, 10], [day, 12], [nm.length, 26]]) h.writeUInt16LE(v, o); for (const [v, o] of [[crc, 14], [z.length, 18], [b.length, 22]]) h.writeUInt32LE(v, o);
    c.writeUInt32LE(0x02014b50, 0); for (const [v, o] of [[20, 4], [20, 6], [0x800, 8], [8, 10], [time, 12], [day, 14], [nm.length, 28]]) c.writeUInt16LE(v, o); for (const [v, o] of [[crc, 16], [z.length, 20], [b.length, 24], [at, 42]]) c.writeUInt32LE(v, o);
    parts.push(h, nm, z); dir.push(c, nm); at += 30 + nm.length + z.length;
  }
  const size = dir.reduce((n, b) => n + b.length, 0), e = Buffer.alloc(22); e.writeUInt32LE(0x06054b50, 0); e.writeUInt16LE(l.length, 8); e.writeUInt16LE(l.length, 10); e.writeUInt32LE(size, 12); e.writeUInt32LE(at, 16);
  writeFileSync(file, Buffer.concat([...parts, ...dir, e]));
}
/** [{name, mode, size, read()}]; read() throws when what comes out is not what went in. */
export function unzip(b) {
  let e = b.length - 22; while (e >= 0 && b.readUInt32LE(e) !== 0x06054b50) e--; if (e < 0) throw Error('not a zip');
  const n = b.readUInt16LE(e + 10), l = []; let p = b.readUInt32LE(e + 16);
  for (let i = 0; i < n; i++) {
    if (b.readUInt32LE(p) !== 0x02014b50) throw Error('a zip that breaks off');
    const how = b.readUInt16LE(p + 10), crc = b.readUInt32LE(p + 16), packed = b.readUInt32LE(p + 20), size = b.readUInt32LE(p + 24), nl = b.readUInt16LE(p + 28), xl = b.readUInt16LE(p + 30), cl = b.readUInt16LE(p + 32), at = b.readUInt32LE(p + 42);
    l.push({ name: b.subarray(p + 46, p + 46 + nl).toString('utf8'), mode: (b.readUInt32LE(p + 38) >>> 16) & 0o7777, size, read() { const s = at + 30 + b.readUInt16LE(at + 26) + b.readUInt16LE(at + 28), z = b.subarray(s, s + packed), o = how === 8 ? inflateRawSync(z) : Buffer.from(z); if (o.length !== size || crc32(o) !== crc) throw Error(`broken: ${this.name}`); return o; } });
    p += 46 + nl + xl + cl;
  }
  return l;
}
/** What a Mac program was made for: ['x86_64', 'arm64'] */
export function machines(b) {
  const K = { 0x01000007: 'x86_64', 0x0100000c: 'arm64' };
  if (b.readUInt32BE(0) === 0xcafebabe) return Array.from({ length: b.readUInt32BE(4) }, (_, i) => K[b.readUInt32BE(8 + i * 20)] ?? '?');
  return b.readUInt32LE(0) === 0xfeedfacf ? [K[b.readUInt32LE(4)] ?? '?'] : [];
}
