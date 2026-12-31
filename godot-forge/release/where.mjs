// Where a file really lies: links and Windows' own ways of writing a path followed to their end, also when it does not exist yet.
import { existsSync, realpathSync } from 'node:fs';
import * as path from 'node:path';
/** `file` with every part of it that exists replaced by what it really is. */
export function truly(file, real = realpathSync.native, there = existsSync, p = path) { let at = p.resolve(file); const rest = []; while (!there(at)) { const up = p.dirname(at); if (up === at) break; rest.unshift(p.basename(at)); at = up; } return p.join(there(at) ? real(at) : at, ...rest); }
/** Is it this folder or anything in it? By its written name or by where it really lies: one is enough. */
export function within(folder, file, p = path, really = (f) => truly(f)) { const one = (a, b) => { const d = p.relative(a, b); return d === '' || !p.isAbsolute(d) && d !== '..' && !d.startsWith('..' + p.sep); }; return one(p.resolve(folder), p.resolve(file)) || one(really(folder), really(file)); }
