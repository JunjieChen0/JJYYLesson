// 运行：node --test server/relay/*.test.mjs
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtemp, writeFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, beforeEach, test } from 'node:test';
import { fileURLToPath } from 'node:url';

import { ACCOUNT_LIMITS, parseEmail } from './accounts.mjs';
import { createHandler } from './relay.mjs';
import { openUserStore } from './user_store.mjs';

const FORM = { 'Content-Type': 'application/x-www-form-urlencoded' };
const servers = [];
let school;
let folder;
let store;
let mails;
let mailWorks;
let base;

const listen = (handler) => new Promise((resolve) => {
  const server = createServer(handler).listen(0, '127.0.0.1', () => {
    servers.push(server);
    resolve(`http://127.0.0.1:${server.address().port}`);
  });
});

/** Starts a relay with its own users; the fake school accepts "right". */
async function startRelay(accountLimits = {}) {
  store = openUserStore(':memory:');
  mails = [];
  mailWorks = true;
  base = await listen(createHandler({
    invitesFile: join(folder, 'invites.json'), webRoot: folder, store,
    sendCode: async (email, code) => {
      if (!mailWorks) throw new Error('refused');
      mails.push({ email, code });
    },
    allowedOrigins: new Set([school.login, school.other]), loginOrigin: school.login,
    accountLimits: { ...ACCOUNT_LIMITS, ...accountLimits },
  }));
}

before(async () => {
  folder = await mkdtemp(join(tmpdir(), 'accounts-'));
  await writeFile(join(folder, 'invites.json'), '{}');
  const handler = async (req, res) => {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    const accepted = /password=right|uuid=QR-confirmed/.test(Buffer.concat(chunks).toString());
    // Like CAS, sends the browser to the given service after a logout.
    const service = new URL(req.url, 'http://x').searchParams.get('service');
    const location = accepted ? 'http://service.example/?ticket=ST-1' : service;
    res.writeHead(location ? 302 : 200, location ? { Location: location } : {});
    res.end();
  };
  school = { login: await listen(handler), other: await listen(handler) };
});

beforeEach(() => startRelay());

after(() => servers.forEach((server) => server.close()));

const post = (path, data, headers = {}) => fetch(`${base}/${path}`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', ...headers },
  body: JSON.stringify(data),
});
const statusOf = async (...args) => (await post(...args)).status;
const register = (email) => statusOf('register', { email });
/** Asks for a code and returns the request id with the mailed code. */
async function askCode(email) {
  const response = await post('register', { email });
  assert.equal(response.status, 200);
  return { ...(await response.json()), code: mails.at(-1).code };
}
const wrongCode = (code) => (code === '000000' ? '000001' : '000000');

async function signUp(email) {
  const response = await post('verify', await askCode(email));
  assert.equal(response.status, 200);
  return (await response.json()).token;
}

const relay = (token, method, url, { body = '', headers = FORM } = {}) =>
  statusOf('relay', { method, url, body, headers }, { 'X-Invite': token });
const tryLogin = (token, password) =>
  relay(token, 'POST', `${school.login}/authserver/login`, { body: `password=${password}` });

test('accepts common mailboxes only, in one canonical form', () => {
  assert.equal(parseEmail(' Zhang.San@NJUST.edu.cn '), 'zhang.san@njust.edu.cn');
  assert.equal(parseEmail('a.b.c@gmail.com'), 'abc@gmail.com');
  for (const bad of ['', 'x', 'a@mailinator.com', 'a+1@gmail.com', 'a@b@qq.com',
    'a@qq.com\r\nBcc: b@qq.com', 'a@evil.njust.edu.cn', 'a@njust.edu.cn.evil.com', 5, null]) {
    assert.equal(parseEmail(bad), null, String(bad));
  }
});

test('a school mailbox is a full user at once', async () => {
  const token = await signUp('a@njust.edu.cn');
  assert.match(token, /^[A-Z0-9]{48}$/);
  assert.equal(store.find('a@njust.edu.cn').status, 'active');
  assert.equal(await statusOf('invite', {}, { 'X-Invite': token }), 200);
  assert.equal(await relay(token, 'POST', `${school.other}/x`), 200);
  assert.equal(store.find('a@njust.edu.cn').requests, 1);
});

test('another mailbox becomes a full user by signing in to the school', async () => {
  const token = await signUp('a@qq.com');
  assert.equal(await relay(token, 'GET', `${school.other}/x`), 200);
  assert.equal(await relay(token, 'POST', `${school.other}/x`), 409);
  assert.equal(await tryLogin(token, 'wrong'), 200);
  assert.equal(store.find('a@qq.com').status, 'trial');
  assert.equal(await tryLogin(token, 'right'), 200);
  assert.equal(store.find('a@qq.com').status, 'active');
  assert.equal(await relay(token, 'POST', `${school.other}/x`), 200);
});

test('a WeChat login verifies a user without using up password attempts', async () => {
  const token = await signUp('a@qq.com');
  const signIn = (uuid) => relay(token, 'POST',
    `${school.login}/authserver/login?service=http%3A%2F%2Fbkjw.njust.edu.cn%2Fnjlgdx%2Findexsso.jsp`,
    { body: `lt=&uuid=${uuid}&cllt=qrLogin&dllt=generalLogin&execution=e1s1&_eventId=submit&rmShown=1&rememberMe=true` });
  for (let i = 0; i < 6; i++) assert.equal(await signIn('QR-unknown'), 200);
  assert.equal(store.find('a@qq.com').status, 'trial');
  assert.equal(await signIn('QR-confirmed'), 200);
  assert.equal(store.find('a@qq.com').status, 'active');
});

test('a ticket that the request brought along proves nothing', async () => {
  const token = await signUp('a@qq.com');
  const service = encodeURIComponent('http://x/?ticket=ST-1');
  for (const url of [
    `${school.login}/authserver/logout?service=${service}`,
    `${school.login}/authserver/login?gateway=true&service=${service}`,
    `${school.login}/authserver/login?service=${service.replace('ticket', '%74icket')}`,
    `${school.other}/authserver/login?service=${service}`,
  ]) {
    assert.equal(await relay(token, 'GET', url), 200);
    assert.equal(store.find('a@qq.com').status, 'trial', url);
  }
});

test('absurdly nested encoding is refused quickly', async () => {
  const token = await signUp('a@qq.com');
  const nested = `%${'25'.repeat(30_000)}`;
  const started = Date.now();
  assert.equal(await relay(token, 'POST', `${school.login}/authserver/login`,
    { body: `password=right&x=${nested}` }), 200);
  assert.ok(Date.now() - started < 1000);
  assert.equal(store.find('a@qq.com').status, 'trial');
  assert.equal(await relay(token, 'POST', `${school.login}/authserver/login`,
    { body: 'x'.repeat(70_000) }), 413);
});

test('an unverified user gets five password attempts, however they are sent', async () => {
  const token = await signUp('a@qq.com');
  const login = `${school.login}/authserver/login`;
  assert.equal(await tryLogin(token, 'wrong'), 200);
  assert.equal(await relay(token, 'POST', login, { body: 'p%61ssword=x' }), 200);
  assert.equal(await relay(token, 'GET', `${login}?password=x`), 200);
  assert.equal(await relay(token, 'POST', login, { body: 'x', headers: {} }), 200);
  // Types that could hide the field name are not forwarded at all.
  for (const type of ['multipart/form-data; boundary=b', `${FORM['Content-Type']}; charset=IBM037`,
    `${FORM['Content-Type']}; charset=utf-8; charset=IBM037`]) {
    assert.equal(await relay(token, 'POST', login,
      { body: '%97%81=x', headers: { 'Content-Type': type } }), 415);
  }
  // Refused before it reaches the school, so it is free.
  assert.equal(await relay(token, 'POST', `${school.other}/x`, { body: 'password=x' }), 409);
  // Confirming a sign-in elsewhere carries no password and is free.
  assert.equal(await relay(token, 'POST', login, { body: '_eventId=submit' }), 200);
  assert.equal(await relay(token, 'GET', `${school.other}/x?PWD=x`), 200);
  assert.equal(await tryLogin(token, 'right'), 423);
  assert.equal(store.find('a@qq.com').status, 'blocked');
  assert.equal(await relay(token, 'GET', login), 401);
});

test('a blocked mailbox stays out until it is restored', async () => {
  await startRelay({ mailPerMinute: { max: 9, windowMs: 60_000 } });
  const token = await signUp('a@njust.edu.cn');
  assert.ok(store.block('a@njust.edu.cn'));
  assert.equal(await relay(token, 'GET', `${school.other}/x`), 401);
  assert.equal(await statusOf('verify', await askCode('a@njust.edu.cn')), 423);
  store.unblock('a@njust.edu.cn');
  await signUp('a@njust.edu.cn');
});

test('codes work once, for the device that asked, with five tries', async () => {
  const { request, code } = await askCode('a@qq.com');
  assert.equal(await statusOf('verify', { email: 'a@qq.com', code }), 410);
  assert.equal(await statusOf('verify', { request: 'x', code }), 410);
  assert.equal(await statusOf('verify', { request, code: wrongCode(code) }), 401);
  assert.equal(await statusOf('verify', { request, code }), 200);
  assert.equal(await statusOf('verify', { request, code }), 410);

  const other = await askCode('c@qq.com');
  for (let i = 0; i < 5; i++) {
    assert.equal(await statusOf('verify', { ...other, code: wrongCode(other.code) }), 401);
  }
  assert.equal(await statusOf('verify', other), 410);
});

test('the home screen icon is signed in once with the handoff key', async () => {
  await startRelay({ mailPerMinute: { max: 9, windowMs: 60_000 } });
  const verify = async () =>
    (await post('verify', await askCode('a@njust.edu.cn'))).json();
  const { token, handoff } = await verify();
  const response = await post('redeem', { handoff });
  assert.equal(response.status, 200);
  const second = (await response.json()).token;
  assert.notEqual(second, token);
  assert.equal(await statusOf('invite', {}, { 'X-Invite': second }), 200);
  assert.equal(await statusOf('redeem', { handoff }), 410);
  assert.equal(await statusOf('redeem', {}), 410);

  const late = await verify();
  const realNow = Date.now;
  Date.now = () => realNow() + 61 * 60_000;
  try {
    assert.equal(await statusOf('redeem', late), 410);
  } finally {
    Date.now = realNow;
  }
  const blocked = await verify();
  store.block('a@njust.edu.cn');
  assert.equal(await statusOf('redeem', blocked), 410);
  store.unblock('a@njust.edu.cn');
  const removed = await verify();
  store.remove('a@njust.edu.cn');
  assert.equal(await statusOf('redeem', removed), 410);
});

test('limits mails and hides failures of the mail service', async () => {
  assert.equal(await register('a@qq.com'), 200);
  assert.equal(await register('a@qq.com'), 429);
  assert.equal(await register('x@example.com'), 400);
  mailWorks = false;
  assert.equal(await register('b@qq.com'), 502);
  assert.equal(mails.length, 1);
  await startRelay({ mailOtherTotal: { max: 1, windowMs: 60_000 } });
  assert.equal(await register('a@qq.com'), 200);
  assert.equal(await register('b@qq.com'), 429);
  // Some mails are kept for school mailboxes.
  assert.equal(await register('b@njust.edu.cn'), 200);
});

test('other web sites cannot trigger mails', async () => {
  for (const type of ['text/plain', 'application/x-www-form-urlencoded']) {
    assert.equal(await statusOf('register', { email: 'a@qq.com' }, { 'Content-Type': type }), 415);
  }
  assert.equal(await statusOf('register', []), 400);
  assert.equal(mails.length, 0);
});

test('closed or full registration still lets known users in', async () => {
  await startRelay({ mailPerMinute: { max: 9, windowMs: 60_000 } });
  await signUp('a@qq.com');
  store.setSetting('registration', 'paused');
  assert.equal(await register('b@qq.com'), 403);
  await signUp('a@qq.com');
  store.setSetting('registration', 'open');
  store.setSetting('max_users', 1);
  // Neither trials nor blocked users take a place.
  assert.equal(await register('b@qq.com'), 200);
  store.promote('a@qq.com');
  assert.equal(await register('c@qq.com'), 403);
  store.block('a@qq.com');
  assert.equal(await register('c@qq.com'), 200);
});

test('many failed logins pause registration for an hour', async () => {
  await startRelay({ failedLogins: { max: 1, windowMs: 60_000 } });
  const token = await signUp('a@njust.edu.cn');
  await tryLogin(token, 'right');
  await tryLogin(token, 'wrong');
  await relay(token, 'POST', `${school.other}/x`, { body: 'password=x' });
  assert.ok(store.isOpen());
  await tryLogin(token, 'wrong');
  assert.ok(!store.isOpen());
  const realNow = Date.now;
  Date.now = () => realNow() + 61 * 60_000;
  try {
    assert.ok(store.isOpen());
  } finally {
    Date.now = realNow;
  }
});

test('keeps the five newest devices and drops stale trials', () => {
  const tokens = Array.from({ length: 6 }, () => store.signIn('a@qq.com', { trusted: false }));
  assert.equal(store.userOf(tokens[0]), undefined);
  assert.equal(store.userOf(tokens[5]).email, 'a@qq.com');
  store.removeStaleTrials();
  assert.ok(store.find('a@qq.com'));
  const realNow = Date.now;
  Date.now = () => realNow() + 8 * 24 * 3_600_000;
  try {
    store.removeStaleTrials();
  } finally {
    Date.now = realNow;
  }
  assert.equal(store.find('a@qq.com'), undefined);
  assert.equal(store.userOf(tokens[5]), undefined);
});

test('admin tool manages users while the relay is running', () => {
  const file = join(folder, 'users.db');
  const running = openUserStore(file);
  const token = running.signIn('a@qq.com', { trusted: false });
  const tool = fileURLToPath(new URL('./users.mjs', import.meta.url));
  const run = (...args) => execFileSync(process.execPath, [tool, ...args], {
    env: { ...process.env, USERS_DB: file }, encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'ignore'],
  });
  assert.match(run('list'), /a@qq\.com {2}待验证.*剩余尝试 5\n共 1 人，其中正式 0 人，上限 50/);
  run('block', 'A@qq.com');
  assert.equal(running.userOf(token), undefined);
  run('unblock', 'a@qq.com');
  assert.equal(running.find('a@qq.com').status, 'active');
  assert.match(run('registration', 'paused'), /已暂停/);
  assert.equal(running.setting('registration'), 'paused');
  run('limit', '80');
  assert.equal(running.setting('max_users'), '80');
  run('remove', 'a@qq.com');
  assert.equal(running.find('a@qq.com'), undefined);
  assert.throws(() => run('block', 'nobody@qq.com'));
  assert.throws(() => run('toString'));
  assert.throws(() => execFileSync(process.execPath, [tool, 'list'], {
    env: { ...process.env, USERS_DB: `${file}.missing` }, stdio: 'ignore',
  }));
  running.close();
});
