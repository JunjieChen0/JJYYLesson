// 管理邮箱注册的用户，改动立即生效。用户库由环境变量 USERS_DB 指定。
import { statSync } from 'node:fs';

import { parseEmail } from './accounts.mjs';
import { openUserStore } from './user_store.mjs';

const USAGE = `用法：
  list                 查看用户
  block <邮箱>         停用，并立即退出所有设备
  unblock <邮箱>       恢复，并视为已验证
  remove <邮箱>        删除这个用户的全部记录
  registration         查看注册状态
  registration open    开放注册
  registration paused  暂停新用户注册
  limit <人数>         设置正式用户的人数上限`;
const STATUS = { active: '正式', trial: '待验证', blocked: '已停用' };

const [command, value] = process.argv.slice(2);
// The relay creates the file; a wrong path must not start an empty one.
statSync(process.env.USERS_DB);
const store = openUserStore(process.env.USERS_DB);

/** Runs an action on one user; returns the message, or null if unknown. */
const onUser = (action, message) => () => {
  const email = parseEmail(value);
  return email && action(email) ? `${message} ${email}` : null;
};

const commands = {
  list() {
    const users = store.list();
    const rows = users.map((u) => [
      u.email, STATUS[u.status],
      `注册 ${new Date(u.created_at).toISOString().slice(0, 10)}`,
      `最近 ${u.last_day ?? '-'}`, `当天请求 ${u.requests}`,
      u.status === 'trial' ? `剩余尝试 ${u.attempts_left}` : '',
    ].join('  ').trimEnd());
    return [...rows, `共 ${users.length} 人，其中正式 ${store.count('active')} 人，上限 ${store.setting('max_users')}`].join('\n');
  },
  block: onUser(store.block, '已停用'),
  unblock: onUser(store.unblock, '已恢复'),
  remove: onUser(store.remove, '已删除'),
  registration() {
    if (value && value !== 'open' && value !== 'paused') return null;
    if (value) {
      store.setSetting('registration', value);
      store.setSetting('paused_until', 0);
    }
    if (store.isOpen()) return '注册已开放';
    return store.setting('registration') === 'paused'
      ? '注册已暂停' : '登录失败太多，注册自动暂停，最长 1 小时';
  },
  limit() {
    if (!/^\d{1,5}$/.test(value ?? '')) return null;
    store.setSetting('max_users', value);
    return `人数上限 ${value}`;
  },
};

const message = Object.hasOwn(commands, command ?? '') ? commands[command]() : null;
process.stdout.write(`${message ?? `没有找到，或参数不对。\n${USAGE}`}\n`);
process.exitCode = message ? 0 : 1;
store.close();
