// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'JJYY课表';

  @override
  String get commonCancel => '取消';

  @override
  String get commonDelete => '删除';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonSave => '保存';

  @override
  String get navSchedule => '课表';

  @override
  String get navScores => '成绩';

  @override
  String get navExams => '考试';

  @override
  String get navFeatures => '功能';

  @override
  String get navSettings => '设置';

  @override
  String get weekdayShort1 => '周一';

  @override
  String get weekdayShort2 => '周二';

  @override
  String get weekdayShort3 => '周三';

  @override
  String get weekdayShort4 => '周四';

  @override
  String get weekdayShort5 => '周五';

  @override
  String get weekdayShort6 => '周六';

  @override
  String get weekdayShort7 => '周日';

  @override
  String get weekdayChip1 => '一';

  @override
  String get weekdayChip2 => '二';

  @override
  String get weekdayChip3 => '三';

  @override
  String get weekdayChip4 => '四';

  @override
  String get weekdayChip5 => '五';

  @override
  String get weekdayChip6 => '六';

  @override
  String get weekdayChip7 => '日';

  @override
  String monthDay(int month, int day) {
    return '$month月$day日';
  }

  @override
  String get scheduleToday => '今天';

  @override
  String get scheduleTodayShort => '今日';

  @override
  String scheduleWeekNumber(int week) {
    return '第 $week 周';
  }

  @override
  String get scheduleSemesterView => '学期课表';

  @override
  String scheduleSlotCount(int count) {
    return '$count 个时段';
  }

  @override
  String scheduleCourseCount(int count) {
    return '$count 门课程';
  }

  @override
  String scheduleExamCount(int count) {
    return '$count 场考试';
  }

  @override
  String get scheduleBackToToday => '回到今天';

  @override
  String get scheduleViewByDate => '按日期查看';

  @override
  String get scheduleSwitchViewTooltip => '点击切换课表视图，长按选择';

  @override
  String get scheduleMoreActions => '更多操作';

  @override
  String get scheduleMenuCustom => '自定义课程与调课';

  @override
  String get scheduleMenuFullscreen => '全屏课表';

  @override
  String get scheduleMenuPoster => '导出课表图片 / 壁纸';

  @override
  String get scheduleMenuSemesterReport => '本学期总结海报';

  @override
  String get scheduleMenuDiffHistory => '课表与教务变动记录';

  @override
  String get scheduleMenuSync => '教务同步';

  @override
  String scheduleDaySummary(String day, String parts) {
    return '$day共 $parts';
  }

  @override
  String get scheduleNoCoursesToday => '今日暂无课程';

  @override
  String scheduleNoCoursesOnDay(int week, String weekday) {
    return '第$week周 $weekday暂无课程';
  }

  @override
  String get scheduleViewThisWeek => '查看本周课表';

  @override
  String get schedulePrevDay => '前一天';

  @override
  String get scheduleNextDay => '后一天';

  @override
  String get scheduleWeekViewButton => '周课表';

  @override
  String get scheduleLocationTbd => '地点待定';

  @override
  String scheduleTodoCount(int count) {
    return '待办 $count';
  }

  @override
  String get statusClassSoon => '即将上课';

  @override
  String get statusClassPending => '待上课';

  @override
  String get statusClassActive => '上课中';

  @override
  String get statusExamSoon => '即将开考';

  @override
  String get statusExamPending => '待考试';

  @override
  String get statusExamActive => '进行中';

  @override
  String get statusEnded => '已结束';

  @override
  String statusMinutesLater(int minutes) {
    return '$minutes分钟后';
  }

  @override
  String get examsTitle => '考试倒计时';

  @override
  String get examsNext => '最近考试';

  @override
  String examsCount(int count) {
    return '共 $count 场';
  }

  @override
  String get examsAdd => '新增考试';

  @override
  String get examsEmpty => '暂无考试安排';

  @override
  String get examsTimeTbd => '时间待定';

  @override
  String get examsRoomTbd => '考场待定';

  @override
  String examsSeat(String seat) {
    return '座位 $seat';
  }

  @override
  String get examsCustomTag => '[自定义]';

  @override
  String get examsDeleteTitle => '删除考试记录';

  @override
  String examsDeleteConfirm(String name) {
    return '确定删除「$name」吗？';
  }

  @override
  String get featuresTitle => '校园功能';

  @override
  String get featuresGuideTooltip => '功能引导';

  @override
  String get featuresCommonServices => '常用服务';

  @override
  String get featuresWantNew => '想要什么新功能？';

  @override
  String get featuresWantNewSubtitle => '前往意见反馈告诉开发者';

  @override
  String get featuresFeedbackSent => '反馈已发送，感谢你的建议！';

  @override
  String get featureMapTitle => '校园地图';

  @override
  String get featureMapSubtitle => '南京 / 江阴双校区矢量导览';

  @override
  String get featureMapBadge => '双校区';

  @override
  String get featureCalendarTitle => '校历查询';

  @override
  String get featureCalendarSubtitle => '月历周历与教务校历同步';

  @override
  String get featureCalendarBadge => '教务同步';

  @override
  String get featureClassroomTitle => '空教室查询';

  @override
  String get featureClassroomSubtitle => '按校区教学楼查实时空教室';

  @override
  String get featureClassroomBadge => '实时查询';

  @override
  String get featureLostFoundTitle => '失物招领';

  @override
  String get featureLostFoundSubtitle => '智慧理工招领与寻物实时查';

  @override
  String get featureLostFoundBadge => '智慧理工';

  @override
  String get featurePeerTitle => '好友空闲对比';

  @override
  String get featurePeerSubtitle => '二维码扫码或口令查共同空闲';

  @override
  String get featurePeerBadge => '约课自习';

  @override
  String get featureTeacherTitle => '教师/开课查询';

  @override
  String get featureTeacherSubtitle => '查全校任课教师与课程安排';

  @override
  String get featureTeacherBadge => '选课助手';

  @override
  String get featureLibraryTitle => '图书馆与借阅';

  @override
  String get featureLibrarySubtitle => '汇文 OPAC 查书与到期提醒';

  @override
  String get featureLibraryBadge => '到期通知';

  @override
  String get featurePortalTitle => '服务导航黄页';

  @override
  String get featurePortalSubtitle => 'WebVPN链接转换与双校区黄页';

  @override
  String get featurePortalBadge => '校外直连';

  @override
  String get featureXgTitle => '南理学工+';

  @override
  String get featureXgSubtitle => '请假、资助和评优';

  @override
  String get featureXgBadge => '统一认证';

  @override
  String get featurePanTitle => '校园云盘';

  @override
  String get featurePanSubtitle => '查看和下载个人文件';

  @override
  String get featurePanBadge => '只读';

  @override
  String get featureLabTitle => '实验教学';

  @override
  String get featureLabSubtitle => '实验课表、成绩和预约';

  @override
  String get featureLabBadge => '统一认证';

  @override
  String get featureInnovationTitle => '大创项目';

  @override
  String get featureInnovationSubtitle => '选题、立项、中期和结题';

  @override
  String get featureInnovationBadge => '统一认证';

  @override
  String get schoolSiteNeedsLogin => '登录统一认证后即可打开';

  @override
  String get schoolSiteSigningIn => '正在登录…';

  @override
  String get schoolSiteNetworkError => '连接失败，请检查网络后重试';

  @override
  String get schoolSiteOpenFailed => '学校的系统暂时无法登录，请稍后重试';

  @override
  String get labTasks => '实验安排';

  @override
  String get labGrades => '成绩';

  @override
  String get labRooms => '开放预约';

  @override
  String get labNoCourses => '这个学期没有实验课';

  @override
  String get labNoTasks => '这门课还没有实验安排';

  @override
  String get labNoGrades => '这里还没有实验成绩';

  @override
  String get labNoRooms => '目前没有可以预约的实验室';

  @override
  String get labBookable => '可预约';

  @override
  String get labBook => '去预约';

  @override
  String get labPreviewTitle => '预习报告';

  @override
  String get labReportTitle => '实验报告';

  @override
  String get labMessagesTitle => '交流互动';

  @override
  String get labRatingTitle => '实验评价';

  @override
  String get labReportEmpty => '这里还没有内容，等老师安排好实验后再来看';

  @override
  String get labRequirement => '要求';

  @override
  String get labNotWritten => '老师没有填写';

  @override
  String get labTeacherFiles => '老师的附件';

  @override
  String get labHandedIn => '已交的报告';

  @override
  String get labNotHandedIn => '还没有提交';

  @override
  String get labOtherFiles => '其他附件';

  @override
  String get labReportBody => '报告正文';

  @override
  String get labState => '状态';

  @override
  String get labScore => '项目成绩';

  @override
  String get labTotalScore => '总成绩';

  @override
  String get labTapToPreview => '点按预览';

  @override
  String get labTapToDownload => '点按下载';

  @override
  String get labDownload => '下载';

  @override
  String get labSubmitOnSite => '去网页提交';

  @override
  String get labNoMessages => '还没有消息';

  @override
  String get labMessageOnSite => '去网页发消息';

  @override
  String get labRatingGroupSize => '每组人数';

  @override
  String get labRatingBook => '有无实验教材或指导书';

  @override
  String get labRatingOptional => '选填';

  @override
  String get labRatingSubmit => '提交评价';

  @override
  String get labRatingConfirm => '提交到学校的实验教学系统？';

  @override
  String get labRatingIncomplete => '请先给每一项打分，并填好每组人数和有无教材';

  @override
  String get labRatingDone => '评价已提交';

  @override
  String get labRatingClosed => '这份评价现在不能提交';

  @override
  String get labRatingUnconfirmed => '没能确认学校是否收到，请重新打开这一页或到学校网页查看';

  @override
  String get pdfTitle => '附件预览';

  @override
  String get pdfUnreadable => '这个文件无法在应用内预览，可以下载后用其他应用打开';

  @override
  String labStars(int n) {
    return '$n 星';
  }

  @override
  String pdfPage(int page, int count) {
    return '第 $page / $count 页';
  }

  @override
  String get innovationProjects => '我的项目';

  @override
  String get innovationTopics => '选题库';

  @override
  String get innovationMaterials => '资料';

  @override
  String get innovationDeadlines => '申报日期';

  @override
  String get innovationNoProjects => '你还没有大创项目，可以到“选题库”看看';

  @override
  String get innovationStepProposal => '立项';

  @override
  String get innovationStepContract => '实施协议';

  @override
  String get innovationStepReports => '季度报告';

  @override
  String get innovationStepMidterm => '中期检查';

  @override
  String get innovationStepConclusion => '结题';

  @override
  String get innovationExport => '导出 PDF';

  @override
  String get innovationOpen => '去办理';

  @override
  String get innovationSearchHint => '搜索选题名称';

  @override
  String get innovationFilterBatch => '批次';

  @override
  String get innovationFilterType => '类型';

  @override
  String get innovationFilterLevel => '级别';

  @override
  String get innovationFilterCollege => '学院';

  @override
  String get innovationFilterAny => '全部';

  @override
  String get innovationChoose => '查看并选择';

  @override
  String get innovationNoTopics => '没有符合条件的选题';

  @override
  String get innovationNoMaterials => '暂无资料';

  @override
  String get schoolSiteTerm => '学期';

  @override
  String get schoolSiteOpenSite => '打开学校网页';

  @override
  String get schoolSitePageChanged => '学校的页面格式有变化，暂时无法显示，可以打开学校网页查看';

  @override
  String labHours(String n) {
    return '$n 学时';
  }

  @override
  String labPreviewDue(String date) {
    return '预习截止 $date';
  }

  @override
  String labReportDue(String date) {
    return '报告截止 $date';
  }

  @override
  String labUntil(String date) {
    return '预约截止 $date';
  }

  @override
  String innovationScore(String score) {
    return '总分 $score';
  }

  @override
  String innovationTopicCount(String n) {
    return '共 $n 个选题';
  }

  @override
  String innovationPeriod(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String innovationReportCount(String done, String total) {
    return '已交 $done / $total';
  }

  @override
  String schoolSiteHttpError(int status) {
    return '学校的系统暂时无法访问（$status）';
  }

  @override
  String get portalXgSubtitle => '学生工作系统，统一认证登录';

  @override
  String get portalPanSubtitle => '个人文件存储，网站仅支持 HTTP';

  @override
  String get xgNeedsLogin => '登录统一认证后即可打开学工系统';

  @override
  String get xgSigningIn => '正在登录学工系统…';

  @override
  String get xgNetworkError => '连接学工系统失败，请检查网络后重试';

  @override
  String get xgOpenFailed => '学工系统暂时无法登录，请稍后重试';

  @override
  String get xgAccountUnsupported => '应用内暂不支持这个账号的身份，请用电脑版打开';

  @override
  String xgHttpError(int status) {
    return '学工系统暂时无法访问（$status）';
  }

  @override
  String get xgDesktopSite => '打开电脑版';

  @override
  String get xgMore => '更多';

  @override
  String get xgTodos => '待办';

  @override
  String get xgNoTodos => '没有待办';

  @override
  String xgTodoCount(int count) {
    return '$count 项';
  }

  @override
  String get xgPartFailed => '这部分没有加载出来，下拉可刷新';

  @override
  String get xgFavorites => '常用功能';

  @override
  String get xgAll => '全部';

  @override
  String get xgAllFunctions => '全部功能';

  @override
  String get xgSearchFunctions => '搜索功能';

  @override
  String get xgNoFunctions => '没有找到相关功能';

  @override
  String get xgNotices => '通知公告';

  @override
  String get xgNoNotices => '没有通知';

  @override
  String get xgUnread => '未读';

  @override
  String get xgUrgent => '紧急';

  @override
  String get xgAttachments => '附件';

  @override
  String get xgLinks => '相关链接';

  @override
  String get xgOriginalPage => '查看原网页';

  @override
  String get xgTableHint => '左右滑动看其余列';

  @override
  String get xgLayoutHint => '原文含有图片，这里没有显示';

  @override
  String get xgUploadMaterial => '去上报材料';

  @override
  String get xgMeetingTime => '会议时间';

  @override
  String get xgMeetingPlace => '会议地点';

  @override
  String get leaveTitle => '请假申请';

  @override
  String get leaveNew => '新增请假';

  @override
  String get leaveEmpty => '还没有请假记录';

  @override
  String leaveSummary(int times, int days, int hours) {
    return '在校期间共请假 $times 次，$days 天 $hours 小时';
  }

  @override
  String leaveDuration(int days, int hours, int minutes) {
    return '$days 天 $hours 小时 $minutes 分钟';
  }

  @override
  String get leaveRenewalTag => '续假';

  @override
  String get leaveBegin => '开始';

  @override
  String get leaveEnd => '结束';

  @override
  String get leaveLength => '时长';

  @override
  String get leavePlace => '外出地点';

  @override
  String get leaveNotOut => '未离校';

  @override
  String get leaveReason => '请假原因';

  @override
  String get leaveDetailTitle => '请假详情';

  @override
  String get leaveInfo => '请假信息';

  @override
  String get leaveOutInfo => '离校信息';

  @override
  String get leaveProgress => '审批进度';

  @override
  String get leaveStepSent => '发起申请';

  @override
  String get leaveStepApproved => '审批通过';

  @override
  String get leaveStepReturned => '审批打回';

  @override
  String get leaveStepRefused => '审批未通过';

  @override
  String get leaveStepResent => '重新发起';

  @override
  String get leaveCancel => '撤销申请';

  @override
  String get leaveCancelAsk => '确定要撤销这条请假申请吗？';

  @override
  String get leaveCancelled => '已撤销';

  @override
  String get leaveEdit => '修改';

  @override
  String get leaveRenew => '续假';

  @override
  String get leaveReportBack => '销假';

  @override
  String get leaveProof => '请假证明';

  @override
  String get leaveNotOpen => '学校目前没有开放请假申请';

  @override
  String get leaveUnfinishedExists => '还有正在审批或未销假的请假，暂时不能再申请';

  @override
  String get leaveNoTerm => '没有取得当前学期，请稍后重试';

  @override
  String get leaveNoticeTitle => '请假须知';

  @override
  String get leaveNoticeRead => '已阅读';

  @override
  String leaveNoticeWait(int seconds) {
    return '已阅读（$seconds 秒）';
  }

  @override
  String get leaveFormTitle => '新增请假';

  @override
  String get leaveTerm => '学期';

  @override
  String get leaveType => '请假类型';

  @override
  String get leavePhone => '个人手机号';

  @override
  String get leaveGuardian => '监护人姓名';

  @override
  String get leaveGuardianPhone => '监护人电话';

  @override
  String get leaveToldGuardian => '是否已告知监护人';

  @override
  String get leaveYes => '是';

  @override
  String get leaveNo => '否';

  @override
  String get leaveAddress => '详细地址';

  @override
  String get leaveOutBegin => '离校时间';

  @override
  String get leaveOutEnd => '返校时间';

  @override
  String get leaveTrip => '行程说明';

  @override
  String get leaveContact => '外出联系人';

  @override
  String get leaveRelation => '与本人关系';

  @override
  String get leaveContactPhone => '联系电话';

  @override
  String get leaveMaterials => '请假材料';

  @override
  String get leaveMaterialsHint => '选填，只支持图片，每张不超过 20 MB';

  @override
  String get leaveAddPicture => '添加图片';

  @override
  String get leavePictureRefused => '只能添加不超过 20 MB 的图片';

  @override
  String get leaveChoose => '请选择';

  @override
  String get leaveRequired => '请填写';

  @override
  String get leaveBadPhone => '请输入手机号或座机号（区号-号码）';

  @override
  String get leaveIncomplete => '还有内容没有填好，请检查标红的地方';

  @override
  String get leaveEndFirst => '请假结束时间应晚于开始时间';

  @override
  String get leaveBeginPast => '请假开始时间应晚于当前时间';

  @override
  String leaveTooLate(int hours) {
    return '需要提前 $hours 小时申请，请修改开始时间';
  }

  @override
  String get leaveOutEndFirst => '返校时间应晚于离校时间';

  @override
  String get leaveOutOutside => '离校和返校时间应在请假时间内';

  @override
  String leaveOverLimit(int limit) {
    return '请假时长已超过 $limit 天，不能申请';
  }

  @override
  String get leaveNext => '下一步';

  @override
  String get leavePromiseTitle => '承诺与签名';

  @override
  String get leaveSignHere => '请在框内用正楷签名';

  @override
  String get leaveSignAgain => '重签';

  @override
  String get leaveSignMissing => '请先签名';

  @override
  String leaveApplicant(String name) {
    return '请假人：$name';
  }

  @override
  String get leaveSubmit => '提交申请';

  @override
  String get leaveSubmitAsk => '提交后会发给辅导员审批，确定提交吗？';

  @override
  String get leaveSubmitting => '正在提交…';

  @override
  String get leaveSubmitted => '请假申请已提交';

  @override
  String get leaveUnknownTitle => '没有收到学校的回复';

  @override
  String get leaveUnknownBody => '申请可能已经提交成功。请先在列表里确认，不要重复提交。';

  @override
  String get leaveCheckList => '去列表确认';

  @override
  String get leaveDiscardTitle => '放弃填写？';

  @override
  String get leaveDiscardBody => '已填写的内容不会保留。';

  @override
  String get leaveDiscard => '放弃';

  @override
  String get leaveKeep => '继续填写';

  @override
  String get panOpenInBrowser => '在浏览器打开';

  @override
  String get panRefresh => '刷新';

  @override
  String get panRoot => '个人文件';

  @override
  String get panInsecureNotice => '云盘传输未加密，公共 Wi-Fi 下请谨慎使用';

  @override
  String get panEmpty => '这个文件夹是空的';

  @override
  String get panNeedsLogin => '登录统一认证后即可查看云盘文件';

  @override
  String get panLogin => '去登录';

  @override
  String get panNotActivated => '你还没有开通校园云盘。请在学校的“网盘注册”页面同意开通，再回来重试。';

  @override
  String get panMaybeNotActivated => '云盘没有接受这个账号。如果还没有开通校园云盘，请先开通再重试。';

  @override
  String get panActivate => '去开通';

  @override
  String get panRetry => '重试';

  @override
  String get panSignInExpired => '统一认证登录已过期，请重新登录';

  @override
  String get panConfigMissing => '云盘网站可能已升级，暂时无法在应用内打开';

  @override
  String get panClientRejected => '云盘不再接受应用内访问，请在浏览器中使用';

  @override
  String get panBadResponse => '云盘返回了无法识别的内容';

  @override
  String panHttpError(int status) {
    return '云盘暂时无法访问（$status）';
  }

  @override
  String get panNetworkError => '连接云盘失败，请检查网络后重试';

  @override
  String get panLoadMoreFailed => '加载更多失败，点此重试';

  @override
  String get panDownload => '下载';

  @override
  String get panDownloadBusy => '请等当前文件下载完成';

  @override
  String get panNoDownload => '没有下载这个文件的权限';

  @override
  String panDownloading(String name) {
    return '正在下载 $name';
  }

  @override
  String get panCancel => '取消';

  @override
  String panDownloadFailed(String name) {
    return '下载失败：$name';
  }

  @override
  String get panIncomplete => '文件没有下载完整，请重试';

  @override
  String get panSaveFailed => '保存失败，请检查剩余空间';

  @override
  String panSaved(String location) {
    return '已保存到 $location';
  }

  @override
  String get panOpenFile => '打开';

  @override
  String get panClose => '关闭';

  @override
  String get panNoApp => '没有可以打开这个文件的应用';

  @override
  String get panLeaveTitle => '正在下载';

  @override
  String get panLeaveBody => '离开后会取消当前下载。';

  @override
  String get panLeaveStay => '继续下载';

  @override
  String get panLeaveQuit => '离开';

  @override
  String get settingsTitle => '设置与外观';

  @override
  String get settingsSectionAccount => '账号与同步';

  @override
  String get settingsChangeAvatar => '更换头像';

  @override
  String get settingsUploadAvatar => '上传头像';

  @override
  String get settingsDemoModeTitle => '演示体验模式（示例数据）';

  @override
  String settingsStudentId(String id) {
    return '学号：$id';
  }

  @override
  String get settingsLoggedIn => '已登录教务账号';

  @override
  String get settingsDemoModeSubtitle => '当前数据仅供体验预览，退出后将自动清空示例缓存';

  @override
  String get settingsAvatarTapToChange => '点击更换或恢复默认头像';

  @override
  String get settingsAvatarTapToUpload => '点击上传自定义头像';

  @override
  String get settingsExitDemo => '退出演示';

  @override
  String get settingsLogout => '退出登录';

  @override
  String get settingsSyncBackup => '教务同步与本地备份';

  @override
  String get settingsSyncBackupSubtitle => '同步教务数据、导入导出备份';

  @override
  String get settingsWidgetsReminders => '桌面小组件与上课提醒';

  @override
  String get settingsWidgetsRemindersSubtitle => '桌面课程卡片、课前与考前提醒';

  @override
  String get settingsSectionSemester => '学期配置';

  @override
  String get settingsSemesterStart => '开学第一周周一';

  @override
  String get settingsManualSet => '手动设置';

  @override
  String get settingsAutoMatched => '自动匹配校历';

  @override
  String get settingsRestoreAuto => '恢复自动';

  @override
  String settingsTotalWeeks(int weeks) {
    return '学期总周数 ($weeks 周)';
  }

  @override
  String settingsWeeksShort(int weeks) {
    return '$weeks周';
  }

  @override
  String get settingsSectionLanguage => '语言 / Language';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageZh => '简体中文';

  @override
  String get languageEn => 'English';

  @override
  String get settingsSectionTheme => '主题与配色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get settingsCourseColorScheme => '课程配色方案';

  @override
  String get settingsSwitchColorScheme => '切换课程配色方案';

  @override
  String get settingsLiquidGlass => '液态玻璃效果';

  @override
  String get settingsSectionBackground => '背景图片';

  @override
  String get settingsChooseBackground => '选择背景图片';

  @override
  String get settingsNotSet => '未设置';

  @override
  String get settingsBackgroundApply => '确定';

  @override
  String get settingsBackgroundSet => '已设置';

  @override
  String get settingsBackgroundFailed => '背景图片保存失败，请换一张再试';

  @override
  String settingsBackgroundOpacity(int percent) {
    return '背景不透明度 ($percent%)';
  }

  @override
  String get settingsSectionApp => '应用与更新';

  @override
  String get settingsInteractiveTour => '实操交互引导';

  @override
  String get settingsInteractiveTourSubtitle => '跟随高亮提示点击体验各项功能';

  @override
  String get settingsFeatureGuide => '图文功能导览';

  @override
  String get settingsFeatureGuideSubtitle => '浏览六大模块完整说明与操作技巧';

  @override
  String get settingsCheckUpdate => '检查更新';

  @override
  String settingsCurrentVersion(String version) {
    return '当前版本 v$version';
  }

  @override
  String get settingsChangelog => '更新日志';

  @override
  String settingsChangelogSubtitle(String version) {
    return '查看 v$version 更新内容';
  }

  @override
  String get settingsFeedback => '意见反馈';

  @override
  String get settingsFeedbackSubtitle => '提建议或反馈问题';

  @override
  String get settingsAbout => '关于应用';

  @override
  String get settingsAboutSubtitle => '开发者与开源仓库信息';

  @override
  String get settingsAvatarFromGallery => '从相册更换头像';

  @override
  String get settingsResetAvatar => '恢复默认头像';

  @override
  String get settingsAvatarResetDone => '已恢复默认头像';

  @override
  String get settingsAvatarTooLarge => '头像图片过大，请选择小于 2MB 的图片';

  @override
  String get settingsAvatarUpdated => '头像已更新';

  @override
  String settingsAvatarUploadFailed(String error) {
    return '上传头像失败: $error';
  }

  @override
  String get settingsLogoutConfirm => '确定退出当前账号并返回登录页面吗？';

  @override
  String get settingsLogoutClearCache => '同时清空本地缓存的课表、成绩与考试';

  @override
  String get settingsConfirmLogout => '确认退出';

  @override
  String get settingsCheckingUpdate => '正在检查最新版本...';

  @override
  String settingsUpToDateNoRelease(String version) {
    return '当前已是最新版本 (v$version)，仓库暂未发布新版本';
  }

  @override
  String settingsUpdateCheckFailed(String error) {
    return '检查更新失败：$error';
  }

  @override
  String settingsUpToDate(String version) {
    return '当前已是最新版本 (v$version)';
  }

  @override
  String get settingsFeedbackSent => '反馈已发送，感谢你的建议！';

  @override
  String get scoresTitle => '成绩与绩点';

  @override
  String get scoresPosterTooltip => '生成学期总结海报';

  @override
  String get scoresTabCourses => '课程成绩';

  @override
  String get scoresTabCet => '四六级';

  @override
  String get scoresTabTranscript => '第二成绩单';

  @override
  String get stNeedsLogin => '登录统一认证后即可查看第二成绩单';

  @override
  String get stNetworkError => '连接第二成绩单系统失败，请检查网络后重试';

  @override
  String get stOpenFailed => '第二成绩单暂时无法打开，请稍后重试';

  @override
  String stHttpError(int status) {
    return '第二成绩单系统暂时无法访问（$status）';
  }

  @override
  String get stPageChanged => '学校的页面格式有变化，暂时无法显示第二成绩单';

  @override
  String get stWebHint => '网页版请在浏览器中查看第二成绩单';

  @override
  String get stCredits => '素质发展学分';

  @override
  String get stLevelPass => '合格';

  @override
  String get stLevelGood => '良好';

  @override
  String get stLevelExcellent => '优秀';

  @override
  String stToNext(String credits, String level) {
    return '再得 $credits 学分可达到$level';
  }

  @override
  String get stTopReached => '已达到最高等级';

  @override
  String stTotalHours(String hours) {
    return '累计 $hours 学时';
  }

  @override
  String get stContests => '竞赛获奖';

  @override
  String get stLabour => '劳动实践';

  @override
  String get stExperiments => '创新性开放实验';

  @override
  String get stProjects => '综合创新实践';

  @override
  String stExperimentInfo(String projects, String hours) {
    return '$projects 个项目 · $hours 学时';
  }

  @override
  String stAverage(String score) {
    return '平均 $score';
  }

  @override
  String get stActivities => '学时清单';

  @override
  String get stNoActivities => '还没有认定的活动';

  @override
  String get stAllYears => '全部';

  @override
  String stHours(String hours) {
    return '$hours 学时';
  }

  @override
  String stYear(String year) {
    return '$year 年度';
  }

  @override
  String get stDownload => '下载第二成绩单（PDF）';

  @override
  String get stFileName => '第二成绩单.pdf';

  @override
  String get stNote => '学校说明：同一成果获多个奖励时，按最高奖励折算学分。';

  @override
  String scoresTabCetCount(int count) {
    return '四六级 ($count)';
  }

  @override
  String scoresListSummary(int count, String sort) {
    return '共 $count 门课程 · $sort';
  }

  @override
  String get scoresCetEmpty => '暂无四六级 / 等级考试成绩';

  @override
  String get scoresCetEmptyHint => '登录或刷新教务数据后将自动拉取';

  @override
  String get scoresOverall => '总学业表现';

  @override
  String scoresSemesterLabel(String semester) {
    return '$semester 学期';
  }

  @override
  String get scoresTagFiltered => '已筛选';

  @override
  String get scoresConversionTable => '换算表';

  @override
  String get scoresGpaOutOf4 => '绩点 (满4.00)';

  @override
  String get scoresWeightedAverage => '加权均分';

  @override
  String get scoresEarnedCredits => '已获学分';

  @override
  String scoresTotalOf(String total) {
    return '共$total';
  }

  @override
  String get scoresPassedCount => '通过门数';

  @override
  String scoresFailedCount(int count) {
    return '$count门未过';
  }

  @override
  String scoresLevelConversion(String standard) {
    return '等级折算：$standard';
  }

  @override
  String get scoresSearchHint => '搜索课程名、代码或成绩';

  @override
  String get scoresClearSearch => '清空搜索';

  @override
  String get scoresSortTooltip => '排序方式';

  @override
  String get scoresResetFilters => '重置筛选';

  @override
  String get scoresEmptyNoRecords => '暂无成绩记录';

  @override
  String get scoresEmptyNoMatch => '没有符合当前筛选条件的课程';

  @override
  String get scoresEmptyImportHint => '可在「设置 -> 教务同步与本地备份」中登录教务导入成绩';

  @override
  String get scoresEmptyAdjustHint => '可以尝试调整关键词、学期或课程属性筛选';

  @override
  String get scoresClearFilters => '清除筛选条件';

  @override
  String scoresAverageShort(String value) {
    return '均分 $value';
  }

  @override
  String scoresCreditsValue(String value) {
    return '$value学分';
  }

  @override
  String scoresCourseCountShort(int count) {
    return '$count门';
  }

  @override
  String scoresGpaValue(String value) {
    return '绩点 $value';
  }

  @override
  String get scoresGpaDash => '绩点 -';

  @override
  String get scoresNoGpa => '不计绩点';

  @override
  String get scoresGpaNone => '无绩点';

  @override
  String get scoresDeferred => '缓考';

  @override
  String get scoresCetTitle => '四六级与等级考试';

  @override
  String get scoresCet4Best => '四级最高';

  @override
  String get scoresCet6Best => '六级最高';

  @override
  String get scoresCetRecords => '考级记录';

  @override
  String scoresWritten(String score) {
    return '笔试 $score';
  }

  @override
  String scoresMachine(String score) {
    return '机试 $score';
  }

  @override
  String scoresTicket(String number) {
    return '准考证 $number';
  }

  @override
  String scoresCourseCode(String code) {
    return '课程号 $code';
  }

  @override
  String get scoresTwoLevelPass => '二级制通过';

  @override
  String get scoresDetailCredits => '学分';

  @override
  String scoresCreditsWithUnit(String value) {
    return '$value 学分';
  }

  @override
  String get scoresDetailEquivScore => '等级折合百分制';

  @override
  String scoresEquivScoreValue(String score, String standard) {
    return '$score 分（$standard）';
  }

  @override
  String get scoresDetailGpa => '课程绩点 (4.00)';

  @override
  String get scoresGpaFromJwc => '（教务原始绩点）';

  @override
  String get scoresGpaConverted => '（按南理工标准折算）';

  @override
  String get scoresGpaNotCounted => '不计入绩点（计入已获学分）';

  @override
  String get scoresDetailCreditPoints => '课程学分绩点';

  @override
  String scoresCreditPointsValue(String value) {
    return '$value（学分 × 绩点）';
  }

  @override
  String get scoresDetailAttribute => '课程属性';

  @override
  String get scoresDetailNature => '课程性质';

  @override
  String get scoresDetailExamType => '考试性质';

  @override
  String get scoresDetailStatus => '当前统计状态';

  @override
  String get scoresIncludeHint => '勾选的课程计入绩点和均分，学分按全部课程统计';

  @override
  String scoresIncludeSemantics(String name) {
    return '$name：计入绩点和均分';
  }

  @override
  String get scoresIncluded => '计入绩点和均分';

  @override
  String get scoresExcluded => '未勾选，不计入绩点和均分';

  @override
  String get scoresViewRules => '查看南理工换算标准';

  @override
  String get scoresRulesTitle => '南理工成绩等级与绩点换算';

  @override
  String get scoresRulesSource => '依据《南京理工大学本科学生管理规定（修订）》4.00 满绩点标准与各学院加权折算规范';

  @override
  String get scoresTableGrade => '等级';

  @override
  String get scoresTableRange => '百分制区间';

  @override
  String get scoresTableGpa => '4.0 绩点';

  @override
  String get scoresTableEquiv => '折合均分';

  @override
  String get scoresCalcNotes => '计算说明';

  @override
  String get scoresCalcNotesBody =>
      '• 勾选的课程计入绩点和加权均分，通识教育选修课默认不勾选；已获学分和通过门数按全部课程统计。\n• 4.00 绩点严格按南理工阶梯对照表计算（若教务系统成绩行自带绩点，则优先使用教务原始绩点）。\n• 等级成绩按十级制折算均分：优90、优-87、良+83、良80、良-76、中+73、中70、中-66、及格60。\n• 二级制成绩（通过 / 合格 / 免修）：正常计入「已获学分」与「通过门数」，不参与加权均分与绩点分母计算。\n• 「缓考」暂不计入挂科与统计；「不及格 / 未通过 / 缺考」按 0 绩点、0 分计入统计。\n• 重修或补考有多条成绩时，可取消勾选不想计入的那一次，请以学校官方口径为准。';

  @override
  String scoresPoints(String value) {
    return '$value 分';
  }

  @override
  String login46(Object p0) {
    return '解析失败: $p0';
  }

  @override
  String login45(Object p0) {
    return '已解析考试 $p0 场';
  }

  @override
  String login44(Object p0) {
    return '已解析四六级/等级成绩 $p0 条';
  }

  @override
  String login43(Object p0) {
    return '已解析成绩 $p0 条';
  }

  @override
  String login42(Object p0) {
    return '已解析课表 $p0 个时段';
  }

  @override
  String get login41 => '解析导入';

  @override
  String get login40 => '取消';

  @override
  String get login39 => '粘贴完整 HTML 源码...';

  @override
  String get login38 => '考试 (xsksap_list)';

  @override
  String get login37 => '四六级/等级成绩 (djkscj_list)';

  @override
  String get login36 => '成绩 (cjcx_list)';

  @override
  String get login35 => '课表 (xskb_list.do)';

  @override
  String get login34 => '粘贴教务页面 HTML';

  @override
  String get login33 => '导入';

  @override
  String get login32 => '取消';

  @override
  String get login31 => '导入抓包 Cookie';

  @override
  String get login30 => '清除 Cookie';

  @override
  String get login29 => '粘贴教务 HTML 联调';

  @override
  String get login28 => '导入抓包 Cookie';

  @override
  String get login27 => '联调辅助（Cookie / HTML 离线导入）';

  @override
  String get login26 => '可选反代地址（留空则直连学校服务）';

  @override
  String get login25 => '高级选项';

  @override
  String get login24 => '复用已有 Cookie 直接刷新';

  @override
  String get login23 => '免登录体验演示模式（全功能示例数据）';

  @override
  String get login22 => '已进入演示模式，可在“设置 → 退出演示模式”随时切换真实登录';

  @override
  String get login21 => '重新登录并同步';

  @override
  String get login20 => '登录并进入课表';

  @override
  String get loginDirectSignIn => '一键登录并同步';

  @override
  String get loginDirectResync => '一键重登并同步';

  @override
  String get loginRememberPassword => '记住密码';

  @override
  String get loginRememberPasswordHint => '使用本机硬件安全区加密保存，下次可直接一键登录';

  @override
  String get login19 => '正在验证并同步...';

  @override
  String get login18 => '考试';

  @override
  String get login17 => '成绩';

  @override
  String get login16 => '课表';

  @override
  String get login15 => '仅保存在本机硬件安全区，触发验证码时立即暂停并通知手动确认';

  @override
  String get login14 => '启用后台自动同步（Keystore 硬件加密）';

  @override
  String get login11 => '点击左侧图片可刷新验证码';

  @override
  String get login10 => '图形验证码';

  @override
  String get login9 => '获取验证码';

  @override
  String get login8 => '点击图片刷新验证码';

  @override
  String get login7 => '密码（仅本地 AES 加密提交至学校服务器）';

  @override
  String get login6 => '学号 (统一身份认证)';

  @override
  String get login5 => '研究生系统';

  @override
  String get login4 => '本科教务 (bkjw)';

  @override
  String get login3 => '请使用南京理工大学统一身份认证登录后同步课表';

  @override
  String get login2 => '欢迎使用 JJYY课表';

  @override
  String get login1 => '教务账号同步';

  @override
  String get login0 => 'JJYY课表 · 账号登录';

  @override
  String backup33(Object p0) {
    return '导出 ICS 失败: $p0';
  }

  @override
  String get backup32 => 'ICS 日历文件已保存';

  @override
  String get backup31 => '导出 ICS 日历';

  @override
  String backup30(Object p0) {
    return '恢复备份失败: $p0';
  }

  @override
  String backup29(Object p0) {
    return '导出备份失败: $p0';
  }

  @override
  String get backup28 => '备份文件已保存';

  @override
  String get backup27 => '导出 JJYY课表 备份';

  @override
  String get backup26 => '已从备份恢复所有数据';

  @override
  String backup25(Object p0) {
    return '导入失败: $p0';
  }

  @override
  String backup24(Object p0) {
    return '导入成功：共 $p0 个课程时段';
  }

  @override
  String get backup23 => '从本地备份还原';

  @override
  String get backup22 => '恢复备份';

  @override
  String get backup21 => '保存全部本地数据';

  @override
  String get backup20 => '导出备份';

  @override
  String get backup19 => 'ICS 含课程与考试';

  @override
  String get backup18 => '导出日历';

  @override
  String get backup17 => '教务 XLS / HTML';

  @override
  String get backup16 => '导入课表';

  @override
  String get backup15 => '数据管理与迁移';

  @override
  String get backup14 => '快速刷新';

  @override
  String get backup13 => '去登录';

  @override
  String get backup12 => '重新登录';

  @override
  String get backup11 => '失效';

  @override
  String get backup10 => '刷新失败';

  @override
  String get backup9 => '同步教务数据';

  @override
  String get backup8 => '考试';

  @override
  String get backup7 => '成绩';

  @override
  String get backup6 => '课程';

  @override
  String get backup5 => '南理工教务同步';

  @override
  String get backup4 => '演示模式下不可导入、恢复或上传备份，以免演示数据覆盖你的真实数据。登录真实账号或退出演示后即可使用。';

  @override
  String get backup3 => '教务同步与本地备份';

  @override
  String backup2(Object p0) {
    return '上次同步 $p0';
  }

  @override
  String get backup1 => '统一身份认证 · 课表 / 成绩 / 考试';

  @override
  String backup0(Object p0) {
    return '学号: $p0';
  }

  @override
  String get diag4 => '暂无诊断记录';

  @override
  String get startupErrorTitle => '应用没能启动';

  @override
  String get startupErrorBody => '课表等数据仍保存在本机。请重试；如果一直失败，请复制下面的信息发给开发者。';

  @override
  String get startupErrorRetry => '重试';

  @override
  String get startupErrorCopy => '复制错误信息';

  @override
  String get diag3 => '清空';

  @override
  String get diag2 => '已复制脱敏日志到剪贴板';

  @override
  String get diag1 => '复制全部日志';

  @override
  String get diag0 => '诊断日志（已脱敏）';

  @override
  String get customNameMissing => '请输入课程名称';

  @override
  String get customWeeksInvalid => '无法识别周次，请按示例填写';

  @override
  String get custom39 => '保存';

  @override
  String get custom38 => '取消';

  @override
  String custom37(Object p0, Object p1, Object p2) {
    return '第$p0节 ($p1-$p2)';
  }

  @override
  String custom36(Object p0, Object p1) {
    return '中午 ($p0-$p1)';
  }

  @override
  String get custom35 => '结束节';

  @override
  String custom34(Object p0, Object p1) {
    return '中午 ($p0-$p1)';
  }

  @override
  String custom33(Object p0, Object p1, Object p2) {
    return '第$p0节 ($p1-$p2)';
  }

  @override
  String get custom32 => '开始节';

  @override
  String get custom24 => '星期';

  @override
  String get custom23 => '课程编号（用于自动分类）';

  @override
  String get custom22 => '例如：1-16(周) 或 1-15单';

  @override
  String get custom21 => '上课周次';

  @override
  String get custom20 => '任课教师';

  @override
  String get custom19 => '上课教室';

  @override
  String get custom18 => '课程名称 *';

  @override
  String get custom17 => '编辑自定义课程';

  @override
  String get custom16 => '新增自定义课程';

  @override
  String custom14(Object p0, Object p1) {
    return '第$p0周 $p1';
  }

  @override
  String custom13(Object p0, Object p1, Object p2) {
    return '第$p0周 -> 第$p1周 $p2';
  }

  @override
  String get custom12 => '暂无停课或调课记录\n可在课表点击任意课程卡片发起调课';

  @override
  String get custom4 => '暂无自定义课程，点击右下角添加';

  @override
  String get custom3 => '添加课程';

  @override
  String get custom2 => '调课 / 停课记录';

  @override
  String get custom1 => '自定义课程';

  @override
  String get custom0 => '自定义课程与调课';

  @override
  String fullscr1(Object p0) {
    return '第 $p0 周全屏课表';
  }

  @override
  String get fullscr0 => '学期全屏课表';

  @override
  String get remind96 => '添加到桌面';

  @override
  String get remind95 => '再添加';

  @override
  String remind94(Object p0) {
    return '已在桌面添加 $p0 个';
  }

  @override
  String get remind93 => '打开电池优化设置';

  @override
  String get remind92 => '打开应用权限页';

  @override
  String get remind91 =>
      '• 系统通用：将「JJYY课表」设为“不限制/无限制”电池策略。\n• 小米澎湃/MIUI：应用信息 → 省电策略 → 无限制；开启自启动。\n• 华为鸿蒙/OPPO/vivo：电池/耗电管理 → 允许完全后台行为与关联启动。';

  @override
  String get remind90 => '系统后台运行优化指南';

  @override
  String get remind89 => '仅 Android 真机支持实况进度通知';

  @override
  String get remind88 => '已发送实况课程进度通知预览';

  @override
  String get remind87 => '立即展示一条实时课程进度条通知检验效果';

  @override
  String get remind86 => '发送实况课程进度预览';

  @override
  String get remind85 => '上课期间在状态栏与通知栏常驻显示当前课程进度与剩余时间（Android 7-15 自动兼容进度条样式）';

  @override
  String get remind84 => 'Android 16 实况课程进度通知';

  @override
  String get remind83 => '小米/OPPO/vivo/华为后台限制关闭说明与快捷入口';

  @override
  String get remind82 => '忽略电池优化与国产 ROM 保活指南';

  @override
  String get remind81 => '仅 Android 真机支持 WorkManager 调度';

  @override
  String get remind80 => '已触发后台同步任务，稍后下拉刷新状态即可查看结果';

  @override
  String get remind79 => '提交 WorkManager 一次性联网任务检验后台同步';

  @override
  String get remind78 => '立即触发一次后台同步任务';

  @override
  String get remind77 => '清除凭据';

  @override
  String get remind76 => '已清除 Keystore 中的后台凭据';

  @override
  String get remind75 => '在“教务同步”页面登录时勾选即可安全托管';

  @override
  String remind74(Object p0, Object p1) {
    return '最近后台同步：$p0 · $p1';
  }

  @override
  String get remind73 => '未保存后台重登密码（仅复用 Cookie）';

  @override
  String get remind72 => 'Keystore 硬件加密凭据已保存';

  @override
  String get remind71 => '调停课、换教室或周次变动时通知并写入变动记录';

  @override
  String get remind70 => '课表变动推送通知';

  @override
  String get remind69 => '教务系统新增考场与座位安排后立即提醒';

  @override
  String get remind68 => '新排考试推送通知';

  @override
  String get remind67 => '教务录入新课程成绩后立即推送高优先级提醒';

  @override
  String get remind66 => '新出成绩推送通知';

  @override
  String remind65(Object p0) {
    return '每$p0小时';
  }

  @override
  String get remind64 => '后台同步周期（联网时执行）';

  @override
  String get remind63 => '利用 WorkManager 后台静默同步；若触发验证码会立即暂停并推送通知，绝不死循环重试';

  @override
  String get remind62 => '演示模式下无法启用教务后台同步，请退出并使用真实学号登录';

  @override
  String get remind61 => '定时后台拉取成绩与考试';

  @override
  String get remind60 => '后台自动同步与新成绩/考试通知';

  @override
  String remind59(Object p0) {
    return '提前$p0分钟';
  }

  @override
  String remind58(Object p0) {
    return '开考前提醒（提前 $p0 分钟）';
  }

  @override
  String get remind57 => '提前核对证件、文具与考场';

  @override
  String get remind56 => '考前一天晚上 20:00 预提醒';

  @override
  String get remind55 => '推送考试时间、考场地点与座位号';

  @override
  String get remind54 => '开启考试提醒';

  @override
  String get remind53 => '考试倒计时提醒';

  @override
  String get remind52 => '勾选不想接收课前提醒的课程';

  @override
  String remind50(Object p0) {
    return '提前$p0分钟';
  }

  @override
  String remind49(Object p0) {
    return '提前提醒时间（当前：提前 $p0 分钟）';
  }

  @override
  String get remind48 => '自动跳过无课周次与手动停课周次';

  @override
  String get remind47 => '开启课前提醒';

  @override
  String get remind46 => '上课前本地提醒';

  @override
  String get remind45 => '发送失败，请先允许通知权限（仅支持 Android 端）';

  @override
  String get remind44 => '测试通知已发送，请查看系统通知栏';

  @override
  String get remind43 => '立即检验当前通知栏与点击跳转是否正常';

  @override
  String get remind42 => '发送测试提醒通知';

  @override
  String get remind41 => '去设置';

  @override
  String get remind40 => '查看';

  @override
  String get remind39 => '未授予时将自动降级为非精确省电调度';

  @override
  String get remind38 => '已授权准点闹钟调度';

  @override
  String get remind37 => '精确闹钟权限（准点触发）';

  @override
  String get remind36 => '去开启';

  @override
  String get remind35 => '未开启通知权限，点击授权';

  @override
  String get remind34 => '已允许发送上课与考试提醒';

  @override
  String get remind33 => '检查中...';

  @override
  String get remind32 => '系统通知权限';

  @override
  String get remind31 => '系统通知与闹钟权限';

  @override
  String get remind30 => '请在 Android 真机上添加桌面小组件';

  @override
  String get remind29 => '已刷新桌面小组件快照';

  @override
  String get remind28 => '同步最新课表、调课与近期考试倒计时';

  @override
  String get remind27 => '立即刷新全部桌面小组件';

  @override
  String get remind26 => '同步应用的深浅色模式与当前课表强调色';

  @override
  String get remind25 => '小组件跟随主题配色';

  @override
  String get remind24 => '开启“桌面快捷方式”权限与各品牌手机桌面入口指引';

  @override
  String get remind23 => '无法添加或找不到小组件？查看解决指南';

  @override
  String get remind22 => '找不到小组件？';

  @override
  String get remind21 => 'Android 桌面小组件';

  @override
  String get remind20 => '桌面小组件与上课提醒';

  @override
  String remind19(Object p0) {
    return '方法二：从$p0手动添加';
  }

  @override
  String get remind18 => '去开启“桌面快捷方式”权限';

  @override
  String get remind17 =>
      '在打开的权限管理页中，找到「桌面快捷方式 / 创建桌面快捷方式」并设为「始终允许」，返回后再次点击「添加到桌面」。';

  @override
  String get remind16 => '方法一：一键开启「桌面快捷方式」权限';

  @override
  String get remind14 => '桌面小组件添加指引';

  @override
  String get remind13 => '未弹出系统添加框？2 步解决';

  @override
  String get remind12 =>
      '1. 若应用内添加被系统拦截，请先点击下方按钮在应用权限中允许「桌面快捷方式」；\n2. 也可回到桌面双指捏合或长按空白处 → 选择「小组件 / 窗口小工具 / 安卓小组件」→ 搜索或下滑找到「JJYY课表」拖入桌面；\n3. 若提示桌面空间不足，请先切换到有空位的桌面页。';

  @override
  String get remind11 => '当前手机桌面';

  @override
  String get remind10 =>
      '1. 回到手机桌面双指捏合，点底部「窗口小工具」（部分机型需在「服务卡片」页最底部点「经典小工具 / 安卓小组件」）；\n2. 找到「JJYY课表」并选择样式添加。';

  @override
  String get remind9 => '华为鸿蒙 / 荣耀 MagicOS';

  @override
  String get remind8 =>
      '1. 回到手机桌面双指捏合，点击左上角「+」；\n2. 下滑到系统卡片底部的「其他 / 安卓小组件」；\n3. 找到「JJYY课表」并点击或拖到桌面。';

  @override
  String get remind7 => 'OPPO / 一加 / 真我 ColorOS';

  @override
  String get remind6 =>
      '1. 回到手机桌面双指捏合或长按空白处，打开「原子组件」；\n2. 一直滑到底部，进入「传统小组件 / 安卓小组件」；\n3. 找到「JJYY课表」并拖放至桌面。';

  @override
  String get remind5 =>
      '1. 回到手机桌面双指捏合，点击「添加小部件」；\n2. 右上角直接搜索「JJYY」，或滑到最底部点「支持小部件的应用 / 安卓小部件」；\n3. 找到「JJYY课表」并选择对应尺寸拖到桌面。';

  @override
  String get remind4 => '小米 HyperOS / MIUI';

  @override
  String remind3(Object p0) {
    return '已将「$p0」添加到桌面！';
  }

  @override
  String get remind2 => '查看帮助';

  @override
  String get remind1 => '暂未检测到小组件添加到桌面，可查看权限与手动添加指引';

  @override
  String remind0(Object p0) {
    return '已将「$p0」添加到桌面！';
  }

  @override
  String get onboard85 => 'CNB 极速更新';

  @override
  String get onboard84 => '10 套主题配色';

  @override
  String get onboard83 => '液态玻璃材质';

  @override
  String get onboard82 => '万年历校历 · 失物招领';

  @override
  String get onboard81 => '双校区地图';

  @override
  String get onboard80 => '实时空教室';

  @override
  String get onboard79 => '4×3 本周网格';

  @override
  String get onboard78 => '2×2 课程与考试迷你卡';

  @override
  String get onboard77 => '4×2 今日课程与考试';

  @override
  String get onboard76 => '四六级考级';

  @override
  String get onboard75 => '自选课程算绩点';

  @override
  String get onboard74 => '4.00 满绩换算';

  @override
  String get onboard73 => '左右滑动切页';

  @override
  String get onboard72 => '万年历 · 节气假期';

  @override
  String get onboard71 => '日 / 周 / 学期三视图';

  @override
  String get onboard70 => 'WebVPN 校外直连';

  @override
  String get onboard69 => '统一身份认证';

  @override
  String get onboard68 => '下一步';

  @override
  String get onboard67 => '开始使用';

  @override
  String get onboard66 => '完成查看';

  @override
  String get onboard65 => '上一页';

  @override
  String get onboard64 => '跳过';

  @override
  String get onboard63 => '关闭';

  @override
  String onboard62(Object p0, Object p1) {
    return '全功能导览 · $p0/$p1';
  }

  @override
  String get onboard61 =>
      '首次安装时会自动开始「实操交互引导」，之后可在「设置」里随时重新跟着高亮操作；本导览也在「设置 → 图文功能导览」。';

  @override
  String get onboard60 => '随时在「设置」里重温';

  @override
  String get onboard59 =>
      '优先从 CNB 国内源下载，并有多条 GitHub 镜像备用；自动选择匹配 CPU 架构的安装包，校验 SHA-256 后安装。';

  @override
  String get onboard58 => 'CNB 国内源更新';

  @override
  String get onboard57 => '可开关液态玻璃效果、跟随系统深浅色，有 10 套课程配色，还能自定义背景壁纸和头像。';

  @override
  String get onboard56 => '液态玻璃与 10 套课程配色';

  @override
  String get onboard55 => '按自己的喜好调整界面，新版本从国内源快速下载';

  @override
  String get onboard54 => '液态玻璃外观与快速更新';

  @override
  String get onboard53 => '第六步 · 个性与更新';

  @override
  String get onboard52 => '个性外观';

  @override
  String get onboard51 =>
      '校内网址与 WebVPN 地址互转，12 个常用系统直达，双校区紧急电话一键拨打；可以浏览和发布失物招领，余额卡能查宿舍电费。还能向学校各部门提问、看教务通知、搜索全校导师，以及查招聘会和宣讲会。';

  @override
  String get onboard50 => '校园服务、教务通知与导师信息';

  @override
  String get onboard49 => '生成分享口令（可隐藏课程名），导入多位好友后用热力图找出大家都有空的时间。';

  @override
  String get onboard48 => '好友共同空闲';

  @override
  String get onboard47 =>
      '双校区矢量地图可无损缩放并定位上课教室；校历是带农历、节气和假期的万年历；空教室可按大节筛选，点开教室能看整周课表。';

  @override
  String get onboard46 => '校区地图、万年历校历与空教室';

  @override
  String get onboard45 => '地图、空教室、好友约课、服务导航、万年历校历和失物招领，一页直达';

  @override
  String get onboard44 => '南理工专属校园工具箱';

  @override
  String get onboard43 => '第五步 · 实用服务';

  @override
  String get onboard42 => '校园工具';

  @override
  String get onboard41 =>
      '课前 10–30 分钟提醒（可按课程关闭，停课周自动跳过）；考前一天 20:00 预提醒，开考前再提醒考场座位；日程任务也可以到点提醒。';

  @override
  String get onboard40 => '课前与考前提醒';

  @override
  String get onboard39 =>
      '针对小米澎湃 OS / MIUI、vivo OriginOS、OPPO ColorOS 和鸿蒙，提供「桌面快捷方式」权限的跳转入口与手动设置说明。';

  @override
  String get onboard38 => '国产系统授权指引';

  @override
  String get onboard37 =>
      '今日课程与考试（4×2）、课程与考试迷你卡（2×2）、本周课表（4×3，可在桌面切周），跟随深浅色主题。';

  @override
  String get onboard36 => '3 款原生桌面小组件';

  @override
  String get onboard35 => '不打开 App 也能看到下节课，上课和考试前准时提醒';

  @override
  String get onboard34 => '桌面小组件与准点本地提醒';

  @override
  String get onboard33 => '第四步 · 桌面触达';

  @override
  String get onboard32 => '桌面提醒';

  @override
  String get onboard31 => '按学期汇总学分和绩点，可搜索、排序课程，查看单科明细；四六级与等级考试单独展示。';

  @override
  String get onboard30 => '按学期统计与四六级';

  @override
  String get onboard29 => '每门课前都有勾选框，勾选的才计入绩点和均分；通识选修课默认不勾选，学分仍按全部课程统计。';

  @override
  String get onboard28 => '自选计入课程';

  @override
  String get onboard27 =>
      '等级成绩按十级制（优 90 / 良 80）换算，「通过 / 合格 / 免修」不计入均分，也支持缓考标记。';

  @override
  String get onboard26 => '南理工 4.00 绩点规则';

  @override
  String get onboard25 => '按南理工 4.00 满绩口径计算，计入哪些课由你选';

  @override
  String get onboard24 => '成绩分析与绩点计算';

  @override
  String get onboard23 => '第三步 · 学业分析';

  @override
  String get onboard22 => '成绩绩点';

  @override
  String get onboard21 =>
      '点开课程可记下老师邮箱、复制群号、添加作业截止提醒；「日程与待办」把任务、考试和实验截止放在一起，写一句话就能添加。课表可导出成分享长图或 9:20 锁屏壁纸。';

  @override
  String get onboard20 => '课程备忘、作业 DDL 与导出';

  @override
  String get onboard19 => '可手动添课、切换同一时段的课程，也能针对某一周停课、调课或加课，节假日补课也好处理。';

  @override
  String get onboard18 => '自定义添课与单周调课';

  @override
  String get onboard17 =>
      '课表页「更多」菜单里的「按日期查看」和「功能 → 校历」都是万年历，可翻到 1901–2099 任意月份，显示农历、二十四节气、传统节日、法定放假与调休，有考试的日子会标出来；点学期内任意一天即可查看当天课表。';

  @override
  String get onboard16 => '万年历：农历、节气与假期';

  @override
  String get onboard15 =>
      '点顶栏按钮在日 / 周 / 学期课表间轮换，长按直接选择，点标题回到今天。成绩、功能等页面左右滑动即可切页；课表页的横滑用来翻周，需先长按再左右拖动才切页，底栏也可以滑动选择。';

  @override
  String get onboard14 => '三种视图与滑动切页';

  @override
  String get onboard13 => '日 / 周 / 学期三种视图，配合万年历和滑动切页，查课更顺手';

  @override
  String get onboard12 => '课表、万年历与调课';

  @override
  String get onboard11 => '第二步 · 核心课表';

  @override
  String get onboard10 => '多维课表';

  @override
  String get onboard9 => '可导出 / 恢复 JSON 全量备份，也能导出教务 .xls 课表，或导出 .ics 文件导入系统日历。';

  @override
  String get onboard8 => '本地备份与导出';

  @override
  String get onboard7 => '不用另装 VPN 客户端。连不上教务系统时会自动改走 WebVPN，也可以在“网络通道”里固定一条线路。';

  @override
  String get onboard6 => '校外自动走 WebVPN';

  @override
  String get onboard5 =>
      '用统一身份认证登录本科教务 (bkjw)，自动同步课表、成绩、四六级和考试安排，口令加密保存（研究生系统暂未支持）。';

  @override
  String get onboard4 => '本科教务一键同步';

  @override
  String get onboard3 => '登录一次就能同步整学期的教务数据，断网或在校外也能查看';

  @override
  String get onboard2 => '教务同步与校外直连';

  @override
  String get onboard1 => '第一步 · 一键同步';

  @override
  String get onboard0 => '同步登录';

  @override
  String remindBlockedHint(Object p0) {
    return '国产安卓系统默认会静默拦截应用内「$p0」请求。请先允许「桌面快捷方式」权限，或从手机桌面小组件抽屉添加。';
  }

  @override
  String remindAddKind(Object p0) {
    return '添加$p0';
  }

  @override
  String get remindMuteTitle => '单科免打扰';

  @override
  String remindMutedCount(Object p0) {
    return '（已静音 $p0 门）';
  }

  @override
  String get portal116 => '拨打电话';

  @override
  String get portal115 => '复制号码';

  @override
  String get portal110 => '未找到匹配的校内电话条目';

  @override
  String get portal106 => '搜索部门、急诊、保卫、水电、网络…';

  @override
  String get portal105 => '复制地址';

  @override
  String get portal104 => '收藏';

  @override
  String get portal103 => '暂无匹配的常用服务入口';

  @override
  String portal102(Object p0) {
    return '收藏 ($p0)';
  }

  @override
  String get portal101 => '全部';

  @override
  String get portal100 => '校园网直连原地址（校外可随时开启）';

  @override
  String get portal99 => '打开内网系统时自动转为 webvpn.njust.edu.cn';

  @override
  String get portal98 => '校外 WebVPN 直连模式';

  @override
  String get portal97 => '请输入有效域名或 IPv4 地址';

  @override
  String get portal96 => '浏览器打开';

  @override
  String get portal95 => '复制链接';

  @override
  String get portal94 => '转换后网址';

  @override
  String get portal93 => '输入校内域名或IP（如 bkjw.njust.edu.cn / 202.119.81.66）';

  @override
  String get portal92 => '校内网址 ↔ WebVPN 双向转换器';

  @override
  String get portal91 => '双校区电话黄页';

  @override
  String get portal90 => '系统直达 & WebVPN';

  @override
  String get portal89 => '服务导航黄页';

  @override
  String portal87(Object p0) {
    return '当前环境无法直接打开，已复制：$p0';
  }

  @override
  String portal86(Object p0) {
    return '未能唤起系统应用打开，已复制：$p0';
  }

  @override
  String portal85(Object p0, Object p1) {
    return '已复制$p0：$p1';
  }

  @override
  String get portal82 => '江阴学院排课、考试与教学运行咨询';

  @override
  String get portal80 => '江阴校区教学教务办';

  @override
  String get portal79 => '江阴校区总机、值班与后勤保修协调';

  @override
  String get portal77 => '江阴校区总值班 / 后勤事务办';

  @override
  String get portal75 => '江阴临港校区一站式综合事务办理';

  @override
  String get portal73 => '江阴校区师生服务大厅';

  @override
  String get portal72 => '校内其他部门与学院办公号码转查';

  @override
  String get portal70 => '南京校区查号台';

  @override
  String get portal69 => '宿舍电费补贴与水电账单咨询';

  @override
  String get portal67 => '后勤水电收费查询';

  @override
  String get portal66 => '宿舍供水、电路跳闸及设施维修';

  @override
  String get portal64 => '后勤水电故障报修';

  @override
  String get portal63 => '统一身份认证、VPN 及线上流程协助';

  @override
  String get portal61 => '智慧理工综合服务咨询';

  @override
  String get portal60 => '实体卡补办、门禁权限与圈存异常';

  @override
  String get portal58 => '校园一卡通服务';

  @override
  String get portal57 => '寝室网口故障、认证账号异常排查';

  @override
  String get portal55 => '校园网充值与故障报修';

  @override
  String get portal54 => '心理咨询预约与心理健康支持';

  @override
  String get portal52 => '心理健康教育中心预约';

  @override
  String get portal51 => '数据库使用、查收查引与文献传递';

  @override
  String get portal49 => '图书馆信息咨询';

  @override
  String get portal48 => '开闭馆时间、借阅权限与馆藏事务';

  @override
  String get portal46 => '图书馆总服务台 / 办公室';

  @override
  String get portal45 => '选课、成绩单、学籍与考试安排咨询';

  @override
  String get portal43 => '教务处综合咨询';

  @override
  String get portal42 => '校级应急值班与综合协调';

  @override
  String get portal40 => '学校总值班室';

  @override
  String get portal39 => '日常门诊咨询与转诊流程咨询';

  @override
  String get portal37 => '校医院总值班 / 门诊';

  @override
  String get portal35 => '夜间急诊与突发伤病处理';

  @override
  String get portal33 => '校医院急诊室';

  @override
  String get portal31 => '校园治安求助、突发事件处置与交通协助';

  @override
  String get portal29 => '保卫处 24小时校园报警';

  @override
  String get portal28 => '就医指引、体检通知与公费医疗说明';

  @override
  String get portal27 => '校医院健康服务';

  @override
  String get portal26 => '江阴临港校区新闻公告与校园信息';

  @override
  String get portal25 => '江阴校区官网';

  @override
  String get portal24 => '综合测评、资助评优与学工系统';

  @override
  String get portal23 => '奥蓝学生管理';

  @override
  String get portal22 => '@njust.edu.cn 校内师生电子邮箱';

  @override
  String get portal21 => '南理工官方邮箱';

  @override
  String get portal20 => '校园正版 Office / MATLAB / WPS 激活';

  @override
  String get portal19 => '正版软件管理中心';

  @override
  String get portal18 => '学费、住宿费缴纳与科研报销查询';

  @override
  String get portal17 => '财务综合缴费平台';

  @override
  String get portal16 => '套餐办理、设备下线与校园网账号管理';

  @override
  String get portal15 => '校园网自助计费';

  @override
  String get portal14 => '选课通知、重修安排与考试教务公告';

  @override
  String get portal13 => '教务处通知官网';

  @override
  String get portal12 => '馆藏书目、电子资源与座位预约入口';

  @override
  String get portal11 => '图书馆馆藏检索';

  @override
  String get portal10 => '研究生培养计划、选课与成绩管理';

  @override
  String get portal9 => '研究生教育系统';

  @override
  String get portal8 => '强智教务选课、成绩、培养方案与评教';

  @override
  String get portal7 => '本科生教务系统';

  @override
  String get portal6 => '请假、成绩证明、失物招领与综合办事';

  @override
  String get portal5 => '智慧理工服务大厅';

  @override
  String get portal4 => '已生成校外免客户端 WebVPN 链接';

  @override
  String get portal3 => '已从 WebVPN 还原校内原址';

  @override
  String get peer60 => '导入对比';

  @override
  String get peer59 => '取消';

  @override
  String get peer58 => '从剪贴板粘贴';

  @override
  String get peer57 => '在此粘贴 JJYY-PEER-v2:... 或 v1 口令';

  @override
  String get peer56 => '支持直接粘贴整段带 JJYY-PEER-v2: 或 v1: 的分享口令，或使用右上角扫码图标识别好友二维码。';

  @override
  String get peer55 => '导入好友课表口令';

  @override
  String peer54(Object p0) {
    return '复制口令 ($p0字)';
  }

  @override
  String get peer53 => '保存二维码';

  @override
  String get peer52 => '隐藏课程名称与教室，二维码更简洁易扫';

  @override
  String get peer51 => '仅分享忙闲时段（极简二维码）';

  @override
  String get peer50 => '我的显示昵称';

  @override
  String get peer48 => '采用 JJYY-PEER-v2 紧凑压缩编码，面对面扫码或微信发图即可导入共同空闲对比。';

  @override
  String get peer47 => '生成我的课表二维码与口令';

  @override
  String get peer46 => '满';

  @override
  String get peer45 => '全空';

  @override
  String get peer44 => '空';

  @override
  String get peer43 => '午';

  @override
  String get peer42 => '节';

  @override
  String get peer41 => '请至少勾选「我」或导入一位好友的课表口令';

  @override
  String get peer40 => '推荐全员空闲大节（点格子查详情 · 点胶囊查空教室）：';

  @override
  String peer39(Object p0) {
    return '第$p0周暂无全员空闲整大节（点下方格子查详情）';
  }

  @override
  String get peer38 => '回本周';

  @override
  String get peer37 => '本周';

  @override
  String peer36(Object p0) {
    return '第 $p0 周';
  }

  @override
  String get peer35 => '导入好友';

  @override
  String peer34(Object p0) {
    return '$p0 · 隐私';
  }

  @override
  String peer33(Object p0) {
    return '我 ($p0)';
  }

  @override
  String get peer32 => '可导入 1~6 位好友口令';

  @override
  String peer31(Object p0) {
    return '对比成员 ($p0人已参与)';
  }

  @override
  String get peer30 => '粘贴口令导入';

  @override
  String get peer29 => '扫码导入好友二维码';

  @override
  String get peer28 => '生成课表二维码与口令';

  @override
  String get peer27 => '好友空闲对比';

  @override
  String get peer26 => '查询该时段可用空教室';

  @override
  String get peer25 => '已排课程';

  @override
  String get peer24 => '有课（对方开启了隐私隐藏）';

  @override
  String get peer23 => '本节全员无课，可直接约课自习！';

  @override
  String peer22(Object p0, Object p1) {
    return '有课成员 ($p0/$p1)';
  }

  @override
  String get peer21 => '该节次暂无空闲成员';

  @override
  String peer20(Object p0, Object p1) {
    return '空闲成员 ($p0/$p1)';
  }

  @override
  String peer19(Object p0, Object p1, Object p2, Object p3, Object p4) {
    return '第$p0周 · $p1 $p2 ($p3-$p4)';
  }

  @override
  String peer18(Object p0) {
    return '第$p0节';
  }

  @override
  String get peer17 => '中午第14节';

  @override
  String peer16(Object p0) {
    return '二维码解析失败：$p0';
  }

  @override
  String peer15(Object p0, Object p1) {
    return '已导入 $p0（$p1 个时段）';
  }

  @override
  String get peer14 => '覆盖更新';

  @override
  String get peer13 => '取消';

  @override
  String peer12(Object p0) {
    return '列表中已存在好友「$p0」，是否覆盖更新其课表？';
  }

  @override
  String get peer11 => '发现同名好友课表';

  @override
  String get peer10 => '已复制分享口令，直接发给好友即可导入';

  @override
  String get peer9 => '我';

  @override
  String peer8(Object p0) {
    return '同学($p0)';
  }

  @override
  String get peer7 => '当前暂无课表数据，请先同步或导入课表';

  @override
  String get emptyRoomUnknown => '状态未知';

  @override
  String get emptyRoom41 => '未查该时段';

  @override
  String get emptyRoom40 => '空闲';

  @override
  String get emptyRoom37 => '节';

  @override
  String get emptyRoom35 => '部分空闲';

  @override
  String get emptyRoom34 => '空闲';

  @override
  String emptyRoom33(Object p0) {
    return '$p0座';
  }

  @override
  String get emptyRoom32 => '前往登录教务';

  @override
  String get emptyRoom31 => '需登录教务会话后实时查询全校空教室';

  @override
  String get emptyRoom30 => '当前筛选条件下暂无符合的教室';

  @override
  String get emptyRoom29 => '选择校区、周次与星期后点击「查询」';

  @override
  String get emptyRoom28 => '重试';

  @override
  String emptyRoom27(Object p0, Object p1) {
    return '匹配 $p0 / $p1 间';
  }

  @override
  String get emptyRoom26 => '仅看空闲教室';

  @override
  String get emptyRoom25 => '查询';

  @override
  String get emptyRoom24 => '筛选教室号（如 A301 / 格物）';

  @override
  String get emptyRoom23 => '有空闲时段';

  @override
  String get emptyRoom22 => '星期';

  @override
  String emptyRoom21(Object p0) {
    return '第 $p0 周';
  }

  @override
  String get emptyRoom20 => '周次';

  @override
  String get emptyRoom19 => '明天';

  @override
  String get emptyRoom18 => '今天';

  @override
  String get emptyRoom17 => '现在';

  @override
  String get emptyRoom16 => '快捷';

  @override
  String get emptyRoom15 => '全部教学楼';

  @override
  String get emptyRoom14 => '教学楼';

  @override
  String get emptyRoom13 => '校区';

  @override
  String get emptyRoom12 => '刷新教室列表';

  @override
  String get emptyRoom11 => '空教室查询';

  @override
  String emptyRoom10(Object p0) {
    return '查询空教室失败: $p0';
  }

  @override
  String emptyRoom8(Object p0) {
    return '切换校区获取教学楼失败: $p0';
  }

  @override
  String emptyRoom7(Object p0) {
    return '加载校区与教学楼信息失败: $p0';
  }

  @override
  String schoolCal43(Object p0) {
    return '$p0 场考试';
  }

  @override
  String get schoolCal42 => '本周';

  @override
  String schoolCal41(Object p0) {
    return '第 $p0 周';
  }

  @override
  String schoolCal40(Object p0, Object p1, Object p2) {
    return '[考试] $p0 · $p1 ($p2)';
  }

  @override
  String get schoolCal39 => '当日暂无课程或考试安排';

  @override
  String schoolCal38(Object p0) {
    return '校历备注：$p0';
  }

  @override
  String schoolCal37(Object p0) {
    return '农历 $p0';
  }

  @override
  String schoolCal36(Object p0, Object p1) {
    return '$p0 节课 · $p1 场考';
  }

  @override
  String get schoolCal34 => '今天';

  @override
  String get schoolCal33 => '班';

  @override
  String get schoolCal32 => '休';

  @override
  String get schoolCal31 => '考试';

  @override
  String get schoolCal30 => '有课';

  @override
  String get schoolCal29 => '周';

  @override
  String get schoolCal28 => '下个月';

  @override
  String schoolCal27(Object p0, Object p1) {
    return '$p0年 $p1月';
  }

  @override
  String get schoolCal26 => '上个月';

  @override
  String get schoolCal25 => '学期周历';

  @override
  String get schoolCal24 => '月历视图';

  @override
  String get schoolCal23 => '切换教务校历学期';

  @override
  String schoolCal22(Object p0) {
    return '还剩 $p0 周';
  }

  @override
  String schoolCal21(Object p0, Object p1) {
    return '学期进度 $p0 / $p1 周';
  }

  @override
  String schoolCal20(Object p0, Object p1, Object p2) {
    return '今天 $p0 周$p1 · 开学第一周周一 $p2';
  }

  @override
  String get schoolCal19 => '已同步教务';

  @override
  String schoolCal18(Object p0, Object p1) {
    return '$p0 · 第 $p1 周';
  }

  @override
  String get schoolCal17 => '同步教务校历';

  @override
  String get schoolCal16 => '回到今天';

  @override
  String get schoolCal15 => '校历查询';

  @override
  String get schoolCal14 => '当前学期';

  @override
  String get schoolCal13 => '去登录';

  @override
  String get schoolCal12 => '请先登录统一身份认证后同步教务校历';

  @override
  String schoolCal11(Object p0) {
    return '校历同步失败: $p0';
  }

  @override
  String get schoolCal10 => '去登录';

  @override
  String schoolCal9(Object p0) {
    return '已刷新教学周历（$p0 周）';
  }

  @override
  String get schoolCal8 => '应用开学日期';

  @override
  String get portalCampusAll => '全部';

  @override
  String get portalNanjing => '南京校区';

  @override
  String get portalJiangyin => '江阴校区';

  @override
  String get portalBadge24h => '24h紧急';

  @override
  String get portalBadgeEr => '急诊';

  @override
  String get portalBadgeJiangyin => '江阴';

  @override
  String get portalCatAcademic => '教务学业';

  @override
  String get portalCatLife => '生活财务';

  @override
  String get portalCatResearch => '图书科研';

  @override
  String get portalLinkLabel => '链接';

  @override
  String get peerClassmate => '同学';

  @override
  String peerCompareCode(Object p0) {
    return '$p0 · JJYY课表对比码';
  }

  @override
  String get peerQrOverflowHint => '课程信息过多超出二维码容量，请开启下方“仅分享忙闲时段”或点击“复制口令”发送';

  @override
  String emptyRoomNameWithSeats(Object p0, Object p1) {
    return '$p0 ($p1座)';
  }

  @override
  String schoolCalSynced(Object p0, Object p1) {
    return '已同步 $p0 校历（开学周一 $p1）';
  }

  @override
  String schoolCalDayInSemester(Object p0, Object p1, Object p2) {
    return '$p0 周$p1 · 第 $p2 周';
  }

  @override
  String schoolCalDayOutside(Object p0, Object p1) {
    return '$p0 周$p1 · 非本学期教学周';
  }

  @override
  String get campusMap31 => '放大';

  @override
  String get campusMap30 => '复位';

  @override
  String get campusMap29 => '缩小';

  @override
  String get campusMap28 => '大字标注';

  @override
  String get campusMap27 => '标准字号';

  @override
  String get campusMap26 => '查空教室';

  @override
  String get campusMap25 => '居中放大';

  @override
  String campusMap24(Object p0) {
    return '本学期在此上课：$p0';
  }

  @override
  String get campusMap23 => '关闭详情';

  @override
  String campusMap22(Object p0) {
    return '简称：$p0';
  }

  @override
  String campusMap21(Object p0) {
    return '常见简称: $p0';
  }

  @override
  String campusMap20(Object p0) {
    return '未找到匹配「$p0」的建筑或地标';
  }

  @override
  String get campusMap19 => '正在加载校园矢量地图…';

  @override
  String campusMap18(Object p0) {
    return '$p0 · 双指或双击放大细节';
  }

  @override
  String campusMap17(Object p0) {
    return '我的教室 ($p0)';
  }

  @override
  String get campusMap16 => '全部';

  @override
  String get campusMap15 => '搜索教学楼/简称/食堂/校门（如 四工、图书馆、格物）';

  @override
  String get campusMap14 => '江阴校区';

  @override
  String get campusMap13 => '南京校区';

  @override
  String get campusMap12 => '重置视图';

  @override
  String get campusMap11 => '保存原图到相册';

  @override
  String get campusMap10 => '导出高清矢量 PNG';

  @override
  String get campusMap9 => '切换矢量 GIS 地图';

  @override
  String get campusMap8 => '查看原版导览图';

  @override
  String get campusMap7 => '校园地图';

  @override
  String campusMap6(Object p0) {
    return '保存地图失败: $p0';
  }

  @override
  String get campusMap5 => '无法编码高清 PNG 图像';

  @override
  String get campusMap4 => '矢量画布尚未完成渲染';

  @override
  String get campusMap3 => '江阴临港校区 · 原版导览图';

  @override
  String get campusMap2 => '江阴校区';

  @override
  String get campusMap1 => '孝陵卫校区 · 2023年版原版导览图';

  @override
  String get campusMap0 => '南京校区';

  @override
  String lostFound27(Object p0) {
    return '复制联系方式 ($p0)';
  }

  @override
  String get lostFound26 => '已复制联系方式到剪贴板';

  @override
  String get lostFound25 => '联系方式';

  @override
  String get lostFound24 => '联系人';

  @override
  String get lostFound23 => '卡号/学号';

  @override
  String get lostFound22 => '证件姓名';

  @override
  String get lostFound21 => '发现/丢失地';

  @override
  String get lostFound20 => '领取地点';

  @override
  String get lostFound19 => '物品描述';

  @override
  String lostFound18(Object p0) {
    return '发布时间：$p0';
  }

  @override
  String get lostFound17 => '关闭';

  @override
  String get lostFound16 => '保存到相册';

  @override
  String lostFound15(Object p0, Object p1) {
    return '共 $p0 条$p1信息 · 数据来自智慧理工失物招领';
  }

  @override
  String lostFound14(Object p0, Object p1) {
    return '加载更多（已显示 $p0 / $p1）';
  }

  @override
  String lostFound13(Object p0) {
    return '暂无匹配的$p0信息';
  }

  @override
  String get lostFound12 => '打开官方页面';

  @override
  String get lostFound11 => '重试';

  @override
  String get lostFound10 => '前往登录统一身份认证';

  @override
  String get lostFound9 => '需登录统一身份认证后查看智慧理工失物招领';

  @override
  String get lostFound8 => '搜索';

  @override
  String get lostFound7 => '搜索关键词（如 一卡通 / 耳机 / 水杯）';

  @override
  String get lostFound6 => '失物（寻物）';

  @override
  String get lostFound5 => '招领（捡到）';

  @override
  String get lostFound4 => '刷新';

  @override
  String get lostFound3 => '网页发布 / 查看原站';

  @override
  String get lostFound2 => '失物招领';

  @override
  String lostFound1(Object p0) {
    return '加载失物招领失败: $p0';
  }

  @override
  String lostFound0(Object p0) {
    return '拉取失物招领失败: $p0';
  }

  @override
  String get library25 => '保存';

  @override
  String get library24 => '取消';

  @override
  String get library23 => '应还日期';

  @override
  String get library22 => '馆藏地 / 备注（可选）';

  @override
  String get library21 => '书名';

  @override
  String get library20 => '手动记录借阅';

  @override
  String get library19 => '已还书 / 移除';

  @override
  String get library17 => '暂无正在追踪的借阅图书，可点击顶部“同步我的图书馆”或右下角“登记到期图书”。';

  @override
  String get library16 => '网页版续借';

  @override
  String get library15 => '同步我的图书馆';

  @override
  String get library14 => '借阅到期通知（自动提前 3 天与前 1 天上午 9:00 提醒）';

  @override
  String get library13 => '查看馆藏详情';

  @override
  String library12(Object p0) {
    return '索书号 $p0';
  }

  @override
  String get library11 => '检索';

  @override
  String get library10 => '搜索馆藏图书（支持书名 / 关键词）';

  @override
  String get library9 => '借阅与到期';

  @override
  String library8(Object p0) {
    return '借阅与到期 ($p0)';
  }

  @override
  String get library7 => '馆藏书目检索';

  @override
  String get library6 => '登记到期图书';

  @override
  String get library5 => '打开汇文图书馆网页版';

  @override
  String get library4 => '南理工图书馆 OPAC';

  @override
  String library3(Object p0) {
    return '已同步 $p0 本在借图书，已自动调度到期前 3 天 / 1 天通知';
  }

  @override
  String library2(Object p0) {
    return '检索失败：$p0';
  }

  @override
  String get library1 => '未找到匹配馆藏书目（校园网直连或开启 WebVPN 可检索完整库）';

  @override
  String get library0 => '请输入书名、作者或关键词';

  @override
  String get semReport23 => '南京理工大学 · NJUST';

  @override
  String semReport22(Object p0) {
    return '南京理工大学 · $p0';
  }

  @override
  String semReport21(Object p0, Object p1) {
    return '$p0 $p1门';
  }

  @override
  String get semReport19 => '课程分布与学业成果';

  @override
  String semReport18(Object p0, Object p1) {
    return '$p0 ($p1次)';
  }

  @override
  String get semReport17 => '本学期暂无教室统计';

  @override
  String get semReport16 => '高频打卡教学楼';

  @override
  String semReport15(Object p0) {
    return '全学期共 $p0 节次';
  }

  @override
  String get semReport14 => '最忙的一天';

  @override
  String get semReport13 => '暂无晚课记录';

  @override
  String semReport12(Object p0) {
    return '第 $p0 节披星而归';
  }

  @override
  String get semReport11 => '最晚下课';

  @override
  String get semReport10 => '08:00 准点开课';

  @override
  String semReport9(Object p0) {
    return '$p0 次';
  }

  @override
  String get semReport8 => '早八奔赴';

  @override
  String semReport7(Object p0, Object p1) {
    return '$p0 门课程 · $p1 小时';
  }

  @override
  String semReport6(Object p0) {
    return '$p0 次';
  }

  @override
  String get semReport5 => '总上课次数';

  @override
  String get semReport4 => '这一学期，\n你在课堂留下的时光';

  @override
  String get semReport3 => 'JJYY课表 · 学期足迹';

  @override
  String get semReport2 => '保存高清 9:16 分享长图';

  @override
  String get semReport1 => '切换渐变主题';

  @override
  String get semReport0 => '学期总结报告海报';

  @override
  String teacherQ22(Object p0) {
    return '周$p0';
  }

  @override
  String get teacherQ21 => '节次';

  @override
  String get teacherQ20 => '加入本地旁听课表';

  @override
  String teacherQ19(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
  ) {
    return '周$p0 第$p1-$p2节$p3$p4$p5';
  }

  @override
  String teacherQ18(Object p0, Object p1) {
    return '共查到 $p0 条排课（$p1）';
  }

  @override
  String get teacherQ17 => '选课前快速了解任课教师排课规律与全校开课时间，支持一键加入自定义旁听课表。';

  @override
  String get teacherQ16 => '查询';

  @override
  String get teacherQ15 => '切换周课表视图';

  @override
  String get teacherQ14 => '切换列表视图';

  @override
  String get teacherQ13 => '教师 / 全校课表查询';

  @override
  String teacherQ12(Object p0) {
    return '已将「$p0」加入本地旁听课表';
  }

  @override
  String teacherQ10(Object p0) {
    return '查询失败：$p0';
  }

  @override
  String teacherQ9(Object p0) {
    return '教务会话未登录或已过期：$p0';
  }

  @override
  String get teacherQ8 => '未查询到相关排课，请检查关键词或确认当前已登录教务系统';

  @override
  String get teacherQ7 => '请输入关键词后再查询';

  @override
  String get teacherQModeTeacher => '按教师查课表';

  @override
  String get teacherQModeCourse => '按课程查开课';

  @override
  String get teacherQHintTeacher => '输入教师姓名，如：张伟';

  @override
  String get teacherQHintCourse => '输入课程名称，如：操作系统';

  @override
  String get teacherQDemo => '演示模式下无法查询全校课表，请退出演示并登录教务账号后使用';

  @override
  String teacherQNoTeacher(Object p0) {
    return '教务系统中没有姓名包含「$p0」的教师';
  }

  @override
  String teacherQPickTeacher(Object p0) {
    return '找到 $p0 位匹配的教师，请选择：';
  }

  @override
  String libraryDueDate(Object p0) {
    return '应还日期：$p0';
  }

  @override
  String libraryRenewed(Object p0) {
    return ' · 已续借$p0次';
  }

  @override
  String semReportGpaSemester(Object p0) {
    return '本学期 GPA $p0';
  }

  @override
  String semReportGpaCumulative(Object p0) {
    return '累计 GPA $p0';
  }

  @override
  String get teacherQAuditNoteTeacher => '来自全校教师查询旁听';

  @override
  String get teacherQAuditNoteCourse => '来自全校课程查询旁听';

  @override
  String get courseDetailSheet69 => '添加';

  @override
  String get courseDetailSheet68 => '取消';

  @override
  String get courseDetailSheet67 => '选择日期';

  @override
  String get courseDetailSheet66 => '修改日期';

  @override
  String get courseDetailSheet65 => '截止日期：未设置';

  @override
  String courseDetailSheet64(Object p0) {
    return '截止日期：$p0';
  }

  @override
  String get courseDetailSheet63 => '例如：提交第三章课后作业 / 实验二报告';

  @override
  String get courseDetailSheet62 => '任务名称';

  @override
  String courseDetailSheet61(Object p0) {
    return '新增作业 / DDL：$p0';
  }

  @override
  String get courseDetailSheet60 => '保存';

  @override
  String get courseDetailSheet59 => '取消';

  @override
  String get courseDetailSheet58 => '例如：平时30%+期末70%，实验需交纸质报告';

  @override
  String get courseDetailSheet57 => '课堂要求 / 考核方式备忘';

  @override
  String get courseDetailSheet56 => '例如：teacher@njust.edu.cn';

  @override
  String get courseDetailSheet55 => '教师邮箱 / 办公室';

  @override
  String get courseDetailSheet54 => '可选，方便一键复制';

  @override
  String get courseDetailSheet53 => '课程 QQ/微信群号';

  @override
  String courseDetailSheet52(Object p0) {
    return '课程备注：$p0';
  }

  @override
  String get courseDetailSheet51 => '手动调课';

  @override
  String get courseDetailSheet50 => '确认调课';

  @override
  String get courseDetailSheet49 => '取消';

  @override
  String get courseDetailSheet48 => '新教室（可选）';

  @override
  String courseDetailSheet47(Object p0) {
    return '第$p0节';
  }

  @override
  String get courseDetailSheet46 => '中午 (第14节)';

  @override
  String get courseDetailSheet45 => '结束节';

  @override
  String get courseDetailSheet44 => '中午 (第14节)';

  @override
  String courseDetailSheet43(Object p0) {
    return '第$p0节';
  }

  @override
  String get courseDetailSheet42 => '开始节';

  @override
  String get courseDetailSheet34 => '星期';

  @override
  String courseDetailSheet33(Object p0) {
    return '第$p0周';
  }

  @override
  String get courseDetailSheet32 => '目标周次';

  @override
  String courseDetailSheet31(Object p0) {
    return '将第$p0周课程调整到：';
  }

  @override
  String courseDetailSheet30(Object p0) {
    return '调课：$p0';
  }

  @override
  String get courseDetailSheet29 => '新增作业 / DDL';

  @override
  String courseDetailSheet28(Object p0) {
    return '$p0 截止';
  }

  @override
  String courseDetailSheet27(Object p0) {
    return '教师联系：$p0';
  }

  @override
  String get courseDetailSheet26 => '复制';

  @override
  String courseDetailSheet25(Object p0) {
    return '已复制课程群号：$p0';
  }

  @override
  String courseDetailSheet24(Object p0) {
    return '课程群：$p0';
  }

  @override
  String get courseDetailSheet23 => '编辑备注';

  @override
  String get courseDetailSheet22 => '添备注';

  @override
  String get courseDetailSheet21 => '课堂备忘与作业 DDL';

  @override
  String get courseDetailSheet20 => '编辑';

  @override
  String get courseDetailSheet19 => '单周调课';

  @override
  String get courseDetailSheet18 => '单周停课';

  @override
  String courseDetailSheet17(Object p0) {
    return '第$p0周停课';
  }

  @override
  String get courseDetailSheet16 => '默认';

  @override
  String get courseDetailSheet15 => '卡片专属配色';

  @override
  String courseDetailSheet14(Object p0) {
    return '备注: $p0';
  }

  @override
  String courseDetailSheet13(Object p0) {
    return '分组: $p0';
  }

  @override
  String courseDetailSheet12(Object p0) {
    return '学分: $p0';
  }

  @override
  String courseDetailSheet11(Object p0) {
    return '课程编号: $p0';
  }

  @override
  String courseDetailSheet10(Object p0) {
    return '教师: $p0';
  }

  @override
  String courseDetailSheet9(Object p0) {
    return '教室: $p0';
  }

  @override
  String courseDetailSheet8(Object p0) {
    return '周次: $p0';
  }

  @override
  String courseDetailSheet7(Object p0, Object p1, Object p2) {
    return '$p0 $p1 ($p2 北京时间)';
  }

  @override
  String get interactiveFeatureTour35 => '跳过引导';

  @override
  String interactiveFeatureTour34(Object p0, Object p1) {
    return '实操引导 $p0/$p1';
  }

  @override
  String get interactiveFeatureTour33 => '跳过此步';

  @override
  String get interactiveFeatureTour32 => '下一步';

  @override
  String get interactiveFeatureTour31 => '完成引导';

  @override
  String get interactiveFeatureTour30 => '可以继续点击试试，或点右侧下一步';

  @override
  String get interactiveFeatureTour29 => '点进去看看，返回即完成引导 →';

  @override
  String get interactiveFeatureTour28 =>
      '进入后可添加 3 款桌面小组件并设置课前 / 考前提醒；设置页下方还能开启液态玻璃，或随时重温本引导。';

  @override
  String get interactiveFeatureTour27 => '桌面小组件与上课提醒';

  @override
  String get interactiveFeatureTour26 => '点击高亮的「设置」→';

  @override
  String get interactiveFeatureTour25 =>
      '点击底部「设置」，在这里配置桌面小组件、上课提醒、液态玻璃、配色、壁纸和版本更新。';

  @override
  String get interactiveFeatureTour24 => '进入设置与外观中心';

  @override
  String get interactiveFeatureTour23 => '点开「校园地图」→';

  @override
  String get interactiveFeatureTour22 =>
      '地图、校历、空教室、教学评价、图书馆等校园工具都在这一页，也可以用顶部的搜索框直接查找，长按卡片还能调整顺序。先打开「校园地图」试试，返回后自动进入下一步。';

  @override
  String get interactiveFeatureTour21 => '体验校园工具';

  @override
  String get interactiveFeatureTour20 => '点击高亮的「功能」→';

  @override
  String get interactiveFeatureTour19 =>
      '点击底部「功能」，这里有考试安排、空教室、校区地图、校历、失物招领、好友空闲对比和服务导航。';

  @override
  String get interactiveFeatureTour18 => '打开南理工校园工具箱';

  @override
  String get interactiveFeatureTour14 => '点开高亮的考试卡片 →';

  @override
  String get interactiveFeatureTour13 =>
      '功能页顶部会显示最近一场考试的倒计时、时间和考场座位，点开可看全部。里面的「新增考试」可手动添加随堂测验或考级日程，同样会收到考前提醒，也会标在万年历上。';

  @override
  String get interactiveFeatureTour12 => '查看考试倒计时';

  @override
  String get interactiveFeatureTour11 => '点一下筛选按钮 →';

  @override
  String get interactiveFeatureTour10 =>
      '高亮按钮可按学期筛选。成绩按学期收起，点标题展开；课程前的勾选框决定是否计入绩点和均分。';

  @override
  String get interactiveFeatureTour9 => '按学期查看成绩';

  @override
  String get interactiveFeatureTour8 => '点击高亮的「成绩」→';

  @override
  String get interactiveFeatureTour7 =>
      '点击底部「成绩」进入成绩页。以后也可以直接左右滑动切换页面；课表页的横滑用来翻周，要先长按再左右拖动才会切页。';

  @override
  String get interactiveFeatureTour6 => '进入成绩与绩点';

  @override
  String get interactiveFeatureTour5 => '点开菜单看看 →';

  @override
  String get interactiveFeatureTour4 =>
      '右上角「更多」菜单里有按日期查看、自定义添课、单周停课 / 调课 / 加课、全屏课表、教务同步，以及课表图片和锁屏壁纸导出。';

  @override
  String get interactiveFeatureTour3 => '调课、全屏与锁屏壁纸';

  @override
  String get interactiveFeatureTour2 => '多点几次，看看视图变化 →';

  @override
  String get interactiveFeatureTour1 =>
      '点击高亮按钮在「日 / 周 / 学期」课表间轮换，长按可直接选择。右上角「更多」菜单里的「按日期查看」会打开万年历，带农历、节气、节假日和考试标记，点学期内任意一天即可跳到当天课表。';

  @override
  String get interactiveFeatureTour0 => '切换日 / 周 / 学期课表';

  @override
  String get webdavBackupCard25 => '删除远端文件';

  @override
  String get webdavBackupCard24 => '从此备份恢复';

  @override
  String get webdavBackupCard23 => '云端备份记录（点击可恢复）';

  @override
  String get webdavBackupCard22 => '上传云备份';

  @override
  String get webdavBackupCard21 => '测试与刷新列表';

  @override
  String get webdavBackupCard20 => '应用密码（Android Keystore 加密存储）';

  @override
  String get webdavBackupCard19 => '远端目录';

  @override
  String get webdavBackupCard18 => '账号 / 邮箱';

  @override
  String get webdavBackupCard17 => 'WebDAV 服务器地址';

  @override
  String get webdavBackupCard16 => '坚果云需在安全选项生成第三方应用密码';

  @override
  String get webdavBackupCard15 => '填入坚果云预设';

  @override
  String get webdavBackupCard14 => '换手机不丢课表、笔记与调课记录';

  @override
  String webdavBackupCard13(Object p0, Object p1) {
    return '已配置 $p0 · 目录 $p1';
  }

  @override
  String get webdavBackupCard12 => 'WebDAV 云端备份（坚果云 / Nextcloud）';

  @override
  String webdavBackupCard11(Object p0) {
    return '已删除云端备份 $p0';
  }

  @override
  String webdavBackupCard10(Object p0) {
    return '已从云端恢复 $p0';
  }

  @override
  String webdavBackupCard9(Object p0) {
    return '正在下载并恢复 $p0...';
  }

  @override
  String get webdavBackupCard8 => '确认恢复';

  @override
  String get webdavBackupCard7 => '取消';

  @override
  String webdavBackupCard6(Object p0) {
    return '将使用云端文件 $p0 覆盖本地课表、成绩、考试、设置与笔记，是否继续？';
  }

  @override
  String get webdavBackupCard5 => '确认从云端恢复备份';

  @override
  String webdavBackupCard4(Object p0) {
    return '云端备份成功：$p0';
  }

  @override
  String get webdavBackupCard3 => '正在打包并上传备份到 WebDAV...';

  @override
  String webdavBackupCard2(Object p0) {
    return '连接成功，云端共有 $p0 个 .jjyybackup 备份';
  }

  @override
  String get webdavBackupCard1 => '正在连接 WebDAV 服务器...';

  @override
  String get webdavBackupCard0 => '请先填写 WebDAV 地址、账号和第三方应用密码';

  @override
  String get appAboutDialog24 => '在浏览器打开';

  @override
  String get appAboutDialog23 => '复制地址';

  @override
  String get appAboutDialog22 => '关闭';

  @override
  String get appAboutDialog21 => 'GitHub 仓库地址';

  @override
  String get appAboutDialog20 => 'GitHub 仓库地址';

  @override
  String get appAboutDialog19 => 'GitHub 开源仓库';

  @override
  String get appAboutDialog18 => 'CNB 仓库地址';

  @override
  String get appAboutDialog17 => 'CNB 仓库地址';

  @override
  String get appAboutDialog16 => 'CNB 国内仓库';

  @override
  String get appAboutDialog15 => '代码与发布仓库';

  @override
  String get appAboutDialog14 => '邮箱';

  @override
  String get appAboutDialog13 => '发送邮件';

  @override
  String get appAboutDialog12 => '邮箱';

  @override
  String get appAboutDialog11 => '复制邮箱';

  @override
  String get appAboutDialog10 => '邮箱';

  @override
  String get appAboutDialog9 => '单位';

  @override
  String get appAboutDialog8 => '开发者';

  @override
  String get appAboutDialog7 => '开发者';

  @override
  String get appAboutDialog6 => '南京理工大学课表与校园学业助手';

  @override
  String get appAboutDialog5 => 'JJYY课表';

  @override
  String appAboutDialog4(Object p0, Object p1) {
    return '已复制$p0：$p1';
  }

  @override
  String get appAboutDialog3 => '南京理工大学';

  @override
  String get appAboutDialog2 => '计算机科学与工程学院';

  @override
  String get appAboutDialog0 => '关于';

  @override
  String get perpetualCalendarSheet22 => '查看当天课表';

  @override
  String get perpetualCalendarSheet21 => '今天';

  @override
  String perpetualCalendarSheet20(Object p0) {
    return '农历 $p0';
  }

  @override
  String get perpetualCalendarSheet18 => '下个月';

  @override
  String perpetualCalendarSheet17(Object p0, Object p1) {
    return '$p0年 $p1月';
  }

  @override
  String get perpetualCalendarSheet16 => '上个月';

  @override
  String perpetualCalendarSheet15(Object p0) {
    return '$p0 场考试';
  }

  @override
  String perpetualCalendarSheet14(Object p0) {
    return '节气 · $p0';
  }

  @override
  String perpetualCalendarSheet13(Object p0) {
    return '$p0 调休上班';
  }

  @override
  String perpetualCalendarSheet12(Object p0) {
    return '$p0 放假';
  }

  @override
  String get perpetualCalendarSheet11 => '跳转';

  @override
  String get perpetualCalendarSheet10 => '取消';

  @override
  String get perpetualCalendarSheet9 => '月';

  @override
  String get perpetualCalendarSheet8 => '年';

  @override
  String get perpetualCalendarSheet7 => '跳转到年月';

  @override
  String get updateDialog16 => '前往下载';

  @override
  String get updateDialog15 => '立即更新';

  @override
  String get updateDialog14 => '重试下载';

  @override
  String get updateDialog13 => '立即安装';

  @override
  String get updateDialog12 => '去授权安装';

  @override
  String get updateDialog11 => '浏览器打开';

  @override
  String get updateDialog10 => '稍后再说';

  @override
  String get updateDialog9 => '忽略此版本';

  @override
  String get updateDialog8 => '取消下载';

  @override
  String get updateDialog7 => '安装包已下载完毕，系统安装器正在打开。如未自动弹出，可点击「立即安装」。';

  @override
  String get updateDialog6 =>
      '安装包已下载就绪。请点击下方「去授权安装」，开启「允许安装来自此来源的应用」后返回，再点「立即安装」。';

  @override
  String updateDialog5(Object p0) {
    return '正在下载 $p0...';
  }

  @override
  String updateDialog4(Object p0, Object p1, Object p2) {
    return '正在下载 $p0 / $p1 ($p2%)';
  }

  @override
  String get updateDialog3 => '修复已知问题并优化使用体验。';

  @override
  String get updateDialog2 => '发现新版本';

  @override
  String updateDialog1(Object p0) {
    return '拉起安装器失败: $p0';
  }

  @override
  String get updateDialog0 => '未知大小';

  @override
  String perpetualDayInSemester(Object p0, Object p1, Object p2) {
    return '$p0 $p1 · 第 $p2 周';
  }

  @override
  String perpetualDayOutside(Object p0, Object p1) {
    return '$p0 $p1 · 不在本学期';
  }

  @override
  String creditCoursesPassed(Object p0) {
    return '$p0 门已通过';
  }

  @override
  String creditCoursesPassedInProgress(Object p0, Object p1) {
    return '$p0 门已通过 · $p1 门在修';
  }

  @override
  String schedulePoster21(Object p0) {
    return '共 $p0 个时段';
  }

  @override
  String get schedulePoster20 => 'JJYY课表 · 南京理工大学';

  @override
  String schedulePoster19(Object p0) {
    return '周$p0';
  }

  @override
  String schedulePoster18(Object p0, Object p1) {
    return '第 $p0 周课表$p1';
  }

  @override
  String get schedulePoster10 => '深色壁纸';

  @override
  String get schedulePoster9 => '显示周末';

  @override
  String get schedulePoster8 => '显示教室';

  @override
  String get schedulePoster7 => '保存到相册';

  @override
  String get schedulePoster6 => '导出中...';

  @override
  String get schedulePoster5 => '导出课表图片 / 壁纸';

  @override
  String schedulePoster4(Object p0) {
    return '导出图片失败: $p0';
  }

  @override
  String get schedulePoster3 => '生成 PNG 图片数据失败';

  @override
  String get schedulePoster2 => '无法捕获课表画布';

  @override
  String get feedback13 => '发送反馈';

  @override
  String get feedback12 => '正在发送...';

  @override
  String get feedback11 => '复制内容';

  @override
  String get feedback10 => '已复制反馈内容到剪贴板';

  @override
  String get feedback9 => '复制';

  @override
  String get feedback8 => '已复制仓库地址到剪贴板';

  @override
  String get feedback7 => '复制仓库地址';

  @override
  String get feedback6 => '项目开源仓库 (CNB)';

  @override
  String feedback5(Object p0) {
    return '自动附带版本号（$p0）与设备平台，不会上传账号密码或个人隐私';
  }

  @override
  String get feedback4 => 'QQ / 微信 / 邮箱，方便开发者回复你';

  @override
  String get feedback3 => '联系方式（选填）';

  @override
  String get feedback2 => '请描述你遇到的问题或功能建议（至少 4 个字）';

  @override
  String get feedback1 => '意见将直接推送给开发者，感谢帮助改进 JJYY课表';

  @override
  String get feedback0 => '意见反馈';

  @override
  String get examEditor13 => '保存';

  @override
  String get examEditor11 => '取消';

  @override
  String get examEditor10 => '备注';

  @override
  String examEditor9(Object p0) {
    return '结束 $p0';
  }

  @override
  String examEditor8(Object p0) {
    return '开始 $p0';
  }

  @override
  String get examEditor7 => '考试日期';

  @override
  String get examEditor6 => '考试类型';

  @override
  String get examEditor5 => '座位号';

  @override
  String get examEditor4 => '考场/地点';

  @override
  String get examEditor3 => '科目名称 *';

  @override
  String get examEditor2 => '编辑考试';

  @override
  String get examEditor1 => '新增自定义考试';

  @override
  String scheduleGrid11(Object p0) {
    return '[考试] $p0';
  }

  @override
  String scheduleGrid10(Object p0) {
    return '[非本周] $p0';
  }

  @override
  String scheduleCourseSemantics(
    Object weekday,
    Object start,
    Object end,
    Object name,
  ) {
    return '$weekday 第$start–$end节：$name';
  }

  @override
  String scheduleCourseSemanticsRoom(Object room) {
    return '，教室 $room';
  }

  @override
  String scheduleCourseSemanticsMore(Object count) {
    return '，另有 $count 门重叠课程';
  }

  @override
  String get scheduleCourseSemanticsInactive => '（非本周）';

  @override
  String scheduleExamSemantics(Object name, Object time) {
    return '考试：$name，$time';
  }

  @override
  String get scheduleTitleTodayHint => '点按回到今天';

  @override
  String scheduleGrid9(Object p0) {
    return '周$p0';
  }

  @override
  String scheduleGrid8(Object p0) {
    return '$p0月';
  }

  @override
  String get scheduleGrid7 => '全学期';

  @override
  String get campusBalance13 => '暂无数据';

  @override
  String get campusBalance12 => '查询中…';

  @override
  String get campusBalance11 => '重新登录';

  @override
  String campusBalance10(Object p0) {
    return '刷新失败：$p0';
  }

  @override
  String get campusBalance9 => '登录已失效，请重新登录';

  @override
  String get campusBalance8 => '去重新登录';

  @override
  String get campusBalance7 => '刷新余额';

  @override
  String get campusBalance6 => '校园网余额';

  @override
  String get campusBalance5 => '一卡通余额';

  @override
  String get campusBalance4 => '登录后查看';

  @override
  String get campusBalance3 => '网络异常，点击刷新重试';

  @override
  String get campusBalance2 => '登录已失效，重新登录后可查看';

  @override
  String get academicUpdates10 => 'M月d日 HH:mm';

  @override
  String get academicUpdates9 => '查看成绩';

  @override
  String get academicUpdates8 => '查看考试';

  @override
  String get academicUpdates7 => '查看考试';

  @override
  String get academicUpdates6 => '知道了';

  @override
  String academicUpdates5(Object p0) {
    return '课表另有 $p0 项变动，可在课表页「更多 → 课表与教务变动记录」查看。';
  }

  @override
  String academicUpdates4(Object p0) {
    return '还有 $p0 场';
  }

  @override
  String academicUpdates3(Object p0) {
    return '新考试 $p0 场';
  }

  @override
  String academicUpdates2(Object p0) {
    return '还有 $p0 门';
  }

  @override
  String academicUpdates1(Object p0) {
    return '新成绩 $p0 门';
  }

  @override
  String get academicUpdates0 => '教务有新动态';

  @override
  String get syncDiff12 => '新排考试';

  @override
  String syncDiff11(Object p0, Object p1) {
    return '$p0 ($p1学分)';
  }

  @override
  String get syncDiff10 => '新出成绩';

  @override
  String syncDiff9(Object p0) {
    return '学期 $p0';
  }

  @override
  String get syncDiff8 => '手动同步';

  @override
  String get syncDiff7 => '后台自动同步';

  @override
  String get syncDiff6 => '下次同步发现课程增删、换教室、改周次或新成绩时，将自动在此汇总提醒。';

  @override
  String get syncDiff5 => '暂无课表或成绩变动记录';

  @override
  String get syncDiff4 => '清空';

  @override
  String syncDiff3(Object p0) {
    return '最近保留 $p0 条变动记录';
  }

  @override
  String get syncDiff2 => '每次同步自动对比新增、删除、换教室与调周次';

  @override
  String get syncDiff1 => '课表与教务变动记录';

  @override
  String get syncDiff0 => '检测到教务更新';

  @override
  String examDetail5(Object p0) {
    return '备注: $p0';
  }

  @override
  String examDetail4(Object p0) {
    return '课程编号: $p0';
  }

  @override
  String examDetail3(Object p0) {
    return '校区: $p0';
  }

  @override
  String examDetail2(Object p0) {
    return '座位号: $p0';
  }

  @override
  String examDetail1(Object p0) {
    return '考场: $p0';
  }

  @override
  String examDetail0(Object p0) {
    return '时间: $p0';
  }

  @override
  String get whatsNew1 => '知道了';

  @override
  String whatsNew0(Object p0) {
    return '已更新至 v$p0';
  }

  @override
  String vectorMap0(Object p0, Object p1) {
    return '$p0 · $p1课';
  }

  @override
  String get dayCell2 => '考';

  @override
  String get dayCell1 => '班';

  @override
  String get dayCell0 => '休';

  @override
  String weekSelector1(Object p0) {
    return '第$p0周';
  }

  @override
  String weekSelector0(Object p0) {
    return '第$p0周·本周';
  }

  @override
  String get posterModeShareCard => '标准分享图';

  @override
  String get posterModeWallpaper => '锁屏壁纸 (9:20)';

  @override
  String gridExamSeat(Object p0) {
    return '$p0座';
  }

  @override
  String get scoreFilterAll => '全部';

  @override
  String get scoreFilterRequired => '必修';

  @override
  String get scoreFilterElective => '选修';

  @override
  String get scoreFilterFailed => '未通过';

  @override
  String get scoreSortDefault => '默认顺序';

  @override
  String get scoreSortScoreDesc => '成绩从高到低';

  @override
  String get scoreSortScoreAsc => '成绩从低到高';

  @override
  String get scoreSortCreditDesc => '学分从高到低';

  @override
  String get scoreSortDefaultShort => '默认';

  @override
  String get scoreSortScoreDescShort => '高分优先';

  @override
  String get scoreSortScoreAscShort => '低分优先';

  @override
  String get scoreSortCreditDescShort => '学分优先';

  @override
  String get scheduleModeDay => '当日课程';

  @override
  String get scheduleModeWeek => '周课表';

  @override
  String get scheduleModeSemester => '学期课表';

  @override
  String get loginVmCookieImported => '已导入会话 Cookie，可直接点击同步按钮测试教务拉取';

  @override
  String get loginPasswordNotVerified =>
      '已登录，但这次没有向统一身份认证提交密码，未保存密码。请退出后重新登录再勾选保存';

  @override
  String get loginVmDemoMode => '已进入免登录演示模式（仅内存展示，不会覆盖本地数据）';

  @override
  String get loginVmCookieCleared => '已清除本地会话 Cookie';

  @override
  String get loginVmGraduateUnsupported =>
      '研究生系统 (yjs.njust.edu.cn) 适配将在后续完善，当前请使用本科生教务登录。';

  @override
  String get loginVmConnecting => '正在连接统一身份认证...';

  @override
  String get loginVmLoginSynced => '登录并同步成功';

  @override
  String loginVmSyncFailed(Object p0) {
    return '同步失败: $p0';
  }

  @override
  String get loginVmReusingSession => '正在复用现有会话拉取数据...';

  @override
  String get loginVmSessionSynced => '会话同步完成';

  @override
  String get loginVmAutoRefreshed => '自动刷新完成';

  @override
  String get loginVmFetchingSchedule => '正在拉取个人课表...';

  @override
  String get loginVmPrintExportTag => '·打印导出';

  @override
  String loginVmScheduleFetchFailed(Object p0) {
    return '课表抓取失败: $p0';
  }

  @override
  String get loginVmFetchingScores => '正在拉取成绩单...';

  @override
  String loginVmScoresFetchFailed(Object p0) {
    return '成绩抓取失败: $p0';
  }

  @override
  String get loginVmFetchingCet => '正在拉取四六级与等级考试成绩...';

  @override
  String get loginVmCetNotSynced => '四六级成绩暂未同步';

  @override
  String get loginVmJxzlNotSynced => '教学周历暂未更新';

  @override
  String get loginVmFetchingExams => '正在拉取考试安排...';

  @override
  String loginVmExamsNotSynced(Object p0) {
    return '考试安排暂未同步: $p0';
  }

  @override
  String get loginVmSeparator => '；';

  @override
  String loginVmCetPart(Object p0) {
    return '，四六级/考级 $p0 条';
  }

  @override
  String loginVmSyncSummary(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
  ) {
    return '$p0（课表 $p1 门$p2，成绩 $p3 条$p4）$p5';
  }

  @override
  String get diffKindAdded => '新增课程';

  @override
  String get diffKindRemoved => '删除课程';

  @override
  String get diffKindRoom => '更换教室';

  @override
  String get diffKindWeeks => '调整周次';

  @override
  String get diffKindSlot => '调时段 / 教师';

  @override
  String get diffTagAdded => '新增';

  @override
  String get diffTagRemoved => '删除';

  @override
  String get diffTagRoom => '换教室';

  @override
  String get diffTagWeeks => '改周次';

  @override
  String get diffTagSlot => '调时段';

  @override
  String diffSlotSingle(Object p0, Object p1) {
    return '$p0 第$p1节';
  }

  @override
  String diffSlotRange(Object p0, Object p1, Object p2) {
    return '$p0 第$p1-$p2节';
  }

  @override
  String diffRemovedDetail(Object p0) {
    return '原 $p0';
  }

  @override
  String get diffTbd => '待定';

  @override
  String get diffUnspecified => '未注明';

  @override
  String diffRoomChange(Object p0, Object p1) {
    return '教室：$p0 → $p1';
  }

  @override
  String diffWeeksChange(Object p0, Object p1) {
    return '周次：$p0 → $p1';
  }

  @override
  String diffTimeChange(Object p0, Object p1) {
    return '时间：$p0 → $p1';
  }

  @override
  String diffTeacherChange(Object p0, Object p1) {
    return '教师：$p0 → $p1';
  }

  @override
  String diffSummarySchedule(Object p0) {
    return '课表变动 $p0 项';
  }

  @override
  String diffSummaryScores(Object p0) {
    return '新成绩 $p0 门';
  }

  @override
  String diffSummaryExams(Object p0) {
    return '新排考 $p0 场';
  }

  @override
  String get diffSummaryNone => '暂无变动';

  @override
  String get examCountdownOngoing => '进行中';

  @override
  String get examCountdownFinished => '已结束';

  @override
  String get examCountdownTbd => '待定';

  @override
  String get examCountdownToday => '今天';

  @override
  String get examCountdownTomorrow => '明天';

  @override
  String examCountdownDays(Object p0) {
    return '$p0 天后';
  }

  @override
  String get examRoomTbd => '考场待定';

  @override
  String examRoomSeat(Object p0, Object p1) {
    return '$p0 · $p1座';
  }

  @override
  String loanOverdue(Object p0) {
    return '已逾期 $p0 天';
  }

  @override
  String get loanDueToday => '今天到期';

  @override
  String get loanDueTomorrow => '明天到期';

  @override
  String loanDaysLeft(Object p0) {
    return '剩 $p0 天';
  }

  @override
  String get rowHeightCompact => '紧凑';

  @override
  String get rowHeightStandard => '标准';

  @override
  String get rowHeightComfortable => '宽松';

  @override
  String get accountUndergraduate => '本科生教务 (bkjw)';

  @override
  String get accountGraduate => '研究生系统';

  @override
  String get cetBadgeCet4Oral => 'CET-4口';

  @override
  String get cetBadgeCet6Oral => 'CET-6口';

  @override
  String get cetBadgeOther => '考级';

  @override
  String get cetPassed425 => '已通过 (≥425)';

  @override
  String get cetFailed425 => '未通过 (<425)';

  @override
  String get cetPassed => '合格';

  @override
  String get cetFailed => '未通过';

  @override
  String get lostFoundTypeFound => '招领';

  @override
  String get lostFoundTypeLost => '失物';

  @override
  String get contactPhone => '手机';

  @override
  String get contactWechat => '微信';

  @override
  String get contactEmail => '邮箱';

  @override
  String get adjustCancel => '停课';

  @override
  String get adjustMove => '调课';

  @override
  String get adjustAdd => '补课';

  @override
  String get bigSection1 => '第一大节';

  @override
  String get bigSection2 => '第二大节';

  @override
  String get bigSection3 => '第三大节';

  @override
  String get bigSection4 => '第四大节';

  @override
  String get bigSection5 => '第五大节';

  @override
  String get breakNoon => '中午';

  @override
  String get breakEvening => '晚休';

  @override
  String sectionNoon(Object p0) {
    return '中午 第$p0节';
  }

  @override
  String sectionSingle(Object p0) {
    return '第$p0节';
  }

  @override
  String sectionRange(Object p0, Object p1) {
    return '第$p0-$p1节';
  }

  @override
  String get colorSetPearFresh => '梨香清新';

  @override
  String get colorSetPearFreshDesc => '柔和通透的校园浅色系';

  @override
  String get colorSetMorandi => '莫兰迪灰调';

  @override
  String get colorSetMorandiDesc => '低饱和度护眼学术风';

  @override
  String get colorSetVivid => '活力多彩';

  @override
  String get colorSetVividDesc => '高对比明快课程区分';

  @override
  String get colorSetOceanInk => '墨蓝清雅';

  @override
  String get colorSetOceanInkDesc => '青蓝紫冷色调组合';

  @override
  String get colorSetSakuraMist => '樱花粉雾';

  @override
  String get colorSetSakuraMistDesc => '柔和樱粉与丁香淡彩';

  @override
  String get colorSetSunsetAmber => '日落琥珀';

  @override
  String get colorSetSunsetAmberDesc => '暖阳橘金与焦糖暖调';

  @override
  String get colorSetMintSea => '薄荷海盐';

  @override
  String get colorSetMintSeaDesc => '冰蓝海盐与薄荷清凉系';

  @override
  String get colorSetWisteriaDusk => '紫藤暮色';

  @override
  String get colorSetWisteriaDuskDesc => '浪漫紫藤与蓝莓雾紫';

  @override
  String get colorSetMatchaForest => '抹茶松林';

  @override
  String get colorSetMatchaForestDesc => '森林绿意与抹茶青苔';

  @override
  String get colorSetLatteCream => '燕麦拿铁';

  @override
  String get colorSetLatteCreamDesc => '温和奶茶与复古纸张风';

  @override
  String get categoryMajor => '专业课';

  @override
  String get categoryMathScience => '数理基础';

  @override
  String get categoryLab => '实验实践';

  @override
  String get categoryForeignLanguage => '外语';

  @override
  String get categoryPolitics => '思政';

  @override
  String get categoryGeneral => '通识素质';

  @override
  String get categoryPe => '体育';

  @override
  String get remindRoomTbd => '教室待定';

  @override
  String remindCourseTitle(Object p0) {
    return '即将上课：$p0';
  }

  @override
  String remindCourseBody(Object p0, Object p1, Object p2, Object p3) {
    return '$p0分钟后 ($p1-$p2) · $p3';
  }

  @override
  String remindExamEveTitle(Object p0) {
    return '明日考试提醒：$p0';
  }

  @override
  String remindExamEveBody(Object p0, Object p1) {
    return '明天 $p0 · $p1';
  }

  @override
  String remindExamSoonTitle(Object p0) {
    return '即将开考：$p0';
  }

  @override
  String remindExamSoonBody(Object p0, Object p1, Object p2) {
    return '$p0分钟后 ($p1) · $p2';
  }

  @override
  String remindLoanTomorrow(Object p0) {
    return '图书明天到期：$p0';
  }

  @override
  String remindLoanThreeDays(Object p0) {
    return '图书即将到期（剩3天）：$p0';
  }

  @override
  String get remindLoanBody => '记得及时在南理工图书馆续借或归还';

  @override
  String get bgNotLoggedIn => '尚未登录教务系统，跳过本次后台同步';

  @override
  String get bgCaptchaTitle => '后台同步需要图形验证码';

  @override
  String get bgCaptchaBody => '统一身份认证触发验证码检查，已自动暂停后台重试，请点击进入应用手动登录一次。';

  @override
  String get bgCaptchaSummary => '触发图形验证码，已暂停并通知用户手动校验';

  @override
  String get bgSessionExpiredTitle => '教务会话已过期';

  @override
  String bgSessionExpiredBody(Object p0) {
    return '后台刷新失败：$p0，请打开应用重新登录。';
  }

  @override
  String bgSessionInvalidSummary(Object p0) {
    return '会话失效：$p0';
  }

  @override
  String bgNetworkError(Object p0) {
    return '网络或解析异常：$p0';
  }

  @override
  String bgSyncSummary(Object p0, Object p1, Object p2, Object p3, Object p4) {
    return '完成同步：成绩 $p0 条(新$p1)，考试 $p2 场(新$p3)，课表变动 $p4 项';
  }

  @override
  String get bgNameSeparator => '、';

  @override
  String bgScoresMore(Object p0) {
    return ' 等 $p0 门';
  }

  @override
  String bgNewScoresTitle(Object p0) {
    return '教务发布新成绩 ($p0门)';
  }

  @override
  String bgNewScoresBody(Object p0, Object p1) {
    return '$p0$p1 已出分，点击进入应用查看详情';
  }

  @override
  String bgExamsMore(Object p0) {
    return ' 等 $p0 场';
  }

  @override
  String bgNewExamsTitle(Object p0) {
    return '新增考试安排 ($p0场)';
  }

  @override
  String bgNewExamsBody(Object p0, Object p1) {
    return '$p0$p1 已排考，点击查看考场与座位';
  }

  @override
  String bgDiffTitle(Object p0) {
    return '检测到课表变动 ($p0项)';
  }

  @override
  String bgDiffBody(Object p0, Object p1) {
    return '$p0：$p1';
  }

  @override
  String bgEntryError(Object p0) {
    return '后台入口异常：$p0';
  }

  @override
  String get widgetKindTodayTitle => '今日课程与考试 (4×2)';

  @override
  String get widgetKindTodaySubtitle => '展示当日课程与考试时间地点及近期考试预告';

  @override
  String get widgetKindNextTitle => '课程与考试迷你卡 (2×2)';

  @override
  String get widgetKindNextSubtitle => '紧凑显示当前或下一节课程与考试倒计时';

  @override
  String get widgetKindWeekTitle => '本周课表概览 (4×3)';

  @override
  String get widgetKindWeekSubtitle => '整周彩色格子总览，支持小组件内前后切周';

  @override
  String get svcUpdIo1 => '安装包校验失败 (SHA-256 不匹配)';

  @override
  String get svcUpdIo0 => '下载内容不是有效的 APK 安装包';

  @override
  String get svcUpdStub0 => '仅 Android 客户端支持应用内安装 APK';

  @override
  String svcUpd6(Object p0) {
    return '下载更新包失败: $p0';
  }

  @override
  String get svcUpd5 => '该版本缺少有效的安装包下载地址';

  @override
  String get svcUpd4 => '该版本暂未提供 APK 安装包';

  @override
  String get svcUpd3 => '网络请求失败';

  @override
  String svcUpd2(Object p0) {
    return '更新源返回 HTTP $p0';
  }

  @override
  String get svcUpd1 => '版本响应缺少有效版本号';

  @override
  String get svcUpd0 => '版本响应格式无效';

  @override
  String get svcBackup0 => '备份文件格式无效：根节点必须是 JSON 对象';

  @override
  String get svcXlsStub0 => '当前平台不支持二进制 .xls 解析，请使用教务同步或导出 HTML 表格';

  @override
  String svcBal13(Object p0) {
    return '余额查询失败：$p0';
  }

  @override
  String get svcBal12 => '办事大厅登录已失效，请重新登录';

  @override
  String get svcBal11 => '余额接口返回格式异常';

  @override
  String svcBal10(Object p0) {
    return '余额查询失败（HTTP $p0）';
  }

  @override
  String get svcBal9 => '统一身份认证会话已失效，请重新登录';

  @override
  String get svcBal8 => '办事大厅登录已失效，请重新登录';

  @override
  String get svcBal7 => '门户首页没有「个人数据」卡片，暂时无法查询余额';

  @override
  String get svcBal4 => '统一身份认证会话已失效，请重新登录';

  @override
  String svcBal3(Object p0) {
    return '余额查询失败（HTTP $p0）';
  }

  @override
  String get svcBal2 => '门户页面属性初始化失败，请稍后重试';

  @override
  String get svcEhall18 => '未命名物品';

  @override
  String get svcEhall17 => '失物招领返回格式异常';

  @override
  String get svcEhall15 => '失物招领移动端返回格式未识别';

  @override
  String get svcEhall14 => '统一身份认证会话已失效，请重新登录';

  @override
  String svcEhall12(Object p0) {
    return '学校的系统返回了非 JSON 页面（HTTP $p0）';
  }

  @override
  String svcEhall11(Object p0) {
    return '学校的系统拒绝了请求（HTTP $p0）';
  }

  @override
  String get svcEhall10 => '统一身份认证会话已失效，请重新登录';

  @override
  String svcEhall9(Object p0) {
    return '学校的系统返回了异常图片响应（HTTP $p0）';
  }

  @override
  String get svcEhall6 => '统一身份认证会话已失效，请重新登录';

  @override
  String svcEhall5(Object p0) {
    return '学校的系统暂时不可用（HTTP $p0）';
  }

  @override
  String get svcEhall4 => '统一身份认证会话已失效，请重新登录';

  @override
  String get svcEhall3 => '统一身份认证会话已失效，请重新登录';

  @override
  String get svcPeer25 => 'v2 口令缺少时段数组';

  @override
  String get svcPeer24 => 'v2 口令结构无效';

  @override
  String get svcPeer23 => 'v2 口令格式异常';

  @override
  String get svcPeer22 => 'v2 口令解压后体积超限，已拒绝解析';

  @override
  String get svcPeer21 => 'v2 口令解压失败';

  @override
  String get svcPeer20 => 'v2 二维码体积异常，已拒绝解压';

  @override
  String get svcPeer19 => 'v2 二维码编码损坏，请重新扫码';

  @override
  String get svcPeer17 => '口令缺少时段列表';

  @override
  String svcPeer16(Object p0) {
    return '不支持的口令版本 v$p0';
  }

  @override
  String get svcPeer15 => '口令结构无效';

  @override
  String get svcPeer14 => '口令内容格式异常';

  @override
  String get svcPeer13 => '口令解压后体积超限，已拒绝解析';

  @override
  String get svcPeer12 => '口令解压失败，请确认粘贴完整';

  @override
  String get svcPeer11 => '口令数据体积异常，已拒绝解压';

  @override
  String get svcPeer10 => '口令编码损坏，请重新完整复制';

  @override
  String get svcPeer9 => '未识别到有效的 JJYY-PEER-v1 / v2 课表口令';

  @override
  String get svcPeer8 => '口令文本过长，已拒绝解析';

  @override
  String svcPeer7(Object p0, Object p1, Object p2) {
    return '【JJYY课表】$p0 的$p1对比口令，复制整段打开「功能 → 好友空闲对比」即可导入：\n$p2';
  }

  @override
  String get svcPeer6 => '课表';

  @override
  String get svcPeer5 => '忙闲时段（已隐藏课名）';

  @override
  String get svcDav9 => '删除云端备份失败';

  @override
  String get svcDav8 => '下载云端备份失败';

  @override
  String get svcDav7 => '上传云端备份失败';

  @override
  String get svcDav6 => '获取云端备份列表失败';

  @override
  String get svcDav5 => '创建远端备份目录失败';

  @override
  String get svcDav4 => '服务器返回异常状态码';

  @override
  String get svcDav3 => '认证失败，请检查账号与应用专用密码（坚果云需使用第三方应用密码）';

  @override
  String get svcDav2 => '安全拦截：拒绝向非同源或不安全的 WebDAV 主机发送认证凭据';

  @override
  String get svcDav1 => '远端目录路径非法';

  @override
  String get svcDav0 => '安全限制：WebDAV 仅支持 https:// 加密地址，拒绝以明文传输账号与应用密码';

  @override
  String get svcLib2 => '需先在校园网或 WebVPN 登录我的图书馆（若无法直连可使用下方“手动登记借阅”追踪到期提醒）';

  @override
  String get svcXls0 =>
      '未能识别该 .xls 文件格式。支持教务处导出的 BIFF8 .xls、HTML 表格型 .xls 或 CSV 课表文件。';

  @override
  String get vmExams0 => 'HTML 中未解析到考试安排';

  @override
  String get vmSched0 => 'HTML 中未解析到课程数据';

  @override
  String get vmScores18 => 'HTML 中未解析到四六级/等级考试成绩';

  @override
  String get vmScores17 => 'HTML 中未解析到成绩记录';

  @override
  String svcJwc83(Object p0) {
    return '教务系统提示需先完成教学评价，暂时无法拉取$p0';
  }

  @override
  String get svcJwc77 => 'WebVPN 会话已失效，请重新登录';

  @override
  String get svcJwc76 => '教务系统返回登录页（未建立有效教务会话），请重新登录或切换 WebVPN';

  @override
  String get svcJwc75 => '教务登录态已失效，请重新登录';

  @override
  String get svcJwcServerError => '教务系统暂时出错，请稍后重试';

  @override
  String svcJwc13(Object p0) {
    return '未能从教务页面解析到成绩表格（页面标题: $p0）';
  }

  @override
  String svcJwc2(Object p0) {
    return '未能从教务页面解析到课表表格（页面标题: $p0）';
  }

  @override
  String get svcIds23 => '重定向次数过多，请检查网络或代理设置';

  @override
  String get svcIds19 => '统一身份认证已通过，但未能建立教务系统会话，请重试或切换校外 WebVPN';

  @override
  String get svcIds17 => '统一身份认证未跳转到目标系统，请稍后重试';

  @override
  String get svcIds14 => '统一身份认证失败，请检查学号、密码或验证码';

  @override
  String get svcIds10 => '需要输入图形验证码';

  @override
  String get svcIds8 => 'WebVPN 会话存在但教务会话建立失败，请重试';

  @override
  String get svcIds6 => '未能打开统一身份认证登录页，请重试';

  @override
  String get svcIds2 => '请输入学号和密码';

  @override
  String get gallerySaveEmpty => '图片数据为空';

  @override
  String get gallerySaveAndroidOnly => '仅 Android 端支持保存到系统相册';

  @override
  String gallerySavedTo(Object p0) {
    return '已保存到 $p0';
  }

  @override
  String get gallerySaved => '已保存到系统相册';

  @override
  String get gallerySaveFailed => '保存图片失败';

  @override
  String gallerySaveFailedDetail(Object p0) {
    return '保存图片失败: $p0';
  }

  @override
  String icsWeekSection(Object p0, Object p1) {
    return '第$p0周 $p1';
  }

  @override
  String icsTeacher(Object p0) {
    return '教师: $p0';
  }

  @override
  String icsCourseCode(Object p0) {
    return '课程号: $p0';
  }

  @override
  String icsSeatShort(Object p0) {
    return '$p0座';
  }

  @override
  String icsCampus(Object p0) {
    return '校区: $p0';
  }

  @override
  String icsSeat(Object p0) {
    return '座位号: $p0';
  }

  @override
  String icsExamSummary(Object p0) {
    return '[考试] $p0';
  }

  @override
  String get reportThisSemester => '本学期';

  @override
  String get lostFoundAllTypes => '全部类型';

  @override
  String get remindPinButton => '添加到桌面';

  @override
  String get scoresAllSemesters => '全部';

  @override
  String get feedbackCatBug => 'Bug 反馈';

  @override
  String get feedbackCatSchedule => '课表解析';

  @override
  String get feedbackCatFeature => '功能建议';

  @override
  String get feedbackCatOther => '其他';

  @override
  String feedbackErrTooShort(Object p0) {
    return '请至少输入 $p0 个字的反馈内容';
  }

  @override
  String feedbackErrTooLong(Object p0) {
    return '反馈内容请控制在 $p0 字以内';
  }

  @override
  String get feedbackErrNotConfigured => '当前构建未配置推送通道，可点击「复制内容」保存反馈';

  @override
  String feedbackErrCooldown(Object p0) {
    return '提交太频繁，请 $p0 秒后再试';
  }

  @override
  String feedbackErrHttp(Object p0) {
    return '反馈发送失败（HTTP $p0），请稍后重试';
  }

  @override
  String get feedbackSentSuccess => '反馈已发送，感谢你的建议！';

  @override
  String get feedbackErrTimeout => '网络请求超时，请检查网络连接后重试';

  @override
  String get feedbackErrNetwork => '网络异常无法发送，可先点击「复制内容」保留反馈';

  @override
  String get campusBalanceDemoNote => '演示数据';

  @override
  String get campusBalanceNetworkCampusOnly => '需连接校园网刷新';

  @override
  String get campusBalanceNetworkCachedNote => '上次缓存 · 需连校园网刷新';

  @override
  String get examDefaultType => '期末考试';

  @override
  String get examDefaultName => '自定义考试';

  @override
  String get campusBalanceTimeout => '请求超时，点击刷新重试';

  @override
  String get campusBalanceUnreachable => '无法连接办事大厅，请检查网络后重试';

  @override
  String campusBalanceParseError(Object p0) {
    return '余额数据解析失败（$p0），请反馈';
  }

  @override
  String get peerSelfNickname => '我';

  @override
  String peerBusyPrefix(Object p0) {
    return '$p0：';
  }

  @override
  String get scoresOtherSemester => '其他学期';

  @override
  String get webdavDeleteConfirmTitle => '确认删除云端备份？';

  @override
  String webdavDeleteConfirmContent(Object p0) {
    return '将永久删除云端文件 $p0，此操作不可恢复。';
  }

  @override
  String get svcBackupWrongApp => '不是 JJYY 课表的备份文件（app 字段不匹配）';

  @override
  String svcBackupUnsupportedVersion(Object p0) {
    return '不支持的备份版本（$p0），请更新应用后重试';
  }

  @override
  String svcBackupMissingField(Object p0) {
    return '备份文件缺少必要字段或格式损坏（$p0）';
  }

  @override
  String get backupImportConfirmTitle => '确认恢复备份？';

  @override
  String backupImportConfirmContent(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
    Object p6,
  ) {
    return '将覆盖当前本地数据：课表 $p0 门、自定义课程 $p1 门、调课 $p2 条、成绩 $p3 条、四六级 $p4 条、考试 $p5 场、笔记 $p6 条。';
  }

  @override
  String get backupImportConfirmCancel => '取消';

  @override
  String get backupImportConfirmAction => '确认覆盖恢复';

  @override
  String get svcJwcCetTableMissing => '未在教务页面找到等级考试成绩表格，请稍后重试';

  @override
  String get svcJwcExamTableMissing => '未在教务页面找到考试安排表格，请稍后重试';

  @override
  String svcJwcSchedulePageFailed(Object p0, Object p1) {
    return '课表明细第 $p0/$p1 页抓取失败，已保留原课表';
  }

  @override
  String svcJwcScheduleTooManyPages(Object p0) {
    return '课表明细页数（$p0）超出安全上限，已保留原课表';
  }

  @override
  String get svcUpdMissingSha256 => '该版本缺少有效的 SHA-256 校验值，已拒绝下载安装';

  @override
  String get featureEvalTitle => '教学评价';

  @override
  String get featureEvalSubtitle => '完成评教后即可查看成绩';

  @override
  String get featureEvalBadge => '期末评教';

  @override
  String get scoresGoEvaluate => '去评教';

  @override
  String get evalTitle => '教学评价';

  @override
  String get evalRefresh => '刷新';

  @override
  String evalProgress(Object p0, Object p1) {
    return '已提交 $p0/$p1';
  }

  @override
  String evalPeriod(Object p0, Object p1) {
    return '评教时间：$p0 至 $p1';
  }

  @override
  String get evalHint => '同一门课可能有多份评价（评老师、评课程），提交后不能修改。';

  @override
  String get evalIncomplete => '课程较多，未能全部显示，其余请到教务网页评价';

  @override
  String evalSubmitDrafts(Object p0) {
    return '提交已保存的 $p0 份';
  }

  @override
  String get evalStatusPending => '未评';

  @override
  String get evalStatusSaved => '已保存';

  @override
  String get evalStatusSubmitted => '已提交';

  @override
  String evalLoadFailed(Object p0) {
    return '加载失败：$p0';
  }

  @override
  String get evalGoLogin => '去登录';

  @override
  String get evalRetry => '重试';

  @override
  String get evalEmpty => '当前没有需要评价的课程';

  @override
  String evalOnlyCourse(Object p0) {
    return '只看：$p0';
  }

  @override
  String get evalCourseNotFound => '没有找到这门课的评价，已显示全部课程';

  @override
  String evalConfirmBatchTitle(Object p0) {
    return '提交 $p0 份评价？';
  }

  @override
  String get evalConfirmSubmitTitle => '提交这份评价？';

  @override
  String get evalIrreversible => '提交后不能修改。';

  @override
  String get evalCancel => '取消';

  @override
  String get evalSubmit => '提交';

  @override
  String get evalSave => '保存草稿';

  @override
  String evalBatchProgress(Object p0, Object p1) {
    return '正在提交 $p0/$p1';
  }

  @override
  String evalBatchDone(Object p0) {
    return '已提交 $p0 份评价';
  }

  @override
  String evalBatchStopped(Object p0, Object p1, Object p2) {
    return '已提交 $p0 份，停在「$p1」：$p2';
  }

  @override
  String get evalQuickFill => '快速填写';

  @override
  String get evalQuickFillHint => '点「默认填写」直接填好；或选一个选项填满，再至少改一题。只填表，不会自动提交。';

  @override
  String evalAnswered(Object p0, Object p1) {
    return '已选 $p0/$p1';
  }

  @override
  String evalTotal(Object p0) {
    return '总分 $p0';
  }

  @override
  String get evalProblemUnanswered => '还有题目没有选择';

  @override
  String get evalProblemSameColumn => '教务不允许全部选同一档，请至少改一题';

  @override
  String get evalSending => '正在处理，请不要退出…';

  @override
  String get evalSaved => '草稿已保存，还需要提交';

  @override
  String get evalSubmitted => '评价已提交';

  @override
  String evalRejected(Object p0) {
    return '教务未接受：$p0';
  }

  @override
  String get evalRejectedNoReason => '教务未接受，请重试或到教务网页处理';

  @override
  String get evalUncertain => '结果待核实，请稍后刷新列表确认';

  @override
  String get evalDraftIncomplete => '草稿不完整，请打开检查';

  @override
  String get evalDraftUnreadable => '读取草稿失败，这份没有提交';

  @override
  String get evalDiscardTitle => '放弃未保存的修改？';

  @override
  String get evalDiscard => '放弃';

  @override
  String get svcEvalListMissing => '没有找到评教列表，可能尚未开放评教';

  @override
  String get svcEvalFormUnsupported => '评价表与预期不符，请到教务网页填写';

  @override
  String get evalFillDefault => '默认填写';

  @override
  String evalFillAll(Object p0) {
    return '快速填写全部未评的 $p0 份';
  }

  @override
  String evalFillAllTitle(Object p0) {
    return '快速填写 $p0 份评价？';
  }

  @override
  String get evalFillAllBody =>
      '每份的第 1 题选第二个选项，其他题都选第一个选项，并保存为草稿。\n\n不会提交，之后还能逐份修改。已保存和已提交的评价不受影响。';

  @override
  String get evalFillAllConfirm => '填写并保存';

  @override
  String evalFillAllProgress(Object p0, Object p1) {
    return '正在填写 $p0/$p1';
  }

  @override
  String evalFillAllDone(Object p0) {
    return '已保存 $p0 份草稿，检查后再提交';
  }

  @override
  String evalFillAllPartial(Object p0, Object p1, Object p2) {
    return '已保存 $p0/$p1 份草稿：$p2';
  }

  @override
  String get evalFillNotStored => '其余的教务没有保存，请重试';

  @override
  String get evalFormUnreadable => '有一份评价表读取失败，已停止';

  @override
  String get evalDraftNotReturned => '草稿已保存，但教务没有带回所选答案，无法批量提交，请到教务网页检查';

  @override
  String get webImportTitle => '导入教务课表';

  @override
  String get webImportIntro =>
      '网页版不能直接登录教务。请在 Safari 登录教务官网，用快捷指令读取课表，再回到这里粘贴。密码只输给学校官网；课表经剪贴板带过来，网页版不会上传。\n\n请先把本页添加到主屏幕，再从主屏幕打开导入：主屏幕版和 Safari 里的数据不互通。';

  @override
  String get webImportStep1 => '1. 在 Safari 打开教务系统并登录';

  @override
  String get webImportOpenJwc => '打开教务系统';

  @override
  String get webImportStep2 => '2. 在教务页面点「分享」，选择「导入到 JJYY课表」，等待提示已复制';

  @override
  String get webImportStep3 => '3. 回到这里粘贴';

  @override
  String get webImportPaste => '粘贴导入';

  @override
  String webImportDone(Object p0, Object p1, Object p2) {
    return '已导入 $p0，共 $p1 条课程安排（读取于 $p2）';
  }

  @override
  String get webImportInvalid => '剪贴板里不是课表数据，请先在教务页面运行快捷指令';

  @override
  String get webImportNotLoggedIn => '教务登录已过期，请重新登录后再运行快捷指令';

  @override
  String get webImportClipboardDenied => '无法读取剪贴板，请在弹出提示时选择「粘贴」';

  @override
  String get webImportSetupTitle => '第一次使用：添加快捷指令';

  @override
  String get webImportSetupBody =>
      '1. 打开「设置 > App > 快捷指令 > 高级」（较早的系统在「设置 > 快捷指令 > 高级」），开启「允许运行脚本」。\n2. 在「快捷指令」App 新建一个，命名为「导入到 JJYY课表」。\n3. 在详细信息里打开「在共享表单中显示」，接收类型只选「Safari 网页」。\n4. 添加操作「在网页上运行 JavaScript」，把下面复制的脚本全部粘贴进去。\n5. 再添加「拷贝至剪贴板」和「显示通知」，通知内容写「已复制，回到 JJYY课表 粘贴」。\n6. 第一次运行时，允许它访问教务网站。';

  @override
  String get webImportCopyScript => '复制脚本';

  @override
  String get webImportScriptCopied => '脚本已复制';

  @override
  String get webImportFailed => '导入失败，请重新运行快捷指令再试';

  @override
  String get webImportCopyFailed => '复制失败，请再点一次';

  @override
  String get webImportSettingsTitle => '网页版（课表来自导入）';

  @override
  String get webImportAgain => '重新导入';

  @override
  String get webRelayNotice =>
      '试用版：登录和同步由中转服务器代为访问学校网站，密码会经过这台服务器，但不会保存。请只使用自己信任的服务器。';

  @override
  String get inviteRejected => '验证已失效，请重新验证邮箱';

  @override
  String get inviteUnreachable => '暂时连不上服务器，请稍后再试';

  @override
  String get relayUnreachable => '无法连接中转服务';

  @override
  String get relayLimited => '操作太频繁，请稍后再试';

  @override
  String relayFailed(Object p0) {
    return '中转服务返回 $p0';
  }

  @override
  String get relayPassword => '统一认证密码';

  @override
  String get signUpTitle => '邮箱验证';

  @override
  String get signUpBody => '输入邮箱获取验证码，验证后就能使用，这台设备只需要做一次。';

  @override
  String get signUpTrial => '用学校邮箱可以直接使用。用其他邮箱时，需要在 7 天内成功登录一次教务，之前最多尝试 5 次。';

  @override
  String get signUpPrivacy =>
      '服务器只保存你的邮箱、注册时间、最近使用日期和当天请求次数，用来管理使用者；不保存学号、密码和课表。想删除记录，请联系分享网址给你的人。';

  @override
  String get signUpEmail => '邮箱';

  @override
  String get signUpSend => '获取验证码';

  @override
  String signUpSent(Object p0) {
    return '验证码已发到 $p0，10 分钟内有效。没收到时看看垃圾邮件。';
  }

  @override
  String get signUpCode => '6 位验证码';

  @override
  String get signUpVerify => '验证';

  @override
  String get signUpBack => '换个邮箱或重新发送';

  @override
  String get signUpBadEmail => '请填写学校邮箱，或 QQ、163、Gmail、Outlook 等常用邮箱';

  @override
  String get signUpClosed => '现在暂停新用户注册，请稍后再试';

  @override
  String get signUpTooMany => '发送太频繁，请 1 分钟后再试；每个邮箱每天最多 5 次';

  @override
  String get signUpMailFailed => '验证码暂时发不出去，请稍后再试';

  @override
  String get signUpWrongCode => '验证码不对，请再检查一下';

  @override
  String get signUpExpired => '验证码已失效，请重新获取';

  @override
  String get signUpBlocked => '这个邮箱已停用';

  @override
  String get relayTrialUsedUp => '登录尝试次数已用完，这个邮箱已停用';

  @override
  String get relayUnverified => '请先退出并重新登录一次教务，完成身份验证';

  @override
  String get donateTitle => '支持作者';

  @override
  String get donateSubtitle => '自愿打赏，用于服务器、流量和后期维护';

  @override
  String get donateBody =>
      'JJYY课表免费使用。打赏完全自愿，会用于服务器费用、流量费用和后期维护，打赏与否都不影响任何功能。感谢你的支持！';

  @override
  String get donateWechat => '微信';

  @override
  String get donateAlipay => '支付宝';

  @override
  String get donateSaveImage => '保存图片';

  @override
  String get donateOpenImage => '打开图片';

  @override
  String get donateWechatHint => '保存后打开微信「扫一扫」，从相册选择这张图片';

  @override
  String get donateWechatWebHint => '打开图片后长按保存，再用微信「扫一扫」从相册选择';

  @override
  String get donateAlipayHint => '保存后打开支付宝「扫一扫」，从相册选择这张图片';

  @override
  String get donateAlipayWebHint => '打开图片后长按保存，再用支付宝「扫一扫」从相册选择';

  @override
  String get featureSearchHint => '搜索功能，如空教室、桌面卡片';

  @override
  String get featureSearchClear => '清空搜索';

  @override
  String get featureSearchEmpty => '没有找到相关功能，换个说法试试';

  @override
  String get featuresReorderHint => '长按卡片可调整顺序';

  @override
  String get featureSearchRecent => '最近搜索';

  @override
  String get featureSearchClearRecent => '清除';

  @override
  String get featureSearchInScheduleMenu => '课表 › 更多操作';

  @override
  String get featureSearchInSettings => '设置';

  @override
  String get wechatLoginEntry => '微信登录（不用输密码）';

  @override
  String get wechatLoginTitle => '微信登录';

  @override
  String get wechatLoginStep1 => '点「发送到微信」，选择「文件传输助手」发送';

  @override
  String get wechatLoginStep1Share => '点「发送到微信」，在弹出的菜单里选微信，发给「文件传输助手」';

  @override
  String get wechatLoginStep2 => '在微信里点开那条链接，确认登录';

  @override
  String get wechatLoginStep3 => '回到这里，会自动完成登录';

  @override
  String get wechatLoginSend => '发送到微信';

  @override
  String get wechatLoginCopy => '复制链接';

  @override
  String get wechatLoginCopied => '链接已复制，发到微信后点开即可';

  @override
  String get wechatLoginNotOpened => '没能打开微信，链接已复制，请自己发到微信后点开';

  @override
  String get wechatLoginScanHint => '手边有另一台设备时，也可以用微信扫一扫';

  @override
  String get wechatLoginNote => '这是学校的微信登录，微信需要已绑定学校身份。链接只供你自己使用，不要转发给别人。';

  @override
  String get wechatLoginWaiting => '等待微信确认…';

  @override
  String get wechatLoginScanned => '已打开，请在微信里点确认登录';

  @override
  String get wechatLoginLoading => '正在获取登录链接…';

  @override
  String get wechatLoginSigningIn => '微信已确认，正在登录并同步…';

  @override
  String get wechatLoginExpired => '登录链接已过期';

  @override
  String get wechatLoginRetry => '重新获取';

  @override
  String get wechatLoginNetworkError => '没能连接学校的登录服务，请检查网络后重试';

  @override
  String get wechatLoginIdTitle => '填写学号';

  @override
  String get wechatLoginIdHint => '微信登录已成功，但没有自动识别到学号，请填写一次。';

  @override
  String get wechatLoginIdRequired => '需要学号才能继续，请重新登录';

  @override
  String get wechatLoginIdOk => '继续';

  @override
  String get featureSelectionTitle => '选课中心';

  @override
  String get featureSelectionSubtitle => '看轮次和课程，选课、退选';

  @override
  String get featureSelectionBadge => '选课时间';

  @override
  String get selectionTitle => '选课中心';

  @override
  String get selectionEmpty => '学校暂未公布选课轮次';

  @override
  String get selectionUpcoming => '未开始';

  @override
  String get selectionOpen => '进行中';

  @override
  String get selectionEnded => '已结束';

  @override
  String selectionPeriod(String p0, String p1) {
    return '$p0 至 $p1';
  }

  @override
  String get selectionOpenJwc => '去教务处官网选课';

  @override
  String get selectionHint => '点开轮次可以查看课程、选课和退选。抽签、间听和免听请到教务处官网办理。';

  @override
  String get selectionUnrecognized => '没能识别学校的选课页面，请到教务处官网查看';

  @override
  String get exactAlarmPromptTitle => '提醒可能不准时';

  @override
  String get exactAlarmPromptBody =>
      '你开启了上课或考试提醒，但还没有允许「闹钟和提醒」权限，提醒可能晚几分钟甚至更久。允许后会准点提醒。';

  @override
  String get exactAlarmPromptLater => '以后再说';

  @override
  String get rowHeightFit => '一屏显示';

  @override
  String get settingsRowHeight => '课表行高';

  @override
  String get courseShowOnTop => '时间冲突时默认显示这门课';

  @override
  String get courseSportsVenue => '在地图上查看场地';

  @override
  String get settingsSearchHint => '搜索设置';

  @override
  String get settingsSearchEmpty => '没有找到相关设置';

  @override
  String get screenshotHint => '截图里可能有成绩或学号，分享前记得打码';

  @override
  String get backupOpenFailed => '打不开这个备份文件，请在「教务同步与本地备份」里选择文件恢复';

  @override
  String get backupOpenDemo => '演示模式下不能恢复备份，请先退出演示模式';

  @override
  String get featureAgendaTitle => '日程与待办';

  @override
  String get featureAgendaSubtitle => '任务、考试和截止日期';

  @override
  String get featureAgendaBadge => '一句话速记';

  @override
  String get agendaTomorrow => '明天';

  @override
  String get agendaViewDay => '日';

  @override
  String get agendaViewWeek => '周';

  @override
  String get agendaViewMonth => '月';

  @override
  String agendaMonth(Object p0, Object p1) {
    return '$p0年$p1月';
  }

  @override
  String get agendaPrevious => '往前';

  @override
  String get agendaNext => '往后';

  @override
  String get agendaOverdue => '已逾期';

  @override
  String get agendaUndated => '未定日期的课程待办';

  @override
  String get agendaNothing => '没有安排';

  @override
  String get agendaRepeatLabel => '重复';

  @override
  String get agendaRepeatNone => '不重复';

  @override
  String get agendaRepeatDaily => '每天';

  @override
  String get agendaRepeatWeekly => '每周';

  @override
  String get agendaRepeatBiweekly => '隔周';

  @override
  String get agendaRemindLabel => '提醒';

  @override
  String get agendaRemindNone => '不提醒';

  @override
  String get agendaRemindOnTime => '准时提醒';

  @override
  String get agendaRemindSameDay => '当天';

  @override
  String agendaRemindMinutes(Object p0) {
    return '提前$p0分钟';
  }

  @override
  String agendaRemindHours(Object p0) {
    return '提前$p0小时';
  }

  @override
  String agendaRemindDays(Object p0) {
    return '提前$p0天';
  }

  @override
  String get agendaExactAlarmHint => '没有精确闹钟权限，提醒可能不准时';

  @override
  String get agendaTitleLabel => '要做什么';

  @override
  String get agendaNoteLabel => '备注';

  @override
  String get agendaAllDay => '全天';

  @override
  String get agendaSave => '保存';

  @override
  String get agendaDelete => '删除';

  @override
  String agendaDeleted(Object p0) {
    return '已删除「$p0」';
  }

  @override
  String get agendaUndo => '撤销';

  @override
  String get agendaAdd => '添加';

  @override
  String get agendaEditDetails => '设置详情';

  @override
  String get agendaQuickHint => '明天下午3点 交实验报告';

  @override
  String get agendaLabReport => '实验报告截止';

  @override
  String get agendaLabPreview => '预习截止';

  @override
  String get agendaLoadLabs => '获取实验截止日期';

  @override
  String agendaLabsLoaded(Object p0) {
    return '已更新，共 $p0 个实验截止日期';
  }

  @override
  String get agendaShowTray => '在课表上方显示今日待办';

  @override
  String agendaTrayToday(Object p0) {
    return '今日 $p0 项';
  }

  @override
  String agendaTrayOverdue(Object p0) {
    return '逾期 $p0 项';
  }

  @override
  String get agendaTrayAll => '全部日程';

  @override
  String get agendaTrayOpen => '展开今日待办';

  @override
  String get agendaTrayClose => '收起今日待办';

  @override
  String remindDeadlineTitle(Object p0) {
    return '明天截止：$p0';
  }

  @override
  String get remindDeadlineSwitch => '课程待办与实验截止提醒';

  @override
  String get remindDeadlineHint => '截止前一天 20:00 提醒；日程任务按各自设定的时间提醒';

  @override
  String backupImportTasks(Object p0) {
    return '日程任务也会换成备份里的 $p0 条。';
  }

  @override
  String get featureWidgetsTitle => '桌面小组件';

  @override
  String get featureWidgetsSubtitle => '课表卡片和上课提醒';

  @override
  String get featureWidgetsBadge => '添加到桌面';

  @override
  String get roomOnMap => '在地图上查看';

  @override
  String get roomPreviousWeek => '上一周';

  @override
  String get roomNextWeek => '下一周';

  @override
  String roomWeek(Object p0) {
    return '第$p0周';
  }

  @override
  String get roomNoData => '教务系统没有给出这间教室本周的安排';

  @override
  String get roomHint => '点有课的格子看教师、周次和班级';

  @override
  String get roomWholeWeek => '整周课表';

  @override
  String roomNotOnMap(Object p0) {
    return '地图上没有标出$p0';
  }

  @override
  String get featureJobsTitle => '就业信息';

  @override
  String get featureJobsSubtitle => '学校就业网的招聘会与岗位';

  @override
  String get featureJobsBadge => '招聘会·宣讲会';

  @override
  String get jobsFairs => '招聘会';

  @override
  String get jobsTalks => '宣讲会';

  @override
  String get jobsPositions => '岗位';

  @override
  String get jobsNotices => '公告';

  @override
  String get studyRoomTitle => '研讨室预约';

  @override
  String get studyRoomSubtitle => '图书馆四到六楼，三人以上可约';

  @override
  String get studyRoomNote => '这个系统有单独的账号：用户名是校园卡号，初始密码为空，登录后建议修改。打不开时请连接校园网。';

  @override
  String get networkMode => '网络通道';

  @override
  String get networkAuto => '自动';

  @override
  String get networkAutoHint => '连不上教务系统时改走 WebVPN';

  @override
  String get networkDirect => '仅直连';

  @override
  String get networkDirectHint => '始终直接访问学校';

  @override
  String get networkWebVpn => '仅 WebVPN';

  @override
  String get networkWebVpnHint => '始终经过 webvpn.njust.edu.cn';

  @override
  String get networkCheck => '检测两条线路';

  @override
  String get networkChecking => '正在检测…';

  @override
  String get networkNoAnswer => '无响应';

  @override
  String networkAnswered(Object p0) {
    return '可用，$p0 毫秒';
  }

  @override
  String get courseDetailPlaceholder => '点一门课，在这里查看详情';

  @override
  String get networkDirectRoute => '直连';

  @override
  String get dormPower => '宿舍电费';

  @override
  String dormPowerOf(Object p0) {
    return '宿舍电费 · $p0';
  }

  @override
  String get dormPowerChoose => '选择宿舍';

  @override
  String dormPowerKwh(Object p0) {
    return '$p0 度';
  }

  @override
  String dormPowerYuan(Object p0) {
    return '$p0 元';
  }

  @override
  String get dormPowerLoginHint => '登录后才能查询宿舍电费';

  @override
  String get dormPowerNoMeter => '没有查到这间宿舍的电表';

  @override
  String get dormPowerLowTitle => '宿舍电量不足';

  @override
  String dormPowerLowBody(Object p0, Object p1) {
    return '$p0 还剩 $p1，记得及时充值';
  }

  @override
  String get dormPowerLowHint => '电量不足，记得及时充值';

  @override
  String dormPowerMeterTime(Object p0) {
    return '抄表时间 $p0';
  }

  @override
  String get dormBuilding => '楼栋';

  @override
  String get dormFloor => '楼层';

  @override
  String get dormRoom => '房间';

  @override
  String get dormNanjing => '南京校区';

  @override
  String get dormJiangyin => '江阴校区';

  @override
  String get dormAccount => '宿舍号';

  @override
  String get dormAccountHint => '与江阴校区缴费网站登录时填的一致，如 10103、教师公寓01103、诚意楼A102';

  @override
  String get dormPowerQuery => '查询';

  @override
  String get dormPowerAlert => '低电量提醒';

  @override
  String dormPowerAlertHint(Object p0) {
    return '低于 $p0 时通知一次，充值后重新计';
  }

  @override
  String get dormPowerNeedsSync => '打开「后台自动同步」后才会提醒';

  @override
  String get lostFoundPublish => '发布';

  @override
  String get lostFoundPublishTitle => '发布失物招领';

  @override
  String get lostFoundMine => '我的发布';

  @override
  String lostFoundMineEmpty(Object p0) {
    return '还没有发布过$p0信息';
  }

  @override
  String get lostFoundFieldTitle => '标题';

  @override
  String get lostFoundFieldType => '物品类型';

  @override
  String get lostFoundFieldDescription => '物品描述';

  @override
  String get lostFoundFieldPlace => '领取地点';

  @override
  String get lostFoundPlaceDefault => '线下联系自取';

  @override
  String get lostFoundFieldName => '联系人';

  @override
  String get lostFoundFieldContactType => '联系方式';

  @override
  String get lostFoundFieldContact => '号码或账号';

  @override
  String get lostFoundFieldCardName => '证件上的姓名（选填）';

  @override
  String get lostFoundFieldCardNumber => '证件号（选填，建议只写后四位）';

  @override
  String get lostFoundRequired => '请填写';

  @override
  String get lostFoundPublishHint => '发布后全校师生都能看到联系方式。暂不支持配图，需要配图请到网页发布。';

  @override
  String get lostFoundPublishConfirm => '确认发布？';

  @override
  String lostFoundPublishConfirmBody(Object p0, Object p1) {
    return '「$p0」和联系方式 $p1 会公开给全校师生。';
  }

  @override
  String get lostFoundPublished => '已发布，可在「我的发布」里查看';

  @override
  String get lostFoundPublishFailed => '学校没有接受这次发布，请稍后再试或到网页发布';

  @override
  String get lostFoundPublishUnclear => '没有收到学校的确认，请先到「我的发布」看看是否已经发布，以免重复';

  @override
  String lostFoundDeleteConfirm(Object p0) {
    return '删除「$p0」？';
  }

  @override
  String get lostFoundDeleteBody => '删除后无法恢复。';

  @override
  String get lostFoundDeleted => '已删除';

  @override
  String get lostFoundDeleteFailed => '删除失败，请稍后再试';

  @override
  String get featureConsultingTitle => '师生服务平台';

  @override
  String get featureConsultingSubtitle => '向各部门咨询、建议、投诉';

  @override
  String get featureConsultingBadge => '提问·查回复';

  @override
  String get featureNoticesTitle => '教务通知';

  @override
  String get featureNoticesSubtitle => '教务处的通知、新闻与附件';

  @override
  String get featureNoticesBadge => '学生·教师·新闻';

  @override
  String get featureTutorsTitle => '导师信息';

  @override
  String get featureTutorsSubtitle => '搜索全校导师，看研究方向';

  @override
  String get featureTutorsBadge => '博导·硕导·统计';

  @override
  String get consultingAll => '咨询浏览';

  @override
  String get consultingMine => '我的咨询';

  @override
  String get consultingAsk => '提问';

  @override
  String get consultingSearchHint => '搜索标题或内容';

  @override
  String get consultingAnyOption => '全部';

  @override
  String get consultingZone => '咨询部门';

  @override
  String get consultingType => '类型';

  @override
  String get consultingState => '状态';

  @override
  String get consultingAnswered => '已回复';

  @override
  String get consultingUnanswered => '未回复';

  @override
  String get consultingTypeQuestion => '咨询';

  @override
  String get consultingTypeSuggestion => '建议';

  @override
  String get consultingTypePraise => '表扬';

  @override
  String get consultingTypeComplaint => '投诉';

  @override
  String consultingTotal(Object p0) {
    return '共 $p0 条';
  }

  @override
  String get consultingNone => '没有符合条件的咨询';

  @override
  String get consultingMineNone => '你还没有提过问题';

  @override
  String get consultingNeedsLogin => '登录后可以查看师生服务平台';

  @override
  String consultingReplyLine(Object p0, Object p1) {
    return '$p0回复：$p1';
  }

  @override
  String get consultingDetail => '咨询详情';

  @override
  String get consultingText => '问题内容';

  @override
  String get consultingWish => '希望如何解决';

  @override
  String get consultingFirstReply => '预回复';

  @override
  String get consultingReply => '回复';

  @override
  String get consultingNoReply => '学校还没有回复';

  @override
  String get consultingPicturesOnSite => '正文里有图片，去网页查看';

  @override
  String get consultingPhotosFailed => '图片没有取到，可以去网页查看';

  @override
  String get consultingRules => '管理办法';

  @override
  String get consultingAgree => '我已阅读并同意';

  @override
  String consultingAgreeIn(Object p0) {
    return '请先阅读（$p0 秒）';
  }

  @override
  String get consultingPublicTitle => '提问前请注意';

  @override
  String get consultingPublicHint =>
      '提问用的是你的真实身份。问题和回复会出现在学校平台上，其他登录的师生也能看到；学校的网页还会显示提问人的姓名和学号。请不要在正文里写隐私内容。';

  @override
  String get consultingWarned => '学校对你的账号有一条平台使用提醒，请先到学校网页上确认，再来提问';

  @override
  String get consultingZoneRequired => '请选择咨询部门';

  @override
  String get consultingFieldTitle => '标题';

  @override
  String get consultingFieldPhone => '联系电话';

  @override
  String get consultingNotice => '有回复时由学校通知我';

  @override
  String get consultingAskHint => '需要附图片时，请点右上角到学校网页上提问。';

  @override
  String get consultingSend => '提交';

  @override
  String consultingConfirm(Object p0) {
    return '提交给“$p0”？';
  }

  @override
  String get consultingSent => '已提交';

  @override
  String get consultingRefused => '学校没有接受这次提问，请稍后再试';

  @override
  String get consultingUnclear => '没有收到学校的确认，可能已经提交。请先到“我的咨询”看一下，不要重复提问。';

  @override
  String get noticesStudents => '学生通知';

  @override
  String get noticesTeachers => '教师通知';

  @override
  String get noticesNews => '新闻';

  @override
  String get noticesColleges => '学院动态';

  @override
  String get noticesPrevious => '上一页';

  @override
  String get noticesNext => '下一页';

  @override
  String noticesTotal(Object p0, Object p1, Object p2) {
    return '共 $p0 条 · 第 $p1/$p2 页';
  }

  @override
  String noticesPublished(Object p0) {
    return '发布时间 $p0';
  }

  @override
  String get noticesPdf => '打开 PDF 正文';

  @override
  String get noticesNone => '这个栏目暂时没有内容';

  @override
  String get tutorStats => '导师统计';

  @override
  String get tutorSearchHint => '姓名、学院、学科或研究方向';

  @override
  String get tutorKind => '范围';

  @override
  String get tutorKindAll => '全部导师';

  @override
  String get tutorKindDoctoral => '博士生导师';

  @override
  String get tutorKindEveryone => '全部教师';

  @override
  String get tutorCollege => '学院';

  @override
  String get tutorCareer => '职称';

  @override
  String get tutorAnyOption => '不限';

  @override
  String get tutorDoctoral => '博导';

  @override
  String get tutorMaster => '硕导';

  @override
  String tutorTotal(Object p0) {
    return '共 $p0 人';
  }

  @override
  String get tutorNone => '没有找到符合条件的教师';

  @override
  String get tutorNoProfile => '这位老师还没有填写个人主页';

  @override
  String get tutorCourses => '查看本学期开课';

  @override
  String get tutorByCollege => '按学院';

  @override
  String get tutorByCollegeHint => '点学院查看名单';

  @override
  String get tutorByCareer => '按职称';

  @override
  String tutorCounts(Object p0, Object p1) {
    return '$p0 人 · 博导 $p1';
  }

  @override
  String get tutorOther => '未填写';

  @override
  String get tutorStatsSource =>
      '根据学校“教师个人主页”网站统计，由老师自己填写，可能不全。招生资格以研究生院当年公布的名单为准。';

  @override
  String get teacherQStats => '开课统计';

  @override
  String get teacherQStatCourses => '课程';

  @override
  String get teacherQStatTeachers => '任课教师';

  @override
  String get teacherQStatSections => '总节次';

  @override
  String get teacherQStatBusiest => '课最多的一天';

  @override
  String teacherQStatSectionCount(Object p0) {
    return '$p0 节';
  }

  @override
  String labTaskSummary(Object p0, Object p1, Object p2) {
    return '共 $p0 个实验 · 已完成 $p1 个 · $p2 学时';
  }

  @override
  String labGradeSummary(Object p0, Object p1, Object p2) {
    return '共 $p0 个实验 · 已出成绩 $p1 个 · $p2 学时';
  }

  @override
  String get jobsOnSite => '岗位·公告';

  @override
  String get jobsSearchHint => '搜索单位或活动名称';

  @override
  String get jobsNeedsLogin => '登录后可以查看招聘会和宣讲会';

  @override
  String get jobsNone => '没有找到招聘会或宣讲会';

  @override
  String jobsTotal(Object p0) {
    return '共 $p0 场';
  }

  @override
  String get jobsOver => '已结束';

  @override
  String get jobsToday => '今天';

  @override
  String jobsInDays(Object p0) {
    return '$p0 天后';
  }

  @override
  String get jobsAddToAgenda => '加入日程';

  @override
  String jobsContact(Object p0) {
    return '联系人 $p0';
  }

  @override
  String get dormKindStudent => '学生宿舍';

  @override
  String get dormKindTeacher => '教师公寓';

  @override
  String get dormKindYouth => '青年公寓';

  @override
  String get dormBuildingNumber => '楼栋号';

  @override
  String get dormBuildingName => '楼名';

  @override
  String dormExample(Object p0) {
    return '如 $p0';
  }

  @override
  String get dormWholeNumber => '直接输入完整宿舍号';

  @override
  String dormPowerQueryOf(Object p0) {
    return '查询 $p0';
  }

  @override
  String get dormPowerAdd => '添加宿舍';

  @override
  String dormPowerFull(Object p0) {
    return '最多保留 $p0 个宿舍';
  }

  @override
  String get dormPowerRemove => '移除';

  @override
  String dormPowerRemoveOf(Object p0) {
    return '移除 $p0？';
  }

  @override
  String get dormPowerRemoveHint => '只是不再在应用里显示和提醒，不影响宿舍的电费账户。';

  @override
  String get settingsDiagnosticSubtitle => '出问题时可以复制给开发者';

  @override
  String get selectionSelect => '选课';

  @override
  String get selectionDrop => '退选';

  @override
  String get selectionSelectAsk => '选这门课？';

  @override
  String get selectionDropAsk => '退选这门课？';

  @override
  String get selectionDropWarning => '退选后名额可能被别人选走，不一定能再选上。';

  @override
  String selectionConflict(Object p0) {
    return '和「$p0」时间冲突';
  }

  @override
  String get selectionTimeUnknown => '没能识别上课时间，请自行核对是否冲突';

  @override
  String get selectionSameCourse => '已选过这门课';

  @override
  String get selectionSelected => '选课成功';

  @override
  String get selectionDropped => '退选成功';

  @override
  String get selectionRefused => '学校没有通过这次操作';

  @override
  String get selectionNotSent => '登录已过期，这次操作没有成功，请重试。';

  @override
  String get selectionUnknown => '没有收到学校的答复，结果未知。请刷新后查看已选课程。';

  @override
  String get selectionUnknownListed => '没有收到学校的答复。刚刚重新查询，这门课在已选课程里。';

  @override
  String get selectionUnknownNotListed => '没有收到学校的答复。刚刚重新查询，这门课不在已选课程里。';

  @override
  String get selectionStale => '列表可能不是最新的，请刷新后再操作。';

  @override
  String get selectionNeedsLogin => '登录后才能查看可选课程';

  @override
  String get selectionNoneOffered => '这一轮目前没有你能选的课程';

  @override
  String get selectionNoneSelected => '还没有已选课程';

  @override
  String get selectionNoMatch => '没有符合条件的课程';

  @override
  String selectionTabOffered(Object p0) {
    return '可选 $p0';
  }

  @override
  String selectionTabMine(Object p0) {
    return '已选 $p0';
  }

  @override
  String selectionCredits(Object p0) {
    return '已选共 $p0 学分';
  }

  @override
  String selectionCreditOf(Object p0) {
    return '$p0 学分';
  }

  @override
  String get selectionSearchHint => '课程名、教师、开课单位或课程号';

  @override
  String get selectionNoConflict => '只看不冲突的';

  @override
  String selectionCount(Object p0) {
    return '共 $p0 个教学班';
  }

  @override
  String selectionRemaining(Object p0) {
    return '余量 $p0';
  }

  @override
  String get selectionCannotDrop => '学校不允许退选';

  @override
  String get selectionCannotSelect => '学校暂不允许选';

  @override
  String get selectionSlow => '选课期间学校服务器较慢，可能要等一分钟左右';

  @override
  String get selectionSending => '正在处理，学校服务器较慢，请不要离开这个页面';

  @override
  String get selectionBusy => '学校服务器太忙，没有及时答复，请稍后重试';

  @override
  String get scoresTabPlan => '培养方案';

  @override
  String get planNeedsLogin => '登录统一认证后即可查看你的培养方案';

  @override
  String get planLoading => '正在读取你的培养方案，可能要等十几秒';

  @override
  String get planNetworkError => '连接教务系统失败，请检查网络后重试';

  @override
  String get planFailed => '培养方案读取失败，请稍后重试';

  @override
  String get planEmpty => '教务系统里暂时没有你的培养方案';

  @override
  String get planOverview => '学分进度';

  @override
  String get planEarned => '已获学分';

  @override
  String get planRequiredDone => '必修完成';

  @override
  String get planInProgress => '在修学分';

  @override
  String get planRequired => '必修';

  @override
  String planTally(Object p0, Object p1, Object p2, Object p3) {
    return '$p0/$p1 门 · $p2/$p3 学分';
  }

  @override
  String planRemaining(Object p0, Object p1, Object p2, Object p3) {
    return '在修 $p0 门 $p1 学分，还没修 $p2 门 $p3 学分';
  }

  @override
  String planNotPassed(Object p0, Object p1) {
    return '未通过 $p0 门 $p1 学分';
  }

  @override
  String planGpa(Object p0) {
    return '学位课平均绩点 $p0（教务数据）';
  }

  @override
  String planMismatch(Object p0) {
    return '教务记录的已获学分是 $p0，和按成绩算出的不同，请以教务为准';
  }

  @override
  String get planElectives => '选修';

  @override
  String get planGeneral => '通识选修（含方案外课程）';

  @override
  String get planMajor => '专业选修（含交叉融合）';

  @override
  String get planLimited => '限选';

  @override
  String planCredits(Object p0) {
    return '$p0 学分';
  }

  @override
  String planOfGoal(Object p0, Object p1, Object p2) {
    return '$p0/$p1 学分 · 还差 $p2';
  }

  @override
  String planGoalMet(Object p0, Object p1) {
    return '$p0/$p1 学分 · 已修满';
  }

  @override
  String planLimitedInfo(Object p0, Object p1, Object p2) {
    return '已修 $p0 门 $p1 学分，共 $p2 门可选';
  }

  @override
  String get planSetGoals => '填写学分要求';

  @override
  String get planGoalsHint => '各专业的选修要求不同，教务系统没有提供。请按学院的培养计划填写，留空就不计算。';

  @override
  String get planGoalInvalid => '请填 0 到 200 之间的数';

  @override
  String get planByNature => '按课程性质';

  @override
  String get planByTerm => '按学期';

  @override
  String get planUnclassified => '未分类';

  @override
  String get planCourses => '课程清单';

  @override
  String get planSearchHint => '课程名或课程编号';

  @override
  String get planPassed => '已通过';

  @override
  String get planCurrent => '在修';

  @override
  String get planFailedStatus => '未通过';

  @override
  String get planOpen => '未修';

  @override
  String get planOptional => '可选';

  @override
  String get planNoMatch => '没有符合条件的课程';

  @override
  String get planNote => '课程和性质来自教务系统的执行计划。选修课列出的是可选范围，不用全修。能否毕业以学院审核为准。';

  @override
  String get planReload => '重新读取';
}
