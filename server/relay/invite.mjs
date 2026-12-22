// 管理中转服务的邀请码，改动立即生效，不用重启。
//
//   node invite.mjs add <备注>      新增一个邀请码
//   node invite.mjs list            查看全部
//   node invite.mjs remove <邀请码>  停用
//
// 文件由环境变量 INVITES_FILE 指定，内容为 {"邀请码": "备注"}。
import { chmodSync, chownSync, readFileSync, renameSync, statSync, writeFileSync } from 'node:fs';
import { randomInt } from 'node:crypto';

// No 0/O, 1/I/L: codes are typed by hand on a phone.
const ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const CODE_LENGTH = 10;

const file = process.env.INVITES_FILE;
const [command, value] = process.argv.slice(2);
const print = (text) => process.stdout.write(`${text}\n`);
const fail = (text) => {
  process.stderr.write(`${text}\n`);
  process.exit(1);
};

if (!file) fail('缺少环境变量 INVITES_FILE');
// Not created here: the relay's own user must be able to read the file, which
// is set up once at deployment (contents: {}).
const { uid, gid } = statSync(file);
const invites = JSON.parse(readFileSync(file, 'utf8'));

/** Replaces the file in one step, keeping its owner. */
function save(next) {
  const temporary = `${file}.new`;
  writeFileSync(temporary, `${JSON.stringify(next, null, 2)}\n`, { mode: 0o640 });
  chownSync(temporary, uid, gid);
  chmodSync(temporary, 0o640);
  renameSync(temporary, file);
}

if (command === 'add' && value) {
  const code = Array.from({ length: CODE_LENGTH },
    () => ALPHABET[randomInt(ALPHABET.length)]).join('');
  save({ ...invites, [code]: value });
  print(`${code}  ${value}`);
} else if (command === 'list') {
  for (const [code, note] of Object.entries(invites)) print(`${code}  ${note}`);
} else if (command === 'remove' && Object.hasOwn(invites, value ?? '')) {
  const { [value]: note, ...rest } = invites;
  save(rest);
  print(`已停用 ${value}  ${note}`);
} else {
  fail('用法：add <备注> | list | remove <邀请码>');
}
