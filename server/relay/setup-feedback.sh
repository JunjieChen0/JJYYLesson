#!/bin/bash
# 在服务器上录入意见反馈的推送凭证。输入时不显示，只写入中转服务能读的文件。
set -euo pipefail
FILE=/etc/jjyy-relay/feedback.json
ENV_FILE=/etc/jjyy-relay/env
# The old settings stay until the new ones have sent a message.
NEW=$FILE.new
trap 'rm -f "$NEW"' EXIT

read -rsp 'WxPusher appToken（输入时不显示）: ' APP_TOKEN
echo
read -rsp 'WxPusher UID（输入时不显示）: ' PUSH_UID
echo

install -o root -g jjyy -m 640 /dev/null "$NEW"
APP_TOKEN="${APP_TOKEN// /}" PUSH_UID="${PUSH_UID// /}" node -e '
  const { APP_TOKEN: appToken, PUSH_UID: uid } = process.env;
  require("node:fs").writeFileSync(process.argv[1], JSON.stringify({ appToken, uid }));
' "$NEW"

echo '正在发一条测试消息……'
cd "$(dirname "$0")"
if node --input-type=module -e '
  import { createPusher } from "./feedback.mjs";
  await createPusher(process.argv[1])({ summary: "测试消息", content: "意见反馈已接通。" });
' "$NEW" 2>/dev/null; then
  mv -f "$NEW" "$FILE"
  grep -q '^FEEDBACK_CONFIG=' "$ENV_FILE" || printf '\nFEEDBACK_CONFIG=%s\n' "$FILE" >> "$ENV_FILE"
  systemctl restart jjyy-relay
  echo '设置成功，请看看微信是否收到测试消息。'
else
  echo '发送失败：请检查 appToken 和 UID 是否正确。'
  exit 1
fi
