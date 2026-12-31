// The list of what is out, and its signature. Signing happens here and nowhere else: not in the game, not on the island, not on the shelf the parcels lie on.
import { createHash, createPrivateKey, createPublicKey, generateKeyPairSync, sign, verify } from 'node:crypto';
export const sha = (b) => createHash('sha256').update(b).digest('hex');
export const TARGETS = ['win-x64', 'mac-universal'];
/** Throws unless both kinds of computer are in it and everything else is as the games read it (godot/boot/patch.gd). */
export function list({ stage, seq, show, news = '', expires, targets, both = true }) {
  if (!['test', 'main'].includes(stage) || !Number.isSafeInteger(seq) || seq < 1 || !/^\d+(\.\d+){1,3}$/.test(show) || news.length > 200 || !Number.isSafeInteger(expires)) throw Error('not a list');
  if (both && TARGETS.some((t) => !targets[t])) throw Error(`두 기기가 모두 있어야 해요: ${TARGETS.filter((t) => !targets[t]).join(', ')}이 없어요`);
  for (const t of Object.values(targets)) if (!Number.isSafeInteger(t.host) || !t.base || !Array.isArray(t.packs) || t.packs.length > 8 || t.packs.some((p) => !/^[0-9a-f]{64}$/.test(p.sha256) || !(p.bytes > 0 && p.bytes <= 200 << 20))) throw Error('not a list');
  return Buffer.from(JSON.stringify({ game: 'moshi2', stage, seq, show, news, expires, targets }));
}
export const seal = (raw, id, pem) => JSON.stringify({ m: raw.toString('base64'), s: sign('sha256', raw, createPrivateKey(pem)).toString('base64'), k: id });
export const unseal = (envelope, id, pub) => { const e = JSON.parse(envelope), raw = Buffer.from(e.m, 'base64'); if (e.k !== id || !verify('sha256', raw, createPublicKey(pub), Buffer.from(e.s, 'base64'))) throw Error('서명이 맞지 않아요'); return { raw, list: JSON.parse(raw) }; };
/** A pair for trying things out, thrown away afterwards. The real ones are made by the owner, elsewhere, and only the public half ever comes here. */
export const practice = () => generateKeyPairSync('rsa', { modulusLength: 3072, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });
