#!/bin/bash
# 在服务器上录入发信邮箱。授权码不会显示，只写入中转服务能读的文件。
set -euo pipefail
FILE=/etc/jjyy-relay/mail.json
# The old settings stay until the new ones have sent a mail.
NEW=$FILE.new
trap 'rm -f "$NEW"' EXIT

read -rp '发信邮箱: ' MAIL_USER
case "$MAIL_USER" in
  *@qq.com|*@foxmail.com) MAIL_HOST=smtp.qq.com ;;
  *@njust.edu.cn) MAIL_HOST=smtp.exmail.qq.com ;;
  *@163.com) MAIL_HOST=smtp.163.com ;;
  *@126.com) MAIL_HOST=smtp.126.com ;;
  *) read -rp 'SMTP 服务器: ' MAIL_HOST ;;
esac
read -rsp 'SMTP 授权码（输入时不显示）: ' MAIL_PASS
echo

install -o root -g jjyy -m 640 /dev/null "$NEW"
MAIL_USER="$MAIL_USER" MAIL_HOST="$MAIL_HOST" MAIL_PASS="${MAIL_PASS// /}" node -e '
  const { MAIL_HOST: host, MAIL_USER: user, MAIL_PASS: pass } = process.env;
  require("node:fs").writeFileSync(process.argv[1], JSON.stringify({ host, user, pass }));
' "$NEW"

echo '正在给这个邮箱自己发一封测试邮件……'
cd "$(dirname "$0")"
if node --input-type=module -e '
  import { createMailer } from "./mailer.mjs";
  await createMailer(process.argv[1])(process.argv[2], "000000");
' "$NEW" "$MAIL_USER" 2>/dev/null; then
  mv -f "$NEW" "$FILE"
  systemctl restart jjyy-relay
  echo '设置成功，请看看是否收到测试邮件。'
else
  echo '发送失败：请检查邮箱是否开启了 SMTP，以及授权码是否正确。'
  exit 1
fi
