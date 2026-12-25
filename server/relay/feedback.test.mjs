// 运行：node --test server/relay/feedback.test.mjs
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';

import { createPusher } from './feedback.mjs';
import { createHandler } from './relay.mjs';
import { openUserStore } from './user_store.mjs';

const MESSAGE = { summary: '摘要', content: '课表解析有问题' };
const LIMITS = {
  perAddress: { max: 2, windowMs: 60_000 },
  perAddressDay: { max: 100, windowMs: 60_000 },
  total: { max: 100, windowMs: 60_000 },
};
const servers = [];
let folder;

const listen = async (handler) => {
  const server = createServer(handler);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  servers.push(server);
  return `http://127.0.0.1:${server.address().port}`;
};

/** Starts a relay; returns a function that posts feedback to it. */
async function relayWith(options) {
  const base = await listen(createHandler({
    invitesFile: join(folder, 'invites.json'), webRoot: folder,
    store: openUserStore(':memory:'), ...options,
  }));
  return async (data, headers = { 'Content-Type': 'application/json' }) =>
    (await fetch(`${base}/feedback`, {
      method: 'POST', headers, body: JSON.stringify(data),
    })).status;
}

before(async () => { folder = await mkdtemp(join(tmpdir(), 'feedback-')); });
after(() => servers.forEach((server) => server.close()));

test('passes feedback on without a sign-in', async () => {
  const pushed = [];
  const post = await relayWith({ pushFeedback: async (m) => { pushed.push(m); } });
  assert.equal(await post({ ...MESSAGE, uids: ['someone else'] }), 200);
  assert.deepEqual(pushed, [MESSAGE]);
});

test('refuses unusable feedback and other web sites', async () => {
  const pushed = [];
  const post = await relayWith({ pushFeedback: async (m) => { pushed.push(m); } });
  assert.equal(await post({ summary: '摘要' }), 400);
  assert.equal(await post({ ...MESSAGE, content: ' ' }), 400);
  assert.equal(await post({ ...MESSAGE, content: 'x'.repeat(2001) }), 400);
  assert.equal(await post({ ...MESSAGE, summary: ['x'] }), 400);
  assert.equal(await post({ ...MESSAGE, content: 'x'.repeat(20_000) }), 413);
  assert.equal(await post(MESSAGE, { 'Content-Type': 'text/plain' }), 415);
  assert.deepEqual(pushed, []);
});

test('limits how much one address may send', async () => {
  const post = await relayWith({ pushFeedback: async () => {}, feedbackLimits: LIMITS });
  assert.equal(await post(MESSAGE), 200);
  assert.equal(await post(MESSAGE), 200);
  assert.equal(await post(MESSAGE), 429);

  const daily = await relayWith({
    pushFeedback: async () => {},
    feedbackLimits: { ...LIMITS, perAddressDay: { max: 1, windowMs: 60_000 } },
  });
  assert.equal(await daily(MESSAGE), 200);
  assert.equal(await daily(MESSAGE), 429);
});

test('reports when feedback is not set up or fails', async () => {
  assert.equal(await (await relayWith({ pushFeedback: null }))(MESSAGE), 503);
  const failing = await relayWith({ pushFeedback: async () => { throw new Error('x'); } });
  assert.equal(await failing(MESSAGE), 502);
});

test('pusher adds the credentials and checks the reply', async () => {
  const seen = [];
  let code = 1000;
  let data = [{ code: 1000 }];
  const url = await listen(async (req, res) => {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    seen.push(JSON.parse(Buffer.concat(chunks).toString()));
    res.end(JSON.stringify({ code, data }));
  });
  const file = join(folder, 'feedback.json');
  await writeFile(file, JSON.stringify({ appToken: 'T', uid: 'U' }));
  const push = createPusher(file, { url });
  await push(MESSAGE);
  assert.deepEqual(seen[0], {
    appToken: 'T', uids: ['U'], ...MESSAGE, contentType: 3, verifyPayType: 0,
  });
  data = [{ code: 1001 }];
  await assert.rejects(push(MESSAGE));
  code = 1001;
  await assert.rejects(push(MESSAGE));

  await writeFile(file, JSON.stringify({ appToken: 'T' }));
  assert.equal(createPusher(file), null);
  assert.equal(createPusher(join(folder, 'missing.json')), null);
  assert.equal(createPusher(undefined), null);
});
