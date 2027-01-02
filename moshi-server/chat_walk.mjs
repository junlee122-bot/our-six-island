// node moshi-server/chat_walk.mjs <Godot 4 console> <path to godot project>
// No cloud, stored keys or shared data. The three games share only the throwaway worker and barrier folder.
import { spawn } from 'node:child_process';
import { access, mkdir, mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { createInterface } from 'node:readline';
import { build } from 'esbuild';
import { Miniflare } from 'miniflare';

const [godot, source = 'godot'] = process.argv.slice(2);
if (!godot) throw Error('node moshi-server/chat_walk.mjs <godot console executable> <godot project directory>');
const project = resolve(source), who = ['dowon', 'minjae', 'chaerin'], kids = [], exits = [];
await access(join(project, 'project.godot'));
await access(join(project, 'check_chat_walk.gd'));
const { outputFiles: [js] } = await build({ entryPoints: ['moshi-server/src/worker.ts'], bundle: true, external: ['cloudflare:*'], format: 'esm', write: false });
const dir = await mkdtemp(join(tmpdir(), 'moshi-chat-check-'));
const owner = 'only-for-this-throwaway-chat-check';
const mf = new Miniflare({
  host: '127.0.0.1', port: 0, compatibilityDate: '2026-05-01', modules: true, script: js.text,
  durableObjects: { ISLAND: { className: 'Island', useSQLite: true } }, bindings: { STAGE: 'local', OWNER_KEY: owner },
});
const ready = new Set();
let timer;
try {
  const root = await mf.ready;
  if (root.hostname !== '127.0.0.1') throw Error('Local test only');
  const ask = async (path, body) => {
    const r = await fetch(new URL(path, root), { method: 'POST', body: JSON.stringify(body), headers: {
      'x-moshi': '2', ...(path.startsWith('/owner/') && { authorization: 'Bearer ' + owner }),
    } });
    if (!r.ok) throw Error(path + ' ' + r.status);
    return r.json();
  };
  const prepare = async name => {
    const { code } = await ask('/owner/invite', { who: name });
    const { key } = await ask('/join', { code });
    if (typeof key !== 'string' || key.length !== 43) throw Error('Could not join test island');
    const home = join(dir, name);
    await mkdir(home);
    const env = {
      ...process.env, APPDATA: home, LOCALAPPDATA: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home,
      MOSHI_AS: name, MOSHI_KEY: key, MOSHI_URL: root.origin, MOSHI_BARRIER: dir.replaceAll('\\', '/'),
    };
    return { name, key, env };
  };
  const start = ({ name, key, env }) => {
    return new Promise((done, fail) => {
      let passed = false, errors = 0;
      const child = spawn(godot, ['--headless', '--path', project, '--script', 'res://check_chat_walk.gd'], {
        stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true, env,
      });
      kids.push(child);
      exits.push(new Promise(r => child.once('close', () => r())));
      child.once('error', fail);
      for (const pipe of [child.stdout, child.stderr]) {
        createInterface({ input: pipe, crlfDelay: Infinity }).on('line', raw => {
          const line = raw.trim().replaceAll(key, '[test]');
          if (/SCRIPT ERROR|Parse Error|Compile Error|^ERROR:/.test(line)) errors++;
          if (/^CHAT |SCRIPT ERROR|Parse Error|Compile Error|^ERROR:|^at: .*gd:/.test(line)) console.log(name, line.slice(0, 240));
          if (line === 'CHAT ready' && !ready.has(name)) {
            ready.add(name);
            if (ready.size === who.length) writeFile(join(dir, 'ready'), 'ok', { flag: 'wx' }).catch(fail);
          }
          if (line === 'CHAT passed') passed = true;
        });
      }
      child.once('close', status => {
        if (status !== 0 || errors || !passed || !ready.has(name)) fail(Error(name + ' failed, exit=' + status + ' errors=' + errors));
        else done();
      });
    });
  };
  const games = await Promise.all(who.map(prepare));
  await Promise.race([
    Promise.all(games.map(start)),
    new Promise((_, fail) => { timer = setTimeout(() => fail(Error('Godot chat test timed out')), 120_000); }),
  ]);
  console.log('3 headless games on one local Worker passed');
} finally {
  clearTimeout(timer);
  for (const child of kids) if (child.exitCode === null && !child.killed) child.kill();
  await Promise.allSettled(exits);
  await mf.dispose();
  await rm(dir, { recursive: true, force: true, maxRetries: 3 });
}
