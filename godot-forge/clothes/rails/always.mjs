// 사계절: 바탕이 되는 옷
export const season = 'always';
/** Shown together: who, top, bottom, shoes. */
export const looks = [
  ['minjae', 't_marine', 'b_wide', 's_sneaker'], ['dowon', 't_rib', 'b_satin', 's_jane'], ['hohyeon', 't_linen', 'b_slacks', 's_loafer'], ['minseo', 't_blouse', 'b_denim', 's_loafer'],
];
export default async ({ W, C, TAU, GIRTH, Trim, mix, mul, sweat, top, crew, hem, skirt, under, bottom, pants, shoes, strap }) => {
  await top('t_marine', '가는 줄무늬 니트', 1700, '에크루 바탕에 남색 실선', sweat(), W.rib(W.stripes(C.ecru, C.navy, 0.045, 0.2), 0.012, 0.05), (t, S) => { hem(t, S, C.ecru); crew(t, S, C.ecru); }, 'minjae');
  { const t = new Trim(); skirt(t, { y1: 0.185, o: 0.014, flare: 0.022, wave: 0.006, waves: 8, fn: W.satin(mix(C.oat, C.white, 0.35)), shade: (u, w) => 0.95 + 0.06 * Math.cos(u * TAU * 8 + 0.6) * w }); under(t, 0.21, 0.17, C.oat); bottom('b_satin', '새틴 롱스커트', 2200, '샴페인색, 발목까지 흐르는 선', [], t, true); }
  { const t = new Trim(); skirt(t, { y1: 0.225, flare: 0.032, fn: (q) => { const c = W.denim(C.indigo, 0.12)(q), seam = Math.min(...[0, 0.25, 0.5, 0.75].map((s) => Math.abs(q.u / GIRTH - s))); return mul(c, seam < 0.003 ? 0.86 : 1); } }); under(t, 0.25, 0.175, C.indigo); bottom('b_denim', '생지 데님 치마', 1700, '짙은 남색, 무릎 아래 길이', [], t, true); }
  await pants('b_wide', '연청 와이드', 1800, '물 빠진 데님, 넉넉한 통', 'seungjun', W.denim(C.denim, 0.3));
  await pants('b_slacks', '크림 슬랙스', 1700, '앞주름 한 줄', 'hohyeon', (q) => mul(C.ecru, Math.abs(Math.abs(q.x) - 0.115) < 0.0035 && q.z > 0 ? 0.88 : 1));
  await shoes('s_jane', '검정 메리제인', 1300, '둥근 앞코에 가는 끈, 흰 양말', 'minseo', (q) => (q.y > 0.115 ? C.white : q.y < 0.014 ? mul(C.black, 0.7) : C.black), (t, at) => strap(t, C.black, C.gold, at), 0.92);
  await shoes('s_loafer', '버건디 로퍼', 1400, '광을 낮춘 가죽', 'minseo', (q) => (q.y > 0.115 ? C.ecru : q.y < 0.016 ? mul(C.black, 0.8) : C.burgundy), null, 0.92);
  await shoes('s_sneaker', '아이보리 운동화', 1200, '뒤꿈치만 회색', 'gangjae', (q) => (q.z < -0.075 && q.y > 0.04 ? C.melange : q.y < 0.03 ? C.white : C.ecru));
};
