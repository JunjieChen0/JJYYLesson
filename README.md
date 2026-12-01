# JJYY课表 (`njust_schedule`)

面向南京理工大学的 Flutter 课表与学业辅助应用（MVVM 架构，真实统一身份认证接入）。

## 已实现功能

- **真实账号登录门槛**
  - 启动必须通过南京理工大学统一身份认证（IDS CAS AES-128-CBC + 图形验证码）登录后进入主界面
  - 支持校外 WebVPN（`webvpn.njust.edu.cn` AES-128-CFB）与可选反代设置
  - 支持本科教务（`bkjw.njust.edu.cn`）课表、成绩、考试实时拉取与设置页退出登录
- **核心课表体系**
  - 13 节南理工作息时间表（含午休、晚休分隔带与自定义显示下课时间）
  - 1–20+ 周左右滑动切换、日/周视图切换、全屏课表
  - 课程自动分类（内置 `assets/course_categories.json` 课程库）、4 套配色方案与单课专属配色
  - 重叠课程 `+N` 角标与弹窗查看、非本周课程半透明展示
  - 自定义课程增删改、单周停课 / 调课 / 补课规则解析
- **学业与考试**
  - 成绩列表、学期筛选、5.0 / 4.0 GPA 与加权均分计算
  - 绩点模拟模式（勾选课程、修改分数、新增模拟课程并实时重算）
  - 考试倒计时列表与自定义考试管理
- **本地数据流**
  - `.xls`（强智 HTML 表格型）/ `.html` / `.csv` 课表导入
  - `.jjyybackup`（兼容 `.likecheng` / `.json`）全量本地备份导出与恢复
  - RFC 5545 `.ics` 日历导出（`Asia/Shanghai` 时区，自动应用调课记录）
  - 课表背景图与透明度、行高密度、深浅色主题、悬浮胶囊导航栏

## 本地开发与构建

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --split-per-abi
```
