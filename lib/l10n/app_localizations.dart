import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get commonEdit;

  /// No description provided for @commonSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get commonSave;

  /// No description provided for @navSchedule.
  ///
  /// In zh, this message translates to:
  /// **'课表'**
  String get navSchedule;

  /// No description provided for @navScores.
  ///
  /// In zh, this message translates to:
  /// **'成绩'**
  String get navScores;

  /// No description provided for @navExams.
  ///
  /// In zh, this message translates to:
  /// **'考试'**
  String get navExams;

  /// No description provided for @navFeatures.
  ///
  /// In zh, this message translates to:
  /// **'功能'**
  String get navFeatures;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @weekdayShort1.
  ///
  /// In zh, this message translates to:
  /// **'周一'**
  String get weekdayShort1;

  /// No description provided for @weekdayShort2.
  ///
  /// In zh, this message translates to:
  /// **'周二'**
  String get weekdayShort2;

  /// No description provided for @weekdayShort3.
  ///
  /// In zh, this message translates to:
  /// **'周三'**
  String get weekdayShort3;

  /// No description provided for @weekdayShort4.
  ///
  /// In zh, this message translates to:
  /// **'周四'**
  String get weekdayShort4;

  /// No description provided for @weekdayShort5.
  ///
  /// In zh, this message translates to:
  /// **'周五'**
  String get weekdayShort5;

  /// No description provided for @weekdayShort6.
  ///
  /// In zh, this message translates to:
  /// **'周六'**
  String get weekdayShort6;

  /// No description provided for @weekdayShort7.
  ///
  /// In zh, this message translates to:
  /// **'周日'**
  String get weekdayShort7;

  /// No description provided for @weekdayChip1.
  ///
  /// In zh, this message translates to:
  /// **'一'**
  String get weekdayChip1;

  /// No description provided for @weekdayChip2.
  ///
  /// In zh, this message translates to:
  /// **'二'**
  String get weekdayChip2;

  /// No description provided for @weekdayChip3.
  ///
  /// In zh, this message translates to:
  /// **'三'**
  String get weekdayChip3;

  /// No description provided for @weekdayChip4.
  ///
  /// In zh, this message translates to:
  /// **'四'**
  String get weekdayChip4;

  /// No description provided for @weekdayChip5.
  ///
  /// In zh, this message translates to:
  /// **'五'**
  String get weekdayChip5;

  /// No description provided for @weekdayChip6.
  ///
  /// In zh, this message translates to:
  /// **'六'**
  String get weekdayChip6;

  /// No description provided for @weekdayChip7.
  ///
  /// In zh, this message translates to:
  /// **'日'**
  String get weekdayChip7;

  /// No description provided for @monthDay.
  ///
  /// In zh, this message translates to:
  /// **'{month}月{day}日'**
  String monthDay(int month, int day);

  /// No description provided for @scheduleToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get scheduleToday;

  /// No description provided for @scheduleTodayShort.
  ///
  /// In zh, this message translates to:
  /// **'今日'**
  String get scheduleTodayShort;

  /// No description provided for @scheduleWeekNumber.
  ///
  /// In zh, this message translates to:
  /// **'第 {week} 周'**
  String scheduleWeekNumber(int week);

  /// No description provided for @scheduleSemesterView.
  ///
  /// In zh, this message translates to:
  /// **'学期课表'**
  String get scheduleSemesterView;

  /// No description provided for @scheduleSlotCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个时段'**
  String scheduleSlotCount(int count);

  /// No description provided for @scheduleCourseCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 门课程'**
  String scheduleCourseCount(int count);

  /// No description provided for @scheduleExamCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 场考试'**
  String scheduleExamCount(int count);

  /// No description provided for @scheduleBackToToday.
  ///
  /// In zh, this message translates to:
  /// **'回到今天'**
  String get scheduleBackToToday;

  /// No description provided for @scheduleViewByDate.
  ///
  /// In zh, this message translates to:
  /// **'按日期查看'**
  String get scheduleViewByDate;

  /// No description provided for @scheduleSwitchViewTooltip.
  ///
  /// In zh, this message translates to:
  /// **'点击切换课表视图，长按选择'**
  String get scheduleSwitchViewTooltip;

  /// No description provided for @scheduleMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get scheduleMoreActions;

  /// No description provided for @scheduleMenuCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程与调课'**
  String get scheduleMenuCustom;

  /// No description provided for @scheduleMenuFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'全屏课表'**
  String get scheduleMenuFullscreen;

  /// No description provided for @scheduleMenuPoster.
  ///
  /// In zh, this message translates to:
  /// **'导出课表图片 / 壁纸'**
  String get scheduleMenuPoster;

  /// No description provided for @scheduleMenuSemesterReport.
  ///
  /// In zh, this message translates to:
  /// **'本学期总结海报'**
  String get scheduleMenuSemesterReport;

  /// No description provided for @scheduleMenuDiffHistory.
  ///
  /// In zh, this message translates to:
  /// **'课表与教务变动记录'**
  String get scheduleMenuDiffHistory;

  /// No description provided for @scheduleMenuSync.
  ///
  /// In zh, this message translates to:
  /// **'教务同步'**
  String get scheduleMenuSync;

  /// No description provided for @scheduleDaySummary.
  ///
  /// In zh, this message translates to:
  /// **'{day}共 {parts}'**
  String scheduleDaySummary(String day, String parts);

  /// No description provided for @scheduleNoCoursesToday.
  ///
  /// In zh, this message translates to:
  /// **'今日暂无课程'**
  String get scheduleNoCoursesToday;

  /// No description provided for @scheduleNoCoursesOnDay.
  ///
  /// In zh, this message translates to:
  /// **'第{week}周 {weekday}暂无课程'**
  String scheduleNoCoursesOnDay(int week, String weekday);

  /// No description provided for @scheduleViewThisWeek.
  ///
  /// In zh, this message translates to:
  /// **'查看本周课表'**
  String get scheduleViewThisWeek;

  /// No description provided for @schedulePrevDay.
  ///
  /// In zh, this message translates to:
  /// **'前一天'**
  String get schedulePrevDay;

  /// No description provided for @scheduleNextDay.
  ///
  /// In zh, this message translates to:
  /// **'后一天'**
  String get scheduleNextDay;

  /// No description provided for @scheduleWeekViewButton.
  ///
  /// In zh, this message translates to:
  /// **'周课表'**
  String get scheduleWeekViewButton;

  /// No description provided for @scheduleLocationTbd.
  ///
  /// In zh, this message translates to:
  /// **'地点待定'**
  String get scheduleLocationTbd;

  /// No description provided for @scheduleTodoCount.
  ///
  /// In zh, this message translates to:
  /// **'待办 {count}'**
  String scheduleTodoCount(int count);

  /// No description provided for @statusClassSoon.
  ///
  /// In zh, this message translates to:
  /// **'即将上课'**
  String get statusClassSoon;

  /// No description provided for @statusClassPending.
  ///
  /// In zh, this message translates to:
  /// **'待上课'**
  String get statusClassPending;

  /// No description provided for @statusClassActive.
  ///
  /// In zh, this message translates to:
  /// **'上课中'**
  String get statusClassActive;

  /// No description provided for @statusExamSoon.
  ///
  /// In zh, this message translates to:
  /// **'即将开考'**
  String get statusExamSoon;

  /// No description provided for @statusExamPending.
  ///
  /// In zh, this message translates to:
  /// **'待考试'**
  String get statusExamPending;

  /// No description provided for @statusExamActive.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get statusExamActive;

  /// No description provided for @statusEnded.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get statusEnded;

  /// No description provided for @statusMinutesLater.
  ///
  /// In zh, this message translates to:
  /// **'{minutes}分钟后'**
  String statusMinutesLater(int minutes);

  /// No description provided for @examsTitle.
  ///
  /// In zh, this message translates to:
  /// **'考试倒计时'**
  String get examsTitle;

  /// No description provided for @examsNext.
  ///
  /// In zh, this message translates to:
  /// **'最近考试'**
  String get examsNext;

  /// No description provided for @examsCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 场'**
  String examsCount(int count);

  /// No description provided for @examsAdd.
  ///
  /// In zh, this message translates to:
  /// **'新增考试'**
  String get examsAdd;

  /// No description provided for @examsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无考试安排'**
  String get examsEmpty;

  /// No description provided for @examsTimeTbd.
  ///
  /// In zh, this message translates to:
  /// **'时间待定'**
  String get examsTimeTbd;

  /// No description provided for @examsRoomTbd.
  ///
  /// In zh, this message translates to:
  /// **'考场待定'**
  String get examsRoomTbd;

  /// No description provided for @examsSeat.
  ///
  /// In zh, this message translates to:
  /// **'座位 {seat}'**
  String examsSeat(String seat);

  /// No description provided for @examsCustomTag.
  ///
  /// In zh, this message translates to:
  /// **'[自定义]'**
  String get examsCustomTag;

  /// No description provided for @examsDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除考试记录'**
  String get examsDeleteTitle;

  /// No description provided for @examsDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」吗？'**
  String examsDeleteConfirm(String name);

  /// No description provided for @featuresTitle.
  ///
  /// In zh, this message translates to:
  /// **'校园功能'**
  String get featuresTitle;

  /// No description provided for @featuresGuideTooltip.
  ///
  /// In zh, this message translates to:
  /// **'功能引导'**
  String get featuresGuideTooltip;

  /// No description provided for @featuresCommonServices.
  ///
  /// In zh, this message translates to:
  /// **'常用服务'**
  String get featuresCommonServices;

  /// No description provided for @featuresWantNew.
  ///
  /// In zh, this message translates to:
  /// **'想要什么新功能？'**
  String get featuresWantNew;

  /// No description provided for @featuresWantNewSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'前往意见反馈告诉开发者'**
  String get featuresWantNewSubtitle;

  /// No description provided for @featuresFeedbackSent.
  ///
  /// In zh, this message translates to:
  /// **'反馈已发送，感谢你的建议！'**
  String get featuresFeedbackSent;

  /// No description provided for @featureMapTitle.
  ///
  /// In zh, this message translates to:
  /// **'校园地图'**
  String get featureMapTitle;

  /// No description provided for @featureMapSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'南京 / 江阴双校区矢量导览'**
  String get featureMapSubtitle;

  /// No description provided for @featureMapBadge.
  ///
  /// In zh, this message translates to:
  /// **'双校区'**
  String get featureMapBadge;

  /// No description provided for @featureCalendarTitle.
  ///
  /// In zh, this message translates to:
  /// **'校历查询'**
  String get featureCalendarTitle;

  /// No description provided for @featureCalendarSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'月历周历与教务校历同步'**
  String get featureCalendarSubtitle;

  /// No description provided for @featureCalendarBadge.
  ///
  /// In zh, this message translates to:
  /// **'教务同步'**
  String get featureCalendarBadge;

  /// No description provided for @featureClassroomTitle.
  ///
  /// In zh, this message translates to:
  /// **'空教室查询'**
  String get featureClassroomTitle;

  /// No description provided for @featureClassroomSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'按校区教学楼查实时空教室'**
  String get featureClassroomSubtitle;

  /// No description provided for @featureClassroomBadge.
  ///
  /// In zh, this message translates to:
  /// **'实时查询'**
  String get featureClassroomBadge;

  /// No description provided for @featureLostFoundTitle.
  ///
  /// In zh, this message translates to:
  /// **'失物招领'**
  String get featureLostFoundTitle;

  /// No description provided for @featureLostFoundSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'智慧理工招领与寻物实时查'**
  String get featureLostFoundSubtitle;

  /// No description provided for @featureLostFoundBadge.
  ///
  /// In zh, this message translates to:
  /// **'智慧理工'**
  String get featureLostFoundBadge;

  /// No description provided for @featurePeerTitle.
  ///
  /// In zh, this message translates to:
  /// **'好友空闲对比'**
  String get featurePeerTitle;

  /// No description provided for @featurePeerSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'二维码扫码或口令查共同空闲'**
  String get featurePeerSubtitle;

  /// No description provided for @featurePeerBadge.
  ///
  /// In zh, this message translates to:
  /// **'约课自习'**
  String get featurePeerBadge;

  /// No description provided for @featureTeacherTitle.
  ///
  /// In zh, this message translates to:
  /// **'教师/开课查询'**
  String get featureTeacherTitle;

  /// No description provided for @featureTeacherSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查全校任课教师与课程安排'**
  String get featureTeacherSubtitle;

  /// No description provided for @featureTeacherBadge.
  ///
  /// In zh, this message translates to:
  /// **'选课助手'**
  String get featureTeacherBadge;

  /// No description provided for @featureLibraryTitle.
  ///
  /// In zh, this message translates to:
  /// **'图书馆与借阅'**
  String get featureLibraryTitle;

  /// No description provided for @featureLibrarySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'汇文 OPAC 查书与到期提醒'**
  String get featureLibrarySubtitle;

  /// No description provided for @featureLibraryBadge.
  ///
  /// In zh, this message translates to:
  /// **'到期通知'**
  String get featureLibraryBadge;

  /// No description provided for @featurePortalTitle.
  ///
  /// In zh, this message translates to:
  /// **'服务导航黄页'**
  String get featurePortalTitle;

  /// No description provided for @featurePortalSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'WebVPN链接转换与双校区黄页'**
  String get featurePortalSubtitle;

  /// No description provided for @featurePortalBadge.
  ///
  /// In zh, this message translates to:
  /// **'校外直连'**
  String get featurePortalBadge;

  /// No description provided for @featureXgTitle.
  ///
  /// In zh, this message translates to:
  /// **'南理学工+'**
  String get featureXgTitle;

  /// No description provided for @featureXgSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'请假、资助和评优'**
  String get featureXgSubtitle;

  /// No description provided for @featureXgBadge.
  ///
  /// In zh, this message translates to:
  /// **'统一认证'**
  String get featureXgBadge;

  /// No description provided for @featurePanTitle.
  ///
  /// In zh, this message translates to:
  /// **'校园云盘'**
  String get featurePanTitle;

  /// No description provided for @featurePanSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看和下载个人文件'**
  String get featurePanSubtitle;

  /// No description provided for @featurePanBadge.
  ///
  /// In zh, this message translates to:
  /// **'只读'**
  String get featurePanBadge;

  /// No description provided for @featureLabTitle.
  ///
  /// In zh, this message translates to:
  /// **'实验教学'**
  String get featureLabTitle;

  /// No description provided for @featureLabSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'实验课表、成绩和预约'**
  String get featureLabSubtitle;

  /// No description provided for @featureLabBadge.
  ///
  /// In zh, this message translates to:
  /// **'统一认证'**
  String get featureLabBadge;

  /// No description provided for @featureInnovationTitle.
  ///
  /// In zh, this message translates to:
  /// **'大创项目'**
  String get featureInnovationTitle;

  /// No description provided for @featureInnovationSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'选题、立项、中期和结题'**
  String get featureInnovationSubtitle;

  /// No description provided for @featureInnovationBadge.
  ///
  /// In zh, this message translates to:
  /// **'统一认证'**
  String get featureInnovationBadge;

  /// No description provided for @schoolSiteNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录统一认证后即可打开'**
  String get schoolSiteNeedsLogin;

  /// No description provided for @schoolSiteSigningIn.
  ///
  /// In zh, this message translates to:
  /// **'正在登录…'**
  String get schoolSiteSigningIn;

  /// No description provided for @schoolSiteNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'连接失败，请检查网络后重试'**
  String get schoolSiteNetworkError;

  /// No description provided for @schoolSiteOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统暂时无法登录，请稍后重试'**
  String get schoolSiteOpenFailed;

  /// No description provided for @labTasks.
  ///
  /// In zh, this message translates to:
  /// **'实验安排'**
  String get labTasks;

  /// No description provided for @labGrades.
  ///
  /// In zh, this message translates to:
  /// **'成绩'**
  String get labGrades;

  /// No description provided for @labRooms.
  ///
  /// In zh, this message translates to:
  /// **'开放预约'**
  String get labRooms;

  /// No description provided for @labNoCourses.
  ///
  /// In zh, this message translates to:
  /// **'这个学期没有实验课'**
  String get labNoCourses;

  /// No description provided for @labNoTasks.
  ///
  /// In zh, this message translates to:
  /// **'这门课还没有实验安排'**
  String get labNoTasks;

  /// No description provided for @labNoGrades.
  ///
  /// In zh, this message translates to:
  /// **'这里还没有实验成绩'**
  String get labNoGrades;

  /// No description provided for @labNoRooms.
  ///
  /// In zh, this message translates to:
  /// **'目前没有可以预约的实验室'**
  String get labNoRooms;

  /// No description provided for @labBookable.
  ///
  /// In zh, this message translates to:
  /// **'可预约'**
  String get labBookable;

  /// No description provided for @labBook.
  ///
  /// In zh, this message translates to:
  /// **'去预约'**
  String get labBook;

  /// No description provided for @labPreviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'预习报告'**
  String get labPreviewTitle;

  /// No description provided for @labReportTitle.
  ///
  /// In zh, this message translates to:
  /// **'实验报告'**
  String get labReportTitle;

  /// No description provided for @labMessagesTitle.
  ///
  /// In zh, this message translates to:
  /// **'交流互动'**
  String get labMessagesTitle;

  /// No description provided for @labRatingTitle.
  ///
  /// In zh, this message translates to:
  /// **'实验评价'**
  String get labRatingTitle;

  /// No description provided for @labReportEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这里还没有内容，等老师安排好实验后再来看'**
  String get labReportEmpty;

  /// No description provided for @labRequirement.
  ///
  /// In zh, this message translates to:
  /// **'要求'**
  String get labRequirement;

  /// No description provided for @labNotWritten.
  ///
  /// In zh, this message translates to:
  /// **'老师没有填写'**
  String get labNotWritten;

  /// No description provided for @labTeacherFiles.
  ///
  /// In zh, this message translates to:
  /// **'老师的附件'**
  String get labTeacherFiles;

  /// No description provided for @labHandedIn.
  ///
  /// In zh, this message translates to:
  /// **'已交的报告'**
  String get labHandedIn;

  /// No description provided for @labNotHandedIn.
  ///
  /// In zh, this message translates to:
  /// **'还没有提交'**
  String get labNotHandedIn;

  /// No description provided for @labOtherFiles.
  ///
  /// In zh, this message translates to:
  /// **'其他附件'**
  String get labOtherFiles;

  /// No description provided for @labReportBody.
  ///
  /// In zh, this message translates to:
  /// **'报告正文'**
  String get labReportBody;

  /// No description provided for @labState.
  ///
  /// In zh, this message translates to:
  /// **'状态'**
  String get labState;

  /// No description provided for @labScore.
  ///
  /// In zh, this message translates to:
  /// **'项目成绩'**
  String get labScore;

  /// No description provided for @labTotalScore.
  ///
  /// In zh, this message translates to:
  /// **'总成绩'**
  String get labTotalScore;

  /// No description provided for @labTapToPreview.
  ///
  /// In zh, this message translates to:
  /// **'点按预览'**
  String get labTapToPreview;

  /// No description provided for @labTapToDownload.
  ///
  /// In zh, this message translates to:
  /// **'点按下载'**
  String get labTapToDownload;

  /// No description provided for @labDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get labDownload;

  /// No description provided for @labSubmitOnSite.
  ///
  /// In zh, this message translates to:
  /// **'去网页提交'**
  String get labSubmitOnSite;

  /// No description provided for @labNoMessages.
  ///
  /// In zh, this message translates to:
  /// **'还没有消息'**
  String get labNoMessages;

  /// No description provided for @labMessageOnSite.
  ///
  /// In zh, this message translates to:
  /// **'去网页发消息'**
  String get labMessageOnSite;

  /// No description provided for @labRatingGroupSize.
  ///
  /// In zh, this message translates to:
  /// **'每组人数'**
  String get labRatingGroupSize;

  /// No description provided for @labRatingBook.
  ///
  /// In zh, this message translates to:
  /// **'有无实验教材或指导书'**
  String get labRatingBook;

  /// No description provided for @labRatingOptional.
  ///
  /// In zh, this message translates to:
  /// **'选填'**
  String get labRatingOptional;

  /// No description provided for @labRatingSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交评价'**
  String get labRatingSubmit;

  /// No description provided for @labRatingConfirm.
  ///
  /// In zh, this message translates to:
  /// **'提交到学校的实验教学系统？'**
  String get labRatingConfirm;

  /// No description provided for @labRatingIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'请先给每一项打分，并填好每组人数和有无教材'**
  String get labRatingIncomplete;

  /// No description provided for @labRatingDone.
  ///
  /// In zh, this message translates to:
  /// **'评价已提交'**
  String get labRatingDone;

  /// No description provided for @labRatingClosed.
  ///
  /// In zh, this message translates to:
  /// **'这份评价现在不能提交'**
  String get labRatingClosed;

  /// No description provided for @labRatingUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'没能确认学校是否收到，请重新打开这一页或到学校网页查看'**
  String get labRatingUnconfirmed;

  /// No description provided for @pdfTitle.
  ///
  /// In zh, this message translates to:
  /// **'附件预览'**
  String get pdfTitle;

  /// No description provided for @pdfUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'这个文件无法在应用内预览，可以下载后用其他应用打开'**
  String get pdfUnreadable;

  /// No description provided for @labStars.
  ///
  /// In zh, this message translates to:
  /// **'{n} 星'**
  String labStars(int n);

  /// No description provided for @pdfPage.
  ///
  /// In zh, this message translates to:
  /// **'第 {page} / {count} 页'**
  String pdfPage(int page, int count);

  /// No description provided for @innovationProjects.
  ///
  /// In zh, this message translates to:
  /// **'我的项目'**
  String get innovationProjects;

  /// No description provided for @innovationTopics.
  ///
  /// In zh, this message translates to:
  /// **'选题库'**
  String get innovationTopics;

  /// No description provided for @innovationMaterials.
  ///
  /// In zh, this message translates to:
  /// **'资料'**
  String get innovationMaterials;

  /// No description provided for @innovationDeadlines.
  ///
  /// In zh, this message translates to:
  /// **'申报日期'**
  String get innovationDeadlines;

  /// No description provided for @innovationNoProjects.
  ///
  /// In zh, this message translates to:
  /// **'你还没有大创项目，可以到“选题库”看看'**
  String get innovationNoProjects;

  /// No description provided for @innovationStepProposal.
  ///
  /// In zh, this message translates to:
  /// **'立项'**
  String get innovationStepProposal;

  /// No description provided for @innovationStepContract.
  ///
  /// In zh, this message translates to:
  /// **'实施协议'**
  String get innovationStepContract;

  /// No description provided for @innovationStepReports.
  ///
  /// In zh, this message translates to:
  /// **'季度报告'**
  String get innovationStepReports;

  /// No description provided for @innovationStepMidterm.
  ///
  /// In zh, this message translates to:
  /// **'中期检查'**
  String get innovationStepMidterm;

  /// No description provided for @innovationStepConclusion.
  ///
  /// In zh, this message translates to:
  /// **'结题'**
  String get innovationStepConclusion;

  /// No description provided for @innovationExport.
  ///
  /// In zh, this message translates to:
  /// **'导出 PDF'**
  String get innovationExport;

  /// No description provided for @innovationOpen.
  ///
  /// In zh, this message translates to:
  /// **'去办理'**
  String get innovationOpen;

  /// No description provided for @innovationSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索选题名称'**
  String get innovationSearchHint;

  /// No description provided for @innovationFilterBatch.
  ///
  /// In zh, this message translates to:
  /// **'批次'**
  String get innovationFilterBatch;

  /// No description provided for @innovationFilterType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get innovationFilterType;

  /// No description provided for @innovationFilterLevel.
  ///
  /// In zh, this message translates to:
  /// **'级别'**
  String get innovationFilterLevel;

  /// No description provided for @innovationFilterCollege.
  ///
  /// In zh, this message translates to:
  /// **'学院'**
  String get innovationFilterCollege;

  /// No description provided for @innovationFilterAny.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get innovationFilterAny;

  /// No description provided for @innovationChoose.
  ///
  /// In zh, this message translates to:
  /// **'查看并选择'**
  String get innovationChoose;

  /// No description provided for @innovationNoTopics.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的选题'**
  String get innovationNoTopics;

  /// No description provided for @innovationNoMaterials.
  ///
  /// In zh, this message translates to:
  /// **'暂无资料'**
  String get innovationNoMaterials;

  /// No description provided for @schoolSiteTerm.
  ///
  /// In zh, this message translates to:
  /// **'学期'**
  String get schoolSiteTerm;

  /// No description provided for @schoolSiteOpenSite.
  ///
  /// In zh, this message translates to:
  /// **'打开学校网页'**
  String get schoolSiteOpenSite;

  /// No description provided for @schoolSitePageChanged.
  ///
  /// In zh, this message translates to:
  /// **'学校的页面格式有变化，暂时无法显示，可以打开学校网页查看'**
  String get schoolSitePageChanged;

  /// No description provided for @labHours.
  ///
  /// In zh, this message translates to:
  /// **'{n} 学时'**
  String labHours(String n);

  /// No description provided for @labPreviewDue.
  ///
  /// In zh, this message translates to:
  /// **'预习截止 {date}'**
  String labPreviewDue(String date);

  /// No description provided for @labReportDue.
  ///
  /// In zh, this message translates to:
  /// **'报告截止 {date}'**
  String labReportDue(String date);

  /// No description provided for @labUntil.
  ///
  /// In zh, this message translates to:
  /// **'预约截止 {date}'**
  String labUntil(String date);

  /// No description provided for @innovationScore.
  ///
  /// In zh, this message translates to:
  /// **'总分 {score}'**
  String innovationScore(String score);

  /// No description provided for @innovationTopicCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {n} 个选题'**
  String innovationTopicCount(String n);

  /// No description provided for @innovationPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{start} 至 {end}'**
  String innovationPeriod(String start, String end);

  /// No description provided for @innovationReportCount.
  ///
  /// In zh, this message translates to:
  /// **'已交 {done} / {total}'**
  String innovationReportCount(String done, String total);

  /// No description provided for @schoolSiteHttpError.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统暂时无法访问（{status}）'**
  String schoolSiteHttpError(int status);

  /// No description provided for @portalXgSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'学生工作系统，统一认证登录'**
  String get portalXgSubtitle;

  /// No description provided for @portalPanSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'个人文件存储，网站仅支持 HTTP'**
  String get portalPanSubtitle;

  /// No description provided for @xgNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录统一认证后即可打开学工系统'**
  String get xgNeedsLogin;

  /// No description provided for @xgSigningIn.
  ///
  /// In zh, this message translates to:
  /// **'正在登录学工系统…'**
  String get xgSigningIn;

  /// No description provided for @xgNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'连接学工系统失败，请检查网络后重试'**
  String get xgNetworkError;

  /// No description provided for @xgOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'学工系统暂时无法登录，请稍后重试'**
  String get xgOpenFailed;

  /// No description provided for @xgAccountUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'应用内暂不支持这个账号的身份，请用电脑版打开'**
  String get xgAccountUnsupported;

  /// No description provided for @xgHttpError.
  ///
  /// In zh, this message translates to:
  /// **'学工系统暂时无法访问（{status}）'**
  String xgHttpError(int status);

  /// No description provided for @xgDesktopSite.
  ///
  /// In zh, this message translates to:
  /// **'打开电脑版'**
  String get xgDesktopSite;

  /// No description provided for @xgMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get xgMore;

  /// No description provided for @xgTodos.
  ///
  /// In zh, this message translates to:
  /// **'待办'**
  String get xgTodos;

  /// No description provided for @xgNoTodos.
  ///
  /// In zh, this message translates to:
  /// **'没有待办'**
  String get xgNoTodos;

  /// No description provided for @xgTodoCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String xgTodoCount(int count);

  /// No description provided for @xgPartFailed.
  ///
  /// In zh, this message translates to:
  /// **'这部分没有加载出来，下拉可刷新'**
  String get xgPartFailed;

  /// No description provided for @xgFavorites.
  ///
  /// In zh, this message translates to:
  /// **'常用功能'**
  String get xgFavorites;

  /// No description provided for @xgAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get xgAll;

  /// No description provided for @xgAllFunctions.
  ///
  /// In zh, this message translates to:
  /// **'全部功能'**
  String get xgAllFunctions;

  /// No description provided for @xgSearchFunctions.
  ///
  /// In zh, this message translates to:
  /// **'搜索功能'**
  String get xgSearchFunctions;

  /// No description provided for @xgNoFunctions.
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关功能'**
  String get xgNoFunctions;

  /// No description provided for @xgNotices.
  ///
  /// In zh, this message translates to:
  /// **'通知公告'**
  String get xgNotices;

  /// No description provided for @xgNoNotices.
  ///
  /// In zh, this message translates to:
  /// **'没有通知'**
  String get xgNoNotices;

  /// No description provided for @xgUnread.
  ///
  /// In zh, this message translates to:
  /// **'未读'**
  String get xgUnread;

  /// No description provided for @xgUrgent.
  ///
  /// In zh, this message translates to:
  /// **'紧急'**
  String get xgUrgent;

  /// No description provided for @xgAttachments.
  ///
  /// In zh, this message translates to:
  /// **'附件'**
  String get xgAttachments;

  /// No description provided for @xgLinks.
  ///
  /// In zh, this message translates to:
  /// **'相关链接'**
  String get xgLinks;

  /// No description provided for @xgOriginalPage.
  ///
  /// In zh, this message translates to:
  /// **'查看原网页'**
  String get xgOriginalPage;

  /// No description provided for @xgTableHint.
  ///
  /// In zh, this message translates to:
  /// **'左右滑动看其余列'**
  String get xgTableHint;

  /// No description provided for @xgLayoutHint.
  ///
  /// In zh, this message translates to:
  /// **'原文含有图片，这里没有显示'**
  String get xgLayoutHint;

  /// No description provided for @xgUploadMaterial.
  ///
  /// In zh, this message translates to:
  /// **'去上报材料'**
  String get xgUploadMaterial;

  /// No description provided for @xgMeetingTime.
  ///
  /// In zh, this message translates to:
  /// **'会议时间'**
  String get xgMeetingTime;

  /// No description provided for @xgMeetingPlace.
  ///
  /// In zh, this message translates to:
  /// **'会议地点'**
  String get xgMeetingPlace;

  /// No description provided for @leaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'请假申请'**
  String get leaveTitle;

  /// No description provided for @leaveNew.
  ///
  /// In zh, this message translates to:
  /// **'新增请假'**
  String get leaveNew;

  /// No description provided for @leaveEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有请假记录'**
  String get leaveEmpty;

  /// No description provided for @leaveSummary.
  ///
  /// In zh, this message translates to:
  /// **'在校期间共请假 {times} 次，{days} 天 {hours} 小时'**
  String leaveSummary(int times, int days, int hours);

  /// No description provided for @leaveDuration.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天 {hours} 小时 {minutes} 分钟'**
  String leaveDuration(int days, int hours, int minutes);

  /// No description provided for @leaveRenewalTag.
  ///
  /// In zh, this message translates to:
  /// **'续假'**
  String get leaveRenewalTag;

  /// No description provided for @leaveBegin.
  ///
  /// In zh, this message translates to:
  /// **'开始'**
  String get leaveBegin;

  /// No description provided for @leaveEnd.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get leaveEnd;

  /// No description provided for @leaveLength.
  ///
  /// In zh, this message translates to:
  /// **'时长'**
  String get leaveLength;

  /// No description provided for @leavePlace.
  ///
  /// In zh, this message translates to:
  /// **'外出地点'**
  String get leavePlace;

  /// No description provided for @leaveNotOut.
  ///
  /// In zh, this message translates to:
  /// **'未离校'**
  String get leaveNotOut;

  /// No description provided for @leaveReason.
  ///
  /// In zh, this message translates to:
  /// **'请假原因'**
  String get leaveReason;

  /// No description provided for @leaveDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'请假详情'**
  String get leaveDetailTitle;

  /// No description provided for @leaveInfo.
  ///
  /// In zh, this message translates to:
  /// **'请假信息'**
  String get leaveInfo;

  /// No description provided for @leaveOutInfo.
  ///
  /// In zh, this message translates to:
  /// **'离校信息'**
  String get leaveOutInfo;

  /// No description provided for @leaveProgress.
  ///
  /// In zh, this message translates to:
  /// **'审批进度'**
  String get leaveProgress;

  /// No description provided for @leaveStepSent.
  ///
  /// In zh, this message translates to:
  /// **'发起申请'**
  String get leaveStepSent;

  /// No description provided for @leaveStepApproved.
  ///
  /// In zh, this message translates to:
  /// **'审批通过'**
  String get leaveStepApproved;

  /// No description provided for @leaveStepReturned.
  ///
  /// In zh, this message translates to:
  /// **'审批打回'**
  String get leaveStepReturned;

  /// No description provided for @leaveStepRefused.
  ///
  /// In zh, this message translates to:
  /// **'审批未通过'**
  String get leaveStepRefused;

  /// No description provided for @leaveStepResent.
  ///
  /// In zh, this message translates to:
  /// **'重新发起'**
  String get leaveStepResent;

  /// No description provided for @leaveCancel.
  ///
  /// In zh, this message translates to:
  /// **'撤销申请'**
  String get leaveCancel;

  /// No description provided for @leaveCancelAsk.
  ///
  /// In zh, this message translates to:
  /// **'确定要撤销这条请假申请吗？'**
  String get leaveCancelAsk;

  /// No description provided for @leaveCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已撤销'**
  String get leaveCancelled;

  /// No description provided for @leaveEdit.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get leaveEdit;

  /// No description provided for @leaveRenew.
  ///
  /// In zh, this message translates to:
  /// **'续假'**
  String get leaveRenew;

  /// No description provided for @leaveReportBack.
  ///
  /// In zh, this message translates to:
  /// **'销假'**
  String get leaveReportBack;

  /// No description provided for @leaveProof.
  ///
  /// In zh, this message translates to:
  /// **'请假证明'**
  String get leaveProof;

  /// No description provided for @leaveNotOpen.
  ///
  /// In zh, this message translates to:
  /// **'学校目前没有开放请假申请'**
  String get leaveNotOpen;

  /// No description provided for @leaveUnfinishedExists.
  ///
  /// In zh, this message translates to:
  /// **'还有正在审批或未销假的请假，暂时不能再申请'**
  String get leaveUnfinishedExists;

  /// No description provided for @leaveNoTerm.
  ///
  /// In zh, this message translates to:
  /// **'没有取得当前学期，请稍后重试'**
  String get leaveNoTerm;

  /// No description provided for @leaveNoticeTitle.
  ///
  /// In zh, this message translates to:
  /// **'请假须知'**
  String get leaveNoticeTitle;

  /// No description provided for @leaveNoticeRead.
  ///
  /// In zh, this message translates to:
  /// **'已阅读'**
  String get leaveNoticeRead;

  /// No description provided for @leaveNoticeWait.
  ///
  /// In zh, this message translates to:
  /// **'已阅读（{seconds} 秒）'**
  String leaveNoticeWait(int seconds);

  /// No description provided for @leaveFormTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增请假'**
  String get leaveFormTitle;

  /// No description provided for @leaveTerm.
  ///
  /// In zh, this message translates to:
  /// **'学期'**
  String get leaveTerm;

  /// No description provided for @leaveType.
  ///
  /// In zh, this message translates to:
  /// **'请假类型'**
  String get leaveType;

  /// No description provided for @leavePhone.
  ///
  /// In zh, this message translates to:
  /// **'个人手机号'**
  String get leavePhone;

  /// No description provided for @leaveGuardian.
  ///
  /// In zh, this message translates to:
  /// **'监护人姓名'**
  String get leaveGuardian;

  /// No description provided for @leaveGuardianPhone.
  ///
  /// In zh, this message translates to:
  /// **'监护人电话'**
  String get leaveGuardianPhone;

  /// No description provided for @leaveToldGuardian.
  ///
  /// In zh, this message translates to:
  /// **'是否已告知监护人'**
  String get leaveToldGuardian;

  /// No description provided for @leaveYes.
  ///
  /// In zh, this message translates to:
  /// **'是'**
  String get leaveYes;

  /// No description provided for @leaveNo.
  ///
  /// In zh, this message translates to:
  /// **'否'**
  String get leaveNo;

  /// No description provided for @leaveAddress.
  ///
  /// In zh, this message translates to:
  /// **'详细地址'**
  String get leaveAddress;

  /// No description provided for @leaveOutBegin.
  ///
  /// In zh, this message translates to:
  /// **'离校时间'**
  String get leaveOutBegin;

  /// No description provided for @leaveOutEnd.
  ///
  /// In zh, this message translates to:
  /// **'返校时间'**
  String get leaveOutEnd;

  /// No description provided for @leaveTrip.
  ///
  /// In zh, this message translates to:
  /// **'行程说明'**
  String get leaveTrip;

  /// No description provided for @leaveContact.
  ///
  /// In zh, this message translates to:
  /// **'外出联系人'**
  String get leaveContact;

  /// No description provided for @leaveRelation.
  ///
  /// In zh, this message translates to:
  /// **'与本人关系'**
  String get leaveRelation;

  /// No description provided for @leaveContactPhone.
  ///
  /// In zh, this message translates to:
  /// **'联系电话'**
  String get leaveContactPhone;

  /// No description provided for @leaveMaterials.
  ///
  /// In zh, this message translates to:
  /// **'请假材料'**
  String get leaveMaterials;

  /// No description provided for @leaveMaterialsHint.
  ///
  /// In zh, this message translates to:
  /// **'选填，只支持图片，每张不超过 20 MB'**
  String get leaveMaterialsHint;

  /// No description provided for @leaveAddPicture.
  ///
  /// In zh, this message translates to:
  /// **'添加图片'**
  String get leaveAddPicture;

  /// No description provided for @leavePictureRefused.
  ///
  /// In zh, this message translates to:
  /// **'只能添加不超过 20 MB 的图片'**
  String get leavePictureRefused;

  /// No description provided for @leaveChoose.
  ///
  /// In zh, this message translates to:
  /// **'请选择'**
  String get leaveChoose;

  /// No description provided for @leaveRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填写'**
  String get leaveRequired;

  /// No description provided for @leaveBadPhone.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机号或座机号（区号-号码）'**
  String get leaveBadPhone;

  /// No description provided for @leaveIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'还有内容没有填好，请检查标红的地方'**
  String get leaveIncomplete;

  /// No description provided for @leaveEndFirst.
  ///
  /// In zh, this message translates to:
  /// **'请假结束时间应晚于开始时间'**
  String get leaveEndFirst;

  /// No description provided for @leaveBeginPast.
  ///
  /// In zh, this message translates to:
  /// **'请假开始时间应晚于当前时间'**
  String get leaveBeginPast;

  /// No description provided for @leaveTooLate.
  ///
  /// In zh, this message translates to:
  /// **'需要提前 {hours} 小时申请，请修改开始时间'**
  String leaveTooLate(int hours);

  /// No description provided for @leaveOutEndFirst.
  ///
  /// In zh, this message translates to:
  /// **'返校时间应晚于离校时间'**
  String get leaveOutEndFirst;

  /// No description provided for @leaveOutOutside.
  ///
  /// In zh, this message translates to:
  /// **'离校和返校时间应在请假时间内'**
  String get leaveOutOutside;

  /// No description provided for @leaveOverLimit.
  ///
  /// In zh, this message translates to:
  /// **'请假时长已超过 {limit} 天，不能申请'**
  String leaveOverLimit(int limit);

  /// No description provided for @leaveNext.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get leaveNext;

  /// No description provided for @leavePromiseTitle.
  ///
  /// In zh, this message translates to:
  /// **'承诺与签名'**
  String get leavePromiseTitle;

  /// No description provided for @leaveSignHere.
  ///
  /// In zh, this message translates to:
  /// **'请在框内用正楷签名'**
  String get leaveSignHere;

  /// No description provided for @leaveSignAgain.
  ///
  /// In zh, this message translates to:
  /// **'重签'**
  String get leaveSignAgain;

  /// No description provided for @leaveSignMissing.
  ///
  /// In zh, this message translates to:
  /// **'请先签名'**
  String get leaveSignMissing;

  /// No description provided for @leaveApplicant.
  ///
  /// In zh, this message translates to:
  /// **'请假人：{name}'**
  String leaveApplicant(String name);

  /// No description provided for @leaveSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交申请'**
  String get leaveSubmit;

  /// No description provided for @leaveSubmitAsk.
  ///
  /// In zh, this message translates to:
  /// **'提交后会发给辅导员审批，确定提交吗？'**
  String get leaveSubmitAsk;

  /// No description provided for @leaveSubmitting.
  ///
  /// In zh, this message translates to:
  /// **'正在提交…'**
  String get leaveSubmitting;

  /// No description provided for @leaveSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'请假申请已提交'**
  String get leaveSubmitted;

  /// No description provided for @leaveUnknownTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的回复'**
  String get leaveUnknownTitle;

  /// No description provided for @leaveUnknownBody.
  ///
  /// In zh, this message translates to:
  /// **'申请可能已经提交成功。请先在列表里确认，不要重复提交。'**
  String get leaveUnknownBody;

  /// No description provided for @leaveCheckList.
  ///
  /// In zh, this message translates to:
  /// **'去列表确认'**
  String get leaveCheckList;

  /// No description provided for @leaveDiscardTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃填写？'**
  String get leaveDiscardTitle;

  /// No description provided for @leaveDiscardBody.
  ///
  /// In zh, this message translates to:
  /// **'已填写的内容不会保留。'**
  String get leaveDiscardBody;

  /// No description provided for @leaveDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃'**
  String get leaveDiscard;

  /// No description provided for @leaveKeep.
  ///
  /// In zh, this message translates to:
  /// **'继续填写'**
  String get leaveKeep;

  /// No description provided for @panOpenInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get panOpenInBrowser;

  /// No description provided for @panRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get panRefresh;

  /// No description provided for @panRoot.
  ///
  /// In zh, this message translates to:
  /// **'个人文件'**
  String get panRoot;

  /// No description provided for @panInsecureNotice.
  ///
  /// In zh, this message translates to:
  /// **'云盘传输未加密，公共 Wi-Fi 下请谨慎使用'**
  String get panInsecureNotice;

  /// No description provided for @panEmpty.
  ///
  /// In zh, this message translates to:
  /// **'这个文件夹是空的'**
  String get panEmpty;

  /// No description provided for @panNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录统一认证后即可查看云盘文件'**
  String get panNeedsLogin;

  /// No description provided for @panLogin.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get panLogin;

  /// No description provided for @panNotActivated.
  ///
  /// In zh, this message translates to:
  /// **'你还没有开通校园云盘。请在学校的“网盘注册”页面同意开通，再回来重试。'**
  String get panNotActivated;

  /// No description provided for @panMaybeNotActivated.
  ///
  /// In zh, this message translates to:
  /// **'云盘没有接受这个账号。如果还没有开通校园云盘，请先开通再重试。'**
  String get panMaybeNotActivated;

  /// No description provided for @panActivate.
  ///
  /// In zh, this message translates to:
  /// **'去开通'**
  String get panActivate;

  /// No description provided for @panRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get panRetry;

  /// No description provided for @panSignInExpired.
  ///
  /// In zh, this message translates to:
  /// **'统一认证登录已过期，请重新登录'**
  String get panSignInExpired;

  /// No description provided for @panConfigMissing.
  ///
  /// In zh, this message translates to:
  /// **'云盘网站可能已升级，暂时无法在应用内打开'**
  String get panConfigMissing;

  /// No description provided for @panClientRejected.
  ///
  /// In zh, this message translates to:
  /// **'云盘不再接受应用内访问，请在浏览器中使用'**
  String get panClientRejected;

  /// No description provided for @panBadResponse.
  ///
  /// In zh, this message translates to:
  /// **'云盘返回了无法识别的内容'**
  String get panBadResponse;

  /// No description provided for @panHttpError.
  ///
  /// In zh, this message translates to:
  /// **'云盘暂时无法访问（{status}）'**
  String panHttpError(int status);

  /// No description provided for @panNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'连接云盘失败，请检查网络后重试'**
  String get panNetworkError;

  /// No description provided for @panLoadMoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载更多失败，点此重试'**
  String get panLoadMoreFailed;

  /// No description provided for @panDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get panDownload;

  /// No description provided for @panDownloadBusy.
  ///
  /// In zh, this message translates to:
  /// **'请等当前文件下载完成'**
  String get panDownloadBusy;

  /// No description provided for @panNoDownload.
  ///
  /// In zh, this message translates to:
  /// **'没有下载这个文件的权限'**
  String get panNoDownload;

  /// No description provided for @panDownloading.
  ///
  /// In zh, this message translates to:
  /// **'正在下载 {name}'**
  String panDownloading(String name);

  /// No description provided for @panCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get panCancel;

  /// No description provided for @panDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载失败：{name}'**
  String panDownloadFailed(String name);

  /// No description provided for @panIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'文件没有下载完整，请重试'**
  String get panIncomplete;

  /// No description provided for @panSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请检查剩余空间'**
  String get panSaveFailed;

  /// No description provided for @panSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存到 {location}'**
  String panSaved(String location);

  /// No description provided for @panOpenFile.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get panOpenFile;

  /// No description provided for @panClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get panClose;

  /// No description provided for @panNoApp.
  ///
  /// In zh, this message translates to:
  /// **'没有可以打开这个文件的应用'**
  String get panNoApp;

  /// No description provided for @panLeaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在下载'**
  String get panLeaveTitle;

  /// No description provided for @panLeaveBody.
  ///
  /// In zh, this message translates to:
  /// **'离开后会取消当前下载。'**
  String get panLeaveBody;

  /// No description provided for @panLeaveStay.
  ///
  /// In zh, this message translates to:
  /// **'继续下载'**
  String get panLeaveStay;

  /// No description provided for @panLeaveQuit.
  ///
  /// In zh, this message translates to:
  /// **'离开'**
  String get panLeaveQuit;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置与外观'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In zh, this message translates to:
  /// **'账号与同步'**
  String get settingsSectionAccount;

  /// No description provided for @settingsChangeAvatar.
  ///
  /// In zh, this message translates to:
  /// **'更换头像'**
  String get settingsChangeAvatar;

  /// No description provided for @settingsUploadAvatar.
  ///
  /// In zh, this message translates to:
  /// **'上传头像'**
  String get settingsUploadAvatar;

  /// No description provided for @settingsDemoModeTitle.
  ///
  /// In zh, this message translates to:
  /// **'演示体验模式（示例数据）'**
  String get settingsDemoModeTitle;

  /// No description provided for @settingsStudentId.
  ///
  /// In zh, this message translates to:
  /// **'学号：{id}'**
  String settingsStudentId(String id);

  /// No description provided for @settingsLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录教务账号'**
  String get settingsLoggedIn;

  /// No description provided for @settingsDemoModeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'当前数据仅供体验预览，退出后将自动清空示例缓存'**
  String get settingsDemoModeSubtitle;

  /// No description provided for @settingsAvatarTapToChange.
  ///
  /// In zh, this message translates to:
  /// **'点击更换或恢复默认头像'**
  String get settingsAvatarTapToChange;

  /// No description provided for @settingsAvatarTapToUpload.
  ///
  /// In zh, this message translates to:
  /// **'点击上传自定义头像'**
  String get settingsAvatarTapToUpload;

  /// No description provided for @settingsExitDemo.
  ///
  /// In zh, this message translates to:
  /// **'退出演示'**
  String get settingsExitDemo;

  /// No description provided for @settingsLogout.
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get settingsLogout;

  /// No description provided for @settingsSyncBackup.
  ///
  /// In zh, this message translates to:
  /// **'教务同步与本地备份'**
  String get settingsSyncBackup;

  /// No description provided for @settingsSyncBackupSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'同步教务数据、导入导出备份'**
  String get settingsSyncBackupSubtitle;

  /// No description provided for @settingsWidgetsReminders.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件与上课提醒'**
  String get settingsWidgetsReminders;

  /// No description provided for @settingsWidgetsRemindersSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'桌面课程卡片、课前与考前提醒'**
  String get settingsWidgetsRemindersSubtitle;

  /// No description provided for @settingsSectionSemester.
  ///
  /// In zh, this message translates to:
  /// **'学期配置'**
  String get settingsSectionSemester;

  /// No description provided for @settingsSemesterStart.
  ///
  /// In zh, this message translates to:
  /// **'开学第一周周一'**
  String get settingsSemesterStart;

  /// No description provided for @settingsManualSet.
  ///
  /// In zh, this message translates to:
  /// **'手动设置'**
  String get settingsManualSet;

  /// No description provided for @settingsAutoMatched.
  ///
  /// In zh, this message translates to:
  /// **'自动匹配校历'**
  String get settingsAutoMatched;

  /// No description provided for @settingsRestoreAuto.
  ///
  /// In zh, this message translates to:
  /// **'恢复自动'**
  String get settingsRestoreAuto;

  /// No description provided for @settingsTotalWeeks.
  ///
  /// In zh, this message translates to:
  /// **'学期总周数 ({weeks} 周)'**
  String settingsTotalWeeks(int weeks);

  /// No description provided for @settingsWeeksShort.
  ///
  /// In zh, this message translates to:
  /// **'{weeks}周'**
  String settingsWeeksShort(int weeks);

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In zh, this message translates to:
  /// **'语言 / Language'**
  String get settingsSectionLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get languageSystem;

  /// No description provided for @languageZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get languageZh;

  /// No description provided for @languageEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @settingsSectionTheme.
  ///
  /// In zh, this message translates to:
  /// **'主题与配色'**
  String get settingsSectionTheme;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @settingsCourseColorScheme.
  ///
  /// In zh, this message translates to:
  /// **'课程配色方案'**
  String get settingsCourseColorScheme;

  /// No description provided for @settingsSwitchColorScheme.
  ///
  /// In zh, this message translates to:
  /// **'切换课程配色方案'**
  String get settingsSwitchColorScheme;

  /// No description provided for @settingsLiquidGlass.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃效果'**
  String get settingsLiquidGlass;

  /// No description provided for @settingsSectionBackground.
  ///
  /// In zh, this message translates to:
  /// **'背景图片'**
  String get settingsSectionBackground;

  /// No description provided for @settingsChooseBackground.
  ///
  /// In zh, this message translates to:
  /// **'选择背景图片'**
  String get settingsChooseBackground;

  /// No description provided for @settingsNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置'**
  String get settingsNotSet;

  /// No description provided for @settingsBackgroundApply.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get settingsBackgroundApply;

  /// No description provided for @settingsBackgroundSet.
  ///
  /// In zh, this message translates to:
  /// **'已设置'**
  String get settingsBackgroundSet;

  /// No description provided for @settingsBackgroundFailed.
  ///
  /// In zh, this message translates to:
  /// **'背景图片保存失败，请换一张再试'**
  String get settingsBackgroundFailed;

  /// No description provided for @settingsBackgroundOpacity.
  ///
  /// In zh, this message translates to:
  /// **'背景不透明度 ({percent}%)'**
  String settingsBackgroundOpacity(int percent);

  /// No description provided for @settingsSectionApp.
  ///
  /// In zh, this message translates to:
  /// **'应用与更新'**
  String get settingsSectionApp;

  /// No description provided for @settingsInteractiveTour.
  ///
  /// In zh, this message translates to:
  /// **'实操交互引导'**
  String get settingsInteractiveTour;

  /// No description provided for @settingsInteractiveTourSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'跟随高亮提示点击体验各项功能'**
  String get settingsInteractiveTourSubtitle;

  /// No description provided for @settingsFeatureGuide.
  ///
  /// In zh, this message translates to:
  /// **'图文功能导览'**
  String get settingsFeatureGuide;

  /// No description provided for @settingsFeatureGuideSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'浏览六大模块完整说明与操作技巧'**
  String get settingsFeatureGuideSubtitle;

  /// No description provided for @settingsCheckUpdate.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get settingsCheckUpdate;

  /// No description provided for @settingsCurrentVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本 v{version}'**
  String settingsCurrentVersion(String version);

  /// No description provided for @settingsChangelog.
  ///
  /// In zh, this message translates to:
  /// **'更新日志'**
  String get settingsChangelog;

  /// No description provided for @settingsChangelogSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看 v{version} 更新内容'**
  String settingsChangelogSubtitle(String version);

  /// No description provided for @settingsFeedback.
  ///
  /// In zh, this message translates to:
  /// **'意见反馈'**
  String get settingsFeedback;

  /// No description provided for @settingsFeedbackSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'提建议或反馈问题'**
  String get settingsFeedbackSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In zh, this message translates to:
  /// **'关于应用'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'开发者与开源仓库信息'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsAvatarFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册更换头像'**
  String get settingsAvatarFromGallery;

  /// No description provided for @settingsResetAvatar.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认头像'**
  String get settingsResetAvatar;

  /// No description provided for @settingsAvatarResetDone.
  ///
  /// In zh, this message translates to:
  /// **'已恢复默认头像'**
  String get settingsAvatarResetDone;

  /// No description provided for @settingsAvatarTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'头像图片过大，请选择小于 2MB 的图片'**
  String get settingsAvatarTooLarge;

  /// No description provided for @settingsAvatarUpdated.
  ///
  /// In zh, this message translates to:
  /// **'头像已更新'**
  String get settingsAvatarUpdated;

  /// No description provided for @settingsAvatarUploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'上传头像失败: {error}'**
  String settingsAvatarUploadFailed(String error);

  /// No description provided for @settingsLogoutConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定退出当前账号并返回登录页面吗？'**
  String get settingsLogoutConfirm;

  /// No description provided for @settingsLogoutClearCache.
  ///
  /// In zh, this message translates to:
  /// **'同时清空本地缓存的课表、成绩与考试'**
  String get settingsLogoutClearCache;

  /// No description provided for @settingsConfirmLogout.
  ///
  /// In zh, this message translates to:
  /// **'确认退出'**
  String get settingsConfirmLogout;

  /// No description provided for @settingsCheckingUpdate.
  ///
  /// In zh, this message translates to:
  /// **'正在检查最新版本...'**
  String get settingsCheckingUpdate;

  /// No description provided for @settingsUpToDateNoRelease.
  ///
  /// In zh, this message translates to:
  /// **'当前已是最新版本 (v{version})，仓库暂未发布新版本'**
  String settingsUpToDateNoRelease(String version);

  /// No description provided for @settingsUpdateCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败：{error}'**
  String settingsUpdateCheckFailed(String error);

  /// No description provided for @settingsUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'当前已是最新版本 (v{version})'**
  String settingsUpToDate(String version);

  /// No description provided for @settingsFeedbackSent.
  ///
  /// In zh, this message translates to:
  /// **'反馈已发送，感谢你的建议！'**
  String get settingsFeedbackSent;

  /// No description provided for @scoresTitle.
  ///
  /// In zh, this message translates to:
  /// **'成绩与绩点'**
  String get scoresTitle;

  /// No description provided for @scoresPosterTooltip.
  ///
  /// In zh, this message translates to:
  /// **'生成学期总结海报'**
  String get scoresPosterTooltip;

  /// No description provided for @scoresTabCourses.
  ///
  /// In zh, this message translates to:
  /// **'课程成绩'**
  String get scoresTabCourses;

  /// No description provided for @scoresTabCet.
  ///
  /// In zh, this message translates to:
  /// **'四六级'**
  String get scoresTabCet;

  /// No description provided for @scoresTabTranscript.
  ///
  /// In zh, this message translates to:
  /// **'第二成绩单'**
  String get scoresTabTranscript;

  /// No description provided for @stNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录统一认证后即可查看第二成绩单'**
  String get stNeedsLogin;

  /// No description provided for @stNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'连接第二成绩单系统失败，请检查网络后重试'**
  String get stNetworkError;

  /// No description provided for @stOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'第二成绩单暂时无法打开，请稍后重试'**
  String get stOpenFailed;

  /// No description provided for @stHttpError.
  ///
  /// In zh, this message translates to:
  /// **'第二成绩单系统暂时无法访问（{status}）'**
  String stHttpError(int status);

  /// No description provided for @stPageChanged.
  ///
  /// In zh, this message translates to:
  /// **'学校的页面格式有变化，暂时无法显示第二成绩单'**
  String get stPageChanged;

  /// No description provided for @stWebHint.
  ///
  /// In zh, this message translates to:
  /// **'网页版请在浏览器中查看第二成绩单'**
  String get stWebHint;

  /// No description provided for @stCredits.
  ///
  /// In zh, this message translates to:
  /// **'素质发展学分'**
  String get stCredits;

  /// No description provided for @stLevelPass.
  ///
  /// In zh, this message translates to:
  /// **'合格'**
  String get stLevelPass;

  /// No description provided for @stLevelGood.
  ///
  /// In zh, this message translates to:
  /// **'良好'**
  String get stLevelGood;

  /// No description provided for @stLevelExcellent.
  ///
  /// In zh, this message translates to:
  /// **'优秀'**
  String get stLevelExcellent;

  /// No description provided for @stToNext.
  ///
  /// In zh, this message translates to:
  /// **'再得 {credits} 学分可达到{level}'**
  String stToNext(String credits, String level);

  /// No description provided for @stTopReached.
  ///
  /// In zh, this message translates to:
  /// **'已达到最高等级'**
  String get stTopReached;

  /// No description provided for @stTotalHours.
  ///
  /// In zh, this message translates to:
  /// **'累计 {hours} 学时'**
  String stTotalHours(String hours);

  /// No description provided for @stContests.
  ///
  /// In zh, this message translates to:
  /// **'竞赛获奖'**
  String get stContests;

  /// No description provided for @stLabour.
  ///
  /// In zh, this message translates to:
  /// **'劳动实践'**
  String get stLabour;

  /// No description provided for @stExperiments.
  ///
  /// In zh, this message translates to:
  /// **'创新性开放实验'**
  String get stExperiments;

  /// No description provided for @stProjects.
  ///
  /// In zh, this message translates to:
  /// **'综合创新实践'**
  String get stProjects;

  /// No description provided for @stExperimentInfo.
  ///
  /// In zh, this message translates to:
  /// **'{projects} 个项目 · {hours} 学时'**
  String stExperimentInfo(String projects, String hours);

  /// No description provided for @stAverage.
  ///
  /// In zh, this message translates to:
  /// **'平均 {score}'**
  String stAverage(String score);

  /// No description provided for @stActivities.
  ///
  /// In zh, this message translates to:
  /// **'学时清单'**
  String get stActivities;

  /// No description provided for @stNoActivities.
  ///
  /// In zh, this message translates to:
  /// **'还没有认定的活动'**
  String get stNoActivities;

  /// No description provided for @stAllYears.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get stAllYears;

  /// No description provided for @stHours.
  ///
  /// In zh, this message translates to:
  /// **'{hours} 学时'**
  String stHours(String hours);

  /// No description provided for @stYear.
  ///
  /// In zh, this message translates to:
  /// **'{year} 年度'**
  String stYear(String year);

  /// No description provided for @stDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载第二成绩单（PDF）'**
  String get stDownload;

  /// No description provided for @stFileName.
  ///
  /// In zh, this message translates to:
  /// **'第二成绩单.pdf'**
  String get stFileName;

  /// No description provided for @stNote.
  ///
  /// In zh, this message translates to:
  /// **'学校说明：同一成果获多个奖励时，按最高奖励折算学分。'**
  String get stNote;

  /// No description provided for @scoresTabCetCount.
  ///
  /// In zh, this message translates to:
  /// **'四六级 ({count})'**
  String scoresTabCetCount(int count);

  /// No description provided for @scoresListSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 门课程 · {sort}'**
  String scoresListSummary(int count, String sort);

  /// No description provided for @scoresCetEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无四六级 / 等级考试成绩'**
  String get scoresCetEmpty;

  /// No description provided for @scoresCetEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'登录或刷新教务数据后将自动拉取'**
  String get scoresCetEmptyHint;

  /// No description provided for @scoresOverall.
  ///
  /// In zh, this message translates to:
  /// **'总学业表现'**
  String get scoresOverall;

  /// No description provided for @scoresSemesterLabel.
  ///
  /// In zh, this message translates to:
  /// **'{semester} 学期'**
  String scoresSemesterLabel(String semester);

  /// No description provided for @scoresTagFiltered.
  ///
  /// In zh, this message translates to:
  /// **'已筛选'**
  String get scoresTagFiltered;

  /// No description provided for @scoresConversionTable.
  ///
  /// In zh, this message translates to:
  /// **'换算表'**
  String get scoresConversionTable;

  /// No description provided for @scoresGpaOutOf4.
  ///
  /// In zh, this message translates to:
  /// **'绩点 (满4.00)'**
  String get scoresGpaOutOf4;

  /// No description provided for @scoresWeightedAverage.
  ///
  /// In zh, this message translates to:
  /// **'加权均分'**
  String get scoresWeightedAverage;

  /// No description provided for @scoresEarnedCredits.
  ///
  /// In zh, this message translates to:
  /// **'已获学分'**
  String get scoresEarnedCredits;

  /// No description provided for @scoresTotalOf.
  ///
  /// In zh, this message translates to:
  /// **'共{total}'**
  String scoresTotalOf(String total);

  /// No description provided for @scoresPassedCount.
  ///
  /// In zh, this message translates to:
  /// **'通过门数'**
  String get scoresPassedCount;

  /// No description provided for @scoresFailedCount.
  ///
  /// In zh, this message translates to:
  /// **'{count}门未过'**
  String scoresFailedCount(int count);

  /// No description provided for @scoresLevelConversion.
  ///
  /// In zh, this message translates to:
  /// **'等级折算：{standard}'**
  String scoresLevelConversion(String standard);

  /// No description provided for @scoresSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索课程名、代码或成绩'**
  String get scoresSearchHint;

  /// No description provided for @scoresClearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get scoresClearSearch;

  /// No description provided for @scoresSortTooltip.
  ///
  /// In zh, this message translates to:
  /// **'排序方式'**
  String get scoresSortTooltip;

  /// No description provided for @scoresResetFilters.
  ///
  /// In zh, this message translates to:
  /// **'重置筛选'**
  String get scoresResetFilters;

  /// No description provided for @scoresEmptyNoRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无成绩记录'**
  String get scoresEmptyNoRecords;

  /// No description provided for @scoresEmptyNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有符合当前筛选条件的课程'**
  String get scoresEmptyNoMatch;

  /// No description provided for @scoresEmptyImportHint.
  ///
  /// In zh, this message translates to:
  /// **'可在「设置 -> 教务同步与本地备份」中登录教务导入成绩'**
  String get scoresEmptyImportHint;

  /// No description provided for @scoresEmptyAdjustHint.
  ///
  /// In zh, this message translates to:
  /// **'可以尝试调整关键词、学期或课程属性筛选'**
  String get scoresEmptyAdjustHint;

  /// No description provided for @scoresClearFilters.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选条件'**
  String get scoresClearFilters;

  /// No description provided for @scoresAverageShort.
  ///
  /// In zh, this message translates to:
  /// **'均分 {value}'**
  String scoresAverageShort(String value);

  /// No description provided for @scoresCreditsValue.
  ///
  /// In zh, this message translates to:
  /// **'{value}学分'**
  String scoresCreditsValue(String value);

  /// No description provided for @scoresCourseCountShort.
  ///
  /// In zh, this message translates to:
  /// **'{count}门'**
  String scoresCourseCountShort(int count);

  /// No description provided for @scoresGpaValue.
  ///
  /// In zh, this message translates to:
  /// **'绩点 {value}'**
  String scoresGpaValue(String value);

  /// No description provided for @scoresGpaDash.
  ///
  /// In zh, this message translates to:
  /// **'绩点 -'**
  String get scoresGpaDash;

  /// No description provided for @scoresNoGpa.
  ///
  /// In zh, this message translates to:
  /// **'不计绩点'**
  String get scoresNoGpa;

  /// No description provided for @scoresGpaNone.
  ///
  /// In zh, this message translates to:
  /// **'无绩点'**
  String get scoresGpaNone;

  /// No description provided for @scoresDeferred.
  ///
  /// In zh, this message translates to:
  /// **'缓考'**
  String get scoresDeferred;

  /// No description provided for @scoresCetTitle.
  ///
  /// In zh, this message translates to:
  /// **'四六级与等级考试'**
  String get scoresCetTitle;

  /// No description provided for @scoresCet4Best.
  ///
  /// In zh, this message translates to:
  /// **'四级最高'**
  String get scoresCet4Best;

  /// No description provided for @scoresCet6Best.
  ///
  /// In zh, this message translates to:
  /// **'六级最高'**
  String get scoresCet6Best;

  /// No description provided for @scoresCetRecords.
  ///
  /// In zh, this message translates to:
  /// **'考级记录'**
  String get scoresCetRecords;

  /// No description provided for @scoresWritten.
  ///
  /// In zh, this message translates to:
  /// **'笔试 {score}'**
  String scoresWritten(String score);

  /// No description provided for @scoresMachine.
  ///
  /// In zh, this message translates to:
  /// **'机试 {score}'**
  String scoresMachine(String score);

  /// No description provided for @scoresTicket.
  ///
  /// In zh, this message translates to:
  /// **'准考证 {number}'**
  String scoresTicket(String number);

  /// No description provided for @scoresCourseCode.
  ///
  /// In zh, this message translates to:
  /// **'课程号 {code}'**
  String scoresCourseCode(String code);

  /// No description provided for @scoresTwoLevelPass.
  ///
  /// In zh, this message translates to:
  /// **'二级制通过'**
  String get scoresTwoLevelPass;

  /// No description provided for @scoresDetailCredits.
  ///
  /// In zh, this message translates to:
  /// **'学分'**
  String get scoresDetailCredits;

  /// No description provided for @scoresCreditsWithUnit.
  ///
  /// In zh, this message translates to:
  /// **'{value} 学分'**
  String scoresCreditsWithUnit(String value);

  /// No description provided for @scoresDetailEquivScore.
  ///
  /// In zh, this message translates to:
  /// **'等级折合百分制'**
  String get scoresDetailEquivScore;

  /// No description provided for @scoresEquivScoreValue.
  ///
  /// In zh, this message translates to:
  /// **'{score} 分（{standard}）'**
  String scoresEquivScoreValue(String score, String standard);

  /// No description provided for @scoresDetailGpa.
  ///
  /// In zh, this message translates to:
  /// **'课程绩点 (4.00)'**
  String get scoresDetailGpa;

  /// No description provided for @scoresGpaFromJwc.
  ///
  /// In zh, this message translates to:
  /// **'（教务原始绩点）'**
  String get scoresGpaFromJwc;

  /// No description provided for @scoresGpaConverted.
  ///
  /// In zh, this message translates to:
  /// **'（按南理工标准折算）'**
  String get scoresGpaConverted;

  /// No description provided for @scoresGpaNotCounted.
  ///
  /// In zh, this message translates to:
  /// **'不计入绩点（计入已获学分）'**
  String get scoresGpaNotCounted;

  /// No description provided for @scoresDetailCreditPoints.
  ///
  /// In zh, this message translates to:
  /// **'课程学分绩点'**
  String get scoresDetailCreditPoints;

  /// No description provided for @scoresCreditPointsValue.
  ///
  /// In zh, this message translates to:
  /// **'{value}（学分 × 绩点）'**
  String scoresCreditPointsValue(String value);

  /// No description provided for @scoresDetailAttribute.
  ///
  /// In zh, this message translates to:
  /// **'课程属性'**
  String get scoresDetailAttribute;

  /// No description provided for @scoresDetailNature.
  ///
  /// In zh, this message translates to:
  /// **'课程性质'**
  String get scoresDetailNature;

  /// No description provided for @scoresDetailExamType.
  ///
  /// In zh, this message translates to:
  /// **'考试性质'**
  String get scoresDetailExamType;

  /// No description provided for @scoresDetailStatus.
  ///
  /// In zh, this message translates to:
  /// **'当前统计状态'**
  String get scoresDetailStatus;

  /// No description provided for @scoresIncludeHint.
  ///
  /// In zh, this message translates to:
  /// **'勾选的课程计入绩点和均分，学分按全部课程统计'**
  String get scoresIncludeHint;

  /// No description provided for @scoresIncludeSemantics.
  ///
  /// In zh, this message translates to:
  /// **'{name}：计入绩点和均分'**
  String scoresIncludeSemantics(String name);

  /// No description provided for @scoresIncluded.
  ///
  /// In zh, this message translates to:
  /// **'计入绩点和均分'**
  String get scoresIncluded;

  /// No description provided for @scoresExcluded.
  ///
  /// In zh, this message translates to:
  /// **'未勾选，不计入绩点和均分'**
  String get scoresExcluded;

  /// No description provided for @scoresViewRules.
  ///
  /// In zh, this message translates to:
  /// **'查看南理工换算标准'**
  String get scoresViewRules;

  /// No description provided for @scoresRulesTitle.
  ///
  /// In zh, this message translates to:
  /// **'南理工成绩等级与绩点换算'**
  String get scoresRulesTitle;

  /// No description provided for @scoresRulesSource.
  ///
  /// In zh, this message translates to:
  /// **'依据《南京理工大学本科学生管理规定（修订）》4.00 满绩点标准与各学院加权折算规范'**
  String get scoresRulesSource;

  /// No description provided for @scoresTableGrade.
  ///
  /// In zh, this message translates to:
  /// **'等级'**
  String get scoresTableGrade;

  /// No description provided for @scoresTableRange.
  ///
  /// In zh, this message translates to:
  /// **'百分制区间'**
  String get scoresTableRange;

  /// No description provided for @scoresTableGpa.
  ///
  /// In zh, this message translates to:
  /// **'4.0 绩点'**
  String get scoresTableGpa;

  /// No description provided for @scoresTableEquiv.
  ///
  /// In zh, this message translates to:
  /// **'折合均分'**
  String get scoresTableEquiv;

  /// No description provided for @scoresCalcNotes.
  ///
  /// In zh, this message translates to:
  /// **'计算说明'**
  String get scoresCalcNotes;

  /// No description provided for @scoresCalcNotesBody.
  ///
  /// In zh, this message translates to:
  /// **'• 勾选的课程计入绩点和加权均分，通识教育选修课默认不勾选；已获学分和通过门数按全部课程统计。\n• 4.00 绩点严格按南理工阶梯对照表计算（若教务系统成绩行自带绩点，则优先使用教务原始绩点）。\n• 等级成绩按十级制折算均分：优90、优-87、良+83、良80、良-76、中+73、中70、中-66、及格60。\n• 二级制成绩（通过 / 合格 / 免修）：正常计入「已获学分」与「通过门数」，不参与加权均分与绩点分母计算。\n• 「缓考」暂不计入挂科与统计；「不及格 / 未通过 / 缺考」按 0 绩点、0 分计入统计。\n• 重修或补考有多条成绩时，可取消勾选不想计入的那一次，请以学校官方口径为准。'**
  String get scoresCalcNotesBody;

  /// No description provided for @scoresPoints.
  ///
  /// In zh, this message translates to:
  /// **'{value} 分'**
  String scoresPoints(String value);

  /// No description provided for @login46.
  ///
  /// In zh, this message translates to:
  /// **'解析失败: {p0}'**
  String login46(Object p0);

  /// No description provided for @login45.
  ///
  /// In zh, this message translates to:
  /// **'已解析考试 {p0} 场'**
  String login45(Object p0);

  /// No description provided for @login44.
  ///
  /// In zh, this message translates to:
  /// **'已解析四六级/等级成绩 {p0} 条'**
  String login44(Object p0);

  /// No description provided for @login43.
  ///
  /// In zh, this message translates to:
  /// **'已解析成绩 {p0} 条'**
  String login43(Object p0);

  /// No description provided for @login42.
  ///
  /// In zh, this message translates to:
  /// **'已解析课表 {p0} 个时段'**
  String login42(Object p0);

  /// No description provided for @login41.
  ///
  /// In zh, this message translates to:
  /// **'解析导入'**
  String get login41;

  /// No description provided for @login40.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get login40;

  /// No description provided for @login39.
  ///
  /// In zh, this message translates to:
  /// **'粘贴完整 HTML 源码...'**
  String get login39;

  /// No description provided for @login38.
  ///
  /// In zh, this message translates to:
  /// **'考试 (xsksap_list)'**
  String get login38;

  /// No description provided for @login37.
  ///
  /// In zh, this message translates to:
  /// **'四六级/等级成绩 (djkscj_list)'**
  String get login37;

  /// No description provided for @login36.
  ///
  /// In zh, this message translates to:
  /// **'成绩 (cjcx_list)'**
  String get login36;

  /// No description provided for @login35.
  ///
  /// In zh, this message translates to:
  /// **'课表 (xskb_list.do)'**
  String get login35;

  /// No description provided for @login34.
  ///
  /// In zh, this message translates to:
  /// **'粘贴教务页面 HTML'**
  String get login34;

  /// No description provided for @login33.
  ///
  /// In zh, this message translates to:
  /// **'导入'**
  String get login33;

  /// No description provided for @login32.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get login32;

  /// No description provided for @login31.
  ///
  /// In zh, this message translates to:
  /// **'导入抓包 Cookie'**
  String get login31;

  /// No description provided for @login30.
  ///
  /// In zh, this message translates to:
  /// **'清除 Cookie'**
  String get login30;

  /// No description provided for @login29.
  ///
  /// In zh, this message translates to:
  /// **'粘贴教务 HTML 联调'**
  String get login29;

  /// No description provided for @login28.
  ///
  /// In zh, this message translates to:
  /// **'导入抓包 Cookie'**
  String get login28;

  /// No description provided for @login27.
  ///
  /// In zh, this message translates to:
  /// **'联调辅助（Cookie / HTML 离线导入）'**
  String get login27;

  /// No description provided for @login26.
  ///
  /// In zh, this message translates to:
  /// **'可选反代地址（留空则直连学校服务）'**
  String get login26;

  /// No description provided for @login25.
  ///
  /// In zh, this message translates to:
  /// **'高级选项'**
  String get login25;

  /// No description provided for @login24.
  ///
  /// In zh, this message translates to:
  /// **'复用已有 Cookie 直接刷新'**
  String get login24;

  /// No description provided for @login23.
  ///
  /// In zh, this message translates to:
  /// **'免登录体验演示模式（全功能示例数据）'**
  String get login23;

  /// No description provided for @login22.
  ///
  /// In zh, this message translates to:
  /// **'已进入演示模式，可在“设置 → 退出演示模式”随时切换真实登录'**
  String get login22;

  /// No description provided for @login21.
  ///
  /// In zh, this message translates to:
  /// **'重新登录并同步'**
  String get login21;

  /// No description provided for @login20.
  ///
  /// In zh, this message translates to:
  /// **'登录并进入课表'**
  String get login20;

  /// No description provided for @loginDirectSignIn.
  ///
  /// In zh, this message translates to:
  /// **'一键登录并同步'**
  String get loginDirectSignIn;

  /// No description provided for @loginDirectResync.
  ///
  /// In zh, this message translates to:
  /// **'一键重登并同步'**
  String get loginDirectResync;

  /// No description provided for @loginRememberPassword.
  ///
  /// In zh, this message translates to:
  /// **'记住密码'**
  String get loginRememberPassword;

  /// No description provided for @loginRememberPasswordHint.
  ///
  /// In zh, this message translates to:
  /// **'使用本机硬件安全区加密保存，下次可直接一键登录'**
  String get loginRememberPasswordHint;

  /// No description provided for @login19.
  ///
  /// In zh, this message translates to:
  /// **'正在验证并同步...'**
  String get login19;

  /// No description provided for @login18.
  ///
  /// In zh, this message translates to:
  /// **'考试'**
  String get login18;

  /// No description provided for @login17.
  ///
  /// In zh, this message translates to:
  /// **'成绩'**
  String get login17;

  /// No description provided for @login16.
  ///
  /// In zh, this message translates to:
  /// **'课表'**
  String get login16;

  /// No description provided for @login15.
  ///
  /// In zh, this message translates to:
  /// **'仅保存在本机硬件安全区，触发验证码时立即暂停并通知手动确认'**
  String get login15;

  /// No description provided for @login14.
  ///
  /// In zh, this message translates to:
  /// **'启用后台自动同步（Keystore 硬件加密）'**
  String get login14;

  /// No description provided for @login11.
  ///
  /// In zh, this message translates to:
  /// **'点击左侧图片可刷新验证码'**
  String get login11;

  /// No description provided for @login10.
  ///
  /// In zh, this message translates to:
  /// **'图形验证码'**
  String get login10;

  /// No description provided for @login9.
  ///
  /// In zh, this message translates to:
  /// **'获取验证码'**
  String get login9;

  /// No description provided for @login8.
  ///
  /// In zh, this message translates to:
  /// **'点击图片刷新验证码'**
  String get login8;

  /// No description provided for @login7.
  ///
  /// In zh, this message translates to:
  /// **'密码（仅本地 AES 加密提交至学校服务器）'**
  String get login7;

  /// No description provided for @login6.
  ///
  /// In zh, this message translates to:
  /// **'学号 (统一身份认证)'**
  String get login6;

  /// No description provided for @login5.
  ///
  /// In zh, this message translates to:
  /// **'研究生系统'**
  String get login5;

  /// No description provided for @login4.
  ///
  /// In zh, this message translates to:
  /// **'本科教务 (bkjw)'**
  String get login4;

  /// No description provided for @login3.
  ///
  /// In zh, this message translates to:
  /// **'请使用南京理工大学统一身份认证登录后同步课表'**
  String get login3;

  /// No description provided for @login2.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 JJYY课表'**
  String get login2;

  /// No description provided for @login1.
  ///
  /// In zh, this message translates to:
  /// **'教务账号同步'**
  String get login1;

  /// No description provided for @login0.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表 · 账号登录'**
  String get login0;

  /// No description provided for @backup33.
  ///
  /// In zh, this message translates to:
  /// **'导出 ICS 失败: {p0}'**
  String backup33(Object p0);

  /// No description provided for @backup32.
  ///
  /// In zh, this message translates to:
  /// **'ICS 日历文件已保存'**
  String get backup32;

  /// No description provided for @backup31.
  ///
  /// In zh, this message translates to:
  /// **'导出 ICS 日历'**
  String get backup31;

  /// No description provided for @backup30.
  ///
  /// In zh, this message translates to:
  /// **'恢复备份失败: {p0}'**
  String backup30(Object p0);

  /// No description provided for @backup29.
  ///
  /// In zh, this message translates to:
  /// **'导出备份失败: {p0}'**
  String backup29(Object p0);

  /// No description provided for @backup28.
  ///
  /// In zh, this message translates to:
  /// **'备份文件已保存'**
  String get backup28;

  /// No description provided for @backup27.
  ///
  /// In zh, this message translates to:
  /// **'导出 JJYY课表 备份'**
  String get backup27;

  /// No description provided for @backup26.
  ///
  /// In zh, this message translates to:
  /// **'已从备份恢复所有数据'**
  String get backup26;

  /// No description provided for @backup25.
  ///
  /// In zh, this message translates to:
  /// **'导入失败: {p0}'**
  String backup25(Object p0);

  /// No description provided for @backup24.
  ///
  /// In zh, this message translates to:
  /// **'导入成功：共 {p0} 个课程时段'**
  String backup24(Object p0);

  /// No description provided for @backup23.
  ///
  /// In zh, this message translates to:
  /// **'从本地备份还原'**
  String get backup23;

  /// No description provided for @backup22.
  ///
  /// In zh, this message translates to:
  /// **'恢复备份'**
  String get backup22;

  /// No description provided for @backup21.
  ///
  /// In zh, this message translates to:
  /// **'保存全部本地数据'**
  String get backup21;

  /// No description provided for @backup20.
  ///
  /// In zh, this message translates to:
  /// **'导出备份'**
  String get backup20;

  /// No description provided for @backup19.
  ///
  /// In zh, this message translates to:
  /// **'ICS 含课程与考试'**
  String get backup19;

  /// No description provided for @backup18.
  ///
  /// In zh, this message translates to:
  /// **'导出日历'**
  String get backup18;

  /// No description provided for @backup17.
  ///
  /// In zh, this message translates to:
  /// **'教务 XLS / HTML'**
  String get backup17;

  /// No description provided for @backup16.
  ///
  /// In zh, this message translates to:
  /// **'导入课表'**
  String get backup16;

  /// No description provided for @backup15.
  ///
  /// In zh, this message translates to:
  /// **'数据管理与迁移'**
  String get backup15;

  /// No description provided for @backup14.
  ///
  /// In zh, this message translates to:
  /// **'快速刷新'**
  String get backup14;

  /// No description provided for @backup13.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get backup13;

  /// No description provided for @backup12.
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get backup12;

  /// No description provided for @backup11.
  ///
  /// In zh, this message translates to:
  /// **'失效'**
  String get backup11;

  /// No description provided for @backup10.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败'**
  String get backup10;

  /// No description provided for @backup9.
  ///
  /// In zh, this message translates to:
  /// **'同步教务数据'**
  String get backup9;

  /// No description provided for @backup8.
  ///
  /// In zh, this message translates to:
  /// **'考试'**
  String get backup8;

  /// No description provided for @backup7.
  ///
  /// In zh, this message translates to:
  /// **'成绩'**
  String get backup7;

  /// No description provided for @backup6.
  ///
  /// In zh, this message translates to:
  /// **'课程'**
  String get backup6;

  /// No description provided for @backup5.
  ///
  /// In zh, this message translates to:
  /// **'南理工教务同步'**
  String get backup5;

  /// No description provided for @backup4.
  ///
  /// In zh, this message translates to:
  /// **'演示模式下不可导入、恢复或上传备份，以免演示数据覆盖你的真实数据。登录真实账号或退出演示后即可使用。'**
  String get backup4;

  /// No description provided for @backup3.
  ///
  /// In zh, this message translates to:
  /// **'教务同步与本地备份'**
  String get backup3;

  /// No description provided for @backup2.
  ///
  /// In zh, this message translates to:
  /// **'上次同步 {p0}'**
  String backup2(Object p0);

  /// No description provided for @backup1.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证 · 课表 / 成绩 / 考试'**
  String get backup1;

  /// No description provided for @backup0.
  ///
  /// In zh, this message translates to:
  /// **'学号: {p0}'**
  String backup0(Object p0);

  /// No description provided for @diag4.
  ///
  /// In zh, this message translates to:
  /// **'暂无诊断记录'**
  String get diag4;

  /// No description provided for @startupErrorTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用没能启动'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorBody.
  ///
  /// In zh, this message translates to:
  /// **'课表等数据仍保存在本机。请重试；如果一直失败，请复制下面的信息发给开发者。'**
  String get startupErrorBody;

  /// No description provided for @startupErrorRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get startupErrorRetry;

  /// No description provided for @startupErrorCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制错误信息'**
  String get startupErrorCopy;

  /// No description provided for @diag3.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get diag3;

  /// No description provided for @diag2.
  ///
  /// In zh, this message translates to:
  /// **'已复制脱敏日志到剪贴板'**
  String get diag2;

  /// No description provided for @diag1.
  ///
  /// In zh, this message translates to:
  /// **'复制全部日志'**
  String get diag1;

  /// No description provided for @diag0.
  ///
  /// In zh, this message translates to:
  /// **'诊断日志（已脱敏）'**
  String get diag0;

  /// No description provided for @customNameMissing.
  ///
  /// In zh, this message translates to:
  /// **'请输入课程名称'**
  String get customNameMissing;

  /// No description provided for @customWeeksInvalid.
  ///
  /// In zh, this message translates to:
  /// **'无法识别周次，请按示例填写'**
  String get customWeeksInvalid;

  /// No description provided for @custom39.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get custom39;

  /// No description provided for @custom38.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get custom38;

  /// No description provided for @custom37.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节 ({p1}-{p2})'**
  String custom37(Object p0, Object p1, Object p2);

  /// No description provided for @custom36.
  ///
  /// In zh, this message translates to:
  /// **'中午 ({p0}-{p1})'**
  String custom36(Object p0, Object p1);

  /// No description provided for @custom35.
  ///
  /// In zh, this message translates to:
  /// **'结束节'**
  String get custom35;

  /// No description provided for @custom34.
  ///
  /// In zh, this message translates to:
  /// **'中午 ({p0}-{p1})'**
  String custom34(Object p0, Object p1);

  /// No description provided for @custom33.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节 ({p1}-{p2})'**
  String custom33(Object p0, Object p1, Object p2);

  /// No description provided for @custom32.
  ///
  /// In zh, this message translates to:
  /// **'开始节'**
  String get custom32;

  /// No description provided for @custom24.
  ///
  /// In zh, this message translates to:
  /// **'星期'**
  String get custom24;

  /// No description provided for @custom23.
  ///
  /// In zh, this message translates to:
  /// **'课程编号（用于自动分类）'**
  String get custom23;

  /// No description provided for @custom22.
  ///
  /// In zh, this message translates to:
  /// **'例如：1-16(周) 或 1-15单'**
  String get custom22;

  /// No description provided for @custom21.
  ///
  /// In zh, this message translates to:
  /// **'上课周次'**
  String get custom21;

  /// No description provided for @custom20.
  ///
  /// In zh, this message translates to:
  /// **'任课教师'**
  String get custom20;

  /// No description provided for @custom19.
  ///
  /// In zh, this message translates to:
  /// **'上课教室'**
  String get custom19;

  /// No description provided for @custom18.
  ///
  /// In zh, this message translates to:
  /// **'课程名称 *'**
  String get custom18;

  /// No description provided for @custom17.
  ///
  /// In zh, this message translates to:
  /// **'编辑自定义课程'**
  String get custom17;

  /// No description provided for @custom16.
  ///
  /// In zh, this message translates to:
  /// **'新增自定义课程'**
  String get custom16;

  /// No description provided for @custom14.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周 {p1}'**
  String custom14(Object p0, Object p1);

  /// No description provided for @custom13.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周 -> 第{p1}周 {p2}'**
  String custom13(Object p0, Object p1, Object p2);

  /// No description provided for @custom12.
  ///
  /// In zh, this message translates to:
  /// **'暂无停课或调课记录\n可在课表点击任意课程卡片发起调课'**
  String get custom12;

  /// No description provided for @custom4.
  ///
  /// In zh, this message translates to:
  /// **'暂无自定义课程，点击右下角添加'**
  String get custom4;

  /// No description provided for @custom3.
  ///
  /// In zh, this message translates to:
  /// **'添加课程'**
  String get custom3;

  /// No description provided for @custom2.
  ///
  /// In zh, this message translates to:
  /// **'调课 / 停课记录'**
  String get custom2;

  /// No description provided for @custom1.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程'**
  String get custom1;

  /// No description provided for @custom0.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程与调课'**
  String get custom0;

  /// No description provided for @fullscr1.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 周全屏课表'**
  String fullscr1(Object p0);

  /// No description provided for @fullscr0.
  ///
  /// In zh, this message translates to:
  /// **'学期全屏课表'**
  String get fullscr0;

  /// No description provided for @remind96.
  ///
  /// In zh, this message translates to:
  /// **'添加到桌面'**
  String get remind96;

  /// No description provided for @remind95.
  ///
  /// In zh, this message translates to:
  /// **'再添加'**
  String get remind95;

  /// No description provided for @remind94.
  ///
  /// In zh, this message translates to:
  /// **'已在桌面添加 {p0} 个'**
  String remind94(Object p0);

  /// No description provided for @remind93.
  ///
  /// In zh, this message translates to:
  /// **'打开电池优化设置'**
  String get remind93;

  /// No description provided for @remind92.
  ///
  /// In zh, this message translates to:
  /// **'打开应用权限页'**
  String get remind92;

  /// No description provided for @remind91.
  ///
  /// In zh, this message translates to:
  /// **'• 系统通用：将「JJYY课表」设为“不限制/无限制”电池策略。\n• 小米澎湃/MIUI：应用信息 → 省电策略 → 无限制；开启自启动。\n• 华为鸿蒙/OPPO/vivo：电池/耗电管理 → 允许完全后台行为与关联启动。'**
  String get remind91;

  /// No description provided for @remind90.
  ///
  /// In zh, this message translates to:
  /// **'系统后台运行优化指南'**
  String get remind90;

  /// No description provided for @remind89.
  ///
  /// In zh, this message translates to:
  /// **'仅 Android 真机支持实况进度通知'**
  String get remind89;

  /// No description provided for @remind88.
  ///
  /// In zh, this message translates to:
  /// **'已发送实况课程进度通知预览'**
  String get remind88;

  /// No description provided for @remind87.
  ///
  /// In zh, this message translates to:
  /// **'立即展示一条实时课程进度条通知检验效果'**
  String get remind87;

  /// No description provided for @remind86.
  ///
  /// In zh, this message translates to:
  /// **'发送实况课程进度预览'**
  String get remind86;

  /// No description provided for @remind85.
  ///
  /// In zh, this message translates to:
  /// **'上课期间在状态栏与通知栏常驻显示当前课程进度与剩余时间（Android 7-15 自动兼容进度条样式）'**
  String get remind85;

  /// No description provided for @remind84.
  ///
  /// In zh, this message translates to:
  /// **'Android 16 实况课程进度通知'**
  String get remind84;

  /// No description provided for @remind83.
  ///
  /// In zh, this message translates to:
  /// **'小米/OPPO/vivo/华为后台限制关闭说明与快捷入口'**
  String get remind83;

  /// No description provided for @remind82.
  ///
  /// In zh, this message translates to:
  /// **'忽略电池优化与国产 ROM 保活指南'**
  String get remind82;

  /// No description provided for @remind81.
  ///
  /// In zh, this message translates to:
  /// **'仅 Android 真机支持 WorkManager 调度'**
  String get remind81;

  /// No description provided for @remind80.
  ///
  /// In zh, this message translates to:
  /// **'已触发后台同步任务，稍后下拉刷新状态即可查看结果'**
  String get remind80;

  /// No description provided for @remind79.
  ///
  /// In zh, this message translates to:
  /// **'提交 WorkManager 一次性联网任务检验后台同步'**
  String get remind79;

  /// No description provided for @remind78.
  ///
  /// In zh, this message translates to:
  /// **'立即触发一次后台同步任务'**
  String get remind78;

  /// No description provided for @remind77.
  ///
  /// In zh, this message translates to:
  /// **'清除凭据'**
  String get remind77;

  /// No description provided for @remind76.
  ///
  /// In zh, this message translates to:
  /// **'已清除 Keystore 中的后台凭据'**
  String get remind76;

  /// No description provided for @remind75.
  ///
  /// In zh, this message translates to:
  /// **'在“教务同步”页面登录时勾选即可安全托管'**
  String get remind75;

  /// No description provided for @remind74.
  ///
  /// In zh, this message translates to:
  /// **'最近后台同步：{p0} · {p1}'**
  String remind74(Object p0, Object p1);

  /// No description provided for @remind73.
  ///
  /// In zh, this message translates to:
  /// **'未保存后台重登密码（仅复用 Cookie）'**
  String get remind73;

  /// No description provided for @remind72.
  ///
  /// In zh, this message translates to:
  /// **'Keystore 硬件加密凭据已保存'**
  String get remind72;

  /// No description provided for @remind71.
  ///
  /// In zh, this message translates to:
  /// **'调停课、换教室或周次变动时通知并写入变动记录'**
  String get remind71;

  /// No description provided for @remind70.
  ///
  /// In zh, this message translates to:
  /// **'课表变动推送通知'**
  String get remind70;

  /// No description provided for @remind69.
  ///
  /// In zh, this message translates to:
  /// **'教务系统新增考场与座位安排后立即提醒'**
  String get remind69;

  /// No description provided for @remind68.
  ///
  /// In zh, this message translates to:
  /// **'新排考试推送通知'**
  String get remind68;

  /// No description provided for @remind67.
  ///
  /// In zh, this message translates to:
  /// **'教务录入新课程成绩后立即推送高优先级提醒'**
  String get remind67;

  /// No description provided for @remind66.
  ///
  /// In zh, this message translates to:
  /// **'新出成绩推送通知'**
  String get remind66;

  /// No description provided for @remind65.
  ///
  /// In zh, this message translates to:
  /// **'每{p0}小时'**
  String remind65(Object p0);

  /// No description provided for @remind64.
  ///
  /// In zh, this message translates to:
  /// **'后台同步周期（联网时执行）'**
  String get remind64;

  /// No description provided for @remind63.
  ///
  /// In zh, this message translates to:
  /// **'利用 WorkManager 后台静默同步；若触发验证码会立即暂停并推送通知，绝不死循环重试'**
  String get remind63;

  /// No description provided for @remind62.
  ///
  /// In zh, this message translates to:
  /// **'演示模式下无法启用教务后台同步，请退出并使用真实学号登录'**
  String get remind62;

  /// No description provided for @remind61.
  ///
  /// In zh, this message translates to:
  /// **'定时后台拉取成绩与考试'**
  String get remind61;

  /// No description provided for @remind60.
  ///
  /// In zh, this message translates to:
  /// **'后台自动同步与新成绩/考试通知'**
  String get remind60;

  /// No description provided for @remind59.
  ///
  /// In zh, this message translates to:
  /// **'提前{p0}分钟'**
  String remind59(Object p0);

  /// No description provided for @remind58.
  ///
  /// In zh, this message translates to:
  /// **'开考前提醒（提前 {p0} 分钟）'**
  String remind58(Object p0);

  /// No description provided for @remind57.
  ///
  /// In zh, this message translates to:
  /// **'提前核对证件、文具与考场'**
  String get remind57;

  /// No description provided for @remind56.
  ///
  /// In zh, this message translates to:
  /// **'考前一天晚上 20:00 预提醒'**
  String get remind56;

  /// No description provided for @remind55.
  ///
  /// In zh, this message translates to:
  /// **'推送考试时间、考场地点与座位号'**
  String get remind55;

  /// No description provided for @remind54.
  ///
  /// In zh, this message translates to:
  /// **'开启考试提醒'**
  String get remind54;

  /// No description provided for @remind53.
  ///
  /// In zh, this message translates to:
  /// **'考试倒计时提醒'**
  String get remind53;

  /// No description provided for @remind52.
  ///
  /// In zh, this message translates to:
  /// **'勾选不想接收课前提醒的课程'**
  String get remind52;

  /// No description provided for @remind50.
  ///
  /// In zh, this message translates to:
  /// **'提前{p0}分钟'**
  String remind50(Object p0);

  /// No description provided for @remind49.
  ///
  /// In zh, this message translates to:
  /// **'提前提醒时间（当前：提前 {p0} 分钟）'**
  String remind49(Object p0);

  /// No description provided for @remind48.
  ///
  /// In zh, this message translates to:
  /// **'自动跳过无课周次与手动停课周次'**
  String get remind48;

  /// No description provided for @remind47.
  ///
  /// In zh, this message translates to:
  /// **'开启课前提醒'**
  String get remind47;

  /// No description provided for @remind46.
  ///
  /// In zh, this message translates to:
  /// **'上课前本地提醒'**
  String get remind46;

  /// No description provided for @remind45.
  ///
  /// In zh, this message translates to:
  /// **'发送失败，请先允许通知权限（仅支持 Android 端）'**
  String get remind45;

  /// No description provided for @remind44.
  ///
  /// In zh, this message translates to:
  /// **'测试通知已发送，请查看系统通知栏'**
  String get remind44;

  /// No description provided for @remind43.
  ///
  /// In zh, this message translates to:
  /// **'立即检验当前通知栏与点击跳转是否正常'**
  String get remind43;

  /// No description provided for @remind42.
  ///
  /// In zh, this message translates to:
  /// **'发送测试提醒通知'**
  String get remind42;

  /// No description provided for @remind41.
  ///
  /// In zh, this message translates to:
  /// **'去设置'**
  String get remind41;

  /// No description provided for @remind40.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get remind40;

  /// No description provided for @remind39.
  ///
  /// In zh, this message translates to:
  /// **'未授予时将自动降级为非精确省电调度'**
  String get remind39;

  /// No description provided for @remind38.
  ///
  /// In zh, this message translates to:
  /// **'已授权准点闹钟调度'**
  String get remind38;

  /// No description provided for @remind37.
  ///
  /// In zh, this message translates to:
  /// **'精确闹钟权限（准点触发）'**
  String get remind37;

  /// No description provided for @remind36.
  ///
  /// In zh, this message translates to:
  /// **'去开启'**
  String get remind36;

  /// No description provided for @remind35.
  ///
  /// In zh, this message translates to:
  /// **'未开启通知权限，点击授权'**
  String get remind35;

  /// No description provided for @remind34.
  ///
  /// In zh, this message translates to:
  /// **'已允许发送上课与考试提醒'**
  String get remind34;

  /// No description provided for @remind33.
  ///
  /// In zh, this message translates to:
  /// **'检查中...'**
  String get remind33;

  /// No description provided for @remind32.
  ///
  /// In zh, this message translates to:
  /// **'系统通知权限'**
  String get remind32;

  /// No description provided for @remind31.
  ///
  /// In zh, this message translates to:
  /// **'系统通知与闹钟权限'**
  String get remind31;

  /// No description provided for @remind30.
  ///
  /// In zh, this message translates to:
  /// **'请在 Android 真机上添加桌面小组件'**
  String get remind30;

  /// No description provided for @remind29.
  ///
  /// In zh, this message translates to:
  /// **'已刷新桌面小组件快照'**
  String get remind29;

  /// No description provided for @remind28.
  ///
  /// In zh, this message translates to:
  /// **'同步最新课表、调课与近期考试倒计时'**
  String get remind28;

  /// No description provided for @remind27.
  ///
  /// In zh, this message translates to:
  /// **'立即刷新全部桌面小组件'**
  String get remind27;

  /// No description provided for @remind26.
  ///
  /// In zh, this message translates to:
  /// **'同步应用的深浅色模式与当前课表强调色'**
  String get remind26;

  /// No description provided for @remind25.
  ///
  /// In zh, this message translates to:
  /// **'小组件跟随主题配色'**
  String get remind25;

  /// No description provided for @remind24.
  ///
  /// In zh, this message translates to:
  /// **'开启“桌面快捷方式”权限与各品牌手机桌面入口指引'**
  String get remind24;

  /// No description provided for @remind23.
  ///
  /// In zh, this message translates to:
  /// **'无法添加或找不到小组件？查看解决指南'**
  String get remind23;

  /// No description provided for @remind22.
  ///
  /// In zh, this message translates to:
  /// **'找不到小组件？'**
  String get remind22;

  /// No description provided for @remind21.
  ///
  /// In zh, this message translates to:
  /// **'Android 桌面小组件'**
  String get remind21;

  /// No description provided for @remind20.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件与上课提醒'**
  String get remind20;

  /// No description provided for @remind19.
  ///
  /// In zh, this message translates to:
  /// **'方法二：从{p0}手动添加'**
  String remind19(Object p0);

  /// No description provided for @remind18.
  ///
  /// In zh, this message translates to:
  /// **'去开启“桌面快捷方式”权限'**
  String get remind18;

  /// No description provided for @remind17.
  ///
  /// In zh, this message translates to:
  /// **'在打开的权限管理页中，找到「桌面快捷方式 / 创建桌面快捷方式」并设为「始终允许」，返回后再次点击「添加到桌面」。'**
  String get remind17;

  /// No description provided for @remind16.
  ///
  /// In zh, this message translates to:
  /// **'方法一：一键开启「桌面快捷方式」权限'**
  String get remind16;

  /// No description provided for @remind14.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件添加指引'**
  String get remind14;

  /// No description provided for @remind13.
  ///
  /// In zh, this message translates to:
  /// **'未弹出系统添加框？2 步解决'**
  String get remind13;

  /// No description provided for @remind12.
  ///
  /// In zh, this message translates to:
  /// **'1. 若应用内添加被系统拦截，请先点击下方按钮在应用权限中允许「桌面快捷方式」；\n2. 也可回到桌面双指捏合或长按空白处 → 选择「小组件 / 窗口小工具 / 安卓小组件」→ 搜索或下滑找到「JJYY课表」拖入桌面；\n3. 若提示桌面空间不足，请先切换到有空位的桌面页。'**
  String get remind12;

  /// No description provided for @remind11.
  ///
  /// In zh, this message translates to:
  /// **'当前手机桌面'**
  String get remind11;

  /// No description provided for @remind10.
  ///
  /// In zh, this message translates to:
  /// **'1. 回到手机桌面双指捏合，点底部「窗口小工具」（部分机型需在「服务卡片」页最底部点「经典小工具 / 安卓小组件」）；\n2. 找到「JJYY课表」并选择样式添加。'**
  String get remind10;

  /// No description provided for @remind9.
  ///
  /// In zh, this message translates to:
  /// **'华为鸿蒙 / 荣耀 MagicOS'**
  String get remind9;

  /// No description provided for @remind8.
  ///
  /// In zh, this message translates to:
  /// **'1. 回到手机桌面双指捏合，点击左上角「+」；\n2. 下滑到系统卡片底部的「其他 / 安卓小组件」；\n3. 找到「JJYY课表」并点击或拖到桌面。'**
  String get remind8;

  /// No description provided for @remind7.
  ///
  /// In zh, this message translates to:
  /// **'OPPO / 一加 / 真我 ColorOS'**
  String get remind7;

  /// No description provided for @remind6.
  ///
  /// In zh, this message translates to:
  /// **'1. 回到手机桌面双指捏合或长按空白处，打开「原子组件」；\n2. 一直滑到底部，进入「传统小组件 / 安卓小组件」；\n3. 找到「JJYY课表」并拖放至桌面。'**
  String get remind6;

  /// No description provided for @remind5.
  ///
  /// In zh, this message translates to:
  /// **'1. 回到手机桌面双指捏合，点击「添加小部件」；\n2. 右上角直接搜索「JJYY」，或滑到最底部点「支持小部件的应用 / 安卓小部件」；\n3. 找到「JJYY课表」并选择对应尺寸拖到桌面。'**
  String get remind5;

  /// No description provided for @remind4.
  ///
  /// In zh, this message translates to:
  /// **'小米 HyperOS / MIUI'**
  String get remind4;

  /// No description provided for @remind3.
  ///
  /// In zh, this message translates to:
  /// **'已将「{p0}」添加到桌面！'**
  String remind3(Object p0);

  /// No description provided for @remind2.
  ///
  /// In zh, this message translates to:
  /// **'查看帮助'**
  String get remind2;

  /// No description provided for @remind1.
  ///
  /// In zh, this message translates to:
  /// **'暂未检测到小组件添加到桌面，可查看权限与手动添加指引'**
  String get remind1;

  /// No description provided for @remind0.
  ///
  /// In zh, this message translates to:
  /// **'已将「{p0}」添加到桌面！'**
  String remind0(Object p0);

  /// No description provided for @onboard85.
  ///
  /// In zh, this message translates to:
  /// **'CNB 极速更新'**
  String get onboard85;

  /// No description provided for @onboard84.
  ///
  /// In zh, this message translates to:
  /// **'10 套主题配色'**
  String get onboard84;

  /// No description provided for @onboard83.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃材质'**
  String get onboard83;

  /// No description provided for @onboard82.
  ///
  /// In zh, this message translates to:
  /// **'万年历校历 · 失物招领'**
  String get onboard82;

  /// No description provided for @onboard81.
  ///
  /// In zh, this message translates to:
  /// **'双校区地图'**
  String get onboard81;

  /// No description provided for @onboard80.
  ///
  /// In zh, this message translates to:
  /// **'实时空教室'**
  String get onboard80;

  /// No description provided for @onboard79.
  ///
  /// In zh, this message translates to:
  /// **'4×3 本周网格'**
  String get onboard79;

  /// No description provided for @onboard78.
  ///
  /// In zh, this message translates to:
  /// **'2×2 课程与考试迷你卡'**
  String get onboard78;

  /// No description provided for @onboard77.
  ///
  /// In zh, this message translates to:
  /// **'4×2 今日课程与考试'**
  String get onboard77;

  /// No description provided for @onboard76.
  ///
  /// In zh, this message translates to:
  /// **'四六级考级'**
  String get onboard76;

  /// No description provided for @onboard75.
  ///
  /// In zh, this message translates to:
  /// **'自选课程算绩点'**
  String get onboard75;

  /// No description provided for @onboard74.
  ///
  /// In zh, this message translates to:
  /// **'4.00 满绩换算'**
  String get onboard74;

  /// No description provided for @onboard73.
  ///
  /// In zh, this message translates to:
  /// **'左右滑动切页'**
  String get onboard73;

  /// No description provided for @onboard72.
  ///
  /// In zh, this message translates to:
  /// **'万年历 · 节气假期'**
  String get onboard72;

  /// No description provided for @onboard71.
  ///
  /// In zh, this message translates to:
  /// **'日 / 周 / 学期三视图'**
  String get onboard71;

  /// No description provided for @onboard70.
  ///
  /// In zh, this message translates to:
  /// **'WebVPN 校外直连'**
  String get onboard70;

  /// No description provided for @onboard69.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证'**
  String get onboard69;

  /// No description provided for @onboard68.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get onboard68;

  /// No description provided for @onboard67.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get onboard67;

  /// No description provided for @onboard66.
  ///
  /// In zh, this message translates to:
  /// **'完成查看'**
  String get onboard66;

  /// No description provided for @onboard65.
  ///
  /// In zh, this message translates to:
  /// **'上一页'**
  String get onboard65;

  /// No description provided for @onboard64.
  ///
  /// In zh, this message translates to:
  /// **'跳过'**
  String get onboard64;

  /// No description provided for @onboard63.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get onboard63;

  /// No description provided for @onboard62.
  ///
  /// In zh, this message translates to:
  /// **'全功能导览 · {p0}/{p1}'**
  String onboard62(Object p0, Object p1);

  /// No description provided for @onboard61.
  ///
  /// In zh, this message translates to:
  /// **'首次安装时会自动开始「实操交互引导」，之后可在「设置」里随时重新跟着高亮操作；本导览也在「设置 → 图文功能导览」。'**
  String get onboard61;

  /// No description provided for @onboard60.
  ///
  /// In zh, this message translates to:
  /// **'随时在「设置」里重温'**
  String get onboard60;

  /// No description provided for @onboard59.
  ///
  /// In zh, this message translates to:
  /// **'优先从 CNB 国内源下载，并有多条 GitHub 镜像备用；自动选择匹配 CPU 架构的安装包，校验 SHA-256 后安装。'**
  String get onboard59;

  /// No description provided for @onboard58.
  ///
  /// In zh, this message translates to:
  /// **'CNB 国内源更新'**
  String get onboard58;

  /// No description provided for @onboard57.
  ///
  /// In zh, this message translates to:
  /// **'可开关液态玻璃效果、跟随系统深浅色，有 10 套课程配色，还能自定义背景壁纸和头像。'**
  String get onboard57;

  /// No description provided for @onboard56.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃与 10 套课程配色'**
  String get onboard56;

  /// No description provided for @onboard55.
  ///
  /// In zh, this message translates to:
  /// **'按自己的喜好调整界面，新版本从国内源快速下载'**
  String get onboard55;

  /// No description provided for @onboard54.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃外观与快速更新'**
  String get onboard54;

  /// No description provided for @onboard53.
  ///
  /// In zh, this message translates to:
  /// **'第六步 · 个性与更新'**
  String get onboard53;

  /// No description provided for @onboard52.
  ///
  /// In zh, this message translates to:
  /// **'个性外观'**
  String get onboard52;

  /// No description provided for @onboard51.
  ///
  /// In zh, this message translates to:
  /// **'校内网址与 WebVPN 地址互转，12 个常用系统直达，双校区紧急电话一键拨打；可以浏览和发布失物招领，余额卡能查宿舍电费。还能向学校各部门提问、看教务通知、搜索全校导师，以及查招聘会和宣讲会。'**
  String get onboard51;

  /// No description provided for @onboard50.
  ///
  /// In zh, this message translates to:
  /// **'校园服务、教务通知与导师信息'**
  String get onboard50;

  /// No description provided for @onboard49.
  ///
  /// In zh, this message translates to:
  /// **'生成分享口令（可隐藏课程名），导入多位好友后用热力图找出大家都有空的时间。'**
  String get onboard49;

  /// No description provided for @onboard48.
  ///
  /// In zh, this message translates to:
  /// **'好友共同空闲'**
  String get onboard48;

  /// No description provided for @onboard47.
  ///
  /// In zh, this message translates to:
  /// **'双校区矢量地图可无损缩放并定位上课教室；校历是带农历、节气和假期的万年历；空教室可按大节筛选，点开教室能看整周课表。'**
  String get onboard47;

  /// No description provided for @onboard46.
  ///
  /// In zh, this message translates to:
  /// **'校区地图、万年历校历与空教室'**
  String get onboard46;

  /// No description provided for @onboard45.
  ///
  /// In zh, this message translates to:
  /// **'地图、空教室、好友约课、服务导航、万年历校历和失物招领，一页直达'**
  String get onboard45;

  /// No description provided for @onboard44.
  ///
  /// In zh, this message translates to:
  /// **'南理工专属校园工具箱'**
  String get onboard44;

  /// No description provided for @onboard43.
  ///
  /// In zh, this message translates to:
  /// **'第五步 · 实用服务'**
  String get onboard43;

  /// No description provided for @onboard42.
  ///
  /// In zh, this message translates to:
  /// **'校园工具'**
  String get onboard42;

  /// No description provided for @onboard41.
  ///
  /// In zh, this message translates to:
  /// **'课前 10–30 分钟提醒（可按课程关闭，停课周自动跳过）；考前一天 20:00 预提醒，开考前再提醒考场座位；日程任务也可以到点提醒。'**
  String get onboard41;

  /// No description provided for @onboard40.
  ///
  /// In zh, this message translates to:
  /// **'课前与考前提醒'**
  String get onboard40;

  /// No description provided for @onboard39.
  ///
  /// In zh, this message translates to:
  /// **'针对小米澎湃 OS / MIUI、vivo OriginOS、OPPO ColorOS 和鸿蒙，提供「桌面快捷方式」权限的跳转入口与手动设置说明。'**
  String get onboard39;

  /// No description provided for @onboard38.
  ///
  /// In zh, this message translates to:
  /// **'国产系统授权指引'**
  String get onboard38;

  /// No description provided for @onboard37.
  ///
  /// In zh, this message translates to:
  /// **'今日课程与考试（4×2）、课程与考试迷你卡（2×2）、本周课表（4×3，可在桌面切周），跟随深浅色主题。'**
  String get onboard37;

  /// No description provided for @onboard36.
  ///
  /// In zh, this message translates to:
  /// **'3 款原生桌面小组件'**
  String get onboard36;

  /// No description provided for @onboard35.
  ///
  /// In zh, this message translates to:
  /// **'不打开 App 也能看到下节课，上课和考试前准时提醒'**
  String get onboard35;

  /// No description provided for @onboard34.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件与准点本地提醒'**
  String get onboard34;

  /// No description provided for @onboard33.
  ///
  /// In zh, this message translates to:
  /// **'第四步 · 桌面触达'**
  String get onboard33;

  /// No description provided for @onboard32.
  ///
  /// In zh, this message translates to:
  /// **'桌面提醒'**
  String get onboard32;

  /// No description provided for @onboard31.
  ///
  /// In zh, this message translates to:
  /// **'按学期汇总学分和绩点，可搜索、排序课程，查看单科明细；四六级与等级考试单独展示。'**
  String get onboard31;

  /// No description provided for @onboard30.
  ///
  /// In zh, this message translates to:
  /// **'按学期统计与四六级'**
  String get onboard30;

  /// No description provided for @onboard29.
  ///
  /// In zh, this message translates to:
  /// **'每门课前都有勾选框，勾选的才计入绩点和均分；通识选修课默认不勾选，学分仍按全部课程统计。'**
  String get onboard29;

  /// No description provided for @onboard28.
  ///
  /// In zh, this message translates to:
  /// **'自选计入课程'**
  String get onboard28;

  /// No description provided for @onboard27.
  ///
  /// In zh, this message translates to:
  /// **'等级成绩按十级制（优 90 / 良 80）换算，「通过 / 合格 / 免修」不计入均分，也支持缓考标记。'**
  String get onboard27;

  /// No description provided for @onboard26.
  ///
  /// In zh, this message translates to:
  /// **'南理工 4.00 绩点规则'**
  String get onboard26;

  /// No description provided for @onboard25.
  ///
  /// In zh, this message translates to:
  /// **'按南理工 4.00 满绩口径计算，计入哪些课由你选'**
  String get onboard25;

  /// No description provided for @onboard24.
  ///
  /// In zh, this message translates to:
  /// **'成绩分析与绩点计算'**
  String get onboard24;

  /// No description provided for @onboard23.
  ///
  /// In zh, this message translates to:
  /// **'第三步 · 学业分析'**
  String get onboard23;

  /// No description provided for @onboard22.
  ///
  /// In zh, this message translates to:
  /// **'成绩绩点'**
  String get onboard22;

  /// No description provided for @onboard21.
  ///
  /// In zh, this message translates to:
  /// **'点开课程可记下老师邮箱、复制群号、添加作业截止提醒；「日程与待办」把任务、考试和实验截止放在一起，写一句话就能添加。课表可导出成分享长图或 9:20 锁屏壁纸。'**
  String get onboard21;

  /// No description provided for @onboard20.
  ///
  /// In zh, this message translates to:
  /// **'课程备忘、作业 DDL 与导出'**
  String get onboard20;

  /// No description provided for @onboard19.
  ///
  /// In zh, this message translates to:
  /// **'可手动添课、切换同一时段的课程，也能针对某一周停课、调课或加课，节假日补课也好处理。'**
  String get onboard19;

  /// No description provided for @onboard18.
  ///
  /// In zh, this message translates to:
  /// **'自定义添课与单周调课'**
  String get onboard18;

  /// No description provided for @onboard17.
  ///
  /// In zh, this message translates to:
  /// **'课表页「更多」菜单里的「按日期查看」和「功能 → 校历」都是万年历，可翻到 1901–2099 任意月份，显示农历、二十四节气、传统节日、法定放假与调休，有考试的日子会标出来；点学期内任意一天即可查看当天课表。'**
  String get onboard17;

  /// No description provided for @onboard16.
  ///
  /// In zh, this message translates to:
  /// **'万年历：农历、节气与假期'**
  String get onboard16;

  /// No description provided for @onboard15.
  ///
  /// In zh, this message translates to:
  /// **'点顶栏按钮在日 / 周 / 学期课表间轮换，长按直接选择，点标题回到今天。成绩、功能等页面左右滑动即可切页；课表页的横滑用来翻周，需先长按再左右拖动才切页，底栏也可以滑动选择。'**
  String get onboard15;

  /// No description provided for @onboard14.
  ///
  /// In zh, this message translates to:
  /// **'三种视图与滑动切页'**
  String get onboard14;

  /// No description provided for @onboard13.
  ///
  /// In zh, this message translates to:
  /// **'日 / 周 / 学期三种视图，配合万年历和滑动切页，查课更顺手'**
  String get onboard13;

  /// No description provided for @onboard12.
  ///
  /// In zh, this message translates to:
  /// **'课表、万年历与调课'**
  String get onboard12;

  /// No description provided for @onboard11.
  ///
  /// In zh, this message translates to:
  /// **'第二步 · 核心课表'**
  String get onboard11;

  /// No description provided for @onboard10.
  ///
  /// In zh, this message translates to:
  /// **'多维课表'**
  String get onboard10;

  /// No description provided for @onboard9.
  ///
  /// In zh, this message translates to:
  /// **'可导出 / 恢复 JSON 全量备份，也能导出教务 .xls 课表，或导出 .ics 文件导入系统日历。'**
  String get onboard9;

  /// No description provided for @onboard8.
  ///
  /// In zh, this message translates to:
  /// **'本地备份与导出'**
  String get onboard8;

  /// No description provided for @onboard7.
  ///
  /// In zh, this message translates to:
  /// **'不用另装 VPN 客户端。连不上教务系统时会自动改走 WebVPN，也可以在“网络通道”里固定一条线路。'**
  String get onboard7;

  /// No description provided for @onboard6.
  ///
  /// In zh, this message translates to:
  /// **'校外自动走 WebVPN'**
  String get onboard6;

  /// No description provided for @onboard5.
  ///
  /// In zh, this message translates to:
  /// **'用统一身份认证登录本科教务 (bkjw)，自动同步课表、成绩、四六级和考试安排，口令加密保存（研究生系统暂未支持）。'**
  String get onboard5;

  /// No description provided for @onboard4.
  ///
  /// In zh, this message translates to:
  /// **'本科教务一键同步'**
  String get onboard4;

  /// No description provided for @onboard3.
  ///
  /// In zh, this message translates to:
  /// **'登录一次就能同步整学期的教务数据，断网或在校外也能查看'**
  String get onboard3;

  /// No description provided for @onboard2.
  ///
  /// In zh, this message translates to:
  /// **'教务同步与校外直连'**
  String get onboard2;

  /// No description provided for @onboard1.
  ///
  /// In zh, this message translates to:
  /// **'第一步 · 一键同步'**
  String get onboard1;

  /// No description provided for @onboard0.
  ///
  /// In zh, this message translates to:
  /// **'同步登录'**
  String get onboard0;

  /// No description provided for @remindBlockedHint.
  ///
  /// In zh, this message translates to:
  /// **'国产安卓系统默认会静默拦截应用内「{p0}」请求。请先允许「桌面快捷方式」权限，或从手机桌面小组件抽屉添加。'**
  String remindBlockedHint(Object p0);

  /// No description provided for @remindAddKind.
  ///
  /// In zh, this message translates to:
  /// **'添加{p0}'**
  String remindAddKind(Object p0);

  /// No description provided for @remindMuteTitle.
  ///
  /// In zh, this message translates to:
  /// **'单科免打扰'**
  String get remindMuteTitle;

  /// No description provided for @remindMutedCount.
  ///
  /// In zh, this message translates to:
  /// **'（已静音 {p0} 门）'**
  String remindMutedCount(Object p0);

  /// No description provided for @portal116.
  ///
  /// In zh, this message translates to:
  /// **'拨打电话'**
  String get portal116;

  /// No description provided for @portal115.
  ///
  /// In zh, this message translates to:
  /// **'复制号码'**
  String get portal115;

  /// No description provided for @portal110.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的校内电话条目'**
  String get portal110;

  /// No description provided for @portal106.
  ///
  /// In zh, this message translates to:
  /// **'搜索部门、急诊、保卫、水电、网络…'**
  String get portal106;

  /// No description provided for @portal105.
  ///
  /// In zh, this message translates to:
  /// **'复制地址'**
  String get portal105;

  /// No description provided for @portal104.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get portal104;

  /// No description provided for @portal103.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的常用服务入口'**
  String get portal103;

  /// No description provided for @portal102.
  ///
  /// In zh, this message translates to:
  /// **'收藏 ({p0})'**
  String portal102(Object p0);

  /// No description provided for @portal101.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get portal101;

  /// No description provided for @portal100.
  ///
  /// In zh, this message translates to:
  /// **'校园网直连原地址（校外可随时开启）'**
  String get portal100;

  /// No description provided for @portal99.
  ///
  /// In zh, this message translates to:
  /// **'打开内网系统时自动转为 webvpn.njust.edu.cn'**
  String get portal99;

  /// No description provided for @portal98.
  ///
  /// In zh, this message translates to:
  /// **'校外 WebVPN 直连模式'**
  String get portal98;

  /// No description provided for @portal97.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效域名或 IPv4 地址'**
  String get portal97;

  /// No description provided for @portal96.
  ///
  /// In zh, this message translates to:
  /// **'浏览器打开'**
  String get portal96;

  /// No description provided for @portal95.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get portal95;

  /// No description provided for @portal94.
  ///
  /// In zh, this message translates to:
  /// **'转换后网址'**
  String get portal94;

  /// No description provided for @portal93.
  ///
  /// In zh, this message translates to:
  /// **'输入校内域名或IP（如 bkjw.njust.edu.cn / 202.119.81.66）'**
  String get portal93;

  /// No description provided for @portal92.
  ///
  /// In zh, this message translates to:
  /// **'校内网址 ↔ WebVPN 双向转换器'**
  String get portal92;

  /// No description provided for @portal91.
  ///
  /// In zh, this message translates to:
  /// **'双校区电话黄页'**
  String get portal91;

  /// No description provided for @portal90.
  ///
  /// In zh, this message translates to:
  /// **'系统直达 & WebVPN'**
  String get portal90;

  /// No description provided for @portal89.
  ///
  /// In zh, this message translates to:
  /// **'服务导航黄页'**
  String get portal89;

  /// No description provided for @portal87.
  ///
  /// In zh, this message translates to:
  /// **'当前环境无法直接打开，已复制：{p0}'**
  String portal87(Object p0);

  /// No description provided for @portal86.
  ///
  /// In zh, this message translates to:
  /// **'未能唤起系统应用打开，已复制：{p0}'**
  String portal86(Object p0);

  /// No description provided for @portal85.
  ///
  /// In zh, this message translates to:
  /// **'已复制{p0}：{p1}'**
  String portal85(Object p0, Object p1);

  /// No description provided for @portal82.
  ///
  /// In zh, this message translates to:
  /// **'江阴学院排课、考试与教学运行咨询'**
  String get portal82;

  /// No description provided for @portal80.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区教学教务办'**
  String get portal80;

  /// No description provided for @portal79.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区总机、值班与后勤保修协调'**
  String get portal79;

  /// No description provided for @portal77.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区总值班 / 后勤事务办'**
  String get portal77;

  /// No description provided for @portal75.
  ///
  /// In zh, this message translates to:
  /// **'江阴临港校区一站式综合事务办理'**
  String get portal75;

  /// No description provided for @portal73.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区师生服务大厅'**
  String get portal73;

  /// No description provided for @portal72.
  ///
  /// In zh, this message translates to:
  /// **'校内其他部门与学院办公号码转查'**
  String get portal72;

  /// No description provided for @portal70.
  ///
  /// In zh, this message translates to:
  /// **'南京校区查号台'**
  String get portal70;

  /// No description provided for @portal69.
  ///
  /// In zh, this message translates to:
  /// **'宿舍电费补贴与水电账单咨询'**
  String get portal69;

  /// No description provided for @portal67.
  ///
  /// In zh, this message translates to:
  /// **'后勤水电收费查询'**
  String get portal67;

  /// No description provided for @portal66.
  ///
  /// In zh, this message translates to:
  /// **'宿舍供水、电路跳闸及设施维修'**
  String get portal66;

  /// No description provided for @portal64.
  ///
  /// In zh, this message translates to:
  /// **'后勤水电故障报修'**
  String get portal64;

  /// No description provided for @portal63.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证、VPN 及线上流程协助'**
  String get portal63;

  /// No description provided for @portal61.
  ///
  /// In zh, this message translates to:
  /// **'智慧理工综合服务咨询'**
  String get portal61;

  /// No description provided for @portal60.
  ///
  /// In zh, this message translates to:
  /// **'实体卡补办、门禁权限与圈存异常'**
  String get portal60;

  /// No description provided for @portal58.
  ///
  /// In zh, this message translates to:
  /// **'校园一卡通服务'**
  String get portal58;

  /// No description provided for @portal57.
  ///
  /// In zh, this message translates to:
  /// **'寝室网口故障、认证账号异常排查'**
  String get portal57;

  /// No description provided for @portal55.
  ///
  /// In zh, this message translates to:
  /// **'校园网充值与故障报修'**
  String get portal55;

  /// No description provided for @portal54.
  ///
  /// In zh, this message translates to:
  /// **'心理咨询预约与心理健康支持'**
  String get portal54;

  /// No description provided for @portal52.
  ///
  /// In zh, this message translates to:
  /// **'心理健康教育中心预约'**
  String get portal52;

  /// No description provided for @portal51.
  ///
  /// In zh, this message translates to:
  /// **'数据库使用、查收查引与文献传递'**
  String get portal51;

  /// No description provided for @portal49.
  ///
  /// In zh, this message translates to:
  /// **'图书馆信息咨询'**
  String get portal49;

  /// No description provided for @portal48.
  ///
  /// In zh, this message translates to:
  /// **'开闭馆时间、借阅权限与馆藏事务'**
  String get portal48;

  /// No description provided for @portal46.
  ///
  /// In zh, this message translates to:
  /// **'图书馆总服务台 / 办公室'**
  String get portal46;

  /// No description provided for @portal45.
  ///
  /// In zh, this message translates to:
  /// **'选课、成绩单、学籍与考试安排咨询'**
  String get portal45;

  /// No description provided for @portal43.
  ///
  /// In zh, this message translates to:
  /// **'教务处综合咨询'**
  String get portal43;

  /// No description provided for @portal42.
  ///
  /// In zh, this message translates to:
  /// **'校级应急值班与综合协调'**
  String get portal42;

  /// No description provided for @portal40.
  ///
  /// In zh, this message translates to:
  /// **'学校总值班室'**
  String get portal40;

  /// No description provided for @portal39.
  ///
  /// In zh, this message translates to:
  /// **'日常门诊咨询与转诊流程咨询'**
  String get portal39;

  /// No description provided for @portal37.
  ///
  /// In zh, this message translates to:
  /// **'校医院总值班 / 门诊'**
  String get portal37;

  /// No description provided for @portal35.
  ///
  /// In zh, this message translates to:
  /// **'夜间急诊与突发伤病处理'**
  String get portal35;

  /// No description provided for @portal33.
  ///
  /// In zh, this message translates to:
  /// **'校医院急诊室'**
  String get portal33;

  /// No description provided for @portal31.
  ///
  /// In zh, this message translates to:
  /// **'校园治安求助、突发事件处置与交通协助'**
  String get portal31;

  /// No description provided for @portal29.
  ///
  /// In zh, this message translates to:
  /// **'保卫处 24小时校园报警'**
  String get portal29;

  /// No description provided for @portal28.
  ///
  /// In zh, this message translates to:
  /// **'就医指引、体检通知与公费医疗说明'**
  String get portal28;

  /// No description provided for @portal27.
  ///
  /// In zh, this message translates to:
  /// **'校医院健康服务'**
  String get portal27;

  /// No description provided for @portal26.
  ///
  /// In zh, this message translates to:
  /// **'江阴临港校区新闻公告与校园信息'**
  String get portal26;

  /// No description provided for @portal25.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区官网'**
  String get portal25;

  /// No description provided for @portal24.
  ///
  /// In zh, this message translates to:
  /// **'综合测评、资助评优与学工系统'**
  String get portal24;

  /// No description provided for @portal23.
  ///
  /// In zh, this message translates to:
  /// **'奥蓝学生管理'**
  String get portal23;

  /// No description provided for @portal22.
  ///
  /// In zh, this message translates to:
  /// **'@njust.edu.cn 校内师生电子邮箱'**
  String get portal22;

  /// No description provided for @portal21.
  ///
  /// In zh, this message translates to:
  /// **'南理工官方邮箱'**
  String get portal21;

  /// No description provided for @portal20.
  ///
  /// In zh, this message translates to:
  /// **'校园正版 Office / MATLAB / WPS 激活'**
  String get portal20;

  /// No description provided for @portal19.
  ///
  /// In zh, this message translates to:
  /// **'正版软件管理中心'**
  String get portal19;

  /// No description provided for @portal18.
  ///
  /// In zh, this message translates to:
  /// **'学费、住宿费缴纳与科研报销查询'**
  String get portal18;

  /// No description provided for @portal17.
  ///
  /// In zh, this message translates to:
  /// **'财务综合缴费平台'**
  String get portal17;

  /// No description provided for @portal16.
  ///
  /// In zh, this message translates to:
  /// **'套餐办理、设备下线与校园网账号管理'**
  String get portal16;

  /// No description provided for @portal15.
  ///
  /// In zh, this message translates to:
  /// **'校园网自助计费'**
  String get portal15;

  /// No description provided for @portal14.
  ///
  /// In zh, this message translates to:
  /// **'选课通知、重修安排与考试教务公告'**
  String get portal14;

  /// No description provided for @portal13.
  ///
  /// In zh, this message translates to:
  /// **'教务处通知官网'**
  String get portal13;

  /// No description provided for @portal12.
  ///
  /// In zh, this message translates to:
  /// **'馆藏书目、电子资源与座位预约入口'**
  String get portal12;

  /// No description provided for @portal11.
  ///
  /// In zh, this message translates to:
  /// **'图书馆馆藏检索'**
  String get portal11;

  /// No description provided for @portal10.
  ///
  /// In zh, this message translates to:
  /// **'研究生培养计划、选课与成绩管理'**
  String get portal10;

  /// No description provided for @portal9.
  ///
  /// In zh, this message translates to:
  /// **'研究生教育系统'**
  String get portal9;

  /// No description provided for @portal8.
  ///
  /// In zh, this message translates to:
  /// **'强智教务选课、成绩、培养方案与评教'**
  String get portal8;

  /// No description provided for @portal7.
  ///
  /// In zh, this message translates to:
  /// **'本科生教务系统'**
  String get portal7;

  /// No description provided for @portal6.
  ///
  /// In zh, this message translates to:
  /// **'请假、成绩证明、失物招领与综合办事'**
  String get portal6;

  /// No description provided for @portal5.
  ///
  /// In zh, this message translates to:
  /// **'智慧理工服务大厅'**
  String get portal5;

  /// No description provided for @portal4.
  ///
  /// In zh, this message translates to:
  /// **'已生成校外免客户端 WebVPN 链接'**
  String get portal4;

  /// No description provided for @portal3.
  ///
  /// In zh, this message translates to:
  /// **'已从 WebVPN 还原校内原址'**
  String get portal3;

  /// No description provided for @peer60.
  ///
  /// In zh, this message translates to:
  /// **'导入对比'**
  String get peer60;

  /// No description provided for @peer59.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get peer59;

  /// No description provided for @peer58.
  ///
  /// In zh, this message translates to:
  /// **'从剪贴板粘贴'**
  String get peer58;

  /// No description provided for @peer57.
  ///
  /// In zh, this message translates to:
  /// **'在此粘贴 JJYY-PEER-v2:... 或 v1 口令'**
  String get peer57;

  /// No description provided for @peer56.
  ///
  /// In zh, this message translates to:
  /// **'支持直接粘贴整段带 JJYY-PEER-v2: 或 v1: 的分享口令，或使用右上角扫码图标识别好友二维码。'**
  String get peer56;

  /// No description provided for @peer55.
  ///
  /// In zh, this message translates to:
  /// **'导入好友课表口令'**
  String get peer55;

  /// No description provided for @peer54.
  ///
  /// In zh, this message translates to:
  /// **'复制口令 ({p0}字)'**
  String peer54(Object p0);

  /// No description provided for @peer53.
  ///
  /// In zh, this message translates to:
  /// **'保存二维码'**
  String get peer53;

  /// No description provided for @peer52.
  ///
  /// In zh, this message translates to:
  /// **'隐藏课程名称与教室，二维码更简洁易扫'**
  String get peer52;

  /// No description provided for @peer51.
  ///
  /// In zh, this message translates to:
  /// **'仅分享忙闲时段（极简二维码）'**
  String get peer51;

  /// No description provided for @peer50.
  ///
  /// In zh, this message translates to:
  /// **'我的显示昵称'**
  String get peer50;

  /// No description provided for @peer48.
  ///
  /// In zh, this message translates to:
  /// **'采用 JJYY-PEER-v2 紧凑压缩编码，面对面扫码或微信发图即可导入共同空闲对比。'**
  String get peer48;

  /// No description provided for @peer47.
  ///
  /// In zh, this message translates to:
  /// **'生成我的课表二维码与口令'**
  String get peer47;

  /// No description provided for @peer46.
  ///
  /// In zh, this message translates to:
  /// **'满'**
  String get peer46;

  /// No description provided for @peer45.
  ///
  /// In zh, this message translates to:
  /// **'全空'**
  String get peer45;

  /// No description provided for @peer44.
  ///
  /// In zh, this message translates to:
  /// **'空'**
  String get peer44;

  /// No description provided for @peer43.
  ///
  /// In zh, this message translates to:
  /// **'午'**
  String get peer43;

  /// No description provided for @peer42.
  ///
  /// In zh, this message translates to:
  /// **'节'**
  String get peer42;

  /// No description provided for @peer41.
  ///
  /// In zh, this message translates to:
  /// **'请至少勾选「我」或导入一位好友的课表口令'**
  String get peer41;

  /// No description provided for @peer40.
  ///
  /// In zh, this message translates to:
  /// **'推荐全员空闲大节（点格子查详情 · 点胶囊查空教室）：'**
  String get peer40;

  /// No description provided for @peer39.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周暂无全员空闲整大节（点下方格子查详情）'**
  String peer39(Object p0);

  /// No description provided for @peer38.
  ///
  /// In zh, this message translates to:
  /// **'回本周'**
  String get peer38;

  /// No description provided for @peer37.
  ///
  /// In zh, this message translates to:
  /// **'本周'**
  String get peer37;

  /// No description provided for @peer36.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 周'**
  String peer36(Object p0);

  /// No description provided for @peer35.
  ///
  /// In zh, this message translates to:
  /// **'导入好友'**
  String get peer35;

  /// No description provided for @peer34.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 隐私'**
  String peer34(Object p0);

  /// No description provided for @peer33.
  ///
  /// In zh, this message translates to:
  /// **'我 ({p0})'**
  String peer33(Object p0);

  /// No description provided for @peer32.
  ///
  /// In zh, this message translates to:
  /// **'可导入 1~6 位好友口令'**
  String get peer32;

  /// No description provided for @peer31.
  ///
  /// In zh, this message translates to:
  /// **'对比成员 ({p0}人已参与)'**
  String peer31(Object p0);

  /// No description provided for @peer30.
  ///
  /// In zh, this message translates to:
  /// **'粘贴口令导入'**
  String get peer30;

  /// No description provided for @peer29.
  ///
  /// In zh, this message translates to:
  /// **'扫码导入好友二维码'**
  String get peer29;

  /// No description provided for @peer28.
  ///
  /// In zh, this message translates to:
  /// **'生成课表二维码与口令'**
  String get peer28;

  /// No description provided for @peer27.
  ///
  /// In zh, this message translates to:
  /// **'好友空闲对比'**
  String get peer27;

  /// No description provided for @peer26.
  ///
  /// In zh, this message translates to:
  /// **'查询该时段可用空教室'**
  String get peer26;

  /// No description provided for @peer25.
  ///
  /// In zh, this message translates to:
  /// **'已排课程'**
  String get peer25;

  /// No description provided for @peer24.
  ///
  /// In zh, this message translates to:
  /// **'有课（对方开启了隐私隐藏）'**
  String get peer24;

  /// No description provided for @peer23.
  ///
  /// In zh, this message translates to:
  /// **'本节全员无课，可直接约课自习！'**
  String get peer23;

  /// No description provided for @peer22.
  ///
  /// In zh, this message translates to:
  /// **'有课成员 ({p0}/{p1})'**
  String peer22(Object p0, Object p1);

  /// No description provided for @peer21.
  ///
  /// In zh, this message translates to:
  /// **'该节次暂无空闲成员'**
  String get peer21;

  /// No description provided for @peer20.
  ///
  /// In zh, this message translates to:
  /// **'空闲成员 ({p0}/{p1})'**
  String peer20(Object p0, Object p1);

  /// No description provided for @peer19.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周 · {p1} {p2} ({p3}-{p4})'**
  String peer19(Object p0, Object p1, Object p2, Object p3, Object p4);

  /// No description provided for @peer18.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节'**
  String peer18(Object p0);

  /// No description provided for @peer17.
  ///
  /// In zh, this message translates to:
  /// **'中午第14节'**
  String get peer17;

  /// No description provided for @peer16.
  ///
  /// In zh, this message translates to:
  /// **'二维码解析失败：{p0}'**
  String peer16(Object p0);

  /// No description provided for @peer15.
  ///
  /// In zh, this message translates to:
  /// **'已导入 {p0}（{p1} 个时段）'**
  String peer15(Object p0, Object p1);

  /// No description provided for @peer14.
  ///
  /// In zh, this message translates to:
  /// **'覆盖更新'**
  String get peer14;

  /// No description provided for @peer13.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get peer13;

  /// No description provided for @peer12.
  ///
  /// In zh, this message translates to:
  /// **'列表中已存在好友「{p0}」，是否覆盖更新其课表？'**
  String peer12(Object p0);

  /// No description provided for @peer11.
  ///
  /// In zh, this message translates to:
  /// **'发现同名好友课表'**
  String get peer11;

  /// No description provided for @peer10.
  ///
  /// In zh, this message translates to:
  /// **'已复制分享口令，直接发给好友即可导入'**
  String get peer10;

  /// No description provided for @peer9.
  ///
  /// In zh, this message translates to:
  /// **'我'**
  String get peer9;

  /// No description provided for @peer8.
  ///
  /// In zh, this message translates to:
  /// **'同学({p0})'**
  String peer8(Object p0);

  /// No description provided for @peer7.
  ///
  /// In zh, this message translates to:
  /// **'当前暂无课表数据，请先同步或导入课表'**
  String get peer7;

  /// No description provided for @emptyRoomUnknown.
  ///
  /// In zh, this message translates to:
  /// **'状态未知'**
  String get emptyRoomUnknown;

  /// No description provided for @emptyRoom41.
  ///
  /// In zh, this message translates to:
  /// **'未查该时段'**
  String get emptyRoom41;

  /// No description provided for @emptyRoom40.
  ///
  /// In zh, this message translates to:
  /// **'空闲'**
  String get emptyRoom40;

  /// No description provided for @emptyRoom37.
  ///
  /// In zh, this message translates to:
  /// **'节'**
  String get emptyRoom37;

  /// No description provided for @emptyRoom35.
  ///
  /// In zh, this message translates to:
  /// **'部分空闲'**
  String get emptyRoom35;

  /// No description provided for @emptyRoom34.
  ///
  /// In zh, this message translates to:
  /// **'空闲'**
  String get emptyRoom34;

  /// No description provided for @emptyRoom33.
  ///
  /// In zh, this message translates to:
  /// **'{p0}座'**
  String emptyRoom33(Object p0);

  /// No description provided for @emptyRoom32.
  ///
  /// In zh, this message translates to:
  /// **'前往登录教务'**
  String get emptyRoom32;

  /// No description provided for @emptyRoom31.
  ///
  /// In zh, this message translates to:
  /// **'需登录教务会话后实时查询全校空教室'**
  String get emptyRoom31;

  /// No description provided for @emptyRoom30.
  ///
  /// In zh, this message translates to:
  /// **'当前筛选条件下暂无符合的教室'**
  String get emptyRoom30;

  /// No description provided for @emptyRoom29.
  ///
  /// In zh, this message translates to:
  /// **'选择校区、周次与星期后点击「查询」'**
  String get emptyRoom29;

  /// No description provided for @emptyRoom28.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get emptyRoom28;

  /// No description provided for @emptyRoom27.
  ///
  /// In zh, this message translates to:
  /// **'匹配 {p0} / {p1} 间'**
  String emptyRoom27(Object p0, Object p1);

  /// No description provided for @emptyRoom26.
  ///
  /// In zh, this message translates to:
  /// **'仅看空闲教室'**
  String get emptyRoom26;

  /// No description provided for @emptyRoom25.
  ///
  /// In zh, this message translates to:
  /// **'查询'**
  String get emptyRoom25;

  /// No description provided for @emptyRoom24.
  ///
  /// In zh, this message translates to:
  /// **'筛选教室号（如 A301 / 格物）'**
  String get emptyRoom24;

  /// No description provided for @emptyRoom23.
  ///
  /// In zh, this message translates to:
  /// **'有空闲时段'**
  String get emptyRoom23;

  /// No description provided for @emptyRoom22.
  ///
  /// In zh, this message translates to:
  /// **'星期'**
  String get emptyRoom22;

  /// No description provided for @emptyRoom21.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 周'**
  String emptyRoom21(Object p0);

  /// No description provided for @emptyRoom20.
  ///
  /// In zh, this message translates to:
  /// **'周次'**
  String get emptyRoom20;

  /// No description provided for @emptyRoom19.
  ///
  /// In zh, this message translates to:
  /// **'明天'**
  String get emptyRoom19;

  /// No description provided for @emptyRoom18.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get emptyRoom18;

  /// No description provided for @emptyRoom17.
  ///
  /// In zh, this message translates to:
  /// **'现在'**
  String get emptyRoom17;

  /// No description provided for @emptyRoom16.
  ///
  /// In zh, this message translates to:
  /// **'快捷'**
  String get emptyRoom16;

  /// No description provided for @emptyRoom15.
  ///
  /// In zh, this message translates to:
  /// **'全部教学楼'**
  String get emptyRoom15;

  /// No description provided for @emptyRoom14.
  ///
  /// In zh, this message translates to:
  /// **'教学楼'**
  String get emptyRoom14;

  /// No description provided for @emptyRoom13.
  ///
  /// In zh, this message translates to:
  /// **'校区'**
  String get emptyRoom13;

  /// No description provided for @emptyRoom12.
  ///
  /// In zh, this message translates to:
  /// **'刷新教室列表'**
  String get emptyRoom12;

  /// No description provided for @emptyRoom11.
  ///
  /// In zh, this message translates to:
  /// **'空教室查询'**
  String get emptyRoom11;

  /// No description provided for @emptyRoom10.
  ///
  /// In zh, this message translates to:
  /// **'查询空教室失败: {p0}'**
  String emptyRoom10(Object p0);

  /// No description provided for @emptyRoom8.
  ///
  /// In zh, this message translates to:
  /// **'切换校区获取教学楼失败: {p0}'**
  String emptyRoom8(Object p0);

  /// No description provided for @emptyRoom7.
  ///
  /// In zh, this message translates to:
  /// **'加载校区与教学楼信息失败: {p0}'**
  String emptyRoom7(Object p0);

  /// No description provided for @schoolCal43.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 场考试'**
  String schoolCal43(Object p0);

  /// No description provided for @schoolCal42.
  ///
  /// In zh, this message translates to:
  /// **'本周'**
  String get schoolCal42;

  /// No description provided for @schoolCal41.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 周'**
  String schoolCal41(Object p0);

  /// No description provided for @schoolCal40.
  ///
  /// In zh, this message translates to:
  /// **'[考试] {p0} · {p1} ({p2})'**
  String schoolCal40(Object p0, Object p1, Object p2);

  /// No description provided for @schoolCal39.
  ///
  /// In zh, this message translates to:
  /// **'当日暂无课程或考试安排'**
  String get schoolCal39;

  /// No description provided for @schoolCal38.
  ///
  /// In zh, this message translates to:
  /// **'校历备注：{p0}'**
  String schoolCal38(Object p0);

  /// No description provided for @schoolCal37.
  ///
  /// In zh, this message translates to:
  /// **'农历 {p0}'**
  String schoolCal37(Object p0);

  /// No description provided for @schoolCal36.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 节课 · {p1} 场考'**
  String schoolCal36(Object p0, Object p1);

  /// No description provided for @schoolCal34.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get schoolCal34;

  /// No description provided for @schoolCal33.
  ///
  /// In zh, this message translates to:
  /// **'班'**
  String get schoolCal33;

  /// No description provided for @schoolCal32.
  ///
  /// In zh, this message translates to:
  /// **'休'**
  String get schoolCal32;

  /// No description provided for @schoolCal31.
  ///
  /// In zh, this message translates to:
  /// **'考试'**
  String get schoolCal31;

  /// No description provided for @schoolCal30.
  ///
  /// In zh, this message translates to:
  /// **'有课'**
  String get schoolCal30;

  /// No description provided for @schoolCal29.
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get schoolCal29;

  /// No description provided for @schoolCal28.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get schoolCal28;

  /// No description provided for @schoolCal27.
  ///
  /// In zh, this message translates to:
  /// **'{p0}年 {p1}月'**
  String schoolCal27(Object p0, Object p1);

  /// No description provided for @schoolCal26.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get schoolCal26;

  /// No description provided for @schoolCal25.
  ///
  /// In zh, this message translates to:
  /// **'学期周历'**
  String get schoolCal25;

  /// No description provided for @schoolCal24.
  ///
  /// In zh, this message translates to:
  /// **'月历视图'**
  String get schoolCal24;

  /// No description provided for @schoolCal23.
  ///
  /// In zh, this message translates to:
  /// **'切换教务校历学期'**
  String get schoolCal23;

  /// No description provided for @schoolCal22.
  ///
  /// In zh, this message translates to:
  /// **'还剩 {p0} 周'**
  String schoolCal22(Object p0);

  /// No description provided for @schoolCal21.
  ///
  /// In zh, this message translates to:
  /// **'学期进度 {p0} / {p1} 周'**
  String schoolCal21(Object p0, Object p1);

  /// No description provided for @schoolCal20.
  ///
  /// In zh, this message translates to:
  /// **'今天 {p0} 周{p1} · 开学第一周周一 {p2}'**
  String schoolCal20(Object p0, Object p1, Object p2);

  /// No description provided for @schoolCal19.
  ///
  /// In zh, this message translates to:
  /// **'已同步教务'**
  String get schoolCal19;

  /// No description provided for @schoolCal18.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 第 {p1} 周'**
  String schoolCal18(Object p0, Object p1);

  /// No description provided for @schoolCal17.
  ///
  /// In zh, this message translates to:
  /// **'同步教务校历'**
  String get schoolCal17;

  /// No description provided for @schoolCal16.
  ///
  /// In zh, this message translates to:
  /// **'回到今天'**
  String get schoolCal16;

  /// No description provided for @schoolCal15.
  ///
  /// In zh, this message translates to:
  /// **'校历查询'**
  String get schoolCal15;

  /// No description provided for @schoolCal14.
  ///
  /// In zh, this message translates to:
  /// **'当前学期'**
  String get schoolCal14;

  /// No description provided for @schoolCal13.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get schoolCal13;

  /// No description provided for @schoolCal12.
  ///
  /// In zh, this message translates to:
  /// **'请先登录统一身份认证后同步教务校历'**
  String get schoolCal12;

  /// No description provided for @schoolCal11.
  ///
  /// In zh, this message translates to:
  /// **'校历同步失败: {p0}'**
  String schoolCal11(Object p0);

  /// No description provided for @schoolCal10.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get schoolCal10;

  /// No description provided for @schoolCal9.
  ///
  /// In zh, this message translates to:
  /// **'已刷新教学周历（{p0} 周）'**
  String schoolCal9(Object p0);

  /// No description provided for @schoolCal8.
  ///
  /// In zh, this message translates to:
  /// **'应用开学日期'**
  String get schoolCal8;

  /// No description provided for @portalCampusAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get portalCampusAll;

  /// No description provided for @portalNanjing.
  ///
  /// In zh, this message translates to:
  /// **'南京校区'**
  String get portalNanjing;

  /// No description provided for @portalJiangyin.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区'**
  String get portalJiangyin;

  /// No description provided for @portalBadge24h.
  ///
  /// In zh, this message translates to:
  /// **'24h紧急'**
  String get portalBadge24h;

  /// No description provided for @portalBadgeEr.
  ///
  /// In zh, this message translates to:
  /// **'急诊'**
  String get portalBadgeEr;

  /// No description provided for @portalBadgeJiangyin.
  ///
  /// In zh, this message translates to:
  /// **'江阴'**
  String get portalBadgeJiangyin;

  /// No description provided for @portalCatAcademic.
  ///
  /// In zh, this message translates to:
  /// **'教务学业'**
  String get portalCatAcademic;

  /// No description provided for @portalCatLife.
  ///
  /// In zh, this message translates to:
  /// **'生活财务'**
  String get portalCatLife;

  /// No description provided for @portalCatResearch.
  ///
  /// In zh, this message translates to:
  /// **'图书科研'**
  String get portalCatResearch;

  /// No description provided for @portalLinkLabel.
  ///
  /// In zh, this message translates to:
  /// **'链接'**
  String get portalLinkLabel;

  /// No description provided for @peerClassmate.
  ///
  /// In zh, this message translates to:
  /// **'同学'**
  String get peerClassmate;

  /// No description provided for @peerCompareCode.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · JJYY课表对比码'**
  String peerCompareCode(Object p0);

  /// No description provided for @peerQrOverflowHint.
  ///
  /// In zh, this message translates to:
  /// **'课程信息过多超出二维码容量，请开启下方“仅分享忙闲时段”或点击“复制口令”发送'**
  String get peerQrOverflowHint;

  /// No description provided for @emptyRoomNameWithSeats.
  ///
  /// In zh, this message translates to:
  /// **'{p0} ({p1}座)'**
  String emptyRoomNameWithSeats(Object p0, Object p1);

  /// No description provided for @schoolCalSynced.
  ///
  /// In zh, this message translates to:
  /// **'已同步 {p0} 校历（开学周一 {p1}）'**
  String schoolCalSynced(Object p0, Object p1);

  /// No description provided for @schoolCalDayInSemester.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 周{p1} · 第 {p2} 周'**
  String schoolCalDayInSemester(Object p0, Object p1, Object p2);

  /// No description provided for @schoolCalDayOutside.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 周{p1} · 非本学期教学周'**
  String schoolCalDayOutside(Object p0, Object p1);

  /// No description provided for @campusMap31.
  ///
  /// In zh, this message translates to:
  /// **'放大'**
  String get campusMap31;

  /// No description provided for @campusMap30.
  ///
  /// In zh, this message translates to:
  /// **'复位'**
  String get campusMap30;

  /// No description provided for @campusMap29.
  ///
  /// In zh, this message translates to:
  /// **'缩小'**
  String get campusMap29;

  /// No description provided for @campusMap28.
  ///
  /// In zh, this message translates to:
  /// **'大字标注'**
  String get campusMap28;

  /// No description provided for @campusMap27.
  ///
  /// In zh, this message translates to:
  /// **'标准字号'**
  String get campusMap27;

  /// No description provided for @campusMap26.
  ///
  /// In zh, this message translates to:
  /// **'查空教室'**
  String get campusMap26;

  /// No description provided for @campusMap25.
  ///
  /// In zh, this message translates to:
  /// **'居中放大'**
  String get campusMap25;

  /// No description provided for @campusMap24.
  ///
  /// In zh, this message translates to:
  /// **'本学期在此上课：{p0}'**
  String campusMap24(Object p0);

  /// No description provided for @campusMap23.
  ///
  /// In zh, this message translates to:
  /// **'关闭详情'**
  String get campusMap23;

  /// No description provided for @campusMap22.
  ///
  /// In zh, this message translates to:
  /// **'简称：{p0}'**
  String campusMap22(Object p0);

  /// No description provided for @campusMap21.
  ///
  /// In zh, this message translates to:
  /// **'常见简称: {p0}'**
  String campusMap21(Object p0);

  /// No description provided for @campusMap20.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配「{p0}」的建筑或地标'**
  String campusMap20(Object p0);

  /// No description provided for @campusMap19.
  ///
  /// In zh, this message translates to:
  /// **'正在加载校园矢量地图…'**
  String get campusMap19;

  /// No description provided for @campusMap18.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 双指或双击放大细节'**
  String campusMap18(Object p0);

  /// No description provided for @campusMap17.
  ///
  /// In zh, this message translates to:
  /// **'我的教室 ({p0})'**
  String campusMap17(Object p0);

  /// No description provided for @campusMap16.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get campusMap16;

  /// No description provided for @campusMap15.
  ///
  /// In zh, this message translates to:
  /// **'搜索教学楼/简称/食堂/校门（如 四工、图书馆、格物）'**
  String get campusMap15;

  /// No description provided for @campusMap14.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区'**
  String get campusMap14;

  /// No description provided for @campusMap13.
  ///
  /// In zh, this message translates to:
  /// **'南京校区'**
  String get campusMap13;

  /// No description provided for @campusMap12.
  ///
  /// In zh, this message translates to:
  /// **'重置视图'**
  String get campusMap12;

  /// No description provided for @campusMap11.
  ///
  /// In zh, this message translates to:
  /// **'保存原图到相册'**
  String get campusMap11;

  /// No description provided for @campusMap10.
  ///
  /// In zh, this message translates to:
  /// **'导出高清矢量 PNG'**
  String get campusMap10;

  /// No description provided for @campusMap9.
  ///
  /// In zh, this message translates to:
  /// **'切换矢量 GIS 地图'**
  String get campusMap9;

  /// No description provided for @campusMap8.
  ///
  /// In zh, this message translates to:
  /// **'查看原版导览图'**
  String get campusMap8;

  /// No description provided for @campusMap7.
  ///
  /// In zh, this message translates to:
  /// **'校园地图'**
  String get campusMap7;

  /// No description provided for @campusMap6.
  ///
  /// In zh, this message translates to:
  /// **'保存地图失败: {p0}'**
  String campusMap6(Object p0);

  /// No description provided for @campusMap5.
  ///
  /// In zh, this message translates to:
  /// **'无法编码高清 PNG 图像'**
  String get campusMap5;

  /// No description provided for @campusMap4.
  ///
  /// In zh, this message translates to:
  /// **'矢量画布尚未完成渲染'**
  String get campusMap4;

  /// No description provided for @campusMap3.
  ///
  /// In zh, this message translates to:
  /// **'江阴临港校区 · 原版导览图'**
  String get campusMap3;

  /// No description provided for @campusMap2.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区'**
  String get campusMap2;

  /// No description provided for @campusMap1.
  ///
  /// In zh, this message translates to:
  /// **'孝陵卫校区 · 2023年版原版导览图'**
  String get campusMap1;

  /// No description provided for @campusMap0.
  ///
  /// In zh, this message translates to:
  /// **'南京校区'**
  String get campusMap0;

  /// No description provided for @lostFound27.
  ///
  /// In zh, this message translates to:
  /// **'复制联系方式 ({p0})'**
  String lostFound27(Object p0);

  /// No description provided for @lostFound26.
  ///
  /// In zh, this message translates to:
  /// **'已复制联系方式到剪贴板'**
  String get lostFound26;

  /// No description provided for @lostFound25.
  ///
  /// In zh, this message translates to:
  /// **'联系方式'**
  String get lostFound25;

  /// No description provided for @lostFound24.
  ///
  /// In zh, this message translates to:
  /// **'联系人'**
  String get lostFound24;

  /// No description provided for @lostFound23.
  ///
  /// In zh, this message translates to:
  /// **'卡号/学号'**
  String get lostFound23;

  /// No description provided for @lostFound22.
  ///
  /// In zh, this message translates to:
  /// **'证件姓名'**
  String get lostFound22;

  /// No description provided for @lostFound21.
  ///
  /// In zh, this message translates to:
  /// **'发现/丢失地'**
  String get lostFound21;

  /// No description provided for @lostFound20.
  ///
  /// In zh, this message translates to:
  /// **'领取地点'**
  String get lostFound20;

  /// No description provided for @lostFound19.
  ///
  /// In zh, this message translates to:
  /// **'物品描述'**
  String get lostFound19;

  /// No description provided for @lostFound18.
  ///
  /// In zh, this message translates to:
  /// **'发布时间：{p0}'**
  String lostFound18(Object p0);

  /// No description provided for @lostFound17.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get lostFound17;

  /// No description provided for @lostFound16.
  ///
  /// In zh, this message translates to:
  /// **'保存到相册'**
  String get lostFound16;

  /// No description provided for @lostFound15.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条{p1}信息 · 数据来自智慧理工失物招领'**
  String lostFound15(Object p0, Object p1);

  /// No description provided for @lostFound14.
  ///
  /// In zh, this message translates to:
  /// **'加载更多（已显示 {p0} / {p1}）'**
  String lostFound14(Object p0, Object p1);

  /// No description provided for @lostFound13.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的{p0}信息'**
  String lostFound13(Object p0);

  /// No description provided for @lostFound12.
  ///
  /// In zh, this message translates to:
  /// **'打开官方页面'**
  String get lostFound12;

  /// No description provided for @lostFound11.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get lostFound11;

  /// No description provided for @lostFound10.
  ///
  /// In zh, this message translates to:
  /// **'前往登录统一身份认证'**
  String get lostFound10;

  /// No description provided for @lostFound9.
  ///
  /// In zh, this message translates to:
  /// **'需登录统一身份认证后查看智慧理工失物招领'**
  String get lostFound9;

  /// No description provided for @lostFound8.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get lostFound8;

  /// No description provided for @lostFound7.
  ///
  /// In zh, this message translates to:
  /// **'搜索关键词（如 一卡通 / 耳机 / 水杯）'**
  String get lostFound7;

  /// No description provided for @lostFound6.
  ///
  /// In zh, this message translates to:
  /// **'失物（寻物）'**
  String get lostFound6;

  /// No description provided for @lostFound5.
  ///
  /// In zh, this message translates to:
  /// **'招领（捡到）'**
  String get lostFound5;

  /// No description provided for @lostFound4.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get lostFound4;

  /// No description provided for @lostFound3.
  ///
  /// In zh, this message translates to:
  /// **'网页发布 / 查看原站'**
  String get lostFound3;

  /// No description provided for @lostFound2.
  ///
  /// In zh, this message translates to:
  /// **'失物招领'**
  String get lostFound2;

  /// No description provided for @lostFound1.
  ///
  /// In zh, this message translates to:
  /// **'加载失物招领失败: {p0}'**
  String lostFound1(Object p0);

  /// No description provided for @lostFound0.
  ///
  /// In zh, this message translates to:
  /// **'拉取失物招领失败: {p0}'**
  String lostFound0(Object p0);

  /// No description provided for @library25.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get library25;

  /// No description provided for @library24.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get library24;

  /// No description provided for @library23.
  ///
  /// In zh, this message translates to:
  /// **'应还日期'**
  String get library23;

  /// No description provided for @library22.
  ///
  /// In zh, this message translates to:
  /// **'馆藏地 / 备注（可选）'**
  String get library22;

  /// No description provided for @library21.
  ///
  /// In zh, this message translates to:
  /// **'书名'**
  String get library21;

  /// No description provided for @library20.
  ///
  /// In zh, this message translates to:
  /// **'手动记录借阅'**
  String get library20;

  /// No description provided for @library19.
  ///
  /// In zh, this message translates to:
  /// **'已还书 / 移除'**
  String get library19;

  /// No description provided for @library17.
  ///
  /// In zh, this message translates to:
  /// **'暂无正在追踪的借阅图书，可点击顶部“同步我的图书馆”或右下角“登记到期图书”。'**
  String get library17;

  /// No description provided for @library16.
  ///
  /// In zh, this message translates to:
  /// **'网页版续借'**
  String get library16;

  /// No description provided for @library15.
  ///
  /// In zh, this message translates to:
  /// **'同步我的图书馆'**
  String get library15;

  /// No description provided for @library14.
  ///
  /// In zh, this message translates to:
  /// **'借阅到期通知（自动提前 3 天与前 1 天上午 9:00 提醒）'**
  String get library14;

  /// No description provided for @library13.
  ///
  /// In zh, this message translates to:
  /// **'查看馆藏详情'**
  String get library13;

  /// No description provided for @library12.
  ///
  /// In zh, this message translates to:
  /// **'索书号 {p0}'**
  String library12(Object p0);

  /// No description provided for @library11.
  ///
  /// In zh, this message translates to:
  /// **'检索'**
  String get library11;

  /// No description provided for @library10.
  ///
  /// In zh, this message translates to:
  /// **'搜索馆藏图书（支持书名 / 关键词）'**
  String get library10;

  /// No description provided for @library9.
  ///
  /// In zh, this message translates to:
  /// **'借阅与到期'**
  String get library9;

  /// No description provided for @library8.
  ///
  /// In zh, this message translates to:
  /// **'借阅与到期 ({p0})'**
  String library8(Object p0);

  /// No description provided for @library7.
  ///
  /// In zh, this message translates to:
  /// **'馆藏书目检索'**
  String get library7;

  /// No description provided for @library6.
  ///
  /// In zh, this message translates to:
  /// **'登记到期图书'**
  String get library6;

  /// No description provided for @library5.
  ///
  /// In zh, this message translates to:
  /// **'打开汇文图书馆网页版'**
  String get library5;

  /// No description provided for @library4.
  ///
  /// In zh, this message translates to:
  /// **'南理工图书馆 OPAC'**
  String get library4;

  /// No description provided for @library3.
  ///
  /// In zh, this message translates to:
  /// **'已同步 {p0} 本在借图书，已自动调度到期前 3 天 / 1 天通知'**
  String library3(Object p0);

  /// No description provided for @library2.
  ///
  /// In zh, this message translates to:
  /// **'检索失败：{p0}'**
  String library2(Object p0);

  /// No description provided for @library1.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配馆藏书目（校园网直连或开启 WebVPN 可检索完整库）'**
  String get library1;

  /// No description provided for @library0.
  ///
  /// In zh, this message translates to:
  /// **'请输入书名、作者或关键词'**
  String get library0;

  /// No description provided for @semReport23.
  ///
  /// In zh, this message translates to:
  /// **'南京理工大学 · NJUST'**
  String get semReport23;

  /// No description provided for @semReport22.
  ///
  /// In zh, this message translates to:
  /// **'南京理工大学 · {p0}'**
  String semReport22(Object p0);

  /// No description provided for @semReport21.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1}门'**
  String semReport21(Object p0, Object p1);

  /// No description provided for @semReport19.
  ///
  /// In zh, this message translates to:
  /// **'课程分布与学业成果'**
  String get semReport19;

  /// No description provided for @semReport18.
  ///
  /// In zh, this message translates to:
  /// **'{p0} ({p1}次)'**
  String semReport18(Object p0, Object p1);

  /// No description provided for @semReport17.
  ///
  /// In zh, this message translates to:
  /// **'本学期暂无教室统计'**
  String get semReport17;

  /// No description provided for @semReport16.
  ///
  /// In zh, this message translates to:
  /// **'高频打卡教学楼'**
  String get semReport16;

  /// No description provided for @semReport15.
  ///
  /// In zh, this message translates to:
  /// **'全学期共 {p0} 节次'**
  String semReport15(Object p0);

  /// No description provided for @semReport14.
  ///
  /// In zh, this message translates to:
  /// **'最忙的一天'**
  String get semReport14;

  /// No description provided for @semReport13.
  ///
  /// In zh, this message translates to:
  /// **'暂无晚课记录'**
  String get semReport13;

  /// No description provided for @semReport12.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 节披星而归'**
  String semReport12(Object p0);

  /// No description provided for @semReport11.
  ///
  /// In zh, this message translates to:
  /// **'最晚下课'**
  String get semReport11;

  /// No description provided for @semReport10.
  ///
  /// In zh, this message translates to:
  /// **'08:00 准点开课'**
  String get semReport10;

  /// No description provided for @semReport9.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 次'**
  String semReport9(Object p0);

  /// No description provided for @semReport8.
  ///
  /// In zh, this message translates to:
  /// **'早八奔赴'**
  String get semReport8;

  /// No description provided for @semReport7.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 门课程 · {p1} 小时'**
  String semReport7(Object p0, Object p1);

  /// No description provided for @semReport6.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 次'**
  String semReport6(Object p0);

  /// No description provided for @semReport5.
  ///
  /// In zh, this message translates to:
  /// **'总上课次数'**
  String get semReport5;

  /// No description provided for @semReport4.
  ///
  /// In zh, this message translates to:
  /// **'这一学期，\n你在课堂留下的时光'**
  String get semReport4;

  /// No description provided for @semReport3.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表 · 学期足迹'**
  String get semReport3;

  /// No description provided for @semReport2.
  ///
  /// In zh, this message translates to:
  /// **'保存高清 9:16 分享长图'**
  String get semReport2;

  /// No description provided for @semReport1.
  ///
  /// In zh, this message translates to:
  /// **'切换渐变主题'**
  String get semReport1;

  /// No description provided for @semReport0.
  ///
  /// In zh, this message translates to:
  /// **'学期总结报告海报'**
  String get semReport0;

  /// No description provided for @teacherQ22.
  ///
  /// In zh, this message translates to:
  /// **'周{p0}'**
  String teacherQ22(Object p0);

  /// No description provided for @teacherQ21.
  ///
  /// In zh, this message translates to:
  /// **'节次'**
  String get teacherQ21;

  /// No description provided for @teacherQ20.
  ///
  /// In zh, this message translates to:
  /// **'加入本地旁听课表'**
  String get teacherQ20;

  /// No description provided for @teacherQ19.
  ///
  /// In zh, this message translates to:
  /// **'周{p0} 第{p1}-{p2}节{p3}{p4}{p5}'**
  String teacherQ19(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
  );

  /// No description provided for @teacherQ18.
  ///
  /// In zh, this message translates to:
  /// **'共查到 {p0} 条排课（{p1}）'**
  String teacherQ18(Object p0, Object p1);

  /// No description provided for @teacherQ17.
  ///
  /// In zh, this message translates to:
  /// **'选课前快速了解任课教师排课规律与全校开课时间，支持一键加入自定义旁听课表。'**
  String get teacherQ17;

  /// No description provided for @teacherQ16.
  ///
  /// In zh, this message translates to:
  /// **'查询'**
  String get teacherQ16;

  /// No description provided for @teacherQ15.
  ///
  /// In zh, this message translates to:
  /// **'切换周课表视图'**
  String get teacherQ15;

  /// No description provided for @teacherQ14.
  ///
  /// In zh, this message translates to:
  /// **'切换列表视图'**
  String get teacherQ14;

  /// No description provided for @teacherQ13.
  ///
  /// In zh, this message translates to:
  /// **'教师 / 全校课表查询'**
  String get teacherQ13;

  /// No description provided for @teacherQ12.
  ///
  /// In zh, this message translates to:
  /// **'已将「{p0}」加入本地旁听课表'**
  String teacherQ12(Object p0);

  /// No description provided for @teacherQ10.
  ///
  /// In zh, this message translates to:
  /// **'查询失败：{p0}'**
  String teacherQ10(Object p0);

  /// No description provided for @teacherQ9.
  ///
  /// In zh, this message translates to:
  /// **'教务会话未登录或已过期：{p0}'**
  String teacherQ9(Object p0);

  /// No description provided for @teacherQ8.
  ///
  /// In zh, this message translates to:
  /// **'未查询到相关排课，请检查关键词或确认当前已登录教务系统'**
  String get teacherQ8;

  /// No description provided for @teacherQ7.
  ///
  /// In zh, this message translates to:
  /// **'请输入关键词后再查询'**
  String get teacherQ7;

  /// No description provided for @teacherQModeTeacher.
  ///
  /// In zh, this message translates to:
  /// **'按教师查课表'**
  String get teacherQModeTeacher;

  /// No description provided for @teacherQModeCourse.
  ///
  /// In zh, this message translates to:
  /// **'按课程查开课'**
  String get teacherQModeCourse;

  /// No description provided for @teacherQHintTeacher.
  ///
  /// In zh, this message translates to:
  /// **'输入教师姓名，如：张伟'**
  String get teacherQHintTeacher;

  /// No description provided for @teacherQHintCourse.
  ///
  /// In zh, this message translates to:
  /// **'输入课程名称，如：操作系统'**
  String get teacherQHintCourse;

  /// No description provided for @teacherQDemo.
  ///
  /// In zh, this message translates to:
  /// **'演示模式下无法查询全校课表，请退出演示并登录教务账号后使用'**
  String get teacherQDemo;

  /// No description provided for @teacherQNoTeacher.
  ///
  /// In zh, this message translates to:
  /// **'教务系统中没有姓名包含「{p0}」的教师'**
  String teacherQNoTeacher(Object p0);

  /// No description provided for @teacherQPickTeacher.
  ///
  /// In zh, this message translates to:
  /// **'找到 {p0} 位匹配的教师，请选择：'**
  String teacherQPickTeacher(Object p0);

  /// No description provided for @libraryDueDate.
  ///
  /// In zh, this message translates to:
  /// **'应还日期：{p0}'**
  String libraryDueDate(Object p0);

  /// No description provided for @libraryRenewed.
  ///
  /// In zh, this message translates to:
  /// **' · 已续借{p0}次'**
  String libraryRenewed(Object p0);

  /// No description provided for @semReportGpaSemester.
  ///
  /// In zh, this message translates to:
  /// **'本学期 GPA {p0}'**
  String semReportGpaSemester(Object p0);

  /// No description provided for @semReportGpaCumulative.
  ///
  /// In zh, this message translates to:
  /// **'累计 GPA {p0}'**
  String semReportGpaCumulative(Object p0);

  /// No description provided for @teacherQAuditNoteTeacher.
  ///
  /// In zh, this message translates to:
  /// **'来自全校教师查询旁听'**
  String get teacherQAuditNoteTeacher;

  /// No description provided for @teacherQAuditNoteCourse.
  ///
  /// In zh, this message translates to:
  /// **'来自全校课程查询旁听'**
  String get teacherQAuditNoteCourse;

  /// No description provided for @courseDetailSheet69.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get courseDetailSheet69;

  /// No description provided for @courseDetailSheet68.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get courseDetailSheet68;

  /// No description provided for @courseDetailSheet67.
  ///
  /// In zh, this message translates to:
  /// **'选择日期'**
  String get courseDetailSheet67;

  /// No description provided for @courseDetailSheet66.
  ///
  /// In zh, this message translates to:
  /// **'修改日期'**
  String get courseDetailSheet66;

  /// No description provided for @courseDetailSheet65.
  ///
  /// In zh, this message translates to:
  /// **'截止日期：未设置'**
  String get courseDetailSheet65;

  /// No description provided for @courseDetailSheet64.
  ///
  /// In zh, this message translates to:
  /// **'截止日期：{p0}'**
  String courseDetailSheet64(Object p0);

  /// No description provided for @courseDetailSheet63.
  ///
  /// In zh, this message translates to:
  /// **'例如：提交第三章课后作业 / 实验二报告'**
  String get courseDetailSheet63;

  /// No description provided for @courseDetailSheet62.
  ///
  /// In zh, this message translates to:
  /// **'任务名称'**
  String get courseDetailSheet62;

  /// No description provided for @courseDetailSheet61.
  ///
  /// In zh, this message translates to:
  /// **'新增作业 / DDL：{p0}'**
  String courseDetailSheet61(Object p0);

  /// No description provided for @courseDetailSheet60.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get courseDetailSheet60;

  /// No description provided for @courseDetailSheet59.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get courseDetailSheet59;

  /// No description provided for @courseDetailSheet58.
  ///
  /// In zh, this message translates to:
  /// **'例如：平时30%+期末70%，实验需交纸质报告'**
  String get courseDetailSheet58;

  /// No description provided for @courseDetailSheet57.
  ///
  /// In zh, this message translates to:
  /// **'课堂要求 / 考核方式备忘'**
  String get courseDetailSheet57;

  /// No description provided for @courseDetailSheet56.
  ///
  /// In zh, this message translates to:
  /// **'例如：teacher@njust.edu.cn'**
  String get courseDetailSheet56;

  /// No description provided for @courseDetailSheet55.
  ///
  /// In zh, this message translates to:
  /// **'教师邮箱 / 办公室'**
  String get courseDetailSheet55;

  /// No description provided for @courseDetailSheet54.
  ///
  /// In zh, this message translates to:
  /// **'可选，方便一键复制'**
  String get courseDetailSheet54;

  /// No description provided for @courseDetailSheet53.
  ///
  /// In zh, this message translates to:
  /// **'课程 QQ/微信群号'**
  String get courseDetailSheet53;

  /// No description provided for @courseDetailSheet52.
  ///
  /// In zh, this message translates to:
  /// **'课程备注：{p0}'**
  String courseDetailSheet52(Object p0);

  /// No description provided for @courseDetailSheet51.
  ///
  /// In zh, this message translates to:
  /// **'手动调课'**
  String get courseDetailSheet51;

  /// No description provided for @courseDetailSheet50.
  ///
  /// In zh, this message translates to:
  /// **'确认调课'**
  String get courseDetailSheet50;

  /// No description provided for @courseDetailSheet49.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get courseDetailSheet49;

  /// No description provided for @courseDetailSheet48.
  ///
  /// In zh, this message translates to:
  /// **'新教室（可选）'**
  String get courseDetailSheet48;

  /// No description provided for @courseDetailSheet47.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节'**
  String courseDetailSheet47(Object p0);

  /// No description provided for @courseDetailSheet46.
  ///
  /// In zh, this message translates to:
  /// **'中午 (第14节)'**
  String get courseDetailSheet46;

  /// No description provided for @courseDetailSheet45.
  ///
  /// In zh, this message translates to:
  /// **'结束节'**
  String get courseDetailSheet45;

  /// No description provided for @courseDetailSheet44.
  ///
  /// In zh, this message translates to:
  /// **'中午 (第14节)'**
  String get courseDetailSheet44;

  /// No description provided for @courseDetailSheet43.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节'**
  String courseDetailSheet43(Object p0);

  /// No description provided for @courseDetailSheet42.
  ///
  /// In zh, this message translates to:
  /// **'开始节'**
  String get courseDetailSheet42;

  /// No description provided for @courseDetailSheet34.
  ///
  /// In zh, this message translates to:
  /// **'星期'**
  String get courseDetailSheet34;

  /// No description provided for @courseDetailSheet33.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周'**
  String courseDetailSheet33(Object p0);

  /// No description provided for @courseDetailSheet32.
  ///
  /// In zh, this message translates to:
  /// **'目标周次'**
  String get courseDetailSheet32;

  /// No description provided for @courseDetailSheet31.
  ///
  /// In zh, this message translates to:
  /// **'将第{p0}周课程调整到：'**
  String courseDetailSheet31(Object p0);

  /// No description provided for @courseDetailSheet30.
  ///
  /// In zh, this message translates to:
  /// **'调课：{p0}'**
  String courseDetailSheet30(Object p0);

  /// No description provided for @courseDetailSheet29.
  ///
  /// In zh, this message translates to:
  /// **'新增作业 / DDL'**
  String get courseDetailSheet29;

  /// No description provided for @courseDetailSheet28.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 截止'**
  String courseDetailSheet28(Object p0);

  /// No description provided for @courseDetailSheet27.
  ///
  /// In zh, this message translates to:
  /// **'教师联系：{p0}'**
  String courseDetailSheet27(Object p0);

  /// No description provided for @courseDetailSheet26.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get courseDetailSheet26;

  /// No description provided for @courseDetailSheet25.
  ///
  /// In zh, this message translates to:
  /// **'已复制课程群号：{p0}'**
  String courseDetailSheet25(Object p0);

  /// No description provided for @courseDetailSheet24.
  ///
  /// In zh, this message translates to:
  /// **'课程群：{p0}'**
  String courseDetailSheet24(Object p0);

  /// No description provided for @courseDetailSheet23.
  ///
  /// In zh, this message translates to:
  /// **'编辑备注'**
  String get courseDetailSheet23;

  /// No description provided for @courseDetailSheet22.
  ///
  /// In zh, this message translates to:
  /// **'添备注'**
  String get courseDetailSheet22;

  /// No description provided for @courseDetailSheet21.
  ///
  /// In zh, this message translates to:
  /// **'课堂备忘与作业 DDL'**
  String get courseDetailSheet21;

  /// No description provided for @courseDetailSheet20.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get courseDetailSheet20;

  /// No description provided for @courseDetailSheet19.
  ///
  /// In zh, this message translates to:
  /// **'单周调课'**
  String get courseDetailSheet19;

  /// No description provided for @courseDetailSheet18.
  ///
  /// In zh, this message translates to:
  /// **'单周停课'**
  String get courseDetailSheet18;

  /// No description provided for @courseDetailSheet17.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周停课'**
  String courseDetailSheet17(Object p0);

  /// No description provided for @courseDetailSheet16.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get courseDetailSheet16;

  /// No description provided for @courseDetailSheet15.
  ///
  /// In zh, this message translates to:
  /// **'卡片专属配色'**
  String get courseDetailSheet15;

  /// No description provided for @courseDetailSheet14.
  ///
  /// In zh, this message translates to:
  /// **'备注: {p0}'**
  String courseDetailSheet14(Object p0);

  /// No description provided for @courseDetailSheet13.
  ///
  /// In zh, this message translates to:
  /// **'分组: {p0}'**
  String courseDetailSheet13(Object p0);

  /// No description provided for @courseDetailSheet12.
  ///
  /// In zh, this message translates to:
  /// **'学分: {p0}'**
  String courseDetailSheet12(Object p0);

  /// No description provided for @courseDetailSheet11.
  ///
  /// In zh, this message translates to:
  /// **'课程编号: {p0}'**
  String courseDetailSheet11(Object p0);

  /// No description provided for @courseDetailSheet10.
  ///
  /// In zh, this message translates to:
  /// **'教师: {p0}'**
  String courseDetailSheet10(Object p0);

  /// No description provided for @courseDetailSheet9.
  ///
  /// In zh, this message translates to:
  /// **'教室: {p0}'**
  String courseDetailSheet9(Object p0);

  /// No description provided for @courseDetailSheet8.
  ///
  /// In zh, this message translates to:
  /// **'周次: {p0}'**
  String courseDetailSheet8(Object p0);

  /// No description provided for @courseDetailSheet7.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} ({p2} 北京时间)'**
  String courseDetailSheet7(Object p0, Object p1, Object p2);

  /// No description provided for @interactiveFeatureTour35.
  ///
  /// In zh, this message translates to:
  /// **'跳过引导'**
  String get interactiveFeatureTour35;

  /// No description provided for @interactiveFeatureTour34.
  ///
  /// In zh, this message translates to:
  /// **'实操引导 {p0}/{p1}'**
  String interactiveFeatureTour34(Object p0, Object p1);

  /// No description provided for @interactiveFeatureTour33.
  ///
  /// In zh, this message translates to:
  /// **'跳过此步'**
  String get interactiveFeatureTour33;

  /// No description provided for @interactiveFeatureTour32.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get interactiveFeatureTour32;

  /// No description provided for @interactiveFeatureTour31.
  ///
  /// In zh, this message translates to:
  /// **'完成引导'**
  String get interactiveFeatureTour31;

  /// No description provided for @interactiveFeatureTour30.
  ///
  /// In zh, this message translates to:
  /// **'可以继续点击试试，或点右侧下一步'**
  String get interactiveFeatureTour30;

  /// No description provided for @interactiveFeatureTour29.
  ///
  /// In zh, this message translates to:
  /// **'点进去看看，返回即完成引导 →'**
  String get interactiveFeatureTour29;

  /// No description provided for @interactiveFeatureTour28.
  ///
  /// In zh, this message translates to:
  /// **'进入后可添加 3 款桌面小组件并设置课前 / 考前提醒；设置页下方还能开启液态玻璃，或随时重温本引导。'**
  String get interactiveFeatureTour28;

  /// No description provided for @interactiveFeatureTour27.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件与上课提醒'**
  String get interactiveFeatureTour27;

  /// No description provided for @interactiveFeatureTour26.
  ///
  /// In zh, this message translates to:
  /// **'点击高亮的「设置」→'**
  String get interactiveFeatureTour26;

  /// No description provided for @interactiveFeatureTour25.
  ///
  /// In zh, this message translates to:
  /// **'点击底部「设置」，在这里配置桌面小组件、上课提醒、液态玻璃、配色、壁纸和版本更新。'**
  String get interactiveFeatureTour25;

  /// No description provided for @interactiveFeatureTour24.
  ///
  /// In zh, this message translates to:
  /// **'进入设置与外观中心'**
  String get interactiveFeatureTour24;

  /// No description provided for @interactiveFeatureTour23.
  ///
  /// In zh, this message translates to:
  /// **'点开「校园地图」→'**
  String get interactiveFeatureTour23;

  /// No description provided for @interactiveFeatureTour22.
  ///
  /// In zh, this message translates to:
  /// **'地图、校历、空教室、教学评价、图书馆等校园工具都在这一页，也可以用顶部的搜索框直接查找，长按卡片还能调整顺序。先打开「校园地图」试试，返回后自动进入下一步。'**
  String get interactiveFeatureTour22;

  /// No description provided for @interactiveFeatureTour21.
  ///
  /// In zh, this message translates to:
  /// **'体验校园工具'**
  String get interactiveFeatureTour21;

  /// No description provided for @interactiveFeatureTour20.
  ///
  /// In zh, this message translates to:
  /// **'点击高亮的「功能」→'**
  String get interactiveFeatureTour20;

  /// No description provided for @interactiveFeatureTour19.
  ///
  /// In zh, this message translates to:
  /// **'点击底部「功能」，这里有考试安排、空教室、校区地图、校历、失物招领、好友空闲对比和服务导航。'**
  String get interactiveFeatureTour19;

  /// No description provided for @interactiveFeatureTour18.
  ///
  /// In zh, this message translates to:
  /// **'打开南理工校园工具箱'**
  String get interactiveFeatureTour18;

  /// No description provided for @interactiveFeatureTour14.
  ///
  /// In zh, this message translates to:
  /// **'点开高亮的考试卡片 →'**
  String get interactiveFeatureTour14;

  /// No description provided for @interactiveFeatureTour13.
  ///
  /// In zh, this message translates to:
  /// **'功能页顶部会显示最近一场考试的倒计时、时间和考场座位，点开可看全部。里面的「新增考试」可手动添加随堂测验或考级日程，同样会收到考前提醒，也会标在万年历上。'**
  String get interactiveFeatureTour13;

  /// No description provided for @interactiveFeatureTour12.
  ///
  /// In zh, this message translates to:
  /// **'查看考试倒计时'**
  String get interactiveFeatureTour12;

  /// No description provided for @interactiveFeatureTour11.
  ///
  /// In zh, this message translates to:
  /// **'点一下筛选按钮 →'**
  String get interactiveFeatureTour11;

  /// No description provided for @interactiveFeatureTour10.
  ///
  /// In zh, this message translates to:
  /// **'高亮按钮可按学期筛选。成绩按学期收起，点标题展开；课程前的勾选框决定是否计入绩点和均分。'**
  String get interactiveFeatureTour10;

  /// No description provided for @interactiveFeatureTour9.
  ///
  /// In zh, this message translates to:
  /// **'按学期查看成绩'**
  String get interactiveFeatureTour9;

  /// No description provided for @interactiveFeatureTour8.
  ///
  /// In zh, this message translates to:
  /// **'点击高亮的「成绩」→'**
  String get interactiveFeatureTour8;

  /// No description provided for @interactiveFeatureTour7.
  ///
  /// In zh, this message translates to:
  /// **'点击底部「成绩」进入成绩页。以后也可以直接左右滑动切换页面；课表页的横滑用来翻周，要先长按再左右拖动才会切页。'**
  String get interactiveFeatureTour7;

  /// No description provided for @interactiveFeatureTour6.
  ///
  /// In zh, this message translates to:
  /// **'进入成绩与绩点'**
  String get interactiveFeatureTour6;

  /// No description provided for @interactiveFeatureTour5.
  ///
  /// In zh, this message translates to:
  /// **'点开菜单看看 →'**
  String get interactiveFeatureTour5;

  /// No description provided for @interactiveFeatureTour4.
  ///
  /// In zh, this message translates to:
  /// **'右上角「更多」菜单里有按日期查看、自定义添课、单周停课 / 调课 / 加课、全屏课表、教务同步，以及课表图片和锁屏壁纸导出。'**
  String get interactiveFeatureTour4;

  /// No description provided for @interactiveFeatureTour3.
  ///
  /// In zh, this message translates to:
  /// **'调课、全屏与锁屏壁纸'**
  String get interactiveFeatureTour3;

  /// No description provided for @interactiveFeatureTour2.
  ///
  /// In zh, this message translates to:
  /// **'多点几次，看看视图变化 →'**
  String get interactiveFeatureTour2;

  /// No description provided for @interactiveFeatureTour1.
  ///
  /// In zh, this message translates to:
  /// **'点击高亮按钮在「日 / 周 / 学期」课表间轮换，长按可直接选择。右上角「更多」菜单里的「按日期查看」会打开万年历，带农历、节气、节假日和考试标记，点学期内任意一天即可跳到当天课表。'**
  String get interactiveFeatureTour1;

  /// No description provided for @interactiveFeatureTour0.
  ///
  /// In zh, this message translates to:
  /// **'切换日 / 周 / 学期课表'**
  String get interactiveFeatureTour0;

  /// No description provided for @webdavBackupCard25.
  ///
  /// In zh, this message translates to:
  /// **'删除远端文件'**
  String get webdavBackupCard25;

  /// No description provided for @webdavBackupCard24.
  ///
  /// In zh, this message translates to:
  /// **'从此备份恢复'**
  String get webdavBackupCard24;

  /// No description provided for @webdavBackupCard23.
  ///
  /// In zh, this message translates to:
  /// **'云端备份记录（点击可恢复）'**
  String get webdavBackupCard23;

  /// No description provided for @webdavBackupCard22.
  ///
  /// In zh, this message translates to:
  /// **'上传云备份'**
  String get webdavBackupCard22;

  /// No description provided for @webdavBackupCard21.
  ///
  /// In zh, this message translates to:
  /// **'测试与刷新列表'**
  String get webdavBackupCard21;

  /// No description provided for @webdavBackupCard20.
  ///
  /// In zh, this message translates to:
  /// **'应用密码（Android Keystore 加密存储）'**
  String get webdavBackupCard20;

  /// No description provided for @webdavBackupCard19.
  ///
  /// In zh, this message translates to:
  /// **'远端目录'**
  String get webdavBackupCard19;

  /// No description provided for @webdavBackupCard18.
  ///
  /// In zh, this message translates to:
  /// **'账号 / 邮箱'**
  String get webdavBackupCard18;

  /// No description provided for @webdavBackupCard17.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 服务器地址'**
  String get webdavBackupCard17;

  /// No description provided for @webdavBackupCard16.
  ///
  /// In zh, this message translates to:
  /// **'坚果云需在安全选项生成第三方应用密码'**
  String get webdavBackupCard16;

  /// No description provided for @webdavBackupCard15.
  ///
  /// In zh, this message translates to:
  /// **'填入坚果云预设'**
  String get webdavBackupCard15;

  /// No description provided for @webdavBackupCard14.
  ///
  /// In zh, this message translates to:
  /// **'换手机不丢课表、笔记与调课记录'**
  String get webdavBackupCard14;

  /// No description provided for @webdavBackupCard13.
  ///
  /// In zh, this message translates to:
  /// **'已配置 {p0} · 目录 {p1}'**
  String webdavBackupCard13(Object p0, Object p1);

  /// No description provided for @webdavBackupCard12.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 云端备份（坚果云 / Nextcloud）'**
  String get webdavBackupCard12;

  /// No description provided for @webdavBackupCard11.
  ///
  /// In zh, this message translates to:
  /// **'已删除云端备份 {p0}'**
  String webdavBackupCard11(Object p0);

  /// No description provided for @webdavBackupCard10.
  ///
  /// In zh, this message translates to:
  /// **'已从云端恢复 {p0}'**
  String webdavBackupCard10(Object p0);

  /// No description provided for @webdavBackupCard9.
  ///
  /// In zh, this message translates to:
  /// **'正在下载并恢复 {p0}...'**
  String webdavBackupCard9(Object p0);

  /// No description provided for @webdavBackupCard8.
  ///
  /// In zh, this message translates to:
  /// **'确认恢复'**
  String get webdavBackupCard8;

  /// No description provided for @webdavBackupCard7.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get webdavBackupCard7;

  /// No description provided for @webdavBackupCard6.
  ///
  /// In zh, this message translates to:
  /// **'将使用云端文件 {p0} 覆盖本地课表、成绩、考试、设置与笔记，是否继续？'**
  String webdavBackupCard6(Object p0);

  /// No description provided for @webdavBackupCard5.
  ///
  /// In zh, this message translates to:
  /// **'确认从云端恢复备份'**
  String get webdavBackupCard5;

  /// No description provided for @webdavBackupCard4.
  ///
  /// In zh, this message translates to:
  /// **'云端备份成功：{p0}'**
  String webdavBackupCard4(Object p0);

  /// No description provided for @webdavBackupCard3.
  ///
  /// In zh, this message translates to:
  /// **'正在打包并上传备份到 WebDAV...'**
  String get webdavBackupCard3;

  /// No description provided for @webdavBackupCard2.
  ///
  /// In zh, this message translates to:
  /// **'连接成功，云端共有 {p0} 个 .jjyybackup 备份'**
  String webdavBackupCard2(Object p0);

  /// No description provided for @webdavBackupCard1.
  ///
  /// In zh, this message translates to:
  /// **'正在连接 WebDAV 服务器...'**
  String get webdavBackupCard1;

  /// No description provided for @webdavBackupCard0.
  ///
  /// In zh, this message translates to:
  /// **'请先填写 WebDAV 地址、账号和第三方应用密码'**
  String get webdavBackupCard0;

  /// No description provided for @appAboutDialog24.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get appAboutDialog24;

  /// No description provided for @appAboutDialog23.
  ///
  /// In zh, this message translates to:
  /// **'复制地址'**
  String get appAboutDialog23;

  /// No description provided for @appAboutDialog22.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get appAboutDialog22;

  /// No description provided for @appAboutDialog21.
  ///
  /// In zh, this message translates to:
  /// **'GitHub 仓库地址'**
  String get appAboutDialog21;

  /// No description provided for @appAboutDialog20.
  ///
  /// In zh, this message translates to:
  /// **'GitHub 仓库地址'**
  String get appAboutDialog20;

  /// No description provided for @appAboutDialog19.
  ///
  /// In zh, this message translates to:
  /// **'GitHub 开源仓库'**
  String get appAboutDialog19;

  /// No description provided for @appAboutDialog18.
  ///
  /// In zh, this message translates to:
  /// **'CNB 仓库地址'**
  String get appAboutDialog18;

  /// No description provided for @appAboutDialog17.
  ///
  /// In zh, this message translates to:
  /// **'CNB 仓库地址'**
  String get appAboutDialog17;

  /// No description provided for @appAboutDialog16.
  ///
  /// In zh, this message translates to:
  /// **'CNB 国内仓库'**
  String get appAboutDialog16;

  /// No description provided for @appAboutDialog15.
  ///
  /// In zh, this message translates to:
  /// **'代码与发布仓库'**
  String get appAboutDialog15;

  /// No description provided for @appAboutDialog14.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get appAboutDialog14;

  /// No description provided for @appAboutDialog13.
  ///
  /// In zh, this message translates to:
  /// **'发送邮件'**
  String get appAboutDialog13;

  /// No description provided for @appAboutDialog12.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get appAboutDialog12;

  /// No description provided for @appAboutDialog11.
  ///
  /// In zh, this message translates to:
  /// **'复制邮箱'**
  String get appAboutDialog11;

  /// No description provided for @appAboutDialog10.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get appAboutDialog10;

  /// No description provided for @appAboutDialog9.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get appAboutDialog9;

  /// No description provided for @appAboutDialog8.
  ///
  /// In zh, this message translates to:
  /// **'开发者'**
  String get appAboutDialog8;

  /// No description provided for @appAboutDialog7.
  ///
  /// In zh, this message translates to:
  /// **'开发者'**
  String get appAboutDialog7;

  /// No description provided for @appAboutDialog6.
  ///
  /// In zh, this message translates to:
  /// **'南京理工大学课表与校园学业助手'**
  String get appAboutDialog6;

  /// No description provided for @appAboutDialog5.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表'**
  String get appAboutDialog5;

  /// No description provided for @appAboutDialog4.
  ///
  /// In zh, this message translates to:
  /// **'已复制{p0}：{p1}'**
  String appAboutDialog4(Object p0, Object p1);

  /// No description provided for @appAboutDialog3.
  ///
  /// In zh, this message translates to:
  /// **'南京理工大学'**
  String get appAboutDialog3;

  /// No description provided for @appAboutDialog2.
  ///
  /// In zh, this message translates to:
  /// **'计算机科学与工程学院'**
  String get appAboutDialog2;

  /// No description provided for @appAboutDialog0.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get appAboutDialog0;

  /// No description provided for @perpetualCalendarSheet22.
  ///
  /// In zh, this message translates to:
  /// **'查看当天课表'**
  String get perpetualCalendarSheet22;

  /// No description provided for @perpetualCalendarSheet21.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get perpetualCalendarSheet21;

  /// No description provided for @perpetualCalendarSheet20.
  ///
  /// In zh, this message translates to:
  /// **'农历 {p0}'**
  String perpetualCalendarSheet20(Object p0);

  /// No description provided for @perpetualCalendarSheet18.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get perpetualCalendarSheet18;

  /// No description provided for @perpetualCalendarSheet17.
  ///
  /// In zh, this message translates to:
  /// **'{p0}年 {p1}月'**
  String perpetualCalendarSheet17(Object p0, Object p1);

  /// No description provided for @perpetualCalendarSheet16.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get perpetualCalendarSheet16;

  /// No description provided for @perpetualCalendarSheet15.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 场考试'**
  String perpetualCalendarSheet15(Object p0);

  /// No description provided for @perpetualCalendarSheet14.
  ///
  /// In zh, this message translates to:
  /// **'节气 · {p0}'**
  String perpetualCalendarSheet14(Object p0);

  /// No description provided for @perpetualCalendarSheet13.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 调休上班'**
  String perpetualCalendarSheet13(Object p0);

  /// No description provided for @perpetualCalendarSheet12.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 放假'**
  String perpetualCalendarSheet12(Object p0);

  /// No description provided for @perpetualCalendarSheet11.
  ///
  /// In zh, this message translates to:
  /// **'跳转'**
  String get perpetualCalendarSheet11;

  /// No description provided for @perpetualCalendarSheet10.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get perpetualCalendarSheet10;

  /// No description provided for @perpetualCalendarSheet9.
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get perpetualCalendarSheet9;

  /// No description provided for @perpetualCalendarSheet8.
  ///
  /// In zh, this message translates to:
  /// **'年'**
  String get perpetualCalendarSheet8;

  /// No description provided for @perpetualCalendarSheet7.
  ///
  /// In zh, this message translates to:
  /// **'跳转到年月'**
  String get perpetualCalendarSheet7;

  /// No description provided for @updateDialog16.
  ///
  /// In zh, this message translates to:
  /// **'前往下载'**
  String get updateDialog16;

  /// No description provided for @updateDialog15.
  ///
  /// In zh, this message translates to:
  /// **'立即更新'**
  String get updateDialog15;

  /// No description provided for @updateDialog14.
  ///
  /// In zh, this message translates to:
  /// **'重试下载'**
  String get updateDialog14;

  /// No description provided for @updateDialog13.
  ///
  /// In zh, this message translates to:
  /// **'立即安装'**
  String get updateDialog13;

  /// No description provided for @updateDialog12.
  ///
  /// In zh, this message translates to:
  /// **'去授权安装'**
  String get updateDialog12;

  /// No description provided for @updateDialog11.
  ///
  /// In zh, this message translates to:
  /// **'浏览器打开'**
  String get updateDialog11;

  /// No description provided for @updateDialog10.
  ///
  /// In zh, this message translates to:
  /// **'稍后再说'**
  String get updateDialog10;

  /// No description provided for @updateDialog9.
  ///
  /// In zh, this message translates to:
  /// **'忽略此版本'**
  String get updateDialog9;

  /// No description provided for @updateDialog8.
  ///
  /// In zh, this message translates to:
  /// **'取消下载'**
  String get updateDialog8;

  /// No description provided for @updateDialog7.
  ///
  /// In zh, this message translates to:
  /// **'安装包已下载完毕，系统安装器正在打开。如未自动弹出，可点击「立即安装」。'**
  String get updateDialog7;

  /// No description provided for @updateDialog6.
  ///
  /// In zh, this message translates to:
  /// **'安装包已下载就绪。请点击下方「去授权安装」，开启「允许安装来自此来源的应用」后返回，再点「立即安装」。'**
  String get updateDialog6;

  /// No description provided for @updateDialog5.
  ///
  /// In zh, this message translates to:
  /// **'正在下载 {p0}...'**
  String updateDialog5(Object p0);

  /// No description provided for @updateDialog4.
  ///
  /// In zh, this message translates to:
  /// **'正在下载 {p0} / {p1} ({p2}%)'**
  String updateDialog4(Object p0, Object p1, Object p2);

  /// No description provided for @updateDialog3.
  ///
  /// In zh, this message translates to:
  /// **'修复已知问题并优化使用体验。'**
  String get updateDialog3;

  /// No description provided for @updateDialog2.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get updateDialog2;

  /// No description provided for @updateDialog1.
  ///
  /// In zh, this message translates to:
  /// **'拉起安装器失败: {p0}'**
  String updateDialog1(Object p0);

  /// No description provided for @updateDialog0.
  ///
  /// In zh, this message translates to:
  /// **'未知大小'**
  String get updateDialog0;

  /// No description provided for @perpetualDayInSemester.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} · 第 {p2} 周'**
  String perpetualDayInSemester(Object p0, Object p1, Object p2);

  /// No description provided for @perpetualDayOutside.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} · 不在本学期'**
  String perpetualDayOutside(Object p0, Object p1);

  /// No description provided for @creditCoursesPassed.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 门已通过'**
  String creditCoursesPassed(Object p0);

  /// No description provided for @creditCoursesPassedInProgress.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 门已通过 · {p1} 门在修'**
  String creditCoursesPassedInProgress(Object p0, Object p1);

  /// No description provided for @schedulePoster21.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个时段'**
  String schedulePoster21(Object p0);

  /// No description provided for @schedulePoster20.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表 · 南京理工大学'**
  String get schedulePoster20;

  /// No description provided for @schedulePoster19.
  ///
  /// In zh, this message translates to:
  /// **'周{p0}'**
  String schedulePoster19(Object p0);

  /// No description provided for @schedulePoster18.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 周课表{p1}'**
  String schedulePoster18(Object p0, Object p1);

  /// No description provided for @schedulePoster10.
  ///
  /// In zh, this message translates to:
  /// **'深色壁纸'**
  String get schedulePoster10;

  /// No description provided for @schedulePoster9.
  ///
  /// In zh, this message translates to:
  /// **'显示周末'**
  String get schedulePoster9;

  /// No description provided for @schedulePoster8.
  ///
  /// In zh, this message translates to:
  /// **'显示教室'**
  String get schedulePoster8;

  /// No description provided for @schedulePoster7.
  ///
  /// In zh, this message translates to:
  /// **'保存到相册'**
  String get schedulePoster7;

  /// No description provided for @schedulePoster6.
  ///
  /// In zh, this message translates to:
  /// **'导出中...'**
  String get schedulePoster6;

  /// No description provided for @schedulePoster5.
  ///
  /// In zh, this message translates to:
  /// **'导出课表图片 / 壁纸'**
  String get schedulePoster5;

  /// No description provided for @schedulePoster4.
  ///
  /// In zh, this message translates to:
  /// **'导出图片失败: {p0}'**
  String schedulePoster4(Object p0);

  /// No description provided for @schedulePoster3.
  ///
  /// In zh, this message translates to:
  /// **'生成 PNG 图片数据失败'**
  String get schedulePoster3;

  /// No description provided for @schedulePoster2.
  ///
  /// In zh, this message translates to:
  /// **'无法捕获课表画布'**
  String get schedulePoster2;

  /// No description provided for @feedback13.
  ///
  /// In zh, this message translates to:
  /// **'发送反馈'**
  String get feedback13;

  /// No description provided for @feedback12.
  ///
  /// In zh, this message translates to:
  /// **'正在发送...'**
  String get feedback12;

  /// No description provided for @feedback11.
  ///
  /// In zh, this message translates to:
  /// **'复制内容'**
  String get feedback11;

  /// No description provided for @feedback10.
  ///
  /// In zh, this message translates to:
  /// **'已复制反馈内容到剪贴板'**
  String get feedback10;

  /// No description provided for @feedback9.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get feedback9;

  /// No description provided for @feedback8.
  ///
  /// In zh, this message translates to:
  /// **'已复制仓库地址到剪贴板'**
  String get feedback8;

  /// No description provided for @feedback7.
  ///
  /// In zh, this message translates to:
  /// **'复制仓库地址'**
  String get feedback7;

  /// No description provided for @feedback6.
  ///
  /// In zh, this message translates to:
  /// **'项目开源仓库 (CNB)'**
  String get feedback6;

  /// No description provided for @feedback5.
  ///
  /// In zh, this message translates to:
  /// **'自动附带版本号（{p0}）与设备平台，不会上传账号密码或个人隐私'**
  String feedback5(Object p0);

  /// No description provided for @feedback4.
  ///
  /// In zh, this message translates to:
  /// **'QQ / 微信 / 邮箱，方便开发者回复你'**
  String get feedback4;

  /// No description provided for @feedback3.
  ///
  /// In zh, this message translates to:
  /// **'联系方式（选填）'**
  String get feedback3;

  /// No description provided for @feedback2.
  ///
  /// In zh, this message translates to:
  /// **'请描述你遇到的问题或功能建议（至少 4 个字）'**
  String get feedback2;

  /// No description provided for @feedback1.
  ///
  /// In zh, this message translates to:
  /// **'意见将直接推送给开发者，感谢帮助改进 JJYY课表'**
  String get feedback1;

  /// No description provided for @feedback0.
  ///
  /// In zh, this message translates to:
  /// **'意见反馈'**
  String get feedback0;

  /// No description provided for @examEditor13.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get examEditor13;

  /// No description provided for @examEditor11.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get examEditor11;

  /// No description provided for @examEditor10.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get examEditor10;

  /// No description provided for @examEditor9.
  ///
  /// In zh, this message translates to:
  /// **'结束 {p0}'**
  String examEditor9(Object p0);

  /// No description provided for @examEditor8.
  ///
  /// In zh, this message translates to:
  /// **'开始 {p0}'**
  String examEditor8(Object p0);

  /// No description provided for @examEditor7.
  ///
  /// In zh, this message translates to:
  /// **'考试日期'**
  String get examEditor7;

  /// No description provided for @examEditor6.
  ///
  /// In zh, this message translates to:
  /// **'考试类型'**
  String get examEditor6;

  /// No description provided for @examEditor5.
  ///
  /// In zh, this message translates to:
  /// **'座位号'**
  String get examEditor5;

  /// No description provided for @examEditor4.
  ///
  /// In zh, this message translates to:
  /// **'考场/地点'**
  String get examEditor4;

  /// No description provided for @examEditor3.
  ///
  /// In zh, this message translates to:
  /// **'科目名称 *'**
  String get examEditor3;

  /// No description provided for @examEditor2.
  ///
  /// In zh, this message translates to:
  /// **'编辑考试'**
  String get examEditor2;

  /// No description provided for @examEditor1.
  ///
  /// In zh, this message translates to:
  /// **'新增自定义考试'**
  String get examEditor1;

  /// No description provided for @scheduleGrid11.
  ///
  /// In zh, this message translates to:
  /// **'[考试] {p0}'**
  String scheduleGrid11(Object p0);

  /// No description provided for @scheduleGrid10.
  ///
  /// In zh, this message translates to:
  /// **'[非本周] {p0}'**
  String scheduleGrid10(Object p0);

  /// No description provided for @scheduleCourseSemantics.
  ///
  /// In zh, this message translates to:
  /// **'{weekday} 第{start}–{end}节：{name}'**
  String scheduleCourseSemantics(
    Object weekday,
    Object start,
    Object end,
    Object name,
  );

  /// No description provided for @scheduleCourseSemanticsRoom.
  ///
  /// In zh, this message translates to:
  /// **'，教室 {room}'**
  String scheduleCourseSemanticsRoom(Object room);

  /// No description provided for @scheduleCourseSemanticsMore.
  ///
  /// In zh, this message translates to:
  /// **'，另有 {count} 门重叠课程'**
  String scheduleCourseSemanticsMore(Object count);

  /// No description provided for @scheduleCourseSemanticsInactive.
  ///
  /// In zh, this message translates to:
  /// **'（非本周）'**
  String get scheduleCourseSemanticsInactive;

  /// No description provided for @scheduleExamSemantics.
  ///
  /// In zh, this message translates to:
  /// **'考试：{name}，{time}'**
  String scheduleExamSemantics(Object name, Object time);

  /// No description provided for @scheduleTitleTodayHint.
  ///
  /// In zh, this message translates to:
  /// **'点按回到今天'**
  String get scheduleTitleTodayHint;

  /// No description provided for @scheduleGrid9.
  ///
  /// In zh, this message translates to:
  /// **'周{p0}'**
  String scheduleGrid9(Object p0);

  /// No description provided for @scheduleGrid8.
  ///
  /// In zh, this message translates to:
  /// **'{p0}月'**
  String scheduleGrid8(Object p0);

  /// No description provided for @scheduleGrid7.
  ///
  /// In zh, this message translates to:
  /// **'全学期'**
  String get scheduleGrid7;

  /// No description provided for @campusBalance13.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get campusBalance13;

  /// No description provided for @campusBalance12.
  ///
  /// In zh, this message translates to:
  /// **'查询中…'**
  String get campusBalance12;

  /// No description provided for @campusBalance11.
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get campusBalance11;

  /// No description provided for @campusBalance10.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败：{p0}'**
  String campusBalance10(Object p0);

  /// No description provided for @campusBalance9.
  ///
  /// In zh, this message translates to:
  /// **'登录已失效，请重新登录'**
  String get campusBalance9;

  /// No description provided for @campusBalance8.
  ///
  /// In zh, this message translates to:
  /// **'去重新登录'**
  String get campusBalance8;

  /// No description provided for @campusBalance7.
  ///
  /// In zh, this message translates to:
  /// **'刷新余额'**
  String get campusBalance7;

  /// No description provided for @campusBalance6.
  ///
  /// In zh, this message translates to:
  /// **'校园网余额'**
  String get campusBalance6;

  /// No description provided for @campusBalance5.
  ///
  /// In zh, this message translates to:
  /// **'一卡通余额'**
  String get campusBalance5;

  /// No description provided for @campusBalance4.
  ///
  /// In zh, this message translates to:
  /// **'登录后查看'**
  String get campusBalance4;

  /// No description provided for @campusBalance3.
  ///
  /// In zh, this message translates to:
  /// **'网络异常，点击刷新重试'**
  String get campusBalance3;

  /// No description provided for @campusBalance2.
  ///
  /// In zh, this message translates to:
  /// **'登录已失效，重新登录后可查看'**
  String get campusBalance2;

  /// No description provided for @academicUpdates10.
  ///
  /// In zh, this message translates to:
  /// **'M月d日 HH:mm'**
  String get academicUpdates10;

  /// No description provided for @academicUpdates9.
  ///
  /// In zh, this message translates to:
  /// **'查看成绩'**
  String get academicUpdates9;

  /// No description provided for @academicUpdates8.
  ///
  /// In zh, this message translates to:
  /// **'查看考试'**
  String get academicUpdates8;

  /// No description provided for @academicUpdates7.
  ///
  /// In zh, this message translates to:
  /// **'查看考试'**
  String get academicUpdates7;

  /// No description provided for @academicUpdates6.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get academicUpdates6;

  /// No description provided for @academicUpdates5.
  ///
  /// In zh, this message translates to:
  /// **'课表另有 {p0} 项变动，可在课表页「更多 → 课表与教务变动记录」查看。'**
  String academicUpdates5(Object p0);

  /// No description provided for @academicUpdates4.
  ///
  /// In zh, this message translates to:
  /// **'还有 {p0} 场'**
  String academicUpdates4(Object p0);

  /// No description provided for @academicUpdates3.
  ///
  /// In zh, this message translates to:
  /// **'新考试 {p0} 场'**
  String academicUpdates3(Object p0);

  /// No description provided for @academicUpdates2.
  ///
  /// In zh, this message translates to:
  /// **'还有 {p0} 门'**
  String academicUpdates2(Object p0);

  /// No description provided for @academicUpdates1.
  ///
  /// In zh, this message translates to:
  /// **'新成绩 {p0} 门'**
  String academicUpdates1(Object p0);

  /// No description provided for @academicUpdates0.
  ///
  /// In zh, this message translates to:
  /// **'教务有新动态'**
  String get academicUpdates0;

  /// No description provided for @syncDiff12.
  ///
  /// In zh, this message translates to:
  /// **'新排考试'**
  String get syncDiff12;

  /// No description provided for @syncDiff11.
  ///
  /// In zh, this message translates to:
  /// **'{p0} ({p1}学分)'**
  String syncDiff11(Object p0, Object p1);

  /// No description provided for @syncDiff10.
  ///
  /// In zh, this message translates to:
  /// **'新出成绩'**
  String get syncDiff10;

  /// No description provided for @syncDiff9.
  ///
  /// In zh, this message translates to:
  /// **'学期 {p0}'**
  String syncDiff9(Object p0);

  /// No description provided for @syncDiff8.
  ///
  /// In zh, this message translates to:
  /// **'手动同步'**
  String get syncDiff8;

  /// No description provided for @syncDiff7.
  ///
  /// In zh, this message translates to:
  /// **'后台自动同步'**
  String get syncDiff7;

  /// No description provided for @syncDiff6.
  ///
  /// In zh, this message translates to:
  /// **'下次同步发现课程增删、换教室、改周次或新成绩时，将自动在此汇总提醒。'**
  String get syncDiff6;

  /// No description provided for @syncDiff5.
  ///
  /// In zh, this message translates to:
  /// **'暂无课表或成绩变动记录'**
  String get syncDiff5;

  /// No description provided for @syncDiff4.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get syncDiff4;

  /// No description provided for @syncDiff3.
  ///
  /// In zh, this message translates to:
  /// **'最近保留 {p0} 条变动记录'**
  String syncDiff3(Object p0);

  /// No description provided for @syncDiff2.
  ///
  /// In zh, this message translates to:
  /// **'每次同步自动对比新增、删除、换教室与调周次'**
  String get syncDiff2;

  /// No description provided for @syncDiff1.
  ///
  /// In zh, this message translates to:
  /// **'课表与教务变动记录'**
  String get syncDiff1;

  /// No description provided for @syncDiff0.
  ///
  /// In zh, this message translates to:
  /// **'检测到教务更新'**
  String get syncDiff0;

  /// No description provided for @examDetail5.
  ///
  /// In zh, this message translates to:
  /// **'备注: {p0}'**
  String examDetail5(Object p0);

  /// No description provided for @examDetail4.
  ///
  /// In zh, this message translates to:
  /// **'课程编号: {p0}'**
  String examDetail4(Object p0);

  /// No description provided for @examDetail3.
  ///
  /// In zh, this message translates to:
  /// **'校区: {p0}'**
  String examDetail3(Object p0);

  /// No description provided for @examDetail2.
  ///
  /// In zh, this message translates to:
  /// **'座位号: {p0}'**
  String examDetail2(Object p0);

  /// No description provided for @examDetail1.
  ///
  /// In zh, this message translates to:
  /// **'考场: {p0}'**
  String examDetail1(Object p0);

  /// No description provided for @examDetail0.
  ///
  /// In zh, this message translates to:
  /// **'时间: {p0}'**
  String examDetail0(Object p0);

  /// No description provided for @whatsNew1.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get whatsNew1;

  /// No description provided for @whatsNew0.
  ///
  /// In zh, this message translates to:
  /// **'已更新至 v{p0}'**
  String whatsNew0(Object p0);

  /// No description provided for @vectorMap0.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1}课'**
  String vectorMap0(Object p0, Object p1);

  /// No description provided for @dayCell2.
  ///
  /// In zh, this message translates to:
  /// **'考'**
  String get dayCell2;

  /// No description provided for @dayCell1.
  ///
  /// In zh, this message translates to:
  /// **'班'**
  String get dayCell1;

  /// No description provided for @dayCell0.
  ///
  /// In zh, this message translates to:
  /// **'休'**
  String get dayCell0;

  /// No description provided for @weekSelector1.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周'**
  String weekSelector1(Object p0);

  /// No description provided for @weekSelector0.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周·本周'**
  String weekSelector0(Object p0);

  /// No description provided for @posterModeShareCard.
  ///
  /// In zh, this message translates to:
  /// **'标准分享图'**
  String get posterModeShareCard;

  /// No description provided for @posterModeWallpaper.
  ///
  /// In zh, this message translates to:
  /// **'锁屏壁纸 (9:20)'**
  String get posterModeWallpaper;

  /// No description provided for @gridExamSeat.
  ///
  /// In zh, this message translates to:
  /// **'{p0}座'**
  String gridExamSeat(Object p0);

  /// No description provided for @scoreFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get scoreFilterAll;

  /// No description provided for @scoreFilterRequired.
  ///
  /// In zh, this message translates to:
  /// **'必修'**
  String get scoreFilterRequired;

  /// No description provided for @scoreFilterElective.
  ///
  /// In zh, this message translates to:
  /// **'选修'**
  String get scoreFilterElective;

  /// No description provided for @scoreFilterFailed.
  ///
  /// In zh, this message translates to:
  /// **'未通过'**
  String get scoreFilterFailed;

  /// No description provided for @scoreSortDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认顺序'**
  String get scoreSortDefault;

  /// No description provided for @scoreSortScoreDesc.
  ///
  /// In zh, this message translates to:
  /// **'成绩从高到低'**
  String get scoreSortScoreDesc;

  /// No description provided for @scoreSortScoreAsc.
  ///
  /// In zh, this message translates to:
  /// **'成绩从低到高'**
  String get scoreSortScoreAsc;

  /// No description provided for @scoreSortCreditDesc.
  ///
  /// In zh, this message translates to:
  /// **'学分从高到低'**
  String get scoreSortCreditDesc;

  /// No description provided for @scoreSortDefaultShort.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get scoreSortDefaultShort;

  /// No description provided for @scoreSortScoreDescShort.
  ///
  /// In zh, this message translates to:
  /// **'高分优先'**
  String get scoreSortScoreDescShort;

  /// No description provided for @scoreSortScoreAscShort.
  ///
  /// In zh, this message translates to:
  /// **'低分优先'**
  String get scoreSortScoreAscShort;

  /// No description provided for @scoreSortCreditDescShort.
  ///
  /// In zh, this message translates to:
  /// **'学分优先'**
  String get scoreSortCreditDescShort;

  /// No description provided for @scheduleModeDay.
  ///
  /// In zh, this message translates to:
  /// **'当日课程'**
  String get scheduleModeDay;

  /// No description provided for @scheduleModeWeek.
  ///
  /// In zh, this message translates to:
  /// **'周课表'**
  String get scheduleModeWeek;

  /// No description provided for @scheduleModeSemester.
  ///
  /// In zh, this message translates to:
  /// **'学期课表'**
  String get scheduleModeSemester;

  /// No description provided for @loginVmCookieImported.
  ///
  /// In zh, this message translates to:
  /// **'已导入会话 Cookie，可直接点击同步按钮测试教务拉取'**
  String get loginVmCookieImported;

  /// No description provided for @loginPasswordNotVerified.
  ///
  /// In zh, this message translates to:
  /// **'已登录，但这次没有向统一身份认证提交密码，未保存密码。请退出后重新登录再勾选保存'**
  String get loginPasswordNotVerified;

  /// No description provided for @loginVmDemoMode.
  ///
  /// In zh, this message translates to:
  /// **'已进入免登录演示模式（仅内存展示，不会覆盖本地数据）'**
  String get loginVmDemoMode;

  /// No description provided for @loginVmCookieCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除本地会话 Cookie'**
  String get loginVmCookieCleared;

  /// No description provided for @loginVmGraduateUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'研究生系统 (yjs.njust.edu.cn) 适配将在后续完善，当前请使用本科生教务登录。'**
  String get loginVmGraduateUnsupported;

  /// No description provided for @loginVmConnecting.
  ///
  /// In zh, this message translates to:
  /// **'正在连接统一身份认证...'**
  String get loginVmConnecting;

  /// No description provided for @loginVmLoginSynced.
  ///
  /// In zh, this message translates to:
  /// **'登录并同步成功'**
  String get loginVmLoginSynced;

  /// No description provided for @loginVmSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'同步失败: {p0}'**
  String loginVmSyncFailed(Object p0);

  /// No description provided for @loginVmReusingSession.
  ///
  /// In zh, this message translates to:
  /// **'正在复用现有会话拉取数据...'**
  String get loginVmReusingSession;

  /// No description provided for @loginVmSessionSynced.
  ///
  /// In zh, this message translates to:
  /// **'会话同步完成'**
  String get loginVmSessionSynced;

  /// No description provided for @loginVmAutoRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'自动刷新完成'**
  String get loginVmAutoRefreshed;

  /// No description provided for @loginVmFetchingSchedule.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取个人课表...'**
  String get loginVmFetchingSchedule;

  /// No description provided for @loginVmPrintExportTag.
  ///
  /// In zh, this message translates to:
  /// **'·打印导出'**
  String get loginVmPrintExportTag;

  /// No description provided for @loginVmScheduleFetchFailed.
  ///
  /// In zh, this message translates to:
  /// **'课表抓取失败: {p0}'**
  String loginVmScheduleFetchFailed(Object p0);

  /// No description provided for @loginVmFetchingScores.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取成绩单...'**
  String get loginVmFetchingScores;

  /// No description provided for @loginVmScoresFetchFailed.
  ///
  /// In zh, this message translates to:
  /// **'成绩抓取失败: {p0}'**
  String loginVmScoresFetchFailed(Object p0);

  /// No description provided for @loginVmFetchingCet.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取四六级与等级考试成绩...'**
  String get loginVmFetchingCet;

  /// No description provided for @loginVmCetNotSynced.
  ///
  /// In zh, this message translates to:
  /// **'四六级成绩暂未同步'**
  String get loginVmCetNotSynced;

  /// No description provided for @loginVmJxzlNotSynced.
  ///
  /// In zh, this message translates to:
  /// **'教学周历暂未更新'**
  String get loginVmJxzlNotSynced;

  /// No description provided for @loginVmFetchingExams.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取考试安排...'**
  String get loginVmFetchingExams;

  /// No description provided for @loginVmExamsNotSynced.
  ///
  /// In zh, this message translates to:
  /// **'考试安排暂未同步: {p0}'**
  String loginVmExamsNotSynced(Object p0);

  /// No description provided for @loginVmSeparator.
  ///
  /// In zh, this message translates to:
  /// **'；'**
  String get loginVmSeparator;

  /// No description provided for @loginVmCetPart.
  ///
  /// In zh, this message translates to:
  /// **'，四六级/考级 {p0} 条'**
  String loginVmCetPart(Object p0);

  /// No description provided for @loginVmSyncSummary.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（课表 {p1} 门{p2}，成绩 {p3} 条{p4}）{p5}'**
  String loginVmSyncSummary(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
  );

  /// No description provided for @diffKindAdded.
  ///
  /// In zh, this message translates to:
  /// **'新增课程'**
  String get diffKindAdded;

  /// No description provided for @diffKindRemoved.
  ///
  /// In zh, this message translates to:
  /// **'删除课程'**
  String get diffKindRemoved;

  /// No description provided for @diffKindRoom.
  ///
  /// In zh, this message translates to:
  /// **'更换教室'**
  String get diffKindRoom;

  /// No description provided for @diffKindWeeks.
  ///
  /// In zh, this message translates to:
  /// **'调整周次'**
  String get diffKindWeeks;

  /// No description provided for @diffKindSlot.
  ///
  /// In zh, this message translates to:
  /// **'调时段 / 教师'**
  String get diffKindSlot;

  /// No description provided for @diffTagAdded.
  ///
  /// In zh, this message translates to:
  /// **'新增'**
  String get diffTagAdded;

  /// No description provided for @diffTagRemoved.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get diffTagRemoved;

  /// No description provided for @diffTagRoom.
  ///
  /// In zh, this message translates to:
  /// **'换教室'**
  String get diffTagRoom;

  /// No description provided for @diffTagWeeks.
  ///
  /// In zh, this message translates to:
  /// **'改周次'**
  String get diffTagWeeks;

  /// No description provided for @diffTagSlot.
  ///
  /// In zh, this message translates to:
  /// **'调时段'**
  String get diffTagSlot;

  /// No description provided for @diffSlotSingle.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 第{p1}节'**
  String diffSlotSingle(Object p0, Object p1);

  /// No description provided for @diffSlotRange.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 第{p1}-{p2}节'**
  String diffSlotRange(Object p0, Object p1, Object p2);

  /// No description provided for @diffRemovedDetail.
  ///
  /// In zh, this message translates to:
  /// **'原 {p0}'**
  String diffRemovedDetail(Object p0);

  /// No description provided for @diffTbd.
  ///
  /// In zh, this message translates to:
  /// **'待定'**
  String get diffTbd;

  /// No description provided for @diffUnspecified.
  ///
  /// In zh, this message translates to:
  /// **'未注明'**
  String get diffUnspecified;

  /// No description provided for @diffRoomChange.
  ///
  /// In zh, this message translates to:
  /// **'教室：{p0} → {p1}'**
  String diffRoomChange(Object p0, Object p1);

  /// No description provided for @diffWeeksChange.
  ///
  /// In zh, this message translates to:
  /// **'周次：{p0} → {p1}'**
  String diffWeeksChange(Object p0, Object p1);

  /// No description provided for @diffTimeChange.
  ///
  /// In zh, this message translates to:
  /// **'时间：{p0} → {p1}'**
  String diffTimeChange(Object p0, Object p1);

  /// No description provided for @diffTeacherChange.
  ///
  /// In zh, this message translates to:
  /// **'教师：{p0} → {p1}'**
  String diffTeacherChange(Object p0, Object p1);

  /// No description provided for @diffSummarySchedule.
  ///
  /// In zh, this message translates to:
  /// **'课表变动 {p0} 项'**
  String diffSummarySchedule(Object p0);

  /// No description provided for @diffSummaryScores.
  ///
  /// In zh, this message translates to:
  /// **'新成绩 {p0} 门'**
  String diffSummaryScores(Object p0);

  /// No description provided for @diffSummaryExams.
  ///
  /// In zh, this message translates to:
  /// **'新排考 {p0} 场'**
  String diffSummaryExams(Object p0);

  /// No description provided for @diffSummaryNone.
  ///
  /// In zh, this message translates to:
  /// **'暂无变动'**
  String get diffSummaryNone;

  /// No description provided for @examCountdownOngoing.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get examCountdownOngoing;

  /// No description provided for @examCountdownFinished.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get examCountdownFinished;

  /// No description provided for @examCountdownTbd.
  ///
  /// In zh, this message translates to:
  /// **'待定'**
  String get examCountdownTbd;

  /// No description provided for @examCountdownToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get examCountdownToday;

  /// No description provided for @examCountdownTomorrow.
  ///
  /// In zh, this message translates to:
  /// **'明天'**
  String get examCountdownTomorrow;

  /// No description provided for @examCountdownDays.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 天后'**
  String examCountdownDays(Object p0);

  /// No description provided for @examRoomTbd.
  ///
  /// In zh, this message translates to:
  /// **'考场待定'**
  String get examRoomTbd;

  /// No description provided for @examRoomSeat.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1}座'**
  String examRoomSeat(Object p0, Object p1);

  /// No description provided for @loanOverdue.
  ///
  /// In zh, this message translates to:
  /// **'已逾期 {p0} 天'**
  String loanOverdue(Object p0);

  /// No description provided for @loanDueToday.
  ///
  /// In zh, this message translates to:
  /// **'今天到期'**
  String get loanDueToday;

  /// No description provided for @loanDueTomorrow.
  ///
  /// In zh, this message translates to:
  /// **'明天到期'**
  String get loanDueTomorrow;

  /// No description provided for @loanDaysLeft.
  ///
  /// In zh, this message translates to:
  /// **'剩 {p0} 天'**
  String loanDaysLeft(Object p0);

  /// No description provided for @rowHeightCompact.
  ///
  /// In zh, this message translates to:
  /// **'紧凑'**
  String get rowHeightCompact;

  /// No description provided for @rowHeightStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get rowHeightStandard;

  /// No description provided for @rowHeightComfortable.
  ///
  /// In zh, this message translates to:
  /// **'宽松'**
  String get rowHeightComfortable;

  /// No description provided for @accountUndergraduate.
  ///
  /// In zh, this message translates to:
  /// **'本科生教务 (bkjw)'**
  String get accountUndergraduate;

  /// No description provided for @accountGraduate.
  ///
  /// In zh, this message translates to:
  /// **'研究生系统'**
  String get accountGraduate;

  /// No description provided for @cetBadgeCet4Oral.
  ///
  /// In zh, this message translates to:
  /// **'CET-4口'**
  String get cetBadgeCet4Oral;

  /// No description provided for @cetBadgeCet6Oral.
  ///
  /// In zh, this message translates to:
  /// **'CET-6口'**
  String get cetBadgeCet6Oral;

  /// No description provided for @cetBadgeOther.
  ///
  /// In zh, this message translates to:
  /// **'考级'**
  String get cetBadgeOther;

  /// No description provided for @cetPassed425.
  ///
  /// In zh, this message translates to:
  /// **'已通过 (≥425)'**
  String get cetPassed425;

  /// No description provided for @cetFailed425.
  ///
  /// In zh, this message translates to:
  /// **'未通过 (<425)'**
  String get cetFailed425;

  /// No description provided for @cetPassed.
  ///
  /// In zh, this message translates to:
  /// **'合格'**
  String get cetPassed;

  /// No description provided for @cetFailed.
  ///
  /// In zh, this message translates to:
  /// **'未通过'**
  String get cetFailed;

  /// No description provided for @lostFoundTypeFound.
  ///
  /// In zh, this message translates to:
  /// **'招领'**
  String get lostFoundTypeFound;

  /// No description provided for @lostFoundTypeLost.
  ///
  /// In zh, this message translates to:
  /// **'失物'**
  String get lostFoundTypeLost;

  /// No description provided for @contactPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机'**
  String get contactPhone;

  /// No description provided for @contactWechat.
  ///
  /// In zh, this message translates to:
  /// **'微信'**
  String get contactWechat;

  /// No description provided for @contactEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get contactEmail;

  /// No description provided for @adjustCancel.
  ///
  /// In zh, this message translates to:
  /// **'停课'**
  String get adjustCancel;

  /// No description provided for @adjustMove.
  ///
  /// In zh, this message translates to:
  /// **'调课'**
  String get adjustMove;

  /// No description provided for @adjustAdd.
  ///
  /// In zh, this message translates to:
  /// **'补课'**
  String get adjustAdd;

  /// No description provided for @bigSection1.
  ///
  /// In zh, this message translates to:
  /// **'第一大节'**
  String get bigSection1;

  /// No description provided for @bigSection2.
  ///
  /// In zh, this message translates to:
  /// **'第二大节'**
  String get bigSection2;

  /// No description provided for @bigSection3.
  ///
  /// In zh, this message translates to:
  /// **'第三大节'**
  String get bigSection3;

  /// No description provided for @bigSection4.
  ///
  /// In zh, this message translates to:
  /// **'第四大节'**
  String get bigSection4;

  /// No description provided for @bigSection5.
  ///
  /// In zh, this message translates to:
  /// **'第五大节'**
  String get bigSection5;

  /// No description provided for @breakNoon.
  ///
  /// In zh, this message translates to:
  /// **'中午'**
  String get breakNoon;

  /// No description provided for @breakEvening.
  ///
  /// In zh, this message translates to:
  /// **'晚休'**
  String get breakEvening;

  /// No description provided for @sectionNoon.
  ///
  /// In zh, this message translates to:
  /// **'中午 第{p0}节'**
  String sectionNoon(Object p0);

  /// No description provided for @sectionSingle.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}节'**
  String sectionSingle(Object p0);

  /// No description provided for @sectionRange.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}-{p1}节'**
  String sectionRange(Object p0, Object p1);

  /// No description provided for @colorSetPearFresh.
  ///
  /// In zh, this message translates to:
  /// **'梨香清新'**
  String get colorSetPearFresh;

  /// No description provided for @colorSetPearFreshDesc.
  ///
  /// In zh, this message translates to:
  /// **'柔和通透的校园浅色系'**
  String get colorSetPearFreshDesc;

  /// No description provided for @colorSetMorandi.
  ///
  /// In zh, this message translates to:
  /// **'莫兰迪灰调'**
  String get colorSetMorandi;

  /// No description provided for @colorSetMorandiDesc.
  ///
  /// In zh, this message translates to:
  /// **'低饱和度护眼学术风'**
  String get colorSetMorandiDesc;

  /// No description provided for @colorSetVivid.
  ///
  /// In zh, this message translates to:
  /// **'活力多彩'**
  String get colorSetVivid;

  /// No description provided for @colorSetVividDesc.
  ///
  /// In zh, this message translates to:
  /// **'高对比明快课程区分'**
  String get colorSetVividDesc;

  /// No description provided for @colorSetOceanInk.
  ///
  /// In zh, this message translates to:
  /// **'墨蓝清雅'**
  String get colorSetOceanInk;

  /// No description provided for @colorSetOceanInkDesc.
  ///
  /// In zh, this message translates to:
  /// **'青蓝紫冷色调组合'**
  String get colorSetOceanInkDesc;

  /// No description provided for @colorSetSakuraMist.
  ///
  /// In zh, this message translates to:
  /// **'樱花粉雾'**
  String get colorSetSakuraMist;

  /// No description provided for @colorSetSakuraMistDesc.
  ///
  /// In zh, this message translates to:
  /// **'柔和樱粉与丁香淡彩'**
  String get colorSetSakuraMistDesc;

  /// No description provided for @colorSetSunsetAmber.
  ///
  /// In zh, this message translates to:
  /// **'日落琥珀'**
  String get colorSetSunsetAmber;

  /// No description provided for @colorSetSunsetAmberDesc.
  ///
  /// In zh, this message translates to:
  /// **'暖阳橘金与焦糖暖调'**
  String get colorSetSunsetAmberDesc;

  /// No description provided for @colorSetMintSea.
  ///
  /// In zh, this message translates to:
  /// **'薄荷海盐'**
  String get colorSetMintSea;

  /// No description provided for @colorSetMintSeaDesc.
  ///
  /// In zh, this message translates to:
  /// **'冰蓝海盐与薄荷清凉系'**
  String get colorSetMintSeaDesc;

  /// No description provided for @colorSetWisteriaDusk.
  ///
  /// In zh, this message translates to:
  /// **'紫藤暮色'**
  String get colorSetWisteriaDusk;

  /// No description provided for @colorSetWisteriaDuskDesc.
  ///
  /// In zh, this message translates to:
  /// **'浪漫紫藤与蓝莓雾紫'**
  String get colorSetWisteriaDuskDesc;

  /// No description provided for @colorSetMatchaForest.
  ///
  /// In zh, this message translates to:
  /// **'抹茶松林'**
  String get colorSetMatchaForest;

  /// No description provided for @colorSetMatchaForestDesc.
  ///
  /// In zh, this message translates to:
  /// **'森林绿意与抹茶青苔'**
  String get colorSetMatchaForestDesc;

  /// No description provided for @colorSetLatteCream.
  ///
  /// In zh, this message translates to:
  /// **'燕麦拿铁'**
  String get colorSetLatteCream;

  /// No description provided for @colorSetLatteCreamDesc.
  ///
  /// In zh, this message translates to:
  /// **'温和奶茶与复古纸张风'**
  String get colorSetLatteCreamDesc;

  /// No description provided for @categoryMajor.
  ///
  /// In zh, this message translates to:
  /// **'专业课'**
  String get categoryMajor;

  /// No description provided for @categoryMathScience.
  ///
  /// In zh, this message translates to:
  /// **'数理基础'**
  String get categoryMathScience;

  /// No description provided for @categoryLab.
  ///
  /// In zh, this message translates to:
  /// **'实验实践'**
  String get categoryLab;

  /// No description provided for @categoryForeignLanguage.
  ///
  /// In zh, this message translates to:
  /// **'外语'**
  String get categoryForeignLanguage;

  /// No description provided for @categoryPolitics.
  ///
  /// In zh, this message translates to:
  /// **'思政'**
  String get categoryPolitics;

  /// No description provided for @categoryGeneral.
  ///
  /// In zh, this message translates to:
  /// **'通识素质'**
  String get categoryGeneral;

  /// No description provided for @categoryPe.
  ///
  /// In zh, this message translates to:
  /// **'体育'**
  String get categoryPe;

  /// No description provided for @remindRoomTbd.
  ///
  /// In zh, this message translates to:
  /// **'教室待定'**
  String get remindRoomTbd;

  /// No description provided for @remindCourseTitle.
  ///
  /// In zh, this message translates to:
  /// **'即将上课：{p0}'**
  String remindCourseTitle(Object p0);

  /// No description provided for @remindCourseBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0}分钟后 ({p1}-{p2}) · {p3}'**
  String remindCourseBody(Object p0, Object p1, Object p2, Object p3);

  /// No description provided for @remindExamEveTitle.
  ///
  /// In zh, this message translates to:
  /// **'明日考试提醒：{p0}'**
  String remindExamEveTitle(Object p0);

  /// No description provided for @remindExamEveBody.
  ///
  /// In zh, this message translates to:
  /// **'明天 {p0} · {p1}'**
  String remindExamEveBody(Object p0, Object p1);

  /// No description provided for @remindExamSoonTitle.
  ///
  /// In zh, this message translates to:
  /// **'即将开考：{p0}'**
  String remindExamSoonTitle(Object p0);

  /// No description provided for @remindExamSoonBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0}分钟后 ({p1}) · {p2}'**
  String remindExamSoonBody(Object p0, Object p1, Object p2);

  /// No description provided for @remindLoanTomorrow.
  ///
  /// In zh, this message translates to:
  /// **'图书明天到期：{p0}'**
  String remindLoanTomorrow(Object p0);

  /// No description provided for @remindLoanThreeDays.
  ///
  /// In zh, this message translates to:
  /// **'图书即将到期（剩3天）：{p0}'**
  String remindLoanThreeDays(Object p0);

  /// No description provided for @remindLoanBody.
  ///
  /// In zh, this message translates to:
  /// **'记得及时在南理工图书馆续借或归还'**
  String get remindLoanBody;

  /// No description provided for @bgNotLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'尚未登录教务系统，跳过本次后台同步'**
  String get bgNotLoggedIn;

  /// No description provided for @bgCaptchaTitle.
  ///
  /// In zh, this message translates to:
  /// **'后台同步需要图形验证码'**
  String get bgCaptchaTitle;

  /// No description provided for @bgCaptchaBody.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证触发验证码检查，已自动暂停后台重试，请点击进入应用手动登录一次。'**
  String get bgCaptchaBody;

  /// No description provided for @bgCaptchaSummary.
  ///
  /// In zh, this message translates to:
  /// **'触发图形验证码，已暂停并通知用户手动校验'**
  String get bgCaptchaSummary;

  /// No description provided for @bgSessionExpiredTitle.
  ///
  /// In zh, this message translates to:
  /// **'教务会话已过期'**
  String get bgSessionExpiredTitle;

  /// No description provided for @bgSessionExpiredBody.
  ///
  /// In zh, this message translates to:
  /// **'后台刷新失败：{p0}，请打开应用重新登录。'**
  String bgSessionExpiredBody(Object p0);

  /// No description provided for @bgSessionInvalidSummary.
  ///
  /// In zh, this message translates to:
  /// **'会话失效：{p0}'**
  String bgSessionInvalidSummary(Object p0);

  /// No description provided for @bgNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'网络或解析异常：{p0}'**
  String bgNetworkError(Object p0);

  /// No description provided for @bgSyncSummary.
  ///
  /// In zh, this message translates to:
  /// **'完成同步：成绩 {p0} 条(新{p1})，考试 {p2} 场(新{p3})，课表变动 {p4} 项'**
  String bgSyncSummary(Object p0, Object p1, Object p2, Object p3, Object p4);

  /// No description provided for @bgNameSeparator.
  ///
  /// In zh, this message translates to:
  /// **'、'**
  String get bgNameSeparator;

  /// No description provided for @bgScoresMore.
  ///
  /// In zh, this message translates to:
  /// **' 等 {p0} 门'**
  String bgScoresMore(Object p0);

  /// No description provided for @bgNewScoresTitle.
  ///
  /// In zh, this message translates to:
  /// **'教务发布新成绩 ({p0}门)'**
  String bgNewScoresTitle(Object p0);

  /// No description provided for @bgNewScoresBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0}{p1} 已出分，点击进入应用查看详情'**
  String bgNewScoresBody(Object p0, Object p1);

  /// No description provided for @bgExamsMore.
  ///
  /// In zh, this message translates to:
  /// **' 等 {p0} 场'**
  String bgExamsMore(Object p0);

  /// No description provided for @bgNewExamsTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增考试安排 ({p0}场)'**
  String bgNewExamsTitle(Object p0);

  /// No description provided for @bgNewExamsBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0}{p1} 已排考，点击查看考场与座位'**
  String bgNewExamsBody(Object p0, Object p1);

  /// No description provided for @bgDiffTitle.
  ///
  /// In zh, this message translates to:
  /// **'检测到课表变动 ({p0}项)'**
  String bgDiffTitle(Object p0);

  /// No description provided for @bgDiffBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0}：{p1}'**
  String bgDiffBody(Object p0, Object p1);

  /// No description provided for @bgEntryError.
  ///
  /// In zh, this message translates to:
  /// **'后台入口异常：{p0}'**
  String bgEntryError(Object p0);

  /// No description provided for @widgetKindTodayTitle.
  ///
  /// In zh, this message translates to:
  /// **'今日课程与考试 (4×2)'**
  String get widgetKindTodayTitle;

  /// No description provided for @widgetKindTodaySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'展示当日课程与考试时间地点及近期考试预告'**
  String get widgetKindTodaySubtitle;

  /// No description provided for @widgetKindNextTitle.
  ///
  /// In zh, this message translates to:
  /// **'课程与考试迷你卡 (2×2)'**
  String get widgetKindNextTitle;

  /// No description provided for @widgetKindNextSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'紧凑显示当前或下一节课程与考试倒计时'**
  String get widgetKindNextSubtitle;

  /// No description provided for @widgetKindWeekTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周课表概览 (4×3)'**
  String get widgetKindWeekTitle;

  /// No description provided for @widgetKindWeekSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'整周彩色格子总览，支持小组件内前后切周'**
  String get widgetKindWeekSubtitle;

  /// No description provided for @svcUpdIo1.
  ///
  /// In zh, this message translates to:
  /// **'安装包校验失败 (SHA-256 不匹配)'**
  String get svcUpdIo1;

  /// No description provided for @svcUpdIo0.
  ///
  /// In zh, this message translates to:
  /// **'下载内容不是有效的 APK 安装包'**
  String get svcUpdIo0;

  /// No description provided for @svcUpdStub0.
  ///
  /// In zh, this message translates to:
  /// **'仅 Android 客户端支持应用内安装 APK'**
  String get svcUpdStub0;

  /// No description provided for @svcUpd6.
  ///
  /// In zh, this message translates to:
  /// **'下载更新包失败: {p0}'**
  String svcUpd6(Object p0);

  /// No description provided for @svcUpd5.
  ///
  /// In zh, this message translates to:
  /// **'该版本缺少有效的安装包下载地址'**
  String get svcUpd5;

  /// No description provided for @svcUpd4.
  ///
  /// In zh, this message translates to:
  /// **'该版本暂未提供 APK 安装包'**
  String get svcUpd4;

  /// No description provided for @svcUpd3.
  ///
  /// In zh, this message translates to:
  /// **'网络请求失败'**
  String get svcUpd3;

  /// No description provided for @svcUpd2.
  ///
  /// In zh, this message translates to:
  /// **'更新源返回 HTTP {p0}'**
  String svcUpd2(Object p0);

  /// No description provided for @svcUpd1.
  ///
  /// In zh, this message translates to:
  /// **'版本响应缺少有效版本号'**
  String get svcUpd1;

  /// No description provided for @svcUpd0.
  ///
  /// In zh, this message translates to:
  /// **'版本响应格式无效'**
  String get svcUpd0;

  /// No description provided for @svcBackup0.
  ///
  /// In zh, this message translates to:
  /// **'备份文件格式无效：根节点必须是 JSON 对象'**
  String get svcBackup0;

  /// No description provided for @svcXlsStub0.
  ///
  /// In zh, this message translates to:
  /// **'当前平台不支持二进制 .xls 解析，请使用教务同步或导出 HTML 表格'**
  String get svcXlsStub0;

  /// No description provided for @svcBal13.
  ///
  /// In zh, this message translates to:
  /// **'余额查询失败：{p0}'**
  String svcBal13(Object p0);

  /// No description provided for @svcBal12.
  ///
  /// In zh, this message translates to:
  /// **'办事大厅登录已失效，请重新登录'**
  String get svcBal12;

  /// No description provided for @svcBal11.
  ///
  /// In zh, this message translates to:
  /// **'余额接口返回格式异常'**
  String get svcBal11;

  /// No description provided for @svcBal10.
  ///
  /// In zh, this message translates to:
  /// **'余额查询失败（HTTP {p0}）'**
  String svcBal10(Object p0);

  /// No description provided for @svcBal9.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcBal9;

  /// No description provided for @svcBal8.
  ///
  /// In zh, this message translates to:
  /// **'办事大厅登录已失效，请重新登录'**
  String get svcBal8;

  /// No description provided for @svcBal7.
  ///
  /// In zh, this message translates to:
  /// **'门户首页没有「个人数据」卡片，暂时无法查询余额'**
  String get svcBal7;

  /// No description provided for @svcBal4.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcBal4;

  /// No description provided for @svcBal3.
  ///
  /// In zh, this message translates to:
  /// **'余额查询失败（HTTP {p0}）'**
  String svcBal3(Object p0);

  /// No description provided for @svcBal2.
  ///
  /// In zh, this message translates to:
  /// **'门户页面属性初始化失败，请稍后重试'**
  String get svcBal2;

  /// No description provided for @svcEhall18.
  ///
  /// In zh, this message translates to:
  /// **'未命名物品'**
  String get svcEhall18;

  /// No description provided for @svcEhall17.
  ///
  /// In zh, this message translates to:
  /// **'失物招领返回格式异常'**
  String get svcEhall17;

  /// No description provided for @svcEhall15.
  ///
  /// In zh, this message translates to:
  /// **'失物招领移动端返回格式未识别'**
  String get svcEhall15;

  /// No description provided for @svcEhall14.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcEhall14;

  /// No description provided for @svcEhall12.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统返回了非 JSON 页面（HTTP {p0}）'**
  String svcEhall12(Object p0);

  /// No description provided for @svcEhall11.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统拒绝了请求（HTTP {p0}）'**
  String svcEhall11(Object p0);

  /// No description provided for @svcEhall10.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcEhall10;

  /// No description provided for @svcEhall9.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统返回了异常图片响应（HTTP {p0}）'**
  String svcEhall9(Object p0);

  /// No description provided for @svcEhall6.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcEhall6;

  /// No description provided for @svcEhall5.
  ///
  /// In zh, this message translates to:
  /// **'学校的系统暂时不可用（HTTP {p0}）'**
  String svcEhall5(Object p0);

  /// No description provided for @svcEhall4.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcEhall4;

  /// No description provided for @svcEhall3.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证会话已失效，请重新登录'**
  String get svcEhall3;

  /// No description provided for @svcPeer25.
  ///
  /// In zh, this message translates to:
  /// **'v2 口令缺少时段数组'**
  String get svcPeer25;

  /// No description provided for @svcPeer24.
  ///
  /// In zh, this message translates to:
  /// **'v2 口令结构无效'**
  String get svcPeer24;

  /// No description provided for @svcPeer23.
  ///
  /// In zh, this message translates to:
  /// **'v2 口令格式异常'**
  String get svcPeer23;

  /// No description provided for @svcPeer22.
  ///
  /// In zh, this message translates to:
  /// **'v2 口令解压后体积超限，已拒绝解析'**
  String get svcPeer22;

  /// No description provided for @svcPeer21.
  ///
  /// In zh, this message translates to:
  /// **'v2 口令解压失败'**
  String get svcPeer21;

  /// No description provided for @svcPeer20.
  ///
  /// In zh, this message translates to:
  /// **'v2 二维码体积异常，已拒绝解压'**
  String get svcPeer20;

  /// No description provided for @svcPeer19.
  ///
  /// In zh, this message translates to:
  /// **'v2 二维码编码损坏，请重新扫码'**
  String get svcPeer19;

  /// No description provided for @svcPeer17.
  ///
  /// In zh, this message translates to:
  /// **'口令缺少时段列表'**
  String get svcPeer17;

  /// No description provided for @svcPeer16.
  ///
  /// In zh, this message translates to:
  /// **'不支持的口令版本 v{p0}'**
  String svcPeer16(Object p0);

  /// No description provided for @svcPeer15.
  ///
  /// In zh, this message translates to:
  /// **'口令结构无效'**
  String get svcPeer15;

  /// No description provided for @svcPeer14.
  ///
  /// In zh, this message translates to:
  /// **'口令内容格式异常'**
  String get svcPeer14;

  /// No description provided for @svcPeer13.
  ///
  /// In zh, this message translates to:
  /// **'口令解压后体积超限，已拒绝解析'**
  String get svcPeer13;

  /// No description provided for @svcPeer12.
  ///
  /// In zh, this message translates to:
  /// **'口令解压失败，请确认粘贴完整'**
  String get svcPeer12;

  /// No description provided for @svcPeer11.
  ///
  /// In zh, this message translates to:
  /// **'口令数据体积异常，已拒绝解压'**
  String get svcPeer11;

  /// No description provided for @svcPeer10.
  ///
  /// In zh, this message translates to:
  /// **'口令编码损坏，请重新完整复制'**
  String get svcPeer10;

  /// No description provided for @svcPeer9.
  ///
  /// In zh, this message translates to:
  /// **'未识别到有效的 JJYY-PEER-v1 / v2 课表口令'**
  String get svcPeer9;

  /// No description provided for @svcPeer8.
  ///
  /// In zh, this message translates to:
  /// **'口令文本过长，已拒绝解析'**
  String get svcPeer8;

  /// No description provided for @svcPeer7.
  ///
  /// In zh, this message translates to:
  /// **'【JJYY课表】{p0} 的{p1}对比口令，复制整段打开「功能 → 好友空闲对比」即可导入：\n{p2}'**
  String svcPeer7(Object p0, Object p1, Object p2);

  /// No description provided for @svcPeer6.
  ///
  /// In zh, this message translates to:
  /// **'课表'**
  String get svcPeer6;

  /// No description provided for @svcPeer5.
  ///
  /// In zh, this message translates to:
  /// **'忙闲时段（已隐藏课名）'**
  String get svcPeer5;

  /// No description provided for @svcDav9.
  ///
  /// In zh, this message translates to:
  /// **'删除云端备份失败'**
  String get svcDav9;

  /// No description provided for @svcDav8.
  ///
  /// In zh, this message translates to:
  /// **'下载云端备份失败'**
  String get svcDav8;

  /// No description provided for @svcDav7.
  ///
  /// In zh, this message translates to:
  /// **'上传云端备份失败'**
  String get svcDav7;

  /// No description provided for @svcDav6.
  ///
  /// In zh, this message translates to:
  /// **'获取云端备份列表失败'**
  String get svcDav6;

  /// No description provided for @svcDav5.
  ///
  /// In zh, this message translates to:
  /// **'创建远端备份目录失败'**
  String get svcDav5;

  /// No description provided for @svcDav4.
  ///
  /// In zh, this message translates to:
  /// **'服务器返回异常状态码'**
  String get svcDav4;

  /// No description provided for @svcDav3.
  ///
  /// In zh, this message translates to:
  /// **'认证失败，请检查账号与应用专用密码（坚果云需使用第三方应用密码）'**
  String get svcDav3;

  /// No description provided for @svcDav2.
  ///
  /// In zh, this message translates to:
  /// **'安全拦截：拒绝向非同源或不安全的 WebDAV 主机发送认证凭据'**
  String get svcDav2;

  /// No description provided for @svcDav1.
  ///
  /// In zh, this message translates to:
  /// **'远端目录路径非法'**
  String get svcDav1;

  /// No description provided for @svcDav0.
  ///
  /// In zh, this message translates to:
  /// **'安全限制：WebDAV 仅支持 https:// 加密地址，拒绝以明文传输账号与应用密码'**
  String get svcDav0;

  /// No description provided for @svcLib2.
  ///
  /// In zh, this message translates to:
  /// **'需先在校园网或 WebVPN 登录我的图书馆（若无法直连可使用下方“手动登记借阅”追踪到期提醒）'**
  String get svcLib2;

  /// No description provided for @svcXls0.
  ///
  /// In zh, this message translates to:
  /// **'未能识别该 .xls 文件格式。支持教务处导出的 BIFF8 .xls、HTML 表格型 .xls 或 CSV 课表文件。'**
  String get svcXls0;

  /// No description provided for @vmExams0.
  ///
  /// In zh, this message translates to:
  /// **'HTML 中未解析到考试安排'**
  String get vmExams0;

  /// No description provided for @vmSched0.
  ///
  /// In zh, this message translates to:
  /// **'HTML 中未解析到课程数据'**
  String get vmSched0;

  /// No description provided for @vmScores18.
  ///
  /// In zh, this message translates to:
  /// **'HTML 中未解析到四六级/等级考试成绩'**
  String get vmScores18;

  /// No description provided for @vmScores17.
  ///
  /// In zh, this message translates to:
  /// **'HTML 中未解析到成绩记录'**
  String get vmScores17;

  /// No description provided for @svcJwc83.
  ///
  /// In zh, this message translates to:
  /// **'教务系统提示需先完成教学评价，暂时无法拉取{p0}'**
  String svcJwc83(Object p0);

  /// No description provided for @svcJwc77.
  ///
  /// In zh, this message translates to:
  /// **'WebVPN 会话已失效，请重新登录'**
  String get svcJwc77;

  /// No description provided for @svcJwc76.
  ///
  /// In zh, this message translates to:
  /// **'教务系统返回登录页（未建立有效教务会话），请重新登录或切换 WebVPN'**
  String get svcJwc76;

  /// No description provided for @svcJwc75.
  ///
  /// In zh, this message translates to:
  /// **'教务登录态已失效，请重新登录'**
  String get svcJwc75;

  /// No description provided for @svcJwcServerError.
  ///
  /// In zh, this message translates to:
  /// **'教务系统暂时出错，请稍后重试'**
  String get svcJwcServerError;

  /// No description provided for @svcJwc13.
  ///
  /// In zh, this message translates to:
  /// **'未能从教务页面解析到成绩表格（页面标题: {p0}）'**
  String svcJwc13(Object p0);

  /// No description provided for @svcJwc2.
  ///
  /// In zh, this message translates to:
  /// **'未能从教务页面解析到课表表格（页面标题: {p0}）'**
  String svcJwc2(Object p0);

  /// No description provided for @svcIds23.
  ///
  /// In zh, this message translates to:
  /// **'重定向次数过多，请检查网络或代理设置'**
  String get svcIds23;

  /// No description provided for @svcIds19.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证已通过，但未能建立教务系统会话，请重试或切换校外 WebVPN'**
  String get svcIds19;

  /// No description provided for @svcIds17.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证未跳转到目标系统，请稍后重试'**
  String get svcIds17;

  /// No description provided for @svcIds14.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证失败，请检查学号、密码或验证码'**
  String get svcIds14;

  /// No description provided for @svcIds10.
  ///
  /// In zh, this message translates to:
  /// **'需要输入图形验证码'**
  String get svcIds10;

  /// No description provided for @svcIds8.
  ///
  /// In zh, this message translates to:
  /// **'WebVPN 会话存在但教务会话建立失败，请重试'**
  String get svcIds8;

  /// No description provided for @svcIds6.
  ///
  /// In zh, this message translates to:
  /// **'未能打开统一身份认证登录页，请重试'**
  String get svcIds6;

  /// No description provided for @svcIds2.
  ///
  /// In zh, this message translates to:
  /// **'请输入学号和密码'**
  String get svcIds2;

  /// No description provided for @gallerySaveEmpty.
  ///
  /// In zh, this message translates to:
  /// **'图片数据为空'**
  String get gallerySaveEmpty;

  /// No description provided for @gallerySaveAndroidOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅 Android 端支持保存到系统相册'**
  String get gallerySaveAndroidOnly;

  /// No description provided for @gallerySavedTo.
  ///
  /// In zh, this message translates to:
  /// **'已保存到 {p0}'**
  String gallerySavedTo(Object p0);

  /// No description provided for @gallerySaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存到系统相册'**
  String get gallerySaved;

  /// No description provided for @gallerySaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存图片失败'**
  String get gallerySaveFailed;

  /// No description provided for @gallerySaveFailedDetail.
  ///
  /// In zh, this message translates to:
  /// **'保存图片失败: {p0}'**
  String gallerySaveFailedDetail(Object p0);

  /// No description provided for @icsWeekSection.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周 {p1}'**
  String icsWeekSection(Object p0, Object p1);

  /// No description provided for @icsTeacher.
  ///
  /// In zh, this message translates to:
  /// **'教师: {p0}'**
  String icsTeacher(Object p0);

  /// No description provided for @icsCourseCode.
  ///
  /// In zh, this message translates to:
  /// **'课程号: {p0}'**
  String icsCourseCode(Object p0);

  /// No description provided for @icsSeatShort.
  ///
  /// In zh, this message translates to:
  /// **'{p0}座'**
  String icsSeatShort(Object p0);

  /// No description provided for @icsCampus.
  ///
  /// In zh, this message translates to:
  /// **'校区: {p0}'**
  String icsCampus(Object p0);

  /// No description provided for @icsSeat.
  ///
  /// In zh, this message translates to:
  /// **'座位号: {p0}'**
  String icsSeat(Object p0);

  /// No description provided for @icsExamSummary.
  ///
  /// In zh, this message translates to:
  /// **'[考试] {p0}'**
  String icsExamSummary(Object p0);

  /// No description provided for @reportThisSemester.
  ///
  /// In zh, this message translates to:
  /// **'本学期'**
  String get reportThisSemester;

  /// No description provided for @lostFoundAllTypes.
  ///
  /// In zh, this message translates to:
  /// **'全部类型'**
  String get lostFoundAllTypes;

  /// No description provided for @remindPinButton.
  ///
  /// In zh, this message translates to:
  /// **'添加到桌面'**
  String get remindPinButton;

  /// No description provided for @scoresAllSemesters.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get scoresAllSemesters;

  /// No description provided for @feedbackCatBug.
  ///
  /// In zh, this message translates to:
  /// **'Bug 反馈'**
  String get feedbackCatBug;

  /// No description provided for @feedbackCatSchedule.
  ///
  /// In zh, this message translates to:
  /// **'课表解析'**
  String get feedbackCatSchedule;

  /// No description provided for @feedbackCatFeature.
  ///
  /// In zh, this message translates to:
  /// **'功能建议'**
  String get feedbackCatFeature;

  /// No description provided for @feedbackCatOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get feedbackCatOther;

  /// No description provided for @feedbackErrTooShort.
  ///
  /// In zh, this message translates to:
  /// **'请至少输入 {p0} 个字的反馈内容'**
  String feedbackErrTooShort(Object p0);

  /// No description provided for @feedbackErrTooLong.
  ///
  /// In zh, this message translates to:
  /// **'反馈内容请控制在 {p0} 字以内'**
  String feedbackErrTooLong(Object p0);

  /// No description provided for @feedbackErrNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'当前构建未配置推送通道，可点击「复制内容」保存反馈'**
  String get feedbackErrNotConfigured;

  /// No description provided for @feedbackErrCooldown.
  ///
  /// In zh, this message translates to:
  /// **'提交太频繁，请 {p0} 秒后再试'**
  String feedbackErrCooldown(Object p0);

  /// No description provided for @feedbackErrHttp.
  ///
  /// In zh, this message translates to:
  /// **'反馈发送失败（HTTP {p0}），请稍后重试'**
  String feedbackErrHttp(Object p0);

  /// No description provided for @feedbackSentSuccess.
  ///
  /// In zh, this message translates to:
  /// **'反馈已发送，感谢你的建议！'**
  String get feedbackSentSuccess;

  /// No description provided for @feedbackErrTimeout.
  ///
  /// In zh, this message translates to:
  /// **'网络请求超时，请检查网络连接后重试'**
  String get feedbackErrTimeout;

  /// No description provided for @feedbackErrNetwork.
  ///
  /// In zh, this message translates to:
  /// **'网络异常无法发送，可先点击「复制内容」保留反馈'**
  String get feedbackErrNetwork;

  /// No description provided for @campusBalanceDemoNote.
  ///
  /// In zh, this message translates to:
  /// **'演示数据'**
  String get campusBalanceDemoNote;

  /// No description provided for @campusBalanceNetworkCampusOnly.
  ///
  /// In zh, this message translates to:
  /// **'需连接校园网刷新'**
  String get campusBalanceNetworkCampusOnly;

  /// No description provided for @campusBalanceNetworkCachedNote.
  ///
  /// In zh, this message translates to:
  /// **'上次缓存 · 需连校园网刷新'**
  String get campusBalanceNetworkCachedNote;

  /// No description provided for @examDefaultType.
  ///
  /// In zh, this message translates to:
  /// **'期末考试'**
  String get examDefaultType;

  /// No description provided for @examDefaultName.
  ///
  /// In zh, this message translates to:
  /// **'自定义考试'**
  String get examDefaultName;

  /// No description provided for @campusBalanceTimeout.
  ///
  /// In zh, this message translates to:
  /// **'请求超时，点击刷新重试'**
  String get campusBalanceTimeout;

  /// No description provided for @campusBalanceUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'无法连接办事大厅，请检查网络后重试'**
  String get campusBalanceUnreachable;

  /// No description provided for @campusBalanceParseError.
  ///
  /// In zh, this message translates to:
  /// **'余额数据解析失败（{p0}），请反馈'**
  String campusBalanceParseError(Object p0);

  /// No description provided for @peerSelfNickname.
  ///
  /// In zh, this message translates to:
  /// **'我'**
  String get peerSelfNickname;

  /// No description provided for @peerBusyPrefix.
  ///
  /// In zh, this message translates to:
  /// **'{p0}：'**
  String peerBusyPrefix(Object p0);

  /// No description provided for @scoresOtherSemester.
  ///
  /// In zh, this message translates to:
  /// **'其他学期'**
  String get scoresOtherSemester;

  /// No description provided for @webdavDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除云端备份？'**
  String get webdavDeleteConfirmTitle;

  /// No description provided for @webdavDeleteConfirmContent.
  ///
  /// In zh, this message translates to:
  /// **'将永久删除云端文件 {p0}，此操作不可恢复。'**
  String webdavDeleteConfirmContent(Object p0);

  /// No description provided for @svcBackupWrongApp.
  ///
  /// In zh, this message translates to:
  /// **'不是 JJYY 课表的备份文件（app 字段不匹配）'**
  String get svcBackupWrongApp;

  /// No description provided for @svcBackupUnsupportedVersion.
  ///
  /// In zh, this message translates to:
  /// **'不支持的备份版本（{p0}），请更新应用后重试'**
  String svcBackupUnsupportedVersion(Object p0);

  /// No description provided for @svcBackupMissingField.
  ///
  /// In zh, this message translates to:
  /// **'备份文件缺少必要字段或格式损坏（{p0}）'**
  String svcBackupMissingField(Object p0);

  /// No description provided for @backupImportConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认恢复备份？'**
  String get backupImportConfirmTitle;

  /// No description provided for @backupImportConfirmContent.
  ///
  /// In zh, this message translates to:
  /// **'将覆盖当前本地数据：课表 {p0} 门、自定义课程 {p1} 门、调课 {p2} 条、成绩 {p3} 条、四六级 {p4} 条、考试 {p5} 场、笔记 {p6} 条。'**
  String backupImportConfirmContent(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
    Object p6,
  );

  /// No description provided for @backupImportConfirmCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get backupImportConfirmCancel;

  /// No description provided for @backupImportConfirmAction.
  ///
  /// In zh, this message translates to:
  /// **'确认覆盖恢复'**
  String get backupImportConfirmAction;

  /// No description provided for @svcJwcCetTableMissing.
  ///
  /// In zh, this message translates to:
  /// **'未在教务页面找到等级考试成绩表格，请稍后重试'**
  String get svcJwcCetTableMissing;

  /// No description provided for @svcJwcExamTableMissing.
  ///
  /// In zh, this message translates to:
  /// **'未在教务页面找到考试安排表格，请稍后重试'**
  String get svcJwcExamTableMissing;

  /// No description provided for @svcJwcSchedulePageFailed.
  ///
  /// In zh, this message translates to:
  /// **'课表明细第 {p0}/{p1} 页抓取失败，已保留原课表'**
  String svcJwcSchedulePageFailed(Object p0, Object p1);

  /// No description provided for @svcJwcScheduleTooManyPages.
  ///
  /// In zh, this message translates to:
  /// **'课表明细页数（{p0}）超出安全上限，已保留原课表'**
  String svcJwcScheduleTooManyPages(Object p0);

  /// No description provided for @svcUpdMissingSha256.
  ///
  /// In zh, this message translates to:
  /// **'该版本缺少有效的 SHA-256 校验值，已拒绝下载安装'**
  String get svcUpdMissingSha256;

  /// No description provided for @featureEvalTitle.
  ///
  /// In zh, this message translates to:
  /// **'教学评价'**
  String get featureEvalTitle;

  /// No description provided for @featureEvalSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'完成评教后即可查看成绩'**
  String get featureEvalSubtitle;

  /// No description provided for @featureEvalBadge.
  ///
  /// In zh, this message translates to:
  /// **'期末评教'**
  String get featureEvalBadge;

  /// No description provided for @scoresGoEvaluate.
  ///
  /// In zh, this message translates to:
  /// **'去评教'**
  String get scoresGoEvaluate;

  /// No description provided for @evalTitle.
  ///
  /// In zh, this message translates to:
  /// **'教学评价'**
  String get evalTitle;

  /// No description provided for @evalRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get evalRefresh;

  /// No description provided for @evalProgress.
  ///
  /// In zh, this message translates to:
  /// **'已提交 {p0}/{p1}'**
  String evalProgress(Object p0, Object p1);

  /// No description provided for @evalPeriod.
  ///
  /// In zh, this message translates to:
  /// **'评教时间：{p0} 至 {p1}'**
  String evalPeriod(Object p0, Object p1);

  /// No description provided for @evalHint.
  ///
  /// In zh, this message translates to:
  /// **'同一门课可能有多份评价（评老师、评课程），提交后不能修改。'**
  String get evalHint;

  /// No description provided for @evalIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'课程较多，未能全部显示，其余请到教务网页评价'**
  String get evalIncomplete;

  /// No description provided for @evalSubmitDrafts.
  ///
  /// In zh, this message translates to:
  /// **'提交已保存的 {p0} 份'**
  String evalSubmitDrafts(Object p0);

  /// No description provided for @evalStatusPending.
  ///
  /// In zh, this message translates to:
  /// **'未评'**
  String get evalStatusPending;

  /// No description provided for @evalStatusSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get evalStatusSaved;

  /// No description provided for @evalStatusSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'已提交'**
  String get evalStatusSubmitted;

  /// No description provided for @evalLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{p0}'**
  String evalLoadFailed(Object p0);

  /// No description provided for @evalGoLogin.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get evalGoLogin;

  /// No description provided for @evalRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get evalRetry;

  /// No description provided for @evalEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前没有需要评价的课程'**
  String get evalEmpty;

  /// No description provided for @evalOnlyCourse.
  ///
  /// In zh, this message translates to:
  /// **'只看：{p0}'**
  String evalOnlyCourse(Object p0);

  /// No description provided for @evalCourseNotFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到这门课的评价，已显示全部课程'**
  String get evalCourseNotFound;

  /// No description provided for @evalConfirmBatchTitle.
  ///
  /// In zh, this message translates to:
  /// **'提交 {p0} 份评价？'**
  String evalConfirmBatchTitle(Object p0);

  /// No description provided for @evalConfirmSubmitTitle.
  ///
  /// In zh, this message translates to:
  /// **'提交这份评价？'**
  String get evalConfirmSubmitTitle;

  /// No description provided for @evalIrreversible.
  ///
  /// In zh, this message translates to:
  /// **'提交后不能修改。'**
  String get evalIrreversible;

  /// No description provided for @evalCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get evalCancel;

  /// No description provided for @evalSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get evalSubmit;

  /// No description provided for @evalSave.
  ///
  /// In zh, this message translates to:
  /// **'保存草稿'**
  String get evalSave;

  /// No description provided for @evalBatchProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在提交 {p0}/{p1}'**
  String evalBatchProgress(Object p0, Object p1);

  /// No description provided for @evalBatchDone.
  ///
  /// In zh, this message translates to:
  /// **'已提交 {p0} 份评价'**
  String evalBatchDone(Object p0);

  /// No description provided for @evalBatchStopped.
  ///
  /// In zh, this message translates to:
  /// **'已提交 {p0} 份，停在「{p1}」：{p2}'**
  String evalBatchStopped(Object p0, Object p1, Object p2);

  /// No description provided for @evalQuickFill.
  ///
  /// In zh, this message translates to:
  /// **'快速填写'**
  String get evalQuickFill;

  /// No description provided for @evalQuickFillHint.
  ///
  /// In zh, this message translates to:
  /// **'点「默认填写」直接填好；或选一个选项填满，再至少改一题。只填表，不会自动提交。'**
  String get evalQuickFillHint;

  /// No description provided for @evalAnswered.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0}/{p1}'**
  String evalAnswered(Object p0, Object p1);

  /// No description provided for @evalTotal.
  ///
  /// In zh, this message translates to:
  /// **'总分 {p0}'**
  String evalTotal(Object p0);

  /// No description provided for @evalProblemUnanswered.
  ///
  /// In zh, this message translates to:
  /// **'还有题目没有选择'**
  String get evalProblemUnanswered;

  /// No description provided for @evalProblemSameColumn.
  ///
  /// In zh, this message translates to:
  /// **'教务不允许全部选同一档，请至少改一题'**
  String get evalProblemSameColumn;

  /// No description provided for @evalSending.
  ///
  /// In zh, this message translates to:
  /// **'正在处理，请不要退出…'**
  String get evalSending;

  /// No description provided for @evalSaved.
  ///
  /// In zh, this message translates to:
  /// **'草稿已保存，还需要提交'**
  String get evalSaved;

  /// No description provided for @evalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'评价已提交'**
  String get evalSubmitted;

  /// No description provided for @evalRejected.
  ///
  /// In zh, this message translates to:
  /// **'教务未接受：{p0}'**
  String evalRejected(Object p0);

  /// No description provided for @evalRejectedNoReason.
  ///
  /// In zh, this message translates to:
  /// **'教务未接受，请重试或到教务网页处理'**
  String get evalRejectedNoReason;

  /// No description provided for @evalUncertain.
  ///
  /// In zh, this message translates to:
  /// **'结果待核实，请稍后刷新列表确认'**
  String get evalUncertain;

  /// No description provided for @evalDraftIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'草稿不完整，请打开检查'**
  String get evalDraftIncomplete;

  /// No description provided for @evalDraftUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'读取草稿失败，这份没有提交'**
  String get evalDraftUnreadable;

  /// No description provided for @evalDiscardTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃未保存的修改？'**
  String get evalDiscardTitle;

  /// No description provided for @evalDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃'**
  String get evalDiscard;

  /// No description provided for @svcEvalListMissing.
  ///
  /// In zh, this message translates to:
  /// **'没有找到评教列表，可能尚未开放评教'**
  String get svcEvalListMissing;

  /// No description provided for @svcEvalFormUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'评价表与预期不符，请到教务网页填写'**
  String get svcEvalFormUnsupported;

  /// No description provided for @evalFillDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认填写'**
  String get evalFillDefault;

  /// No description provided for @evalFillAll.
  ///
  /// In zh, this message translates to:
  /// **'快速填写全部未评的 {p0} 份'**
  String evalFillAll(Object p0);

  /// No description provided for @evalFillAllTitle.
  ///
  /// In zh, this message translates to:
  /// **'快速填写 {p0} 份评价？'**
  String evalFillAllTitle(Object p0);

  /// No description provided for @evalFillAllBody.
  ///
  /// In zh, this message translates to:
  /// **'每份的第 1 题选第二个选项，其他题都选第一个选项，并保存为草稿。\n\n不会提交，之后还能逐份修改。已保存和已提交的评价不受影响。'**
  String get evalFillAllBody;

  /// No description provided for @evalFillAllConfirm.
  ///
  /// In zh, this message translates to:
  /// **'填写并保存'**
  String get evalFillAllConfirm;

  /// No description provided for @evalFillAllProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在填写 {p0}/{p1}'**
  String evalFillAllProgress(Object p0, Object p1);

  /// No description provided for @evalFillAllDone.
  ///
  /// In zh, this message translates to:
  /// **'已保存 {p0} 份草稿，检查后再提交'**
  String evalFillAllDone(Object p0);

  /// No description provided for @evalFillAllPartial.
  ///
  /// In zh, this message translates to:
  /// **'已保存 {p0}/{p1} 份草稿：{p2}'**
  String evalFillAllPartial(Object p0, Object p1, Object p2);

  /// No description provided for @evalFillNotStored.
  ///
  /// In zh, this message translates to:
  /// **'其余的教务没有保存，请重试'**
  String get evalFillNotStored;

  /// No description provided for @evalFormUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'有一份评价表读取失败，已停止'**
  String get evalFormUnreadable;

  /// No description provided for @evalDraftNotReturned.
  ///
  /// In zh, this message translates to:
  /// **'草稿已保存，但教务没有带回所选答案，无法批量提交，请到教务网页检查'**
  String get evalDraftNotReturned;

  /// No description provided for @webImportTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入教务课表'**
  String get webImportTitle;

  /// No description provided for @webImportIntro.
  ///
  /// In zh, this message translates to:
  /// **'网页版不能直接登录教务。请在 Safari 登录教务官网，用快捷指令读取课表，再回到这里粘贴。密码只输给学校官网；课表经剪贴板带过来，网页版不会上传。\n\n请先把本页添加到主屏幕，再从主屏幕打开导入：主屏幕版和 Safari 里的数据不互通。'**
  String get webImportIntro;

  /// No description provided for @webImportStep1.
  ///
  /// In zh, this message translates to:
  /// **'1. 在 Safari 打开教务系统并登录'**
  String get webImportStep1;

  /// No description provided for @webImportOpenJwc.
  ///
  /// In zh, this message translates to:
  /// **'打开教务系统'**
  String get webImportOpenJwc;

  /// No description provided for @webImportStep2.
  ///
  /// In zh, this message translates to:
  /// **'2. 在教务页面点「分享」，选择「导入到 JJYY课表」，等待提示已复制'**
  String get webImportStep2;

  /// No description provided for @webImportStep3.
  ///
  /// In zh, this message translates to:
  /// **'3. 回到这里粘贴'**
  String get webImportStep3;

  /// No description provided for @webImportPaste.
  ///
  /// In zh, this message translates to:
  /// **'粘贴导入'**
  String get webImportPaste;

  /// No description provided for @webImportDone.
  ///
  /// In zh, this message translates to:
  /// **'已导入 {p0}，共 {p1} 条课程安排（读取于 {p2}）'**
  String webImportDone(Object p0, Object p1, Object p2);

  /// No description provided for @webImportInvalid.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板里不是课表数据，请先在教务页面运行快捷指令'**
  String get webImportInvalid;

  /// No description provided for @webImportNotLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'教务登录已过期，请重新登录后再运行快捷指令'**
  String get webImportNotLoggedIn;

  /// No description provided for @webImportClipboardDenied.
  ///
  /// In zh, this message translates to:
  /// **'无法读取剪贴板，请在弹出提示时选择「粘贴」'**
  String get webImportClipboardDenied;

  /// No description provided for @webImportSetupTitle.
  ///
  /// In zh, this message translates to:
  /// **'第一次使用：添加快捷指令'**
  String get webImportSetupTitle;

  /// No description provided for @webImportSetupBody.
  ///
  /// In zh, this message translates to:
  /// **'1. 打开「设置 > App > 快捷指令 > 高级」（较早的系统在「设置 > 快捷指令 > 高级」），开启「允许运行脚本」。\n2. 在「快捷指令」App 新建一个，命名为「导入到 JJYY课表」。\n3. 在详细信息里打开「在共享表单中显示」，接收类型只选「Safari 网页」。\n4. 添加操作「在网页上运行 JavaScript」，把下面复制的脚本全部粘贴进去。\n5. 再添加「拷贝至剪贴板」和「显示通知」，通知内容写「已复制，回到 JJYY课表 粘贴」。\n6. 第一次运行时，允许它访问教务网站。'**
  String get webImportSetupBody;

  /// No description provided for @webImportCopyScript.
  ///
  /// In zh, this message translates to:
  /// **'复制脚本'**
  String get webImportCopyScript;

  /// No description provided for @webImportScriptCopied.
  ///
  /// In zh, this message translates to:
  /// **'脚本已复制'**
  String get webImportScriptCopied;

  /// No description provided for @webImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入失败，请重新运行快捷指令再试'**
  String get webImportFailed;

  /// No description provided for @webImportCopyFailed.
  ///
  /// In zh, this message translates to:
  /// **'复制失败，请再点一次'**
  String get webImportCopyFailed;

  /// No description provided for @webImportSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'网页版（课表来自导入）'**
  String get webImportSettingsTitle;

  /// No description provided for @webImportAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新导入'**
  String get webImportAgain;

  /// No description provided for @webRelayNotice.
  ///
  /// In zh, this message translates to:
  /// **'试用版：登录和同步由中转服务器代为访问学校网站，密码会经过这台服务器，但不会保存。请只使用自己信任的服务器。'**
  String get webRelayNotice;

  /// No description provided for @inviteRejected.
  ///
  /// In zh, this message translates to:
  /// **'验证已失效，请重新验证邮箱'**
  String get inviteRejected;

  /// No description provided for @inviteUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'暂时连不上服务器，请稍后再试'**
  String get inviteUnreachable;

  /// No description provided for @relayUnreachable.
  ///
  /// In zh, this message translates to:
  /// **'无法连接中转服务'**
  String get relayUnreachable;

  /// No description provided for @relayLimited.
  ///
  /// In zh, this message translates to:
  /// **'操作太频繁，请稍后再试'**
  String get relayLimited;

  /// No description provided for @relayFailed.
  ///
  /// In zh, this message translates to:
  /// **'中转服务返回 {p0}'**
  String relayFailed(Object p0);

  /// No description provided for @relayPassword.
  ///
  /// In zh, this message translates to:
  /// **'统一认证密码'**
  String get relayPassword;

  /// No description provided for @signUpTitle.
  ///
  /// In zh, this message translates to:
  /// **'邮箱验证'**
  String get signUpTitle;

  /// No description provided for @signUpBody.
  ///
  /// In zh, this message translates to:
  /// **'输入邮箱获取验证码，验证后就能使用，这台设备只需要做一次。'**
  String get signUpBody;

  /// No description provided for @signUpTrial.
  ///
  /// In zh, this message translates to:
  /// **'用学校邮箱可以直接使用。用其他邮箱时，需要在 7 天内成功登录一次教务，之前最多尝试 5 次。'**
  String get signUpTrial;

  /// No description provided for @signUpPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'服务器只保存你的邮箱、注册时间、最近使用日期和当天请求次数，用来管理使用者；不保存学号、密码和课表。想删除记录，请联系分享网址给你的人。'**
  String get signUpPrivacy;

  /// No description provided for @signUpEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get signUpEmail;

  /// No description provided for @signUpSend.
  ///
  /// In zh, this message translates to:
  /// **'获取验证码'**
  String get signUpSend;

  /// No description provided for @signUpSent.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发到 {p0}，10 分钟内有效。没收到时看看垃圾邮件。'**
  String signUpSent(Object p0);

  /// No description provided for @signUpCode.
  ///
  /// In zh, this message translates to:
  /// **'6 位验证码'**
  String get signUpCode;

  /// No description provided for @signUpVerify.
  ///
  /// In zh, this message translates to:
  /// **'验证'**
  String get signUpVerify;

  /// No description provided for @signUpBack.
  ///
  /// In zh, this message translates to:
  /// **'换个邮箱或重新发送'**
  String get signUpBack;

  /// No description provided for @signUpBadEmail.
  ///
  /// In zh, this message translates to:
  /// **'请填写学校邮箱，或 QQ、163、Gmail、Outlook 等常用邮箱'**
  String get signUpBadEmail;

  /// No description provided for @signUpClosed.
  ///
  /// In zh, this message translates to:
  /// **'现在暂停新用户注册，请稍后再试'**
  String get signUpClosed;

  /// No description provided for @signUpTooMany.
  ///
  /// In zh, this message translates to:
  /// **'发送太频繁，请 1 分钟后再试；每个邮箱每天最多 5 次'**
  String get signUpTooMany;

  /// No description provided for @signUpMailFailed.
  ///
  /// In zh, this message translates to:
  /// **'验证码暂时发不出去，请稍后再试'**
  String get signUpMailFailed;

  /// No description provided for @signUpWrongCode.
  ///
  /// In zh, this message translates to:
  /// **'验证码不对，请再检查一下'**
  String get signUpWrongCode;

  /// No description provided for @signUpExpired.
  ///
  /// In zh, this message translates to:
  /// **'验证码已失效，请重新获取'**
  String get signUpExpired;

  /// No description provided for @signUpBlocked.
  ///
  /// In zh, this message translates to:
  /// **'这个邮箱已停用'**
  String get signUpBlocked;

  /// No description provided for @relayTrialUsedUp.
  ///
  /// In zh, this message translates to:
  /// **'登录尝试次数已用完，这个邮箱已停用'**
  String get relayTrialUsedUp;

  /// No description provided for @relayUnverified.
  ///
  /// In zh, this message translates to:
  /// **'请先退出并重新登录一次教务，完成身份验证'**
  String get relayUnverified;

  /// No description provided for @donateTitle.
  ///
  /// In zh, this message translates to:
  /// **'支持作者'**
  String get donateTitle;

  /// No description provided for @donateSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'自愿打赏，用于服务器、流量和后期维护'**
  String get donateSubtitle;

  /// No description provided for @donateBody.
  ///
  /// In zh, this message translates to:
  /// **'JJYY课表免费使用。打赏完全自愿，会用于服务器费用、流量费用和后期维护，打赏与否都不影响任何功能。感谢你的支持！'**
  String get donateBody;

  /// No description provided for @donateWechat.
  ///
  /// In zh, this message translates to:
  /// **'微信'**
  String get donateWechat;

  /// No description provided for @donateAlipay.
  ///
  /// In zh, this message translates to:
  /// **'支付宝'**
  String get donateAlipay;

  /// No description provided for @donateSaveImage.
  ///
  /// In zh, this message translates to:
  /// **'保存图片'**
  String get donateSaveImage;

  /// No description provided for @donateOpenImage.
  ///
  /// In zh, this message translates to:
  /// **'打开图片'**
  String get donateOpenImage;

  /// No description provided for @donateWechatHint.
  ///
  /// In zh, this message translates to:
  /// **'保存后打开微信「扫一扫」，从相册选择这张图片'**
  String get donateWechatHint;

  /// No description provided for @donateWechatWebHint.
  ///
  /// In zh, this message translates to:
  /// **'打开图片后长按保存，再用微信「扫一扫」从相册选择'**
  String get donateWechatWebHint;

  /// No description provided for @donateAlipayHint.
  ///
  /// In zh, this message translates to:
  /// **'保存后打开支付宝「扫一扫」，从相册选择这张图片'**
  String get donateAlipayHint;

  /// No description provided for @donateAlipayWebHint.
  ///
  /// In zh, this message translates to:
  /// **'打开图片后长按保存，再用支付宝「扫一扫」从相册选择'**
  String get donateAlipayWebHint;

  /// No description provided for @featureSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索功能，如空教室、桌面卡片'**
  String get featureSearchHint;

  /// No description provided for @featureSearchClear.
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get featureSearchClear;

  /// No description provided for @featureSearchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关功能，换个说法试试'**
  String get featureSearchEmpty;

  /// No description provided for @featuresReorderHint.
  ///
  /// In zh, this message translates to:
  /// **'长按卡片可调整顺序'**
  String get featuresReorderHint;

  /// No description provided for @featureSearchRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近搜索'**
  String get featureSearchRecent;

  /// No description provided for @featureSearchClearRecent.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get featureSearchClearRecent;

  /// No description provided for @featureSearchInScheduleMenu.
  ///
  /// In zh, this message translates to:
  /// **'课表 › 更多操作'**
  String get featureSearchInScheduleMenu;

  /// No description provided for @featureSearchInSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get featureSearchInSettings;

  /// No description provided for @wechatLoginEntry.
  ///
  /// In zh, this message translates to:
  /// **'微信登录（不用输密码）'**
  String get wechatLoginEntry;

  /// No description provided for @wechatLoginTitle.
  ///
  /// In zh, this message translates to:
  /// **'微信登录'**
  String get wechatLoginTitle;

  /// No description provided for @wechatLoginStep1.
  ///
  /// In zh, this message translates to:
  /// **'点「发送到微信」，选择「文件传输助手」发送'**
  String get wechatLoginStep1;

  /// No description provided for @wechatLoginStep1Share.
  ///
  /// In zh, this message translates to:
  /// **'点「发送到微信」，在弹出的菜单里选微信，发给「文件传输助手」'**
  String get wechatLoginStep1Share;

  /// No description provided for @wechatLoginStep2.
  ///
  /// In zh, this message translates to:
  /// **'在微信里点开那条链接，确认登录'**
  String get wechatLoginStep2;

  /// No description provided for @wechatLoginStep3.
  ///
  /// In zh, this message translates to:
  /// **'回到这里，会自动完成登录'**
  String get wechatLoginStep3;

  /// No description provided for @wechatLoginSend.
  ///
  /// In zh, this message translates to:
  /// **'发送到微信'**
  String get wechatLoginSend;

  /// No description provided for @wechatLoginCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get wechatLoginCopy;

  /// No description provided for @wechatLoginCopied.
  ///
  /// In zh, this message translates to:
  /// **'链接已复制，发到微信后点开即可'**
  String get wechatLoginCopied;

  /// No description provided for @wechatLoginNotOpened.
  ///
  /// In zh, this message translates to:
  /// **'没能打开微信，链接已复制，请自己发到微信后点开'**
  String get wechatLoginNotOpened;

  /// No description provided for @wechatLoginScanHint.
  ///
  /// In zh, this message translates to:
  /// **'手边有另一台设备时，也可以用微信扫一扫'**
  String get wechatLoginScanHint;

  /// No description provided for @wechatLoginNote.
  ///
  /// In zh, this message translates to:
  /// **'这是学校的微信登录，微信需要已绑定学校身份。链接只供你自己使用，不要转发给别人。'**
  String get wechatLoginNote;

  /// No description provided for @wechatLoginWaiting.
  ///
  /// In zh, this message translates to:
  /// **'等待微信确认…'**
  String get wechatLoginWaiting;

  /// No description provided for @wechatLoginScanned.
  ///
  /// In zh, this message translates to:
  /// **'已打开，请在微信里点确认登录'**
  String get wechatLoginScanned;

  /// No description provided for @wechatLoginLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在获取登录链接…'**
  String get wechatLoginLoading;

  /// No description provided for @wechatLoginSigningIn.
  ///
  /// In zh, this message translates to:
  /// **'微信已确认，正在登录并同步…'**
  String get wechatLoginSigningIn;

  /// No description provided for @wechatLoginExpired.
  ///
  /// In zh, this message translates to:
  /// **'登录链接已过期'**
  String get wechatLoginExpired;

  /// No description provided for @wechatLoginRetry.
  ///
  /// In zh, this message translates to:
  /// **'重新获取'**
  String get wechatLoginRetry;

  /// No description provided for @wechatLoginNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'没能连接学校的登录服务，请检查网络后重试'**
  String get wechatLoginNetworkError;

  /// No description provided for @wechatLoginIdTitle.
  ///
  /// In zh, this message translates to:
  /// **'填写学号'**
  String get wechatLoginIdTitle;

  /// No description provided for @wechatLoginIdHint.
  ///
  /// In zh, this message translates to:
  /// **'微信登录已成功，但没有自动识别到学号，请填写一次。'**
  String get wechatLoginIdHint;

  /// No description provided for @wechatLoginIdRequired.
  ///
  /// In zh, this message translates to:
  /// **'需要学号才能继续，请重新登录'**
  String get wechatLoginIdRequired;

  /// No description provided for @wechatLoginIdOk.
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get wechatLoginIdOk;

  /// No description provided for @featureSelectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'选课中心'**
  String get featureSelectionTitle;

  /// No description provided for @featureSelectionSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'看轮次和课程，选课、退选'**
  String get featureSelectionSubtitle;

  /// No description provided for @featureSelectionBadge.
  ///
  /// In zh, this message translates to:
  /// **'选课时间'**
  String get featureSelectionBadge;

  /// No description provided for @selectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'选课中心'**
  String get selectionTitle;

  /// No description provided for @selectionEmpty.
  ///
  /// In zh, this message translates to:
  /// **'学校暂未公布选课轮次'**
  String get selectionEmpty;

  /// No description provided for @selectionUpcoming.
  ///
  /// In zh, this message translates to:
  /// **'未开始'**
  String get selectionUpcoming;

  /// No description provided for @selectionOpen.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get selectionOpen;

  /// No description provided for @selectionEnded.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get selectionEnded;

  /// No description provided for @selectionPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 至 {p1}'**
  String selectionPeriod(String p0, String p1);

  /// No description provided for @selectionOpenJwc.
  ///
  /// In zh, this message translates to:
  /// **'去教务处官网选课'**
  String get selectionOpenJwc;

  /// No description provided for @selectionHint.
  ///
  /// In zh, this message translates to:
  /// **'点开轮次可以查看课程、选课和退选。抽签、间听和免听请到教务处官网办理。'**
  String get selectionHint;

  /// No description provided for @selectionUnrecognized.
  ///
  /// In zh, this message translates to:
  /// **'没能识别学校的选课页面，请到教务处官网查看'**
  String get selectionUnrecognized;

  /// No description provided for @exactAlarmPromptTitle.
  ///
  /// In zh, this message translates to:
  /// **'提醒可能不准时'**
  String get exactAlarmPromptTitle;

  /// No description provided for @exactAlarmPromptBody.
  ///
  /// In zh, this message translates to:
  /// **'你开启了上课或考试提醒，但还没有允许「闹钟和提醒」权限，提醒可能晚几分钟甚至更久。允许后会准点提醒。'**
  String get exactAlarmPromptBody;

  /// No description provided for @exactAlarmPromptLater.
  ///
  /// In zh, this message translates to:
  /// **'以后再说'**
  String get exactAlarmPromptLater;

  /// No description provided for @rowHeightFit.
  ///
  /// In zh, this message translates to:
  /// **'一屏显示'**
  String get rowHeightFit;

  /// No description provided for @settingsRowHeight.
  ///
  /// In zh, this message translates to:
  /// **'课表行高'**
  String get settingsRowHeight;

  /// No description provided for @courseShowOnTop.
  ///
  /// In zh, this message translates to:
  /// **'时间冲突时默认显示这门课'**
  String get courseShowOnTop;

  /// No description provided for @courseSportsVenue.
  ///
  /// In zh, this message translates to:
  /// **'在地图上查看场地'**
  String get courseSportsVenue;

  /// No description provided for @settingsSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索设置'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关设置'**
  String get settingsSearchEmpty;

  /// No description provided for @screenshotHint.
  ///
  /// In zh, this message translates to:
  /// **'截图里可能有成绩或学号，分享前记得打码'**
  String get screenshotHint;

  /// No description provided for @backupOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'打不开这个备份文件，请在「教务同步与本地备份」里选择文件恢复'**
  String get backupOpenFailed;

  /// No description provided for @backupOpenDemo.
  ///
  /// In zh, this message translates to:
  /// **'演示模式下不能恢复备份，请先退出演示模式'**
  String get backupOpenDemo;

  /// No description provided for @featureAgendaTitle.
  ///
  /// In zh, this message translates to:
  /// **'日程与待办'**
  String get featureAgendaTitle;

  /// No description provided for @featureAgendaSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'任务、考试和截止日期'**
  String get featureAgendaSubtitle;

  /// No description provided for @featureAgendaBadge.
  ///
  /// In zh, this message translates to:
  /// **'一句话速记'**
  String get featureAgendaBadge;

  /// No description provided for @agendaTomorrow.
  ///
  /// In zh, this message translates to:
  /// **'明天'**
  String get agendaTomorrow;

  /// No description provided for @agendaViewDay.
  ///
  /// In zh, this message translates to:
  /// **'日'**
  String get agendaViewDay;

  /// No description provided for @agendaViewWeek.
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get agendaViewWeek;

  /// No description provided for @agendaViewMonth.
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get agendaViewMonth;

  /// No description provided for @agendaMonth.
  ///
  /// In zh, this message translates to:
  /// **'{p0}年{p1}月'**
  String agendaMonth(Object p0, Object p1);

  /// No description provided for @agendaPrevious.
  ///
  /// In zh, this message translates to:
  /// **'往前'**
  String get agendaPrevious;

  /// No description provided for @agendaNext.
  ///
  /// In zh, this message translates to:
  /// **'往后'**
  String get agendaNext;

  /// No description provided for @agendaOverdue.
  ///
  /// In zh, this message translates to:
  /// **'已逾期'**
  String get agendaOverdue;

  /// No description provided for @agendaUndated.
  ///
  /// In zh, this message translates to:
  /// **'未定日期的课程待办'**
  String get agendaUndated;

  /// No description provided for @agendaNothing.
  ///
  /// In zh, this message translates to:
  /// **'没有安排'**
  String get agendaNothing;

  /// No description provided for @agendaRepeatLabel.
  ///
  /// In zh, this message translates to:
  /// **'重复'**
  String get agendaRepeatLabel;

  /// No description provided for @agendaRepeatNone.
  ///
  /// In zh, this message translates to:
  /// **'不重复'**
  String get agendaRepeatNone;

  /// No description provided for @agendaRepeatDaily.
  ///
  /// In zh, this message translates to:
  /// **'每天'**
  String get agendaRepeatDaily;

  /// No description provided for @agendaRepeatWeekly.
  ///
  /// In zh, this message translates to:
  /// **'每周'**
  String get agendaRepeatWeekly;

  /// No description provided for @agendaRepeatBiweekly.
  ///
  /// In zh, this message translates to:
  /// **'隔周'**
  String get agendaRepeatBiweekly;

  /// No description provided for @agendaRemindLabel.
  ///
  /// In zh, this message translates to:
  /// **'提醒'**
  String get agendaRemindLabel;

  /// No description provided for @agendaRemindNone.
  ///
  /// In zh, this message translates to:
  /// **'不提醒'**
  String get agendaRemindNone;

  /// No description provided for @agendaRemindOnTime.
  ///
  /// In zh, this message translates to:
  /// **'准时提醒'**
  String get agendaRemindOnTime;

  /// No description provided for @agendaRemindSameDay.
  ///
  /// In zh, this message translates to:
  /// **'当天'**
  String get agendaRemindSameDay;

  /// No description provided for @agendaRemindMinutes.
  ///
  /// In zh, this message translates to:
  /// **'提前{p0}分钟'**
  String agendaRemindMinutes(Object p0);

  /// No description provided for @agendaRemindHours.
  ///
  /// In zh, this message translates to:
  /// **'提前{p0}小时'**
  String agendaRemindHours(Object p0);

  /// No description provided for @agendaRemindDays.
  ///
  /// In zh, this message translates to:
  /// **'提前{p0}天'**
  String agendaRemindDays(Object p0);

  /// No description provided for @agendaExactAlarmHint.
  ///
  /// In zh, this message translates to:
  /// **'没有精确闹钟权限，提醒可能不准时'**
  String get agendaExactAlarmHint;

  /// No description provided for @agendaTitleLabel.
  ///
  /// In zh, this message translates to:
  /// **'要做什么'**
  String get agendaTitleLabel;

  /// No description provided for @agendaNoteLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get agendaNoteLabel;

  /// No description provided for @agendaAllDay.
  ///
  /// In zh, this message translates to:
  /// **'全天'**
  String get agendaAllDay;

  /// No description provided for @agendaSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get agendaSave;

  /// No description provided for @agendaDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get agendaDelete;

  /// No description provided for @agendaDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除「{p0}」'**
  String agendaDeleted(Object p0);

  /// No description provided for @agendaUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get agendaUndo;

  /// No description provided for @agendaAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get agendaAdd;

  /// No description provided for @agendaEditDetails.
  ///
  /// In zh, this message translates to:
  /// **'设置详情'**
  String get agendaEditDetails;

  /// No description provided for @agendaQuickHint.
  ///
  /// In zh, this message translates to:
  /// **'明天下午3点 交实验报告'**
  String get agendaQuickHint;

  /// No description provided for @agendaLabReport.
  ///
  /// In zh, this message translates to:
  /// **'实验报告截止'**
  String get agendaLabReport;

  /// No description provided for @agendaLabPreview.
  ///
  /// In zh, this message translates to:
  /// **'预习截止'**
  String get agendaLabPreview;

  /// No description provided for @agendaLoadLabs.
  ///
  /// In zh, this message translates to:
  /// **'获取实验截止日期'**
  String get agendaLoadLabs;

  /// No description provided for @agendaLabsLoaded.
  ///
  /// In zh, this message translates to:
  /// **'已更新，共 {p0} 个实验截止日期'**
  String agendaLabsLoaded(Object p0);

  /// No description provided for @agendaShowTray.
  ///
  /// In zh, this message translates to:
  /// **'在课表上方显示今日待办'**
  String get agendaShowTray;

  /// No description provided for @agendaTrayToday.
  ///
  /// In zh, this message translates to:
  /// **'今日 {p0} 项'**
  String agendaTrayToday(Object p0);

  /// No description provided for @agendaTrayOverdue.
  ///
  /// In zh, this message translates to:
  /// **'逾期 {p0} 项'**
  String agendaTrayOverdue(Object p0);

  /// No description provided for @agendaTrayAll.
  ///
  /// In zh, this message translates to:
  /// **'全部日程'**
  String get agendaTrayAll;

  /// No description provided for @agendaTrayOpen.
  ///
  /// In zh, this message translates to:
  /// **'展开今日待办'**
  String get agendaTrayOpen;

  /// No description provided for @agendaTrayClose.
  ///
  /// In zh, this message translates to:
  /// **'收起今日待办'**
  String get agendaTrayClose;

  /// No description provided for @remindDeadlineTitle.
  ///
  /// In zh, this message translates to:
  /// **'明天截止：{p0}'**
  String remindDeadlineTitle(Object p0);

  /// No description provided for @remindDeadlineSwitch.
  ///
  /// In zh, this message translates to:
  /// **'课程待办与实验截止提醒'**
  String get remindDeadlineSwitch;

  /// No description provided for @remindDeadlineHint.
  ///
  /// In zh, this message translates to:
  /// **'截止前一天 20:00 提醒；日程任务按各自设定的时间提醒'**
  String get remindDeadlineHint;

  /// No description provided for @backupImportTasks.
  ///
  /// In zh, this message translates to:
  /// **'日程任务也会换成备份里的 {p0} 条。'**
  String backupImportTasks(Object p0);

  /// No description provided for @featureWidgetsTitle.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件'**
  String get featureWidgetsTitle;

  /// No description provided for @featureWidgetsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'课表卡片和上课提醒'**
  String get featureWidgetsSubtitle;

  /// No description provided for @featureWidgetsBadge.
  ///
  /// In zh, this message translates to:
  /// **'添加到桌面'**
  String get featureWidgetsBadge;

  /// No description provided for @roomOnMap.
  ///
  /// In zh, this message translates to:
  /// **'在地图上查看'**
  String get roomOnMap;

  /// No description provided for @roomPreviousWeek.
  ///
  /// In zh, this message translates to:
  /// **'上一周'**
  String get roomPreviousWeek;

  /// No description provided for @roomNextWeek.
  ///
  /// In zh, this message translates to:
  /// **'下一周'**
  String get roomNextWeek;

  /// No description provided for @roomWeek.
  ///
  /// In zh, this message translates to:
  /// **'第{p0}周'**
  String roomWeek(Object p0);

  /// No description provided for @roomNoData.
  ///
  /// In zh, this message translates to:
  /// **'教务系统没有给出这间教室本周的安排'**
  String get roomNoData;

  /// No description provided for @roomHint.
  ///
  /// In zh, this message translates to:
  /// **'点有课的格子看教师、周次和班级'**
  String get roomHint;

  /// No description provided for @roomWholeWeek.
  ///
  /// In zh, this message translates to:
  /// **'整周课表'**
  String get roomWholeWeek;

  /// No description provided for @roomNotOnMap.
  ///
  /// In zh, this message translates to:
  /// **'地图上没有标出{p0}'**
  String roomNotOnMap(Object p0);

  /// No description provided for @featureJobsTitle.
  ///
  /// In zh, this message translates to:
  /// **'就业信息'**
  String get featureJobsTitle;

  /// No description provided for @featureJobsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'学校就业网的招聘会与岗位'**
  String get featureJobsSubtitle;

  /// No description provided for @featureJobsBadge.
  ///
  /// In zh, this message translates to:
  /// **'招聘会·宣讲会'**
  String get featureJobsBadge;

  /// No description provided for @jobsFairs.
  ///
  /// In zh, this message translates to:
  /// **'招聘会'**
  String get jobsFairs;

  /// No description provided for @jobsTalks.
  ///
  /// In zh, this message translates to:
  /// **'宣讲会'**
  String get jobsTalks;

  /// No description provided for @jobsPositions.
  ///
  /// In zh, this message translates to:
  /// **'岗位'**
  String get jobsPositions;

  /// No description provided for @jobsNotices.
  ///
  /// In zh, this message translates to:
  /// **'公告'**
  String get jobsNotices;

  /// No description provided for @studyRoomTitle.
  ///
  /// In zh, this message translates to:
  /// **'研讨室预约'**
  String get studyRoomTitle;

  /// No description provided for @studyRoomSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'图书馆四到六楼，三人以上可约'**
  String get studyRoomSubtitle;

  /// No description provided for @studyRoomNote.
  ///
  /// In zh, this message translates to:
  /// **'这个系统有单独的账号：用户名是校园卡号，初始密码为空，登录后建议修改。打不开时请连接校园网。'**
  String get studyRoomNote;

  /// No description provided for @networkMode.
  ///
  /// In zh, this message translates to:
  /// **'网络通道'**
  String get networkMode;

  /// No description provided for @networkAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get networkAuto;

  /// No description provided for @networkAutoHint.
  ///
  /// In zh, this message translates to:
  /// **'连不上教务系统时改走 WebVPN'**
  String get networkAutoHint;

  /// No description provided for @networkDirect.
  ///
  /// In zh, this message translates to:
  /// **'仅直连'**
  String get networkDirect;

  /// No description provided for @networkDirectHint.
  ///
  /// In zh, this message translates to:
  /// **'始终直接访问学校'**
  String get networkDirectHint;

  /// No description provided for @networkWebVpn.
  ///
  /// In zh, this message translates to:
  /// **'仅 WebVPN'**
  String get networkWebVpn;

  /// No description provided for @networkWebVpnHint.
  ///
  /// In zh, this message translates to:
  /// **'始终经过 webvpn.njust.edu.cn'**
  String get networkWebVpnHint;

  /// No description provided for @networkCheck.
  ///
  /// In zh, this message translates to:
  /// **'检测两条线路'**
  String get networkCheck;

  /// No description provided for @networkChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检测…'**
  String get networkChecking;

  /// No description provided for @networkNoAnswer.
  ///
  /// In zh, this message translates to:
  /// **'无响应'**
  String get networkNoAnswer;

  /// No description provided for @networkAnswered.
  ///
  /// In zh, this message translates to:
  /// **'可用，{p0} 毫秒'**
  String networkAnswered(Object p0);

  /// No description provided for @courseDetailPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'点一门课，在这里查看详情'**
  String get courseDetailPlaceholder;

  /// No description provided for @networkDirectRoute.
  ///
  /// In zh, this message translates to:
  /// **'直连'**
  String get networkDirectRoute;

  /// No description provided for @dormPower.
  ///
  /// In zh, this message translates to:
  /// **'宿舍电费'**
  String get dormPower;

  /// No description provided for @dormPowerOf.
  ///
  /// In zh, this message translates to:
  /// **'宿舍电费 · {p0}'**
  String dormPowerOf(Object p0);

  /// No description provided for @dormPowerChoose.
  ///
  /// In zh, this message translates to:
  /// **'选择宿舍'**
  String get dormPowerChoose;

  /// No description provided for @dormPowerKwh.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 度'**
  String dormPowerKwh(Object p0);

  /// No description provided for @dormPowerYuan.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 元'**
  String dormPowerYuan(Object p0);

  /// No description provided for @dormPowerLoginHint.
  ///
  /// In zh, this message translates to:
  /// **'登录后才能查询宿舍电费'**
  String get dormPowerLoginHint;

  /// No description provided for @dormPowerNoMeter.
  ///
  /// In zh, this message translates to:
  /// **'没有查到这间宿舍的电表'**
  String get dormPowerNoMeter;

  /// No description provided for @dormPowerLowTitle.
  ///
  /// In zh, this message translates to:
  /// **'宿舍电量不足'**
  String get dormPowerLowTitle;

  /// No description provided for @dormPowerLowBody.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 还剩 {p1}，记得及时充值'**
  String dormPowerLowBody(Object p0, Object p1);

  /// No description provided for @dormPowerLowHint.
  ///
  /// In zh, this message translates to:
  /// **'电量不足，记得及时充值'**
  String get dormPowerLowHint;

  /// No description provided for @dormPowerMeterTime.
  ///
  /// In zh, this message translates to:
  /// **'抄表时间 {p0}'**
  String dormPowerMeterTime(Object p0);

  /// No description provided for @dormBuilding.
  ///
  /// In zh, this message translates to:
  /// **'楼栋'**
  String get dormBuilding;

  /// No description provided for @dormFloor.
  ///
  /// In zh, this message translates to:
  /// **'楼层'**
  String get dormFloor;

  /// No description provided for @dormRoom.
  ///
  /// In zh, this message translates to:
  /// **'房间'**
  String get dormRoom;

  /// No description provided for @dormNanjing.
  ///
  /// In zh, this message translates to:
  /// **'南京校区'**
  String get dormNanjing;

  /// No description provided for @dormJiangyin.
  ///
  /// In zh, this message translates to:
  /// **'江阴校区'**
  String get dormJiangyin;

  /// No description provided for @dormAccount.
  ///
  /// In zh, this message translates to:
  /// **'宿舍号'**
  String get dormAccount;

  /// No description provided for @dormAccountHint.
  ///
  /// In zh, this message translates to:
  /// **'与江阴校区缴费网站登录时填的一致，如 10103、教师公寓01103、诚意楼A102'**
  String get dormAccountHint;

  /// No description provided for @dormPowerQuery.
  ///
  /// In zh, this message translates to:
  /// **'查询'**
  String get dormPowerQuery;

  /// No description provided for @dormPowerAlert.
  ///
  /// In zh, this message translates to:
  /// **'低电量提醒'**
  String get dormPowerAlert;

  /// No description provided for @dormPowerAlertHint.
  ///
  /// In zh, this message translates to:
  /// **'低于 {p0} 时通知一次，充值后重新计'**
  String dormPowerAlertHint(Object p0);

  /// No description provided for @dormPowerNeedsSync.
  ///
  /// In zh, this message translates to:
  /// **'打开「后台自动同步」后才会提醒'**
  String get dormPowerNeedsSync;

  /// No description provided for @lostFoundPublish.
  ///
  /// In zh, this message translates to:
  /// **'发布'**
  String get lostFoundPublish;

  /// No description provided for @lostFoundPublishTitle.
  ///
  /// In zh, this message translates to:
  /// **'发布失物招领'**
  String get lostFoundPublishTitle;

  /// No description provided for @lostFoundMine.
  ///
  /// In zh, this message translates to:
  /// **'我的发布'**
  String get lostFoundMine;

  /// No description provided for @lostFoundMineEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有发布过{p0}信息'**
  String lostFoundMineEmpty(Object p0);

  /// No description provided for @lostFoundFieldTitle.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get lostFoundFieldTitle;

  /// No description provided for @lostFoundFieldType.
  ///
  /// In zh, this message translates to:
  /// **'物品类型'**
  String get lostFoundFieldType;

  /// No description provided for @lostFoundFieldDescription.
  ///
  /// In zh, this message translates to:
  /// **'物品描述'**
  String get lostFoundFieldDescription;

  /// No description provided for @lostFoundFieldPlace.
  ///
  /// In zh, this message translates to:
  /// **'领取地点'**
  String get lostFoundFieldPlace;

  /// No description provided for @lostFoundPlaceDefault.
  ///
  /// In zh, this message translates to:
  /// **'线下联系自取'**
  String get lostFoundPlaceDefault;

  /// No description provided for @lostFoundFieldName.
  ///
  /// In zh, this message translates to:
  /// **'联系人'**
  String get lostFoundFieldName;

  /// No description provided for @lostFoundFieldContactType.
  ///
  /// In zh, this message translates to:
  /// **'联系方式'**
  String get lostFoundFieldContactType;

  /// No description provided for @lostFoundFieldContact.
  ///
  /// In zh, this message translates to:
  /// **'号码或账号'**
  String get lostFoundFieldContact;

  /// No description provided for @lostFoundFieldCardName.
  ///
  /// In zh, this message translates to:
  /// **'证件上的姓名（选填）'**
  String get lostFoundFieldCardName;

  /// No description provided for @lostFoundFieldCardNumber.
  ///
  /// In zh, this message translates to:
  /// **'证件号（选填，建议只写后四位）'**
  String get lostFoundFieldCardNumber;

  /// No description provided for @lostFoundRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填写'**
  String get lostFoundRequired;

  /// No description provided for @lostFoundPublishHint.
  ///
  /// In zh, this message translates to:
  /// **'发布后全校师生都能看到联系方式。暂不支持配图，需要配图请到网页发布。'**
  String get lostFoundPublishHint;

  /// No description provided for @lostFoundPublishConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认发布？'**
  String get lostFoundPublishConfirm;

  /// No description provided for @lostFoundPublishConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'「{p0}」和联系方式 {p1} 会公开给全校师生。'**
  String lostFoundPublishConfirmBody(Object p0, Object p1);

  /// No description provided for @lostFoundPublished.
  ///
  /// In zh, this message translates to:
  /// **'已发布，可在「我的发布」里查看'**
  String get lostFoundPublished;

  /// No description provided for @lostFoundPublishFailed.
  ///
  /// In zh, this message translates to:
  /// **'学校没有接受这次发布，请稍后再试或到网页发布'**
  String get lostFoundPublishFailed;

  /// No description provided for @lostFoundPublishUnclear.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的确认，请先到「我的发布」看看是否已经发布，以免重复'**
  String get lostFoundPublishUnclear;

  /// No description provided for @lostFoundDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除「{p0}」？'**
  String lostFoundDeleteConfirm(Object p0);

  /// No description provided for @lostFoundDeleteBody.
  ///
  /// In zh, this message translates to:
  /// **'删除后无法恢复。'**
  String get lostFoundDeleteBody;

  /// No description provided for @lostFoundDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除'**
  String get lostFoundDeleted;

  /// No description provided for @lostFoundDeleteFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除失败，请稍后再试'**
  String get lostFoundDeleteFailed;

  /// No description provided for @featureConsultingTitle.
  ///
  /// In zh, this message translates to:
  /// **'师生服务平台'**
  String get featureConsultingTitle;

  /// No description provided for @featureConsultingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'向各部门咨询、建议、投诉'**
  String get featureConsultingSubtitle;

  /// No description provided for @featureConsultingBadge.
  ///
  /// In zh, this message translates to:
  /// **'提问·查回复'**
  String get featureConsultingBadge;

  /// No description provided for @featureNoticesTitle.
  ///
  /// In zh, this message translates to:
  /// **'教务通知'**
  String get featureNoticesTitle;

  /// No description provided for @featureNoticesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'教务处的通知、新闻与附件'**
  String get featureNoticesSubtitle;

  /// No description provided for @featureNoticesBadge.
  ///
  /// In zh, this message translates to:
  /// **'学生·教师·新闻'**
  String get featureNoticesBadge;

  /// No description provided for @featureTutorsTitle.
  ///
  /// In zh, this message translates to:
  /// **'导师信息'**
  String get featureTutorsTitle;

  /// No description provided for @featureTutorsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'搜索全校导师，看研究方向'**
  String get featureTutorsSubtitle;

  /// No description provided for @featureTutorsBadge.
  ///
  /// In zh, this message translates to:
  /// **'博导·硕导·统计'**
  String get featureTutorsBadge;

  /// No description provided for @consultingAll.
  ///
  /// In zh, this message translates to:
  /// **'咨询浏览'**
  String get consultingAll;

  /// No description provided for @consultingMine.
  ///
  /// In zh, this message translates to:
  /// **'我的咨询'**
  String get consultingMine;

  /// No description provided for @consultingAsk.
  ///
  /// In zh, this message translates to:
  /// **'提问'**
  String get consultingAsk;

  /// No description provided for @consultingSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索标题或内容'**
  String get consultingSearchHint;

  /// No description provided for @consultingAnyOption.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get consultingAnyOption;

  /// No description provided for @consultingZone.
  ///
  /// In zh, this message translates to:
  /// **'咨询部门'**
  String get consultingZone;

  /// No description provided for @consultingType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get consultingType;

  /// No description provided for @consultingState.
  ///
  /// In zh, this message translates to:
  /// **'状态'**
  String get consultingState;

  /// No description provided for @consultingAnswered.
  ///
  /// In zh, this message translates to:
  /// **'已回复'**
  String get consultingAnswered;

  /// No description provided for @consultingUnanswered.
  ///
  /// In zh, this message translates to:
  /// **'未回复'**
  String get consultingUnanswered;

  /// No description provided for @consultingTypeQuestion.
  ///
  /// In zh, this message translates to:
  /// **'咨询'**
  String get consultingTypeQuestion;

  /// No description provided for @consultingTypeSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'建议'**
  String get consultingTypeSuggestion;

  /// No description provided for @consultingTypePraise.
  ///
  /// In zh, this message translates to:
  /// **'表扬'**
  String get consultingTypePraise;

  /// No description provided for @consultingTypeComplaint.
  ///
  /// In zh, this message translates to:
  /// **'投诉'**
  String get consultingTypeComplaint;

  /// No description provided for @consultingTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条'**
  String consultingTotal(Object p0);

  /// No description provided for @consultingNone.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的咨询'**
  String get consultingNone;

  /// No description provided for @consultingMineNone.
  ///
  /// In zh, this message translates to:
  /// **'你还没有提过问题'**
  String get consultingMineNone;

  /// No description provided for @consultingNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录后可以查看师生服务平台'**
  String get consultingNeedsLogin;

  /// No description provided for @consultingReplyLine.
  ///
  /// In zh, this message translates to:
  /// **'{p0}回复：{p1}'**
  String consultingReplyLine(Object p0, Object p1);

  /// No description provided for @consultingDetail.
  ///
  /// In zh, this message translates to:
  /// **'咨询详情'**
  String get consultingDetail;

  /// No description provided for @consultingText.
  ///
  /// In zh, this message translates to:
  /// **'问题内容'**
  String get consultingText;

  /// No description provided for @consultingWish.
  ///
  /// In zh, this message translates to:
  /// **'希望如何解决'**
  String get consultingWish;

  /// No description provided for @consultingFirstReply.
  ///
  /// In zh, this message translates to:
  /// **'预回复'**
  String get consultingFirstReply;

  /// No description provided for @consultingReply.
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get consultingReply;

  /// No description provided for @consultingNoReply.
  ///
  /// In zh, this message translates to:
  /// **'学校还没有回复'**
  String get consultingNoReply;

  /// No description provided for @consultingPicturesOnSite.
  ///
  /// In zh, this message translates to:
  /// **'正文里有图片，去网页查看'**
  String get consultingPicturesOnSite;

  /// No description provided for @consultingPhotosFailed.
  ///
  /// In zh, this message translates to:
  /// **'图片没有取到，可以去网页查看'**
  String get consultingPhotosFailed;

  /// No description provided for @consultingRules.
  ///
  /// In zh, this message translates to:
  /// **'管理办法'**
  String get consultingRules;

  /// No description provided for @consultingAgree.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意'**
  String get consultingAgree;

  /// No description provided for @consultingAgreeIn.
  ///
  /// In zh, this message translates to:
  /// **'请先阅读（{p0} 秒）'**
  String consultingAgreeIn(Object p0);

  /// No description provided for @consultingPublicTitle.
  ///
  /// In zh, this message translates to:
  /// **'提问前请注意'**
  String get consultingPublicTitle;

  /// No description provided for @consultingPublicHint.
  ///
  /// In zh, this message translates to:
  /// **'提问用的是你的真实身份。问题和回复会出现在学校平台上，其他登录的师生也能看到；学校的网页还会显示提问人的姓名和学号。请不要在正文里写隐私内容。'**
  String get consultingPublicHint;

  /// No description provided for @consultingWarned.
  ///
  /// In zh, this message translates to:
  /// **'学校对你的账号有一条平台使用提醒，请先到学校网页上确认，再来提问'**
  String get consultingWarned;

  /// No description provided for @consultingZoneRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选择咨询部门'**
  String get consultingZoneRequired;

  /// No description provided for @consultingFieldTitle.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get consultingFieldTitle;

  /// No description provided for @consultingFieldPhone.
  ///
  /// In zh, this message translates to:
  /// **'联系电话'**
  String get consultingFieldPhone;

  /// No description provided for @consultingNotice.
  ///
  /// In zh, this message translates to:
  /// **'有回复时由学校通知我'**
  String get consultingNotice;

  /// No description provided for @consultingAskHint.
  ///
  /// In zh, this message translates to:
  /// **'需要附图片时，请点右上角到学校网页上提问。'**
  String get consultingAskHint;

  /// No description provided for @consultingSend.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get consultingSend;

  /// No description provided for @consultingConfirm.
  ///
  /// In zh, this message translates to:
  /// **'提交给“{p0}”？'**
  String consultingConfirm(Object p0);

  /// No description provided for @consultingSent.
  ///
  /// In zh, this message translates to:
  /// **'已提交'**
  String get consultingSent;

  /// No description provided for @consultingRefused.
  ///
  /// In zh, this message translates to:
  /// **'学校没有接受这次提问，请稍后再试'**
  String get consultingRefused;

  /// No description provided for @consultingUnclear.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的确认，可能已经提交。请先到“我的咨询”看一下，不要重复提问。'**
  String get consultingUnclear;

  /// No description provided for @noticesStudents.
  ///
  /// In zh, this message translates to:
  /// **'学生通知'**
  String get noticesStudents;

  /// No description provided for @noticesTeachers.
  ///
  /// In zh, this message translates to:
  /// **'教师通知'**
  String get noticesTeachers;

  /// No description provided for @noticesNews.
  ///
  /// In zh, this message translates to:
  /// **'新闻'**
  String get noticesNews;

  /// No description provided for @noticesColleges.
  ///
  /// In zh, this message translates to:
  /// **'学院动态'**
  String get noticesColleges;

  /// No description provided for @noticesPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一页'**
  String get noticesPrevious;

  /// No description provided for @noticesNext.
  ///
  /// In zh, this message translates to:
  /// **'下一页'**
  String get noticesNext;

  /// No description provided for @noticesTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条 · 第 {p1}/{p2} 页'**
  String noticesTotal(Object p0, Object p1, Object p2);

  /// No description provided for @noticesPublished.
  ///
  /// In zh, this message translates to:
  /// **'发布时间 {p0}'**
  String noticesPublished(Object p0);

  /// No description provided for @noticesPdf.
  ///
  /// In zh, this message translates to:
  /// **'打开 PDF 正文'**
  String get noticesPdf;

  /// No description provided for @noticesNone.
  ///
  /// In zh, this message translates to:
  /// **'这个栏目暂时没有内容'**
  String get noticesNone;

  /// No description provided for @tutorStats.
  ///
  /// In zh, this message translates to:
  /// **'导师统计'**
  String get tutorStats;

  /// No description provided for @tutorSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'姓名、学院、学科或研究方向'**
  String get tutorSearchHint;

  /// No description provided for @tutorKind.
  ///
  /// In zh, this message translates to:
  /// **'范围'**
  String get tutorKind;

  /// No description provided for @tutorKindAll.
  ///
  /// In zh, this message translates to:
  /// **'全部导师'**
  String get tutorKindAll;

  /// No description provided for @tutorKindDoctoral.
  ///
  /// In zh, this message translates to:
  /// **'博士生导师'**
  String get tutorKindDoctoral;

  /// No description provided for @tutorKindEveryone.
  ///
  /// In zh, this message translates to:
  /// **'全部教师'**
  String get tutorKindEveryone;

  /// No description provided for @tutorCollege.
  ///
  /// In zh, this message translates to:
  /// **'学院'**
  String get tutorCollege;

  /// No description provided for @tutorCareer.
  ///
  /// In zh, this message translates to:
  /// **'职称'**
  String get tutorCareer;

  /// No description provided for @tutorAnyOption.
  ///
  /// In zh, this message translates to:
  /// **'不限'**
  String get tutorAnyOption;

  /// No description provided for @tutorDoctoral.
  ///
  /// In zh, this message translates to:
  /// **'博导'**
  String get tutorDoctoral;

  /// No description provided for @tutorMaster.
  ///
  /// In zh, this message translates to:
  /// **'硕导'**
  String get tutorMaster;

  /// No description provided for @tutorTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 人'**
  String tutorTotal(Object p0);

  /// No description provided for @tutorNone.
  ///
  /// In zh, this message translates to:
  /// **'没有找到符合条件的教师'**
  String get tutorNone;

  /// No description provided for @tutorNoProfile.
  ///
  /// In zh, this message translates to:
  /// **'这位老师还没有填写个人主页'**
  String get tutorNoProfile;

  /// No description provided for @tutorCourses.
  ///
  /// In zh, this message translates to:
  /// **'查看本学期开课'**
  String get tutorCourses;

  /// No description provided for @tutorByCollege.
  ///
  /// In zh, this message translates to:
  /// **'按学院'**
  String get tutorByCollege;

  /// No description provided for @tutorByCollegeHint.
  ///
  /// In zh, this message translates to:
  /// **'点学院查看名单'**
  String get tutorByCollegeHint;

  /// No description provided for @tutorByCareer.
  ///
  /// In zh, this message translates to:
  /// **'按职称'**
  String get tutorByCareer;

  /// No description provided for @tutorCounts.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 人 · 博导 {p1}'**
  String tutorCounts(Object p0, Object p1);

  /// No description provided for @tutorOther.
  ///
  /// In zh, this message translates to:
  /// **'未填写'**
  String get tutorOther;

  /// No description provided for @tutorStatsSource.
  ///
  /// In zh, this message translates to:
  /// **'根据学校“教师个人主页”网站统计，由老师自己填写，可能不全。招生资格以研究生院当年公布的名单为准。'**
  String get tutorStatsSource;

  /// No description provided for @teacherQStats.
  ///
  /// In zh, this message translates to:
  /// **'开课统计'**
  String get teacherQStats;

  /// No description provided for @teacherQStatCourses.
  ///
  /// In zh, this message translates to:
  /// **'课程'**
  String get teacherQStatCourses;

  /// No description provided for @teacherQStatTeachers.
  ///
  /// In zh, this message translates to:
  /// **'任课教师'**
  String get teacherQStatTeachers;

  /// No description provided for @teacherQStatSections.
  ///
  /// In zh, this message translates to:
  /// **'总节次'**
  String get teacherQStatSections;

  /// No description provided for @teacherQStatBusiest.
  ///
  /// In zh, this message translates to:
  /// **'课最多的一天'**
  String get teacherQStatBusiest;

  /// No description provided for @teacherQStatSectionCount.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 节'**
  String teacherQStatSectionCount(Object p0);

  /// No description provided for @labTaskSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个实验 · 已完成 {p1} 个 · {p2} 学时'**
  String labTaskSummary(Object p0, Object p1, Object p2);

  /// No description provided for @labGradeSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个实验 · 已出成绩 {p1} 个 · {p2} 学时'**
  String labGradeSummary(Object p0, Object p1, Object p2);

  /// No description provided for @jobsOnSite.
  ///
  /// In zh, this message translates to:
  /// **'岗位·公告'**
  String get jobsOnSite;

  /// No description provided for @jobsSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索单位或活动名称'**
  String get jobsSearchHint;

  /// No description provided for @jobsNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录后可以查看招聘会和宣讲会'**
  String get jobsNeedsLogin;

  /// No description provided for @jobsNone.
  ///
  /// In zh, this message translates to:
  /// **'没有找到招聘会或宣讲会'**
  String get jobsNone;

  /// No description provided for @jobsTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 场'**
  String jobsTotal(Object p0);

  /// No description provided for @jobsOver.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get jobsOver;

  /// No description provided for @jobsToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get jobsToday;

  /// No description provided for @jobsInDays.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 天后'**
  String jobsInDays(Object p0);

  /// No description provided for @jobsAddToAgenda.
  ///
  /// In zh, this message translates to:
  /// **'加入日程'**
  String get jobsAddToAgenda;

  /// No description provided for @jobsContact.
  ///
  /// In zh, this message translates to:
  /// **'联系人 {p0}'**
  String jobsContact(Object p0);

  /// No description provided for @dormKindStudent.
  ///
  /// In zh, this message translates to:
  /// **'学生宿舍'**
  String get dormKindStudent;

  /// No description provided for @dormKindTeacher.
  ///
  /// In zh, this message translates to:
  /// **'教师公寓'**
  String get dormKindTeacher;

  /// No description provided for @dormKindYouth.
  ///
  /// In zh, this message translates to:
  /// **'青年公寓'**
  String get dormKindYouth;

  /// No description provided for @dormBuildingNumber.
  ///
  /// In zh, this message translates to:
  /// **'楼栋号'**
  String get dormBuildingNumber;

  /// No description provided for @dormBuildingName.
  ///
  /// In zh, this message translates to:
  /// **'楼名'**
  String get dormBuildingName;

  /// No description provided for @dormExample.
  ///
  /// In zh, this message translates to:
  /// **'如 {p0}'**
  String dormExample(Object p0);

  /// No description provided for @dormWholeNumber.
  ///
  /// In zh, this message translates to:
  /// **'直接输入完整宿舍号'**
  String get dormWholeNumber;

  /// No description provided for @dormPowerQueryOf.
  ///
  /// In zh, this message translates to:
  /// **'查询 {p0}'**
  String dormPowerQueryOf(Object p0);

  /// No description provided for @dormPowerAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加宿舍'**
  String get dormPowerAdd;

  /// No description provided for @dormPowerFull.
  ///
  /// In zh, this message translates to:
  /// **'最多保留 {p0} 个宿舍'**
  String dormPowerFull(Object p0);

  /// No description provided for @dormPowerRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get dormPowerRemove;

  /// No description provided for @dormPowerRemoveOf.
  ///
  /// In zh, this message translates to:
  /// **'移除 {p0}？'**
  String dormPowerRemoveOf(Object p0);

  /// No description provided for @dormPowerRemoveHint.
  ///
  /// In zh, this message translates to:
  /// **'只是不再在应用里显示和提醒，不影响宿舍的电费账户。'**
  String get dormPowerRemoveHint;

  /// No description provided for @settingsDiagnosticSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'出问题时可以复制给开发者'**
  String get settingsDiagnosticSubtitle;

  /// No description provided for @selectionSelect.
  ///
  /// In zh, this message translates to:
  /// **'选课'**
  String get selectionSelect;

  /// No description provided for @selectionDrop.
  ///
  /// In zh, this message translates to:
  /// **'退选'**
  String get selectionDrop;

  /// No description provided for @selectionSelectAsk.
  ///
  /// In zh, this message translates to:
  /// **'选这门课？'**
  String get selectionSelectAsk;

  /// No description provided for @selectionDropAsk.
  ///
  /// In zh, this message translates to:
  /// **'退选这门课？'**
  String get selectionDropAsk;

  /// No description provided for @selectionDropWarning.
  ///
  /// In zh, this message translates to:
  /// **'退选后名额可能被别人选走，不一定能再选上。'**
  String get selectionDropWarning;

  /// No description provided for @selectionConflict.
  ///
  /// In zh, this message translates to:
  /// **'和「{p0}」时间冲突'**
  String selectionConflict(Object p0);

  /// No description provided for @selectionTimeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'没能识别上课时间，请自行核对是否冲突'**
  String get selectionTimeUnknown;

  /// No description provided for @selectionSameCourse.
  ///
  /// In zh, this message translates to:
  /// **'已选过这门课'**
  String get selectionSameCourse;

  /// No description provided for @selectionSelected.
  ///
  /// In zh, this message translates to:
  /// **'选课成功'**
  String get selectionSelected;

  /// No description provided for @selectionDropped.
  ///
  /// In zh, this message translates to:
  /// **'退选成功'**
  String get selectionDropped;

  /// No description provided for @selectionRefused.
  ///
  /// In zh, this message translates to:
  /// **'学校没有通过这次操作'**
  String get selectionRefused;

  /// No description provided for @selectionNotSent.
  ///
  /// In zh, this message translates to:
  /// **'登录已过期，这次操作没有成功，请重试。'**
  String get selectionNotSent;

  /// No description provided for @selectionUnknown.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的答复，结果未知。请刷新后查看已选课程。'**
  String get selectionUnknown;

  /// No description provided for @selectionUnknownListed.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的答复。刚刚重新查询，这门课在已选课程里。'**
  String get selectionUnknownListed;

  /// No description provided for @selectionUnknownNotListed.
  ///
  /// In zh, this message translates to:
  /// **'没有收到学校的答复。刚刚重新查询，这门课不在已选课程里。'**
  String get selectionUnknownNotListed;

  /// No description provided for @selectionStale.
  ///
  /// In zh, this message translates to:
  /// **'列表可能不是最新的，请刷新后再操作。'**
  String get selectionStale;

  /// No description provided for @selectionNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录后才能查看可选课程'**
  String get selectionNeedsLogin;

  /// No description provided for @selectionNoneOffered.
  ///
  /// In zh, this message translates to:
  /// **'这一轮目前没有你能选的课程'**
  String get selectionNoneOffered;

  /// No description provided for @selectionNoneSelected.
  ///
  /// In zh, this message translates to:
  /// **'还没有已选课程'**
  String get selectionNoneSelected;

  /// No description provided for @selectionNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的课程'**
  String get selectionNoMatch;

  /// No description provided for @selectionTabOffered.
  ///
  /// In zh, this message translates to:
  /// **'可选 {p0}'**
  String selectionTabOffered(Object p0);

  /// No description provided for @selectionTabMine.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0}'**
  String selectionTabMine(Object p0);

  /// No description provided for @selectionCredits.
  ///
  /// In zh, this message translates to:
  /// **'已选共 {p0} 学分'**
  String selectionCredits(Object p0);

  /// No description provided for @selectionCreditOf.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 学分'**
  String selectionCreditOf(Object p0);

  /// No description provided for @selectionSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'课程名、教师、开课单位或课程号'**
  String get selectionSearchHint;

  /// No description provided for @selectionNoConflict.
  ///
  /// In zh, this message translates to:
  /// **'只看不冲突的'**
  String get selectionNoConflict;

  /// No description provided for @selectionCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个教学班'**
  String selectionCount(Object p0);

  /// No description provided for @selectionRemaining.
  ///
  /// In zh, this message translates to:
  /// **'余量 {p0}'**
  String selectionRemaining(Object p0);

  /// No description provided for @selectionCannotDrop.
  ///
  /// In zh, this message translates to:
  /// **'学校不允许退选'**
  String get selectionCannotDrop;

  /// No description provided for @selectionCannotSelect.
  ///
  /// In zh, this message translates to:
  /// **'学校暂不允许选'**
  String get selectionCannotSelect;

  /// No description provided for @selectionSlow.
  ///
  /// In zh, this message translates to:
  /// **'选课期间学校服务器较慢，可能要等一分钟左右'**
  String get selectionSlow;

  /// No description provided for @selectionSending.
  ///
  /// In zh, this message translates to:
  /// **'正在处理，学校服务器较慢，请不要离开这个页面'**
  String get selectionSending;

  /// No description provided for @selectionBusy.
  ///
  /// In zh, this message translates to:
  /// **'学校服务器太忙，没有及时答复，请稍后重试'**
  String get selectionBusy;

  /// No description provided for @scoresTabPlan.
  ///
  /// In zh, this message translates to:
  /// **'培养方案'**
  String get scoresTabPlan;

  /// No description provided for @planNeedsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录统一认证后即可查看你的培养方案'**
  String get planNeedsLogin;

  /// No description provided for @planLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取你的培养方案，可能要等十几秒'**
  String get planLoading;

  /// No description provided for @planNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'连接教务系统失败，请检查网络后重试'**
  String get planNetworkError;

  /// No description provided for @planFailed.
  ///
  /// In zh, this message translates to:
  /// **'培养方案读取失败，请稍后重试'**
  String get planFailed;

  /// No description provided for @planEmpty.
  ///
  /// In zh, this message translates to:
  /// **'教务系统里暂时没有你的培养方案'**
  String get planEmpty;

  /// No description provided for @planOverview.
  ///
  /// In zh, this message translates to:
  /// **'学分进度'**
  String get planOverview;

  /// No description provided for @planEarned.
  ///
  /// In zh, this message translates to:
  /// **'已获学分'**
  String get planEarned;

  /// No description provided for @planRequiredDone.
  ///
  /// In zh, this message translates to:
  /// **'必修完成'**
  String get planRequiredDone;

  /// No description provided for @planInProgress.
  ///
  /// In zh, this message translates to:
  /// **'在修学分'**
  String get planInProgress;

  /// No description provided for @planRequired.
  ///
  /// In zh, this message translates to:
  /// **'必修'**
  String get planRequired;

  /// No description provided for @planTally.
  ///
  /// In zh, this message translates to:
  /// **'{p0}/{p1} 门 · {p2}/{p3} 学分'**
  String planTally(Object p0, Object p1, Object p2, Object p3);

  /// No description provided for @planRemaining.
  ///
  /// In zh, this message translates to:
  /// **'在修 {p0} 门 {p1} 学分，还没修 {p2} 门 {p3} 学分'**
  String planRemaining(Object p0, Object p1, Object p2, Object p3);

  /// No description provided for @planNotPassed.
  ///
  /// In zh, this message translates to:
  /// **'未通过 {p0} 门 {p1} 学分'**
  String planNotPassed(Object p0, Object p1);

  /// No description provided for @planGpa.
  ///
  /// In zh, this message translates to:
  /// **'学位课平均绩点 {p0}（教务数据）'**
  String planGpa(Object p0);

  /// No description provided for @planMismatch.
  ///
  /// In zh, this message translates to:
  /// **'教务记录的已获学分是 {p0}，和按成绩算出的不同，请以教务为准'**
  String planMismatch(Object p0);

  /// No description provided for @planElectives.
  ///
  /// In zh, this message translates to:
  /// **'选修'**
  String get planElectives;

  /// No description provided for @planGeneral.
  ///
  /// In zh, this message translates to:
  /// **'通识选修（含方案外课程）'**
  String get planGeneral;

  /// No description provided for @planMajor.
  ///
  /// In zh, this message translates to:
  /// **'专业选修（含交叉融合）'**
  String get planMajor;

  /// No description provided for @planLimited.
  ///
  /// In zh, this message translates to:
  /// **'限选'**
  String get planLimited;

  /// No description provided for @planCredits.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 学分'**
  String planCredits(Object p0);

  /// No description provided for @planOfGoal.
  ///
  /// In zh, this message translates to:
  /// **'{p0}/{p1} 学分 · 还差 {p2}'**
  String planOfGoal(Object p0, Object p1, Object p2);

  /// No description provided for @planGoalMet.
  ///
  /// In zh, this message translates to:
  /// **'{p0}/{p1} 学分 · 已修满'**
  String planGoalMet(Object p0, Object p1);

  /// No description provided for @planLimitedInfo.
  ///
  /// In zh, this message translates to:
  /// **'已修 {p0} 门 {p1} 学分，共 {p2} 门可选'**
  String planLimitedInfo(Object p0, Object p1, Object p2);

  /// No description provided for @planSetGoals.
  ///
  /// In zh, this message translates to:
  /// **'填写学分要求'**
  String get planSetGoals;

  /// No description provided for @planGoalsHint.
  ///
  /// In zh, this message translates to:
  /// **'各专业的选修要求不同，教务系统没有提供。请按学院的培养计划填写，留空就不计算。'**
  String get planGoalsHint;

  /// No description provided for @planGoalInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请填 0 到 200 之间的数'**
  String get planGoalInvalid;

  /// No description provided for @planByNature.
  ///
  /// In zh, this message translates to:
  /// **'按课程性质'**
  String get planByNature;

  /// No description provided for @planByTerm.
  ///
  /// In zh, this message translates to:
  /// **'按学期'**
  String get planByTerm;

  /// No description provided for @planUnclassified.
  ///
  /// In zh, this message translates to:
  /// **'未分类'**
  String get planUnclassified;

  /// No description provided for @planCourses.
  ///
  /// In zh, this message translates to:
  /// **'课程清单'**
  String get planCourses;

  /// No description provided for @planSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'课程名或课程编号'**
  String get planSearchHint;

  /// No description provided for @planPassed.
  ///
  /// In zh, this message translates to:
  /// **'已通过'**
  String get planPassed;

  /// No description provided for @planCurrent.
  ///
  /// In zh, this message translates to:
  /// **'在修'**
  String get planCurrent;

  /// No description provided for @planFailedStatus.
  ///
  /// In zh, this message translates to:
  /// **'未通过'**
  String get planFailedStatus;

  /// No description provided for @planOpen.
  ///
  /// In zh, this message translates to:
  /// **'未修'**
  String get planOpen;

  /// No description provided for @planOptional.
  ///
  /// In zh, this message translates to:
  /// **'可选'**
  String get planOptional;

  /// No description provided for @planNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的课程'**
  String get planNoMatch;

  /// No description provided for @planNote.
  ///
  /// In zh, this message translates to:
  /// **'课程和性质来自教务系统的执行计划。选修课列出的是可选范围，不用全修。能否毕业以学院审核为准。'**
  String get planNote;

  /// No description provided for @planReload.
  ///
  /// In zh, this message translates to:
  /// **'重新读取'**
  String get planReload;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
