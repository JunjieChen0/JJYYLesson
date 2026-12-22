// 用户库：只存邮箱、状态、注册时间、最近使用日期和当天请求数。
// 登录凭证只存哈希；不存学号、密码或访问内容。
import { createHash, randomBytes } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';

import { DAY_MS } from './limits.mjs';

const MAX_DEVICES = 5;
const TRIAL_ATTEMPTS = 5;
const TRIAL_DAYS = 7;
const MAX_TRIALS = 100;
const DEFAULT_SETTINGS = { registration: 'open', paused_until: '0', max_users: '50' };

const hash = (token) => createHash('sha256').update(token).digest('hex');
/** Today in Beijing, as YYYY-MM-DD. */
const today = () => new Date(Date.now() + DAY_MS / 3).toISOString().slice(0, 10);

export function openUserStore(file) {
  const db = new DatabaseSync(file);
  db.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA busy_timeout = 3000;
    PRAGMA foreign_keys = ON;
    PRAGMA secure_delete = ON;
    CREATE TABLE IF NOT EXISTS users (
      email TEXT PRIMARY KEY,
      status TEXT NOT NULL CHECK (status IN ('trial', 'active', 'blocked')),
      attempts_left INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      last_day TEXT,
      requests INTEGER NOT NULL DEFAULT 0
    ) STRICT;
    CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY,
      email TEXT NOT NULL REFERENCES users(email) ON DELETE CASCADE,
      created_at INTEGER NOT NULL
    ) STRICT;
    CREATE TABLE IF NOT EXISTS settings (
      name TEXT PRIMARY KEY, value TEXT NOT NULL
    ) STRICT;
  `);
  const run = (sql, ...values) => db.prepare(sql).run(...values);
  const get = (sql, ...values) => db.prepare(sql).get(...values);

  const store = {
    find: (email) => get('SELECT * FROM users WHERE email = ?', email),
    list: () => db.prepare('SELECT * FROM users ORDER BY created_at').all(),

    setting: (name) =>
      get('SELECT value FROM settings WHERE name = ?', name)?.value ??
      DEFAULT_SETTINGS[name],
    setSetting: (name, value) =>
      run('INSERT OR REPLACE INTO settings VALUES (?, ?)', name, String(value)),

    isOpen: () => store.setting('registration') === 'open' &&
      Date.now() >= Number(store.setting('paused_until')),

    count: (status) =>
      get('SELECT count(*) AS total FROM users WHERE status = ?', status).total,

    /**
     * Whether [email] may sign in: known users always, new ones if there is
     * room. Trials have their own limit, so they cannot use up the places.
     */
    admits(email, { trusted }) {
      if (store.find(email)) return true;
      return store.isOpen() &&
        store.count('active') < Number(store.setting('max_users')) &&
        (trusted || store.count('trial') < MAX_TRIALS);
    },

    /** Creates the user if needed and returns a new token for one device. */
    signIn(email, { trusted }) {
      const now = Date.now();
      run('INSERT OR IGNORE INTO users VALUES (?, ?, ?, ?, NULL, 0)',
        email, trusted ? 'active' : 'trial', TRIAL_ATTEMPTS, now);
      const token = randomBytes(24).toString('hex').toUpperCase();
      run('INSERT INTO sessions VALUES (?, ?, ?)', hash(token), email, now);
      run(`DELETE FROM sessions WHERE email = ? AND token_hash NOT IN (
             SELECT token_hash FROM sessions WHERE email = ?
             ORDER BY created_at DESC, rowid DESC LIMIT ?)`,
        email, email, MAX_DEVICES);
      return token;
    },

    userOf: (token) => get(`SELECT users.* FROM sessions JOIN users USING (email)
      WHERE token_hash = ? AND status != 'blocked'`, hash(token)),

    countRequest(email) {
      const day = today();
      run(`UPDATE users SET last_day = ?,
             requests = CASE WHEN last_day = ? THEN requests + 1 ELSE 1 END
           WHERE email = ?`, day, day, email);
    },

    /** Uses up one trial attempt; false when none is left. */
    takeAttempt: (email) => run(`UPDATE users SET attempts_left = attempts_left - 1
      WHERE email = ? AND attempts_left > 0`, email).changes > 0,

    /** A trial user proved to be a student by signing in to the school. */
    promote: (email) =>
      run("UPDATE users SET status = 'active' WHERE email = ? AND status = 'trial'", email),

    /** Signs the user out everywhere and refuses the mailbox from now on. */
    block(email) {
      run('DELETE FROM sessions WHERE email = ?', email);
      return run("UPDATE users SET status = 'blocked' WHERE email = ?", email).changes > 0;
    },
    /** Restores a user, who then counts as verified by the administrator. */
    unblock: (email) =>
      run("UPDATE users SET status = 'active' WHERE email = ?", email).changes > 0,
    remove: (email) => run('DELETE FROM users WHERE email = ?', email).changes > 0,

    removeStaleTrials: () =>
      run("DELETE FROM users WHERE status = 'trial' AND created_at < ?",
        Date.now() - TRIAL_DAYS * DAY_MS),

    close: () => db.close(),
  };
  return store;
}
