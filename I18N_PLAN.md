# JJYY课表 中英双语（i18n）实施计划

> 方案：应用界面 + 原生组件全量双语。设置页提供「跟随系统 / 简体中文 / English」实时切换。

## 0. 现状（2026-12-04 盘点）

- `lib/app/app.dart` 中 `locale` 写死为 `zh_CN`，只注册了 Global*Localizations，没有应用自身的文案表。
- `lib/` 下约 2,200 行含中文；其中 `njust_jwc_service` / `njust_session` / `schedule_xls_parser` 等的中文是**教务 HTML/Excel 解析用的匹配串**，属于数据，不翻译。
- 原生侧：Kotlin 约 110 行、widget layout XML 约 30 行、`values/strings.xml` 6 条。
- 基线测试：33 个文件，219 个用例全部通过。

## 1. 技术方案

| 项 | 决定 |
|---|---|
| 工具 | Flutter 官方 `gen-l10n`（`flutter: generate: true` + `l10n.yaml`），ARB 放 `lib/l10n/` |
| 模板语言 | `app_zh.arb` 为模板（源文案本就是中文），`app_en.arb` 为译文 |
| 访问方式 | `context.l10n.xxx`（扩展方法，见 `lib/l10n/l10n.dart`）。上下文中没有注册委托时（部分单测直接 `MaterialApp(home: X)`）回退到中文，避免空指针 |
| 设置项 | `AppSettings.language`：`AppLanguage.system / zh / en`，持久化键 `language`，默认 `system` |
| 解析规则 | `system` 时：系统语言为英文 → English；其余一律简体中文 |
| 数据串 | 作为“哨兵值/解析匹配”的中文（如 `'全部'`、`'必修'`、`'正常考试'`）保持不变，只在**显示**处映射 |
| 测试 | 新增 `test/flutter_test_config.dart`，把测试环境系统语言固定为 `zh_CN`，现有中文断言不需改动；另加英文切换用例 |

## 2. 分阶段

### 阶段①：框架 + 主 5 页
1. `pubspec.yaml` 加 `generate: true`；新建 `l10n.yaml`、`lib/l10n/app_zh.arb`、`app_en.arb`、`l10n.dart`
2. `AppSettings` 新增 `language` 字段（copyWith / toJson / fromJson）；`SettingsViewModel.setLanguage`
3. `app.dart`：`locale` / `localeResolutionCallback` / 委托 / `onGenerateTitle`
4. 设置页新增「语言 / Language」分段按钮
5. 翻译：底部导航（`root_page`）、`settings_page`、`schedule_page`、`scores_page`、`exams_page`、`features_page`
6. 验证：`flutter analyze` 无新增问题；全部旧测试通过；新增测试覆盖「设置持久化 + 切换英文后导航/设置页显示英文」

### 阶段②：校园工具与二级页
`campus_portal / reminder_widget_settings / feature_onboarding / peer_schedule / login / school_calendar / empty_classroom / backup / custom_courses / campus_map / lost_found / library / semester_report / teacher_course_query / diagnostic / schedule_fullscreen` 及 `widgets/` 下所有弹窗、底部面板；`viewmodels` 中给用户看的错误提示；`release_notes` 双语；7 大课程分类与配色方案名（显示层映射）。

#### 阶段②细化（2026-12-04）
- 规模：约 60 个文件、1,650 行含中文（views 16、widgets 25、models/data/viewmodels 约 20）。
- 工具：一次性脚本（放系统临时目录，不进仓库）
  1. `extract`：按文件抽出含中文的字符串字面量，相邻拼接视为一条，`$x` / `${expr}` 自动转为 `{p0}` 占位符；嵌套中文引号的标为“手工处理”。
  2. 人工翻译表：每条给英文，或标 `-` 表示数据串不翻（教务匹配串、比较哨兵、持久化值、发给开发者的反馈内容）。
  3. `apply`：写入 ARB（中文附 placeholders 元数据，类型 Object）、替换为 `context.l10n.key(...)`；models / data / viewmodels 中无 `BuildContext` 的地方改用全局 `appL10n`。
  4. `deconst`：根据 analyzer 报的 const 错误自动去掉外层 `const`，循环直到为零。
- 全局 `appL10n`：在 `MaterialApp.builder` 中随当前语言刷新；无应用上下文（单测）时回退中文。
- 批次：A 设置二级页（login / backup / reminder_widget_settings / feature_onboarding / custom_courses / diagnostic）→ B 校园工具页 → C widgets → D 模型标签、VM 提示、release_notes、课程分类与配色名。
- 每批结束：`flutter analyze` 无错误 + 全量测试通过。

### 阶段③：原生小组件与通知
Android `values/strings.xml` → 新增 `values-en/strings.xml`；widget layout 中硬编码中文改 `@string/`；Kotlin 中通知/扫码页/小组件文案改 `getString`；Flutter 侧把当前语言写入 SharedPreferences，原生侧按应用内语言（而非仅系统语言）选择资源（`createConfigurationContext`）。

### 阶段④：英文排版与测试
360dp 窄屏下逐页检查英文溢出（`maxLines`/`FittedBox`/`Flexible`）；补充窄屏英文溢出测试；`docs/index.html` 下载页中英切换。

## 3. 风险
- 英文文案普遍比中文长 1.5–2.5 倍 → 阶段④专门处理，阶段①先对导航、分段按钮等固定宽度控件加 `maxLines: 1`。
- 解析串误翻译会导致教务数据解析失败 → 只改 `views/`、`widgets/` 的显示文本，service 层解析串不动。

#### 阶段③细化（2026-12-04）
- 语言传递：`syncToNative` 的快照 payload 增加 `appLanguage`（system/zh/en）；原生 `WidgetSnapshotStore.savePayloadJson` 顺带存入 prefs。语言切换 → 设置变更 → 已有的 180ms 防抖同步 → 小组件刷新、通知渠道名更新。
- 原生取资源：新增 `AppLocale.localized(ctx)`，zh/en 时 `createConfigurationContext` 强制语言；system 时用系统资源（`values` 中文为默认，`values-en` 英文，与 Flutter 规则一致）。
- 改动：`values/strings.xml` 补全全部文案，新建 `values-en/strings.xml`；3 个小组件 Provider、`WidgetSnapshotStore` 的日期/考场文本、`LiveCourseNotificationManager`、`ScheduleReminderReceiver` 通知渠道与测试通知、`BackgroundSyncWorker` 兜底文案、`QrScannerActivity`（`attachBaseContext` 包装）；widget layout 硬编码中文改 `@string/`（预览布局中的示例课程名保留原样，只换标签）。
- Dart 侧：`widget_schedule_evaluator` 的提醒标题/正文、`background_sync_service` 的通知与摘要、`HomeWidgetKind` 标题改用 `appL10n`；后台 isolate 在 `runSync` 开头按已保存设置 + 系统语言初始化 `appL10n`。
- 不改：相册目录名 `Pictures/JJYY课表`（已有用户文件路径）、MainActivity 内部异常文本。
- 验证：`flutter analyze`、全量测试、`flutter build apk --debug` 编译原生代码。

#### 阶段④细化（2026-12-05）
- 服务层：只翻译会显示给用户的异常/提示（`throw ...Exception('...')`、相册保存结果、ICS 导出描述、学期报告星期与分类名）；日志 `session.log.*` 与解析匹配串保持中文。
- 课程分类显示：`AppLocalizations.courseCategory(key)` 统一映射（学分进度、学期报告共用）。
- 窄屏：新增 `test/english_narrow_layout_test.dart`，360×690 英文 + 演示数据，遍历 5 个主标签与 15 个二级页并滚动到底，任何 RenderFlex 溢出即失败并给出源码行。
- 下载页 `docs/index.html`：右上角「EN / 中文」切换；默认按浏览器语言，`?lang=en` 可强制英文，选择保存在 localStorage `jjyy_download_lang`。
