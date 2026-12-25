// 运行：node --test server/relay/relay.test.mjs
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { connect } from 'node:net';
import { execFileSync } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { mkdtemp, mkdir, readFile, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';
import { fileURLToPath } from 'node:url';

import { createHandler } from './relay.mjs';
import { openUserStore } from './user_store.mjs';

const CODE = 'GOODCODE22';
const seen = [];
let upstream;
let relay;
let base;
let target;
let invitesFile;
let webRoot;

const listen = (handler) => new Promise((resolve) => {
  const server = createServer(handler).listen(0, '127.0.0.1', () => resolve(server));
});
const originOf = (server) => `http://127.0.0.1:${server.address().port}`;

before(async () => {
  upstream = await listen(async (req, res) => {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    seen.push({ method: req.method, url: req.url, headers: req.headers,
      body: Buffer.concat(chunks).toString() });
    if (req.url === '/drop') return req.socket.destroy();
    if (req.url === '/login') {
      res.writeHead(302, [
        ['Location', 'https://elsewhere.example/'], ['Set-Cookie', 'A=1; Path=/'],
        ['Set-Cookie', 'B=2; Expires=Wed, 01 Jan 2031 00:00:00 GMT'],
        ['Server', 'secret'],
      ].flat());
      return res.end();
    }
    res.writeHead(200, { 'Content-Type': 'text/html;charset=GBK' });
    return res.end(Buffer.from([0xbf, 0xce, 0xb1, 0xed]));
  });
  target = originOf(upstream);

  const parent = await mkdtemp(join(tmpdir(), 'relay-'));
  webRoot = join(parent, 'web');
  await mkdir(webRoot);
  await writeFile(join(parent, 'private.txt'), 'private');
  await writeFile(join(webRoot, 'index.html'), '<base href="/">hello');
  invitesFile = join(parent, 'invites.json');
  await writeFile(invitesFile, JSON.stringify({ [CODE]: '测试' }));
  relay = await listen(createHandler({
    invitesFile, webRoot, store: openUserStore(':memory:'),
    allowedOrigins: new Set([target]),
  }));
  base = originOf(relay);
});

after(() => {
  upstream.close();
  relay.close();
});

const send = (envelope, { code = CODE, to = base } = {}) => fetch(`${to}/relay`, {
  method: 'POST',
  headers: { 'X-Invite': code },
  body: typeof envelope === 'string' ? envelope : JSON.stringify(envelope),
});

test('forwards form posts with cookies but drops unknown headers', async () => {
  const response = await send({
    method: 'POST', url: `${target}/form`, body: 'a=%E8%AF%BE&b=2',
    headers: { Cookie: 'S=1', 'Content-Type': 'application/x-www-form-urlencoded',
      Host: 'evil.example', 'X-Forwarded-For': '1.2.3.4' },
  });
  const data = await response.json();
  assert.equal(data.status, 200);
  assert.deepEqual([...Buffer.from(data.body, 'base64')], [0xbf, 0xce, 0xb1, 0xed]);
  const request = seen.at(-1);
  assert.equal(request.body, 'a=%E8%AF%BE&b=2');
  assert.equal(request.headers.cookie, 'S=1');
  assert.equal(request.headers.host, new URL(target).host);
  assert.equal(request.headers['x-forwarded-for'], undefined);
});

test('returns redirects unfollowed with every cookie', async () => {
  const data = await (await send({ method: 'GET', url: `${target}/login` })).json();
  assert.equal(data.status, 302);
  assert.deepEqual(data.headers, [
    ['location', 'https://elsewhere.example/'],
    ['set-cookie', 'A=1; Path=/'],
    ['set-cookie', 'B=2; Expires=Wed, 01 Jan 2031 00:00:00 GMT'],
  ]);
});

test('refuses other targets and malformed requests', async () => {
  const before = seen.length;
  for (const url of ['http://169.254.169.254/', 'file:///etc/passwd', 'nonsense',
    `${target}.evil.example/`, target.replace('//', '//user:pw@')]) {
    assert.equal((await send({ method: 'GET', url })).status, 403, url);
  }
  assert.equal((await send({ method: 'DELETE', url: target })).status, 400);
  assert.equal((await send('not json')).status, 400);
  assert.equal((await send('null')).status, 400);
  assert.equal((await send('x'.repeat(1024 * 1024 + 1))).status, 413);
  assert.equal(seen.length, before);
});

test('reports an upstream failure without details', async () => {
  const response = await send({ method: 'GET', url: `${target}/drop` });
  assert.equal(response.status, 502);
  assert.deepEqual(await response.json(), { error: 'upstream failed' });
});

test('serves only files of the web app', async () => {
  const page = await fetch(`${base}/`);
  assert.equal(await page.text(), '<base href="/">hello');
  assert.match(page.headers.get('content-security-policy'), /script-src 'self' 'wasm-unsafe-eval';/);
  assert.equal((await fetch(`${base}//`)).status, 404);
  assert.equal((await fetch(`${base}/missing.js`)).status, 404);
  assert.equal((await fetch(`${base}/..%2fprivate.txt`)).status, 404);
  assert.equal((await fetch(`${base}/..%5cprivate.txt`)).status, 404);
  assert.equal((await fetch(`${base}/%zz`)).status, 400);
  assert.equal((await fetch(`${base}/relay`)).status, 405);
});

test('does not resend unchanged files', async () => {
  const first = await fetch(`${base}/`);
  const etag = first.headers.get('etag');
  const again = await fetch(`${base}/`, { headers: { 'If-None-Match': etag } });
  assert.equal(again.status, 304);
  assert.ok(again.headers.get('content-security-policy'));
  const stale = await fetch(`${base}/`, { headers: { 'If-None-Match': '"old"' } });
  assert.equal(stale.status, 200);
});

test('clients that stop reading do not fill the memory', async () => {
  const size = 8 * 1024 * 1024;
  await writeFile(join(webRoot, 'big.bin'), randomBytes(size));
  const reference = Buffer.from(await (await fetch(`${base}/big.bin`)).arrayBuffer());
  assert.equal(reference.length, size);

  const { port } = relay.address();
  const accepted = [];
  relay.on('connection', (socket) => accepted.push(socket));
  const clients = Array.from({ length: 20 }, () => {
    const socket = connect(port, '127.0.0.1');
    socket.on('error', () => {});
    socket.write('GET /big.bin HTTP/1.1\r\nHost: x\r\n\r\n');
    socket.pause();
    return socket;
  });
  await new Promise((resolve) => setTimeout(resolve, 500));
  assert.equal(accepted.length, clients.length);
  for (const socket of accepted) {
    assert.ok(socket.writableLength < 1024 * 1024, `${socket.writableLength}`);
  }
  clients.forEach((socket) => socket.destroy());
});

test('relays nothing without a valid invite code', async () => {
  const before = seen.length;
  for (const code of ['', 'WRONGCODE2', 'toString', '__proto__']) {
    assert.equal((await send({ method: 'GET', url: target }, { code })).status, 401, code);
  }
  const check = (code) => fetch(`${base}/invite`, {
    method: 'POST', headers: { 'X-Invite': code },
  });
  assert.equal((await check(CODE)).status, 200);
  assert.equal((await check('WRONGCODE2')).status, 401);
  assert.equal(seen.length, before);
});

test('limits requests, logins and wrong codes', async () => {
  const minute = 60_000;
  const limited = await listen(createHandler({
    invitesFile, webRoot, store: openUserStore(':memory:'),
    allowedOrigins: new Set([target]), loginOrigin: target,
    limits: {
      requests: { max: 4, windowMs: minute },
      trialRequests: { max: 4, windowMs: minute },
      logins: { max: 1, windowMs: minute },
      wrongCode: { max: 1, windowMs: minute },
    },
  }));
  try {
    const to = originOf(limited);
    const status = async (method, code) =>
      (await send({ method, url: `${target}/x` }, { code, to })).status;
    assert.equal(await status('POST'), 200);
    assert.equal(await status('POST'), 429);
    assert.equal(await status('GET'), 200);
    const check = async (code) => (await fetch(`${to}/invite`, {
      method: 'POST', headers: { 'X-Invite': code },
    })).status;
    assert.equal(await check('WRONGCODE2'), 401);
    assert.equal(await check('WRONGCODE2'), 429);
    assert.equal(await check(CODE), 200);
    // A disabled code must stay recognisable for the app.
    assert.equal(await status('GET', 'WRONGCODE2'), 401);
    assert.equal(await status('GET'), 200);
    assert.equal(await status('GET'), 429);
  } finally {
    limited.close();
  }
});

test('invite tool adds and removes codes with immediate effect', async () => {
  const tool = fileURLToPath(new URL('./invite.mjs', import.meta.url));
  const run = (...args) => execFileSync(process.execPath, [tool, ...args], {
    env: { ...process.env, INVITES_FILE: invitesFile }, encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'ignore'],
  });
  const code = run('add', '同学甲').split(' ')[0];
  assert.match(code, /^[A-Z2-9]{10}$/);
  assert.match(run('list'), new RegExp(`${code}  同学甲`));
  assert.equal((await send({ method: 'GET', url: target }, { code })).status, 200);
  run('remove', code);
  assert.equal((await send({ method: 'GET', url: target }, { code })).status, 401);
  assert.deepEqual(JSON.parse(await readFile(invitesFile, 'utf8')), { [CODE]: '测试' });
  assert.throws(() => run('remove', 'NOSUCHCODE'));
});

test('refuses everything when the invites file is damaged', async () => {
  const good = await readFile(invitesFile, 'utf8');
  try {
    for (const bad of ['{', '[]', 'null']) {
      await writeFile(invitesFile, bad);
      const response = await send({ method: 'GET', url: target }, { code: 'length' });
      assert.equal(response.status, 503, bad);
    }
  } finally {
    await writeFile(invitesFile, good);
  }
});
