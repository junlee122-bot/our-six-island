// 시작 옷 네 벌: 첫 배를 타기 전에 고르고(godot/boarding.gd), 모두가 처음부터 가지고 있다. 값이 0이라 옷집에는 걸리지 않는다.
export const season = 'always';
export const free = true;
/** What belongs together; each piece can also be worn with anything else. */
export const sets = { '새벽 나루': ['t_sail', 'b_deck', 's_tide'], '낮잠 공원': ['t_smock', 'b_culotte', 's_acorn'], '비 갠 골목': ['t_anorak', 'b_taper', 's_puddle'], '노을 편지': ['t_letter', 'b_gore', 's_letter'] };
/** Shown together: who, top, bottom, shoes. */
export const looks = [['dowon', ...sets['새벽 나루']], ['seungjun', ...sets['낮잠 공원']], ['gangjae', ...sets['비 갠 골목']], ['minseo', ...sets['노을 편지']]];
export default async ({ W, C, GIRTH, Trim, noise, hex, mix, mul, clamp, lerp, ss, tops, sweat, tee, level, puff, top, button, collar, crew, zip, hem, mel, skirt, under, bottom, pants, shoes, strap }) => {
  const sea = hex('#7597a0'), sand = hex('#dccbae'), peach = hex('#deb99d'), sage = hex('#98a68a'), acorn = hex('#8b6a57'), straw = hex('#cfb581'), slate = hex('#707d88'), pond = hex('#4d5e63'), rose = hex('#ab8584'), dusk = hex('#655c74'), clay = hex('#b08d7a');
  const linen = (c) => (q) => mul(c, 0.95 + 0.04 * noise(q.u * 26, q.v * 260) + 0.04 * noise(q.u * 260, q.v * 26));
  // 새벽 나루: a square collar over the back, one pale line along it
  await top('t_sail', '나루 등판 셔츠', 0, '등을 덮는 네모난 깃에 흰 선 한 줄', tee(), linen(sea), (t, S) => { crew(t, S, C.white, 0.02); collar(t, S, sea, (a) => (a > 118 ? 0.118 : lerp(0.088, 0.055, ss(12, 80, a)) + 0.063 * ss(96, 118, a)), { gap: 9, o: 0.008, paint: (u, w) => mul(w > 0.74 && w < 0.86 ? C.white : sea, 0.97 + 0.05 * (1 - w)) }); }, 'seungjun');
  await pants('b_deck', '접단 칠부바지', 0, '종아리가 보이게 두 번 접은 단', 'seungjun', (q) => mul(linen(sand)(q), q.y < 0.212 ? 1.05 : q.y < 0.218 ? 0.8 : 1), (x, y, z) => { const k = clamp((0.4 - y) / 0.32); return [x * (1 + 0.02 * k), y < 0.4 ? lerp(0.4, 0.172, k) : y, z * (1 + 0.04 * k)]; }, null, true);
  await shoes('s_tide', '물새 띠 운동화', 0, '바깥쪽에 비스듬한 띠 하나', 'gangjae', (q) => (q.y < 0.03 ? C.white : Math.abs(q.z - 0.035 - (q.y - 0.06) * 0.7) < 0.011 && q.y < 0.1 ? sea : C.ecru));
  // 낮잠 공원: gathers running out from the neck
  await top('t_smock', '구름 주름 스목', 0, '둥근 목에서 퍼지는 잔주름', puff(tee(), 0.24, -0.05, 0.8), (q) => mul(peach, (0.975 + 0.03 * noise(q.u * 90, q.v * 90)) * (q.part === 'torso' ? 1 - 0.13 * Math.pow(Math.abs(Math.sin(q.th * 15)), 3) * ss(0.62, 0.8, q.y) : 1)), (t, S) => { crew(t, S, peach, 0.022); button(t, S, 0, 0.775, 0.0095, C.horn, 0.008); }, 'seungjun');
  { const t = new Trim(); skirt(t, { y1: 0.29, flare: 0.045, wave: 0.004, waves: 6, fn: (q) => { const e = Math.abs(q.th); return mul(linen(sage)(q), e < 0.016 ? 0.74 : e < 0.11 ? 0.93 : 1); } }); under(t, 0.315, 0.18, sage); bottom('b_culotte', '풀밭 바지치마', 0, '앞에 맞주름 하나, 무릎 길이', [], t, true); }
  await shoes('s_acorn', '도토리 단화', 0, '앞코가 둥근 밤색 가죽', 'minseo', (q) => (q.y > 0.115 ? C.ecru : q.y < 0.02 ? mul(sand, 0.9) : mul(acorn, 0.97 + 0.06 * noise(q.x * 60, q.z * 60))), null, 0.92);
  // 비 갠 골목: a windbreaker with half a zip
  await top('t_anorak', '반지퍼 바람막이', 0, '짧은 지퍼와 낮게 선 깃', sweat(), (q) => mul(straw, 0.975 + 0.04 * noise(q.u * 14, q.v * 22)), (t, S) => { zip(t, S, [0.665, 0.822], slate); crew(t, S, straw, 0.04); hem(t, S, mul(straw, 0.97), 0.02, 0.005, 60); }, 'minjae');
  await pants('b_taper', '돌길 배기바지', 0, '허벅지는 넉넉하고 발목은 좁게', 'hohyeon', linen(slate), (x, y, z) => { const s = Math.sign(x) || 1, c = 0.11, up = ss(0.42, 0.3, y) * ss(0.12, 0.26, y), low = ss(0.22, 0.08, y), f = 1 + 0.09 * up - 0.16 * low; return [s * (c + (Math.abs(x) - c) * f), y, -0.008 + (z + 0.008) * f]; });
  await shoes('s_puddle', '웅덩이 고무신', 0, '젖은 길에 신는 낮은 고무신', 'minseo', (q) => (q.y > 0.118 ? C.ecru : q.y < 0.02 ? straw : pond), null, 0.92);
  // 노을 편지: folded over like an envelope
  await top('t_letter', '편지깃 저고리', 0, '봉투처럼 접은 깃에 단추 하나', sweat(), mel(rose, 0.05), (t, S) => { hem(t, S, rose, 0.02, 0.005); collar(t, S, mix(rose, C.ecru, 0.14), (a) => lerp(0.142, 0.03, clamp(a / 62)), { gap: 0.6, o: 0.007, paint: (u, w) => mul(mix(rose, C.ecru, 0.14), w > 0.9 ? 0.86 : 0.97 + 0.04 * (1 - w)) }); button(t, S, 0, 0.703, 0.0115, C.pearl, 0.013); }, 'minjae');
  { const t = new Trim(); skirt(t, { y1: 0.205, flare: 0.075, belly: -0.018, wave: 0.006, waves: 6, fn: (q) => { const e = Math.min(...[0, 1, 2, 3, 4, 5, 6].map((k) => Math.abs(q.u / GIRTH - k / 6 - 0.0001))); return mul(mel(dusk, 0.05)(q), e < 0.003 ? 0.8 : 1); } }); under(t, 0.23, 0.18, dusk); bottom('b_gore', '여섯 폭 치마', 0, '무릎 아래에서 종처럼 퍼지는', [], t, true); }
  await shoes('s_letter', '노을 끈단화', 0, '크림색 끈 하나', 'minseo', (q) => (q.y > 0.115 ? C.ecru : q.y < 0.016 ? mul(C.horn, 0.95) : clay), (t, at) => strap(t, C.ecru, C.ecru, at), 0.92);
  void W; void tops; void level;
};
