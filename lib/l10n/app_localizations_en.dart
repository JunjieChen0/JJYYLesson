// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'JJYY Schedule';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonSave => 'Save';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get navScores => 'Grades';

  @override
  String get navExams => 'Exams';

  @override
  String get navFeatures => 'Tools';

  @override
  String get navSettings => 'Settings';

  @override
  String get weekdayShort1 => 'Mon';

  @override
  String get weekdayShort2 => 'Tue';

  @override
  String get weekdayShort3 => 'Wed';

  @override
  String get weekdayShort4 => 'Thu';

  @override
  String get weekdayShort5 => 'Fri';

  @override
  String get weekdayShort6 => 'Sat';

  @override
  String get weekdayShort7 => 'Sun';

  @override
  String get weekdayChip1 => 'Mon';

  @override
  String get weekdayChip2 => 'Tue';

  @override
  String get weekdayChip3 => 'Wed';

  @override
  String get weekdayChip4 => 'Thu';

  @override
  String get weekdayChip5 => 'Fri';

  @override
  String get weekdayChip6 => 'Sat';

  @override
  String get weekdayChip7 => 'Sun';

  @override
  String monthDay(int month, int day) {
    return '$month/$day';
  }

  @override
  String get scheduleToday => 'Today';

  @override
  String get scheduleTodayShort => 'Today';

  @override
  String scheduleWeekNumber(int week) {
    return 'Week $week';
  }

  @override
  String get scheduleSemesterView => 'Semester view';

  @override
  String scheduleSlotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots',
      one: '1 slot',
    );
    return '$_temp0';
  }

  @override
  String scheduleCourseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count courses',
      one: '1 course',
    );
    return '$_temp0';
  }

  @override
  String scheduleExamCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exams',
      one: '1 exam',
    );
    return '$_temp0';
  }

  @override
  String get scheduleBackToToday => 'Back to today';

  @override
  String get scheduleViewByDate => 'Go to date';

  @override
  String get scheduleSwitchViewTooltip =>
      'Tap to switch view, long-press to choose';

  @override
  String get scheduleMoreActions => 'More';

  @override
  String get scheduleMenuCustom => 'Custom courses & changes';

  @override
  String get scheduleMenuFullscreen => 'Full-screen schedule';

  @override
  String get scheduleMenuPoster => 'Export image / wallpaper';

  @override
  String get scheduleMenuSemesterReport => 'Semester recap poster';

  @override
  String get scheduleMenuDiffHistory => 'Schedule change log';

  @override
  String get scheduleMenuSync => 'Academic sync';

  @override
  String scheduleDaySummary(String day, String parts) {
    return '$day: $parts';
  }

  @override
  String get scheduleNoCoursesToday => 'No classes today';

  @override
  String scheduleNoCoursesOnDay(int week, String weekday) {
    return 'No classes on $weekday, week $week';
  }

  @override
  String get scheduleViewThisWeek => 'View this week';

  @override
  String get schedulePrevDay => 'Previous day';

  @override
  String get scheduleNextDay => 'Next day';

  @override
  String get scheduleWeekViewButton => 'Week';

  @override
  String get scheduleLocationTbd => 'Location TBD';

  @override
  String scheduleTodoCount(int count) {
    return 'To-do $count';
  }

  @override
  String get statusClassSoon => 'Starting soon';

  @override
  String get statusClassPending => 'Upcoming';

  @override
  String get statusClassActive => 'In class';

  @override
  String get statusExamSoon => 'Exam soon';

  @override
  String get statusExamPending => 'Upcoming';

  @override
  String get statusExamActive => 'In progress';

  @override
  String get statusEnded => 'Ended';

  @override
  String statusMinutesLater(int minutes) {
    return 'in $minutes min';
  }

  @override
  String get examsTitle => 'Exam countdown';

  @override
  String get examsNext => 'Next exam';

  @override
  String examsCount(int count) {
    return '$count upcoming';
  }

  @override
  String get examsAdd => 'Add exam';

  @override
  String get examsEmpty => 'No exams scheduled';

  @override
  String get examsTimeTbd => 'Time TBD';

  @override
  String get examsRoomTbd => 'Room TBD';

  @override
  String examsSeat(String seat) {
    return 'Seat $seat';
  }

  @override
  String get examsCustomTag => '[Custom]';

  @override
  String get examsDeleteTitle => 'Delete exam';

  @override
  String examsDeleteConfirm(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get featuresTitle => 'Campus tools';

  @override
  String get featuresGuideTooltip => 'Feature guide';

  @override
  String get featuresCommonServices => 'Services';

  @override
  String get featuresWantNew => 'Want a new feature?';

  @override
  String get featuresWantNewSubtitle => 'Tell the developer via feedback';

  @override
  String get featuresFeedbackSent => 'Feedback sent — thanks!';

  @override
  String get featureMapTitle => 'Campus map';

  @override
  String get featureMapSubtitle => 'Vector maps of Nanjing & Jiangyin';

  @override
  String get featureMapBadge => '2 campuses';

  @override
  String get featureCalendarTitle => 'Academic calendar';

  @override
  String get featureCalendarSubtitle => 'Month/week views, synced officially';

  @override
  String get featureCalendarBadge => 'Synced';

  @override
  String get featureClassroomTitle => 'Free classrooms';

  @override
  String get featureClassroomSubtitle => 'Find free rooms by building';

  @override
  String get featureClassroomBadge => 'Live';

  @override
  String get featureLostFoundTitle => 'Lost & found';

  @override
  String get featureLostFoundSubtitle => 'Live listings from Smart NJUST';

  @override
  String get featureLostFoundBadge => 'Smart NJUST';

  @override
  String get featurePeerTitle => 'Friends\' free time';

  @override
  String get featurePeerSubtitle => 'Compare free slots via QR or code';

  @override
  String get featurePeerBadge => 'Study buddy';

  @override
  String get featureTeacherTitle => 'Teachers & courses';

  @override
  String get featureTeacherSubtitle => 'Search instructors and offerings';

  @override
  String get featureTeacherBadge => 'Course picks';

  @override
  String get featureLibraryTitle => 'Library & loans';

  @override
  String get featureLibrarySubtitle => 'OPAC search and due reminders';

  @override
  String get featureLibraryBadge => 'Reminders';

  @override
  String get featurePortalTitle => 'Service directory';

  @override
  String get featurePortalSubtitle => 'WebVPN links & campus directory';

  @override
  String get featurePortalBadge => 'Off-campus';

  @override
  String get featureXgTitle => 'Student affairs+';

  @override
  String get featureXgSubtitle => 'Leave, aid and awards';

  @override
  String get featureXgBadge => 'CAS login';

  @override
  String get featurePanTitle => 'Campus drive';

  @override
  String get featurePanSubtitle => 'View and download files';

  @override
  String get featurePanBadge => 'Read-only';

  @override
  String get featureLabTitle => 'Lab courses';

  @override
  String get featureLabSubtitle => 'Timetable, grades, booking';

  @override
  String get featureLabBadge => 'CAS login';

  @override
  String get featureInnovationTitle => 'Innovation projects';

  @override
  String get featureInnovationSubtitle => 'Topics, proposals and reports';

  @override
  String get featureInnovationBadge => 'CAS login';

  @override
  String get schoolSiteNeedsLogin =>
      'Sign in with your campus account to open this';

  @override
  String get schoolSiteSigningIn => 'Signing in…';

  @override
  String get schoolSiteNetworkError =>
      'Could not connect. Check your network and try again';

  @override
  String get schoolSiteOpenFailed =>
      'Could not sign in right now. Try again later';

  @override
  String get labTasks => 'Schedule';

  @override
  String get labGrades => 'Grades';

  @override
  String get labRooms => 'Booking';

  @override
  String get labNoCourses => 'No lab courses this term';

  @override
  String get labNoTasks => 'No labs scheduled for this course yet';

  @override
  String get labNoGrades => 'No lab grades here yet';

  @override
  String get labNoRooms => 'No rooms can be booked right now';

  @override
  String get labBookable => 'Open';

  @override
  String get labBook => 'Book';

  @override
  String get labPreviewTitle => 'Preparation';

  @override
  String get labReportTitle => 'Lab report';

  @override
  String get labMessagesTitle => 'Messages';

  @override
  String get labRatingTitle => 'Rate this lab';

  @override
  String get labReportEmpty =>
      'Nothing here yet. Check again once the teacher has arranged this lab';

  @override
  String get labRequirement => 'Requirements';

  @override
  String get labNotWritten => 'The teacher left this empty';

  @override
  String get labTeacherFiles => 'Files from the teacher';

  @override
  String get labHandedIn => 'Handed in';

  @override
  String get labNotHandedIn => 'Nothing handed in yet';

  @override
  String get labOtherFiles => 'Other files';

  @override
  String get labReportBody => 'Report text';

  @override
  String get labState => 'Status';

  @override
  String get labScore => 'Lab score';

  @override
  String get labTotalScore => 'Total score';

  @override
  String get labTapToPreview => 'Tap to preview';

  @override
  String get labTapToDownload => 'Tap to download';

  @override
  String get labDownload => 'Download';

  @override
  String get labSubmitOnSite => 'Hand in on the website';

  @override
  String get labNoMessages => 'No messages yet';

  @override
  String get labMessageOnSite => 'Write on the website';

  @override
  String get labRatingGroupSize => 'People per group';

  @override
  String get labRatingBook => 'Textbook or guide provided';

  @override
  String get labRatingOptional => 'Optional';

  @override
  String get labRatingSubmit => 'Submit';

  @override
  String get labRatingConfirm =>
      'Send this rating to the school\'s lab system?';

  @override
  String get labRatingIncomplete =>
      'Rate every item, then fill in the group size and the textbook';

  @override
  String get labRatingDone => 'Rating submitted';

  @override
  String get labRatingClosed => 'This rating cannot be submitted now';

  @override
  String get labRatingUnconfirmed =>
      'Could not confirm that the school received it. Open this page again or check the school\'s website';

  @override
  String get pdfTitle => 'Preview';

  @override
  String get pdfUnreadable =>
      'This file cannot be previewed here. Download it to open it in another app';

  @override
  String labStars(int n) {
    return '$n stars';
  }

  @override
  String pdfPage(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get innovationProjects => 'My projects';

  @override
  String get innovationTopics => 'Topics';

  @override
  String get innovationMaterials => 'Files';

  @override
  String get innovationDeadlines => 'Submission dates';

  @override
  String get innovationNoProjects =>
      'You have no projects yet. Have a look at the topics';

  @override
  String get innovationStepProposal => 'Proposal';

  @override
  String get innovationStepContract => 'Contract';

  @override
  String get innovationStepReports => 'Quarterly reports';

  @override
  String get innovationStepMidterm => 'Midterm review';

  @override
  String get innovationStepConclusion => 'Conclusion';

  @override
  String get innovationExport => 'Export PDF';

  @override
  String get innovationOpen => 'Continue';

  @override
  String get innovationSearchHint => 'Search topics';

  @override
  String get innovationFilterBatch => 'Batch';

  @override
  String get innovationFilterType => 'Type';

  @override
  String get innovationFilterLevel => 'Level';

  @override
  String get innovationFilterCollege => 'School';

  @override
  String get innovationFilterAny => 'Any';

  @override
  String get innovationChoose => 'View and choose';

  @override
  String get innovationNoTopics => 'No matching topics';

  @override
  String get innovationNoMaterials => 'Nothing here yet';

  @override
  String get schoolSiteTerm => 'Term';

  @override
  String get schoolSiteOpenSite => 'Open the school\'s website';

  @override
  String get schoolSitePageChanged =>
      'The school changed this page. Open the school\'s website instead';

  @override
  String labHours(String n) {
    return '$n hours';
  }

  @override
  String labPreviewDue(String date) {
    return 'Preview due $date';
  }

  @override
  String labReportDue(String date) {
    return 'Report due $date';
  }

  @override
  String labUntil(String date) {
    return 'Until $date';
  }

  @override
  String innovationScore(String score) {
    return 'Score $score';
  }

  @override
  String innovationTopicCount(String n) {
    return '$n topics';
  }

  @override
  String innovationPeriod(String start, String end) {
    return '$start to $end';
  }

  @override
  String innovationReportCount(String done, String total) {
    return '$done of $total submitted';
  }

  @override
  String schoolSiteHttpError(int status) {
    return 'The school system is not available right now ($status)';
  }

  @override
  String get portalXgSubtitle => 'Student affairs system, CAS login';

  @override
  String get portalPanSubtitle => 'Personal file storage, HTTP only';

  @override
  String get xgNeedsLogin => 'Sign in to open the student affairs system';

  @override
  String get xgSigningIn => 'Signing in…';

  @override
  String get xgNetworkError =>
      'Couldn\'t reach the student affairs system. Check your network and try again.';

  @override
  String get xgOpenFailed =>
      'Couldn\'t sign in to the student affairs system. Please try again later.';

  @override
  String get xgAccountUnsupported =>
      'This account type is not supported in the app. Please open the desktop site.';

  @override
  String xgHttpError(int status) {
    return 'The student affairs system is unavailable ($status)';
  }

  @override
  String get xgDesktopSite => 'Open desktop site';

  @override
  String get xgMore => 'More';

  @override
  String get xgTodos => 'To do';

  @override
  String get xgNoTodos => 'Nothing to do';

  @override
  String xgTodoCount(int count) {
    return '$count';
  }

  @override
  String get xgPartFailed => 'This part did not load. Pull down to refresh.';

  @override
  String get xgFavorites => 'Shortcuts';

  @override
  String get xgAll => 'All';

  @override
  String get xgAllFunctions => 'All functions';

  @override
  String get xgSearchFunctions => 'Search functions';

  @override
  String get xgNoFunctions => 'No matching functions';

  @override
  String get xgNotices => 'Notices';

  @override
  String get xgNoNotices => 'No notices';

  @override
  String get xgUnread => 'Unread';

  @override
  String get xgUrgent => 'Urgent';

  @override
  String get xgAttachments => 'Attachments';

  @override
  String get xgLinks => 'Links';

  @override
  String get xgOriginalPage => 'View original page';

  @override
  String get xgTableHint => 'Swipe sideways for the other columns';

  @override
  String get xgLayoutHint =>
      'The original has pictures that are not shown here.';

  @override
  String get xgUploadMaterial => 'Hand in material';

  @override
  String get xgMeetingTime => 'Meeting time';

  @override
  String get xgMeetingPlace => 'Meeting place';

  @override
  String get leaveTitle => 'Leave requests';

  @override
  String get leaveNew => 'New request';

  @override
  String get leaveEmpty => 'No leave requests yet';

  @override
  String leaveSummary(int times, int days, int hours) {
    return '$times requests so far, $days d $hours h in total';
  }

  @override
  String leaveDuration(int days, int hours, int minutes) {
    return '$days d $hours h $minutes min';
  }

  @override
  String get leaveRenewalTag => 'Extension';

  @override
  String get leaveBegin => 'From';

  @override
  String get leaveEnd => 'To';

  @override
  String get leaveLength => 'Length';

  @override
  String get leavePlace => 'Destination';

  @override
  String get leaveNotOut => 'On campus';

  @override
  String get leaveReason => 'Reason';

  @override
  String get leaveDetailTitle => 'Leave details';

  @override
  String get leaveInfo => 'Leave';

  @override
  String get leaveOutInfo => 'Time away';

  @override
  String get leaveProgress => 'Approval';

  @override
  String get leaveStepSent => 'Sent';

  @override
  String get leaveStepApproved => 'Approved';

  @override
  String get leaveStepReturned => 'Returned';

  @override
  String get leaveStepRefused => 'Refused';

  @override
  String get leaveStepResent => 'Sent again';

  @override
  String get leaveCancel => 'Withdraw';

  @override
  String get leaveCancelAsk => 'Withdraw this leave request?';

  @override
  String get leaveCancelled => 'Withdrawn';

  @override
  String get leaveEdit => 'Edit';

  @override
  String get leaveRenew => 'Extend';

  @override
  String get leaveReportBack => 'Report back';

  @override
  String get leaveProof => 'Certificate';

  @override
  String get leaveNotOpen => 'Leave requests are not open right now';

  @override
  String get leaveUnfinishedExists =>
      'You have a leave that is still being approved or not closed yet';

  @override
  String get leaveNoTerm =>
      'The current term could not be loaded. Please try again later.';

  @override
  String get leaveNoticeTitle => 'Before you ask for leave';

  @override
  String get leaveNoticeRead => 'I have read this';

  @override
  String leaveNoticeWait(int seconds) {
    return 'I have read this ($seconds s)';
  }

  @override
  String get leaveFormTitle => 'New leave request';

  @override
  String get leaveTerm => 'Term';

  @override
  String get leaveType => 'Type';

  @override
  String get leavePhone => 'Your phone number';

  @override
  String get leaveGuardian => 'Guardian';

  @override
  String get leaveGuardianPhone => 'Guardian phone';

  @override
  String get leaveToldGuardian => 'Does your guardian know?';

  @override
  String get leaveYes => 'Yes';

  @override
  String get leaveNo => 'No';

  @override
  String get leaveAddress => 'Address';

  @override
  String get leaveOutBegin => 'Leaving campus';

  @override
  String get leaveOutEnd => 'Back on campus';

  @override
  String get leaveTrip => 'Travel plan';

  @override
  String get leaveContact => 'Contact while away';

  @override
  String get leaveRelation => 'Relationship';

  @override
  String get leaveContactPhone => 'Contact phone';

  @override
  String get leaveMaterials => 'Supporting pictures';

  @override
  String get leaveMaterialsHint => 'Optional. Pictures only, up to 20 MB each.';

  @override
  String get leaveAddPicture => 'Add pictures';

  @override
  String get leavePictureRefused => 'Only pictures up to 20 MB can be added';

  @override
  String get leaveChoose => 'Choose';

  @override
  String get leaveRequired => 'Required';

  @override
  String get leaveBadPhone =>
      'Enter a mobile number, or a landline as area code-number';

  @override
  String get leaveIncomplete =>
      'Some answers are missing. Please check the marked fields.';

  @override
  String get leaveEndFirst => 'Leave must end after it begins';

  @override
  String get leaveBeginPast => 'Leave must begin in the future';

  @override
  String leaveTooLate(int hours) {
    return 'Requests must be made $hours hours ahead. Please change the start.';
  }

  @override
  String get leaveOutEndFirst => 'You must be back after you leave';

  @override
  String get leaveOutOutside => 'The time away must lie within the leave';

  @override
  String leaveOverLimit(int limit) {
    return 'The leave is over the limit of $limit days';
  }

  @override
  String get leaveNext => 'Next';

  @override
  String get leavePromiseTitle => 'Promise and signature';

  @override
  String get leaveSignHere => 'Sign clearly inside the box';

  @override
  String get leaveSignAgain => 'Clear';

  @override
  String get leaveSignMissing => 'Please sign first';

  @override
  String leaveApplicant(String name) {
    return 'Applicant: $name';
  }

  @override
  String get leaveSubmit => 'Submit request';

  @override
  String get leaveSubmitAsk =>
      'The request goes to your counselor for approval. Submit it?';

  @override
  String get leaveSubmitting => 'Submitting…';

  @override
  String get leaveSubmitted => 'Leave request submitted';

  @override
  String get leaveUnknownTitle => 'No answer from the school';

  @override
  String get leaveUnknownBody =>
      'The request may have been submitted. Check the list first, and do not submit it twice.';

  @override
  String get leaveCheckList => 'Check the list';

  @override
  String get leaveDiscardTitle => 'Discard this request?';

  @override
  String get leaveDiscardBody => 'Your answers will not be kept.';

  @override
  String get leaveDiscard => 'Discard';

  @override
  String get leaveKeep => 'Keep editing';

  @override
  String get panOpenInBrowser => 'Open in browser';

  @override
  String get panRefresh => 'Refresh';

  @override
  String get panRoot => 'My files';

  @override
  String get panInsecureNotice =>
      'Transfers are not encrypted. Be careful on public Wi-Fi.';

  @override
  String get panEmpty => 'This folder is empty';

  @override
  String get panNeedsLogin => 'Sign in to see your drive';

  @override
  String get panLogin => 'Sign in';

  @override
  String get panNotActivated =>
      'You have not opened a campus cloud drive yet. Agree to it on the school\'s registration page, then come back and retry.';

  @override
  String get panMaybeNotActivated =>
      'The drive did not accept this account. If you have not opened a campus cloud drive yet, do that first, then retry.';

  @override
  String get panActivate => 'Open an account';

  @override
  String get panRetry => 'Retry';

  @override
  String get panSignInExpired =>
      'Your campus sign-in has expired. Please sign in again.';

  @override
  String get panConfigMissing =>
      'The drive\'s website may have changed and can\'t be opened in the app for now';

  @override
  String get panClientRejected =>
      'The drive no longer accepts access from the app. Please use the browser.';

  @override
  String get panBadResponse => 'The drive returned something unexpected';

  @override
  String panHttpError(int status) {
    return 'The drive is unavailable right now ($status)';
  }

  @override
  String get panNetworkError =>
      'Couldn\'t reach the drive. Check your network and try again.';

  @override
  String get panLoadMoreFailed => 'Couldn\'t load more. Tap to retry.';

  @override
  String get panDownload => 'Download';

  @override
  String get panDownloadBusy => 'Please wait for the current download';

  @override
  String get panNoDownload => 'You may not download this file';

  @override
  String panDownloading(String name) {
    return 'Downloading $name';
  }

  @override
  String get panCancel => 'Cancel';

  @override
  String panDownloadFailed(String name) {
    return 'Download failed: $name';
  }

  @override
  String get panIncomplete => 'The file is incomplete. Please try again.';

  @override
  String get panSaveFailed => 'Couldn\'t save the file. Check the free space.';

  @override
  String panSaved(String location) {
    return 'Saved to $location';
  }

  @override
  String get panOpenFile => 'Open';

  @override
  String get panClose => 'Close';

  @override
  String get panNoApp => 'No app can open this file';

  @override
  String get panLeaveTitle => 'Download in progress';

  @override
  String get panLeaveBody => 'Leaving cancels the current download.';

  @override
  String get panLeaveStay => 'Keep downloading';

  @override
  String get panLeaveQuit => 'Leave';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAccount => 'Account & sync';

  @override
  String get settingsChangeAvatar => 'Change avatar';

  @override
  String get settingsUploadAvatar => 'Upload avatar';

  @override
  String get settingsDemoModeTitle => 'Demo mode (sample data)';

  @override
  String settingsStudentId(String id) {
    return 'Student ID: $id';
  }

  @override
  String get settingsLoggedIn => 'Signed in to academic account';

  @override
  String get settingsDemoModeSubtitle =>
      'Sample data only; cleared when you exit';

  @override
  String get settingsAvatarTapToChange => 'Tap to change or reset avatar';

  @override
  String get settingsAvatarTapToUpload => 'Tap to upload a custom avatar';

  @override
  String get settingsExitDemo => 'Exit demo';

  @override
  String get settingsLogout => 'Sign out';

  @override
  String get settingsSyncBackup => 'Academic sync & backup';

  @override
  String get settingsSyncBackupSubtitle =>
      'Sync data, import or export backups';

  @override
  String get settingsWidgetsReminders => 'Widgets & reminders';

  @override
  String get settingsWidgetsRemindersSubtitle =>
      'Home-screen cards, class & exam alerts';

  @override
  String get settingsSectionSemester => 'Semester';

  @override
  String get settingsSemesterStart => 'First Monday of term';

  @override
  String get settingsManualSet => 'manual';

  @override
  String get settingsAutoMatched => 'auto from calendar';

  @override
  String get settingsRestoreAuto => 'Use auto';

  @override
  String settingsTotalWeeks(int weeks) {
    return 'Weeks in term ($weeks)';
  }

  @override
  String settingsWeeksShort(int weeks) {
    return '$weeks wk';
  }

  @override
  String get settingsSectionLanguage => '语言 / Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageZh => '简体中文';

  @override
  String get languageEn => 'English';

  @override
  String get settingsSectionTheme => 'Theme & colors';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsCourseColorScheme => 'Course color scheme';

  @override
  String get settingsSwitchColorScheme => 'Switch color scheme';

  @override
  String get settingsLiquidGlass => 'Liquid Glass effect';

  @override
  String get settingsSectionBackground => 'Background image';

  @override
  String get settingsChooseBackground => 'Choose background image';

  @override
  String get settingsNotSet => 'Not set';

  @override
  String get settingsBackgroundApply => 'Apply';

  @override
  String get settingsBackgroundSet => 'Set';

  @override
  String get settingsBackgroundFailed =>
      'Could not save the background image. Try another one.';

  @override
  String settingsBackgroundOpacity(int percent) {
    return 'Background opacity ($percent%)';
  }

  @override
  String get settingsSectionApp => 'App & updates';

  @override
  String get settingsInteractiveTour => 'Interactive tour';

  @override
  String get settingsInteractiveTourSubtitle =>
      'Follow highlighted hints to try each feature';

  @override
  String get settingsFeatureGuide => 'Feature guide';

  @override
  String get settingsFeatureGuideSubtitle =>
      'All six modules explained, with tips';

  @override
  String get settingsCheckUpdate => 'Check for updates';

  @override
  String settingsCurrentVersion(String version) {
    return 'Current version v$version';
  }

  @override
  String get settingsChangelog => 'Release notes';

  @override
  String settingsChangelogSubtitle(String version) {
    return 'What\'s new in v$version';
  }

  @override
  String get settingsFeedback => 'Feedback';

  @override
  String get settingsFeedbackSubtitle => 'Suggestions or bug reports';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAboutSubtitle => 'Developer and source repository';

  @override
  String get settingsAvatarFromGallery => 'Choose from gallery';

  @override
  String get settingsResetAvatar => 'Reset to default avatar';

  @override
  String get settingsAvatarResetDone => 'Avatar reset to default';

  @override
  String get settingsAvatarTooLarge =>
      'Image too large — choose one under 2 MB';

  @override
  String get settingsAvatarUpdated => 'Avatar updated';

  @override
  String settingsAvatarUploadFailed(String error) {
    return 'Failed to upload avatar: $error';
  }

  @override
  String get settingsLogoutConfirm => 'Sign out and return to the login page?';

  @override
  String get settingsLogoutClearCache =>
      'Also clear cached schedule, grades and exams';

  @override
  String get settingsConfirmLogout => 'Sign out';

  @override
  String get settingsCheckingUpdate => 'Checking for updates...';

  @override
  String settingsUpToDateNoRelease(String version) {
    return 'You\'re up to date (v$version); no release published yet';
  }

  @override
  String settingsUpdateCheckFailed(String error) {
    return 'Update check failed: $error';
  }

  @override
  String settingsUpToDate(String version) {
    return 'You\'re up to date (v$version)';
  }

  @override
  String get settingsFeedbackSent => 'Feedback sent — thanks!';

  @override
  String get scoresTitle => 'Grades & GPA';

  @override
  String get scoresPosterTooltip => 'Create semester recap poster';

  @override
  String get scoresTabCourses => 'Courses';

  @override
  String get scoresTabCet => 'CET';

  @override
  String get scoresTabTranscript => '2nd transcript';

  @override
  String get stNeedsLogin => 'Sign in to see your second transcript';

  @override
  String get stNetworkError =>
      'Could not reach the second transcript system. Check your network and try again.';

  @override
  String get stOpenFailed =>
      'The second transcript cannot be opened right now. Please try again later.';

  @override
  String stHttpError(int status) {
    return 'The second transcript system is unavailable ($status)';
  }

  @override
  String get stPageChanged =>
      'The school changed its page, so the second transcript cannot be shown for now';

  @override
  String get stWebHint =>
      'On the web version, view your second transcript in the browser';

  @override
  String get stCredits => 'Quality development credits';

  @override
  String get stLevelPass => 'Pass';

  @override
  String get stLevelGood => 'Good';

  @override
  String get stLevelExcellent => 'Excellent';

  @override
  String stToNext(String credits, String level) {
    return '$credits more credits to reach $level';
  }

  @override
  String get stTopReached => 'Highest level reached';

  @override
  String stTotalHours(String hours) {
    return '$hours hours in total';
  }

  @override
  String get stContests => 'Contest awards';

  @override
  String get stLabour => 'Labour practice';

  @override
  String get stExperiments => 'Innovative open experiments';

  @override
  String get stProjects => 'Innovation practice';

  @override
  String stExperimentInfo(String projects, String hours) {
    return '$projects projects · $hours hours';
  }

  @override
  String stAverage(String score) {
    return 'Avg $score';
  }

  @override
  String get stActivities => 'Activity hours';

  @override
  String get stNoActivities => 'No recognised activities yet';

  @override
  String get stAllYears => 'All';

  @override
  String stHours(String hours) {
    return '$hours h';
  }

  @override
  String stYear(String year) {
    return 'Year $year';
  }

  @override
  String get stDownload => 'Download the transcript (PDF)';

  @override
  String get stFileName => 'Second transcript.pdf';

  @override
  String get stNote =>
      'School note: when one work wins several awards, only the highest counts.';

  @override
  String scoresTabCetCount(int count) {
    return 'CET ($count)';
  }

  @override
  String scoresListSummary(int count, String sort) {
    return '$count courses · $sort';
  }

  @override
  String get scoresCetEmpty => 'No CET or level-test results yet';

  @override
  String get scoresCetEmptyHint => 'They\'ll load after you sign in or refresh';

  @override
  String get scoresOverall => 'Overall performance';

  @override
  String scoresSemesterLabel(String semester) {
    return 'Term $semester';
  }

  @override
  String get scoresTagFiltered => 'Filtered';

  @override
  String get scoresConversionTable => 'Scale';

  @override
  String get scoresGpaOutOf4 => 'GPA (out of 4.00)';

  @override
  String get scoresWeightedAverage => 'Weighted avg';

  @override
  String get scoresEarnedCredits => 'Credits earned';

  @override
  String scoresTotalOf(String total) {
    return 'of $total';
  }

  @override
  String get scoresPassedCount => 'Passed';

  @override
  String scoresFailedCount(int count) {
    return '$count failed';
  }

  @override
  String scoresLevelConversion(String standard) {
    return 'Letter grades: $standard';
  }

  @override
  String get scoresSearchHint => 'Search course, code or grade';

  @override
  String get scoresClearSearch => 'Clear search';

  @override
  String get scoresSortTooltip => 'Sort';

  @override
  String get scoresResetFilters => 'Reset filters';

  @override
  String get scoresEmptyNoRecords => 'No grades yet';

  @override
  String get scoresEmptyNoMatch => 'No courses match the current filters';

  @override
  String get scoresEmptyImportHint =>
      'Sign in under Settings → Academic sync & backup to import grades';

  @override
  String get scoresEmptyAdjustHint =>
      'Try a different keyword, term or course type';

  @override
  String get scoresClearFilters => 'Clear filters';

  @override
  String scoresAverageShort(String value) {
    return 'Avg $value';
  }

  @override
  String scoresCreditsValue(String value) {
    return '$value cr';
  }

  @override
  String scoresCourseCountShort(int count) {
    return '$count';
  }

  @override
  String scoresGpaValue(String value) {
    return 'GPA $value';
  }

  @override
  String get scoresGpaDash => 'GPA -';

  @override
  String get scoresNoGpa => 'No GPA';

  @override
  String get scoresGpaNone => 'No GPA';

  @override
  String get scoresDeferred => 'Deferred';

  @override
  String get scoresCetTitle => 'CET & level tests';

  @override
  String get scoresCet4Best => 'CET-4 best';

  @override
  String get scoresCet6Best => 'CET-6 best';

  @override
  String get scoresCetRecords => 'Records';

  @override
  String scoresWritten(String score) {
    return 'Written $score';
  }

  @override
  String scoresMachine(String score) {
    return 'Computer $score';
  }

  @override
  String scoresTicket(String number) {
    return 'Ticket $number';
  }

  @override
  String scoresCourseCode(String code) {
    return 'Code $code';
  }

  @override
  String get scoresTwoLevelPass => 'Pass (P/F)';

  @override
  String get scoresDetailCredits => 'Credits';

  @override
  String scoresCreditsWithUnit(String value) {
    return '$value credits';
  }

  @override
  String get scoresDetailEquivScore => 'Letter → percentage';

  @override
  String scoresEquivScoreValue(String score, String standard) {
    return '$score ($standard)';
  }

  @override
  String get scoresDetailGpa => 'Course GPA (4.00)';

  @override
  String get scoresGpaFromJwc => ' (official)';

  @override
  String get scoresGpaConverted => ' (NJUST scale)';

  @override
  String get scoresGpaNotCounted => 'Excluded from GPA (credits counted)';

  @override
  String get scoresDetailCreditPoints => 'Credit points';

  @override
  String scoresCreditPointsValue(String value) {
    return '$value (credits × GPA)';
  }

  @override
  String get scoresDetailAttribute => 'Course type';

  @override
  String get scoresDetailNature => 'Course nature';

  @override
  String get scoresDetailExamType => 'Exam type';

  @override
  String get scoresDetailStatus => 'Stats status';

  @override
  String get scoresIncludeHint =>
      'Ticked courses count toward GPA and average; credits cover all courses';

  @override
  String scoresIncludeSemantics(String name) {
    return '$name: count toward GPA and average';
  }

  @override
  String get scoresIncluded => 'Counts toward GPA and average';

  @override
  String get scoresExcluded => 'Unticked: not in GPA or average';

  @override
  String get scoresViewRules => 'View NJUST grading scale';

  @override
  String get scoresRulesTitle => 'NJUST grade & GPA conversion';

  @override
  String get scoresRulesSource =>
      'Based on NJUST\'s undergraduate regulations (revised): the 4.00 GPA scale and school weighting rules';

  @override
  String get scoresTableGrade => 'Grade';

  @override
  String get scoresTableRange => 'Range';

  @override
  String get scoresTableGpa => 'GPA (4.0)';

  @override
  String get scoresTableEquiv => 'Equiv.';

  @override
  String get scoresCalcNotes => 'How it\'s calculated';

  @override
  String get scoresCalcNotesBody =>
      '• Ticked courses count toward GPA and the weighted average; general electives start unticked. Credits earned and courses passed cover every course.\n• The 4.00 GPA strictly follows NJUST\'s step table (an official GPA on the grade record takes priority).\n• Letter grades convert on the 10-level scale: A 90, A- 87, B+ 83, B 80, B- 76, C+ 73, C 70, C- 66, Pass 60.\n• Pass/fail grades (Pass / Qualified / Exempt) count toward credits earned and courses passed, but not toward the weighted average or GPA.\n• Deferred exams are not counted as failures or in stats; Fail / Not passed / Absent count as 0 GPA and 0 points.\n• If a retake or makeup gives a course several grades, untick the ones you don\'t want counted. Check the official rule.';

  @override
  String scoresPoints(String value) {
    return '$value';
  }

  @override
  String login46(Object p0) {
    return 'Parse failed: $p0';
  }

  @override
  String login45(Object p0) {
    return 'Parsed $p0 exams';
  }

  @override
  String login44(Object p0) {
    return 'Parsed $p0 CET / level-test results';
  }

  @override
  String login43(Object p0) {
    return 'Parsed $p0 grades';
  }

  @override
  String login42(Object p0) {
    return 'Parsed $p0 schedule slots';
  }

  @override
  String get login41 => 'Parse & import';

  @override
  String get login40 => 'Cancel';

  @override
  String get login39 => 'Paste the full HTML source...';

  @override
  String get login38 => 'Exams (xsksap_list)';

  @override
  String get login37 => 'CET / level tests (djkscj_list)';

  @override
  String get login36 => 'Grades (cjcx_list)';

  @override
  String get login35 => 'Schedule (xskb_list.do)';

  @override
  String get login34 => 'Paste academic page HTML';

  @override
  String get login33 => 'Import';

  @override
  String get login32 => 'Cancel';

  @override
  String get login31 => 'Import captured cookies';

  @override
  String get login30 => 'Clear cookies';

  @override
  String get login29 => 'Paste academic HTML';

  @override
  String get login28 => 'Import captured cookies';

  @override
  String get login27 => 'Debug tools (cookie / offline HTML import)';

  @override
  String get login26 =>
      'Optional reverse-proxy URL (leave empty to connect directly)';

  @override
  String get login25 => 'Advanced options';

  @override
  String get login24 => 'Refresh with existing cookies';

  @override
  String get login23 => 'Try demo mode without signing in (full sample data)';

  @override
  String get login22 =>
      'Demo mode is on. Switch to a real sign-in any time via \"Settings → Exit demo\"';

  @override
  String get login21 => 'Sign in again and sync';

  @override
  String get login20 => 'Sign in and open schedule';

  @override
  String get loginDirectSignIn => 'One-tap sign in & sync';

  @override
  String get loginDirectResync => 'One-tap re-sync';

  @override
  String get loginRememberPassword => 'Remember password';

  @override
  String get loginRememberPasswordHint =>
      'Encrypted in device secure storage for one-tap sign-in next time';

  @override
  String get login19 => 'Verifying and syncing...';

  @override
  String get login18 => 'Exams';

  @override
  String get login17 => 'Grades';

  @override
  String get login16 => 'Schedule';

  @override
  String get login15 =>
      'Stored only in this device\'s secure hardware; pauses and notifies you if a captcha is required';

  @override
  String get login14 => 'Enable background sync (Keystore hardware encryption)';

  @override
  String get login11 => 'Tap the image on the left to refresh it';

  @override
  String get login10 => 'Captcha';

  @override
  String get login9 => 'Get captcha';

  @override
  String get login8 => 'Tap the image to refresh the captcha';

  @override
  String get login7 =>
      'Password (AES-encrypted locally, sent only to the school server)';

  @override
  String get login6 => 'Student ID (unified auth)';

  @override
  String get login5 => 'Graduate system';

  @override
  String get login4 => 'Undergraduate (bkjw)';

  @override
  String get login3 =>
      'Sign in with NJUST unified authentication to sync your schedule';

  @override
  String get login2 => 'Welcome to JJYY Schedule';

  @override
  String get login1 => 'Academic account sync';

  @override
  String get login0 => 'JJYY Schedule · Sign in';

  @override
  String backup33(Object p0) {
    return 'ICS export failed: $p0';
  }

  @override
  String get backup32 => 'ICS calendar file saved';

  @override
  String get backup31 => 'Export ICS calendar';

  @override
  String backup30(Object p0) {
    return 'Restore failed: $p0';
  }

  @override
  String backup29(Object p0) {
    return 'Backup export failed: $p0';
  }

  @override
  String get backup28 => 'Backup file saved';

  @override
  String get backup27 => 'Export JJYY Schedule backup';

  @override
  String get backup26 => 'All data restored from backup';

  @override
  String backup25(Object p0) {
    return 'Import failed: $p0';
  }

  @override
  String backup24(Object p0) {
    return 'Imported $p0 course slots';
  }

  @override
  String get backup23 => 'Restore from a local backup';

  @override
  String get backup22 => 'Restore backup';

  @override
  String get backup21 => 'Save all local data';

  @override
  String get backup20 => 'Export backup';

  @override
  String get backup19 => 'ICS with classes & exams';

  @override
  String get backup18 => 'Export calendar';

  @override
  String get backup17 => 'Academic XLS / HTML';

  @override
  String get backup16 => 'Import schedule';

  @override
  String get backup15 => 'Data & migration';

  @override
  String get backup14 => 'Quick refresh';

  @override
  String get backup13 => 'Sign in';

  @override
  String get backup12 => 'Sign in again';

  @override
  String get backup11 => 'Expired';

  @override
  String get backup10 => 'Refresh failed';

  @override
  String get backup9 => 'Sync academic data';

  @override
  String get backup8 => 'Exams';

  @override
  String get backup7 => 'Grades';

  @override
  String get backup6 => 'Courses';

  @override
  String get backup5 => 'NJUST academic sync';

  @override
  String get backup4 =>
      'Import, restore and upload are disabled in demo mode so sample data can\'t overwrite your real data. Sign in with a real account or exit demo to use them.';

  @override
  String get backup3 => 'Academic sync & backup';

  @override
  String backup2(Object p0) {
    return 'Last synced $p0';
  }

  @override
  String get backup1 => 'Unified auth · schedule / grades / exams';

  @override
  String backup0(Object p0) {
    return 'Student ID: $p0';
  }

  @override
  String get diag4 => 'No diagnostic records';

  @override
  String get startupErrorTitle => 'The app could not start';

  @override
  String get startupErrorBody =>
      'Your timetable and other data are still on this device. Please try again; if it keeps failing, copy the details below and send them to the developer.';

  @override
  String get startupErrorRetry => 'Try again';

  @override
  String get startupErrorCopy => 'Copy details';

  @override
  String get diag3 => 'Clear';

  @override
  String get diag2 => 'Redacted log copied to clipboard';

  @override
  String get diag1 => 'Copy all logs';

  @override
  String get diag0 => 'Diagnostic log (redacted)';

  @override
  String get customNameMissing => 'Enter a course name';

  @override
  String get customWeeksInvalid => 'Weeks not recognised; follow the example';

  @override
  String get custom39 => 'Save';

  @override
  String get custom38 => 'Cancel';

  @override
  String custom37(Object p0, Object p1, Object p2) {
    return 'Section $p0 ($p1-$p2)';
  }

  @override
  String custom36(Object p0, Object p1) {
    return 'Noon ($p0-$p1)';
  }

  @override
  String get custom35 => 'End section';

  @override
  String custom34(Object p0, Object p1) {
    return 'Noon ($p0-$p1)';
  }

  @override
  String custom33(Object p0, Object p1, Object p2) {
    return 'Section $p0 ($p1-$p2)';
  }

  @override
  String get custom32 => 'Start section';

  @override
  String get custom24 => 'Weekday';

  @override
  String get custom23 => 'Course code (for auto-categorization)';

  @override
  String get custom22 => 'e.g. 1-16(周) or 1-15单 (odd weeks)';

  @override
  String get custom21 => 'Weeks';

  @override
  String get custom20 => 'Teacher';

  @override
  String get custom19 => 'Classroom';

  @override
  String get custom18 => 'Course name *';

  @override
  String get custom17 => 'Edit custom course';

  @override
  String get custom16 => 'New custom course';

  @override
  String custom14(Object p0, Object p1) {
    return 'Week $p0 $p1';
  }

  @override
  String custom13(Object p0, Object p1, Object p2) {
    return 'Week $p0 → week $p1 $p2';
  }

  @override
  String get custom12 =>
      'No cancellations or changes yet\nTap any course card on the schedule to reschedule it';

  @override
  String get custom4 =>
      'No custom courses yet. Tap the button at the bottom right to add one.';

  @override
  String get custom3 => 'Add course';

  @override
  String get custom2 => 'Cancellations & changes';

  @override
  String get custom1 => 'Custom courses';

  @override
  String get custom0 => 'Custom courses & changes';

  @override
  String fullscr1(Object p0) {
    return 'Week $p0 full screen';
  }

  @override
  String get fullscr0 => 'Full-semester schedule';

  @override
  String get remind96 => 'Add to home screen';

  @override
  String get remind95 => 'Add another';

  @override
  String remind94(Object p0) {
    return '$p0 added to home screen';
  }

  @override
  String get remind93 => 'Open battery optimization settings';

  @override
  String get remind92 => 'Open app permissions';

  @override
  String get remind91 =>
      '• All phones: set the battery usage of \"JJYY\" to \"Unrestricted\".\n• Xiaomi HyperOS / MIUI: App info → Battery saver → No restrictions; enable Autostart.\n• Huawei HarmonyOS / OPPO / vivo: Battery / power management → allow full background activity and associated launch.';

  @override
  String get remind90 => 'Background running guide';

  @override
  String get remind89 =>
      'Live progress notifications only work on a real Android device';

  @override
  String get remind88 => 'Live class progress preview sent';

  @override
  String get remind87 => 'Show a live class progress notification now';

  @override
  String get remind86 => 'Preview live class progress';

  @override
  String get remind85 =>
      'Shows the current class\'s progress and time left in the status bar during class (Android 7–15 fall back to a progress-bar style)';

  @override
  String get remind84 => 'Android 16 live class progress notification';

  @override
  String get remind83 =>
      'How to lift background limits on Xiaomi / OPPO / vivo / Huawei, with shortcuts';

  @override
  String get remind82 => 'Battery optimization & OEM keep-alive guide';

  @override
  String get remind81 =>
      'WorkManager scheduling only works on a real Android device';

  @override
  String get remind80 =>
      'Background sync queued — pull to refresh later to see the result';

  @override
  String get remind79 =>
      'Queue a one-off WorkManager task to test background sync';

  @override
  String get remind78 => 'Run a background sync now';

  @override
  String get remind77 => 'Clear credentials';

  @override
  String get remind76 => 'Background credentials removed from Keystore';

  @override
  String get remind75 =>
      'Check the box when signing in on the \"Academic sync\" page to store it securely';

  @override
  String remind74(Object p0, Object p1) {
    return 'Last background sync: $p0 · $p1';
  }

  @override
  String get remind73 => 'No background sign-in password saved (cookies only)';

  @override
  String get remind72 => 'Keystore-encrypted credentials saved';

  @override
  String get remind71 =>
      'Alert on cancellations, room or week changes, and log them';

  @override
  String get remind70 => 'Notify on schedule changes';

  @override
  String get remind69 => 'Alert when a new exam room and seat are assigned';

  @override
  String get remind68 => 'Notify on new exams';

  @override
  String get remind67 =>
      'High-priority alert as soon as a new course grade is posted';

  @override
  String get remind66 => 'Notify on new grades';

  @override
  String remind65(Object p0) {
    return 'Every $p0 h';
  }

  @override
  String get remind64 => 'Sync interval (when online)';

  @override
  String get remind63 =>
      'Runs quietly via WorkManager; if a captcha appears it pauses immediately and notifies you — no retry loops';

  @override
  String get remind62 =>
      'Background sync isn\'t available in demo mode. Exit and sign in with your real student ID.';

  @override
  String get remind61 => 'Fetch grades and exams in the background';

  @override
  String get remind60 => 'Background sync & new grade/exam alerts';

  @override
  String remind59(Object p0) {
    return '$p0 min before';
  }

  @override
  String remind58(Object p0) {
    return 'Before the exam ($p0 min ahead)';
  }

  @override
  String get remind57 => 'Check your ID, supplies and exam room in advance';

  @override
  String get remind56 => 'Heads-up at 20:00 the evening before';

  @override
  String get remind55 => 'Exam time, room and seat number';

  @override
  String get remind54 => 'Enable exam reminders';

  @override
  String get remind53 => 'Exam countdown reminders';

  @override
  String get remind52 => 'Pick courses you don\'t want reminders for';

  @override
  String remind50(Object p0) {
    return '$p0 min before';
  }

  @override
  String remind49(Object p0) {
    return 'Lead time (currently $p0 min before)';
  }

  @override
  String get remind48 => 'Skips weeks without classes and cancelled weeks';

  @override
  String get remind47 => 'Remind me before class';

  @override
  String get remind46 => 'Local reminders before class';

  @override
  String get remind45 =>
      'Failed to send. Allow notifications first (Android only)';

  @override
  String get remind44 =>
      'Test notification sent — check your notification shade';

  @override
  String get remind43 => 'Check the notification shade and tap-through now';

  @override
  String get remind42 => 'Send a test reminder';

  @override
  String get remind41 => 'Open settings';

  @override
  String get remind40 => 'View';

  @override
  String get remind39 =>
      'Without it, reminders fall back to battery-saving inexact timing';

  @override
  String get remind38 => 'Exact alarms allowed';

  @override
  String get remind37 => 'Exact alarm permission (on-time triggers)';

  @override
  String get remind36 => 'Allow';

  @override
  String get remind35 => 'Notifications off — tap to allow';

  @override
  String get remind34 => 'Class and exam reminders allowed';

  @override
  String get remind33 => 'Checking...';

  @override
  String get remind32 => 'Notification permission';

  @override
  String get remind31 => 'Notification & alarm permissions';

  @override
  String get remind30 => 'Add widgets on a real Android device';

  @override
  String get remind29 => 'Widget snapshots refreshed';

  @override
  String get remind28 =>
      'Sync the latest schedule, changes and exam countdowns';

  @override
  String get remind27 => 'Refresh all widgets now';

  @override
  String get remind26 =>
      'Match the app\'s light/dark mode and schedule accent color';

  @override
  String get remind25 => 'Widgets follow app theme';

  @override
  String get remind24 =>
      'Shortcut permission and launcher steps for each phone brand';

  @override
  String get remind23 => 'Can\'t add or find a widget? See the guide';

  @override
  String get remind22 => 'Can\'t find the widget?';

  @override
  String get remind21 => 'Android home-screen widgets';

  @override
  String get remind20 => 'Widgets & class reminders';

  @override
  String remind19(Object p0) {
    return 'Option 2: add manually from $p0';
  }

  @override
  String get remind18 => 'Allow \"Home screen shortcuts\"';

  @override
  String get remind17 =>
      'On the permission page that opens, find \"Home screen shortcuts / Create shortcuts\", set it to \"Always allow\", then come back and tap \"Add to home screen\" again.';

  @override
  String get remind16 => 'Option 1: allow \"Home screen shortcuts\" in one tap';

  @override
  String get remind14 => 'Adding home-screen widgets';

  @override
  String get remind13 => 'No system dialog? Fix it in 2 steps';

  @override
  String get remind12 =>
      '1. If the system blocks adding from the app, first tap the button below and allow \"Home screen shortcuts\" in app permissions;\n2. Or pinch / long-press an empty area on the home screen → \"Widgets\" → search or scroll to \"JJYY\" and drag it in;\n3. If there isn\'t enough space, switch to a home screen page with free room.';

  @override
  String get remind11 => 'This launcher';

  @override
  String get remind10 =>
      '1. Pinch on the home screen and tap \"Widgets\" at the bottom (on some models, open \"Service widgets\" and tap \"Classic widgets / Android widgets\" at the bottom);\n2. Find \"JJYY\" and pick a style to add.';

  @override
  String get remind9 => 'Huawei HarmonyOS / Honor MagicOS';

  @override
  String get remind8 =>
      '1. Pinch on the home screen and tap \"+\" at the top left;\n2. Scroll to the bottom of the system cards to \"Other / Android widgets\";\n3. Find \"JJYY\" and tap or drag it to the home screen.';

  @override
  String get remind7 => 'OPPO / OnePlus / realme ColorOS';

  @override
  String get remind6 =>
      '1. On the home screen, pinch or long-press an empty area and open \"Atomic components\";\n2. Scroll to the bottom and open \"Classic widgets / Android widgets\";\n3. Find \"JJYY\" and drag it to the home screen.';

  @override
  String get remind5 =>
      '1. On the home screen, pinch with two fingers and tap \"Add widget\";\n2. Search \"JJYY\" at the top right, or scroll to the bottom and tap \"Apps with widgets / Android widgets\";\n3. Find \"JJYY\" and drag the size you want to the home screen.';

  @override
  String get remind4 => 'Xiaomi HyperOS / MIUI';

  @override
  String remind3(Object p0) {
    return 'Added \"$p0\" to your home screen!';
  }

  @override
  String get remind2 => 'Help';

  @override
  String get remind1 =>
      'Widget not detected on the home screen yet. See permissions and manual steps.';

  @override
  String remind0(Object p0) {
    return 'Added \"$p0\" to your home screen!';
  }

  @override
  String get onboard85 => 'CNB fast updates';

  @override
  String get onboard84 => '10 color themes';

  @override
  String get onboard83 => 'Liquid Glass material';

  @override
  String get onboard82 => 'Calendar · lost & found';

  @override
  String get onboard81 => 'Both campus maps';

  @override
  String get onboard80 => 'Live free classrooms';

  @override
  String get onboard79 => '4×3 week grid';

  @override
  String get onboard78 => '2×2 class & exam mini card';

  @override
  String get onboard77 => '4×2 today\'s classes & exams';

  @override
  String get onboard76 => 'CET & level tests';

  @override
  String get onboard75 => 'Pick courses for GPA';

  @override
  String get onboard74 => '4.00 GPA scale';

  @override
  String get onboard73 => 'Swipe to switch pages';

  @override
  String get onboard72 => 'Calendar · terms & holidays';

  @override
  String get onboard71 => 'Day / week / semester';

  @override
  String get onboard70 => 'WebVPN off campus';

  @override
  String get onboard69 => 'Unified auth';

  @override
  String get onboard68 => 'Next';

  @override
  String get onboard67 => 'Get started';

  @override
  String get onboard66 => 'Done';

  @override
  String get onboard65 => 'Previous';

  @override
  String get onboard64 => 'Skip';

  @override
  String get onboard63 => 'Close';

  @override
  String onboard62(Object p0, Object p1) {
    return 'Feature tour · $p0/$p1';
  }

  @override
  String get onboard61 =>
      'The interactive tour starts by itself on first install, and you can replay it from Settings any time. This guide is under \"Settings → Feature guide\".';

  @override
  String get onboard60 => 'Revisit anytime in Settings';

  @override
  String get onboard59 =>
      'Downloads come from the CNB mirror in China first, with several GitHub mirrors as backup; the package matching your CPU is picked automatically and its SHA-256 is verified before install.';

  @override
  String get onboard58 => 'CNB mirror updates';

  @override
  String get onboard57 =>
      'Toggle Liquid Glass, follow system light/dark mode, choose from 10 course color schemes, and set your own background and avatar.';

  @override
  String get onboard56 => 'Liquid Glass and 10 course color schemes';

  @override
  String get onboard55 =>
      'Tune the interface to your taste; new versions download quickly from a mirror in China';

  @override
  String get onboard54 => 'Liquid Glass look and fast updates';

  @override
  String get onboard53 => 'Step 6 · Personalization and updates';

  @override
  String get onboard52 => 'Look & feel';

  @override
  String get onboard51 =>
      'Convert between campus URLs and WebVPN addresses, open 12 common systems directly, and call emergency numbers for both campuses. Browse and post lost & found items and see your dorm electricity in the balance card. Ask the school offices, read academic notices, search for supervisors and find job fairs.';

  @override
  String get onboard50 => 'Campus services, notices and supervisors';

  @override
  String get onboard49 =>
      'Create a share code (course names can be hidden), import several friends and find common free time on a heat map.';

  @override
  String get onboard48 => 'Friends\' free time';

  @override
  String get onboard47 =>
      'Zoomable vector maps of both campuses that can locate your classroom; a calendar with lunar dates, solar terms and holidays; free classrooms filterable by period, with the whole week of each room.';

  @override
  String get onboard46 => 'Campus maps, calendar and free classrooms';

  @override
  String get onboard45 =>
      'Maps, free classrooms, study buddies, service directory, calendar and lost & found in one place';

  @override
  String get onboard44 => 'NJUST campus toolbox';

  @override
  String get onboard43 => 'Step 5 · Handy services';

  @override
  String get onboard42 => 'Campus tools';

  @override
  String get onboard41 =>
      'Reminders 10–30 minutes before class (can be turned off per course; cancelled weeks are skipped); a heads-up at 20:00 the day before an exam, and another before it starts with your room and seat. Agenda tasks can remind you too.';

  @override
  String get onboard40 => 'Class and exam reminders';

  @override
  String get onboard39 =>
      'For Xiaomi HyperOS / MIUI, vivo OriginOS, OPPO ColorOS and HarmonyOS: shortcuts to the \"Home screen shortcuts\" permission plus manual steps.';

  @override
  String get onboard38 => 'Permission guides for Chinese ROMs';

  @override
  String get onboard37 =>
      'Today\'s classes & exams (4×2), class & exam mini card (2×2) and this week\'s schedule (4×3, switch weeks on the home screen); they follow light/dark theme.';

  @override
  String get onboard36 => '3 native home-screen widgets';

  @override
  String get onboard35 =>
      'See your next class without opening the app, with on-time reminders before classes and exams';

  @override
  String get onboard34 => 'Widgets and on-time local reminders';

  @override
  String get onboard33 => 'Step 4 · On your home screen';

  @override
  String get onboard32 => 'Home-screen reminders';

  @override
  String get onboard31 =>
      'Credits and GPA summarized per term; search and sort courses and open course details. CET and level tests are shown separately.';

  @override
  String get onboard30 => 'Per-term stats and CET';

  @override
  String get onboard29 =>
      'Every course has a checkbox: only ticked ones count toward GPA and average. General electives start unticked, and credits always cover every course.';

  @override
  String get onboard28 => 'Choose what counts';

  @override
  String get onboard27 =>
      'Letter grades convert on the 10-level scale (A 90 / B 80); Pass / Qualified / Exempt grades don\'t count toward the average, and deferred exams can be marked.';

  @override
  String get onboard26 => 'NJUST 4.00 GPA rules';

  @override
  String get onboard25 =>
      'Calculated on NJUST\'s 4.00 scale, for the courses you choose';

  @override
  String get onboard24 => 'Grade analysis and GPA';

  @override
  String get onboard23 => 'Step 3 · Academic analysis';

  @override
  String get onboard22 => 'Grades & GPA';

  @override
  String get onboard21 =>
      'Open a course to save the teacher\'s email, copy the group number or add homework deadlines. The agenda gathers tasks, exams and lab deadlines, added with a single sentence. Export the schedule as a long image or a 9:20 lock-screen wallpaper.';

  @override
  String get onboard20 => 'Course notes, homework deadlines and export';

  @override
  String get onboard19 =>
      'Add courses manually, switch between courses in the same slot, or cancel, move or add a class for a single week — handy for holiday make-up classes.';

  @override
  String get onboard18 => 'Custom courses and one-week changes';

  @override
  String get onboard17 =>
      '\"Go to date\" in the schedule\'s More menu and \"Tools → Academic calendar\" open a perpetual calendar covering 1901–2099 with lunar dates, the 24 solar terms, traditional festivals, public holidays and make-up workdays; exam days are marked. Tap any day in the semester to see its classes.';

  @override
  String get onboard16 => 'Calendar: lunar dates, solar terms and holidays';

  @override
  String get onboard15 =>
      'Tap the top-bar button to cycle day / week / semester views, long-press to pick one, and tap the title to return to today. Swipe left/right to switch pages such as Grades and Tools; on the schedule, horizontal swipes change weeks, so long-press first and then drag to switch pages. You can also swipe along the bottom bar.';

  @override
  String get onboard14 => 'Three views and swipe paging';

  @override
  String get onboard13 =>
      'Day / week / semester views with a perpetual calendar and swipe paging';

  @override
  String get onboard12 => 'Schedule, calendar and class changes';

  @override
  String get onboard11 => 'Step 2 · Core schedule';

  @override
  String get onboard10 => 'Flexible schedule';

  @override
  String get onboard9 =>
      'Export / restore a full JSON backup, export the academic .xls schedule, or export an .ics file for your system calendar.';

  @override
  String get onboard8 => 'Local backup & export';

  @override
  String get onboard7 =>
      'No separate VPN client needed. When the academic system does not answer, the app uses WebVPN by itself; Network route lets you fix one way.';

  @override
  String get onboard6 => 'WebVPN off campus';

  @override
  String get onboard5 =>
      'Sign in with unified authentication to the undergraduate academic system (bkjw) to sync schedule, grades, CET and exams automatically; your password is stored encrypted (graduate system not yet supported).';

  @override
  String get onboard4 => 'One-tap undergraduate (bkjw) sync';

  @override
  String get onboard3 =>
      'Sign in once to sync the whole semester; view it offline or off campus';

  @override
  String get onboard2 => 'Academic sync and off-campus access';

  @override
  String get onboard1 => 'Step 1 · One-tap sync';

  @override
  String get onboard0 => 'Sign-in & sync';

  @override
  String remindBlockedHint(Object p0) {
    return 'Many Chinese Android ROMs silently block the in-app \"$p0\" request. Allow \"Home screen shortcuts\" first, or add the widget from your launcher\'s widget drawer.';
  }

  @override
  String remindAddKind(Object p0) {
    return 'Add $p0';
  }

  @override
  String get remindMuteTitle => 'Mute by course';

  @override
  String remindMutedCount(Object p0) {
    return ' ($p0 muted)';
  }

  @override
  String get portal116 => 'Call';

  @override
  String get portal115 => 'Copy number';

  @override
  String get portal110 => 'No matching campus phone entries';

  @override
  String get portal106 =>
      'Search departments, ER, security, utilities, network…';

  @override
  String get portal105 => 'Copy address';

  @override
  String get portal104 => 'Favorite';

  @override
  String get portal103 => 'No matching services';

  @override
  String portal102(Object p0) {
    return 'Favorites ($p0)';
  }

  @override
  String get portal101 => 'All';

  @override
  String get portal100 =>
      'Direct campus-network addresses (turn on any time off campus)';

  @override
  String get portal99 => 'Internal systems open via webvpn.njust.edu.cn';

  @override
  String get portal98 => 'Off-campus WebVPN mode';

  @override
  String get portal97 => 'Enter a valid domain or IPv4 address';

  @override
  String get portal96 => 'Open in browser';

  @override
  String get portal95 => 'Copy link';

  @override
  String get portal94 => 'Converted URL';

  @override
  String get portal93 =>
      'Enter a campus domain or IP (e.g. bkjw.njust.edu.cn / 202.119.81.66)';

  @override
  String get portal92 => 'Campus URL ↔ WebVPN converter';

  @override
  String get portal91 => 'Campus phone directory';

  @override
  String get portal90 => 'Systems & WebVPN';

  @override
  String get portal89 => 'Service directory';

  @override
  String portal87(Object p0) {
    return 'Can\'t open it here; copied: $p0';
  }

  @override
  String portal86(Object p0) {
    return 'Couldn\'t open a system app; copied: $p0';
  }

  @override
  String portal85(Object p0, Object p1) {
    return 'Copied $p0: $p1';
  }

  @override
  String get portal82 => 'Jiangyin scheduling, exams and teaching enquiries';

  @override
  String get portal80 => 'Jiangyin teaching affairs office';

  @override
  String get portal79 =>
      'Jiangyin switchboard, duty and maintenance coordination';

  @override
  String get portal77 => 'Jiangyin duty office / logistics';

  @override
  String get portal75 => 'One-stop services at the Jiangyin Lingang campus';

  @override
  String get portal73 => 'Jiangyin campus service hall';

  @override
  String get portal72 => 'Numbers for other departments and schools';

  @override
  String get portal70 => 'Nanjing campus directory enquiries';

  @override
  String get portal69 => 'Dorm electricity subsidies and utility bills';

  @override
  String get portal67 => 'Water & power billing';

  @override
  String get portal66 =>
      'Dorm water supply, tripped circuits and facility repairs';

  @override
  String get portal64 => 'Water & power repairs';

  @override
  String get portal63 => 'Unified auth, VPN and online process help';

  @override
  String get portal61 => 'Smart NJUST service help';

  @override
  String get portal60 => 'Card replacement, access rights and top-up issues';

  @override
  String get portal58 => 'Campus card service';

  @override
  String get portal57 => 'Dorm network port faults and account issues';

  @override
  String get portal55 => 'Campus network top-up & repairs';

  @override
  String get portal54 => 'Counseling appointments and mental health support';

  @override
  String get portal52 => 'Mental health center appointments';

  @override
  String get portal51 => 'Databases, citation searches and document delivery';

  @override
  String get portal49 => 'Library information desk';

  @override
  String get portal48 =>
      'Opening hours, borrowing rights and collection matters';

  @override
  String get portal46 => 'Library service desk / office';

  @override
  String get portal45 =>
      'Course selection, transcripts, student status and exams';

  @override
  String get portal43 => 'Academic Affairs general enquiries';

  @override
  String get portal42 => 'University emergency duty and coordination';

  @override
  String get portal40 => 'University duty office';

  @override
  String get portal39 => 'Outpatient questions and referrals';

  @override
  String get portal37 => 'Campus hospital duty desk / outpatient';

  @override
  String get portal35 => 'Night emergencies and sudden injuries';

  @override
  String get portal33 => 'Campus hospital emergency room';

  @override
  String get portal31 =>
      'Public safety help, emergencies and traffic assistance';

  @override
  String get portal29 => 'Security Office 24h campus emergency';

  @override
  String get portal28 =>
      'Visiting guide, check-up notices and public medical care';

  @override
  String get portal27 => 'Campus hospital health services';

  @override
  String get portal26 => 'News and campus info for the Jiangyin Lingang campus';

  @override
  String get portal25 => 'Jiangyin campus website';

  @override
  String get portal24 => 'Comprehensive evaluation, financial aid and awards';

  @override
  String get portal23 => 'Aolan student affairs';

  @override
  String get portal22 => '@njust.edu.cn email for staff and students';

  @override
  String get portal21 => 'NJUST official email';

  @override
  String get portal20 => 'Campus Office / MATLAB / WPS activation';

  @override
  String get portal19 => 'Licensed software center';

  @override
  String get portal18 => 'Tuition, housing fees and research reimbursement';

  @override
  String get portal17 => 'Finance payment platform';

  @override
  String get portal16 => 'Plans, device logout and network account management';

  @override
  String get portal15 => 'Campus network self-service';

  @override
  String get portal14 => 'Course selection, retake and exam announcements';

  @override
  String get portal13 => 'Academic Affairs Office notices';

  @override
  String get portal12 => 'Catalog, e-resources and seat booking';

  @override
  String get portal11 => 'Library catalog search';

  @override
  String get portal10 => 'Graduate training plans, course selection and grades';

  @override
  String get portal9 => 'Graduate education system';

  @override
  String get portal8 => 'Course selection, grades, curriculum and evaluations';

  @override
  String get portal7 => 'Undergraduate academic system';

  @override
  String get portal6 => 'Leave, transcripts, lost & found and general affairs';

  @override
  String get portal5 => 'Smart NJUST service hall';

  @override
  String get portal4 =>
      'Generated an off-campus WebVPN link (no client needed)';

  @override
  String get portal3 => 'Restored the on-campus address from WebVPN';

  @override
  String get peer60 => 'Import & compare';

  @override
  String get peer59 => 'Cancel';

  @override
  String get peer58 => 'Paste from clipboard';

  @override
  String get peer57 => 'Paste a JJYY-PEER-v2:... or v1 code here';

  @override
  String get peer56 =>
      'Paste a whole share code starting with JJYY-PEER-v2: or v1:, or tap the scan icon at the top right to read a friend\'s QR code.';

  @override
  String get peer55 => 'Import a friend\'s share code';

  @override
  String peer54(Object p0) {
    return 'Copy code ($p0 chars)';
  }

  @override
  String get peer53 => 'Save QR code';

  @override
  String get peer52 =>
      'Hide course names and rooms for a simpler, easier-to-scan QR code';

  @override
  String get peer51 => 'Share only busy/free slots (minimal QR)';

  @override
  String get peer50 => 'My display name';

  @override
  String get peer48 =>
      'Uses compact JJYY-PEER-v2 encoding — scan face to face or send the image on WeChat to compare free time.';

  @override
  String get peer47 => 'Create my QR code & share code';

  @override
  String get peer46 => 'Full';

  @override
  String get peer45 => 'All free';

  @override
  String get peer44 => 'Free';

  @override
  String get peer43 => 'N';

  @override
  String get peer42 => 'Sec';

  @override
  String get peer41 =>
      'Check \"Me\" or import at least one friend\'s share code';

  @override
  String get peer40 =>
      'Suggested common free periods (tap a cell for details · tap a chip for free rooms):';

  @override
  String peer39(Object p0) {
    return 'No period in week $p0 is free for everyone (tap a cell below for details)';
  }

  @override
  String get peer38 => 'Back to this week';

  @override
  String get peer37 => 'This week';

  @override
  String peer36(Object p0) {
    return 'Week $p0';
  }

  @override
  String get peer35 => 'Import friend';

  @override
  String peer34(Object p0) {
    return '$p0 · private';
  }

  @override
  String peer33(Object p0) {
    return 'Me ($p0)';
  }

  @override
  String get peer32 => 'Import 1–6 friends\' codes';

  @override
  String peer31(Object p0) {
    return 'Compare ($p0 joined)';
  }

  @override
  String get peer30 => 'Paste a share code';

  @override
  String get peer29 => 'Scan a friend\'s QR code';

  @override
  String get peer28 => 'Create my QR code & share code';

  @override
  String get peer27 => 'Friends\' free time';

  @override
  String get peer26 => 'Find free classrooms for this period';

  @override
  String get peer25 => 'Scheduled courses';

  @override
  String get peer24 => 'Busy (details hidden by owner)';

  @override
  String get peer23 => 'Everyone is free — book a study session!';

  @override
  String peer22(Object p0, Object p1) {
    return 'Busy ($p0/$p1)';
  }

  @override
  String get peer21 => 'No one is free in this period';

  @override
  String peer20(Object p0, Object p1) {
    return 'Free ($p0/$p1)';
  }

  @override
  String peer19(Object p0, Object p1, Object p2, Object p3, Object p4) {
    return 'Week $p0 · $p1 $p2 ($p3-$p4)';
  }

  @override
  String peer18(Object p0) {
    return 'Section $p0';
  }

  @override
  String get peer17 => 'Noon section 14';

  @override
  String peer16(Object p0) {
    return 'QR decode failed: $p0';
  }

  @override
  String peer15(Object p0, Object p1) {
    return 'Imported $p0 ($p1 slots)';
  }

  @override
  String get peer14 => 'Replace';

  @override
  String get peer13 => 'Cancel';

  @override
  String peer12(Object p0) {
    return '\"$p0\" is already in the list. Replace their schedule?';
  }

  @override
  String get peer11 => 'Friend already exists';

  @override
  String get peer10 => 'Share code copied — send it to your friend to import';

  @override
  String get peer9 => 'Me';

  @override
  String peer8(Object p0) {
    return 'Classmate ($p0)';
  }

  @override
  String get peer7 =>
      'No schedule data yet. Sync or import your schedule first.';

  @override
  String get emptyRoomUnknown => 'Unknown';

  @override
  String get emptyRoom41 => 'Not queried';

  @override
  String get emptyRoom40 => 'Free';

  @override
  String get emptyRoom37 => 'Sec';

  @override
  String get emptyRoom35 => 'Partly free';

  @override
  String get emptyRoom34 => 'Free';

  @override
  String emptyRoom33(Object p0) {
    return '$p0 seats';
  }

  @override
  String get emptyRoom32 => 'Sign in';

  @override
  String get emptyRoom31 =>
      'Sign in to the academic system to query free classrooms in real time';

  @override
  String get emptyRoom30 => 'No rooms match the current filters';

  @override
  String get emptyRoom29 =>
      'Choose campus, week and weekday, then tap \"Search\"';

  @override
  String get emptyRoom28 => 'Retry';

  @override
  String emptyRoom27(Object p0, Object p1) {
    return '$p0 / $p1 rooms match';
  }

  @override
  String get emptyRoom26 => 'Free rooms only';

  @override
  String get emptyRoom25 => 'Search';

  @override
  String get emptyRoom24 => 'Filter by room (e.g. A301 / 格物)';

  @override
  String get emptyRoom23 => 'Has free periods';

  @override
  String get emptyRoom22 => 'Weekday';

  @override
  String emptyRoom21(Object p0) {
    return 'Week $p0';
  }

  @override
  String get emptyRoom20 => 'Week';

  @override
  String get emptyRoom19 => 'Tomorrow';

  @override
  String get emptyRoom18 => 'Today';

  @override
  String get emptyRoom17 => 'Now';

  @override
  String get emptyRoom16 => 'Quick';

  @override
  String get emptyRoom15 => 'All buildings';

  @override
  String get emptyRoom14 => 'Building';

  @override
  String get emptyRoom13 => 'Campus';

  @override
  String get emptyRoom12 => 'Refresh classroom list';

  @override
  String get emptyRoom11 => 'Free classrooms';

  @override
  String emptyRoom10(Object p0) {
    return 'Free classroom query failed: $p0';
  }

  @override
  String emptyRoom8(Object p0) {
    return 'Failed to load buildings for this campus: $p0';
  }

  @override
  String emptyRoom7(Object p0) {
    return 'Failed to load campuses and buildings: $p0';
  }

  @override
  String schoolCal43(Object p0) {
    return '$p0 exams';
  }

  @override
  String get schoolCal42 => 'This week';

  @override
  String schoolCal41(Object p0) {
    return 'Week $p0';
  }

  @override
  String schoolCal40(Object p0, Object p1, Object p2) {
    return '[Exam] $p0 · $p1 ($p2)';
  }

  @override
  String get schoolCal39 => 'No classes or exams this day';

  @override
  String schoolCal38(Object p0) {
    return 'Calendar note: $p0';
  }

  @override
  String schoolCal37(Object p0) {
    return 'Lunar $p0';
  }

  @override
  String schoolCal36(Object p0, Object p1) {
    return '$p0 classes · $p1 exams';
  }

  @override
  String get schoolCal34 => 'Today';

  @override
  String get schoolCal33 => 'Work';

  @override
  String get schoolCal32 => 'Off';

  @override
  String get schoolCal31 => 'Exam';

  @override
  String get schoolCal30 => 'Classes';

  @override
  String get schoolCal29 => 'Wk';

  @override
  String get schoolCal28 => 'Next month';

  @override
  String schoolCal27(Object p0, Object p1) {
    return '$p1/$p0';
  }

  @override
  String get schoolCal26 => 'Previous month';

  @override
  String get schoolCal25 => 'Semester weeks';

  @override
  String get schoolCal24 => 'Month';

  @override
  String get schoolCal23 => 'Switch academic calendar term';

  @override
  String schoolCal22(Object p0) {
    return '$p0 weeks left';
  }

  @override
  String schoolCal21(Object p0, Object p1) {
    return 'Semester progress $p0 / $p1 weeks';
  }

  @override
  String schoolCal20(Object p0, Object p1, Object p2) {
    return 'Today $p0 $p1 · first Monday of term $p2';
  }

  @override
  String get schoolCal19 => 'Synced';

  @override
  String schoolCal18(Object p0, Object p1) {
    return '$p0 · week $p1';
  }

  @override
  String get schoolCal17 => 'Sync academic calendar';

  @override
  String get schoolCal16 => 'Back to today';

  @override
  String get schoolCal15 => 'Academic calendar';

  @override
  String get schoolCal14 => 'Current term';

  @override
  String get schoolCal13 => 'Sign in';

  @override
  String get schoolCal12 =>
      'Sign in with unified authentication first to sync the academic calendar';

  @override
  String schoolCal11(Object p0) {
    return 'Calendar sync failed: $p0';
  }

  @override
  String get schoolCal10 => 'Sign in';

  @override
  String schoolCal9(Object p0) {
    return 'Teaching weeks refreshed ($p0 weeks)';
  }

  @override
  String get schoolCal8 => 'Apply start date';

  @override
  String get portalCampusAll => 'All';

  @override
  String get portalNanjing => 'Nanjing campus';

  @override
  String get portalJiangyin => 'Jiangyin campus';

  @override
  String get portalBadge24h => '24h emergency';

  @override
  String get portalBadgeEr => 'ER';

  @override
  String get portalBadgeJiangyin => 'Jiangyin';

  @override
  String get portalCatAcademic => 'Academics';

  @override
  String get portalCatLife => 'Life & finance';

  @override
  String get portalCatResearch => 'Library & research';

  @override
  String get portalLinkLabel => 'link';

  @override
  String get peerClassmate => 'Classmate';

  @override
  String peerCompareCode(Object p0) {
    return '$p0 · JJYY compare code';
  }

  @override
  String get peerQrOverflowHint =>
      'Too much course data for one QR code. Turn on “Share only busy/free slots” below or tap “Copy code”.';

  @override
  String emptyRoomNameWithSeats(Object p0, Object p1) {
    return '$p0 ($p1 seats)';
  }

  @override
  String schoolCalSynced(Object p0, Object p1) {
    return 'Synced the $p0 calendar (term starts Monday $p1)';
  }

  @override
  String schoolCalDayInSemester(Object p0, Object p1, Object p2) {
    return '$p0 $p1 · week $p2';
  }

  @override
  String schoolCalDayOutside(Object p0, Object p1) {
    return '$p0 $p1 · outside this term';
  }

  @override
  String get campusMap31 => 'Zoom in';

  @override
  String get campusMap30 => 'Reset';

  @override
  String get campusMap29 => 'Zoom out';

  @override
  String get campusMap28 => 'Large labels';

  @override
  String get campusMap27 => 'Normal labels';

  @override
  String get campusMap26 => 'Free classrooms';

  @override
  String get campusMap25 => 'Center and zoom';

  @override
  String campusMap24(Object p0) {
    return 'Your classes here this term: $p0';
  }

  @override
  String get campusMap23 => 'Close details';

  @override
  String campusMap22(Object p0) {
    return 'Nicknames: $p0';
  }

  @override
  String campusMap21(Object p0) {
    return 'Also known as: $p0';
  }

  @override
  String campusMap20(Object p0) {
    return 'No building or landmark matches \"$p0\"';
  }

  @override
  String get campusMap19 => 'Loading campus vector map…';

  @override
  String campusMap18(Object p0) {
    return '$p0 · pinch or double-tap to zoom';
  }

  @override
  String campusMap17(Object p0) {
    return 'My classrooms ($p0)';
  }

  @override
  String get campusMap16 => 'All';

  @override
  String get campusMap15 =>
      'Search buildings, nicknames, canteens, gates (e.g. 四工, library, 格物)';

  @override
  String get campusMap14 => 'Jiangyin campus';

  @override
  String get campusMap13 => 'Nanjing campus';

  @override
  String get campusMap12 => 'Reset view';

  @override
  String get campusMap11 => 'Save original to gallery';

  @override
  String get campusMap10 => 'Export high-res vector PNG';

  @override
  String get campusMap9 => 'Switch to vector GIS map';

  @override
  String get campusMap8 => 'View official guide map';

  @override
  String get campusMap7 => 'Campus map';

  @override
  String campusMap6(Object p0) {
    return 'Failed to save map: $p0';
  }

  @override
  String get campusMap5 => 'Couldn\'t encode a high-res PNG';

  @override
  String get campusMap4 => 'The vector canvas hasn\'t finished rendering';

  @override
  String get campusMap3 => 'Jiangyin Lingang campus · official guide map';

  @override
  String get campusMap2 => 'Jiangyin campus';

  @override
  String get campusMap1 => 'Xiaolingwei campus · official 2023 guide map';

  @override
  String get campusMap0 => 'Nanjing campus';

  @override
  String lostFound27(Object p0) {
    return 'Copy contact ($p0)';
  }

  @override
  String get lostFound26 => 'Contact info copied to clipboard';

  @override
  String get lostFound25 => 'Contact';

  @override
  String get lostFound24 => 'Contact person';

  @override
  String get lostFound23 => 'Card / student no.';

  @override
  String get lostFound22 => 'Name on ID';

  @override
  String get lostFound21 => 'Where found / lost';

  @override
  String get lostFound20 => 'Pickup location';

  @override
  String get lostFound19 => 'Description';

  @override
  String lostFound18(Object p0) {
    return 'Posted: $p0';
  }

  @override
  String get lostFound17 => 'Close';

  @override
  String get lostFound16 => 'Save to gallery';

  @override
  String lostFound15(Object p0, Object p1) {
    return '$p0 $p1 posts · data from Smart NJUST lost & found';
  }

  @override
  String lostFound14(Object p0, Object p1) {
    return 'Load more ($p0 / $p1 shown)';
  }

  @override
  String lostFound13(Object p0) {
    return 'No matching $p0 posts';
  }

  @override
  String get lostFound12 => 'Open official page';

  @override
  String get lostFound11 => 'Retry';

  @override
  String get lostFound10 => 'Sign in with unified authentication';

  @override
  String get lostFound9 =>
      'Sign in with unified authentication to view Smart NJUST lost & found';

  @override
  String get lostFound8 => 'Search';

  @override
  String get lostFound7 =>
      'Search keywords (e.g. campus card / earphones / cup)';

  @override
  String get lostFound6 => 'Lost items';

  @override
  String get lostFound5 => 'Found items';

  @override
  String get lostFound4 => 'Refresh';

  @override
  String get lostFound3 => 'Post on the web / view original site';

  @override
  String get lostFound2 => 'Lost & found';

  @override
  String lostFound1(Object p0) {
    return 'Failed to load lost & found: $p0';
  }

  @override
  String lostFound0(Object p0) {
    return 'Failed to fetch lost & found: $p0';
  }

  @override
  String get library25 => 'Save';

  @override
  String get library24 => 'Cancel';

  @override
  String get library23 => 'Due date';

  @override
  String get library22 => 'Location / note (optional)';

  @override
  String get library21 => 'Title';

  @override
  String get library20 => 'Add a loan manually';

  @override
  String get library19 => 'Returned / remove';

  @override
  String get library17 =>
      'No tracked loans yet. Tap \"Sync my library\" at the top or \"Add a due book\" at the bottom right.';

  @override
  String get library16 => 'Renew on the web';

  @override
  String get library15 => 'Sync my library';

  @override
  String get library14 =>
      'Due-date reminders (automatically 3 days and 1 day before, at 9:00)';

  @override
  String get library13 => 'View holdings';

  @override
  String library12(Object p0) {
    return 'Call no. $p0';
  }

  @override
  String get library11 => 'Search';

  @override
  String get library10 => 'Search the catalog (title / keyword)';

  @override
  String get library9 => 'Loans & due dates';

  @override
  String library8(Object p0) {
    return 'Loans & due dates ($p0)';
  }

  @override
  String get library7 => 'Catalog search';

  @override
  String get library6 => 'Add a due book';

  @override
  String get library5 => 'Open the library website';

  @override
  String get library4 => 'NJUST Library OPAC';

  @override
  String library3(Object p0) {
    return 'Synced $p0 borrowed books; reminders scheduled 3 days and 1 day before due';
  }

  @override
  String library2(Object p0) {
    return 'Search failed: $p0';
  }

  @override
  String get library1 =>
      'No matching titles (connect on campus or turn on WebVPN to search the full catalog)';

  @override
  String get library0 => 'Enter a title, author or keyword';

  @override
  String get semReport23 =>
      'Nanjing University of Science and Technology · NJUST';

  @override
  String semReport22(Object p0) {
    return 'Nanjing University of Science and Technology · $p0';
  }

  @override
  String semReport21(Object p0, Object p1) {
    return '$p0 ×$p1';
  }

  @override
  String get semReport19 => 'Courses and results';

  @override
  String semReport18(Object p0, Object p1) {
    return '$p0 ($p1×)';
  }

  @override
  String get semReport17 => 'No classroom stats this semester';

  @override
  String get semReport16 => 'Most visited buildings';

  @override
  String semReport15(Object p0) {
    return '$p0 sessions this semester';
  }

  @override
  String get semReport14 => 'Busiest day';

  @override
  String get semReport13 => 'No evening classes';

  @override
  String semReport12(Object p0) {
    return 'Home after section $p0';
  }

  @override
  String get semReport11 => 'Latest finish';

  @override
  String get semReport10 => 'Classes starting on the dot at 08:00';

  @override
  String semReport9(Object p0) {
    return '$p0';
  }

  @override
  String get semReport8 => '8 a.m. starts';

  @override
  String semReport7(Object p0, Object p1) {
    return '$p0 courses · $p1 hours';
  }

  @override
  String semReport6(Object p0) {
    return '$p0';
  }

  @override
  String get semReport5 => 'Total classes attended';

  @override
  String get semReport4 => 'This semester,\nthe time you spent in class';

  @override
  String get semReport3 => 'JJYY Schedule · Semester footprint';

  @override
  String get semReport2 => 'Save a high-res 9:16 image';

  @override
  String get semReport1 => 'Switch gradient theme';

  @override
  String get semReport0 => 'Semester recap poster';

  @override
  String teacherQ22(Object p0) {
    return '$p0';
  }

  @override
  String get teacherQ21 => 'Section';

  @override
  String get teacherQ20 => 'Add to local audit schedule';

  @override
  String teacherQ19(
    Object p0,
    Object p1,
    Object p2,
    Object p3,
    Object p4,
    Object p5,
  ) {
    return '$p0 sections $p1-$p2$p3$p4$p5';
  }

  @override
  String teacherQ18(Object p0, Object p1) {
    return '$p0 classes found ($p1)';
  }

  @override
  String get teacherQ17 =>
      'Check instructors\' teaching patterns and university-wide class times before course selection, and add classes to a custom audit schedule in one tap.';

  @override
  String get teacherQ16 => 'Search';

  @override
  String get teacherQ15 => 'Switch to week view';

  @override
  String get teacherQ14 => 'Switch to list view';

  @override
  String get teacherQ13 => 'Teacher / university timetable search';

  @override
  String teacherQ12(Object p0) {
    return 'Added \"$p0\" to your local audit schedule';
  }

  @override
  String teacherQ10(Object p0) {
    return 'Query failed: $p0';
  }

  @override
  String teacherQ9(Object p0) {
    return 'Academic session not signed in or expired: $p0';
  }

  @override
  String get teacherQ8 =>
      'No matching classes. Check the keyword or make sure you\'re signed in to the academic system.';

  @override
  String get teacherQ7 => 'Enter a keyword first';

  @override
  String get teacherQModeTeacher => 'By teacher';

  @override
  String get teacherQModeCourse => 'By course';

  @override
  String get teacherQHintTeacher => 'Teacher name, e.g. Zhang Wei';

  @override
  String get teacherQHintCourse => 'Course name, e.g. Operating Systems';

  @override
  String get teacherQDemo =>
      'Timetable lookup is unavailable in demo mode. Exit demo and sign in to the academic system to use it.';

  @override
  String teacherQNoTeacher(Object p0) {
    return 'No teacher named \"$p0\" was found in the academic system';
  }

  @override
  String teacherQPickTeacher(Object p0) {
    return '$p0 matching teachers found. Pick one:';
  }

  @override
  String libraryDueDate(Object p0) {
    return 'Due: $p0';
  }

  @override
  String libraryRenewed(Object p0) {
    return ' · renewed $p0×';
  }

  @override
  String semReportGpaSemester(Object p0) {
    return 'This term GPA $p0';
  }

  @override
  String semReportGpaCumulative(Object p0) {
    return 'Cumulative GPA $p0';
  }

  @override
  String get teacherQAuditNoteTeacher => 'Audit via university teacher search';

  @override
  String get teacherQAuditNoteCourse => 'Audit via university course search';

  @override
  String get courseDetailSheet69 => 'Add';

  @override
  String get courseDetailSheet68 => 'Cancel';

  @override
  String get courseDetailSheet67 => 'Pick date';

  @override
  String get courseDetailSheet66 => 'Change date';

  @override
  String get courseDetailSheet65 => 'Due date: not set';

  @override
  String courseDetailSheet64(Object p0) {
    return 'Due date: $p0';
  }

  @override
  String get courseDetailSheet63 => 'e.g. Chapter 3 exercises / Lab 2 report';

  @override
  String get courseDetailSheet62 => 'Task';

  @override
  String courseDetailSheet61(Object p0) {
    return 'Add homework / deadline: $p0';
  }

  @override
  String get courseDetailSheet60 => 'Save';

  @override
  String get courseDetailSheet59 => 'Cancel';

  @override
  String get courseDetailSheet58 =>
      'e.g. 30% coursework + 70% final; lab reports on paper';

  @override
  String get courseDetailSheet57 => 'Class requirements / grading notes';

  @override
  String get courseDetailSheet56 => 'e.g. teacher@njust.edu.cn';

  @override
  String get courseDetailSheet55 => 'Teacher email / office';

  @override
  String get courseDetailSheet54 => 'Optional, for one-tap copy';

  @override
  String get courseDetailSheet53 => 'Course QQ / WeChat group';

  @override
  String courseDetailSheet52(Object p0) {
    return 'Course note: $p0';
  }

  @override
  String get courseDetailSheet51 => 'Manual change';

  @override
  String get courseDetailSheet50 => 'Confirm';

  @override
  String get courseDetailSheet49 => 'Cancel';

  @override
  String get courseDetailSheet48 => 'New room (optional)';

  @override
  String courseDetailSheet47(Object p0) {
    return 'Section $p0';
  }

  @override
  String get courseDetailSheet46 => 'Noon (section 14)';

  @override
  String get courseDetailSheet45 => 'End section';

  @override
  String get courseDetailSheet44 => 'Noon (section 14)';

  @override
  String courseDetailSheet43(Object p0) {
    return 'Section $p0';
  }

  @override
  String get courseDetailSheet42 => 'Start section';

  @override
  String get courseDetailSheet34 => 'Weekday';

  @override
  String courseDetailSheet33(Object p0) {
    return 'Week $p0';
  }

  @override
  String get courseDetailSheet32 => 'Target week';

  @override
  String courseDetailSheet31(Object p0) {
    return 'Move the class in week $p0 to:';
  }

  @override
  String courseDetailSheet30(Object p0) {
    return 'Reschedule: $p0';
  }

  @override
  String get courseDetailSheet29 => 'Add homework / deadline';

  @override
  String courseDetailSheet28(Object p0) {
    return 'Due $p0';
  }

  @override
  String courseDetailSheet27(Object p0) {
    return 'Teacher contact: $p0';
  }

  @override
  String get courseDetailSheet26 => 'Copy';

  @override
  String courseDetailSheet25(Object p0) {
    return 'Course group number copied: $p0';
  }

  @override
  String courseDetailSheet24(Object p0) {
    return 'Course group: $p0';
  }

  @override
  String get courseDetailSheet23 => 'Edit note';

  @override
  String get courseDetailSheet22 => 'Add note';

  @override
  String get courseDetailSheet21 => 'Class notes & homework deadlines';

  @override
  String get courseDetailSheet20 => 'Edit';

  @override
  String get courseDetailSheet19 => 'Move this week';

  @override
  String get courseDetailSheet18 => 'Cancel this week';

  @override
  String courseDetailSheet17(Object p0) {
    return 'Cancelled in week $p0';
  }

  @override
  String get courseDetailSheet16 => 'Default';

  @override
  String get courseDetailSheet15 => 'Card color';

  @override
  String courseDetailSheet14(Object p0) {
    return 'Note: $p0';
  }

  @override
  String courseDetailSheet13(Object p0) {
    return 'Group: $p0';
  }

  @override
  String courseDetailSheet12(Object p0) {
    return 'Credits: $p0';
  }

  @override
  String courseDetailSheet11(Object p0) {
    return 'Course code: $p0';
  }

  @override
  String courseDetailSheet10(Object p0) {
    return 'Teacher: $p0';
  }

  @override
  String courseDetailSheet9(Object p0) {
    return 'Room: $p0';
  }

  @override
  String courseDetailSheet8(Object p0) {
    return 'Weeks: $p0';
  }

  @override
  String courseDetailSheet7(Object p0, Object p1, Object p2) {
    return '$p0 $p1 ($p2 Beijing time)';
  }

  @override
  String get interactiveFeatureTour35 => 'Skip tour';

  @override
  String interactiveFeatureTour34(Object p0, Object p1) {
    return 'Guided tour $p0/$p1';
  }

  @override
  String get interactiveFeatureTour33 => 'Skip this step';

  @override
  String get interactiveFeatureTour32 => 'Next';

  @override
  String get interactiveFeatureTour31 => 'Finish tour';

  @override
  String get interactiveFeatureTour30 =>
      'Keep tapping to explore, or tap Next on the right';

  @override
  String get interactiveFeatureTour29 =>
      'Take a look — coming back finishes the tour →';

  @override
  String get interactiveFeatureTour28 =>
      'Inside you can add 3 home-screen widgets and set class / exam reminders; further down Settings you can turn on Liquid Glass or replay this tour any time.';

  @override
  String get interactiveFeatureTour27 => 'Widgets & class reminders';

  @override
  String get interactiveFeatureTour26 => 'Tap the highlighted \"Settings\" →';

  @override
  String get interactiveFeatureTour25 =>
      'Tap \"Settings\" at the bottom to set up widgets, class reminders, Liquid Glass, colors, wallpaper and updates.';

  @override
  String get interactiveFeatureTour24 => 'Open Settings';

  @override
  String get interactiveFeatureTour23 => 'Open \"Campus map\" →';

  @override
  String get interactiveFeatureTour22 =>
      'Maps, calendar, free classrooms, course evaluation, library and more are all on this page, and the search box at the top finds them by name. Hold a card to move it. Open \"Campus map\" to try one; when you come back, the tour moves on.';

  @override
  String get interactiveFeatureTour21 => 'Try the campus tools';

  @override
  String get interactiveFeatureTour20 => 'Tap the highlighted \"Tools\" →';

  @override
  String get interactiveFeatureTour19 =>
      'Tap \"Tools\" at the bottom for exams, free classrooms, campus maps, the calendar, lost & found, friends\' free time and the service directory.';

  @override
  String get interactiveFeatureTour18 => 'Open the NJUST campus toolbox';

  @override
  String get interactiveFeatureTour14 => 'Open the highlighted exam card →';

  @override
  String get interactiveFeatureTour13 =>
      'The top of Tools shows your next exam with its countdown, time, room and seat. Open it to see them all. \"Add exam\" inside lets you add quizzes or level tests; they get pre-exam reminders too and show up on the calendar.';

  @override
  String get interactiveFeatureTour12 => 'Check exam countdowns';

  @override
  String get interactiveFeatureTour11 => 'Tap a filter button →';

  @override
  String get interactiveFeatureTour10 =>
      'The highlighted buttons filter by semester. Semesters start collapsed: tap a title to open one. The checkbox before each course decides whether it counts toward GPA and average.';

  @override
  String get interactiveFeatureTour9 => 'Grades by semester';

  @override
  String get interactiveFeatureTour8 => 'Tap the highlighted \"Grades\" →';

  @override
  String get interactiveFeatureTour7 =>
      'Tap \"Grades\" at the bottom. Later you can also swipe left/right to switch pages; on the schedule, horizontal swipes change weeks, so long-press first and then drag to switch pages.';

  @override
  String get interactiveFeatureTour6 => 'Open grades & GPA';

  @override
  String get interactiveFeatureTour5 => 'Open the menu →';

  @override
  String get interactiveFeatureTour4 =>
      'The More menu at the top right has go to date, custom courses, single-week cancel / move / add, full-screen schedule, academic sync, and schedule image and lock-screen wallpaper export.';

  @override
  String get interactiveFeatureTour3 =>
      'Class changes, full screen and wallpaper';

  @override
  String get interactiveFeatureTour2 =>
      'Tap a few times to see the views change →';

  @override
  String get interactiveFeatureTour1 =>
      'Tap the highlighted button to cycle day / week / semester views, or long-press to pick one. \"Go to date\" in the More menu at the top right opens a perpetual calendar with lunar dates, solar terms, holidays and exam marks — tap any day in the semester to jump to its schedule.';

  @override
  String get interactiveFeatureTour0 => 'Switch day / week / semester view';

  @override
  String get webdavBackupCard25 => 'Delete remote file';

  @override
  String get webdavBackupCard24 => 'Restore from this backup';

  @override
  String get webdavBackupCard23 => 'Cloud backups (tap to restore)';

  @override
  String get webdavBackupCard22 => 'Upload backup';

  @override
  String get webdavBackupCard21 => 'Test & refresh list';

  @override
  String get webdavBackupCard20 =>
      'App password (encrypted with Android Keystore)';

  @override
  String get webdavBackupCard19 => 'Remote folder';

  @override
  String get webdavBackupCard18 => 'Account / email';

  @override
  String get webdavBackupCard17 => 'WebDAV server URL';

  @override
  String get webdavBackupCard16 =>
      'Jianguoyun requires an app password generated under security settings';

  @override
  String get webdavBackupCard15 => 'Fill in Jianguoyun preset';

  @override
  String get webdavBackupCard14 =>
      'Keep your schedule, notes and changes when you switch phones';

  @override
  String webdavBackupCard13(Object p0, Object p1) {
    return 'Configured $p0 · folder $p1';
  }

  @override
  String get webdavBackupCard12 =>
      'WebDAV cloud backup (Jianguoyun / Nextcloud)';

  @override
  String webdavBackupCard11(Object p0) {
    return 'Deleted cloud backup $p0';
  }

  @override
  String webdavBackupCard10(Object p0) {
    return 'Restored from cloud: $p0';
  }

  @override
  String webdavBackupCard9(Object p0) {
    return 'Downloading and restoring $p0...';
  }

  @override
  String get webdavBackupCard8 => 'Restore';

  @override
  String get webdavBackupCard7 => 'Cancel';

  @override
  String webdavBackupCard6(Object p0) {
    return 'The cloud file $p0 will overwrite your local schedule, grades, exams, settings and notes. Continue?';
  }

  @override
  String get webdavBackupCard5 => 'Restore from cloud backup?';

  @override
  String webdavBackupCard4(Object p0) {
    return 'Cloud backup done: $p0';
  }

  @override
  String get webdavBackupCard3 =>
      'Packing and uploading the backup to WebDAV...';

  @override
  String webdavBackupCard2(Object p0) {
    return 'Connected — $p0 .jjyybackup backups in the cloud';
  }

  @override
  String get webdavBackupCard1 => 'Connecting to the WebDAV server...';

  @override
  String get webdavBackupCard0 =>
      'Fill in the WebDAV URL, account and app password first';

  @override
  String get appAboutDialog24 => 'Open in browser';

  @override
  String get appAboutDialog23 => 'Copy URL';

  @override
  String get appAboutDialog22 => 'Close';

  @override
  String get appAboutDialog21 => 'GitHub repository URL';

  @override
  String get appAboutDialog20 => 'GitHub repository URL';

  @override
  String get appAboutDialog19 => 'GitHub open-source repository';

  @override
  String get appAboutDialog18 => 'CNB repository URL';

  @override
  String get appAboutDialog17 => 'CNB repository URL';

  @override
  String get appAboutDialog16 => 'CNB repository (China)';

  @override
  String get appAboutDialog15 => 'Code & releases';

  @override
  String get appAboutDialog14 => 'email';

  @override
  String get appAboutDialog13 => 'Send email';

  @override
  String get appAboutDialog12 => 'email';

  @override
  String get appAboutDialog11 => 'Copy email';

  @override
  String get appAboutDialog10 => 'Email';

  @override
  String get appAboutDialog9 => 'Affiliation';

  @override
  String get appAboutDialog8 => 'Developer';

  @override
  String get appAboutDialog7 => 'Developer';

  @override
  String get appAboutDialog6 => 'NJUST schedule and campus study assistant';

  @override
  String get appAboutDialog5 => 'JJYY Schedule';

  @override
  String appAboutDialog4(Object p0, Object p1) {
    return 'Copied $p0: $p1';
  }

  @override
  String get appAboutDialog3 => 'Nanjing University of Science and Technology';

  @override
  String get appAboutDialog2 => 'School of Computer Science and Engineering';

  @override
  String get appAboutDialog0 => 'About';

  @override
  String get perpetualCalendarSheet22 => 'View that day\'s schedule';

  @override
  String get perpetualCalendarSheet21 => 'Today';

  @override
  String perpetualCalendarSheet20(Object p0) {
    return 'Lunar $p0';
  }

  @override
  String get perpetualCalendarSheet18 => 'Next month';

  @override
  String perpetualCalendarSheet17(Object p0, Object p1) {
    return '$p1/$p0';
  }

  @override
  String get perpetualCalendarSheet16 => 'Previous month';

  @override
  String perpetualCalendarSheet15(Object p0) {
    return '$p0 exams';
  }

  @override
  String perpetualCalendarSheet14(Object p0) {
    return 'Solar term · $p0';
  }

  @override
  String perpetualCalendarSheet13(Object p0) {
    return '$p0 make-up workday';
  }

  @override
  String perpetualCalendarSheet12(Object p0) {
    return '$p0 holiday';
  }

  @override
  String get perpetualCalendarSheet11 => 'Go';

  @override
  String get perpetualCalendarSheet10 => 'Cancel';

  @override
  String get perpetualCalendarSheet9 => 'Month';

  @override
  String get perpetualCalendarSheet8 => 'Year';

  @override
  String get perpetualCalendarSheet7 => 'Jump to month';

  @override
  String get updateDialog16 => 'Go to download';

  @override
  String get updateDialog15 => 'Update now';

  @override
  String get updateDialog14 => 'Retry download';

  @override
  String get updateDialog13 => 'Install now';

  @override
  String get updateDialog12 => 'Allow install';

  @override
  String get updateDialog11 => 'Open in browser';

  @override
  String get updateDialog10 => 'Later';

  @override
  String get updateDialog9 => 'Skip this version';

  @override
  String get updateDialog8 => 'Cancel download';

  @override
  String get updateDialog7 =>
      'The package has downloaded and the system installer is opening. If it doesn\'t appear, tap \"Install now\".';

  @override
  String get updateDialog6 =>
      'The package is ready. Tap \"Allow install\" below, turn on \"Allow from this source\", come back and tap \"Install now\".';

  @override
  String updateDialog5(Object p0) {
    return 'Downloading $p0...';
  }

  @override
  String updateDialog4(Object p0, Object p1, Object p2) {
    return 'Downloading $p0 / $p1 ($p2%)';
  }

  @override
  String get updateDialog3 => 'Bug fixes and experience improvements.';

  @override
  String get updateDialog2 => 'New version available';

  @override
  String updateDialog1(Object p0) {
    return 'Failed to launch the installer: $p0';
  }

  @override
  String get updateDialog0 => 'Unknown size';

  @override
  String perpetualDayInSemester(Object p0, Object p1, Object p2) {
    return '$p0 $p1 · week $p2';
  }

  @override
  String perpetualDayOutside(Object p0, Object p1) {
    return '$p0 $p1 · outside this term';
  }

  @override
  String creditCoursesPassed(Object p0) {
    return '$p0 passed';
  }

  @override
  String creditCoursesPassedInProgress(Object p0, Object p1) {
    return '$p0 passed · $p1 in progress';
  }

  @override
  String schedulePoster21(Object p0) {
    return '$p0 slots in total';
  }

  @override
  String get schedulePoster20 =>
      'JJYY Schedule · Nanjing University of Science and Technology';

  @override
  String schedulePoster19(Object p0) {
    return '$p0';
  }

  @override
  String schedulePoster18(Object p0, Object p1) {
    return 'Week $p0 schedule$p1';
  }

  @override
  String get schedulePoster10 => 'Dark wallpaper';

  @override
  String get schedulePoster9 => 'Show weekends';

  @override
  String get schedulePoster8 => 'Show rooms';

  @override
  String get schedulePoster7 => 'Save to gallery';

  @override
  String get schedulePoster6 => 'Exporting...';

  @override
  String get schedulePoster5 => 'Export schedule image / wallpaper';

  @override
  String schedulePoster4(Object p0) {
    return 'Image export failed: $p0';
  }

  @override
  String get schedulePoster3 => 'Failed to generate PNG image data';

  @override
  String get schedulePoster2 => 'Couldn\'t capture the schedule canvas';

  @override
  String get feedback13 => 'Send feedback';

  @override
  String get feedback12 => 'Sending...';

  @override
  String get feedback11 => 'Copy text';

  @override
  String get feedback10 => 'Feedback copied to clipboard';

  @override
  String get feedback9 => 'Copy';

  @override
  String get feedback8 => 'Repository URL copied to clipboard';

  @override
  String get feedback7 => 'Copy repository URL';

  @override
  String get feedback6 => 'Open-source repository (CNB)';

  @override
  String feedback5(Object p0) {
    return 'The version ($p0) and device platform are attached automatically. No account passwords or personal data are uploaded';
  }

  @override
  String get feedback4 => 'QQ / WeChat / email so the developer can reply';

  @override
  String get feedback3 => 'Contact (optional)';

  @override
  String get feedback2 =>
      'Describe the problem or feature idea (at least 4 characters)';

  @override
  String get feedback1 =>
      'Your feedback goes straight to the developer. Thanks for helping improve JJYY Schedule';

  @override
  String get feedback0 => 'Feedback';

  @override
  String get examEditor13 => 'Save';

  @override
  String get examEditor11 => 'Cancel';

  @override
  String get examEditor10 => 'Note';

  @override
  String examEditor9(Object p0) {
    return 'End $p0';
  }

  @override
  String examEditor8(Object p0) {
    return 'Start $p0';
  }

  @override
  String get examEditor7 => 'Exam date';

  @override
  String get examEditor6 => 'Exam type';

  @override
  String get examEditor5 => 'Seat no.';

  @override
  String get examEditor4 => 'Room / location';

  @override
  String get examEditor3 => 'Subject *';

  @override
  String get examEditor2 => 'Edit exam';

  @override
  String get examEditor1 => 'Add custom exam';

  @override
  String scheduleGrid11(Object p0) {
    return '[Exam] $p0';
  }

  @override
  String scheduleGrid10(Object p0) {
    return '[Not this week] $p0';
  }

  @override
  String scheduleCourseSemantics(
    Object weekday,
    Object start,
    Object end,
    Object name,
  ) {
    return '$weekday, periods $start–$end: $name';
  }

  @override
  String scheduleCourseSemanticsRoom(Object room) {
    return ', room $room';
  }

  @override
  String scheduleCourseSemanticsMore(Object count) {
    return ', plus $count overlapping';
  }

  @override
  String get scheduleCourseSemanticsInactive => ' (not this week)';

  @override
  String scheduleExamSemantics(Object name, Object time) {
    return 'Exam: $name, $time';
  }

  @override
  String get scheduleTitleTodayHint => 'Tap to go back to today';

  @override
  String scheduleGrid9(Object p0) {
    return '$p0';
  }

  @override
  String scheduleGrid8(Object p0) {
    return '$p0';
  }

  @override
  String get scheduleGrid7 => 'Term';

  @override
  String get campusBalance13 => 'No data';

  @override
  String get campusBalance12 => 'Loading…';

  @override
  String get campusBalance11 => 'Sign in again';

  @override
  String campusBalance10(Object p0) {
    return 'Refresh failed: $p0';
  }

  @override
  String get campusBalance9 => 'Session expired, please sign in again';

  @override
  String get campusBalance8 => 'Sign in again';

  @override
  String get campusBalance7 => 'Refresh balance';

  @override
  String get campusBalance6 => 'Campus network balance';

  @override
  String get campusBalance5 => 'Campus card balance';

  @override
  String get campusBalance4 => 'Sign in to view';

  @override
  String get campusBalance3 => 'Network error — tap to retry';

  @override
  String get campusBalance2 => 'Session expired — sign in again to view';

  @override
  String get academicUpdates10 => 'M/d HH:mm';

  @override
  String get academicUpdates9 => 'View grades';

  @override
  String get academicUpdates8 => 'View exams';

  @override
  String get academicUpdates7 => 'View exams';

  @override
  String get academicUpdates6 => 'Got it';

  @override
  String academicUpdates5(Object p0) {
    return '$p0 more schedule changes — see Schedule \"More → Schedule & academic change log\".';
  }

  @override
  String academicUpdates4(Object p0) {
    return '$p0 more';
  }

  @override
  String academicUpdates3(Object p0) {
    return '$p0 new exams';
  }

  @override
  String academicUpdates2(Object p0) {
    return '$p0 more';
  }

  @override
  String academicUpdates1(Object p0) {
    return '$p0 new grades';
  }

  @override
  String get academicUpdates0 => 'New academic updates';

  @override
  String get syncDiff12 => 'New exams';

  @override
  String syncDiff11(Object p0, Object p1) {
    return '$p0 ($p1 credits)';
  }

  @override
  String get syncDiff10 => 'New grades';

  @override
  String syncDiff9(Object p0) {
    return 'Term $p0';
  }

  @override
  String get syncDiff8 => 'Manual sync';

  @override
  String get syncDiff7 => 'Background sync';

  @override
  String get syncDiff6 =>
      'When the next sync finds added or removed classes, room or week changes, or new grades, they\'ll be summarized here.';

  @override
  String get syncDiff5 => 'No schedule or grade changes yet';

  @override
  String get syncDiff4 => 'Clear';

  @override
  String syncDiff3(Object p0) {
    return 'Keeping the latest $p0 change records';
  }

  @override
  String get syncDiff2 =>
      'Each sync compares added, removed, room-changed and week-changed classes';

  @override
  String get syncDiff1 => 'Schedule & academic change log';

  @override
  String get syncDiff0 => 'Academic updates detected';

  @override
  String examDetail5(Object p0) {
    return 'Note: $p0';
  }

  @override
  String examDetail4(Object p0) {
    return 'Course code: $p0';
  }

  @override
  String examDetail3(Object p0) {
    return 'Campus: $p0';
  }

  @override
  String examDetail2(Object p0) {
    return 'Seat: $p0';
  }

  @override
  String examDetail1(Object p0) {
    return 'Room: $p0';
  }

  @override
  String examDetail0(Object p0) {
    return 'Time: $p0';
  }

  @override
  String get whatsNew1 => 'Got it';

  @override
  String whatsNew0(Object p0) {
    return 'Updated to v$p0';
  }

  @override
  String vectorMap0(Object p0, Object p1) {
    return '$p0 · $p1 classes';
  }

  @override
  String get dayCell2 => 'Exam';

  @override
  String get dayCell1 => 'Work';

  @override
  String get dayCell0 => 'Off';

  @override
  String weekSelector1(Object p0) {
    return 'Wk $p0';
  }

  @override
  String weekSelector0(Object p0) {
    return 'Wk $p0 · now';
  }

  @override
  String get posterModeShareCard => 'Share card';

  @override
  String get posterModeWallpaper => 'Lock-screen wallpaper (9:20)';

  @override
  String gridExamSeat(Object p0) {
    return 'seat $p0';
  }

  @override
  String get scoreFilterAll => 'All';

  @override
  String get scoreFilterRequired => 'Required';

  @override
  String get scoreFilterElective => 'Elective';

  @override
  String get scoreFilterFailed => 'Failed';

  @override
  String get scoreSortDefault => 'Default order';

  @override
  String get scoreSortScoreDesc => 'Score: high to low';

  @override
  String get scoreSortScoreAsc => 'Score: low to high';

  @override
  String get scoreSortCreditDesc => 'Credits: high to low';

  @override
  String get scoreSortDefaultShort => 'Default';

  @override
  String get scoreSortScoreDescShort => 'High first';

  @override
  String get scoreSortScoreAscShort => 'Low first';

  @override
  String get scoreSortCreditDescShort => 'Credits first';

  @override
  String get scheduleModeDay => 'Today';

  @override
  String get scheduleModeWeek => 'Week';

  @override
  String get scheduleModeSemester => 'Semester';

  @override
  String get loginVmCookieImported =>
      'Session cookies imported — tap sync to test fetching from the academic system';

  @override
  String get loginPasswordNotVerified =>
      'Signed in, but the password was not checked by the campus login this time, so it was not saved. Sign out and sign in again to save it.';

  @override
  String get loginVmDemoMode =>
      'Demo mode on (in memory only; local data is not overwritten)';

  @override
  String get loginVmCookieCleared => 'Local session cookies cleared';

  @override
  String get loginVmGraduateUnsupported =>
      'Graduate system (yjs.njust.edu.cn) support is coming later. Please use undergraduate sign-in for now.';

  @override
  String get loginVmConnecting => 'Connecting to unified authentication...';

  @override
  String get loginVmLoginSynced => 'Signed in and synced';

  @override
  String loginVmSyncFailed(Object p0) {
    return 'Sync failed: $p0';
  }

  @override
  String get loginVmReusingSession =>
      'Fetching data with the existing session...';

  @override
  String get loginVmSessionSynced => 'Session sync complete';

  @override
  String get loginVmAutoRefreshed => 'Auto refresh complete';

  @override
  String get loginVmFetchingSchedule => 'Fetching your schedule...';

  @override
  String get loginVmPrintExportTag => ' · print export';

  @override
  String loginVmScheduleFetchFailed(Object p0) {
    return 'Schedule fetch failed: $p0';
  }

  @override
  String get loginVmFetchingScores => 'Fetching your transcript...';

  @override
  String loginVmScoresFetchFailed(Object p0) {
    return 'Grades fetch failed: $p0';
  }

  @override
  String get loginVmFetchingCet => 'Fetching CET and level exam scores...';

  @override
  String get loginVmCetNotSynced => 'CET scores not synced yet';

  @override
  String get loginVmJxzlNotSynced => 'Academic calendar not updated';

  @override
  String get loginVmFetchingExams => 'Fetching exam arrangements...';

  @override
  String loginVmExamsNotSynced(Object p0) {
    return 'Exam arrangements not synced yet: $p0';
  }

  @override
  String get loginVmSeparator => '; ';

  @override
  String loginVmCetPart(Object p0) {
    return ', $p0 CET/level scores';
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
    return '$p0 (schedule: $p1 courses$p2; grades: $p3$p4)$p5';
  }

  @override
  String get diffKindAdded => 'Class added';

  @override
  String get diffKindRemoved => 'Class removed';

  @override
  String get diffKindRoom => 'Room changed';

  @override
  String get diffKindWeeks => 'Weeks changed';

  @override
  String get diffKindSlot => 'Time / teacher changed';

  @override
  String get diffTagAdded => 'New';

  @override
  String get diffTagRemoved => 'Removed';

  @override
  String get diffTagRoom => 'Room';

  @override
  String get diffTagWeeks => 'Weeks';

  @override
  String get diffTagSlot => 'Time';

  @override
  String diffSlotSingle(Object p0, Object p1) {
    return '$p0 sec $p1';
  }

  @override
  String diffSlotRange(Object p0, Object p1, Object p2) {
    return '$p0 sec $p1-$p2';
  }

  @override
  String diffRemovedDetail(Object p0) {
    return 'Was $p0';
  }

  @override
  String get diffTbd => 'TBD';

  @override
  String get diffUnspecified => 'not specified';

  @override
  String diffRoomChange(Object p0, Object p1) {
    return 'Room: $p0 → $p1';
  }

  @override
  String diffWeeksChange(Object p0, Object p1) {
    return 'Weeks: $p0 → $p1';
  }

  @override
  String diffTimeChange(Object p0, Object p1) {
    return 'Time: $p0 → $p1';
  }

  @override
  String diffTeacherChange(Object p0, Object p1) {
    return 'Teacher: $p0 → $p1';
  }

  @override
  String diffSummarySchedule(Object p0) {
    return '$p0 schedule changes';
  }

  @override
  String diffSummaryScores(Object p0) {
    return '$p0 new grades';
  }

  @override
  String diffSummaryExams(Object p0) {
    return '$p0 new exams';
  }

  @override
  String get diffSummaryNone => 'No changes';

  @override
  String get examCountdownOngoing => 'In progress';

  @override
  String get examCountdownFinished => 'Finished';

  @override
  String get examCountdownTbd => 'TBD';

  @override
  String get examCountdownToday => 'Today';

  @override
  String get examCountdownTomorrow => 'Tomorrow';

  @override
  String examCountdownDays(Object p0) {
    return 'In $p0 days';
  }

  @override
  String get examRoomTbd => 'Room TBD';

  @override
  String examRoomSeat(Object p0, Object p1) {
    return '$p0 · seat $p1';
  }

  @override
  String loanOverdue(Object p0) {
    return '$p0 days overdue';
  }

  @override
  String get loanDueToday => 'Due today';

  @override
  String get loanDueTomorrow => 'Due tomorrow';

  @override
  String loanDaysLeft(Object p0) {
    return '$p0 days left';
  }

  @override
  String get rowHeightCompact => 'Compact';

  @override
  String get rowHeightStandard => 'Standard';

  @override
  String get rowHeightComfortable => 'Roomy';

  @override
  String get accountUndergraduate => 'Undergraduate (bkjw)';

  @override
  String get accountGraduate => 'Graduate system';

  @override
  String get cetBadgeCet4Oral => 'CET-4 oral';

  @override
  String get cetBadgeCet6Oral => 'CET-6 oral';

  @override
  String get cetBadgeOther => 'Level test';

  @override
  String get cetPassed425 => 'Passed (≥425)';

  @override
  String get cetFailed425 => 'Not passed (<425)';

  @override
  String get cetPassed => 'Passed';

  @override
  String get cetFailed => 'Not passed';

  @override
  String get lostFoundTypeFound => 'Found';

  @override
  String get lostFoundTypeLost => 'Lost';

  @override
  String get contactPhone => 'Phone';

  @override
  String get contactWechat => 'WeChat';

  @override
  String get contactEmail => 'Email';

  @override
  String get adjustCancel => 'Cancelled';

  @override
  String get adjustMove => 'Moved';

  @override
  String get adjustAdd => 'Make-up';

  @override
  String get bigSection1 => 'Block 1';

  @override
  String get bigSection2 => 'Block 2';

  @override
  String get bigSection3 => 'Block 3';

  @override
  String get bigSection4 => 'Block 4';

  @override
  String get bigSection5 => 'Block 5';

  @override
  String get breakNoon => 'Noon';

  @override
  String get breakEvening => 'Evening break';

  @override
  String sectionNoon(Object p0) {
    return 'Noon · sec $p0';
  }

  @override
  String sectionSingle(Object p0) {
    return 'Sec $p0';
  }

  @override
  String sectionRange(Object p0, Object p1) {
    return 'Sec $p0-$p1';
  }

  @override
  String get colorSetPearFresh => 'Pear Fresh';

  @override
  String get colorSetPearFreshDesc => 'Soft, airy campus pastels';

  @override
  String get colorSetMorandi => 'Morandi Gray';

  @override
  String get colorSetMorandiDesc =>
      'Low-saturation, easy-on-the-eyes academic look';

  @override
  String get colorSetVivid => 'Vivid';

  @override
  String get colorSetVividDesc => 'High-contrast, lively course colors';

  @override
  String get colorSetOceanInk => 'Ocean Ink';

  @override
  String get colorSetOceanInkDesc => 'Cool teal, blue and purple';

  @override
  String get colorSetSakuraMist => 'Sakura Mist';

  @override
  String get colorSetSakuraMistDesc => 'Soft cherry pink and lilac';

  @override
  String get colorSetSunsetAmber => 'Sunset Amber';

  @override
  String get colorSetSunsetAmberDesc => 'Warm orange gold and caramel';

  @override
  String get colorSetMintSea => 'Mint Sea Salt';

  @override
  String get colorSetMintSeaDesc => 'Icy sea-salt blue and cool mint';

  @override
  String get colorSetWisteriaDusk => 'Wisteria Dusk';

  @override
  String get colorSetWisteriaDuskDesc =>
      'Romantic wisteria and blueberry purple';

  @override
  String get colorSetMatchaForest => 'Matcha Forest';

  @override
  String get colorSetMatchaForestDesc => 'Forest green and matcha moss';

  @override
  String get colorSetLatteCream => 'Oat Latte';

  @override
  String get colorSetLatteCreamDesc => 'Mellow milk tea and vintage paper';

  @override
  String get categoryMajor => 'Major courses';

  @override
  String get categoryMathScience => 'Math & science';

  @override
  String get categoryLab => 'Labs & practice';

  @override
  String get categoryForeignLanguage => 'Foreign language';

  @override
  String get categoryPolitics => 'Ideology & politics';

  @override
  String get categoryGeneral => 'General education';

  @override
  String get categoryPe => 'Physical education';

  @override
  String get remindRoomTbd => 'Room TBD';

  @override
  String remindCourseTitle(Object p0) {
    return 'Class soon: $p0';
  }

  @override
  String remindCourseBody(Object p0, Object p1, Object p2, Object p3) {
    return 'In $p0 min ($p1-$p2) · $p3';
  }

  @override
  String remindExamEveTitle(Object p0) {
    return 'Exam tomorrow: $p0';
  }

  @override
  String remindExamEveBody(Object p0, Object p1) {
    return 'Tomorrow $p0 · $p1';
  }

  @override
  String remindExamSoonTitle(Object p0) {
    return 'Exam soon: $p0';
  }

  @override
  String remindExamSoonBody(Object p0, Object p1, Object p2) {
    return 'In $p0 min ($p1) · $p2';
  }

  @override
  String remindLoanTomorrow(Object p0) {
    return 'Book due tomorrow: $p0';
  }

  @override
  String remindLoanThreeDays(Object p0) {
    return 'Book due in 3 days: $p0';
  }

  @override
  String get remindLoanBody =>
      'Remember to renew or return it at the NJUST library';

  @override
  String get bgNotLoggedIn =>
      'Not signed in to the academic system; skipped this background sync';

  @override
  String get bgCaptchaTitle => 'Background sync needs a captcha';

  @override
  String get bgCaptchaBody =>
      'Unified authentication asked for a captcha. Background retries are paused; tap to open the app and sign in once.';

  @override
  String get bgCaptchaSummary =>
      'Captcha required; paused and asked the user to verify';

  @override
  String get bgSessionExpiredTitle => 'Academic session expired';

  @override
  String bgSessionExpiredBody(Object p0) {
    return 'Background refresh failed: $p0. Please open the app and sign in again.';
  }

  @override
  String bgSessionInvalidSummary(Object p0) {
    return 'Session invalid: $p0';
  }

  @override
  String bgNetworkError(Object p0) {
    return 'Network or parsing error: $p0';
  }

  @override
  String bgSyncSummary(Object p0, Object p1, Object p2, Object p3, Object p4) {
    return 'Sync done: $p0 grades ($p1 new), $p2 exams ($p3 new), $p4 schedule changes';
  }

  @override
  String get bgNameSeparator => ', ';

  @override
  String bgScoresMore(Object p0) {
    return ' and more ($p0 total)';
  }

  @override
  String bgNewScoresTitle(Object p0) {
    return 'New grades posted ($p0)';
  }

  @override
  String bgNewScoresBody(Object p0, Object p1) {
    return '$p0$p1: grades are out. Tap to view details.';
  }

  @override
  String bgExamsMore(Object p0) {
    return ' and more ($p0 total)';
  }

  @override
  String bgNewExamsTitle(Object p0) {
    return 'New exams scheduled ($p0)';
  }

  @override
  String bgNewExamsBody(Object p0, Object p1) {
    return '$p0$p1: exams scheduled. Tap to see room and seat.';
  }

  @override
  String bgDiffTitle(Object p0) {
    return 'Schedule changed ($p0 items)';
  }

  @override
  String bgDiffBody(Object p0, Object p1) {
    return '$p0: $p1';
  }

  @override
  String bgEntryError(Object p0) {
    return 'Background entry error: $p0';
  }

  @override
  String get widgetKindTodayTitle => 'Today\'s classes & exams (4×2)';

  @override
  String get widgetKindTodaySubtitle =>
      'Today\'s classes and exams with time and place, plus upcoming exams';

  @override
  String get widgetKindNextTitle => 'Class & exam mini card (2×2)';

  @override
  String get widgetKindNextSubtitle =>
      'Compact countdown to the current or next class and exam';

  @override
  String get widgetKindWeekTitle => 'This week overview (4×3)';

  @override
  String get widgetKindWeekSubtitle =>
      'Colorful grid of the whole week; flip weeks inside the widget';

  @override
  String get svcUpdIo1 => 'Package verification failed (SHA-256 mismatch)';

  @override
  String get svcUpdIo0 => 'The download is not a valid APK package';

  @override
  String get svcUpdStub0 => 'In-app APK install is only supported on Android';

  @override
  String svcUpd6(Object p0) {
    return 'Failed to download the update: $p0';
  }

  @override
  String get svcUpd5 => 'This version has no valid package download URL';

  @override
  String get svcUpd4 => 'No APK package is available for this version yet';

  @override
  String get svcUpd3 => 'Network request failed';

  @override
  String svcUpd2(Object p0) {
    return 'Update source returned HTTP $p0';
  }

  @override
  String get svcUpd1 => 'Version response has no valid version number';

  @override
  String get svcUpd0 => 'Invalid version response format';

  @override
  String get svcBackup0 =>
      'Invalid backup file: the root must be a JSON object';

  @override
  String get svcXlsStub0 =>
      'Binary .xls parsing is not supported on this platform. Use academic sync or export an HTML table.';

  @override
  String svcBal13(Object p0) {
    return 'Balance query failed: $p0';
  }

  @override
  String get svcBal12 =>
      'Online service hall sign-in expired. Please sign in again.';

  @override
  String get svcBal11 => 'Unexpected balance API response format';

  @override
  String svcBal10(Object p0) {
    return 'Balance query failed (HTTP $p0)';
  }

  @override
  String get svcBal9 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String get svcBal8 =>
      'Online service hall sign-in expired. Please sign in again.';

  @override
  String get svcBal7 =>
      'The portal home has no \"Personal data\" card, so the balance can\'t be queried right now';

  @override
  String get svcBal4 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String svcBal3(Object p0) {
    return 'Balance query failed (HTTP $p0)';
  }

  @override
  String get svcBal2 =>
      'Failed to initialize the portal page. Please try again later.';

  @override
  String get svcEhall18 => 'Unnamed item';

  @override
  String get svcEhall17 => 'Unexpected lost & found response format';

  @override
  String get svcEhall15 => 'Unrecognized lost & found mobile response format';

  @override
  String get svcEhall14 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String svcEhall12(Object p0) {
    return 'The school system returned a non-JSON page (HTTP $p0)';
  }

  @override
  String svcEhall11(Object p0) {
    return 'The school system refused the request (HTTP $p0)';
  }

  @override
  String get svcEhall10 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String svcEhall9(Object p0) {
    return 'The school system returned an unexpected image response (HTTP $p0)';
  }

  @override
  String get svcEhall6 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String svcEhall5(Object p0) {
    return 'The school system is temporarily unavailable (HTTP $p0)';
  }

  @override
  String get svcEhall4 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String get svcEhall3 =>
      'Unified authentication session expired. Please sign in again.';

  @override
  String get svcPeer25 => 'The v2 code has no time slot array';

  @override
  String get svcPeer24 => 'Invalid v2 code structure';

  @override
  String get svcPeer23 => 'Invalid v2 code format';

  @override
  String get svcPeer22 => 'Decompressed v2 code is too large; refused to parse';

  @override
  String get svcPeer21 => 'Failed to decompress the v2 code';

  @override
  String get svcPeer20 => 'v2 QR code size is abnormal; refused to decompress';

  @override
  String get svcPeer19 => 'The v2 QR code is corrupted. Please scan again.';

  @override
  String get svcPeer17 => 'The code has no time slot list';

  @override
  String svcPeer16(Object p0) {
    return 'Unsupported code version v$p0';
  }

  @override
  String get svcPeer15 => 'Invalid code structure';

  @override
  String get svcPeer14 => 'Invalid code content format';

  @override
  String get svcPeer13 => 'Decompressed code is too large; refused to parse';

  @override
  String get svcPeer12 =>
      'Failed to decompress the code. Make sure it was pasted in full.';

  @override
  String get svcPeer11 => 'Code data size is abnormal; refused to decompress';

  @override
  String get svcPeer10 =>
      'The code is corrupted. Please copy it again in full.';

  @override
  String get svcPeer9 => 'No valid JJYY-PEER-v1 / v2 schedule code found';

  @override
  String get svcPeer8 => 'Code text is too long; refused to parse';

  @override
  String svcPeer7(Object p0, Object p1, Object p2) {
    return '[JJYY Schedule] $p0\'s $p1 comparison code. Copy the whole message and open \"Features → Friend free-time comparison\" to import:\n$p2';
  }

  @override
  String get svcPeer6 => 'schedule';

  @override
  String get svcPeer5 => 'free/busy times (course names hidden)';

  @override
  String get svcDav9 => 'Failed to delete the cloud backup';

  @override
  String get svcDav8 => 'Failed to download the cloud backup';

  @override
  String get svcDav7 => 'Failed to upload the cloud backup';

  @override
  String get svcDav6 => 'Failed to list cloud backups';

  @override
  String get svcDav5 => 'Failed to create the remote backup folder';

  @override
  String get svcDav4 => 'Server returned an unexpected status code';

  @override
  String get svcDav3 =>
      'Authentication failed. Check your account and app-specific password (Jianguoyun needs a third-party app password).';

  @override
  String get svcDav2 =>
      'Security block: refusing to send credentials to a cross-origin or insecure WebDAV host';

  @override
  String get svcDav1 => 'Invalid remote folder path';

  @override
  String get svcDav0 =>
      'Security restriction: WebDAV only supports encrypted https:// URLs; refusing to send your account and app password in plain text';

  @override
  String get svcLib2 =>
      'Sign in to My Library on the campus network or WebVPN first (if you can\'t connect, use \"Add loan manually\" below to track due dates)';

  @override
  String get svcXls0 =>
      'Unrecognized .xls format. Supported: BIFF8 .xls exported by the academic office, HTML-table .xls, or CSV schedule files.';

  @override
  String get vmExams0 => 'No exam arrangements found in the HTML';

  @override
  String get vmSched0 => 'No course data found in the HTML';

  @override
  String get vmScores18 => 'No CET/level exam scores found in the HTML';

  @override
  String get vmScores17 => 'No grade records found in the HTML';

  @override
  String svcJwc83(Object p0) {
    return 'The academic system requires the teaching evaluation first; $p0 can\'t be fetched yet';
  }

  @override
  String get svcJwc77 => 'WebVPN session expired. Please sign in again.';

  @override
  String get svcJwc76 =>
      'The academic system returned its sign-in page (no valid session). Sign in again or switch to WebVPN.';

  @override
  String get svcJwc75 =>
      'Academic system sign-in expired. Please sign in again.';

  @override
  String get svcJwcServerError =>
      'The academic system has a temporary error. Try again later.';

  @override
  String svcJwc13(Object p0) {
    return 'Couldn\'t find the grades table on the academic page (page title: $p0)';
  }

  @override
  String svcJwc2(Object p0) {
    return 'Couldn\'t find the schedule table on the academic page (page title: $p0)';
  }

  @override
  String get svcIds23 =>
      'Too many redirects. Check your network or proxy settings.';

  @override
  String get svcIds19 =>
      'Unified authentication passed, but the academic session couldn\'t be set up. Try again or switch to off-campus WebVPN.';

  @override
  String get svcIds17 =>
      'Unified authentication didn\'t redirect to the target system. Please try again later.';

  @override
  String get svcIds14 =>
      'Unified authentication failed. Check your student ID, password or captcha.';

  @override
  String get svcIds10 => 'Please enter the captcha';

  @override
  String get svcIds8 =>
      'WebVPN session exists but the academic session couldn\'t be set up. Please try again.';

  @override
  String get svcIds6 =>
      'Couldn\'t open the unified authentication page. Please try again.';

  @override
  String get svcIds2 => 'Please enter your student ID and password';

  @override
  String get gallerySaveEmpty => 'Image data is empty';

  @override
  String get gallerySaveAndroidOnly =>
      'Saving to the gallery is only supported on Android';

  @override
  String gallerySavedTo(Object p0) {
    return 'Saved to $p0';
  }

  @override
  String get gallerySaved => 'Saved to the gallery';

  @override
  String get gallerySaveFailed => 'Failed to save the image';

  @override
  String gallerySaveFailedDetail(Object p0) {
    return 'Failed to save the image: $p0';
  }

  @override
  String icsWeekSection(Object p0, Object p1) {
    return 'Week $p0 $p1';
  }

  @override
  String icsTeacher(Object p0) {
    return 'Teacher: $p0';
  }

  @override
  String icsCourseCode(Object p0) {
    return 'Course code: $p0';
  }

  @override
  String icsSeatShort(Object p0) {
    return 'Seat $p0';
  }

  @override
  String icsCampus(Object p0) {
    return 'Campus: $p0';
  }

  @override
  String icsSeat(Object p0) {
    return 'Seat: $p0';
  }

  @override
  String icsExamSummary(Object p0) {
    return '[Exam] $p0';
  }

  @override
  String get reportThisSemester => 'This semester';

  @override
  String get lostFoundAllTypes => 'All types';

  @override
  String get remindPinButton => 'Add';

  @override
  String get scoresAllSemesters => 'All';

  @override
  String get feedbackCatBug => 'Bug report';

  @override
  String get feedbackCatSchedule => 'Schedule parsing';

  @override
  String get feedbackCatFeature => 'Feature idea';

  @override
  String get feedbackCatOther => 'Other';

  @override
  String feedbackErrTooShort(Object p0) {
    return 'Please enter at least $p0 characters of feedback';
  }

  @override
  String feedbackErrTooLong(Object p0) {
    return 'Please keep feedback within $p0 characters';
  }

  @override
  String get feedbackErrNotConfigured =>
      'Push channel is not configured in this build. Tap \"Copy draft\" to save your feedback.';

  @override
  String feedbackErrCooldown(Object p0) {
    return 'Too many submissions. Please try again in ${p0}s.';
  }

  @override
  String feedbackErrHttp(Object p0) {
    return 'Failed to send feedback (HTTP $p0). Please try again later.';
  }

  @override
  String get feedbackSentSuccess => 'Feedback sent. Thank you!';

  @override
  String get feedbackErrTimeout =>
      'Request timed out. Please check your network and try again.';

  @override
  String get feedbackErrNetwork =>
      'Network error. Tap \"Copy draft\" to keep your feedback.';

  @override
  String get campusBalanceDemoNote => 'Demo data';

  @override
  String get campusBalanceNetworkCampusOnly => 'Connect to campus Wi-Fi';

  @override
  String get campusBalanceNetworkCachedNote => 'Cached · campus Wi-Fi needed';

  @override
  String get examDefaultType => 'Final Exam';

  @override
  String get examDefaultName => 'Custom Exam';

  @override
  String get campusBalanceTimeout => 'Request timed out — tap to retry';

  @override
  String get campusBalanceUnreachable =>
      'Can\'t reach the service hall — check your network';

  @override
  String campusBalanceParseError(Object p0) {
    return 'Couldn\'t read balance data ($p0) — please report';
  }

  @override
  String get peerSelfNickname => 'Me';

  @override
  String peerBusyPrefix(Object p0) {
    return '$p0: ';
  }

  @override
  String get scoresOtherSemester => 'Other Semesters';

  @override
  String get webdavDeleteConfirmTitle => 'Delete cloud backup?';

  @override
  String webdavDeleteConfirmContent(Object p0) {
    return 'Permanently delete $p0 from WebDAV? This cannot be undone.';
  }

  @override
  String get svcBackupWrongApp =>
      'Not a JJYY Schedule backup file (unexpected app id)';

  @override
  String svcBackupUnsupportedVersion(Object p0) {
    return 'Unsupported backup version ($p0). Please update the app and retry.';
  }

  @override
  String svcBackupMissingField(Object p0) {
    return 'Backup file is missing required data or has an invalid format ($p0)';
  }

  @override
  String get backupImportConfirmTitle => 'Restore backup?';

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
    return 'This will overwrite current local data: $p0 courses, $p1 custom courses, $p2 adjustments, $p3 scores, $p4 CET records, $p5 exams, and $p6 notes.';
  }

  @override
  String get backupImportConfirmCancel => 'Cancel';

  @override
  String get backupImportConfirmAction => 'Restore & Overwrite';

  @override
  String get svcJwcCetTableMissing =>
      'CET/level exam score table not found on JWC page';

  @override
  String get svcJwcExamTableMissing =>
      'Exam schedule table not found on JWC page';

  @override
  String svcJwcSchedulePageFailed(Object p0, Object p1) {
    return 'Failed to fetch timetable detail page $p0/$p1; existing timetable kept';
  }

  @override
  String svcJwcScheduleTooManyPages(Object p0) {
    return 'Timetable detail page count ($p0) exceeds limit; existing timetable kept';
  }

  @override
  String get svcUpdMissingSha256 =>
      'Missing valid SHA-256 checksum for this release; download rejected';

  @override
  String get featureEvalTitle => 'Course evaluation';

  @override
  String get featureEvalSubtitle => 'Evaluate teaching to unlock grades';

  @override
  String get featureEvalBadge => 'Term end';

  @override
  String get scoresGoEvaluate => 'Evaluate';

  @override
  String get evalTitle => 'Course evaluation';

  @override
  String get evalRefresh => 'Refresh';

  @override
  String evalProgress(Object p0, Object p1) {
    return 'Submitted $p0/$p1';
  }

  @override
  String evalPeriod(Object p0, Object p1) {
    return 'Open from $p0 to $p1';
  }

  @override
  String get evalHint =>
      'A course may have several sheets (teacher and course). Submitted sheets cannot be changed.';

  @override
  String get evalIncomplete =>
      'Not every course could be listed; use the JWC website for the rest';

  @override
  String evalSubmitDrafts(Object p0) {
    return 'Submit $p0 saved drafts';
  }

  @override
  String get evalStatusPending => 'To do';

  @override
  String get evalStatusSaved => 'Saved';

  @override
  String get evalStatusSubmitted => 'Submitted';

  @override
  String evalLoadFailed(Object p0) {
    return 'Failed to load: $p0';
  }

  @override
  String get evalGoLogin => 'Sign in';

  @override
  String get evalRetry => 'Retry';

  @override
  String get evalEmpty => 'Nothing to evaluate right now';

  @override
  String evalOnlyCourse(Object p0) {
    return 'Only: $p0';
  }

  @override
  String get evalCourseNotFound =>
      'No sheet found for this course; showing all';

  @override
  String evalConfirmBatchTitle(Object p0) {
    return 'Submit $p0 evaluations?';
  }

  @override
  String get evalConfirmSubmitTitle => 'Submit this evaluation?';

  @override
  String get evalIrreversible => 'This cannot be changed after submitting.';

  @override
  String get evalCancel => 'Cancel';

  @override
  String get evalSubmit => 'Submit';

  @override
  String get evalSave => 'Save draft';

  @override
  String evalBatchProgress(Object p0, Object p1) {
    return 'Submitting $p0/$p1';
  }

  @override
  String evalBatchDone(Object p0) {
    return '$p0 evaluations submitted';
  }

  @override
  String evalBatchStopped(Object p0, Object p1, Object p2) {
    return '$p0 submitted, stopped at $p1: $p2';
  }

  @override
  String get evalQuickFill => 'Quick fill';

  @override
  String get evalQuickFillHint =>
      'Default fills a valid sheet. Or fill every question with one option, then change at least one. Nothing is sent yet.';

  @override
  String evalAnswered(Object p0, Object p1) {
    return 'Answered $p0/$p1';
  }

  @override
  String evalTotal(Object p0) {
    return 'Total $p0';
  }

  @override
  String get evalProblemUnanswered => 'Some questions are unanswered';

  @override
  String get evalProblemSameColumn =>
      'JWC rejects identical answers; change at least one';

  @override
  String get evalSending => 'Working, please stay on this page…';

  @override
  String get evalSaved => 'Draft saved; it still needs submitting';

  @override
  String get evalSubmitted => 'Evaluation submitted';

  @override
  String evalRejected(Object p0) {
    return 'JWC refused: $p0';
  }

  @override
  String get evalRejectedNoReason =>
      'JWC refused; try again or use the JWC website';

  @override
  String get evalUncertain => 'Result unknown; refresh the list later to check';

  @override
  String get evalDraftIncomplete => 'The draft is incomplete; please open it';

  @override
  String get evalDraftUnreadable =>
      'Could not read the draft; this one was not submitted';

  @override
  String get evalDiscardTitle => 'Discard unsaved answers?';

  @override
  String get evalDiscard => 'Discard';

  @override
  String get svcEvalListMissing =>
      'No evaluation list found; it may not be open yet';

  @override
  String get svcEvalFormUnsupported =>
      'Unexpected evaluation form; please use the JWC website';

  @override
  String get evalFillDefault => 'Default';

  @override
  String evalFillAll(Object p0) {
    return 'Quick fill all $p0 remaining';
  }

  @override
  String evalFillAllTitle(Object p0) {
    return 'Quick fill $p0 evaluations?';
  }

  @override
  String get evalFillAllBody =>
      'In each sheet, question 1 gets the second option and all others the first. They are saved as drafts.\n\nNothing is submitted and you can still edit each one. Saved and submitted sheets are left alone.';

  @override
  String get evalFillAllConfirm => 'Fill and save';

  @override
  String evalFillAllProgress(Object p0, Object p1) {
    return 'Filling $p0/$p1';
  }

  @override
  String evalFillAllDone(Object p0) {
    return '$p0 drafts saved; check them, then submit';
  }

  @override
  String evalFillAllPartial(Object p0, Object p1, Object p2) {
    return '$p0/$p1 drafts saved: $p2';
  }

  @override
  String get evalFillNotStored => 'JWC did not store the rest; try again';

  @override
  String get evalFormUnreadable =>
      'A sheet could not be read, so filling stopped';

  @override
  String get evalDraftNotReturned =>
      'The draft was saved, but JWC did not return its answers, so it cannot be batch submitted; check the JWC website';

  @override
  String get webImportTitle => 'Import timetable';

  @override
  String get webImportIntro =>
      'The web version cannot sign in to JWC. Sign in on the official site in Safari, capture your timetable with the shortcut, then paste it here. Your password goes only to the school site; the timetable passes through the clipboard and is never uploaded.\n\nAdd this page to your Home Screen first and import from there: the Home Screen app and Safari do not share data.';

  @override
  String get webImportStep1 => '1. Open JWC in Safari and sign in';

  @override
  String get webImportOpenJwc => 'Open JWC';

  @override
  String get webImportStep2 =>
      '2. On the JWC page tap Share, choose \"导入到 JJYY课表\" and wait until it says copied';

  @override
  String get webImportStep3 => '3. Come back here and paste';

  @override
  String get webImportPaste => 'Paste and import';

  @override
  String webImportDone(Object p0, Object p1, Object p2) {
    return 'Imported $p0: $p1 class entries (captured $p2)';
  }

  @override
  String get webImportInvalid =>
      'The clipboard has no timetable data. Run the shortcut on the JWC page first';

  @override
  String get webImportNotLoggedIn =>
      'Your JWC session has expired. Sign in again and rerun the shortcut';

  @override
  String get webImportClipboardDenied =>
      'Cannot read the clipboard. Choose Paste when prompted';

  @override
  String get webImportSetupTitle => 'First time: add the shortcut';

  @override
  String get webImportSetupBody =>
      '1. In Settings > Apps > Shortcuts > Advanced (Settings > Shortcuts > Advanced on older systems) turn on Allow Running Scripts.\n2. In the Shortcuts app create a shortcut named \"导入到 JJYY课表\".\n3. In its details turn on Show in Share Sheet and accept only Safari web pages.\n4. Add \"Run JavaScript on Web Page\" and replace its code with the script copied below.\n5. Add \"Copy to Clipboard\" and \"Show Notification\" with a text such as \"Copied, go back and paste\".\n6. On the first run, allow access to the JWC site.';

  @override
  String get webImportCopyScript => 'Copy script';

  @override
  String get webImportScriptCopied => 'Script copied';

  @override
  String get webImportFailed =>
      'Import failed. Rerun the shortcut and try again';

  @override
  String get webImportCopyFailed => 'Copy failed, tap again';

  @override
  String get webImportSettingsTitle => 'Web version (imported data)';

  @override
  String get webImportAgain => 'Import again';

  @override
  String get webRelayNotice =>
      'Trial: a relay server contacts the school sites for you. Your password passes through it but is not stored. Only use a server you trust.';

  @override
  String get inviteRejected =>
      'This sign-in is no longer valid. Verify your email again';

  @override
  String get inviteUnreachable =>
      'The server cannot be reached right now. Try again later';

  @override
  String get relayUnreachable => 'Cannot reach the relay server';

  @override
  String get relayLimited => 'Too many requests. Try again later';

  @override
  String relayFailed(Object p0) {
    return 'The relay server returned $p0';
  }

  @override
  String get relayPassword => 'Password (unified auth)';

  @override
  String get signUpTitle => 'Verify your email';

  @override
  String get signUpBody =>
      'Enter your email to get a code. You only need to do this once on this device.';

  @override
  String get signUpTrial =>
      'A school mailbox works right away. With any other mailbox, sign in to the academic system successfully within 7 days; you have 5 attempts until then.';

  @override
  String get signUpPrivacy =>
      'The server stores only your email, sign-up time, last day of use and today\'s request count, to manage who uses it. It does not store your student ID, password or timetable. To have your record deleted, contact the person who shared this address.';

  @override
  String get signUpEmail => 'Email';

  @override
  String get signUpSend => 'Send code';

  @override
  String signUpSent(Object p0) {
    return 'A code was sent to $p0 and is valid for 10 minutes. Check your spam folder if it does not arrive.';
  }

  @override
  String get signUpCode => '6-digit code';

  @override
  String get signUpVerify => 'Verify';

  @override
  String get signUpBack => 'Change email or resend';

  @override
  String get signUpBadEmail =>
      'Use your school mailbox or a common one such as QQ, 163, Gmail or Outlook';

  @override
  String get signUpClosed => 'New sign-ups are paused. Try again later';

  @override
  String get signUpTooMany =>
      'Too many codes requested. Try again in a minute; each mailbox gets at most 5 a day';

  @override
  String get signUpMailFailed =>
      'The code cannot be sent right now. Try again later';

  @override
  String get signUpWrongCode => 'That code is not correct';

  @override
  String get signUpExpired => 'This code is no longer valid. Request a new one';

  @override
  String get signUpBlocked => 'This mailbox has been disabled';

  @override
  String get relayTrialUsedUp =>
      'No sign-in attempts left; this mailbox has been disabled';

  @override
  String get relayUnverified =>
      'Sign out and sign in to the academic system again to finish verification';

  @override
  String get donateTitle => 'Support the author';

  @override
  String get donateSubtitle =>
      'Optional tips for server, traffic and upkeep costs';

  @override
  String get donateBody =>
      'JJYY Schedule is free. Tips are entirely optional and go towards server, traffic and upkeep costs; every feature stays the same either way. Thank you!';

  @override
  String get donateWechat => 'WeChat';

  @override
  String get donateAlipay => 'Alipay';

  @override
  String get donateSaveImage => 'Save image';

  @override
  String get donateOpenImage => 'Open image';

  @override
  String get donateWechatHint =>
      'After saving, open Scan in WeChat and pick this image from your album';

  @override
  String get donateWechatWebHint =>
      'Open the image and long-press to save it, then pick it from your album in WeChat Scan';

  @override
  String get donateAlipayHint =>
      'After saving, open Scan in Alipay and pick this image from your album';

  @override
  String get donateAlipayWebHint =>
      'Open the image and long-press to save it, then pick it from your album in Alipay Scan';

  @override
  String get featureSearchHint => 'Search features, e.g. classroom, widget';

  @override
  String get featureSearchClear => 'Clear search';

  @override
  String get featureSearchEmpty => 'No matching feature. Try another word';

  @override
  String get featuresReorderHint => 'Hold a card to move it';

  @override
  String get featureSearchRecent => 'Recent searches';

  @override
  String get featureSearchClearRecent => 'Clear';

  @override
  String get featureSearchInScheduleMenu => 'Schedule › More actions';

  @override
  String get featureSearchInSettings => 'Settings';

  @override
  String get wechatLoginEntry => 'Sign in with WeChat (no password)';

  @override
  String get wechatLoginTitle => 'WeChat sign-in';

  @override
  String get wechatLoginStep1 =>
      'Tap \"Send to WeChat\" and choose \"File Transfer\"';

  @override
  String get wechatLoginStep1Share =>
      'Tap \"Send to WeChat\", pick WeChat in the menu and choose \"File Transfer\"';

  @override
  String get wechatLoginStep2 =>
      'Open the link in WeChat and confirm the sign-in';

  @override
  String get wechatLoginStep3 => 'Come back here; sign-in finishes by itself';

  @override
  String get wechatLoginSend => 'Send to WeChat';

  @override
  String get wechatLoginCopy => 'Copy link';

  @override
  String get wechatLoginCopied =>
      'Link copied. Send it in WeChat and open it there';

  @override
  String get wechatLoginNotOpened =>
      'Could not open WeChat. The link is copied; send it in WeChat and open it there';

  @override
  String get wechatLoginScanHint =>
      'With a second device, you can scan this in WeChat instead';

  @override
  String get wechatLoginNote =>
      'This is the school\'s WeChat sign-in; your WeChat must be linked to your school identity. The link is for you only, do not forward it.';

  @override
  String get wechatLoginWaiting => 'Waiting for WeChat…';

  @override
  String get wechatLoginScanned =>
      'Opened. Please confirm the sign-in in WeChat';

  @override
  String get wechatLoginLoading => 'Getting the sign-in link…';

  @override
  String get wechatLoginSigningIn => 'Confirmed. Signing in and syncing…';

  @override
  String get wechatLoginExpired => 'The sign-in link has expired';

  @override
  String get wechatLoginRetry => 'Get a new link';

  @override
  String get wechatLoginNetworkError =>
      'Could not reach the school sign-in service. Check your network and retry';

  @override
  String get wechatLoginIdTitle => 'Enter your student ID';

  @override
  String get wechatLoginIdHint =>
      'WeChat sign-in worked, but your student ID was not detected. Please enter it once.';

  @override
  String get wechatLoginIdRequired =>
      'A student ID is needed to continue. Please sign in again';

  @override
  String get wechatLoginIdOk => 'Continue';

  @override
  String get featureSelectionTitle => 'Course selection';

  @override
  String get featureSelectionSubtitle => 'Rounds, classes, select and drop';

  @override
  String get featureSelectionBadge => 'Rounds';

  @override
  String get selectionTitle => 'Course selection';

  @override
  String get selectionEmpty =>
      'The university has not announced any selection rounds yet';

  @override
  String get selectionUpcoming => 'Upcoming';

  @override
  String get selectionOpen => 'Open';

  @override
  String get selectionEnded => 'Ended';

  @override
  String selectionPeriod(String p0, String p1) {
    return '$p0 to $p1';
  }

  @override
  String get selectionOpenJwc => 'Select courses on the JWC website';

  @override
  String get selectionHint =>
      'Open a round to see, select and drop classes. Lotteries and exemptions are handled on the JWC website.';

  @override
  String get selectionUnrecognized =>
      'The selection page could not be read. Please check the JWC website';

  @override
  String get exactAlarmPromptTitle => 'Reminders may be late';

  @override
  String get exactAlarmPromptBody =>
      'Reminders are on, but the \"Alarms & reminders\" permission is not allowed, so they can arrive minutes late or more. Allow it to get them on time.';

  @override
  String get exactAlarmPromptLater => 'Not now';

  @override
  String get rowHeightFit => 'Fit screen';

  @override
  String get settingsRowHeight => 'Row height';

  @override
  String get courseShowOnTop => 'Show this course when times overlap';

  @override
  String get courseSportsVenue => 'Find the venue on the map';

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String get settingsSearchEmpty => 'No matching settings';

  @override
  String get screenshotHint =>
      'This screenshot may show your grades or student ID. Cover them before sharing.';

  @override
  String get backupOpenFailed =>
      'Could not open this backup. Restore it from Sync & backup instead.';

  @override
  String get backupOpenDemo => 'Leave demo mode first to restore a backup.';

  @override
  String get featureAgendaTitle => 'Agenda & to-dos';

  @override
  String get featureAgendaSubtitle => 'Tasks, exams and deadlines';

  @override
  String get featureAgendaBadge => 'Quick add';

  @override
  String get agendaTomorrow => 'Tomorrow';

  @override
  String get agendaViewDay => 'Day';

  @override
  String get agendaViewWeek => 'Week';

  @override
  String get agendaViewMonth => 'Month';

  @override
  String agendaMonth(Object p0, Object p1) {
    return '$p1/$p0';
  }

  @override
  String get agendaPrevious => 'Previous';

  @override
  String get agendaNext => 'Next';

  @override
  String get agendaOverdue => 'Overdue';

  @override
  String get agendaUndated => 'Course to-dos without a date';

  @override
  String get agendaNothing => 'Nothing planned';

  @override
  String get agendaRepeatLabel => 'Repeat';

  @override
  String get agendaRepeatNone => 'Once';

  @override
  String get agendaRepeatDaily => 'Every day';

  @override
  String get agendaRepeatWeekly => 'Every week';

  @override
  String get agendaRepeatBiweekly => 'Every other week';

  @override
  String get agendaRemindLabel => 'Reminder';

  @override
  String get agendaRemindNone => 'None';

  @override
  String get agendaRemindOnTime => 'On time';

  @override
  String get agendaRemindSameDay => 'Same day';

  @override
  String agendaRemindMinutes(Object p0) {
    return '$p0 min before';
  }

  @override
  String agendaRemindHours(Object p0) {
    return '$p0 h before';
  }

  @override
  String agendaRemindDays(Object p0) {
    return '$p0 d before';
  }

  @override
  String get agendaExactAlarmHint =>
      'Without the exact alarm permission reminders may be late';

  @override
  String get agendaTitleLabel => 'What to do';

  @override
  String get agendaNoteLabel => 'Note';

  @override
  String get agendaAllDay => 'All day';

  @override
  String get agendaSave => 'Save';

  @override
  String get agendaDelete => 'Delete';

  @override
  String agendaDeleted(Object p0) {
    return 'Deleted “$p0”';
  }

  @override
  String get agendaUndo => 'Undo';

  @override
  String get agendaAdd => 'Add';

  @override
  String get agendaEditDetails => 'Details';

  @override
  String get agendaQuickHint => 'Essay by Friday 5pm';

  @override
  String get agendaLabReport => 'Report due';

  @override
  String get agendaLabPreview => 'Preview due';

  @override
  String get agendaLoadLabs => 'Get lab deadlines';

  @override
  String agendaLabsLoaded(Object p0) {
    return 'Updated: $p0 lab deadlines';
  }

  @override
  String get agendaShowTray => 'Show today’s to-dos above the timetable';

  @override
  String agendaTrayToday(Object p0) {
    return '$p0 today';
  }

  @override
  String agendaTrayOverdue(Object p0) {
    return '$p0 overdue';
  }

  @override
  String get agendaTrayAll => 'Open agenda';

  @override
  String get agendaTrayOpen => 'Show today’s to-dos';

  @override
  String get agendaTrayClose => 'Hide today’s to-dos';

  @override
  String remindDeadlineTitle(Object p0) {
    return 'Due tomorrow: $p0';
  }

  @override
  String get remindDeadlineSwitch => 'To-do and lab deadlines';

  @override
  String get remindDeadlineHint =>
      'At 20:00 the day before. Agenda tasks have their own reminder times.';

  @override
  String backupImportTasks(Object p0) {
    return 'Your agenda tasks will be replaced by the $p0 in the backup.';
  }

  @override
  String get featureWidgetsTitle => 'Home widgets';

  @override
  String get featureWidgetsSubtitle => 'Timetable cards and reminders';

  @override
  String get featureWidgetsBadge => 'Add to home';

  @override
  String get roomOnMap => 'Show on map';

  @override
  String get roomPreviousWeek => 'Previous week';

  @override
  String get roomNextWeek => 'Next week';

  @override
  String roomWeek(Object p0) {
    return 'Week $p0';
  }

  @override
  String get roomNoData =>
      'The school system has no timetable for this room this week';

  @override
  String get roomHint => 'Tap a class to see its teacher, weeks and groups';

  @override
  String get roomWholeWeek => 'Whole week';

  @override
  String roomNotOnMap(Object p0) {
    return '$p0 is not marked on the map';
  }

  @override
  String get featureJobsTitle => 'Jobs';

  @override
  String get featureJobsSubtitle => 'Fairs and openings on the school job site';

  @override
  String get featureJobsBadge => 'Fairs & talks';

  @override
  String get jobsFairs => 'Fairs';

  @override
  String get jobsTalks => 'Talks';

  @override
  String get jobsPositions => 'Openings';

  @override
  String get jobsNotices => 'Notices';

  @override
  String get studyRoomTitle => 'Study rooms';

  @override
  String get studyRoomSubtitle => 'Library floors 4 to 6, for three or more';

  @override
  String get studyRoomNote =>
      'This system has its own account: your campus card number, with an empty password at first. Change it after signing in. If it does not open, connect to the campus network.';

  @override
  String get networkMode => 'Network route';

  @override
  String get networkAuto => 'Automatic';

  @override
  String get networkAutoHint => 'Uses WebVPN when the school does not answer';

  @override
  String get networkDirect => 'Direct only';

  @override
  String get networkDirectHint => 'Always connects to the school directly';

  @override
  String get networkWebVpn => 'WebVPN only';

  @override
  String get networkWebVpnHint => 'Always goes through webvpn.njust.edu.cn';

  @override
  String get networkCheck => 'Check both routes';

  @override
  String get networkChecking => 'Checking…';

  @override
  String get networkNoAnswer => 'no answer';

  @override
  String networkAnswered(Object p0) {
    return 'works, $p0 ms';
  }

  @override
  String get courseDetailPlaceholder =>
      'Select a class to see its details here';

  @override
  String get networkDirectRoute => 'Direct';

  @override
  String get dormPower => 'Dorm electricity';

  @override
  String dormPowerOf(Object p0) {
    return 'Dorm electricity · $p0';
  }

  @override
  String get dormPowerChoose => 'Choose your room';

  @override
  String dormPowerKwh(Object p0) {
    return '$p0 kWh';
  }

  @override
  String dormPowerYuan(Object p0) {
    return '¥$p0';
  }

  @override
  String get dormPowerLoginHint => 'Sign in to see your dorm electricity';

  @override
  String get dormPowerNoMeter => 'No electricity meter was found for this room';

  @override
  String get dormPowerLowTitle => 'Dorm electricity is low';

  @override
  String dormPowerLowBody(Object p0, Object p1) {
    return '$p0 has $p1 left. Remember to top up.';
  }

  @override
  String get dormPowerLowHint => 'Running low. Remember to top up.';

  @override
  String dormPowerMeterTime(Object p0) {
    return 'Meter read at $p0';
  }

  @override
  String get dormBuilding => 'Building';

  @override
  String get dormFloor => 'Floor';

  @override
  String get dormRoom => 'Room';

  @override
  String get dormNanjing => 'Nanjing';

  @override
  String get dormJiangyin => 'Jiangyin';

  @override
  String get dormAccount => 'Dormitory number';

  @override
  String get dormAccountHint =>
      'As at yff.njust.edu.cn, e.g. 10103, 教师公寓01103 or 诚意楼A102';

  @override
  String get dormPowerQuery => 'Look up';

  @override
  String get dormPowerAlert => 'Low electricity alert';

  @override
  String dormPowerAlertHint(Object p0) {
    return 'Notifies you once below $p0, and again after a top-up';
  }

  @override
  String get dormPowerNeedsSync => 'Alerts need automatic background sync';

  @override
  String get lostFoundPublish => 'Post';

  @override
  String get lostFoundPublishTitle => 'New lost & found post';

  @override
  String get lostFoundMine => 'My posts';

  @override
  String lostFoundMineEmpty(Object p0) {
    return 'You have not posted any “$p0” yet';
  }

  @override
  String get lostFoundFieldTitle => 'Title';

  @override
  String get lostFoundFieldType => 'Type of item';

  @override
  String get lostFoundFieldDescription => 'Description';

  @override
  String get lostFoundFieldPlace => 'Where to collect it';

  @override
  String get lostFoundPlaceDefault => 'Contact me to collect it';

  @override
  String get lostFoundFieldName => 'Contact person';

  @override
  String get lostFoundFieldContactType => 'Contact by';

  @override
  String get lostFoundFieldContact => 'Number or account';

  @override
  String get lostFoundFieldCardName => 'Name on the card (optional)';

  @override
  String get lostFoundFieldCardNumber =>
      'Card number (optional, last four digits are enough)';

  @override
  String get lostFoundRequired => 'Required';

  @override
  String get lostFoundPublishHint =>
      'Everyone at the university will see your contact details. Photos can only be added on the website.';

  @override
  String get lostFoundPublishConfirm => 'Post this?';

  @override
  String lostFoundPublishConfirmBody(Object p0, Object p1) {
    return '“$p0” and your contact $p1 will be visible to the whole university.';
  }

  @override
  String get lostFoundPublished => 'Posted. You can find it in My posts.';

  @override
  String get lostFoundPublishFailed =>
      'The school did not accept the post. Try again later or use the website.';

  @override
  String get lostFoundPublishUnclear =>
      'No confirmation came back. Check My posts before trying again, so that it is not posted twice.';

  @override
  String lostFoundDeleteConfirm(Object p0) {
    return 'Delete “$p0”?';
  }

  @override
  String get lostFoundDeleteBody => 'This cannot be undone.';

  @override
  String get lostFoundDeleted => 'Deleted';

  @override
  String get lostFoundDeleteFailed => 'Could not delete it. Try again later.';

  @override
  String get featureConsultingTitle => 'Ask the school';

  @override
  String get featureConsultingSubtitle => 'Questions to its offices';

  @override
  String get featureConsultingBadge => 'Ask & read';

  @override
  String get featureNoticesTitle => 'Academic notices';

  @override
  String get featureNoticesSubtitle => 'From the academic office';

  @override
  String get featureNoticesBadge => 'Notices & news';

  @override
  String get featureTutorsTitle => 'Supervisors';

  @override
  String get featureTutorsSubtitle => 'Search all colleges';

  @override
  String get featureTutorsBadge => 'Search & stats';

  @override
  String get consultingAll => 'Browse';

  @override
  String get consultingMine => 'Mine';

  @override
  String get consultingAsk => 'Ask';

  @override
  String get consultingSearchHint => 'Search questions';

  @override
  String get consultingAnyOption => 'All';

  @override
  String get consultingZone => 'Office';

  @override
  String get consultingType => 'Type';

  @override
  String get consultingState => 'Status';

  @override
  String get consultingAnswered => 'Answered';

  @override
  String get consultingUnanswered => 'Open';

  @override
  String get consultingTypeQuestion => 'Question';

  @override
  String get consultingTypeSuggestion => 'Suggestion';

  @override
  String get consultingTypePraise => 'Praise';

  @override
  String get consultingTypeComplaint => 'Complaint';

  @override
  String consultingTotal(Object p0) {
    return '$p0 in total';
  }

  @override
  String get consultingNone => 'Nothing found';

  @override
  String get consultingMineNone => 'You have not asked anything yet';

  @override
  String get consultingNeedsLogin => 'Sign in to see the questions';

  @override
  String consultingReplyLine(Object p0, Object p1) {
    return '$p0: $p1';
  }

  @override
  String get consultingDetail => 'Question';

  @override
  String get consultingText => 'Question';

  @override
  String get consultingWish => 'What should happen';

  @override
  String get consultingFirstReply => 'First reply';

  @override
  String get consultingReply => 'Reply';

  @override
  String get consultingNoReply => 'No reply yet';

  @override
  String get consultingPicturesOnSite => 'See the pictures on the site';

  @override
  String get consultingPhotosFailed => 'The pictures could not be loaded';

  @override
  String get consultingRules => 'Rules';

  @override
  String get consultingAgree => 'I have read and agree';

  @override
  String consultingAgreeIn(Object p0) {
    return 'Please read first ($p0 s)';
  }

  @override
  String get consultingPublicTitle => 'Before you ask';

  @override
  String get consultingPublicHint =>
      'You ask under your real name. Anyone signed in can read the question and the reply, and the school site also shows your name and student number. Leave out private details.';

  @override
  String get consultingWarned =>
      'The school has a warning for your account. Confirm it on the school site first.';

  @override
  String get consultingZoneRequired => 'Choose an office';

  @override
  String get consultingFieldTitle => 'Title';

  @override
  String get consultingFieldPhone => 'Phone number';

  @override
  String get consultingNotice => 'Let the school notify me';

  @override
  String get consultingAskHint =>
      'To attach pictures, ask on the school site (top right).';

  @override
  String get consultingSend => 'Send';

  @override
  String consultingConfirm(Object p0) {
    return 'Send to “$p0”?';
  }

  @override
  String get consultingSent => 'Sent';

  @override
  String get consultingRefused =>
      'The school did not accept it. Try again later.';

  @override
  String get consultingUnclear =>
      'No confirmation arrived, but it may have been sent. Check “Mine” before asking again.';

  @override
  String get noticesStudents => 'Students';

  @override
  String get noticesTeachers => 'Teachers';

  @override
  String get noticesNews => 'News';

  @override
  String get noticesColleges => 'Colleges';

  @override
  String get noticesPrevious => 'Previous';

  @override
  String get noticesNext => 'Next';

  @override
  String noticesTotal(Object p0, Object p1, Object p2) {
    return '$p0 in total · page $p1 of $p2';
  }

  @override
  String noticesPublished(Object p0) {
    return 'Published $p0';
  }

  @override
  String get noticesPdf => 'Open the PDF';

  @override
  String get noticesNone => 'Nothing here';

  @override
  String get tutorStats => 'Statistics';

  @override
  String get tutorSearchHint => 'Name, college or field';

  @override
  String get tutorKind => 'Who';

  @override
  String get tutorKindAll => 'Supervisors';

  @override
  String get tutorKindDoctoral => 'Doctoral';

  @override
  String get tutorKindEveryone => 'All teachers';

  @override
  String get tutorCollege => 'College';

  @override
  String get tutorCareer => 'Title';

  @override
  String get tutorAnyOption => 'Any';

  @override
  String get tutorDoctoral => 'Doctoral';

  @override
  String get tutorMaster => 'Master';

  @override
  String tutorTotal(Object p0) {
    return '$p0 people';
  }

  @override
  String get tutorNone => 'Nobody found';

  @override
  String get tutorNoProfile => 'This page is still empty';

  @override
  String get tutorCourses => 'Courses this term';

  @override
  String get tutorByCollege => 'By college';

  @override
  String get tutorByCollegeHint => 'Tap a college to list its supervisors';

  @override
  String get tutorByCareer => 'By title';

  @override
  String tutorCounts(Object p0, Object p1) {
    return '$p0, $p1 doctoral';
  }

  @override
  String get tutorOther => 'Not given';

  @override
  String get tutorStatsSource =>
      'Counted from the personal pages teachers fill in themselves, so some may be missing. The graduate school publishes who may take students each year.';

  @override
  String get teacherQStats => 'Statistics';

  @override
  String get teacherQStatCourses => 'Courses';

  @override
  String get teacherQStatTeachers => 'Teachers';

  @override
  String get teacherQStatSections => 'Sections';

  @override
  String get teacherQStatBusiest => 'Busiest day';

  @override
  String teacherQStatSectionCount(Object p0) {
    return '$p0 sections';
  }

  @override
  String labTaskSummary(Object p0, Object p1, Object p2) {
    return '$p0 labs · $p1 done · $p2 hours';
  }

  @override
  String labGradeSummary(Object p0, Object p1, Object p2) {
    return '$p0 labs · $p1 graded · $p2 hours';
  }

  @override
  String get jobsOnSite => 'Openings';

  @override
  String get jobsSearchHint => 'Search employers';

  @override
  String get jobsNeedsLogin => 'Sign in to see fairs and talks';

  @override
  String get jobsNone => 'Nothing found';

  @override
  String jobsTotal(Object p0) {
    return '$p0 in total';
  }

  @override
  String get jobsOver => 'Over';

  @override
  String get jobsToday => 'Today';

  @override
  String jobsInDays(Object p0) {
    return 'In $p0 days';
  }

  @override
  String get jobsAddToAgenda => 'Add to the agenda';

  @override
  String jobsContact(Object p0) {
    return 'Contact: $p0';
  }

  @override
  String get dormKindStudent => 'Students';

  @override
  String get dormKindTeacher => 'Teachers';

  @override
  String get dormKindYouth => 'Young staff';

  @override
  String get dormBuildingNumber => 'Building no.';

  @override
  String get dormBuildingName => 'Building name';

  @override
  String dormExample(Object p0) {
    return 'e.g. $p0';
  }

  @override
  String get dormWholeNumber => 'Type the whole number';

  @override
  String dormPowerQueryOf(Object p0) {
    return 'Look up $p0';
  }

  @override
  String get dormPowerAdd => 'Add a room';

  @override
  String dormPowerFull(Object p0) {
    return 'At most $p0 rooms';
  }

  @override
  String get dormPowerRemove => 'Remove';

  @override
  String dormPowerRemoveOf(Object p0) {
    return 'Remove $p0?';
  }

  @override
  String get dormPowerRemoveHint =>
      'It is only no longer shown here. The electricity account stays as it is.';

  @override
  String get settingsDiagnosticSubtitle =>
      'Copy it for the developer when something goes wrong';

  @override
  String get selectionSelect => 'Select';

  @override
  String get selectionDrop => 'Drop';

  @override
  String get selectionSelectAsk => 'Select this class?';

  @override
  String get selectionDropAsk => 'Drop this class?';

  @override
  String get selectionDropWarning =>
      'Someone else may take the place, so you may not get it back.';

  @override
  String selectionConflict(Object p0) {
    return 'Clashes with $p0';
  }

  @override
  String get selectionTimeUnknown =>
      'The time could not be read. Please check for clashes yourself';

  @override
  String get selectionSameCourse => 'You already have this course';

  @override
  String get selectionSelected => 'Selected';

  @override
  String get selectionDropped => 'Dropped';

  @override
  String get selectionRefused => 'JWC did not accept this';

  @override
  String get selectionNotSent =>
      'Your sign-in had expired, so nothing was changed. Please try again.';

  @override
  String get selectionUnknown =>
      'No answer from JWC, so the result is unknown. Refresh and check your selected classes.';

  @override
  String get selectionUnknownListed =>
      'No answer from JWC. A new check shows that you have this class.';

  @override
  String get selectionUnknownNotListed =>
      'No answer from JWC. A new check shows that you do not have this class.';

  @override
  String get selectionStale =>
      'The lists may be out of date. Refresh before you go on.';

  @override
  String get selectionNeedsLogin => 'Sign in to see the classes';

  @override
  String get selectionNoneOffered =>
      'There is nothing for you to select in this round now';

  @override
  String get selectionNoneSelected => 'No classes selected yet';

  @override
  String get selectionNoMatch => 'No matching classes';

  @override
  String selectionTabOffered(Object p0) {
    return 'Available $p0';
  }

  @override
  String selectionTabMine(Object p0) {
    return 'Selected $p0';
  }

  @override
  String selectionCredits(Object p0) {
    return '$p0 credits selected';
  }

  @override
  String selectionCreditOf(Object p0) {
    return '$p0 credits';
  }

  @override
  String get selectionSearchHint => 'Course, teacher, department or code';

  @override
  String get selectionNoConflict => 'Hide clashes';

  @override
  String selectionCount(Object p0) {
    return '$p0 classes';
  }

  @override
  String selectionRemaining(Object p0) {
    return '$p0 places left';
  }

  @override
  String get selectionCannotDrop => 'Cannot be dropped';

  @override
  String get selectionCannotSelect => 'Cannot be selected';

  @override
  String get selectionSlow =>
      'JWC is slow while selection is open. This can take about a minute';

  @override
  String get selectionSending =>
      'Working on it. JWC is slow, so please stay on this page';

  @override
  String get selectionBusy =>
      'JWC is too busy to answer. Please try again later';

  @override
  String get scoresTabPlan => 'Degree plan';

  @override
  String get planNeedsLogin => 'Sign in to see your degree plan';

  @override
  String get planLoading =>
      'Reading your degree plan. This can take some seconds';

  @override
  String get planNetworkError =>
      'Could not reach JWC. Check your network and try again.';

  @override
  String get planFailed =>
      'Could not read the degree plan. Please try again later.';

  @override
  String get planEmpty => 'JWC has no degree plan for you yet';

  @override
  String get planOverview => 'Credits';

  @override
  String get planEarned => 'Earned';

  @override
  String get planRequiredDone => 'Required done';

  @override
  String get planInProgress => 'In progress';

  @override
  String get planRequired => 'Required';

  @override
  String planTally(Object p0, Object p1, Object p2, Object p3) {
    return '$p0/$p1 courses · $p2/$p3 credits';
  }

  @override
  String planRemaining(Object p0, Object p1, Object p2, Object p3) {
    return 'In progress: $p0 ($p1 credits), not taken: $p2 ($p3 credits)';
  }

  @override
  String planNotPassed(Object p0, Object p1) {
    return 'Not passed: $p0 ($p1 credits)';
  }

  @override
  String planGpa(Object p0) {
    return 'GPA of degree courses: $p0 (from JWC)';
  }

  @override
  String planMismatch(Object p0) {
    return 'JWC counts $p0 earned credits, which differs from your grades here. JWC decides.';
  }

  @override
  String get planElectives => 'Electives';

  @override
  String get planGeneral => 'General electives (with courses outside the plan)';

  @override
  String get planMajor => 'Major electives';

  @override
  String get planLimited => 'Limited electives';

  @override
  String planCredits(Object p0) {
    return '$p0 credits';
  }

  @override
  String planOfGoal(Object p0, Object p1, Object p2) {
    return '$p0/$p1 credits · $p2 to go';
  }

  @override
  String planGoalMet(Object p0, Object p1) {
    return '$p0/$p1 credits · complete';
  }

  @override
  String planLimitedInfo(Object p0, Object p1, Object p2) {
    return '$p0 taken ($p1 credits) of $p2 offered';
  }

  @override
  String get planSetGoals => 'Set required credits';

  @override
  String get planGoalsHint =>
      'Each major requires different credits, and JWC does not list them. Enter those of your degree programme, or leave them empty.';

  @override
  String get planGoalInvalid => 'Enter a number from 0 to 200';

  @override
  String get planByNature => 'By nature';

  @override
  String get planByTerm => 'By term';

  @override
  String get planUnclassified => 'No nature given';

  @override
  String get planCourses => 'Courses';

  @override
  String get planSearchHint => 'Course name or number';

  @override
  String get planPassed => 'Passed';

  @override
  String get planCurrent => 'In progress';

  @override
  String get planFailedStatus => 'Not passed';

  @override
  String get planOpen => 'Not taken';

  @override
  String get planOptional => 'Optional';

  @override
  String get planNoMatch => 'No courses match';

  @override
  String get planNote =>
      'Courses and natures come from JWC. Electives are a choice, not all are needed. Your school decides on graduation.';

  @override
  String get planReload => 'Read again';
}
