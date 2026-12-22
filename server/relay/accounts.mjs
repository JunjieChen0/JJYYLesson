// 邮箱注册：发验证码、核对验证码、发放登录凭证。
import { randomInt, randomUUID } from 'node:crypto';

import { createLimiter, DAY_MS, MINUTE_MS } from './limits.mjs';

const SCHOOL_DOMAIN = 'njust.edu.cn';
// Common personal mailboxes only: throwaway addresses would defeat blocking.
const DOMAINS = new Set([
  SCHOOL_DOMAIN, 'qq.com', 'vip.qq.com', 'foxmail.com', '163.com', '126.com',
  'yeah.net', 'sina.com', 'sina.cn', 'sohu.com', 'aliyun.com', '139.com',
  '189.cn', 'gmail.com', 'outlook.com', 'hotmail.com', 'live.com',
  'icloud.com', 'me.com',
]);
const CODE_LIFETIME_MS = 10 * MINUTE_MS;
const HANDOFF_LIFETIME_MS = 60 * MINUTE_MS;
const MAX_CODE_TRIES = 5;
const PAUSE_MS = 60 * MINUTE_MS;

export const ACCOUNT_LIMITS = {
  mailPerMinute: { max: 1, windowMs: MINUTE_MS },
  mailPerDay: { max: 5, windowMs: DAY_MS },
  /** Many students share one campus address. */
  mailPerAddress: { max: 60, windowMs: DAY_MS },
  mailTotal: { max: 300, windowMs: DAY_MS },
  /** Lower than mailTotal, which keeps some for school mailboxes. */
  mailOtherTotal: { max: 200, windowMs: DAY_MS },
  failedLogins: { max: 60, windowMs: 10 * MINUTE_MS },
};

const isSchool = (email) => email.endsWith(`@${SCHOOL_DOMAIN}`);

/** Returns the canonical address, or null when it is not accepted. */
export function parseEmail(input) {
  if (typeof input !== 'string') return null;
  const match = /^([a-z0-9][a-z0-9._-]{0,63})@([a-z0-9.]+)$/
    .exec(input.trim().toLowerCase());
  if (!match || !DOMAINS.has(match[2])) return null;
  const [, name, domain] = match;
  // Gmail ignores dots, so one mailbox would count as many users.
  return `${domain === 'gmail.com' ? name.replaceAll('.', '') : name}@${domain}`;
}

/**
 * [fail] builds the error for a status and a reason; [sendCode] delivers a
 * code and is null while mail is not set up.
 */
export function createAccounts({ store, sendCode, fail, limits = ACCOUNT_LIMITS }) {
  const allow = Object.fromEntries(
    Object.entries(limits).map(([name, limit]) => [name, createLimiter(limit)]));
  /** Request id to mailbox and code: only the device that asked can try codes. */
  const pending = new Map();
  /**
   * One-time key to mailbox. The page puts it in its address, so that an icon
   * added to the home screen, which has its own storage, is signed in as well.
   */
  const handoffs = new Map();

  function dropExpired() {
    const now = Date.now();
    for (const map of [pending, handoffs]) {
      for (const [id, entry] of map) {
        if (entry.expires <= now) map.delete(id);
      }
    }
  }

  /** Counts a mail only if every limit allows it. */
  function allowMail(email, address) {
    const checks = [
      [allow.mailPerMinute, email], [allow.mailPerDay, email],
      [allow.mailPerAddress, address], [allow.mailTotal, 'all'],
      ...(isSchool(email) ? [] : [[allow.mailOtherTotal, 'all']]),
    ];
    if (checks.some(([limiter, id]) => limiter.isFull(id))) return false;
    checks.forEach(([limiter, id]) => limiter(id));
    if (allow.mailTotal.isFull('all') || allow.mailOtherTotal.isFull('all')) {
      process.stderr.write('daily mail limit reached\n');
    }
    return true;
  }

  return {
    /** Mails a code; returns the id needed to use it. */
    async requestCode({ email: input }, address) {
      if (!sendCode) throw fail(503, 'mail unavailable');
      const email = parseEmail(input);
      if (!email) throw fail(400, 'email not accepted');
      if (!store.admits(email, { trusted: isSchool(email) })) {
        throw fail(403, 'registration closed');
      }
      if (!allowMail(email, address)) throw fail(429, 'too many mails');
      dropExpired();
      const code = String(randomInt(1_000_000)).padStart(6, '0');
      const request = randomUUID();
      pending.set(request, { email, code, tries: 0, expires: Date.now() + CODE_LIFETIME_MS });
      try {
        await sendCode(email, code);
        return request;
      } catch (error) {
        pending.delete(request);
        process.stderr.write(`mail failed: ${error.code ?? error.name}\n`);
        throw fail(502, 'mail failed');
      }
    },

    /** Returns a token, and a key that gets one more. */
    verifyCode({ request, code }) {
      const entry = pending.get(request);
      if (!entry || entry.expires <= Date.now()) throw fail(410, 'code expired');
      if (entry.code !== code) {
        entry.tries += 1;
        if (entry.tries >= MAX_CODE_TRIES) pending.delete(request);
        throw fail(401, 'wrong code');
      }
      pending.delete(request);
      const { email } = entry;
      const trusted = isSchool(email);
      // Only the owner of the mailbox gets to know this.
      if (store.find(email)?.status === 'blocked') throw fail(423, 'blocked');
      if (!store.admits(email, { trusted })) throw fail(403, 'registration closed');
      const handoff = randomUUID();
      handoffs.set(handoff, { email, expires: Date.now() + HANDOFF_LIFETIME_MS });
      return { token: store.signIn(email, { trusted }), handoff };
    },

    redeemHandoff({ handoff }) {
      const entry = handoffs.get(handoff);
      handoffs.delete(handoff);
      const user = entry && entry.expires > Date.now() && store.find(entry.email);
      if (!user || user.status === 'blocked') throw fail(410, 'key expired');
      return { token: store.signIn(user.email, { trusted: isSchool(user.email) }) };
    },

    /** Pauses registration for a while when many logins fail, as in password guessing. */
    noteFailedLogin() {
      if (allow.failedLogins('all') || !store.isOpen()) return;
      store.setSetting('paused_until', Date.now() + PAUSE_MS);
      process.stderr.write('registration paused: too many failed logins\n');
    },
  };
}
