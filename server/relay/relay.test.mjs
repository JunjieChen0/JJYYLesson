// 运行：node --test server/relay/relay.test.mjs
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { mkdtemp, mkdir, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';

import { createHandler } from './relay.mjs';

const KEY = 'test-key-0123456789';
const seen = [];
let upstream;
let relay;
let base;
let target;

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
  const webRoot = join(parent, 'web');
  await mkdir(webRoot);
  await writeFile(join(parent, 'private.txt'), 'private');
  await writeFile(join(webRoot, 'index.html'), '<base href="/">hello');
  relay = await listen(createHandler({
    key: KEY, webRoot, allowedOrigins: new Set([target]),
  }));
  base = `${originOf(relay)}/${KEY}`;
});

after(() => {
  upstream.close();
  relay.close();
});

const send = (envelope) => fetch(`${base}/relay`, {
  method: 'POST',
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

test('serves the web app only below the secret path', async () => {
  assert.equal(await (await fetch(`${base}/`)).text(), `<base href="/${KEY}/">hello`);
  assert.equal((await fetch(base)).url, `${base}/`);
  assert.equal((await fetch(`${originOf(relay)}/`)).status, 404);
  assert.equal((await fetch(`${originOf(relay)}/wrong-key-0123456789/`)).status, 404);
  assert.equal((await fetch(`${originOf(relay)}//`)).status, 404);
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
  const stale = await fetch(`${base}/`, { headers: { 'If-None-Match': '"old"' } });
  assert.equal(stale.status, 200);
});

test('rejects a short key', () => {
  assert.throws(() => createHandler({ key: 'short', webRoot: '.' }));
});
