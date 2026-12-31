// The table of contents of a Godot 4.8 pack (format 4), by itself or at the end of a Windows game; and a small one written by hand, for the checks.
import { createHash } from 'node:crypto';
const MAGIC = 0x43504447;
/** [{name, at, size, md5, flags}], `at` within the bytes given. Throws when it is none. */
export function entries(b) {
  let s = 0;
  if (b.length < 112) throw Error('not a pack');
  if (b.readUInt32LE(0) !== MAGIC) { // at the end of the game itself
    if (b.readUInt32LE(b.length - 4) !== MAGIC) throw Error('not a pack');
    s = b.length - 12 - Number(b.readBigUInt64LE(b.length - 12));
    if (s < 0 || b.readUInt32LE(s) !== MAGIC) throw Error('not a pack');
  }
  const form = b.readUInt32LE(s + 4), flags = b.readUInt32LE(s + 20);
  if (form < 2 || form > 4) throw Error(`a pack of another kind: ${form}`);
  if (flags & 1) throw Error('its names are locked');
  const files = Number(b.readBigUInt64LE(s + 24)) + (flags & 2 ? s : 0); let p = form >= 3 ? s + Number(b.readBigUInt64LE(s + 32)) : s + 96;
  const n = b.readUInt32LE(p), l = []; p += 4;
  for (let i = 0; i < n; i++) {
    const long = b.readUInt32LE(p), name = b.subarray(p + 4, p + 4 + long).toString('utf8').replace(/\0+$/, '').replace(/^res:\/\//, ''); p += 4 + long;
    l.push({ name, at: files + Number(b.readBigUInt64LE(p)), size: Number(b.readBigUInt64LE(p + 8)), md5: b.subarray(p + 16, p + 32).toString('hex'), flags: b.readUInt32LE(p + 32) }); p += 36;
  }
  return l;
}
export const read = (b, name) => { const e = entries(b).find((q) => q.name === name); return e && b.subarray(e.at, e.at + e.size); };
export function write(files, flags = {}) { // {name: Buffer}; flags {name: number}, as when a file of the base is taken away (2)
  const head = Buffer.alloc(128), dir = [], body = []; let at = 0;
  for (const [name, d] of Object.entries(files)) {
    const nm = Buffer.from(name), long = nm.length + ((4 - (nm.length % 4)) % 4), e = Buffer.alloc(4 + long + 36); e.writeUInt32LE(long, 0); nm.copy(e, 4); e.writeBigUInt64LE(BigInt(at), 4 + long); e.writeBigUInt64LE(BigInt(d.length), 12 + long); createHash('md5').update(d).digest().copy(e, 20 + long); e.writeUInt32LE(flags[name] ?? 0, 36 + long); dir.push(e);
    const pad = Buffer.alloc((32 - (d.length % 32)) % 32); body.push(d, pad); at += d.length + pad.length;
  }
  for (const [v, o] of [[MAGIC, 0], [4, 4], [4, 8], [8, 12], [0, 16], [2, 20]]) head.writeUInt32LE(v, o); head.writeBigUInt64LE(128n, 24); head.writeBigUInt64LE(BigInt(128 + at), 32);
  const n = Buffer.alloc(4); n.writeUInt32LE(dir.length); return Buffer.concat([head, ...body, n, ...dir]);
}
