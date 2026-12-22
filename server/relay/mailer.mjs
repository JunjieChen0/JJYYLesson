// 发送验证码邮件。配置由 setup-mail.sh 写入：{"host","user","pass"}。
import { readFileSync } from 'node:fs';

import nodemailer from 'nodemailer';

/** Returns a function that mails a code, or null when mail is not set up. */
export function createMailer(configFile) {
  let config;
  try {
    config = JSON.parse(readFileSync(configFile, 'utf8'));
  } catch (error) {
    process.stderr.write(`mail is not set up: ${error.code ?? error.name}\n`);
    return null;
  }
  const { host, user, pass } = config;
  const transport = nodemailer.createTransport({
    host, port: 465, secure: true, auth: { user, pass },
    connectionTimeout: 10_000, greetingTimeout: 10_000, socketTimeout: 15_000,
  });
  return (email, code) => transport.sendMail({
    from: { name: 'JJYY课表', address: user },
    to: email,
    subject: `${code} 是你的 JJYY课表 验证码`,
    text: [
      `验证码：${code}`,
      '',
      '10 分钟内有效，请在 JJYY课表 网页版中输入。不要把它告诉别人。',
      '如果不是你本人操作，忽略这封邮件即可。',
    ].join('\n'),
  });
}
