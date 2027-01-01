// node godot-forge/brand/forge.mjs <chromium> [folder for the installer's pictures]
// Draws the app's picture (godot/icon.png, .ico, .icns) and the name (godot-forge/brand/name.png, name.svg), and into that folder every page and
// button of the installer, once for each size Windows may show them in. The pictures of the installer are not kept in the repository: make.mjs draws them again.
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright-core';
import sharp from 'sharp';
import { C, icon, name } from './mark.mjs';
import { ART, W, scenes } from './scene.mjs';
const root = fileURLToPath(new URL('../..', import.meta.url)), here = (f) => join(root, 'godot-forge/brand', f);
export const SIZES = [100, 125, 150, 175, 200], PAGE = 440, GO = [208, 52], NO = [132, 52], WHERE = [132, 24];

// What is said, and over which picture. The island's own voice: short, and what a button says is what it does.
const WORDS = {
  hello: ['hello', '범타듀밸리2를 설치해요', '모시모시 섬으로 가는 배를 준비할게요. 처음이라면 받은 초대 코드를 옆에 두세요.'],
  renew: ['hello', '새 판으로 바꿔요', '게임만 바뀌고 지금까지의 기록은 그대로 있어요.'],
  going: ['going', '섬으로 가는 중이에요', '짐을 싣고 있어요. 끝날 때까지 이 창을 열어 두세요.'],
  stuck: ['going', '설치하지 못했어요', '섬의 기록은 그대로 있어요. 창을 닫고 한 번만 다시 해 주세요.<br>또 이러면 보내 준 친구에게 알려 주세요.'],
  there: ['there', '다 왔어요', '초대 코드는 처음 켤 때 한 번만 넣으면 돼요.<br>다음부터는 바탕 화면의 호랑이를 누르세요.'],
  again: ['there', '새 판으로 바꿨어요', '기록은 그대로 있어요. 바로 이어서 놀 수 있어요.'],
  leave: ['night', '게임을 지울까요?', '섬의 기록은 이 컴퓨터에 남겨 둬요. 다시 설치하면 이어서 놀 수 있어요.'],
  wipe: ['night', '게임을 지우고 있어요', '섬의 기록은 건드리지 않아요.'],
  kept: ['night', '아직 지우지 않았어요', '켜져 있는 게임을 끈 다음, 창을 닫고 다시 해 주세요.'],
  gone: ['night', '게임을 지웠어요', '섬의 기록은 이 컴퓨터에 그대로 있어요. 등대는 켜 둘게요.'],
};
const KEYS = { install: [GO, '설치하기'], change: [GO, '새 판으로 바꾸기'], play: [GO, '섬으로 가기'], remove: [GO, '지우기'], close: [GO, '닫기'], stop: [NO, '그만두기'], later: [NO, '나중에 켜기'], keep: [NO, '그대로 두기'], where: [WHERE, '설치할 곳 바꾸기'] };

const face = async (n, w, f) => `@font-face{font-family:${n};font-weight:${w};src:url(data:font/woff2;base64,${(await readFile(join(root, 'app/ui/fonts', f))).toString('base64')})}`;
const fonts = (await Promise.all([face('J1', 400, 'jua-400-core.woff2'), face('J2', 400, 'jua-400-ext.woff2'), face('P', 400, 'pretendard-400.woff2'), face('P', 600, 'pretendard-600.woff2')])).join('');
const css = `${fonts}*{box-sizing:border-box;margin:0}body{background:${C.cream};color:${C.ink};font:400 15.5px/1.5 P;letter-spacing:-.01em;word-break:keep-all}svg{display:block}
  h1{font:400 27px/1.2 J1,J2;position:absolute;left:36px;top:347px}p{position:absolute;left:36px;top:385px;color:#5f5346}
  b{display:flex;align-items:center;justify-content:center;font:400 19px/1 J1,J2;position:absolute;inset:0;background:${C.cream}}b i{font-style:normal;display:flex;align-items:center;justify-content:center;width:100%;height:100%;border-radius:26px;padding-top:2px}
  .go i{background:#1f5c57;color:#fff;box-shadow:inset 0 0 0 3px #1f5c57,inset 0 0 0 5px #fff4dc}.no i{background:#fffdf6;color:${C.ink};box-shadow:inset 0 0 0 2px #d8cba9;font-size:17px}
  .where i{justify-content:flex-start;font:600 14px/1 P;color:${C.sea};text-decoration:underline;text-underline-offset:4px;border-radius:0;padding:0}`;

// A plain 24 bit picture, the only kind an installer's window takes by itself.
const bmp = async (png) => {
  const { data, info: { width: w, height: h } } = await sharp(png).flatten({ background: C.cream }).removeAlpha().raw().toBuffer({ resolveWithObject: true }), row = Math.ceil(w * 3 / 4) * 4, out = Buffer.alloc(54 + row * h);
  out.write('BM'); out.writeUInt32LE(out.length, 2); out.writeUInt32LE(54, 10); out.writeUInt32LE(40, 14); out.writeInt32LE(w, 18); out.writeInt32LE(h, 22); out.writeUInt16LE(1, 26); out.writeUInt16LE(24, 28); out.writeUInt32LE(row * h, 34);
  for (let y = 0; y < h; y++) for (let x = 0, i = (h - 1 - y) * w * 3, o = 54 + y * row; x < w; x++, i += 3, o += 3) { out[o] = data[i + 2]; out[o + 1] = data[i + 1]; out[o + 2] = data[i]; }
  return out;
};
// Windows: the small ones as it has always read them, the largest as a PNG.
const ico = async (pngs) => {
  const parts = await Promise.all(pngs.map(async ([n, png]) => {
    if (n >= 256) return [n, png];
    const d = await sharp(png).ensureAlpha().raw().toBuffer(), mask = Math.ceil(n / 32) * 4, b = Buffer.alloc(40 + n * n * 4 + mask * n);
    b.writeUInt32LE(40, 0); b.writeInt32LE(n, 4); b.writeInt32LE(n * 2, 8); b.writeUInt16LE(1, 12); b.writeUInt16LE(32, 14); b.writeUInt32LE(n * n * 4, 20);
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const i = ((n - 1 - y) * n + x) * 4, o = 40 + (y * n + x) * 4; b[o] = d[i + 2]; b[o + 1] = d[i + 1]; b[o + 2] = d[i]; b[o + 3] = d[i + 3]; if (d[i + 3] < 128) b[40 + n * n * 4 + y * mask + (x >> 3)] |= 128 >> (x & 7); }
    return [n, b];
  }));
  const top = Buffer.alloc(6 + parts.length * 16); top.writeUInt16LE(1, 2); top.writeUInt16LE(parts.length, 4); let at = top.length;
  parts.forEach(([n, b], i) => { const o = 6 + i * 16; top[o] = top[o + 1] = n & 255; top.writeUInt16LE(1, o + 4); top.writeUInt16LE(32, o + 6); top.writeUInt32LE(b.length, o + 8); top.writeUInt32LE(at, o + 12); at += b.length; });
  return Buffer.concat([top, ...parts.map(([, b]) => b)]);
};
// The Mac: one paper bag with a PNG for every size.
const icns = (parts) => { const l = parts.map(([k, b]) => { const h = Buffer.alloc(8); h.write(k, 'latin1'); h.writeUInt32BE(b.length + 8, 4); return Buffer.concat([h, b]); }), h = Buffer.alloc(8); h.write('icns'); h.writeUInt32BE(8 + l.reduce((n, b) => n + b.length, 0), 4); return Buffer.concat([h, ...l]); };

const b = await chromium.launch({ executablePath: process.argv[2] }), draw = async (w, h, k, html, clear) => {
  const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: k });
  await p.setContent(`<meta charset="utf-8"><style>${css}${clear ? 'body{background:none}' : ''}</style>${html}`); await p.evaluate(() => document.fonts.ready); const r = await p.screenshot({ omitBackground: !!clear }); await p.close(); return r;
};
const pic = (n, o) => draw(n, n, 1, icon(o).replace('width="1024" height="1024"', `width="${n}" height="${n}"`), true);
const big = name({ edge: 15 }), pad = 34, nw = big.w + pad * 2 + 40, nh = big.h + pad * 2 + 24, svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${-nw / 2} ${-pad} ${nw} ${nh}" width="${nw}" height="${nh}">${big.svg}</svg>`;
await writeFile(here('name.svg'), svg); await writeFile(here('name.png'), await draw(Math.ceil(nw), Math.ceil(nh), 1.5, svg, true));
await writeFile(join(root, 'godot/icon.png'), await pic(512, {}));
await writeFile(join(root, 'godot/icon.ico'), await ico(await Promise.all([16, 20, 24, 32, 40, 48, 64, 128, 256].map(async (n) => [n, await pic(n, { small: n < 48 })]))));
const mac = Object.fromEntries(await Promise.all([16, 32, 64, 128, 256, 512, 1024].map(async (n) => [n, await pic(n, { mac: true, small: n < 48 })])));
await writeFile(join(root, 'godot/icon.icns'), icns([['icp4', mac[16]], ['icp5', mac[32]], ['ic11', mac[32]], ['ic12', mac[64]], ['ic07', mac[128]], ['ic13', mac[256]], ['ic08', mac[256]], ['ic14', mac[512]], ['ic09', mac[512]], ['ic10', mac[1024]]]));
// The Mac has no installer: a window with the game on the left and the folder for programs on the right, and one is laid into the other.
// This is the sheet beneath them (the Finder lays the two icons and their names on top itself), and mac-look.png is how it will look with them.
const MAC = [660, 460], mac_ = (look) => { const at = (x, f, t) => look ? `<figure style="position:absolute;left:${x - 90}px;top:212px;width:180px;text-align:center;font:400 13px/1.3 P;color:#1d1d1f">${f}<figcaption>${t}</figcaption></figure>` : '';
  return `<svg width="660" height="214" viewBox="8 96 744 241">${scenes.going()}</svg><svg style="position:absolute;left:0;top:0" width="660" height="460"><path d="M262 278C274 262 288 262 301 278S328 294 342 280Q354 270 368 276L392 277" fill="none" stroke="${C.tiger}" stroke-width="6" stroke-linecap="round"/><path d="M374 262L396 277L377 296" fill="none" stroke="${C.tiger}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg>
  ${at(170, icon({ mac: true }).replace('width="1024" height="1024"', 'width="128" height="128" style="margin:0 auto 2px"'), '범타듀밸리2')}${at(490, '<svg width="128" height="128" viewBox="0 0 128 128" style="margin:0 auto 2px"><path d="M10 34q0 -8 8 -8h28l10 10h54q8 0 8 8v56q0 8 -8 8H18q-8 0 -8 -8Z" fill="#4aa3d8"/><path d="M10 48h108v52q0 8 -8 8H18q-8 0 -8 -8Z" fill="#74c0ec"/><path d="M50 90L64 62L78 90M55 82h18" fill="none" stroke="#3a8fc4" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></svg>', '응용 프로그램')}
  <h1 style="left:0;width:660px;text-align:center;top:376px;font-size:22px">호랑이를 오른쪽 폴더로 옮겨 주세요</h1><p style="left:0;width:660px;text-align:center;top:407px;font-size:14px;line-height:1.45">처음 켤 때 맥이 막으면 시스템 설정의 ‘개인정보 보호 및 보안’에서 <span style="font-weight:600;color:${C.ink}">그래도 열기</span>를 눌러요.</p>`; };
// Windows asks once, in a blue window of its own, before anything of ours can be seen. So what to press is a picture that is sent along with the installer.
// The blue windows are only sketched: grey bars where Windows has its own words.
const blue = (n, more, go) => { const ring = 'box-shadow:0 0 0 5px #f4c55b,0 0 0 9px #e2703a', bar = (w, y) => `<i style="position:absolute;left:34px;top:${y}px;width:${w}px;height:10px;border-radius:5px;background:#ffffff55"></i>`, key = (t, r, w, on) => `<span style="position:absolute;right:${r}px;bottom:28px;width:${w}px;height:44px;border:2px solid #fff;display:flex;align-items:center;justify-content:center;font:600 19px/1 P;${on ? ring : ''}">${t}</span>`;
  return `<section style="position:relative;width:640px;height:${go ? 290 : 270}px;margin:0 auto;background:#1a5fa8;color:#fff"><u style="position:absolute;left:-32px;top:-24px;width:64px;height:64px;border-radius:50%;background:${C.tiger};font:400 34px/66px J1,J2;text-align:center;text-decoration:none">${String(n)}</u><div style="position:absolute;left:34px;top:34px;font:600 28px/1.2 P">Windows의 PC 보호</div>${bar(470, 88)}${bar(390, 110)}${more ? `<span style="position:absolute;left:28px;top:138px;padding:7px 8px;font:600 20px/1 P;text-decoration:underline;border-radius:4px;${ring}">추가 정보</span>` : bar(300, 142) + bar(240, 164)}${key('실행 안 함', 34, 130)}${go ? key('실행', 186, 130, true) : ''}</section>`; };
const GUIDE = [860, 1084], guide = `<svg style="position:absolute;left:0;top:0" width="860" height="290" viewBox="8 88 744 251">${scenes.going()}</svg><div style="position:absolute;left:0;top:306px;width:860px;text-align:center;font:400 42px/1.35 J1,J2">파란 창이 뜨면<br><em style="font-style:normal;color:${C.burnt}">"추가 정보"</em><svg width="58" height="30" viewBox="0 0 58 30" style="display:inline-block;margin:0 16px 3px"><path d="M4 15H52M39 4L52 15L39 26" fill="none" stroke="${C.ink}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg><em style="font-style:normal;color:${C.burnt}">"실행"</em>을 눌러 줘.</div><div style="position:absolute;left:0;top:460px;width:860px">${blue(1, true, false)}<div style="height:36px"></div>${blue(2, false, true)}</div>`;
const to = process.argv[3]; if (to) { await mkdir(to, { recursive: true }); await writeFile(join(to, 'blue.png'), await draw(...GUIDE, 1.5, guide)); await writeFile(join(to, 'mac.png'), await draw(...MAC, 1, mac_())); await writeFile(join(to, 'mac@2x.png'), await draw(...MAC, 2, mac_())); await writeFile(join(to, 'mac-look.png'), await draw(...MAC, 2, mac_(true))); }
if (to) await Promise.all(SIZES.map(async (k) => {
  const d = join(to, String(k)); await mkdir(d, { recursive: true });
  for (const [f, [s, h, t]] of Object.entries(WORDS)) await writeFile(join(d, f + '.bmp'), await bmp(await draw(W, PAGE, k / 100, `<svg width="${W}" height="${ART}" viewBox="0 0 ${W} ${ART}">${scenes[s]()}</svg><h1>${h}</h1><p>${t}</p>`)));
  for (const [f, [[w, h], t]] of Object.entries(KEYS)) await writeFile(join(d, f + '.bmp'), await bmp(await draw(w, h, k / 100, `<b class="${f === 'where' ? 'where' : w === GO[0] ? 'go' : 'no'}"><i>${String(t)}</i></b>`)));
}));
await b.close(); console.log('그렸어요: godot/icon.*, godot-forge/brand/name.*' + (to ? `, ${to}` : ''));
