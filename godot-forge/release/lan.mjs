// A paper for one address at home, made anew for every practice (practice.mjs) and good for thirty days. Only the practice game believes it: it is laid
// into that copy alone. The rule in the game stays as it is: a key is never sent in the open.
import { createHash, generateKeyPairSync, randomBytes, sign } from 'node:crypto';
import { networkInterfaces } from 'node:os';
const tlv = (t, ...c) => { const b = Buffer.concat(c.map((x) => (typeof x === 'string' ? Buffer.from(x) : Buffer.from(x)))), n = b.length; return Buffer.concat([Buffer.from(n < 128 ? [t, n] : n < 256 ? [t, 0x81, n] : [t, 0x82, n >> 8, n & 255]), b]); };
const seq = (...c) => tlv(0x30, ...c), set = (...c) => tlv(0x31, ...c), oid = (...n) => { const o = [n[0] * 40 + n[1]]; for (const v of n.slice(2)) { const l = [v & 127]; for (let q = v >> 7; q; q >>= 7) l.unshift((q & 127) | 128); o.push(...l); } return tlv(6, o); };
const when = (d) => tlv(0x17, d.toISOString().replace(/[-:T]/g, '').slice(2, 14) + 'Z'), octets = (ip) => Buffer.from(ip.split('.').map(Number));
/** {key, crt}: a paper that says "I am this address", signed by itself. */
export function paper(ip, days = 30, now = Date.now()) {
  const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 }), spki = publicKey.export({ type: 'spki', format: 'der' }), alg = seq(oid(1, 2, 840, 113549, 1, 1, 11), tlv(5)), name = seq(set(seq(oid(2, 5, 4, 3), tlv(0x0c, ip))));
  const id = createHash('sha1').update(spki).digest(), more = tlv(0xa3, seq( // may vouch for itself, and is only for this address
    seq(oid(2, 5, 29, 19), tlv(1, [255]), tlv(4, seq(tlv(1, [255])))), seq(oid(2, 5, 29, 14), tlv(4, tlv(4, id))), seq(oid(2, 5, 29, 17), tlv(4, seq(tlv(0x87, octets(ip)), tlv(0x82, ip))))));
  const serial = randomBytes(12); serial[0] = serial[0] & 0x7f | 1;
  const body = seq(tlv(0xa0, tlv(2, [2])), tlv(2, serial), alg, name, seq(when(new Date(now - 864e5)), when(new Date(now + days * 864e5))), name, spki, more);
  const der = seq(body, alg, tlv(3, [0], sign('sha256', body, privateKey)));
  return { key: privateKey.export({ type: 'pkcs8', format: 'pem' }), crt: `-----BEGIN CERTIFICATE-----\n${der.toString('base64').match(/.{1,64}/g).join('\n')}\n-----END CERTIFICATE-----\n` };
}
/** Addresses that lead nowhere but about the house. */
export const home = (ip) => /^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|127\.|169\.254\.)/.test(ip) && /^\d{1,3}(\.\d{1,3}){3}$/.test(ip);
export const mine = () => Object.values(networkInterfaces()).flat().filter((q) => q.family === 'IPv4' && !q.internal && home(q.address)).map((q) => q.address);
