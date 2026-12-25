// 把应用里的意见反馈转发给开发者（WxPusher）。推送凭证只留在服务器上，
// 由 setup-feedback.sh 写入：{"appToken","uid"}。不保存、不记录反馈内容。
import { readFileSync } from 'node:fs';

import { createLimiter, DAY_MS, MINUTE_MS } from './limits.mjs';

const PUSH_URL = 'https://wxpusher.zjiecode.com/api/send/message';
const PUSH_TIMEOUT_MS = 10_000;
const PUSH_OK = 1000;
const MARKDOWN = 3;
const MAX_SUMMARY = 100;
const MAX_CONTENT = 2000;

export const FEEDBACK_LIMITS = {
  /** Many students share one campus address. */
  perAddress: { max: 20, windowMs: 60 * MINUTE_MS },
  /** So that one address cannot use up the total. */
  perAddressDay: { max: 40, windowMs: DAY_MS },
  total: { max: 200, windowMs: DAY_MS },
};

/** Returns a function that pushes a message, or null when not set up. */
export function createPusher(configFile, { url = PUSH_URL } = {}) {
  let config;
  try {
    config = JSON.parse(readFileSync(configFile, 'utf8'));
    if (!config.appToken || !config.uid) throw new TypeError('incomplete');
  } catch (error) {
    process.stderr.write(`feedback is not set up: ${error.code ?? error.name}\n`);
    return null;
  }
  return async ({ summary, content }) => {
    const response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        appToken: config.appToken, uids: [config.uid],
        summary, content, contentType: MARKDOWN, verifyPayType: 0,
      }),
      signal: AbortSignal.timeout(PUSH_TIMEOUT_MS),
    });
    const reply = await response.json();
    // The outer code only says that the request itself was understood.
    const codes = [reply.code, ...(reply.data ?? []).map((d) => d.code ?? PUSH_OK)];
    if (codes.some((code) => code !== PUSH_OK)) throw new Error('push refused');
  };
}

const isText = (value, max) =>
  typeof value === 'string' && value.trim() !== '' && value.length <= max;

/** [push] is null while feedback is not set up. */
export function createFeedback({ push, fail, limits = FEEDBACK_LIMITS }) {
  const perAddress = createLimiter(limits.perAddress);
  const perAddressDay = createLimiter(limits.perAddressDay);
  const total = createLimiter(limits.total);

  return async ({ summary, content }, address) => {
    if (!push) throw fail(503, 'feedback unavailable');
    if (!isText(summary, MAX_SUMMARY) || !isText(content, MAX_CONTENT)) {
      throw fail(400, 'invalid feedback');
    }
    const checks = [[perAddress, address], [perAddressDay, address], [total, 'all']];
    if (checks.some(([limiter, id]) => limiter.isFull(id))) {
      throw fail(429, 'too much feedback');
    }
    checks.forEach(([limiter, id]) => limiter(id));
    try {
      await push({ summary, content });
    } catch (error) {
      process.stderr.write(`feedback failed: ${error.code ?? error.name}\n`);
      throw fail(502, 'push failed');
    }
  };
}
