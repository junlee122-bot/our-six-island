// 유찬: short soft brown hair, white track top with a red collar and two navy bands on the sleeve. Stands in until his picture is drawn.
export const name = '유찬';
export default async (K) => {
  const { C, people, sweat, puff, top, zip, collar, hem, wool, pants, shoes, mul, hex, noise, out, lerp, ss } = K, red = hex('#b8443f'), white = hex('#faf8f4');
  await top('x_yuchan', name, 0, '', puff(sweat(), 0.05), (q) => mul(q.part === 'arm' && (Math.abs(q.t - 0.44) < 0.028 || Math.abs(q.t - 0.55) < 0.028) ? C.navy : white, 0.985 + 0.03 * noise(q.u * 170, q.v * 170)), (t, S) => { zip(t, S, [0.5, 0.83], white); collar(t, S, red, (a) => lerp(0.05, 0.036, ss(20, 90, a)), { gap: 6, o: 0.01, stand: 0.012 }); hem(t, S, C.navy, 0.026); }, 'minjae');
  await pants('y_yuchan', name, 0, '', 'seungjun', wool(hex('#5a4840')));
  await shoes('z_yuchan', name, 0, '', 'gangjae', (q) => (q.y < 0.03 ? C.white : white));
  return [K.flip(K.dyed(people.jaemin.filter((p) => p.kind === 'hair'), { of: 42, to: [104, 72, 54] })), K.flip(people.jaemin.filter((p) => p.kind === 'head')), out.x_yuchan, out.y_yuchan, out.z_yuchan];
};
