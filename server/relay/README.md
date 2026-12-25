# 中转服务

为网页版转发教务请求，并把应用里的意见反馈推送给开发者。Node.js 22.13 以上，唯一依赖是 `nodemailer`。

它会经手用户的登录密码，但**不保存、不记录**密码、Cookie 或页面内容。修改时请保持这一点。

## 开发

```bash
npm ci
node --test *.test.mjs
```

## 服务器上的文件

| 路径 | 内容 |
|---|---|
| `/opt/jjyy-relay/` | 本目录的程序 |
| `/opt/jjyy-relay/relayweb/` | 网页，更新方法见项目 README 的“更新网页版” |
| `/etc/jjyy-relay/env` | 环境变量，各项含义见 `relay.mjs` 开头 |
| `/etc/jjyy-relay/mail.json` | 发信邮箱，用 `setup-mail.sh` 录入 |
| `/etc/jjyy-relay/feedback.json` | 反馈推送凭证，用 `setup-feedback.sh` 录入 |
| `/etc/jjyy-relay/invites.json` | 邀请码 |
| `/etc/jjyy-relay/cert.pem`、`key.pem` | 证书 |
| `/var/lib/jjyy-relay/users.db` | 用户库（SQLite） |

服务名是 `jjyy-relay`，以专用用户 `jjyy` 运行。`/etc/jjyy-relay` 只有 root 和 `jjyy` 组能读，不要提交到仓库。

IP 地址的证书有效期只有几天，由定时任务 `jjyy-cert.timer` 每天检查两次并续期，服务会自动载入新证书。**续期失败几天后，网页版和意见反馈都会无法使用。** 检查方法：

```bash
systemctl list-timers jjyy-cert.timer
openssl x509 -in /etc/jjyy-relay/cert.pem -noout -enddate
```

## 更新程序

```bash
# 本机：上传到按时间命名的新目录，先在服务器上跑测试；全部通过才继续
STAMP=$(date +%Y%m%d-%H%M%S)
tar --exclude=node_modules -C server/relay -czf - . |
  ssh <服务器> "mkdir /opt/jjyy-relay-$STAMP && cd /opt/jjyy-relay-$STAMP &&
    tar -xzf - --no-same-owner && npm ci --omit=dev && node --test *.test.mjs"

# 本机：备份旧程序，换上新的并重启
ssh <服务器> "cd /opt && tar --exclude='relayweb*' -czf jjyy-relay-before-$STAMP.tgz jjyy-relay &&
  cp -r jjyy-relay-$STAMP/. jjyy-relay/ && systemctl restart jjyy-relay &&
  systemctl status jjyy-relay --no-pager"
```

需要回退时，把备份解压回 `/opt`，再重启一次。

网页带有 CSP 响应头，只允许运行本站的脚本。如果网页以后要从别的网站加载内容，需要同时修改 `relay.mjs` 里的 `PAGE_POLICY`。

## 开通意见反馈

在服务器上运行，按提示输入 WxPusher 的 appToken 和 UID，收到测试消息即成功：

```bash
bash /opt/jjyy-relay/setup-feedback.sh
```

2.3.6 及以前的安装包里带有旧的 appToken。发布新版后，请在 WxPusher 后台重置它，再运行一次上面的脚本；重置后旧版应用将无法发送反馈，更新即可恢复。

## 管理用户

```bash
cd /opt/jjyy-relay
export USERS_DB=/var/lib/jjyy-relay/users.db INVITES_FILE=/etc/jjyy-relay/invites.json
sudo -u jjyy --preserve-env=USERS_DB node users.mjs        # 不带参数时显示用法
node invite.mjs                                            # 需要 root
```

## 备份用户库

不要直接复制 `users.db`，最近的改动可能还在旁边的 `-wal` 文件里：

```bash
sudo -u jjyy node -e '
  const { DatabaseSync } = require("node:sqlite");
  const file = `/var/lib/jjyy-relay/users-${Date.now()}.db`;
  new DatabaseSync("/var/lib/jjyy-relay/users.db").exec(`VACUUM INTO \x27${file}\x27`);
  console.log(file);'
```

## 紧急停用

| 情况 | 操作 |
|---|---|
| 停用一个用户 | `users.mjs block <邮箱>`，立即生效 |
| 停止新注册 | `users.mjs registration paused` |
| 全部停用 | `systemctl stop jjyy-relay`，安卓版的课表和同步不受影响 |

## 日志

```bash
journalctl -u jjyy-relay --since today
```

日志只有错误类型，不含用户信息。`registration paused` 表示短时间内登录失败过多，可能有人在猜密码；`daily mail limit reached` 表示当天的邮件额度已用完。
