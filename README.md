# JJYY课表 (`njust_schedule`)

面向南京理工大学的 Flutter 轻量级课表与校园学业助手（MVVM 架构，真实统一身份认证接入，兼容校内直连与校外免客户端 WebVPN）。

| 通道 | 地址 |
| :--- | :--- |
| **一键下载页（推荐分享）** | https://junjiechen0.github.io/JJYYLesson/ |
| **Android 64 位直链（国内高速）** | https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/app-arm64-v8a-release.apk |
| **CNB 国内仓库（极速访问）** | https://cnb.cool/CJJJYY/JJYYLesson |
| **GitHub 开源仓库** | https://github.com/JunjieChen0/JJYYLesson |
| **Release APK 下载分支** | https://cnb.cool/CJJJYY/JJYYLesson/-/tree/dist |

---

## 功能特性全景

### 1. 统一身份认证与校外直连
- **官方门户同步**：直连南京理工大学统一身份认证（IDS CAS AES-128-CBC + 图形验证码），支持本科强智教务（`bkjw.njust.edu.cn`）与研究生系统，一站同步课表、成绩、四六级/等级考试与考试日程。
- **校外免客户端 WebVPN**：内置 `webvpn.njust.edu.cn`（AES-128-CFB）主机加解密与反代支持，校外无需额外安装 VPN 客户端即可正常刷新教务、查询空教室与浏览失物招领。
- **网络通道**：默认自动，连不上教务系统时改走 WebVPN；也可以固定为仅直连或仅 WebVPN，并检测两条线路的响应时间。

### 2. 多维课表、灵活调课与课程待办
- **三视图无缝切换**：单击顶栏视图按钮即可轮换 **当日课程 / 周课表 / 全学期课表**，长按直接点选模式；支持左右滑动切周（1–20+ 周）、点击标题一键回到今天以及全屏沉浸课表。
- **平板与宽屏双栏**：宽度足够时导航移到左侧，课程详情常驻在课表右侧。
- **南理工精确作息**：内置 13 节作息时间与第 14 节午间课程槽位，明确展示午休（`12:15–14:00`）与晚休（`18:15–19:00`）分隔带，支持开关显示每节课具体上下课时间。
- **课程分类与重课处理**：内置 11,530+ 门南理工课程分类库（`assets/course_categories.json`），支持重课 `+N` 角标切课弹窗、非本周课程半透明区分；重课可指定显示在最上面的一门，课表行高可调。
- **日程与待办**：把个人任务、课程待办、考试和实验截止日期放在一起，按日 / 周 / 月查看；输入「明天下午3点 交实验报告」就能添加，支持每天 / 每周 / 隔周重复和到点提醒（提醒仅限 Android）；当天有待办时课表上方显示一条可展开的提示，可关闭。
- **调课与自定义添课**：支持手动添加/编辑/删除课程，以及基于单周的 **停课 / 调课 / 补课** 规则解析。
- **课表变动智能对比**：每次同步自动对比同学期新旧课表，弹出汇总新增、删除、换教室、改周次与调时段明细，并留存可回溯的教务变动记录。
- **后台自动同步（WorkManager + Android Keystore）**：可选在硬件加密区安全保存统一身份认证凭据，联网时按周期在后台静默检查新出成绩、新排考试与调课并推送高优先级通知；触发图形验证码时立即中止并提醒手动验证，绝不循环重试。
- **学期总结与 9:16 分享海报**：统计全学期上课次数、总学时、早八奔赴次数、最晚下课时间、高频教学楼与成绩概况，一键生成 `3.0x` 高清 9:16 长图分享海报。
- **免登录体验演示模式**：登录页支持零账号一键进入完整的南理工计算机示例数据环境，设置页随时一键退出并清理示例缓存。

### 3. 成绩分析与 4.00 绩点
- **官方换算口径**：严格对齐南理工 **4.00 满绩换算规则**与 5.0 绩点参考，等级成绩按「十级制（优90 / 良80 / 中70 / 及格60）」折算，智能识别 `通过 / 合格 / 免修` 与 `缓考` 课程。
- **自选计入课程**：每门课前可勾选是否计入 GPA 与加权均分，通识教育选修课默认不勾选，学分仍按全部课程统计。
- **分组检索与等级考试**：按学期折叠/展开统计、关键字搜索、多维排序、单科排课绩点明细查看，以及四六级 / 计算机等级考试独立成绩看板。
- **培养方案**：在成绩页读取教务系统里你自己的执行计划，显示每门课的课程性质和必修/限选/任选，并和成绩、本学期课表对照，统计必修进度、选修学分和各性质、各学期的完成情况；性质名称每次从教务读取，适用于不同专业和年级。选修学分要求教务没有提供，可以自己填写。
- **第二成绩单**：用统一认证登录 `szfz.njust.edu.cn`，显示素质发展学分、评价、竞赛获奖、劳动实践、开放实验与学时清单，可下载学校的 PDF；网页版在浏览器中打开。

### 4. Android 原生桌面小组件与准点提醒
- **3 款原生桌面卡片**（基于 Kotlin `AppWidgetProvider` + 共享 JSON 快照，无需后台常驻 Flutter Engine）：
  - **今日课程列表（4×2）**：实时呈现今日课表进度与近期考试预告；
  - **下一节课迷你卡（2×2）**：突出显示下一节课程名称、教室与上课倒计时；
  - **本周课表概览（4×3）**：紧凑周网格，支持在桌面上直接点按 `< 上周 | 本周 | 下周 >` 切换周次。
- **一键添加与国产 ROM 兼容**：针对小米 HyperOS/MIUI、vivo OriginOS、OPPO ColorOS 与华为 HarmonyOS 提供桌面快捷方式授权引导与自诊断页。
- **课前 / 考前精确提醒 & Android 16 实况通知**：支持课前 10–30 分钟闹钟（自动跳过停课周、支持单科免打扰）、考前提醒与图书馆借阅到期提醒；Android 16（API 36+）支持 `Notification.ProgressStyle` 状态栏实况课程进度（Android 7–15 自动兼容常驻进度条）。

### 5. 南理工专属校园工具箱（9 宫格一站直达）
- **高清矢量 GIS 校园地图**：基于 OpenStreetMap 南京（孝陵卫）与江阴（临港）双校区真实路网、水系与建筑轮廓（`assets/maps/campus_vector_data.json`），支持 **10 倍无损缩放**、屏幕空间 LOD 避让标签、简称检索（如「四工」「格物」「图书馆」）、课表「我的教室」高亮联动、点击跳转查空教室及 `3.0x` 高清 PNG 导出（保留切换原版导览图）。
- **校历查询**：自动匹配并同步教务处教学周历（`jxzl_query`），支持月历视图与学期周历切换及开学第一周校准。
- **宿舍电费**：在功能页的余额卡里查看宿舍剩余电量，最多保留三个宿舍，每个可单独设置提醒（南京校区走校园卡系统，江阴校区按学生宿舍、教师公寓或青年公寓填写楼栋和宿舍号查询），低于设定值时在后台同步后通知一次（仅安卓版）。
- **空教室查询**：按南京/江阴校区、教学楼、周次与五大节精准查询实时空闲教室，内置「现在 / 今天 / 明天」快捷筛选；点开教室可看它的整周课表和地图位置。
- **失物招领**：直连智慧理工失物招领平台，支持招领/寻物切换、关键字筛选与物品详情/原图查看，可以发布、查看和删除自己的信息（配图需到网页发布）。
- **好友空闲对比（二维码 + 口令）**：支持极简二进制 bitmask 编码的 `JJYY-PEER-v2:` 二维码分享与原生 `CameraX + ZXing` 扫码/相册识图，兼容 `v1` 纯文本口令，导入多人即可在 7×14 热力矩阵与推荐大节中查共同空闲。
- **选课中心**：查看教务处的选课轮次、可选和已选课程，按课程、教师、开课单位或课程号搜索，标出和已选课程的时间冲突；可以手动选课和退选，每次都要确认，不自动抢课。抽签、间听和免听在教务处官网办理。
- **教学评价**：接入强智 `xspj` 评教，支持逐题填写、快速填写、草稿保存与确认后批量提交；成绩显示「请评教」时可一键跳转。
- **教师/全校开课查询**：接入强智 `kbxx_teacher` 与 `kbxx_kc` 查询接口，支持列表/周网格切换与一键加入本地旁听课表，并统计课程数、总节次和课最多的一天。
- **图书馆 OPAC 与借阅到期提醒**：接入汇文 OPAC 馆藏检索与我的借阅列表（兼容 WebVPN），并支持手动登记图书应还日期，在到期前 3 天和前 1 天自动推送提醒。
- **师生服务平台**：用统一认证登录智慧理工大厅的 `zxzxapp`，浏览和搜索各部门公开的咨询与回复，按部门、类型和状态筛选，查看自己的咨询；读完学校的管理办法后可以提问（带图片的提问需到网页）。提问人的姓名、学号和电话由学校接口返回，应用读取时直接丢弃，不显示也不保存。网页版在浏览器中打开。
- **教务通知**：在内嵌网页中打开教务处官网的学生通知、教师通知、新闻和学院动态，并按应用配色重新排版；附件交给浏览器打开。官网只响应浏览器，所以应用不能直接读取，也不支持离线查看。
- **导师信息**：读取学校公开的教师个人主页（`teacher.njust.edu.cn`，无需登录），按姓名、学院、学科或研究方向搜索全校导师，按学院和职称统计人数，并可直接查看这位老师本学期的开课。资料由老师自己填写，招生资格以研究生院公布的名单为准。
- **就业信息**：从智慧理工大厅读取本校的招聘会和宣讲会，可以搜索、加入日程；详情、岗位和公告在应用内打开就业网页面。网页版在浏览器中打开。
- **研讨室预约**：在应用内打开图书馆研讨室预约网站（用图书馆自己的账号登录）；网页版在浏览器中打开。
- **功能页搜索与排序**：搜索框可直接打开二级页面（南理学工+ 的各项功能、服务导航网站、第二成绩单等），记住最近搜索；长按卡片可拖动调整顺序；最近一场考试的倒计时显示在页面顶部。
- **校园云盘（只读）**：用统一认证登录 `pan.njust.edu.cn`，在应用内浏览个人文件并下载到「下载/JJYY课表」；还没有开通云盘的账号会转到学校的开通页面；网页版在浏览器中打开。
- **南理学工+**：用统一认证自动登录，在应用内查看待办和通知公告、提交和撤销请假申请；其他功能打开学校的手机版页面并套用应用配色。网页版在浏览器中打开。
- **实验教学**：用统一认证自动登录实验教学管理系统（`syjx.njust.edu.cn`），按学期和课程查看实验安排、报告截止日期和成绩，浏览开放预约的实验室；预习报告、实验报告、交流互动和实验评价都有自己的页面：PDF 附件可在应用内预览，其他附件可下载，评价可直接提交；交报告、发消息、选课和预约在学校网页中进行。网页版在浏览器中打开。
- **大创项目**：用统一认证自动登录大学生创新创业训练计划管理系统（`bqw.njust.edu.cn:81`），把同一项目从立项到结题的进度合并显示，可搜索和筛选选题、下载资料和 PDF；选择选题和填报打开学校网页。网页版在浏览器中打开。
- **服务导航黄页**：内置 `webvpn.njust.edu.cn` 校内网址/IP 双向转换器与 14 项常用校内系统直达（支持全局 WebVPN 模式开关与收藏），以及南京/江阴双校区常用办公、24 小时保卫报警、校医院急诊与网络水电报修电话黄页。

### 6. 个性化外观、引导与数据流转
- **液态玻璃（Liquid Glass）& 10 套配色**：通透高斯模糊玻璃质感卡片与悬浮胶囊导航栏，搭配 10 套精选课程调色盘（默认紫藤暮色）；默认亮色并自带一张雪景背景，可改为深色或跟随系统、自选背景图与个人头像。
- **启动画面**：深浅色背景与系统启动屏一致，显示图标、名称和副标题（跟随应用语言），首帧画好后平滑淡出。
- **首装点击穿透实操引导**：新装用户首次进入自动开启可随时跳过的聚光灯实操引导，设置页同时保留「实操交互引导」与「图文功能导览」双入口。
- **WebDAV 云备份与多格式迁移**：内置纯 Dart WebDAV 客户端（预设坚果云，支持 `.jjyybackup` 上传、列表管理与跨设备恢复，应用密码经 Android Keystore 加密存储），同时保留 `.xls/.html/.csv` 导入、`.ics` 日历导出与双仓库 CDN 更新。

---

## 项目目录结构

```text
njust_schedule/
├── assets/
│   ├── course_categories.json      # 11,530+ 门南理工课程分类库
│   └── maps/                       # 双校区矢量 GIS 数据 & 原版导览图
├── android/app/src/main/kotlin/.../widget/
│   ├── TodayListWidgetProvider.kt
│   ├── NextCourseWidgetProvider.kt
│   ├── WeekOverviewWidgetProvider.kt
│   └── ScheduleReminderReceiver.kt
├── lib/
│   ├── app/                        # App 入口与全局状态容器 AppScope
│   ├── data/                       # 南理工作息节次与 10 套配色定义
│   ├── models/                     # 课表、调课、笔记、成绩、矢量地图、小组件配置等模型
│   ├── repositories/               # 本地持久化仓库 (SharedPreferences)
│   ├── services/                   # IDS 认证、强智教务、智慧理工、WebVPN、口令编解码、更新与通知
│   ├── viewmodels/                 # MVVM 状态管理
│   ├── views/                      # 一级页 (课表/成绩/功能/设置/登录) 及考试、校园工具等二级页
│   └── widgets/                    # 课表网格、液态玻璃、矢量画布、实操引导、海报与关于弹窗
├── server/relay/                   # 网页版中转与意见反馈服务（Node.js）
└── test/                           # 单元测试与 360px 窄屏组件测试
```

---

## 本地开发与构建

### 环境要求

- **Flutter 3.50.1（stable）**：项目要求 Dart ≥ 3.14，旧版本 Flutter 无法 `pub get`
- **Android SDK** 与 **JDK 17**（与 CI 一致）
- **Node.js 22.13 以上**：仅修改中转服务 `server/relay` 时需要

### 日常开发

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test -r expanded
flutter run

# 中转服务
npm --prefix server/relay ci
node --test "server/relay/*.test.mjs"
```

推送到 `main` 或提交 PR 时，`.github/workflows/ci.yml` 会自动运行以上检查。

开发与测试不需要教务账号：登录页可一键进入**演示模式**（内置示例数据）。中英文文案在 `lib/l10n/app_zh.arb`（模板）与 `app_en.arb`，修改后运行 `flutter gen-l10n` 重新生成 `app_localizations*.dart`（生成文件已纳入 Git）。

### 不在仓库中的本地文件

以下文件已被 `.gitignore` 排除，需要向维护者单独获取或自行创建：

| 文件 | 用途 | 缺少时 |
|---|---|---|
| `android/key.properties` + `android/app/jjyy_release.jks` | 正式版签名 | `flutter build apk --release` 直接报错 |

`android/key.properties` 格式：

```properties
storePassword=...
keyPassword=...
keyAlias=jjyy_release
storeFile=jjyy_release.jks
```

也可改用环境变量 `JJYY_KEYSTORE_PATH` / `JJYY_KEYSTORE_PASSWORD` / `JJYY_KEY_ALIAS` / `JJYY_KEY_PASSWORD`。

> **签名密钥务必妥善保管，切勿提交到仓库。** 已安装的用户只能升级到同一密钥签名的版本；密钥丢失后所有用户都需卸载重装。没有正式密钥时，可设置 `JJYY_ALLOW_DEBUG_RELEASE_SIGNING=true` 用调试签名打 release 包做本地验证，但这种包不能发布。

### 构建正式版

```bash
flutter build apk --release --split-per-abi \
  --target-platform android-arm,android-arm64
```

产物位于 `build/app/outputs/flutter-apk/`（`app-arm64-v8a-release.apk`、`app-armeabi-v7a-release.apk`）。

### 发布新版本

**1. 升版本号**，以下四处保持一致（前三处由 `test/app_update_service_test.dart` 校验）：

- `pubspec.yaml` 的 `version: x.y.z+code`（code = 主版本×10000 + 次版本×100 + 修订号，如 2.3.7 → `20307`、2.4.0 → `20400`；code 必须单调递增。2.3.6 及以前用的是旧算法，如 `10236`）
- `lib/services/app_update_service.dart` 的 `fallbackVersionName` / `fallbackVersionCode`
- `lib/data/release_notes.dart` 的 `entries` 开头新增一条 `ReleaseNoteEntry`（中英文标题与 2–3 条要点，首次打开新版本时弹窗展示）
- `docs/index.html` 下载页的 `version-chip`

**2. 发版前检查**：`flutter analyze` 和全部测试通过；改动涉及学校系统的页面时，先在已登录的真机上打开确认。

**3. 提交并推送** 到 GitHub（`origin`）与 CNB（`cnb`）两个仓库，并打 `vX.Y.Z` 标签。

**4. 打包并发布**，二选一：

- **CI 发布**：在 GitHub Actions 手动触发 `Build and Release APK`（`.github/workflows/release.yml`）。需要仓库 Secrets：`JJYY_KEYSTORE_BASE64`、`JJYY_KEYSTORE_PASSWORD`、`JJYY_KEY_ALIAS`、`JJYY_KEY_PASSWORD`、`CNB_TOKEN`。
- **本地发布**（CI 缺少密钥时）：
  1. 按上文构建正式版 APK
  2. `python tool/release/build_release_meta.py --apk-dir build/app/outputs/flutter-apk --out-dir <临时目录> --tag vX.Y.Z`，生成 `release_notes.md` 与 `update.json`
  3. `gh release create vX.Y.Z --verify-tag --title "JJYY课表 vX.Y.Z" --notes-file <临时目录>/release_notes.md --latest` 并附上两个 APK
  4. 在一个**空的临时目录**里放入两个 APK 与 `update.json`，`git init -b dist` 后提交，强制推送到两个仓库的 `dist` 分支（该分支始终只保留一个提交）

应用内检查更新读取 `dist` 分支的 `update.json`（CNB 优先，GitHub 作镜像），推送后老用户即可收到更新。

**5. 更新网页版**。网页版有两份，都由 `tool/release/build_web.py` 构建（需要 `pip install fonttools` 和 Noto Sans SC 可变字体，默认读取 `C:/Windows/Fonts/NotoSansSC-VF.ttf`）；Windows 上 `--flutter` 要写 `flutter.bat` 的完整路径。以下命令在 Git Bash 中运行。

- **中转版**（下载页「网页版」按钮指向的，用户实际在用）：由服务器上的 `jjyy-relay` 服务提供，网页目录是 `/opt/jjyy-relay/relayweb`。

  ```bash
  # 构建，然后上传到新目录，此时还不影响线上
  python tool/release/build_web.py --flutter <flutter> --out <中转版目录>
  tar -C <中转版目录> --owner=0 --group=0 --mode='u=rwX,go=rX' \
    --exclude='.last_build_id' --exclude='*.symbols' --exclude='*.map' \
    --exclude='skwasm*' --exclude='wimp*' -czf - . |
    ssh <服务器> 'mkdir /opt/jjyy-relay/relayweb.new && tar -xzf - -C /opt/jjyy-relay/relayweb.new'

  # 换上新版并重启，旧版改名保留
  ssh <服务器> 'cd /opt/jjyy-relay && mv relayweb relayweb-<旧版本号> &&
    mv relayweb.new relayweb && systemctl restart jjyy-relay'
  ```

  中转服务会一直缓存网页文件，**换完必须重启**才生效；重启约 1 秒，正在等邮箱验证码的用户需要重新获取。出问题时把两个目录名换回来，再重启一次即可。

- **粘贴导入版**（`docs/app`，发布到 GitHub Pages，下载页已不再链接）：画布引擎从 CDN 加载，不放进仓库。

  ```bash
  python tool/release/build_web.py --flutter <flutter> --out <导入版目录> --pages
  tar -C <导入版目录> --exclude='.last_build_id' --exclude='*.map' \
    --exclude='./canvaskit' -cf - . | tar -xf - -C docs/app
  ```

  提交 `docs/app` 并推送到两个仓库，Pages 约 1 分钟后更新。

更新后分别打开两个网址下的 `version.json`，确认版本号正确，再打开网页看一眼。`server/relay` 下的程序有改动时，还要另外更新服务器上的对应文件，见 [server/relay/README.md](server/relay/README.md)。

---

## 隐私

应用保存和发送哪些信息，见 [PRIVACY.md](PRIVACY.md)。

---

## 关于与开发者信息

- **开发者**：陈俊杰
- **单位**：南京理工大学 · 计算机科学与工程学院
- **邮箱**：[junjie_chen@njust.edu.cn](mailto:junjie_chen@njust.edu.cn)
- **CNB 仓库**：https://cnb.cool/CJJJYY/JJYYLesson
- **GitHub 仓库**：https://github.com/JunjieChen0/JJYYLesson
