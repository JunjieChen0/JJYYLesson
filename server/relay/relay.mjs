// JJYY课表网页版的中转服务：浏览器不能跨域访问教务，由这里代发请求。
// 不保存、不记录密码、Cookie 或页面内容；登录状态只在用户的浏览器里。
//
// 环境变量：RELAY_KEY（访问路径，至少 16 位）、WEB_ROOT（网页目录）、
// PORT、TLS_CERT / TLS_KEY（证书；缺少时只监听本机）。
import { createServer as createHttp, request as httpRequest } from 'node:http';
import { createServer as createHttps, request as httpsRequest } from 'node:https';
import { readFile } from 'node:fs/promises';
import { readFileSync, watchFile } from 'node:fs';
import { extname, join, normalize, sep } from 'node:path';
import { gzipSync } from 'node:zlib';
import { createHash, timingSafeEqual } from 'node:crypto';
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
const CLIENT_TIMEOUT_MS = 30_000;
const MIN_KEY_LENGTH = 16;
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.wasm': 'application/wasm',
  '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf',
};
const COMPRESSIBLE = new Set(['.html', '.js', '.json', '.wasm', '.otf', '.ttf']);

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

function reply(res, status, type, body, extra = {}) {
  res.writeHead(status, {
    'Content-Type': type,
    'Content-Length': Buffer.byteLength(body),
    'Cache-Control': 'no-store',
    'Referrer-Policy': 'no-referrer',
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'X-Robots-Tag': 'noindex',
    ...extra,
  });
  res.end(body);
}

const replyJson = (res, status, data) =>
  reply(res, status, MIME['.json'], JSON.stringify(data));

function keyMatches(actual, expected) {
  const a = Buffer.from(actual);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

/** Creates the request handler. [allowedOrigins] is replaceable for tests. */
export function createHandler({ key, webRoot, allowedOrigins = ALLOWED_ORIGINS }) {
  if (!key || !/^[\w-]+$/.test(key) || key.length < MIN_KEY_LENGTH) {
    throw new Error(`RELAY_KEY must have at least ${MIN_KEY_LENGTH} letters or digits`);
  }
  const files = new Map();
  let active = 0;

  async function loadFile(path) {
    const cached = files.get(path);
    if (cached) return cached;
    const ext = extname(path);
    const raw = await readFile(join(webRoot, path));
    const content = path === 'index.html'
      ? Buffer.from(raw.toString('utf8').replace(/<base href="[^"]*">/, `<base href="/${key}/">`))
      : raw;
    const entry = {
      type: MIME[ext] ?? 'application/octet-stream',
      content,
      etag: `"${createHash('sha256').update(content).digest('hex').slice(0, 32)}"`,
      gzip: COMPRESSIBLE.has(ext) ? gzipSync(content) : null,
    };
    files.set(path, entry);
    return entry;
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
    reply(res, 200, file.type, useGzip ? file.gzip : file.content, {
      ...caching,
      Vary: 'Accept-Encoding',
      ...(useGzip && { 'Content-Encoding': 'gzip' }),
    });
  }

  async function relay(req, res) {
    if (active >= MAX_CONCURRENT) throw new RelayError(503, 'busy');
    active++;
    try {
      const envelope = parseEnvelope(
        await readBody(req, MAX_REQUEST_BYTES, 413), allowedOrigins);
      replyJson(res, 200, await sendUpstream(envelope));
    } finally {
      active--;
    }
  }

  return async (req, res) => {
    try {
      const pathname = req.url.split('?')[0];
      const [, actualKey = '', ...rest] = pathname.split('/');
      if (!keyMatches(actualKey, key)) throw new RelayError(404, 'not found');
      if (rest.length === 0) {
        res.writeHead(301, { Location: `/${key}/` }).end();
        return;
      }
      const path = decodeURIComponent(rest.join('/'));
      if (path === 'relay') {
        if (req.method !== 'POST') throw new RelayError(405, 'POST only');
        await relay(req, res);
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
  const { RELAY_KEY, WEB_ROOT, PORT = '8787', TLS_CERT, TLS_KEY } = process.env;
  const handler = createHandler({ key: RELAY_KEY, webRoot: WEB_ROOT });
  if (!TLS_CERT || !TLS_KEY) {
    // Passwords pass through here, so plain HTTP stays on this machine.
    createHttp(handler).listen(Number(PORT), '127.0.0.1');
    return;
  }
  const readTls = () => ({ cert: readFileSync(TLS_CERT), key: readFileSync(TLS_KEY) });
  const server = createHttps(readTls(), handler).listen(Number(PORT));
  server.requestTimeout = CLIENT_TIMEOUT_MS;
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
