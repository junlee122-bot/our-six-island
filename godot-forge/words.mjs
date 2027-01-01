// What residents say and write, from the design papers into the game.
//   node godot-forge/words.mjs     (13-lines.md, 18-stories.md, 19-letters.md, 40-seasons-and-faces.md → godot/words/*.json; the chapters themselves are only counted here)
// The papers are the original: change a line there and run this again.
import { readFile, writeFile, mkdir } from 'node:fs/promises';
const at = new URL('../handover/design/island-3d/', import.meta.url), out = new URL('../godot/words/', import.meta.url);
/** Those who live on the island now. The others wait in the papers. */
export const HERE = { 가붕: 'gabung', '미스 포츈': 'fortune', 미쿠: 'lumi', 예림이: 'jeong', 볼리바스: 'volibas', 뚜깡: 'ttukkang', 몽글: 'mongeul', 무잔: 'muzan', 럭스: 'lux', 나세라: 'nasera', 신짜장: 'jjajang', 신형만: 'hyungman', 봉미선: 'bongmison', 베아트리스: 'beatrice', 샹크스: 'shanks', 프리렌: 'frieren', 힘멜: 'himmel', 쓰레쉬: 'thresh', 그웬: 'gwen', 마키마: 'makima', 발키리: 'valkyrie', 차롱: 'charong' };
/** Guests who go home by boat at night (29-newcomers.md). They write no letters until they settle. */
export const GUESTS = { 나루: 'naru', 단추: 'danchu', 담이: 'dami' };
/** Named in a line, not on the island yet: that line waits too. */
const AWAY = ['봇치', '츠나데', '야니네코', '나모', '하쿠', '잔나', '신이치', '닐라', '메르시'];
const KEY = { 아침: 'morning', 낮: 'day', 저녁: 'dusk', 밤: 'night', 비: 'rain', 눈: 'snow', 봄: 'spring', 여름: 'summer', 가을: 'autumn', '꾸민 것을 보고': 'yard', '낚시 이야기': 'fish', '아주 좋은 선물': 'love', '보통 선물': 'like', '싫은 선물': 'hate', 오랜만에: 'long', '다른 주민 이야기': 'other', 속마음: 'heart', 농담: 'joke', '아는 사이(14)': '14', '친한 사이(30)': '30', '단짝(60)': '60', '가족 같은 사이(100)': '100', '놀이 자리': 'play', '헤어질 때': 'bye' };
const TIER = { 처음: '0', '아는 사이': '14', '친한 사이': '30', 단짝: '60', '가족 같은 사이': '100', 연인: 'lover' };
const parts = (md, mark) => Object.fromEntries(md.split(new RegExp(`^${mark} `, 'm')).slice(1).map((s) => { const [n, ...l] = s.split('\n'); return [n.trim(), l.join('\n')]; }));
const rows = (s) => s.split('\n').filter((l) => /^\|/.test(l) && !/^\| ?-/.test(l)).map((l) => l.split('|').slice(1, -1).map((c) => c.trim().replace(/<br>/g, '\n')));
const md = async (f) => readFile(new URL(f, at), 'utf8'), waits = [], ok = (w, k, t) => { const a = AWAY.find((n) => t.includes(n)); if (a) waits.push(`${w} ${k}: ${t}`); return !a; };
const lines = {}, letters = {}, stories = {}, said = parts(await md('13-lines.md'), '##'), wrote = parts(await md('19-letters.md'), '###'), told = parts(await md('18-stories.md'), '##');
for (const [name, id] of Object.entries(HERE)) {
  const s = said[name]; if (!s) throw Error(`no lines for ${name}`); const o = (lines[id] = { hello: s.match(/^> (.+)$/m)[1] });
  for (const [k, t] of rows(s.split('**연애**')[0].split('**깊은 우정**')[0])) if (KEY[k]) { if (ok(name, k, t)) o[KEY[k]] = t; } else if (k !== '때' && ok(name, k, t)) if (!/^(잘 골랐어요|안 사도)/.test(t)) (o.more ??= []).push(t); // what is said over the counter stays there
  const l = (letters[id] = {}); for (const [k, t, w] of rows(wrote[name] ?? '')) if (TIER[k]) { if (ok(name, `편지 ${k}`, t)) l[TIER[k]] = [t, w]; } else if (k !== '사이') throw Error(`${name}: letter "${k}"?`);
  stories[id] = rows(told[name] ?? '').filter(([k]) => /^정/.test(k)).map(([k, t]) => [+k.match(/\d+/)[0], k.split('\n')[1], t]);
}
const came = parts(await md('29-newcomers.md'), '###');
for (const [name, id] of Object.entries(GUESTS)) { const s = came[name]; if (!s) throw Error(`no lines for ${name}`); const o = (lines[id] = { hello: s.match(/^> (.+)$/m)[1] }); for (const [k, t] of rows(s)) if (KEY[k]) { if (ok(name, k, t)) o[KEY[k]] = t; } else if (k !== '때') throw Error(`${name}: "${k}"?`); }
{ const l = (letters['nasera-hohyeon'] = {}); for (const [k, t, w] of rows((await md('19-letters.md')).split('다섯 통이다.')[1].split('###')[0])) { const n = k.match(/\d+/); if (n) l[n[0]] = [t, w]; } }
for (const [k, t] of rows((await md('19-letters.md')).split('| 답장을 받고 | 대사 |')[1].split('###')[0])) lines[HERE[k]].reply = t;
for (const [k, t] of rows(said['이번 주에 할 말을 다 했을 때'])) if (k !== '누구') lines[HERE[k] ?? GUESTS[k]].again = t;
for (const [w, o] of Object.entries(lines)) if (!o.again) throw Error(`${w}: nothing to say when all has been said`);
/** What comes instead while a chapter has not been lived through: [from when the real words hold, for whom, the words]. */
const before = {};
for (const [n, what, from, whom, t] of rows((await md('19-letters.md')).split('## 겪기 전에는 이렇게 쓴다')[1])) if (HERE[n] ?? GUESTS[n]) { const [kind, ...more] = what.split(' '), k = KEY[more.join(' ')] ?? more.join(' '), w = HERE[n] ?? GUESTS[n], o = kind === '편지' ? letters[w][k]?.[0] : lines[w][k]; if (!o) throw Error(`${n}: nothing under "${what}"`); ((before[w] ??= {})[(kind === '편지' ? '' : 'line') + k] ??= []).push([from === '없음' ? '-' : from, whom, t]); }
/** Small scenes of a season (40-seasons-and-faces.md): three lines with what your hands do in between. What lovers and couples say waits in the paper. */
const moments = { season: {}, help: {} }, WHEN = { 낮: 'day', 저녁: 'dusk', 밤: 'night', 비: 'rain', 눈: 'snow', 안: 'in', 밖: 'out' }, SEASON = { 여름: 'summer', 겨울: 'winter' }, faces = parts(await md('40-seasons-and-faces.md'), '###');
const when = (t, n) => (t ? t.split(',').map((k) => WHEN[k.trim()] ?? (() => { throw Error(`${n}: when is "${k}"?`); })()) : []);
for (const [n, s, w, a, h1, b, h2, c] of rows(faces['철마다 한 번']).slice(1)) (moments.season[HERE[n] ?? GUESTS[n]] ??= {})[SEASON[s]] = { when: when(w, n), say: [a, b, c], hand: [h1, h2] };
for (const [n, s, w, need, first, h, a, b, c] of rows(faces['손을 보탠 날']).slice(1)) (moments.help[HERE[n] ?? GUESTS[n]] ??= {})[SEASON[s]] = { when: when(w, n), need: +need, say: [first, a, b, c], hand: [h, '', ''] };
for (const n of [...Object.values(HERE), ...Object.values(GUESTS)]) if (!moments.season[n]?.summer || !moments.season[n]?.winter) throw Error(`${n}: no scene for a season`);
/** What they say of the weather on you and of a mouthful (44-weather-and-a-bite.md). */
const climate = {}, sky = parts(await md('44-weather-and-a-bite.md'), '##'), HOW = { 차분: 'calm', 웃음: 'laugh', 놀람: 'gasp' }, SKY = { '비 맞은 머리': 'rain_no_umbrella', '옷깃의 눈': 'snow_collar', '떨 때': 'shiver', '불 앞에서': 'hearth_melt', 낙엽: 'autumn_leaf', '비 갠 뒤': 'after_rain' }, BITE = { 끄덕: 'nod', 들썩: 'bounce', 권하기: 'offer', 안듯이: 'sip' };
const known = (o, k, n) => o[k] ?? (() => { throw Error(`${n}: what is "${k}"?`); })();
for (const [n, k, f, t] of rows(sky['날씨 한마디']).slice(1)) (climate[HERE[n] ?? GUESTS[n]] ??= {})[known(SKY, k, n)] = [t, known(HOW, f, n)];
for (const [n, k, f, t] of rows(sky['맛있는 한입']).slice(1)) climate[HERE[n] ?? GUESTS[n]].taste = [t, known(HOW, f, n), known(BITE, k, n)];
for (const n of [...Object.values(HERE), ...Object.values(GUESTS)]) if (Object.keys(climate[n] ?? {}).length !== 7) throw Error(`${n}: not all seven words about weather and food`);
await mkdir(out, { recursive: true }); await writeFile(new URL('climate.json', out), JSON.stringify(climate)); await writeFile(new URL('moments.json', out), JSON.stringify(moments)); await writeFile(new URL('before.json', out), JSON.stringify(before)); await writeFile(new URL('lines.json', out), JSON.stringify(lines)); await writeFile(new URL('letters.json', out), JSON.stringify(letters));
const n = (o) => Object.values(o).reduce((a, v) => a + Object.keys(v).length, 0); console.log(`residents ${Object.keys(lines).length}, lines ${n(lines)}, letters ${n(letters)}, chapters ${Object.values(stories).flat().length}, before ${n(before)}`); console.log(`waiting (${waits.length}):\n  ${waits.join('\n  ')}`);
export { lines, letters, stories };
