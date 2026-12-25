// JJYY课表网页版的中转服务：浏览器不能跨域访问教务，由这里代发请求。
// 不保存、不记录密码、Cookie 或页面内容；登录状态只在用户的浏览器里。
//
// 网页本身公开；转发请求必须带有效凭证：邮箱注册得到的（用 users.mjs 管理），
// 或手动发放的邀请码（用 invite.mjs 管理）。
//
// 环境变量：INVITES_FILE（邀请码文件）、USERS_DB（用户库）、MAIL_CONFIG（发信
// 设置，缺少时不能注册）、FEEDBACK_CONFIG（意见反馈的推送凭证，缺少时不能反馈）、
// WEB_ROOT（网页目录）、PORT、TLS_CERT / TLS_KEY（证书；缺少时只监听本机）。
import { createServer as createHttp, request as httpRequest } from 'node:http';
import { createServer as createHttps, request as httpsRequest } from 'node:https';
import { readFile } from 'node:fs/promises';
import { readFileSync, watchFile } from 'node:fs';
import { extname, join, normalize, sep } from 'node:path';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { promisify } from 'node:util';
import { gzip } from 'node:zlib';

import { createAccounts } from './accounts.mjs';
import { createFeedback, createPusher } from './feedback.mjs';
import { createLimiter, MINUTE_MS } from './limits.mjs';
import { createMailer } from './mailer.mjs';
import { openUserStore } from './user_store.mjs';
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';

const ALLOWED_ORIGINS = new Set([
  'https://ids.njust.edu.cn',
  'https://bkjw.njust.edu.cn',
  'http://bkjw.njust.edu.cn',
  // 办事大厅：校园余额（ehall2）和失物招领（ehall，登录后先跳到 http）。
  'https://ehall2.njust.edu.cn',
  'https://ehall.njust.edu.cn',
  'http://ehall.njust.edu.cn',
]);
const REQUEST_HEADERS = new Set([
  'accept', 'accept-language', 'content-type', 'cookie', 'origin', 'referer',
  'user-agent', 'x-requested-with',
]);
const RESPONSE_HEADERS = new Set([
  'content-type', 'content-disposition', 'location', 'set-cookie',
]);
const MAX_REQUEST_BYTES = 1024 * 1024;
const MAX_ACCOUNT_BYTES = 1024;
const MAX_FEEDBACK_BYTES = 16 * 1024;
const MAX_RESPONSE_BYTES = 10 * 1024 * 1024;
const UPSTREAM_TIMEOUT_MS = 20_000;
const MAX_CONCURRENT = 20;
const MAX_CONNECTIONS = 300;
const CHUNK_BYTES = 64 * 1024;
const CLIENT_TIMEOUT_MS = 30_000;
const IDS_ORIGIN = 'https://ids.njust.edu.cn';
const CLEANUP_INTERVAL_MS = 60 * MINUTE_MS;
const LOGIN_PATH = '/authserver/login';
const MAX_LOGIN_BYTES = 64 * 1024;
const MAX_DECODE_ROUNDS = 5;
/** What the app sends. Another charset could hide a password field from us. */
const REQUEST_TYPE =
  /^application\/(x-www-form-urlencoded|json)(\s*;\s*charset=utf-8)?\s*$/i;
const PASSWORD_FIELD = /passw|pwd|encoded/i;
/** Each limit counts per user, except wrongCode: per client address. */
const LIMITS = {
  requests: { max: 300, windowMs: MINUTE_MS },
  trialRequests: { max: 60, windowMs: MINUTE_MS },
  logins: { max: 10, windowMs: 10 * MINUTE_MS },
  wrongCode: { max: 30, windowMs: 10 * MINUTE_MS },
};
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.wasm': 'application/wasm',
  '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf',
};
const COMPRESSIBLE = new Set(['.html', '.js', '.json', '.wasm', '.otf', '.ttf']);

/**
 * Only scripts of this site may run. Connections stay open to HTTPS sites, as
 * the app checks for updates and users may back up to their own WebDAV server.
 */
const PAGE_POLICY = [
  "default-src 'self'",
  "script-src 'self' 'wasm-unsafe-eval'",
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' data: blob: https:",
  "font-src 'self' data: https:",
  "connect-src 'self' data: blob: https:",
  "worker-src 'self' blob:",
  "object-src 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "frame-ancestors 'none'",
].join('; ');

const compress = promisify(gzip);

class RelayError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

async function readBody(stream, limit, status) {
  const chunks = [];
  let size = 0;
  for await (const chunk of stream) {
    size += chunk.length;
    if (size > limit) throw new RelayError(status, 'too large');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}

/** Validates the envelope sent by the web app. */
function parseEnvelope(raw, allowedOrigins) {
  let data;
  try {
    data = JSON.parse(raw.toString('utf8'));
  } catch {
    throw new RelayError(400, 'invalid JSON');
  }
  const { method, url, headers = {}, body = '' } = data ?? {};
  if (!['GET', 'POST'].includes(method) || typeof body !== 'string') {
    throw new RelayError(400, 'invalid request');
  }
  const target = URL.canParse(url) ? new URL(url) : null;
  if (!target || target.username || target.password ||
      !allowedOrigins.has(target.origin)) {
    throw new RelayError(403, 'target not allowed');
  }
  const forwarded = Object.fromEntries(
    Object.entries(headers ?? {})
      .map(([name, value]) => [name.toLowerCase(), value])
      .filter(([name, value]) =>
        REQUEST_HEADERS.has(name) && typeof value === 'string'),
  );
  if (!REQUEST_TYPE.test(forwarded['content-type'] ?? 'application/json')) {
    throw new RelayError(415, 'content type not allowed');
  }
  return { method, target, headers: forwarded, body: Buffer.from(body, 'utf8') };
}

/** Whether this request could test a password, on whichever school site. */
function isPasswordAttempt({ method, target, headers, body }, loginOrigin) {
  const hasPassword = (params) => [...params.keys()].some((k) => PASSWORD_FIELD.test(k));
  if (hasPassword(target.searchParams)) return true;
  if (method !== 'POST') return false;
  const isForm = /^application\/x-www-form-urlencoded\b/i.test(headers['content-type'] ?? '');
  // Other encodings are not inspected, so they count when sent to the login site.
  if (!isForm) return target.origin === loginOrigin;
  return hasPassword(new URLSearchParams(body.toString('utf8')));
}

/** Whether [text] contains "ticket", even percent-encoded several times. */
function mentionsTicket(text) {
  let current = text;
  for (let round = 0; round < MAX_DECODE_ROUNDS; round++) {
    const decoded = current.replace(/%([0-9a-f]{2})/gi,
      (_, hex) => String.fromCharCode(Number.parseInt(hex, 16)));
    if (decoded === current) return /ticket/i.test(current);
    current = decoded;
  }
  return true;
}

/**
 * Whether the login site confirmed a sign-in by issuing a ticket. It also
 * redirects to addresses taken from the request (logout, gateway), so requests
 * that bring the word themselves prove nothing.
 */
function grantsTicket({ method, target, body }, { status, headers }, loginOrigin) {
  if (target.origin !== loginOrigin || target.pathname !== LOGIN_PATH) return false;
  if (status < 300 || status >= 400) return false;
  const location = headers.find(([name]) => name === 'location')?.[1] ?? '';
  if (!/[?&]ticket=ST-/.test(location)) return false;
  return !mentionsTicket(target.href) &&
    (method === 'GET' || !mentionsTicket(body.toString('utf8')));
}

function sendUpstream({ method, target, headers, body }) {
  const send = target.protocol === 'https:' ? httpsRequest : httpRequest;
  return new Promise((resolve, reject) => {
    const req = send(target, {
      method,
      headers: method === 'POST'
        ? { ...headers, 'content-length': body.length }
        : headers,
      signal: AbortSignal.timeout(UPSTREAM_TIMEOUT_MS),
    }, async (res) => {
      try {
        const content = await readBody(res, MAX_RESPONSE_BYTES, 502);
        const pairs = [];
        for (let i = 0; i < res.rawHeaders.length; i += 2) {
          const name = res.rawHeaders[i].toLowerCase();
          if (RESPONSE_HEADERS.has(name)) pairs.push([name, res.rawHeaders[i + 1]]);
        }
        resolve({
          status: res.statusCode,
          headers: pairs,
          body: content.toString('base64'),
        });
      } catch (error) {
        reject(error);
      }
    });
    req.on('error', reject);
    req.end(method === 'POST' ? body : undefined);
  });
}

function writeHead(res, status, type, length, extra = {}) {
  res.writeHead(status, {
    'Content-Type': type,
    'Content-Length': length,
    'Cache-Control': 'no-store',
    'Referrer-Policy': 'no-referrer',
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'X-Robots-Tag': 'noindex',
    ...extra,
  });
}

function replyJson(res, status, data) {
  const body = JSON.stringify(data);
  writeHead(res, status, MIME['.json'], Buffer.byteLength(body));
  res.end(body);
}

function* chunksOf(buffer) {
  for (let i = 0; i < buffer.length; i += CHUNK_BYTES) {
    yield buffer.subarray(i, i + CHUNK_BYTES);
  }
}

/** Creates the request handler. The options after [sendCode] exist for tests. */
export function createHandler({
  invitesFile, webRoot, store, sendCode, pushFeedback,
  allowedOrigins = ALLOWED_ORIGINS, loginOrigin = IDS_ORIGIN, limits = LIMITS,
  accountLimits, feedbackLimits,
}) {
  if (!invitesFile || !webRoot) {
    throw new Error('INVITES_FILE and WEB_ROOT are required');
  }
  const files = new Map();
  const allowRequest = createLimiter(limits.requests);
  const allowTrialRequest = createLimiter(limits.trialRequests);
  const allowLogin = createLimiter(limits.logins);
  const allowWrongCode = createLimiter(limits.wrongCode);
  const fail = (status, message) => new RelayError(status, message);
  const accounts = createAccounts({ store, sendCode, limits: accountLimits, fail });
  const sendFeedback = createFeedback({
    push: pushFeedback, limits: feedbackLimits, fail,
  });
  let active = 0;

  /** Returns who is calling. Looked up every time, so blocking is instant. */
  async function requireUser(req) {
    const code = req.headers['x-invite'] ?? '';
    const user = store.userOf(code);
    if (user) return { id: user.email, email: user.email, trial: user.status === 'trial' };
    let invites;
    try {
      invites = JSON.parse(await readFile(invitesFile, 'utf8'));
      if (invites?.constructor !== Object) throw new TypeError('not an object');
    } catch {
      process.stderr.write('invites file is unreadable\n');
      throw new RelayError(503, 'invites unavailable');
    }
    if (Object.hasOwn(invites, code)) return { id: code };
    throw new RelayError(401, 'invalid invite');
  }

  /** Caches the promise, so simultaneous first requests share the work. */
  function loadFile(path) {
    if (!files.has(path)) {
      const loading = readWebFile(path);
      files.set(path, loading);
      loading.catch(() => files.delete(path));
    }
    return files.get(path);
  }

  async function readWebFile(path) {
    const ext = extname(path);
    const content = await readFile(join(webRoot, path));
    return {
      type: MIME[ext] ?? 'application/octet-stream',
      content,
      etag: `"${createHash('sha256').update(content).digest('hex').slice(0, 32)}"`,
      gzip: COMPRESSIBLE.has(ext) ? await compress(content) : null,
    };
  }

  /** Lets the page check a code that was typed in. */
  async function checkInvite(req, res) {
    try {
      await requireUser(req);
    } catch (error) {
      if (error.status === 401 && !allowWrongCode(req.socket.remoteAddress)) {
        throw new RelayError(429, 'too many attempts');
      }
      throw error;
    }
    replyJson(res, 200, { ok: true });
  }

  async function serveStatic(req, res, requested) {
    const path = normalize(requested || 'index.html');
    if (path.startsWith('..') || path.startsWith(sep) || path.includes('\0')) {
      throw new RelayError(404, 'not found');
    }
    let file;
    try {
      file = await loadFile(path);
    } catch {
      throw new RelayError(404, 'not found');
    }
    // Always revalidate: updates show at once and unchanged files cost nothing.
    const caching = {
      'Cache-Control': 'private, no-cache',
      ETag: file.etag,
      // Also with 304, or browsers keep the headers they have cached.
      'Content-Security-Policy': PAGE_POLICY,
    };
    if (req.headers['if-none-match'] === file.etag) {
      res.writeHead(304, caching).end();
      return;
    }
    const useGzip = file.gzip && /\bgzip\b/.test(req.headers['accept-encoding'] ?? '');
    const body = useGzip ? file.gzip : file.content;
    writeHead(res, 200, file.type, body.length, {
      ...caching,
      Vary: 'Accept-Encoding',
      ...(useGzip && { 'Content-Encoding': 'gzip' }),
    });
    // In pieces: a client that stops reading must not hold a copy in memory.
    await pipeline(Readable.from(chunksOf(body)), res);
  }

  /** Limits password attempts, and what users may do before they are verified. */
  function checkAttempt(user, envelope, isAttempt) {
    const isLoginSite = envelope.target.origin === loginOrigin;
    if (isLoginSite && envelope.body.length > MAX_LOGIN_BYTES) {
      throw new RelayError(413, 'too large');
    }
    if (user.trial && envelope.method !== 'GET' && !isLoginSite) {
      throw new RelayError(409, 'not verified yet');
    }
    if (!isAttempt) return;
    if (!allowLogin(user.id)) throw new RelayError(429, 'too many logins');
    if (user.trial && !store.takeAttempt(user.email)) {
      store.block(user.email);
      throw new RelayError(423, 'trial used up');
    }
  }

  /** Reads a JSON request; the type check keeps other web sites out. */
  async function readJson(req, limit = MAX_ACCOUNT_BYTES) {
    if (!/^application\/json\b/.test(req.headers['content-type'] ?? '')) {
      throw new RelayError(415, 'JSON only');
    }
    const raw = await readBody(req, limit, 413);
    let data;
    try {
      data = JSON.parse(raw.toString('utf8'));
    } catch {
      data = null;
    }
    if (data?.constructor !== Object) throw new RelayError(400, 'invalid JSON');
    return data;
  }

  const actions = {
    relay,
    invite: checkInvite,
    register: async (req, res) => {
      const request = await accounts.requestCode(
        await readJson(req), req.socket.remoteAddress);
      replyJson(res, 200, { request });
    },
    verify: async (req, res) =>
      replyJson(res, 200, accounts.verifyCode(await readJson(req))),
    redeem: async (req, res) =>
      replyJson(res, 200, accounts.redeemHandoff(await readJson(req))),
    // No sign-in: the Android app sends feedback here as well.
    feedback: async (req, res) => {
      await sendFeedback(
        await readJson(req, MAX_FEEDBACK_BYTES), req.socket.remoteAddress);
      replyJson(res, 200, { ok: true });
    },
  };

  async function relay(req, res) {
    const user = await requireUser(req);
    const allow = user.trial ? allowTrialRequest : allowRequest;
    if (!allow(user.id)) throw new RelayError(429, 'too many requests');
    if (user.email) store.countRequest(user.email);
    const envelope = parseEnvelope(
      await readBody(req, MAX_REQUEST_BYTES, 413), allowedOrigins);
    // A slow upload may have outlived the permission.
    await requireUser(req);
    if (active >= MAX_CONCURRENT) throw new RelayError(503, 'busy');
    active++;
    try {
      const isAttempt = isPasswordAttempt(envelope, loginOrigin);
      checkAttempt(user, envelope, isAttempt);
      const result = await sendUpstream(envelope);
      const isSignedIn = grantsTicket(envelope, result, loginOrigin);
      if (isSignedIn && user.trial) store.promote(user.email);
      if (isAttempt && !isSignedIn && envelope.target.origin === loginOrigin) {
        accounts.noteFailedLogin();
      }
      replyJson(res, 200, result);
    } finally {
      active--;
    }
  }

  return async (req, res) => {
    try {
      const path = decodeURIComponent(req.url.split('?')[0].slice(1));
      if (Object.hasOwn(actions, path)) {
        if (req.method !== 'POST') throw new RelayError(405, 'POST only');
        await actions[path](req, res);
      } else {
        if (req.method !== 'GET') throw new RelayError(405, 'GET only');
        await serveStatic(req, res, path);
      }
    } catch (error) {
      if (res.headersSent) {
        res.destroy();
        return;
      }
      // Never include the target or its content: both can hold personal data.
      if (error instanceof RelayError) {
        replyJson(res, error.status, { error: error.message });
      } else if (error instanceof URIError) {
        replyJson(res, 400, { error: 'invalid path' });
      } else {
        process.stderr.write(`upstream failed: ${error.code ?? error.name}\n`);
        replyJson(res, 502, { error: 'upstream failed' });
      }
    }
  };
}

function main() {
  const {
    INVITES_FILE, USERS_DB, MAIL_CONFIG, FEEDBACK_CONFIG, WEB_ROOT, PORT = '8787',
    TLS_CERT, TLS_KEY,
  } = process.env;
  const store = openUserStore(USERS_DB);
  store.removeStaleTrials();
  setInterval(store.removeStaleTrials, CLEANUP_INTERVAL_MS);
  const handler = createHandler({
    invitesFile: INVITES_FILE, webRoot: WEB_ROOT, store,
    sendCode: createMailer(MAIL_CONFIG),
    pushFeedback: createPusher(FEEDBACK_CONFIG),
  });
  if (!TLS_CERT || !TLS_KEY) {
    // Passwords pass through here, so plain HTTP stays on this machine.
    createHttp(handler).listen(Number(PORT), '127.0.0.1');
    return;
  }
  const readTls = () => ({ cert: readFileSync(TLS_CERT), key: readFileSync(TLS_KEY) });
  const server = createHttps(readTls(), handler).listen(Number(PORT));
  server.requestTimeout = CLIENT_TIMEOUT_MS;
  server.maxConnections = MAX_CONNECTIONS;
  // Drops connections on which nothing moves, such as stalled downloads.
  server.timeout = MINUTE_MS;
  // Certificates for an IP address last only days: pick up renewals.
  // Watch both files, as they are not replaced at the same moment.
  const reload = () => {
    try {
      server.setSecureContext(readTls());
    } catch (error) {
      process.stderr.write(`certificate reload failed: ${error.code ?? error.name}\n`);
    }
  };
  for (const file of [TLS_CERT, TLS_KEY]) watchFile(file, { interval: 60_000 }, reload);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
