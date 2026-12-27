// 여름: 린넨, 면, 반팔과 민소매
export const season = 'summer';
/** Shown together: who, top, bottom, shoes. */
export const looks = [
  ['minseo', 't_blouse', 'b_wrap', 's_espa'], ['dowon', 't_rib', 'b_cotton', 's_espa'], ['gangjae', 't_linen', 'b_linen', 's_slip'],
  ['seungjun', 't_polo', 'b_short', 's_slip'], ['jaemin', 't_pin', 'b_jorts', 's_sneaker'], ['hohyeon', 't_pocket', 'b_linen', 's_espa'],
];
export default async ({ W, C, GIRTH, Trim, noise, mix, mul, lerp, ss, tops, tee, level, puff, top, bow, front, collar, crew, pocket, hem, mel, skirt, under, bottom, pants, shoes }) => {
  await top('t_blouse', '큰깃 블라우스', 1800, '빳빳한 흰 깃에 가는 검정 끈', puff(tee(), 0.26, -0.1, 0.62), (q) => mul(C.white, 0.985 + 0.02 * Math.sin(q.u * 260)), (t, S) => { collar(t, S, C.white, (a) => 0.074 + 0.008 * Math.cos(a * 0.035), { paint: (u, w) => mul(C.white, (w > 0.86 && w < 0.9 ? 0.9 : 1) * (0.98 + 0.03 * w)) }); front(t, S, C.white, { y: [0.5, 0.76], w: 5, n: 5, r: 0.0075 }); bow(t, S.P(0, 0.79, 0.022), [0, 0.25, 1], 0.036, C.black, { tails: 1.6 }); }, 'seungjun');
  const linen = (c) => (q) => mul(c, 0.94 + 0.045 * noise(q.u * 26, q.v * 260) + 0.045 * noise(q.u * 260, q.v * 26));
  await top('t_rib', '골지 민소매', 1100, '도톰한 골지, 군더더기 없는 어깨', tops('gangjae'), W.rib(W.plain(C.white), 0.015, 0.1), (t, S) => hem(t, S, C.white, 0.02), 'gangjae');
  await top('t_linen', '린넨 셔츠', 1900, '걷어 올린 소매, 옅은 하늘색', level(tops('minseo'), 0.462, 0.15), linen(mix(C.sky, C.white, 0.35)), null, 'minseo', { clean: true });
  await top('t_polo', '반팔 니트 카라', 1700, '오트밀 니트, 작은 깃과 단추 둘', tee(), W.rib(mel(C.oat, 0.05), 0.012, 0.07), (t, S) => { front(t, S, C.oat, { y: [0.72, 0.82], w: 6, n: 2, but: C.horn, r: 0.0085, low: 0.735 }); collar(t, S, mul(C.oat, 1.03), (a) => lerp(0.05, 0.034, ss(20, 90, a)), { gap: 7 }); hem(t, S, C.oat, 0.022); }, 'seungjun');
  await top('t_pin', '실줄무늬 반팔', 1200, '흰 바탕에 먹색 실선', tee(), W.stripes(C.white, C.charcoal, 0.034, 0.16), (t, S) => crew(t, S, C.white, 0.02), 'seungjun');
  await top('t_pocket', '주머니 반팔', 1200, '빛바랜 회베이지, 가슴 주머니 하나', tee(), mel(C.greige, 0.05), (t, S) => { pocket(t, S, mul(C.greige, 0.98), 34, 0.735, 30, 0.062, { o: 0.006 }); crew(t, S, C.greige, 0.02); }, 'seungjun');
  await pants('b_linen', '린넨 와이드 팬츠', 1700, '바람이 통하는 오트밀 린넨', 'seungjun', linen(C.oat));
  await pants('b_short', '린넨 반바지', 1300, '무릎 위 길이, 크림색', 'gangjae', linen(C.ecru), null, null, true);
  await pants('b_jorts', '연청 반바지', 1300, '물 빠진 데님, 한 번 접은 단', 'gangjae', (q) => mul(W.denim(C.denim, 0.45)(q), q.y < 0.345 ? 1.08 : 1), null, null, true);
  { const t = new Trim(); skirt(t, { y1: 0.225, flare: 0.036, fn: (q) => { const e = q.u / GIRTH - (0.53 + 0.1 * (0.545 - q.v)); return mul(linen(C.taupe)(q), Math.abs(e) < 0.0035 ? 0.76 : e > 0 && e < 0.02 ? 0.93 : 1); } }); under(t, 0.25, 0.175, C.taupe); bottom('b_wrap', '랩 스커트', 1500, '한쪽으로 여민 린넨', [], t, true); }
  { const t = new Trim(), f = linen(C.white); skirt(t, { y0: 0.545, y1: 0.345, flare: 0.03, wave: 0.004, waves: 11, fn: f, px: [900, 110] }); skirt(t, { y0: 0.36, y1: 0.185, flare: 0.05, wave: 0.01, waves: 17, o: 0.014, fn: f, px: [900, 110] }); under(t, 0.21, 0.19, C.ecru); bottom('b_cotton', '하얀 면 롱스커트', 1800, '두 단으로 잔주름, 무늬 없이', [], t, true); }
  await shoes('s_espa', '에스파드류', 1200, '에크루 캔버스에 짚 밑창', 'minseo', (q) => (q.y < 0.034 ? mul([214, 186, 142], 0.86 + 0.2 * Math.abs(Math.sin((Math.atan2(q.x - Math.sign(q.x) * 0.1, q.z + 0.03) * 16) + q.y * 160))) : C.ecru), null, 0.9, true);
  await shoes('s_slip', '검정 캔버스화', 1100, '맨발에 신는 납작한 신', 'minseo', (q) => (q.y < 0.028 ? C.white : C.black), null, 0.9, true);
};
