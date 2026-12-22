// JJYY课表网页版的中转服务：浏览器不能跨域访问教务，由这里代发请求。
// 不保存、不记录密码、Cookie 或页面内容；登录状态只在用户的浏览器里。
//
// 网页本身公开；转发请求必须带有效邀请码（用 invite.mjs 管理）。
//
// 环境变量：INVITES_FILE（邀请码文件）、WEB_ROOT（网页目录）、PORT、
// TLS_CERT / TLS_KEY（证书；缺少时只监听本机）。
import { createServer as createHttp, request as httpRequest } from 'node:http';
import { createServer as createHttps, request as httpsRequest } from 'node:https';
import { readFile } from 'node:fs/promises';
import { readFileSync, watchFile } from 'node:fs';
import { extname, join, normalize, sep } from 'node:path';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { promisify } from 'node:util';
import { gzip } from 'node:zlib';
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
const MAX_RESPONSE_BYTES = 10 * 1024 * 1024;
const UPSTREAM_TIMEOUT_MS = 20_000;
const MAX_CONCURRENT = 20;
const MAX_CONNECTIONS = 300;
const CHUNK_BYTES = 64 * 1024;
const CLIENT_TIMEOUT_MS = 30_000;
const IDS_ORIGIN = 'https://ids.njust.edu.cn';
const MINUTE_MS = 60_000;
/** Each limit counts per invite code, except wrongCode: per client address. */
const LIMITS = {
  requests: { max: 300, windowMs: MINUTE_MS },
  logins: { max: 10, windowMs: 10 * MINUTE_MS },
  wrongCode: { max: 30, windowMs: 10 * MINUTE_MS },
};
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.wasm': 'application/wasm',
  '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf',
};
const COMPRESSIBLE = new Set(['.html', '.js', '.json', '.wasm', '.otf', '.ttf']);

const compress = promisify(gzip);

class RelayError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

/** Returns a function that counts a hit and tells whether it is allowed. */
function createLimiter({ max, windowMs }) {
  let windowEnd = 0;
  let counts = new Map();
  return (id) => {
    const now = Date.now();
    if (now >= windowEnd) {
      windowEnd = now + windowMs;
      counts = new Map();
    }
    const count = (counts.get(id) ?? 0) + 1;
    counts.set(id, count);
    return count <= max;
  };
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
  return { method, target, headers: forwarded, body: Buffer.from(body, 'utf8') };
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

/** Creates the request handler. The last three options exist for tests. */
export function createHandler({
  invitesFile, webRoot,
  allowedOrigins = ALLOWED_ORIGINS, loginOrigin = IDS_ORIGIN, limits = LIMITS,
}) {
  if (!invitesFile || !webRoot) {
    throw new Error('INVITES_FILE and WEB_ROOT are required');
  }
  const files = new Map();
  const allowRequest = createLimiter(limits.requests);
  const allowLogin = createLimiter(limits.logins);
  const allowWrongCode = createLimiter(limits.wrongCode);
  let active = 0;

  /** Returns the caller's invite code. Read every time, so removals are instant. */
  async function requireInvite(req) {
    let invites;
    try {
      invites = JSON.parse(await readFile(invitesFile, 'utf8'));
      if (invites?.constructor !== Object) throw new TypeError('not an object');
    } catch {
      process.stderr.write('invites file is unreadable\n');
      throw new RelayError(503, 'invites unavailable');
    }
    const code = req.headers['x-invite'] ?? '';
    if (Object.hasOwn(invites, code)) return code;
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
      await requireInvite(req);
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
    const caching = { 'Cache-Control': 'private, no-cache', ETag: file.etag };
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

  async function relay(req, res) {
    const invite = await requireInvite(req);
    if (!allowRequest(invite)) throw new RelayError(429, 'too many requests');
    const envelope = parseEnvelope(
      await readBody(req, MAX_REQUEST_BYTES, 413), allowedOrigins);
    if (active >= MAX_CONCURRENT) throw new RelayError(503, 'busy');
    active++;
    try {
      const isLogin = envelope.method === 'POST' &&
        envelope.target.origin === loginOrigin;
      if (isLogin && !allowLogin(invite)) {
        throw new RelayError(429, 'too many logins');
      }
      replyJson(res, 200, await sendUpstream(envelope));
    } finally {
      active--;
    }
  }

  return async (req, res) => {
    try {
      const path = decodeURIComponent(req.url.split('?')[0].slice(1));
      if (path === 'relay' || path === 'invite') {
        if (req.method !== 'POST') throw new RelayError(405, 'POST only');
        if (path === 'relay') {
          await relay(req, res);
        } else {
          await checkInvite(req, res);
        }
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
  const { INVITES_FILE, WEB_ROOT, PORT = '8787', TLS_CERT, TLS_KEY } = process.env;
  const handler = createHandler({ invitesFile: INVITES_FILE, webRoot: WEB_ROOT });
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
