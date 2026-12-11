import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_rw.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('fr'),
    Locale('rw'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Umuhanda Academy'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get navLessons;

  /// No description provided for @navExams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get navExams;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageNotInPlan.
  ///
  /// In en, this message translates to:
  /// **'Not in your plan'**
  String get languageNotInPlan;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @logOutNote.
  ///
  /// In en, this message translates to:
  /// **'Removes your login from this phone.'**
  String get logOutNote;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @signInHint.
  ///
  /// In en, this message translates to:
  /// **'Use your account phone number.'**
  String get signInHint;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneLabel;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number.'**
  String get phoneRequired;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'10 digits: 073, 078 or 079.'**
  String get phoneInvalid;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'From SMS, or your own'**
  String get passwordHint;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordRequired;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @passwordBySms.
  ///
  /// In en, this message translates to:
  /// **'Password comes by SMS after payment.'**
  String get passwordBySms;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password? Call {phone}'**
  String forgotPassword(String phone);

  /// No description provided for @callSupport.
  ///
  /// In en, this message translates to:
  /// **'Support: {phone}'**
  String callSupport(String phone);

  /// No description provided for @errorNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account uses this number.'**
  String get errorNoAccount;

  /// No description provided for @errorWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password. Try again.'**
  String get errorWrongPassword;

  /// No description provided for @errorTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute.'**
  String get errorTooManyAttempts;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'Check your internet.'**
  String get errorOffline;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Server problem. Try later.'**
  String get errorServer;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorDeviceClock.
  ///
  /// In en, this message translates to:
  /// **'Check your phone\'s date and time.'**
  String get errorDeviceClock;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get offlineTitle;

  /// No description provided for @loadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get loadFailedTitle;

  /// No description provided for @refreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh. Showing earlier information.'**
  String get refreshFailed;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Log in again.'**
  String get sessionEnded;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{days}-day streak'**
  String streakDays(int days);

  /// No description provided for @attemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'Exam attempts left'**
  String get attemptsLeft;

  /// No description provided for @accessEnds.
  ///
  /// In en, this message translates to:
  /// **'Access ends {date}'**
  String accessEnds(String date);

  /// No description provided for @noExamAccess.
  ///
  /// In en, this message translates to:
  /// **'No active exam access'**
  String get noExamAccess;

  /// No description provided for @planUntil.
  ///
  /// In en, this message translates to:
  /// **'{plan} until {date}'**
  String planUntil(String plan, String date);

  /// No description provided for @statExams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get statExams;

  /// No description provided for @statPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get statPassed;

  /// No description provided for @statAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get statAverage;

  /// No description provided for @statBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get statBest;

  /// No description provided for @statsCaption.
  ///
  /// In en, this message translates to:
  /// **'From your last 10 exams'**
  String get statsCaption;

  /// No description provided for @recentExams.
  ///
  /// In en, this message translates to:
  /// **'Recent exams'**
  String get recentExams;

  /// No description provided for @noExamsTitle.
  ///
  /// In en, this message translates to:
  /// **'No exams yet'**
  String get noExamsTitle;

  /// No description provided for @noExamsMessage.
  ///
  /// In en, this message translates to:
  /// **'No results yet.'**
  String get noExamsMessage;

  /// No description provided for @passed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get passed;

  /// No description provided for @notPassed.
  ///
  /// In en, this message translates to:
  /// **'Not passed'**
  String get notPassed;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @lessonsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} lessons completed'**
  String lessonsCompleted(int done, int total);

  /// No description provided for @logInForLessons.
  ///
  /// In en, this message translates to:
  /// **'Log in to open your lessons.'**
  String get logInForLessons;

  /// No description provided for @noLessonsTitle.
  ///
  /// In en, this message translates to:
  /// **'No lessons found'**
  String get noLessonsTitle;

  /// No description provided for @statusLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get statusLocked;

  /// No description provided for @statusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get statusNotStarted;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @tierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tierFree;

  /// No description provided for @lockedTitle.
  ///
  /// In en, this message translates to:
  /// **'This lesson is locked'**
  String get lockedTitle;

  /// No description provided for @lockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Not in your plan, or it ended.'**
  String get lockedMessage;

  /// No description provided for @lockedGuestMessage.
  ///
  /// In en, this message translates to:
  /// **'Log in to check your plan.'**
  String get lockedGuestMessage;

  /// No description provided for @playerComingTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson player not available yet'**
  String get playerComingTitle;

  /// No description provided for @playerComingMessage.
  ///
  /// In en, this message translates to:
  /// **'Watching lessons in the app is still being built.'**
  String get playerComingMessage;

  /// No description provided for @heroTitle.
  ///
  /// In en, this message translates to:
  /// **'Get ready to take your provisional driving exam.'**
  String get heroTitle;

  /// No description provided for @heroDesc.
  ///
  /// In en, this message translates to:
  /// **'20 questions, 20 minutes. Learn road rules.'**
  String get heroDesc;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get faqTitle;

  /// No description provided for @faqRefundQuestion.
  ///
  /// In en, this message translates to:
  /// **'Can I get a refund?'**
  String get faqRefundQuestion;

  /// No description provided for @faqRefundAnswer.
  ///
  /// In en, this message translates to:
  /// **'If you run into an issue within 2 hours of paying and haven\'t used the system, you can request a refund by calling +250786105077.'**
  String get faqRefundAnswer;

  /// No description provided for @faqExamQuestion.
  ///
  /// In en, this message translates to:
  /// **'When can I take the exams?'**
  String get faqExamQuestion;

  /// No description provided for @faqExamAnswer.
  ///
  /// In en, this message translates to:
  /// **'Exams are available 24/7. You can start an exam whenever you like.'**
  String get faqExamAnswer;

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plansTitle;

  /// No description provided for @plansEmpty.
  ///
  /// In en, this message translates to:
  /// **'No plans available right now.'**
  String get plansEmpty;

  /// No description provided for @planExams.
  ///
  /// In en, this message translates to:
  /// **'Exams only'**
  String get planExams;

  /// No description provided for @planBundles.
  ///
  /// In en, this message translates to:
  /// **'Lessons and exams'**
  String get planBundles;

  /// No description provided for @taglineExam.
  ///
  /// In en, this message translates to:
  /// **'Exams only'**
  String get taglineExam;

  /// No description provided for @taglineLearning.
  ///
  /// In en, this message translates to:
  /// **'Full lessons'**
  String get taglineLearning;

  /// No description provided for @taglineBundle.
  ///
  /// In en, this message translates to:
  /// **'Exams and lessons'**
  String get taglineBundle;

  /// No description provided for @mostPopular.
  ///
  /// In en, this message translates to:
  /// **'MOST POPULAR'**
  String get mostPopular;

  /// No description provided for @promotion.
  ///
  /// In en, this message translates to:
  /// **'PROMOTION'**
  String get promotion;

  /// No description provided for @buyNow.
  ///
  /// In en, this message translates to:
  /// **'Buy now'**
  String get buyNow;

  /// No description provided for @priceRwf.
  ///
  /// In en, this message translates to:
  /// **'{amount} RWF'**
  String priceRwf(String amount);

  /// No description provided for @buyOrRenew.
  ///
  /// In en, this message translates to:
  /// **'Buy or renew a plan'**
  String get buyOrRenew;

  /// No description provided for @viewPlans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get viewPlans;

  /// No description provided for @noAccountSeePlans.
  ///
  /// In en, this message translates to:
  /// **'No account yet? See plans'**
  String get noAccountSeePlans;

  /// No description provided for @linkFailed.
  ///
  /// In en, this message translates to:
  /// **'Your phone could not open this.'**
  String get linkFailed;

  /// No description provided for @buyPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy a plan'**
  String get buyPlanTitle;

  /// No description provided for @planUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This plan is no longer available'**
  String get planUnavailable;

  /// No description provided for @stageDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get stageDetails;

  /// No description provided for @stagePay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get stagePay;

  /// No description provided for @stageConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get stageConfirm;

  /// No description provided for @payPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'MTN number you will pay from'**
  String get payPhoneLabel;

  /// No description provided for @payPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'MTN: 10 digits, 078 or 079.'**
  String get payPhoneInvalid;

  /// No description provided for @momoNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name on your MoMo account'**
  String get momoNameLabel;

  /// No description provided for @momoNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your MoMo name.'**
  String get momoNameRequired;

  /// No description provided for @payingForAccount.
  ///
  /// In en, this message translates to:
  /// **'Paying for your account'**
  String get payingForAccount;

  /// No description provided for @mtnRequired.
  ///
  /// In en, this message translates to:
  /// **'MoMo needs 078 or 079. Call {phone}.'**
  String mtnRequired(String phone);

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @dialInstruction.
  ///
  /// In en, this message translates to:
  /// **'Dial this code from {phone}'**
  String dialInstruction(String phone);

  /// No description provided for @openDialer.
  ///
  /// In en, this message translates to:
  /// **'Open phone dialer'**
  String get openDialer;

  /// No description provided for @dialerFailed.
  ///
  /// In en, this message translates to:
  /// **'Dialer did not open. Copy the code.'**
  String get dialerFailed;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @checkRecipient.
  ///
  /// In en, this message translates to:
  /// **'Check that the name shown is {name}.'**
  String checkRecipient(String name);

  /// No description provided for @approvePin.
  ///
  /// In en, this message translates to:
  /// **'Confirm with your MoMo PIN. This app never asks for it.'**
  String get approvePin;

  /// No description provided for @havePaid.
  ///
  /// In en, this message translates to:
  /// **'I have paid'**
  String get havePaid;

  /// No description provided for @changeDetails.
  ///
  /// In en, this message translates to:
  /// **'Back to details'**
  String get changeDetails;

  /// No description provided for @notReceived.
  ///
  /// In en, this message translates to:
  /// **'Not received yet. Check again in 30 seconds. Charged? Call {phone}.'**
  String notReceived(String phone);

  /// No description provided for @confirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get confirmedTitle;

  /// No description provided for @confirmedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your new access is active.'**
  String get confirmedMessage;

  /// No description provided for @goToExams.
  ///
  /// In en, this message translates to:
  /// **'Go to exams'**
  String get goToExams;

  /// No description provided for @smsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get smsTitle;

  /// No description provided for @smsHelp.
  ///
  /// In en, this message translates to:
  /// **'Nothing after a few minutes? Call {phone}'**
  String smsHelp(String phone);

  /// No description provided for @showCodeAgain.
  ///
  /// In en, this message translates to:
  /// **'Show the code again'**
  String get showCodeAgain;

  /// No description provided for @examReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for the exam?'**
  String get examReady;

  /// No description provided for @examQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get examQuestions;

  /// No description provided for @examMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get examMinutes;

  /// No description provided for @examPassMark.
  ///
  /// In en, this message translates to:
  /// **'To pass'**
  String get examPassMark;

  /// No description provided for @examRuleOneAnswer.
  ///
  /// In en, this message translates to:
  /// **'One correct answer each'**
  String get examRuleOneAnswer;

  /// No description provided for @examRuleChange.
  ///
  /// In en, this message translates to:
  /// **'Change answers before submitting'**
  String get examRuleChange;

  /// No description provided for @examRuleSubmit.
  ///
  /// In en, this message translates to:
  /// **'No changes after submitting'**
  String get examRuleSubmit;

  /// No description provided for @examInAppSoon.
  ///
  /// In en, this message translates to:
  /// **'Taking exams in the app is being built. For now, use the website.'**
  String get examInAppSoon;

  /// No description provided for @openWebsite.
  ///
  /// In en, this message translates to:
  /// **'Open the website'**
  String get openWebsite;

  /// No description provided for @moreFeatures.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String moreFeatures(int count);

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgotPasswordLink;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong phone number or password.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'Account not active. Contact support.'**
  String get errorAccountDisabled;

  /// No description provided for @errorDeviceBlocked.
  ///
  /// In en, this message translates to:
  /// **'Phone blocked. Contact support.'**
  String get errorDeviceBlocked;

  /// No description provided for @errorPurchasesNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Buy plans on our website.'**
  String get errorPurchasesNotAvailable;

  /// No description provided for @deviceLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Too many phones'**
  String get deviceLimitTitle;

  /// No description provided for @deviceLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Too many phones. Remove one to log in.'**
  String get deviceLimitBody;

  /// No description provided for @deviceRemoveAndLogIn.
  ///
  /// In en, this message translates to:
  /// **'Remove and log in'**
  String get deviceRemoveAndLogIn;

  /// No description provided for @deviceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String deviceLastSeen(String date);

  /// No description provided for @deviceUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get deviceUnnamed;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @recoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get recoverTitle;

  /// No description provided for @recoverIntro.
  ///
  /// In en, this message translates to:
  /// **'We send a 6-digit code by SMS.'**
  String get recoverIntro;

  /// No description provided for @recoverSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get recoverSend;

  /// No description provided for @recoverCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {phone}. Valid 10 minutes.'**
  String recoverCodeSent(String phone);

  /// No description provided for @recoverCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get recoverCodeLabel;

  /// No description provided for @recoverNewPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get recoverNewPasswordLabel;

  /// No description provided for @recoverNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get recoverNewPasswordHint;

  /// No description provided for @recoverSave.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get recoverSave;

  /// No description provided for @recoverDone.
  ///
  /// In en, this message translates to:
  /// **'Password saved. Log in.'**
  String get recoverDone;

  /// No description provided for @recoverBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to log in'**
  String get recoverBackToLogin;

  /// No description provided for @errorCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not right.'**
  String get errorCodeInvalid;

  /// No description provided for @errorCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'Code expired. Get a new one.'**
  String get errorCodeExpired;

  /// No description provided for @errorCodeLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Get a new one.'**
  String get errorCodeLocked;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get errorWeakPassword;

  /// No description provided for @errorWaitMoment.
  ///
  /// In en, this message translates to:
  /// **'Wait a moment.'**
  String get errorWaitMoment;

  /// No description provided for @codeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get codeRequired;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'My phones'**
  String get devicesTitle;

  /// No description provided for @devicesIntro.
  ///
  /// In en, this message translates to:
  /// **'Remove phones you don\'t use.'**
  String get devicesIntro;

  /// No description provided for @deviceThisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get deviceThisPhone;

  /// No description provided for @deviceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get deviceRemove;

  /// No description provided for @deviceRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove and log out this phone?'**
  String get deviceRemoveConfirm;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No phones found.'**
  String get devicesEmpty;

  /// No description provided for @myPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'My plan and payments'**
  String get myPlanTitle;

  /// No description provided for @examCreditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Exam attempts'**
  String get examCreditsTitle;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String validUntil(String date);

  /// No description provided for @learningPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons plan'**
  String get learningPlanTitle;

  /// No description provided for @noLearningPlan.
  ///
  /// In en, this message translates to:
  /// **'You are on the free lessons.'**
  String get noLearningPlan;

  /// No description provided for @paymentHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get paymentHistoryTitle;

  /// No description provided for @paymentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get paymentsEmpty;

  /// No description provided for @paymentConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get paymentConfirmed;

  /// No description provided for @paymentUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get paymentUnderReview;

  /// No description provided for @paymentRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get paymentRejected;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number}'**
  String invoiceNumber(String number);

  /// No description provided for @manageOnWebsite.
  ///
  /// In en, this message translates to:
  /// **'Manage plans on our website.'**
  String get manageOnWebsite;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications.'**
  String get notificationsEmpty;

  /// No description provided for @notifPaymentConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment received: {plan}'**
  String notifPaymentConfirmed(String plan);

  /// No description provided for @notifNewDevice.
  ///
  /// In en, this message translates to:
  /// **'A new phone logged in to your account: {device}'**
  String notifNewDevice(String device);

  /// No description provided for @notifPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password was changed.'**
  String get notifPasswordChanged;

  /// No description provided for @notifExamPassed.
  ///
  /// In en, this message translates to:
  /// **'Exam result: {score} out of {total}. You passed.'**
  String notifExamPassed(int score, int total);

  /// No description provided for @notifExamFailed.
  ///
  /// In en, this message translates to:
  /// **'Exam result: {score} out of {total}. You did not pass.'**
  String notifExamFailed(int score, int total);

  /// No description provided for @notifUnknown.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get notifUnknown;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Please update the app'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'Update the app on Google Play.'**
  String get updateRequiredBody;

  /// No description provided for @navMyPlan.
  ///
  /// In en, this message translates to:
  /// **'My plan and payments'**
  String get navMyPlan;

  /// No description provided for @navDevices.
  ///
  /// In en, this message translates to:
  /// **'My phones'**
  String get navDevices;

  /// No description provided for @navNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @attemptsLeftCount.
  ///
  /// In en, this message translates to:
  /// **'{count} attempts left'**
  String attemptsLeftCount(int count);

  /// No description provided for @noExamAttempts.
  ///
  /// In en, this message translates to:
  /// **'You have no exam attempts.'**
  String get noExamAttempts;

  /// No description provided for @examHubIntro.
  ///
  /// In en, this message translates to:
  /// **'20 questions. Pass: 12.'**
  String get examHubIntro;

  /// No description provided for @examStart.
  ///
  /// In en, this message translates to:
  /// **'Start exam'**
  String get examStart;

  /// No description provided for @examStartNeedsAttempts.
  ///
  /// In en, this message translates to:
  /// **'No attempts left. See plans.'**
  String get examStartNeedsAttempts;

  /// No description provided for @examStartNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Log in to take an exam.'**
  String get examStartNeedsSignIn;

  /// No description provided for @examStartNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs internet.'**
  String get examStartNeedsInternet;

  /// No description provided for @examResume.
  ///
  /// In en, this message translates to:
  /// **'Resume your exam'**
  String get examResume;

  /// No description provided for @examPastResults.
  ///
  /// In en, this message translates to:
  /// **'Past results'**
  String get examPastResults;

  /// No description provided for @examHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No exams taken yet.'**
  String get examHistoryEmpty;

  /// No description provided for @examAttemptsNote.
  ///
  /// In en, this message translates to:
  /// **'Uses one attempt.'**
  String get examAttemptsNote;

  /// No description provided for @examQuestionOf.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of {total}'**
  String examQuestionOf(int n, int total);

  /// No description provided for @examTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String examTimeLeft(String time);

  /// No description provided for @examPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get examPrevious;

  /// No description provided for @examNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get examNext;

  /// No description provided for @examFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get examFinish;

  /// No description provided for @examSubmitTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit your answers?'**
  String get examSubmitTitle;

  /// No description provided for @examSubmitBody.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered. Final.'**
  String examSubmitBody(int answered, int total);

  /// No description provided for @examSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get examSubmit;

  /// No description provided for @examKeepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get examKeepGoing;

  /// No description provided for @examQuestionList.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get examQuestionList;

  /// No description provided for @examImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be loaded.'**
  String get examImageUnavailable;

  /// No description provided for @examTimeUp.
  ///
  /// In en, this message translates to:
  /// **'Time is up. Your answers are being sent.'**
  String get examTimeUp;

  /// No description provided for @examLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the exam?'**
  String get examLeaveTitle;

  /// No description provided for @examLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Saved. The clock keeps running.'**
  String get examLeaveBody;

  /// No description provided for @examLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get examLeave;

  /// No description provided for @errorExamAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'No attempts left, or access ended.'**
  String get errorExamAccessDenied;

  /// No description provided for @errorExamExpired.
  ///
  /// In en, this message translates to:
  /// **'Time ran out.'**
  String get errorExamExpired;

  /// No description provided for @errorExamClosed.
  ///
  /// In en, this message translates to:
  /// **'This exam is already finished.'**
  String get errorExamClosed;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Your result'**
  String get resultTitle;

  /// No description provided for @resultPassed.
  ///
  /// In en, this message translates to:
  /// **'You passed'**
  String get resultPassed;

  /// No description provided for @resultFailed.
  ///
  /// In en, this message translates to:
  /// **'You did not pass'**
  String get resultFailed;

  /// No description provided for @resultScore.
  ///
  /// In en, this message translates to:
  /// **'{score} out of {total}'**
  String resultScore(int score, int total);

  /// No description provided for @resultPassMark.
  ///
  /// In en, this message translates to:
  /// **'Pass mark: 12 out of 20'**
  String get resultPassMark;

  /// No description provided for @resultReview.
  ///
  /// In en, this message translates to:
  /// **'Review your answers'**
  String get resultReview;

  /// No description provided for @resultYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get resultYourAnswer;

  /// No description provided for @resultCorrectAnswer.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get resultCorrectAnswer;

  /// No description provided for @resultNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get resultNoAnswer;

  /// No description provided for @resultCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get resultCorrect;

  /// No description provided for @resultWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get resultWrong;

  /// No description provided for @explanationTitle.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explanationTitle;

  /// No description provided for @styleTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get styleTitle;

  /// No description provided for @styleChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get styleChat;

  /// No description provided for @styleChatHint.
  ///
  /// In en, this message translates to:
  /// **'No time limit. Instant answers.'**
  String get styleChatHint;

  /// No description provided for @styleChatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not for this saved exam.'**
  String get styleChatUnavailable;

  /// No description provided for @styleAtEnd.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get styleAtEnd;

  /// No description provided for @styleAtEndHint.
  ///
  /// In en, this message translates to:
  /// **'20 minutes. Answers at the end.'**
  String get styleAtEndHint;

  /// No description provided for @chatCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get chatCorrect;

  /// No description provided for @chatWrong.
  ///
  /// In en, this message translates to:
  /// **'Not correct'**
  String get chatWrong;

  /// No description provided for @chatRightAnswer.
  ///
  /// In en, this message translates to:
  /// **'The right answer: {answer}'**
  String chatRightAnswer(String answer);

  /// No description provided for @chatChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your answer'**
  String get chatChecking;

  /// No description provided for @chatLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Saved. Continue later.'**
  String get chatLeaveBody;

  /// No description provided for @ruleTimed.
  ///
  /// In en, this message translates to:
  /// **'20 questions, 20 minutes'**
  String get ruleTimed;

  /// No description provided for @ruleUntimed.
  ///
  /// In en, this message translates to:
  /// **'20 questions, no time limit'**
  String get ruleUntimed;

  /// No description provided for @rulePass.
  ///
  /// In en, this message translates to:
  /// **'Pass: 12 of 20'**
  String get rulePass;

  /// No description provided for @ruleChecked.
  ///
  /// In en, this message translates to:
  /// **'Each answer is checked at once'**
  String get ruleChecked;

  /// No description provided for @ruleFinal.
  ///
  /// In en, this message translates to:
  /// **'No changes after answering'**
  String get ruleFinal;

  /// No description provided for @ruleInternet.
  ///
  /// In en, this message translates to:
  /// **'Keep your internet on.'**
  String get ruleInternet;

  /// No description provided for @rulesStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get rulesStart;

  /// No description provided for @rulesNotReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready'**
  String get rulesNotReady;

  /// No description provided for @chatTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Tap to retry.'**
  String get chatTryAgain;

  /// No description provided for @explanationMore.
  ///
  /// In en, this message translates to:
  /// **'See more'**
  String get explanationMore;

  /// No description provided for @explanationLess.
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get explanationLess;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline. Saved items still work.'**
  String get offlineBanner;

  /// No description provided for @offlineSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Exams without internet'**
  String get offlineSectionTitle;

  /// No description provided for @offlineSectionIntro.
  ///
  /// In en, this message translates to:
  /// **'Save now, take later. Uses attempts now.'**
  String get offlineSectionIntro;

  /// No description provided for @offlinePrepare.
  ///
  /// In en, this message translates to:
  /// **'Save offline exams'**
  String get offlinePrepare;

  /// No description provided for @offlinePreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting exams ready…'**
  String get offlinePreparing;

  /// No description provided for @offlineReady.
  ///
  /// In en, this message translates to:
  /// **'{count} exams ready'**
  String offlineReady(int count);

  /// No description provided for @offlineUseBefore.
  ///
  /// In en, this message translates to:
  /// **'Take them before {date}'**
  String offlineUseBefore(String date);

  /// No description provided for @offlineTake.
  ///
  /// In en, this message translates to:
  /// **'Take offline exam'**
  String get offlineTake;

  /// No description provided for @offlineSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Result when online.'**
  String get offlineSaved;

  /// No description provided for @offlineNoneReady.
  ///
  /// In en, this message translates to:
  /// **'No offline exams ready.'**
  String get offlineNoneReady;

  /// No description provided for @offlineWaitingResult.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent'**
  String get offlineWaitingResult;

  /// No description provided for @offlineNeedsRegisteredPhone.
  ///
  /// In en, this message translates to:
  /// **'Offline exams need you to be logged in on this phone.'**
  String get offlineNeedsRegisteredPhone;

  /// No description provided for @errorPackAlreadyIssued.
  ///
  /// In en, this message translates to:
  /// **'Finish your saved exams first.'**
  String get errorPackAlreadyIssued;

  /// No description provided for @syncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to be sent'**
  String syncWaiting(int count);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get syncNow;

  /// No description provided for @syncSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get syncSending;

  /// No description provided for @syncRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not be accepted'**
  String get syncRejectedTitle;

  /// No description provided for @syncRejectedExam.
  ///
  /// In en, this message translates to:
  /// **'Offline exam refused: {reason}'**
  String syncRejectedExam(String reason);

  /// No description provided for @syncDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get syncDismiss;

  /// No description provided for @syncReasonExpired.
  ///
  /// In en, this message translates to:
  /// **'it was not sent in time'**
  String get syncReasonExpired;

  /// No description provided for @syncReasonUsed.
  ///
  /// In en, this message translates to:
  /// **'it was already sent'**
  String get syncReasonUsed;

  /// No description provided for @syncReasonOther.
  ///
  /// In en, this message translates to:
  /// **'the server refused it'**
  String get syncReasonOther;

  /// No description provided for @syncLogoutWarning.
  ///
  /// In en, this message translates to:
  /// **'{count} exams not sent. Log in later.'**
  String syncLogoutWarning(int count);

  /// No description provided for @lessonVideoNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Video needs internet.'**
  String get lessonVideoNeedsInternet;

  /// No description provided for @lessonWatchToEnd.
  ///
  /// In en, this message translates to:
  /// **'Watch to the end.'**
  String get lessonWatchToEnd;

  /// No description provided for @lessonFinishPrevious.
  ///
  /// In en, this message translates to:
  /// **'Finish the one before.'**
  String get lessonFinishPrevious;

  /// No description provided for @lessonWatchedLabel.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get lessonWatchedLabel;

  /// No description provided for @lessonVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This lesson has no video.'**
  String get lessonVideoUnavailable;

  /// No description provided for @lessonFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Study files'**
  String get lessonFilesTitle;

  /// No description provided for @lessonNoFiles.
  ///
  /// In en, this message translates to:
  /// **'No files for this lesson.'**
  String get lessonNoFiles;

  /// No description provided for @fileDownload.
  ///
  /// In en, this message translates to:
  /// **'Save on this phone'**
  String get fileDownload;

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone'**
  String get fileSaved;

  /// No description provided for @fileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fileOpen;

  /// No description provided for @fileRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from this phone'**
  String get fileRemove;

  /// No description provided for @fileDownloading.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get fileDownloading;

  /// No description provided for @fileNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Saving needs internet.'**
  String get fileNeedsInternet;

  /// No description provided for @fileSizeKb.
  ///
  /// In en, this message translates to:
  /// **'{kb} KB'**
  String fileSizeKb(String kb);

  /// No description provided for @errorFileOpen.
  ///
  /// In en, this message translates to:
  /// **'No app can open this file.'**
  String get errorFileOpen;

  /// No description provided for @lessonOpen.
  ///
  /// In en, this message translates to:
  /// **'Open lesson'**
  String get lessonOpen;

  /// No description provided for @paidHasPassword.
  ///
  /// In en, this message translates to:
  /// **'New password sent by SMS. Log in.'**
  String get paidHasPassword;

  /// No description provided for @paidPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'Password sent to {phone}.'**
  String paidPasswordSent(String phone);

  /// No description provided for @errorNotAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'Not available yet. Try later.'**
  String get errorNotAvailableYet;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @progressNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Log in to see your progress.'**
  String get progressNeedsSignIn;

  /// No description provided for @progressLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons done'**
  String get progressLessons;

  /// No description provided for @progressLessonsCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String progressLessonsCount(int done, int total);

  /// No description provided for @landingBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse lessons'**
  String get landingBrowse;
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
      <String>['en', 'fr', 'rw'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'rw':
      return AppLocalizationsRw();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
