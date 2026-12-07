// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Umuhanda Academy';

  @override
  String get navHome => 'Home';

  @override
  String get navLessons => 'Lessons';

  @override
  String get navExams => 'Exams';

  @override
  String get navAccount => 'Account';

  @override
  String get language => 'Language';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get logIn => 'Log in';

  @override
  String get logOut => 'Log out';

  @override
  String get logOutNote => 'Removes your login from this phone.';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get signInHint => 'Log in with the phone number on your account.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneRequired => 'Enter your phone number.';

  @override
  String get phoneInvalid =>
      'Enter a 10-digit number starting with 073, 078 or 079.';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'From our SMS, or the one you chose';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get passwordBySms => 'After you pay, we send your password by SMS.';

  @override
  String forgotPassword(String phone) {
    return 'Forgot your password? Call $phone';
  }

  @override
  String callSupport(String phone) {
    return 'Support: $phone';
  }

  @override
  String get errorNoAccount => 'No account uses this number.';

  @override
  String get errorWrongPassword => 'Wrong password. Try again.';

  @override
  String get errorTooManyAttempts =>
      'Too many attempts. Wait a minute, then try again.';

  @override
  String get errorOffline => 'Check your internet connection and try again.';

  @override
  String get errorServer => 'The server had a problem. Try again later.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorDeviceClock =>
      'Check the date and time on your phone, then try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get offlineTitle => 'No internet connection';

  @override
  String get loadFailedTitle => 'Could not load';

  @override
  String get refreshFailed => 'Could not refresh. Showing earlier information.';

  @override
  String get loading => 'Loading';

  @override
  String get close => 'Close';

  @override
  String get sessionEnded => 'Your session ended. Log in again.';

  @override
  String get greeting => 'Hello';

  @override
  String streakDays(int days) {
    return '$days-day streak';
  }

  @override
  String get attemptsLeft => 'Exam attempts left';

  @override
  String accessEnds(String date) {
    return 'Access ends $date';
  }

  @override
  String get noExamAccess => 'No active exam access';

  @override
  String planUntil(String plan, String date) {
    return '$plan until $date';
  }

  @override
  String get noLessonPlan => 'No lesson plan';

  @override
  String get statExams => 'Exams';

  @override
  String get statPassed => 'Passed';

  @override
  String get statAverage => 'Average';

  @override
  String get statBest => 'Best';

  @override
  String get statsCaption => 'From your last 10 exams';

  @override
  String get recentExams => 'Recent exams';

  @override
  String get noExamsTitle => 'No exams yet';

  @override
  String get noExamsMessage =>
      'Your results appear here after your first exam.';

  @override
  String get passed => 'Passed';

  @override
  String get notPassed => 'Not passed';

  @override
  String get allCategories => 'All';

  @override
  String lessonsCompleted(int done, int total) {
    return '$done of $total lessons completed';
  }

  @override
  String get logInForLessons => 'Log in to open your lessons.';

  @override
  String get noLessonsTitle => 'No lessons found';

  @override
  String get statusLocked => 'Locked';

  @override
  String get statusNotStarted => 'Not started';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get tierFree => 'Free';

  @override
  String get lockedTitle => 'This lesson is locked';

  @override
  String get lockedMessage =>
      'Your plan does not include this lesson, or it has ended.';

  @override
  String get lockedGuestMessage =>
      'Log in to see whether your plan includes this lesson.';

  @override
  String get playerComingTitle => 'Lesson player not available yet';

  @override
  String get playerComingMessage =>
      'Watching lessons in the app is still being built.';

  @override
  String get heroTitle => 'Get ready to take your provisional driving exam.';

  @override
  String get heroDesc =>
      'Practise 20 questions in 20 minutes and learn the road rules.';

  @override
  String get faqTitle => 'Questions';

  @override
  String get faqRefundQuestion => 'Can I get a refund?';

  @override
  String get faqRefundAnswer =>
      'If you run into an issue within 2 hours of paying and haven\'t used the system, you can request a refund by calling +250786105077.';

  @override
  String get faqExamQuestion => 'When can I take the exams?';

  @override
  String get faqExamAnswer =>
      'Exams are available 24/7. You can start an exam whenever you like.';

  @override
  String get plansTitle => 'Plans';

  @override
  String get plansEmpty => 'No plans available right now.';

  @override
  String get planExams => 'Exams only';

  @override
  String get planBundles => 'Lessons and exams';

  @override
  String get taglineExam => 'Exams only';

  @override
  String get taglineLearning => 'Full lessons';

  @override
  String get taglineBundle => 'Exams and lessons';

  @override
  String get mostPopular => 'MOST POPULAR';

  @override
  String get promotion => 'PROMOTION';

  @override
  String get buyNow => 'Buy now';

  @override
  String priceRwf(String amount) {
    return '$amount RWF';
  }

  @override
  String get buyOrRenew => 'Buy or renew a plan';

  @override
  String get viewPlans => 'See plans';

  @override
  String get noAccountSeePlans => 'No account yet? See plans';

  @override
  String get linkFailed => 'Your phone could not open this.';

  @override
  String get buyPlanTitle => 'Buy a plan';

  @override
  String get planUnavailable => 'This plan is no longer available';

  @override
  String get stageDetails => 'Details';

  @override
  String get stagePay => 'Pay';

  @override
  String get stageConfirm => 'Confirm';

  @override
  String get payPhoneLabel => 'MTN number you will pay from';

  @override
  String get payPhoneInvalid =>
      'Enter an MTN number: 10 digits starting with 078 or 079.';

  @override
  String get momoNameLabel => 'Name on your MoMo account';

  @override
  String get momoNameRequired => 'Enter the name on your MoMo account.';

  @override
  String get payingForAccount => 'Paying for your account';

  @override
  String mtnRequired(String phone) {
    return 'MoMo needs an MTN number (078 or 079), and your account uses another. Call $phone.';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String dialInstruction(String phone) {
    return 'Dial this code from $phone';
  }

  @override
  String get openDialer => 'Open phone dialer';

  @override
  String get dialerFailed =>
      'The dialer did not open. Copy the code and dial it yourself.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get codeCopied => 'Code copied';

  @override
  String checkRecipient(String name) {
    return 'Check that the name shown is $name.';
  }

  @override
  String get approvePin =>
      'Confirm with your MoMo PIN. This app never asks for it.';

  @override
  String get havePaid => 'I have paid';

  @override
  String get changeDetails => 'Back to details';

  @override
  String notReceived(String phone) {
    return 'No payment received yet. Wait about 30 seconds and check again. If you were charged, call $phone.';
  }

  @override
  String get confirmedTitle => 'Payment received';

  @override
  String get confirmedMessage => 'Your new access is active.';

  @override
  String get goToExams => 'Go to exams';

  @override
  String get smsTitle => 'Payment received';

  @override
  String smsHelp(String phone) {
    return 'Nothing after a few minutes? Call $phone';
  }

  @override
  String get showCodeAgain => 'Show the code again';

  @override
  String get examReady => 'Ready for the exam?';

  @override
  String get examQuestions => 'Questions';

  @override
  String get examMinutes => 'Minutes';

  @override
  String get examPassMark => 'To pass';

  @override
  String get examRuleOneAnswer =>
      'Each question has exactly one correct answer.';

  @override
  String get examRuleChange => 'You can change your answers before submitting.';

  @override
  String get examRuleSubmit =>
      'Once you submit, you can\'t change your answers.';

  @override
  String get examInAppSoon =>
      'Taking exams in the app is being built. For now, use the website.';

  @override
  String get openWebsite => 'Open the website';

  @override
  String moreFeatures(int count) {
    return '+$count more';
  }

  @override
  String get showLess => 'Show less';

  @override
  String get forgotPasswordLink => 'Forgot your password?';

  @override
  String get errorInvalidCredentials => 'Wrong phone number or password.';

  @override
  String get errorAccountDisabled =>
      'This account is not active. Please contact support.';

  @override
  String get errorDeviceBlocked =>
      'This phone is blocked. Please contact support.';

  @override
  String get errorPurchasesNotAvailable =>
      'Buying is not available in the app yet. Plans are managed on our website.';

  @override
  String get deviceLimitTitle => 'Too many phones';

  @override
  String get deviceLimitBody =>
      'Your account is logged in on the maximum number of phones. Choose one to remove, then log in on this phone.';

  @override
  String get deviceRemoveAndLogIn => 'Remove and log in';

  @override
  String deviceLastSeen(String date) {
    return 'Last used $date';
  }

  @override
  String get deviceUnnamed => 'Android phone';

  @override
  String get cancel => 'Cancel';

  @override
  String get recoverTitle => 'Reset your password';

  @override
  String get recoverIntro =>
      'Enter your phone number. We will send you a 6-digit code by SMS.';

  @override
  String get recoverSend => 'Send code';

  @override
  String recoverCodeSent(String phone) {
    return 'We sent a code to $phone. It works once and expires in 10 minutes.';
  }

  @override
  String get recoverCodeLabel => '6-digit code';

  @override
  String get recoverNewPasswordLabel => 'New password';

  @override
  String get recoverNewPasswordHint => 'At least 8 characters';

  @override
  String get recoverSave => 'Save password';

  @override
  String get recoverDone => 'Password saved. Log in with your new password.';

  @override
  String get recoverBackToLogin => 'Back to log in';

  @override
  String get errorCodeInvalid => 'That code is not right.';

  @override
  String get errorCodeExpired => 'That code has expired. Ask for a new one.';

  @override
  String get errorCodeLocked => 'Too many wrong codes. Ask for a new one.';

  @override
  String get errorWeakPassword => 'Use at least 8 characters.';

  @override
  String get errorWaitMoment => 'Please wait a moment before asking again.';

  @override
  String get codeRequired => 'Enter the 6-digit code.';

  @override
  String get devicesTitle => 'My phones';

  @override
  String get devicesIntro =>
      'These phones are logged in to your account. Remove any you do not use or do not recognise.';

  @override
  String get deviceThisPhone => 'This phone';

  @override
  String get deviceRemove => 'Remove';

  @override
  String get deviceRemoveConfirm => 'Remove this phone? It will be logged out.';

  @override
  String get devicesEmpty => 'No phones found.';

  @override
  String get myPlanTitle => 'My plan and payments';

  @override
  String get examCreditsTitle => 'Exam attempts';

  @override
  String validUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get learningPlanTitle => 'Lessons plan';

  @override
  String get noLearningPlan => 'You are on the free lessons.';

  @override
  String get paymentHistoryTitle => 'Payment history';

  @override
  String get paymentsEmpty => 'No payments yet.';

  @override
  String get paymentConfirmed => 'Confirmed';

  @override
  String get paymentUnderReview => 'Under review';

  @override
  String get paymentRejected => 'Rejected';

  @override
  String invoiceNumber(String number) {
    return 'Invoice $number';
  }

  @override
  String get manageOnWebsite =>
      'Plans and payments are managed on our website. Your plan appears here after you pay.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications.';

  @override
  String notifPaymentConfirmed(String plan) {
    return 'Payment received: $plan';
  }

  @override
  String notifNewDevice(String device) {
    return 'A new phone logged in to your account: $device';
  }

  @override
  String get notifPasswordChanged => 'Your password was changed.';

  @override
  String notifExamPassed(int score, int total) {
    return 'Exam result: $score out of $total. You passed.';
  }

  @override
  String notifExamFailed(int score, int total) {
    return 'Exam result: $score out of $total. You did not pass.';
  }

  @override
  String get notifUnknown => 'New notification';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get updateRequiredTitle => 'Please update the app';

  @override
  String get updateRequiredBody =>
      'This version is no longer supported. Update Umuhanda Academy from Google Play to continue.';

  @override
  String get navMyPlan => 'My plan and payments';

  @override
  String get navDevices => 'My phones';

  @override
  String get navNotifications => 'Notifications';

  @override
  String attemptsLeftCount(int count) {
    return '$count attempts left';
  }

  @override
  String get noExamAttempts => 'You have no exam attempts.';

  @override
  String get examHubIntro =>
      '20 questions, 20 minutes. You need 12 right to pass.';

  @override
  String get examStart => 'Start exam';

  @override
  String get examStartNeedsAttempts =>
      'You have no exam attempts left. Plans are managed on our website.';

  @override
  String get examStartNeedsSignIn => 'Log in to take an exam.';

  @override
  String get examStartNeedsInternet =>
      'Starting an exam needs an internet connection.';

  @override
  String get examResume => 'Resume your exam';

  @override
  String get examPastResults => 'Past results';

  @override
  String get examHistoryEmpty => 'No exams taken yet.';

  @override
  String get examAttemptsNote => 'Starting an exam uses one attempt.';

  @override
  String examQuestionOf(int n, int total) {
    return 'Question $n of $total';
  }

  @override
  String examTimeLeft(String time) {
    return '$time left';
  }

  @override
  String get examPrevious => 'Previous';

  @override
  String get examNext => 'Next';

  @override
  String get examFinish => 'Finish';

  @override
  String get examSubmitTitle => 'Submit your answers?';

  @override
  String examSubmitBody(int answered, int total) {
    return '$answered of $total answered. You cannot change them after.';
  }

  @override
  String get examSubmit => 'Submit';

  @override
  String get examKeepGoing => 'Keep going';

  @override
  String get examQuestionList => 'Questions';

  @override
  String get examImageUnavailable => 'The picture could not be loaded.';

  @override
  String get examTimeUp => 'Time is up. Your answers are being sent.';

  @override
  String get examLeaveTitle => 'Leave the exam?';

  @override
  String get examLeaveBody =>
      'Your answers are saved on this phone and the clock keeps running. You can come back from the Exams page.';

  @override
  String get examLeave => 'Leave';

  @override
  String get errorExamAccessDenied =>
      'You have no exam attempts left, or your access has ended.';

  @override
  String get errorExamExpired => 'The time for this exam ran out.';

  @override
  String get errorExamClosed => 'This exam is already finished.';

  @override
  String get resultTitle => 'Your result';

  @override
  String get resultPassed => 'You passed';

  @override
  String get resultFailed => 'You did not pass';

  @override
  String resultScore(int score, int total) {
    return '$score out of $total';
  }

  @override
  String get resultPassMark => 'Pass mark: 12 out of 20';

  @override
  String get resultReview => 'Review your answers';

  @override
  String get resultYourAnswer => 'Your answer';

  @override
  String get resultCorrectAnswer => 'Correct answer';

  @override
  String get resultNoAnswer => 'No answer';

  @override
  String get resultCorrect => 'Correct';

  @override
  String get resultWrong => 'Wrong';

  @override
  String get explanationTitle => 'Explanation';

  @override
  String get explanationWarning =>
      'Choosing an answer shows the explanation. You cannot change it after.';

  @override
  String get explanationFinal => 'Your answer is now final.';

  @override
  String get explanationShow => 'Show explanation';

  @override
  String get explanationLoading => 'Getting the explanation';

  @override
  String get offlineBanner =>
      'You are offline. Saved lessons and offline exams still work.';

  @override
  String get offlineSectionTitle => 'Exams without internet';

  @override
  String get offlineSectionIntro =>
      'Get exams ready now, take them later without internet. They use your attempts straight away.';

  @override
  String get offlinePrepare => 'Get exams ready for offline';

  @override
  String get offlinePreparing => 'Getting exams ready…';

  @override
  String offlineReady(int count) {
    return '$count exams ready';
  }

  @override
  String offlineUseBefore(String date) {
    return 'Take them before $date';
  }

  @override
  String get offlineTake => 'Take an offline exam';

  @override
  String get offlineSaved =>
      'Saved. Your result appears when you are back online.';

  @override
  String get offlineNoneReady => 'No offline exams ready.';

  @override
  String get offlineWaitingResult => 'Waiting to be sent';

  @override
  String get offlineNeedsRegisteredPhone =>
      'Offline exams need you to be logged in on this phone.';

  @override
  String get errorPackAlreadyIssued =>
      'You already have offline exams to finish. Take them first.';

  @override
  String syncWaiting(int count) {
    return '$count waiting to be sent';
  }

  @override
  String get syncNow => 'Send now';

  @override
  String get syncSending => 'Sending…';

  @override
  String get syncRejectedTitle => 'Could not be accepted';

  @override
  String syncRejectedExam(String reason) {
    return 'An offline exam could not be accepted: $reason';
  }

  @override
  String get syncDismiss => 'Dismiss';

  @override
  String get syncReasonExpired => 'it was not sent in time';

  @override
  String get syncReasonUsed => 'it was already sent';

  @override
  String get syncReasonOther => 'the server refused it';

  @override
  String syncLogoutWarning(int count) {
    return '$count offline exams are not sent yet. Log in on this phone later to send them.';
  }

  @override
  String get lessonVideoNeedsInternet =>
      'Videos need an internet connection. Your saved files still work.';

  @override
  String get lessonWatchedLabel => 'Watched';

  @override
  String get lessonMarkWatched => 'Mark as watched';

  @override
  String get lessonVideoUnavailable => 'This lesson has no video.';

  @override
  String get lessonFilesTitle => 'Study files';

  @override
  String get lessonNoFiles => 'No files for this lesson.';

  @override
  String get fileDownload => 'Save on this phone';

  @override
  String get fileSaved => 'Saved on this phone';

  @override
  String get fileOpen => 'Open';

  @override
  String get fileRemove => 'Remove from this phone';

  @override
  String get fileDownloading => 'Saving…';

  @override
  String get fileNeedsInternet => 'Connect to the internet to save this file.';

  @override
  String fileSizeKb(String kb) {
    return '$kb KB';
  }

  @override
  String get errorFileOpen => 'No app on this phone can open this file.';

  @override
  String get lessonOpen => 'Open lesson';

  @override
  String get paidHasPassword =>
      'We sent a new password to your phone by SMS. Log in with it to see your access.';

  @override
  String paidPasswordSent(String phone) {
    return 'We sent your password to $phone by SMS. Use it to log in another time.';
  }

  @override
  String get errorNotAvailableYet =>
      'This is not available on the server yet. Please try again later.';
}
