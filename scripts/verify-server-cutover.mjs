// Run against a built Pages directory. Local accounts and world only.
// node --experimental-strip-types scripts/verify-server-cutover.mjs <pages-dir>
import assert from 'node:assert/strict';
import { launchBrowser, login, serve, setup } from './ui-harness.mjs';

const cf = 'bumtadew-village.junlee122.workers.dev';
const site = await serve(process.argv[2] || 'out');
let browser;
try {
  browser = await launchBrowser();
  for (const mode of ['default', 'outage', 'off']) {
    const h = await setup({ browser, base: site.url, actor: 7, defaultServer: true });
    try {
      const seen = [], socket = [], errors = [];
      const p = h.page;
      let opened = false, revision = 500;
      const fixture = { ...h.member, sequence: 0, epoch: 0, code: '' };
      await p.routeWebSocket('wss://' + cf + '/functions/v1/hohyeon-api/ws', ws => {
        socket.push('connect');
        if (mode === 'outage') return ws.close();
        ws.onMessage(async raw => {
          try {
            if (raw === 'ping') return ws.send('pong');
            const { t, command, id } = JSON.parse(raw);
            if (t !== 'w') return;
            socket.push(command.op);
            const data = await h.run(fixture, command.op, command);
            ws.send(JSON.stringify({ t: 'r', id, status: data.status || 200, data: { ...data, revision: ++revision } }));
            if (command.op === 'open' && data.ok) opened = true;
          } catch (e) { errors.push(e.message); }
        });
      });
      await p.route('**/functions/v1/hohyeon-*', async route => {
        const req = route.request();
        const { hostname, pathname } = new URL(req.url());
        if (req.method() !== 'POST') return route.fallback();
        const body = req.postDataJSON();
        const source = hostname === cf ? 'worker' : hostname.endsWith('.supabase.co') ? 'edge' : 'unknown';
        const kind = pathname.endsWith('-auth') ? 'auth' : 'api';
        seen.push([source, kind, body.command?.op || body.op]);
        if (source === 'worker' && mode === 'outage') return route.abort('failed');
        return route.fallback();
      });
      p.on('response', async r => {
        if (!r.ok() || !r.url().endsWith('/hohyeon-api')) return;
        if (r.request().postDataJSON()?.command?.op === 'open') opened = true;
      });
      await login(h, site.url + (mode === 'off' ? '?server=off' : ''));
      await p.getByTestId('village-return').waitFor({ timeout: 120000 });
      for (let i = 0; i < 150 && !opened; ++i) await h.sleep(200);
      await h.sleep(500);
      console.log(mode, JSON.stringify({ seen, socket, opened, errors, pageErrors: h.errors }));
      assert.ok(opened);
      assert.ok(seen.some(([host, kind]) => host === 'edge' && kind === 'auth'));
      assert.ok(!seen.some(([host, kind]) => host === 'unknown' || (kind === 'auth' && host !== 'edge')));
      const api = seen.filter(([, kind]) => kind === 'api').map(([host]) => host);
      if (mode === 'default') {
        assert.ok(socket.includes('open') || socket.includes('read'));
        assert.ok(!api.includes('edge'));
      } else {
        assert.ok(api.includes('edge'));
        if (mode === 'off') assert.ok(!socket.length && !api.includes('worker'));
        else assert.equal(api[0], 'worker');
      }
      assert.deepEqual([...errors, ...h.errors], []);
    } finally { await h.close(); }
  }
} finally { await browser?.close(); site.close(); }
