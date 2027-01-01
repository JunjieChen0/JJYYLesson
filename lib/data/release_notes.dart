import '../l10n/l10n.dart';

/// Structured release notes shown once on first launch after an app update.
class ReleaseNoteEntry {
  const ReleaseNoteEntry({
    required this.versionName,
    required this.versionCode,
    required this.title,
    required this.highlights,
    this.titleEn,
    this.highlightsEn,
  });

  final String versionName;
  final int versionCode;
  final String title;
  final List<String> highlights;

  /// Optional English copy; falls back to the Chinese text when absent.
  final String? titleEn;
  final List<String>? highlightsEn;

  bool get _useEnglish => appL10n.localeName.startsWith('en');

  String get localizedTitle =>
      _useEnglish && titleEn != null ? titleEn! : title;

  List<String> get localizedHighlights =>
      _useEnglish && highlightsEn != null ? highlightsEn! : highlights;
}

/// Curated in-app release notes registry paired with [AppUpdateService.fallbackVersionCode].
class ReleaseNotes {
  const ReleaseNotes._();

  /// Starting version code from which post-update "What's New" prompts appear.
  /// Versions below this silently seed the baseline on `1.6.6+10166` so users
  /// only begin seeing the prompt from the next update onward (`>= 10167`).
  static const int firstWhatsNewPromptVersionCode = 10167;

  /// Reverse-chronological release entries; [current] must match `pubspec.yaml`.
  static const List<ReleaseNoteEntry> entries = [
    ReleaseNoteEntry(
      versionName: '2.5.4',
      versionCode: 20504,
      title: '成绩页新增培养方案',
      highlights: [
        '成绩页顶部新增“培养方案”，读取教务系统里你自己的方案，各专业、各年级都适用',
        '和成绩、本学期课表对照，显示必修进度、选修学分和每门课的课程性质',
        '选修学分要求可以自己填写，显示还差多少；能否毕业请以学院审核为准',
        '学校的第二成绩单系统出故障时会如实提示，不再误报“登录已过期”',
      ],
      titleEn: 'Your degree plan on the grades page',
      highlightsEn: [
        'The grades page has a new “Degree plan” tab, read from JWC for your own programme and year',
        'It is compared with your grades and timetable: required courses done, elective credits and the nature of each course',
        'Enter the elective credits you need to see how many are left; your school decides on graduation',
        'When the school’s second transcript system is down, the app now says so instead of asking you to sign in',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.5.3',
      versionCode: 20503,
      title: '在应用里选课和退选',
      highlights: [
        '修复学校开放选课后，选课中心提示“没能识别学校的选课页面”的问题',
        '点开选课轮次可以查看和搜索课程，看余量、已选课程和时间冲突',
        '可以手动选课和退选，每次都要确认；操作后请到教务处官网核对结果',
        '选课期间学校服务器较慢，打开课程可能要等一分钟左右',
      ],
      titleEn: 'Select and drop courses in the app',
      highlightsEn: [
        'Fixed the course selection page, which could not be read once selection had opened',
        'Open a round to see and search its classes, with places left, your classes and time clashes',
        'Select and drop classes by hand, each with a confirmation; please check the result on the JWC website',
        'JWC is slow while selection is open, so opening a round can take about a minute',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.5.2',
      versionCode: 20502,
      title: '修复师生服务平台打不开',
      highlights: [
        '修复师生服务平台提示“暂时无法登录”、无法查看和提问的问题',
        '修复失物招领的物品类别读取失败，以及由此可能导致的发布失败',
        '设置里新增诊断日志，出问题时可以复制给开发者；学校系统出错时会显示状态码',
      ],
      titleEn: 'Questions to the school work again',
      highlightsEn: [
        'Fixed the questions to school offices, which could not be opened',
        'Fixed the lost & found categories, which could also make publishing fail',
        'Settings now has a diagnostic log to copy for the developer, and errors of school systems show their status code',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.5.1',
      versionCode: 20501,
      title: '师生服务平台、教务通知和导师信息',
      highlights: [
        '师生服务平台：查学校各部门的公开回复，也可以直接提问',
        '教务通知在应用内按手机排版显示；招聘会和宣讲会可以搜索、加入日程',
        '全校导师可按姓名、学院、研究方向搜索，附导师统计和教师开课统计',
        '宿舍电费最多保留三个宿舍，江阴校区改为分填楼栋和宿舍号；实验页的课程排成一行，左右滑动切换',
      ],
      titleEn: 'Questions to the school, notices and supervisors',
      highlightsEn: [
        'Read what the school offices answered, or ask them yourself',
        'Academic notices laid out for your phone; search job fairs and talks and add them to the agenda',
        'Search supervisors of all colleges by name, college or field, with statistics on them and on the courses of a teacher',
        'Dorm electricity for up to three rooms, in Jiangyin by building and room; lab courses are in one row that you can swipe',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.9',
      versionCode: 20409,
      title: '日程、电费和更多校园功能',
      highlights: [
        '日程与待办：任务、考试和实验截止放在一起，写一句话就能添加',
        '余额卡可查宿舍电费，电量不足时提醒；失物招领可以直接发布',
        '教室整周课表、就业信息、研讨室预约；连不上教务时自动改走 WebVPN',
      ],
      titleEn: 'Agenda, dorm electricity and more',
      highlightsEn: [
        'Agenda: tasks, exams and lab deadlines in one place, added with a single sentence',
        'See your dorm electricity and get a low alert; post lost & found items in the app',
        'Weekly room timetables, job fairs and study rooms; WebVPN takes over when JWC is unreachable',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.4',
      versionCode: 20404,
      title: '实验页面更新',
      highlights: [
        '预习报告、实验报告、交流互动和实验评价改成应用自己的界面',
        'PDF 附件可以直接预览，实验评价可以在应用里提交',
      ],
      titleEn: 'New lab pages',
      highlightsEn: [
        'Lab preparations, reports, messages and ratings now open in the app’s own pages',
        'Preview PDF files and submit lab ratings in the app',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.3',
      versionCode: 20403,
      title: '实验页面更新',
      highlights: [
        '预习报告、实验报告、交流互动和实验评价改成应用自己的界面',
        'PDF 附件可以直接预览，实验评价可以在应用里提交',
      ],
      titleEn: 'New lab pages',
      highlightsEn: [
        'Lab preparations, reports, messages and ratings now open in the app’s own pages',
        'Preview PDF files and submit lab ratings in the app',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.2',
      versionCode: 20402,
      title: '实验教学和大创项目',
      highlights: [
        '新增实验教学：查看实验安排、报告截止日期、成绩和开放预约的实验室',
        '预习报告和实验报告的 PDF 附件可以直接预览，实验评价可以在应用里提交',
        '新增大创项目：查看项目进度，搜索选题，下载资料；登录一次即可',
        '修复南理学工公告的表格和段落排版',
        '修复周课表中只占一节课的考试显示不全',
      ],
      titleEn: 'Lab courses and innovation projects',
      highlightsEn: [
        'Lab courses: see sessions, report deadlines, grades and labs open for booking',
        'Preview PDF files of lab preparations and reports, and submit lab ratings in the app',
        'Innovation projects: follow your projects, search topics and download files, with a single sign-in',
        'Student affairs notices now keep their tables and paragraphs',
        'Exams that take up one period are shown in full in the weekly schedule',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.1',
      versionCode: 20401,
      title: '同步更快，修复教学评价',
      highlights: [
        '同步更快：课表、成绩和考试同时获取，登录仍有效时不再重复登录',
        '修复教学评价有时误报“可能尚未开放评教”',
        '教务系统临时出错时会自动重试，仍失败则如实提示',
      ],
      titleEn: 'Faster sync and a course evaluation fix',
      highlightsEn: [
        'Faster sync: schedule, grades and exams are fetched together, without signing in again while the session still works',
        'Course evaluation no longer reports by mistake that evaluation may not be open',
        'Temporary errors of the academic system are retried, and reported as such if they persist',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.4.0',
      versionCode: 20400,
      title: '校园云盘、南理学工+ 和第二成绩单',
      highlights: [
        '新增校园云盘：在应用内浏览和下载文件，没开通的账号会转到学校的开通页面',
        '新增南理学工+：查看待办和通知，在应用内请假',
        '成绩页新增第二成绩单，替换原来的学分进度',
        '考试移到功能页顶部，直接显示最近一场的倒计时，底部导航改为四项',
        '功能页可搜索二级页面并记住最近搜索，长按卡片可拖动调整顺序',
      ],
      titleEn: 'Cloud drive, student affairs and second transcript',
      highlightsEn: [
        'Campus cloud drive: browse and download your files in the app; accounts without a drive are sent to the page where the school opens one',
        'Student affairs+: see to-dos and notices, and request leave in the app',
        'Grades now include the second transcript, in place of credit progress',
        'Exams moved to the top of Tools, showing the countdown to the next one; the bottom bar has four tabs',
        'The Tools search also finds pages inside other pages and remembers recent searches; hold a card to move it',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.8',
      versionCode: 20308,
      title: '新手引导更好用',
      highlights: [
        '修复新手引导「校园工具」一步的提示卡跑到屏幕外的问题',
        '引导中按返回键只会关闭引导，不再退出应用',
        '更正引导和功能导览里过时的说明，例如万年历在课表页「更多 → 按日期查看」',
        '功能导览的小字更清楚，翻页时顶部标签会跟着移动',
      ],
      titleEn: 'A better first-time tour',
      highlightsEn: [
        'The campus tools step of the tour no longer pushes its card off the screen',
        'Pressing back during the tour closes the tour instead of the app',
        'Outdated tips in the tour and feature guide are corrected, such as finding the calendar under "More → Go to date" on the schedule',
        'Small text in the feature guide is easier to read, and its tabs follow the current page',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.7',
      versionCode: 20307,
      title: '后台同步更可靠，隐私保护更好',
      highlights: [
        '后台同步需要验证码时只提醒一次；同步期间你做的修改不再被旧数据覆盖',
        '编辑自定义课程会保留学分、分类和备注，名称或周次填错时会直接提示',
        '启动失败时会显示原因并可重试，不再停在启动画面',
        '诊断日志会隐去更多个人信息，意见反馈改由应用自己的服务器转发',
      ],
      titleEn: 'More reliable background sync and better privacy',
      highlightsEn: [
        'Background sync asks for a captcha only once, and no longer overwrites changes you make while it runs',
        'Editing a custom course keeps its credits, category and notes, and a missing name or invalid weeks are pointed out',
        'If the app fails to start, it shows the reason and lets you retry',
        'Diagnostic logs hide more personal details, and feedback now goes through our own server',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.6',
      versionCode: 10236,
      title: '同步更稳，本地数据更安全',
      highlights: [
        '网络中途卡住时会及时提示超时，不再一直转圈',
        '密码失效后不再反复自动提交，过期通知只提醒一次，重新登录即可恢复',
        '自定义课程、考试、笔记等有一条数据损坏时，其余内容照常保留',
        '空教室查询：教务页面没给出的时段显示「状态未知」，不再误报空闲',
      ],
      titleEn: 'Steadier sync and safer local data',
      highlightsEn: [
        'Requests that stall midway now time out instead of loading forever',
        'An outdated password is no longer submitted again and again, and you are told only once; sign in again to resume',
        'One damaged custom course, exam or note no longer takes the rest with it',
        'Free classrooms: periods the school page leaves out show as "Unknown" instead of free',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.5',
      versionCode: 10235,
      title: '上课时间和倒计时实时更新',
      highlights: [
        '课表、考试等页面每分钟自动刷新，过了零点自动换到新的一天',
        '安卓版「下节课」小组件和「正在上课」通知改为每秒倒计时',
        '安卓版修复同一时刻有多条提醒时只弹出一条的问题，提醒可提前排好 30 天',
        '安卓版请允许「闹钟和提醒」权限，提醒才能准点，小组件才能每秒倒计时',
      ],
      titleEn: 'Live class times and countdowns',
      highlightsEn: [
        'Schedule, exam and other pages refresh every minute and move to the new day after midnight',
        'Android: the Next Class widget and the in-class notification now count down every second',
        'Android: reminders due at the same moment now all appear, and reminders are planned 30 days ahead',
        'Android: allow "Alarms & reminders" for on-time reminders and the live widget countdown',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.4',
      versionCode: 10234,
      title: '成绩页可自选课程算绩点',
      highlights: [
        '每门课前新增勾选框，自己决定哪些课计入绩点和均分',
        '通识选修课（公选）默认不计入，绩点和均分可能因此变化；已获学分不受影响',
        '每学期成绩默认收起，点学期标题展开；去掉了模拟功能，等级成绩统一按十级制折算',
        '调整背景不透明度不再卡顿，点「确定」后立即生效',
      ],
      titleEn: 'Choose the courses in your GPA',
      highlightsEn: [
        'Each course now has a checkbox, so you decide what counts toward GPA and average',
        'General electives are left out by default, so your GPA and average may change; credits earned do not',
        'Semesters start collapsed: tap a title to open one. The simulation is gone and letter grades always use the 10-level scale',
        'Adjusting the background opacity no longer lags: tap "Apply" and it takes effect at once',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.3',
      versionCode: 10233,
      title: '成绩页可自选课程算绩点',
      highlights: [
        '每门课前新增勾选框，自己决定哪些课计入绩点和均分',
        '通识选修课（公选）默认不计入，绩点和均分可能因此变化；已获学分不受影响',
        '每学期成绩默认收起，点学期标题展开；去掉了模拟功能，等级成绩统一按十级制折算',
        '调整背景不透明度不再卡顿，点「确定」后立即生效',
      ],
      titleEn: 'Choose the courses in your GPA',
      highlightsEn: [
        'Each course now has a checkbox, so you decide what counts toward GPA and average',
        'General electives are left out by default, so your GPA and average may change; credits earned do not',
        'Semesters start collapsed: tap a title to open one. The simulation is gone and letter grades always use the 10-level scale',
        'Adjusting the background opacity no longer lags: tap "Apply" and it takes effect at once',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.2',
      versionCode: 10232,
      title: '背景图片全局生效',
      highlights: [
        '背景图片现在会显示在所有页面，不再只有课表页',
        '根据图片明暗自动调节，无论不透明度多高，文字都能看清',
        '重新选择一次图片后，清理缓存也不会丢失背景',
        'iOS 版现在也能显示背景图片',
      ],
      titleEn: 'Background image everywhere',
      highlightsEn: [
        'Your background image now appears on every page, not just the schedule',
        'It adapts to how light or dark the image is, so text stays readable at any opacity',
        'Choose the image once more and clearing the cache no longer removes it',
        'The iOS version now shows the background image too',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.1',
      versionCode: 10231,
      title: '选课中心',
      highlights: [
        '功能页新增「选课中心」：学校公布选课轮次后，可以查看开放时间和当前状态',
        '目前只能查看，选课、退课仍需到教务处官网操作',
      ],
      titleEn: 'Course selection',
      highlightsEn: [
        'New "Course selection" on the Tools page: once the university announces the rounds, see their opening times and status',
        'View only for now: select or drop courses on the JWC website',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.3.0',
      versionCode: 10230,
      title: '课表页更清爽',
      highlights: [
        '课表页顶部重新整理，日期、星期和周次在小屏手机上也能完整显示',
        '「按日期查看」移到右上角「⋮」菜单的第一项',
      ],
      titleEn: 'A tidier schedule page',
      highlightsEn: [
        'The top of the schedule page is tidier: date, weekday and week number are shown in full on small phones',
        '"Go to date" is now the first item in the ⋮ menu at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.9',
      versionCode: 10229,
      title: '微信登录',
      highlights: [
        '登录页新增微信登录：把链接发到微信，点开确认就能登录，不用输入密码',
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'WeChat sign-in',
      highlightsEn: [
        'Sign in with WeChat: send yourself the link, open it in WeChat and confirm; no password needed',
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.8',
      versionCode: 10228,
      title: '功能搜索',
      highlights: [
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'Feature search',
      highlightsEn: [
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.7',
      versionCode: 10227,
      title: '功能搜索',
      highlights: [
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'Feature search',
      highlightsEn: [
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.6',
      versionCode: 10226,
      title: '功能搜索',
      highlights: [
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'Feature search',
      highlightsEn: [
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.5',
      versionCode: 10225,
      title: '功能搜索',
      highlights: [
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'Feature search',
      highlightsEn: [
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.4',
      versionCode: 10224,
      title: '功能搜索',
      highlights: [
        '功能页顶部新增搜索，输入“自习”“小组件”“壁纸”等常用说法就能直接打开对应功能',
        '液态玻璃背景改为干净的纯色，去掉影响阅读的暗斑',
        '校园地图中的「嘉新楼」更名为「鼎新楼」，搜旧名也能找到',
        '「关于」弹窗右上角新增关闭按钮',
      ],
      titleEn: 'Feature search',
      highlightsEn: [
        'The Tools page now has a search box: type everyday words such as "study room", "widget" or "wallpaper" to open the feature directly',
        'The Liquid Glass background is now a clean, even colour without dark patches behind text',
        'Campus map: 嘉新楼 is now 鼎新楼; the old name still finds it',
        'The About dialog has a close button at the top right',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.3',
      versionCode: 10223,
      title: '新增「支持作者」',
      highlights: [
        '设置页和关于页新增「支持作者」，可自愿打赏，用于服务器费用、流量费用和后期维护',
        '打赏完全自愿，所有功能照常免费使用',
        'iOS 用户现在可以使用网页版，使用方法见下载页',
      ],
      titleEn: 'Support the author',
      highlightsEn: [
        'Settings and About now have "Support the author" for optional tips towards server, traffic and upkeep costs',
        'Tips are entirely optional; every feature stays free',
        'iOS users can now use the web version; see the download page for how',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.2',
      versionCode: 10222,
      title: '评教快速填写全部',
      highlights: [
        '教学评价新增「快速填写全部」，一次填好所有未评的评价并存为草稿',
        '默认第 1 题选第二个选项，其他题选第一个，之后仍可逐份修改；单门课也能用「默认填写」',
        '快速填写不会自动提交；提交后不能修改，请检查草稿后再提交',
      ],
      titleEn: 'Quick fill for all evaluations',
      highlightsEn: [
        'New "Quick fill all" completes every remaining evaluation and saves them as drafts',
        'By default question 1 gets the second option and the rest get the first; you can still edit each one, and single sheets have a "Default" fill too',
        'Quick fill never submits. Submitted evaluations cannot be changed, so check your drafts first',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.1',
      versionCode: 10221,
      title: '减少教学评价的等待',
      highlights: [
        '打开教学评价时，各类评价同时加载，不再逐个等待',
        '保存或提交后只刷新对应的一类评价',
        '评价提交后不能修改，建议先保存一份草稿，确认无误再提交',
      ],
      titleEn: 'Less waiting in course evaluation',
      highlightsEn: [
        'Evaluation categories now load at the same time instead of one after another',
        'Saving or submitting refreshes only the category that changed',
        'Submitted evaluations cannot be changed, so save a draft and check it before submitting',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.2.0',
      versionCode: 10220,
      title: '在 App 里完成教学评价',
      highlights: [
        '成绩显示「请评教」时，点课程或学期旁的「去评教」就能直接评价，校园功能里也有入口',
        '支持逐题填写、快速填写和保存草稿，已保存的草稿确认后可以一次提交',
        '评价提交后不能修改；这是首个版本，建议先保存一份草稿，确认无误再提交',
      ],
      titleEn: 'Course evaluation inside the app',
      highlightsEn: [
        'When a grade is locked until you evaluate, tap the course or "Evaluate" next to the term; there is also an entry in Campus tools',
        'Answer question by question, use quick fill, save drafts, and submit saved drafts together after confirming',
        'Submitted evaluations cannot be changed. This is the first version, so save a draft and check it before submitting',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.1.0',
      versionCode: 10210,
      title: '登录过期自动恢复',
      highlights: [
        '记住密码后，登录过期时会自动重新登录并继续刚才的操作，不用再手动登录',
        '支持成绩与考试自动刷新、空教室、失物招领、校历、培养方案导入和教师/课程查询',
        '需要验证码或密码已修改时，仍会提示你手动登录',
      ],
      titleEn: 'Automatic sign-in when your session expires',
      highlightsEn: [
        'With your password remembered, an expired session now signs in again and continues what you were doing',
        'Works for score and exam auto refresh, empty classrooms, lost and found, the school calendar, curriculum plan import and teacher/course lookup',
        'You are still asked to sign in yourself when a captcha is needed or your password has changed',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.9',
      versionCode: 10209,
      title: '全新应用图标',
      highlights: [
        '更换全新应用图标：桌面图标、启动页、应用内图标与下载页统一为新设计',
        '安卓 13 及以上开启主题图标时，也会显示新图标的单色样式',
      ],
      titleEn: 'Brand-new app icon',
      highlightsEn: [
        'A brand-new app icon across the home screen, splash screen, in-app branding and the download page',
        'Themed icons on Android 13+ now show a monochrome version of the new icon',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.8',
      versionCode: 10208,
      title: '好友课表扫码与相册识图增强',
      highlights: [
        '实时扫码升级高清分析帧并支持点击对焦，包含完整课程与教室的高密度二维码也能快速扫出',
        '从相册选图支持直接识别手机整屏长截图，不再因压缩丢细节而报未识别到二维码',
        '适配全面屏状态栏与导航栏避让，误扫普通二维码时提示重对准而不会直接退出相机',
      ],
      titleEn: 'More reliable friend schedule QR scanning',
      highlightsEn: [
        'Live scanning now uses high-resolution frames with tap-to-focus so dense QR codes with course names and rooms scan reliably',
        'Picking from gallery now recognizes full-screen phone screenshots without losing detail to downsampling',
        'Fixed status and navigation bar overlap on edge-to-edge screens and kept the camera open when a non-JJYY QR code is seen',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.7',
      versionCode: 10207,
      title: '更新提示排版优化',
      highlights: [
        '发现新版本时，更新说明按标题和列表排版显示，不再出现 ### 等原始符号',
        '更新提示中不再显示冗长的安装包校验码（下载后仍会自动校验）',
      ],
      titleEn: 'Cleaner update prompt',
      highlightsEn: [
        'Release notes in the update prompt are now laid out as headings and bullet lists instead of raw ### symbols',
        'The long package checksums are no longer shown in the prompt (downloads are still verified automatically)',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.6',
      versionCode: 10206,
      title: '教师 / 开课查询重写，查询结果终于准确了',
      highlights: [
        '教师查询改为按教务系统的教师名单精确查找：输入全名直接出结果，同名老师自动合并，只输入部分姓名时可从候选中选择',
        '开课查询修正查询条件，只返回你搜索的课程，不再混入全校课表',
        '同一时段的多个教学班分开显示，第 14 节（中午）等时间也能正确识别',
      ],
      titleEn: 'Teacher / course lookup rebuilt with accurate results',
      highlightsEn: [
        'Teacher lookup now finds teachers in the academic system\'s own directory: a full name shows results right away, same-name teachers are merged, and partial names let you pick from matches',
        'Course lookup now sends the right search field and only returns the course you searched for instead of the whole school\'s timetable',
        'Different class sections in the same time slot are listed separately, and the noon period (section 14) is recognised correctly',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.5',
      versionCode: 10205,
      title: '修复成绩搜索无法输入，完善教师 / 开课查询',
      highlights: [
        '修复成绩页搜索框：弹出键盘后输入内容被清空、键盘自动收起的问题，现在可以正常搜索课程',
        '教师 / 开课查询：切换查询方式或重新查询时不再残留上一次的结果，演示模式下给出明确提示',
        '教师 / 开课查询的模式名称与输入提示支持英文界面',
      ],
      titleEn: 'Grades search fixed, teacher / course lookup polished',
      highlightsEn: [
        'Fixed the grades search box clearing itself and closing the keyboard as soon as you started typing',
        'Teacher / course lookup no longer keeps old results after switching mode or searching again, and explains clearly that it is unavailable in demo mode',
        'Lookup modes and input hints in teacher / course lookup are now translated in the English UI',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.4',
      versionCode: 10204,
      title: '点击课表空白处切换日 / 周 / 学期视图',
      highlights: [
        '课表页点击空白处即可在周课表、学期课表、当日课程之间循环切换，单手操作更方便',
        '点击课程、考试和星期表头仍打开原有详情或跳转，不会误切换视图',
      ],
      titleEn: 'Tap blank space to switch day / week / semester view',
      highlightsEn: [
        'Tap any blank area of the schedule to cycle between Week, Semester and Day views',
        'Tapping a course, exam or weekday header still opens its details, so views never switch by accident',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.3',
      versionCode: 10203,
      title: '4×2 小组件支持滑动查看全部日程与默认周课表',
      highlights: [
        '4×2「今日课程与考试」桌面小组件升级为可上下滑动列表：当日课程或考试超过 4 项时可直接滑动查看全部日程，不再截断隐藏',
        '课表页默认视图调整为「周课表」，打开应用即可总览整周课程安排（仍支持一键切换当日课程与学期课表）',
      ],
      titleEn: 'Scrollable 4×2 today widget & default weekly schedule view',
      highlightsEn: [
        'Upgraded the 4×2 Today Classes & Exams home-screen widget into a vertically scrollable list so days with more than 4 courses or exams can be browsed directly',
        'Changed the default schedule view mode to Weekly View so launching the app opens your full week timetable immediately',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.2',
      versionCode: 10202,
      title: '纯白底「活页课表 × 二月兰」新图标全端升级',
      highlights: [
        '升级为纯白底「琉璃活页课表 × 右下角四瓣二月兰」全新应用图标：顶部双活页环搭配三列错落课程色块，桌面一眼即可识别为课表应用',
        'Android 8+ 自适应图标背景改为纯白并优化光学居中安全边距，圆形、超椭圆与圆角矩形桌面裁切均不截断花瓣与活页环',
        'Android 13+ Material You 单色主题图标与 24dp 状态栏通知小图标同步升级为「活页课表 + 角落二月兰」镂空剪影',
        '浅色启动页背景同步调整为纯白衔接，下载页与 Web PWA 图标及标签页图标一并更新',
      ],
      titleEn: 'White-background February Orchid timetable icon upgrade',
      highlightsEn: [
        'Switched to a crisp white-background Liquid Glass timetable card icon with staggered course blocks and a bottom-right 4-petal NJUST February Orchid for instant schedule recognition',
        'Updated Android 8+ adaptive icon layers to pure white with optically centered safe-zone framing across circle, squircle, and rounded-square masks',
        'Redesigned Android 13+ monochrome themed icon and 24dp status-bar notification silhouette into a matching timetable + February Orchid glyph',
        'Aligned light splash background, in-app brand icons, Web PWA icons, and download page visuals',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.1',
      versionCode: 10201,
      title: '全新南理工二月兰液态玻璃图标与全端视觉焕新',
      highlights: [
        '全新南理工「二月兰 · 2×2 琉璃课表」应用图标：融合二月兰四瓣花、水杉林影与课表宫格，全面替换桌面图标与多分辨率资源',
        '新增 Android 8+ 自适应双层图标、Android 13+ Material You 单色主题图标及配套 24dp 通知栏二月兰剪影小图标',
        '升级深/浅双色启动页（Android 12+ 原生无缝衔接）与关于弹窗、登录页、更新日志弹窗内的统一品牌图标',
        '下载页同步焕新为圆角二月兰应用图标与标签页图标，并增强版本号对比逻辑避免 CDN 缓存回退',
      ],
      titleEn: 'New NJUST February Orchid Liquid Glass icon across all surfaces',
      highlightsEn: [
        'Redesigned NJUST February Orchid 2×2 glass schedule app icon with metasequoia foliage across all densities',
        'Added Android 8+ adaptive layers, Android 13+ Material You monochrome icon, and matching 24dp notification silhouette',
        'Upgraded light/dark splash screens (Android 12+ seamless) and unified in-app brand icons across About, Login, and What’s New',
        'Updated the download page icon and favicon along with semver guards against stale CDN caches',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '2.0.0',
      versionCode: 10200,
      title: '同步稳定性加固、账号原子切换与液态玻璃体验升级',
      highlights: [
        '统一前后台教学周历开学日保留策略：周历抓取失败或为空时自动保留同校历学期已保存开学日，并在状态栏给出周历未更新提示',
        '重构多账号切换流程：先在内存暂存并校验新账号主数据，全部就绪后再原子替换；抓取失败或落盘异常时完整回滚原账号课表、成绩、笔记、凭据与登录态',
        '对齐下载页与首次引导中的本科教务（bkjw）支持范围说明，避免研究生系统文案误导',
        '下载页升级多层液态玻璃视觉效果，新增桌面端 32×32 鼠标折射水滴、手机端流光水波点击涟漪及微信/QQ 按需引导弹窗',
      ],
      titleEn: 'Atomic account switch, calendar retention & Liquid Glass polish',
      highlightsEn: [
        'Unified foreground and background semester calendar start-date retention on failure/empty response, with a clear status warning',
        'Staged and validated multi-account switching in memory before atomic commit, rolling back all previous account data and credentials on failure',
        'Aligned onboarding and download page copy to clearly scope sync support to the undergraduate academic system (bkjw)',
        'Upgraded the download page with multi-layer Liquid Glass visuals, desktop cursor refraction, smooth mobile tap ripples, and on-click browser guidance',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.6',
      versionCode: 10196,
      title: '全链路安全、时区一致与数据原子性加固',
      highlights: [
        '统一考试时间与开学日期的北京 +08:00 钟面 ISO 格式与小组件解析，跨时区设备不再出现钟点偏移',
        '加固 Keystore 凭据仓库与会话 Cookie 加密存储，暂时性异常不再误删密码，备份支持原生单事务原子提交',
        '移除课表明细 5 页截断限制，分页失败改为保留原课表；统一前后台同步合并策略并如实上报后台考试部分失败',
        '所有更新下载路线强制要求 64 位 SHA-256 校验，验证码探测异常默认保守拦截，关闭无正式密钥的 Release 回退签名',
      ],
      titleEn: 'Timezone consistency, Keystore vault, & atomic sync hardening',
      highlightsEn: [
        'Standardizes exam and semester dates to explicit +08:00 Beijing ISO and aligns home-screen widget parsing across timezones',
        'Hardens Android Keystore credential handling, encrypts stored session cookies, and commits Android backup restores atomically',
        'Removes the 5-page schedule pagination cap, preserves existing timetables on page failure, and unifies foreground/background sync rules',
        'Enforces mandatory SHA-256 checksums for all APK downloads, fails closed on captcha checks, and blocks unsigned release fallback',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.5',
      versionCode: 10195,
      title: '备份校验加固与教务同步容错优化',
      highlights: [
        '备份恢复严格校验应用标识、备份版本与必需字段，拒绝任意或结构损坏的 JSON 文件静默覆盖本地数据',
        '本地导入备份前新增数据摘要确认弹窗，恢复过程写入失败时自动回滚至恢复前快照，避免部分写入',
        '教务四六级与考试抓取增加表格与表头结构识别，页面结构异常或无关表格时不再把已有记录误覆盖为空',
        '对齐前后台同步策略：空四六级结果默认保留已有记录，后台同步考试异常或为空时桌面小组件继续展示未结束考试',
      ],
      titleEn: 'Strict backup validation & JWC sync resilience',
      highlightsEn: [
        'Strictly validates backup app id, schema version, and required fields so arbitrary or malformed JSON can never overwrite local data',
        'Adds an explicit summary confirmation dialog before local backup import and rolls back to a pre-restore snapshot if any write fails',
        'Validates CET and exam table headers before parsing so portal changes or layout tables warn instead of wiping existing records',
        'Aligns foreground CET preservation and ensures home-screen widgets keep upcoming synced exams when background exam results are unavailable',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.4',
      versionCode: 10194,
      title: '登录与更新安全加固及多项体验修复',
      highlights: [
        '加固统一身份认证与 Cookie 安全校验，严格限定仅向官方 HTTPS 认证页提交凭据并收紧校内明文传输范围',
        '更新检查清单仅从官方源获取并强制核对安装包 SHA-256，按返回键关闭更新弹窗时自动取消后台下载',
        '修复第 21–30 周调课异常、导入课表与恢复备份后周次定位、WebDAV 云端备份删除确认及英文界面学期翻译',
        '完善诊断日志学号脱敏与多个编辑弹窗的输入控制器释放时机',
      ],
      titleEn: 'Auth & update security hardening and bug fixes',
      highlightsEn: [
        'Hardened CAS sign-in and cookie domain validation so credentials are only ever submitted to official HTTPS IDS endpoints',
        'Restricted update manifests to first-party origins with strict SHA-256 verification, and cancelled active APK downloads on Back press',
        'Fixed rescheduling in weeks 21–30, week positioning after timetable import or backup restore, WebDAV delete confirmation, and English semester labels',
        'Redacted student IDs in diagnostic logs and fixed premature controller disposal during dialog close animations',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.3',
      versionCode: 10193,
      title: '校园网余额校外体验优化',
      highlights: [
        '校外开启 WebVPN 时，若直连未能获取校园网余额会自动通过 WebVPN 补拉，并限制单次探测超时时间',
        '校外无法直连计费系统时自动保留上次缓存的校园网余额并提示「上次缓存 · 需连校园网刷新」，不再被空值覆盖',
        '首次无缓存且处于校外网络时明确提示「需连接校园网刷新」，常规退出登录保留历史余额缓存',
      ],
      titleEn: 'Better off-campus network balance handling',
      highlightsEn: [
        'Automatically retries fetching campus Wi-Fi balance over WebVPN when direct access fails off-campus, with an 8-second timeout cap',
        'Preserves the last cached campus Wi-Fi balance off-campus with a clear cached indicator instead of overwriting it with empty data',
        'Shows a clear "Connect to campus Wi-Fi" prompt when uncached off-campus, and retains cached balances across normal sign-out',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.2',
      versionCode: 10192,
      title: '记住密码一键登录、重修择优绩点与考试详情优化',
      highlights: [
        '登录页新增「记住密码」并默认开启，密码经本机硬件安全区加密保存，再次打开可直接一键登录并同步',
        '考试页支持点击任意考试卡片查看完整考场、座号、校区、课程号与备注详情，已结束的考试会自动清理',
        '成绩规则新增「重修/补考只计最高一次」开关，同步成绩单后保留手动排除绩点勾选，切换学号自动隔离本地数据',
        '升级底层组件库并收紧 Android 明文网络与更新镜像校验策略，提升课表无障碍朗读体验',
      ],
      titleEn: 'One-tap sign-in, best-attempt GPA & exam details',
      highlightsEn: [
        'Added Remember password on the sign-in screen (encrypted in device secure storage) so you can sign in and sync with one tap',
        'Tap any exam card on the Exams tab to view its full room, seat, campus, course code, and notes; finished exams are automatically cleared',
        'Added a "Count only the best attempt" GPA toggle, preserved manual GPA exclusions across grade syncs, and isolated local data when switching student IDs',
        'Tightened Android cleartext HTTP and third-party update mirror verification, and improved screen-reader labels on the timetable',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.1',
      versionCode: 10191,
      title: '余额查询提示更清楚',
      highlights: [
        '一卡通与校园网余额查询失败时，分别提示请求超时、无法连接办事大厅或数据解析失败，不再统一显示网络异常',
        '余额查询失败会记录到设置中的诊断页，包含出错步骤与错误类型，便于反馈定位',
        '修复调课、导出海报与地图时偶发的异常，好友空闲对比在英文模式下正确显示 Me',
      ],
      titleEn: 'Clearer balance error messages',
      highlightsEn: [
        'Campus card and network balance failures now say whether the request timed out, the service hall was unreachable, or the data could not be read',
        'Balance failures are logged on the Diagnostics page with the failing step and error type, making reports easier to trace',
        'Fixed occasional errors when rescheduling a class or exporting the poster and map; Friends free time now shows Me in English',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.9.0',
      versionCode: 10190,
      title: '全面支持中英双语切换',
      highlights: [
        '设置页新增「语言 / Language」实时切换（跟随系统 / 简体中文 / English），覆盖全部主页面、校园工具箱、弹窗及错误提示',
        'Android 3 款桌面小组件、课前与考前提醒、实况课程进度通知、后台同步通知及二维码扫码页同步适配中英双语',
        '完成 360dp 窄屏英文防溢出排版适配，一键下载网页同步新增中英切换按钮',
      ],
      titleEn: 'Full Chinese & English bilingual UI',
      highlightsEn: [
        'Added a live Language switch in Settings (Follow system / Simplified Chinese / English) across all tabs, campus tools, dialogs, and error messages',
        'Localized all 3 Android home-screen widgets, class & exam reminders, live course notifications, background sync notices, and the QR scanner',
        'Tuned English layouts for 360dp narrow screens without overflow, and added a Chinese/English toggle to the download webpage',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.8.3',
      versionCode: 10183,
      title: '默认开启液态玻璃与提示条修复',
      highlights: [
        '液态玻璃外观改为默认开启，新装即可体验通透玻璃卡片与悬浮底栏（已手动关闭的用户保持原设置）',
        '修复桌面小组件添加提示及其他带操作按钮的底部提醒条无法自动消失的问题，超时后自动收起且退出页面自动清理',
      ],
      titleEn: 'Liquid Glass on by default & snackbar fix',
      highlightsEn: [
        'Liquid Glass is now on by default: new installs get translucent glass cards and a floating bottom bar (if you turned it off, your setting is kept)',
        'Fixed the widget-add hint and other bottom snackbars with action buttons not dismissing; they now hide after a timeout and are cleared when you leave the page',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.8.2',
      versionCode: 10182,
      title: '课程与考试迷你卡（2×2）',
      highlights: [
        '2×2 桌面小组件更名为「课程与考试迷你卡」，支持统一展示当前或下一节课程与考试状态及倒计时',
        '考试状态自动切换醒目红色徽章与倒计时样式，显示考场与座号，点击直达考试页',
        '今日课考结束后自动预告明日首场考试或首节课；考试周无课时优先展示最近一场待考考试倒计时',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.8.1',
      versionCode: 10181,
      title: '今日课程与考试桌面小组件',
      highlights: [
        '4×2 桌面小组件更名为「今日课程与考试」，当日考试与课程按时间统一混排展示在卡片列表中',
        '考试条目使用醒目红色标识与「考」字前缀，展示考场与座位号，点击考试条目可直达考试页',
        '右上角徽章自动统计当日课节与考试场数，底部栏去重预告下一场待考考试，空态也会优先预告明日首场考试或首节课',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.8.0',
      versionCode: 10180,
      title: '后台每小时自动同步',
      highlights: [
        '后台同步默认开启，每 1 小时自动拉取成绩与考试，有新内容时发送通知',
        '之前开着后台同步、间隔仍为 6 小时的，自动调整为 1 小时；自定义过的间隔保持不变',
        '同步间隔新增 1 小时、2 小时可选',
        '首次安装登录后先展示「关于」，再开始功能引导',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.9',
      versionCode: 10179,
      title: '修复按钮被底栏遮挡',
      highlights: [
        '修复考试页「新增考试」按钮与底部悬浮导航栏重叠的问题，按钮现在会停在导航栏上方',
        '成绩页模拟模式下的悬浮按钮同样不再被导航栏遮挡',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.8',
      versionCode: 10178,
      title: '底栏选中态更干净',
      highlights: [
        '移除液态玻璃底部导航栏选中按钮顶部的白色反光条，选中态只保留柔和底色与细边框，更贴近 iOS 26 风格',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.7',
      versionCode: 10177,
      title: '液态玻璃底栏还原纯净质感',
      highlights: [
        '移除底部导航栏边缘折射着色器，恢复更纯净自然的液态玻璃模糊效果，同时降低每帧渲染开销',
        '保留液态玻璃亮度调优、拐角高光描边、无分割线顶部标题栏与中性深灰深色主题',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.6',
      versionCode: 10176,
      title: '液态玻璃视觉升级 · 底栏真折射',
      highlights: [
        '液态玻璃材质全面调优：浅色背景轻微提亮、深色适度压暗并增强色彩通透度，弱化表层遮盖使玻璃更清透',
        '高光描边改为按形状拐角分布，去掉深色黑边并加入底部厚度内阴影；顶部标题栏改为无分割线渐变过渡',
        '底部导航栏支持 Impeller 边缘真折射与细微色散效果，选中滑块改为柔和底板样式，非 Impeller 环境自动平滑降级',
        '深色模式弹窗、底部面板、菜单与页面底色统一为中性深灰与近纯黑，未选中周块与卡片保持一致质感',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.5',
      versionCode: 10175,
      title: '功能页余额卡片 · 关于页完整展示',
      highlights: [
        '功能页顶部新增一卡通与校园网余额卡片，支持本地缓存、手动刷新与过期会话自动续登或一键重登',
        '修复新版办事大厅门户余额查询因移动端 UA、页面属性 Cookie 缺失、200 跳转头与嵌套卡片布局导致的获取失败问题',
        '优化「关于」页排版：邮箱保持单行等比缩放不折行，CNB 与 GitHub 仓库地址独占整行完整展示',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.4',
      versionCode: 10174,
      title: '新成绩、新考试自动提醒',
      highlights: [
        '打开或切回应用时自动刷新成绩与考试（30 分钟内不重复），无需手动同步',
        '发现新成绩或新考试时弹窗提醒，列出课程、分数与考试时间地点，可一键跳转查看',
        '切回应用时也会检查新版本，弹窗中可选择忽略此版本或稍后再说',
        '自动刷新遇到教务接口返回空数据时保留已有考试与四六级成绩，不再被清空',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.3',
      versionCode: 10173,
      title: '底栏点击更稳 · 关于页与引导焕新',
      highlights: [
        '修复点击底部导航栏时手指轻微滑动被误判为滑动、跳到相邻页面的问题；需横向滑动超过一定距离才会滑动选择',
        '「关于」页改为居中大图标排版，开发者与仓库信息分组展示，版本号更醒目',
        '实操交互引导与图文功能导览全面更新，新增左右滑动切页与万年历的使用说明',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.2',
      versionCode: 10172,
      title: '底部导航栏跟手连续联动',
      highlights: [
        '主界面左右横滑切换页面时，底部导航栏选中镜片与高亮底板实时跟手连续移动，保留液态水滴拉伸手感',
        '相邻标签图标与文字颜色、液态玻璃选中放大比例均随滑动进度平滑渐变，普通悬浮与液态玻璃底栏均支持',
        '仅局部刷新导航栏指示器与标签行，不影响页面内容性能',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.1',
      versionCode: 10171,
      title: '课表页接入万年历日期选择',
      highlights: [
        '课表页「按日期查看」升级为底部万年历面板，支持农历、节气、节日、休/班角标、考试红框与有课圆点',
        '支持左右滑月、1901–2099 年月快速跳转与一键回到今天；选中本学期外日期仍可查看农历与假期并防止误跳错周',
        '与校历页共用年月选择弹窗及详情标签组件，交互与视觉完全一致',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.7.0',
      versionCode: 10170,
      title: '手势滑页与万年历校历',
      highlights: [
        '主界面新增跟手左右横滑切换页面（课表页支持长按后拖动切页，避免误触周/日切换）',
        '底部悬浮导航栏支持手指横划跟手切换标签',
        '校历页升级为 1901–2099 年万年历，支持农历、二十四节气、节日、法定休班角标、横滑切月与年月快速跳转',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.9',
      versionCode: 10169,
      title: '修复液态玻璃滑动闪暗',
      highlights: [
        '修复开启液态玻璃后，列表滑到顶部或底部时玻璃卡片突然变暗再恢复的问题',
        '液态玻璃模式下滚动改为 iOS 式回弹，取代安卓拉伸效果，手感与视觉更统一',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.8',
      versionCode: 10168,
      title: '液态玻璃视觉与交互升级',
      highlights: [
        '液态玻璃材质升级：新增背景模糊与色彩提亮（Vibrancy）复合滤镜、内边缘折射光带、中性深色底色及双层阴影，透色更清透自然',
        '悬浮导航栏选中镜片支持水滴拉伸滑动动效，导航项点击新增轻压回弹手感',
        '课表网格卡片改用 BackdropGroup 共享背景采样，开启液态玻璃后滑动更流畅',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.7',
      versionCode: 10167,
      title: '校园地图重绘与考试时间修正',
      highlights: [
        '校园地图按官方校园图重新绘制，南京校区标注增至 175 处、江阴校区 80 处，每栋宿舍与学院楼均可搜索',
        '今日课程小卡片（4×2）的近期考试按真实日期与开考时间显示，并始终展示最近一场',
        '新增更新说明弹窗，每次更新后首次打开展示本次改动，也可在设置页「更新日志」中查看',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.6',
      versionCode: 10166,
      title: '演示模式隔离、按需唤醒同步与后台并发加固',
      highlights: [
        '演示模式完全内存隔离，退出演示或直登真实账号自动恢复真实数据与写入能力',
        '回到前台按需同步后台最新改动，并保留当前查看周次与星期',
        '后台定时同步对齐设置页提醒开关，新增进程级互斥锁与快速退场保护',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.3',
      versionCode: 10163,
      title: '冷启动闪退热修复',
      highlights: [
        '补充 RoomDatabase / WorkDatabase_Impl 保留规则，修复 R8 全量优化导致的冷启动闪退',
      ],
    ),
    ReleaseNoteEntry(
      versionName: '1.6.2',
      versionCode: 10162,
      title: '全量安全、隐私与同步可靠性加固',
      highlights: [
        '修复跨 Isolate 状态同步、WebDAV HTTPS 与同源校验、图书馆借阅与周历开学日期保留',
      ],
    ),
  ];

  static ReleaseNoteEntry get current => entries.first;

  static ReleaseNoteEntry forVersionCode(int code) {
    for (final entry in entries) {
      if (entry.versionCode == code) return entry;
    }
    return entries.first;
  }
}
