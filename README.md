# 梨课程 (`njust_schedule`)

面向南京理工大学的 Flutter 课表与学业辅助应用（第一阶段基础功能重构版，MVVM 架构）。

## 已实现功能

- **核心课表体系**
  - 13 节南理工作息时间表（含午休、晚休分隔带与自定义显示下课时间）
  - 1–20+ 周左右滑动切换、日/周视图切换、全屏课表
  - 课程自动分类（内置 `assets/course_categories.json` 课程库）、4 套配色方案与单课专属配色
  - 重叠课程 `+N` 角标与弹窗查看、非本周课程半透明展示
  - 自定义课程增删改、单周停课 / 调课 / 补课规则解析
  - 离线演示模式（开箱即用）
- **学业与考试**
  - 成绩列表、学期筛选、5.0 / 4.0 GPA 与加权均分计算
  - 绩点模拟模式（勾选课程、修改分数、新增模拟课程并实时重算）
  - 考试倒计时列表与自定义考试管理
- **本地数据流**
  - `.xls`（强智 HTML 表格型）/ `.html` / `.csv` 课表导入
  - `.likecheng` 全量本地 JSON 备份导出与恢复
  - RFC 5545 `.ics` 日历导出（`Asia/Shanghai` 时区，自动应用调课记录）
  - 课表背景图与透明度、行高密度、深浅色主题、悬浮胶囊导航栏
- **南理工教务接入与联调**
  - IDS 统一身份认证（AES-128-CBC 密码加密 + 图形验证码）
  - 校外 WebVPN（`webvpn.njust.edu.cn` AES-128-CFB URL 转换）
  - 本科教务系统（`bkjw.njust.edu.cn`）课表、成绩、考试 HTML 解析与 Cookie 持久化
  - Cookie 抓包导入、HTML 离线粘贴解析与脱敏诊断日志

## 目录结构

```text
lib/
├── main.dart                  # 应用入口
├── app/                       # AppController、AppScope、Material 3 主题与本地化
├── data/                      # 作息时间表、课程配色方案
├── models/                    # 课表、周次、调课、成绩、考试、配置模型
├── repositories/              # SharedPreferences 本地持久化层
├── services/                  # IDS/WebVPN 会话、教务解析、备份、ICS、XLS、诊断日志
├── viewmodels/                # 课表、成绩、考试、设置、登录状态管理
├── views/                     # 课表、成绩、考试、同步备份、设置、登录、诊断页面
└── widgets/                   # 课表网格、时间轴、周次选择器、弹窗与悬浮导航栏
```

## 本地开发与构建

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

## 后续路线（Phase 2）

- Android 原生桌面小组件（今日课表、下一节课、周概览）与考试提醒
- 近场蓝牙（BLE）课表互传与同学课表叠加
- 多端云备份（百度网盘 / GitHub Release / WebDAV）与教务实机联调优化
