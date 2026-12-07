// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kinyarwanda (`rw`).
class AppLocalizationsRw extends AppLocalizations {
  AppLocalizationsRw([String locale = 'rw']) : super(locale);

  @override
  String get appName => 'Umuhanda Academy';

  @override
  String get navHome => 'Ahabanza';

  @override
  String get navLessons => 'Amasomo';

  @override
  String get navExams => 'Ibizamini';

  @override
  String get navAccount => 'Konti';

  @override
  String get language => 'Ururimi';

  @override
  String get pageNotFound => 'Urupapuro ntirubonetse';

  @override
  String get logIn => 'Injira';

  @override
  String get logOut => 'Sohoka';

  @override
  String get logOutNote => 'Bikura konti yawe kuri iyi telefoni.';

  @override
  String get welcomeBack => 'Murakaza neza';

  @override
  String get signInHint =>
      'Injira ukoresheje nimero ya telefoni iri kuri konti yawe.';

  @override
  String get phoneLabel => 'Inomero ya telefoni';

  @override
  String get phoneRequired => 'Injiza inomero ya telefoni.';

  @override
  String get phoneInvalid =>
      'Andika imibare 10 itangira na 073, 078 cyangwa 079.';

  @override
  String get passwordLabel => 'Ijambo ry\'ibanga';

  @override
  String get passwordHint => 'Iryo twakohereje muri SMS, cyangwa iryo wahisemo';

  @override
  String get passwordRequired => 'Injiza ijambo ryibanga.';

  @override
  String get showPassword => 'Erekana ijambo ry\'ibanga';

  @override
  String get hidePassword => 'Hisha ijambo ry\'ibanga';

  @override
  String get passwordBySms =>
      'Nyuma yo kwishyura, tukoherereza ijambo ry\'ibanga kuri SMS.';

  @override
  String forgotPassword(String phone) {
    return 'Wibagiwe ijambo ry\'ibanga? Hamagara $phone';
  }

  @override
  String callSupport(String phone) {
    return 'Ubufasha: $phone';
  }

  @override
  String get errorNoAccount => 'Nta konti ikoresha iyi nimero.';

  @override
  String get errorWrongPassword =>
      'Ijambo ry\'ibanga si ryo. Ongera ugerageze.';

  @override
  String get errorTooManyAttempts =>
      'Wagerageje kenshi. Tegereza umunota, wongere ugerageze.';

  @override
  String get errorOffline => 'Reba ko ufite interineti, wongere ugerageze.';

  @override
  String get errorServer => 'Seriveri yagize ikibazo. Ongera ugerageze nyuma.';

  @override
  String get errorGeneric => 'Habaye ikibazo. Ongera ugerageze.';

  @override
  String get errorDeviceClock =>
      'Reba itariki n\'isaha bya telefoni yawe, wongere ugerageze.';

  @override
  String get tryAgain => 'Ongera ugerageze';

  @override
  String get offlineTitle => 'Nta interineti';

  @override
  String get loadFailedTitle => 'Ntibyakunze gupakurura';

  @override
  String get refreshFailed =>
      'Ntibyakunze kuvugurura. Urabona amakuru ya mbere.';

  @override
  String get loading => 'Birapakurura';

  @override
  String get close => 'Funga';

  @override
  String get sessionEnded => 'Sesha ryarangiye. Injira nanone.';

  @override
  String get greeting => 'Muraho';

  @override
  String streakDays(int days) {
    return 'Iminsi $days ikurikirana';
  }

  @override
  String get attemptsLeft => 'Ibigeragezo by\'ikizamini bisigaye';

  @override
  String accessEnds(String date) {
    return 'Uburenganzira burangira $date';
  }

  @override
  String get noExamAccess => 'Nta burenganzira bwo gukora ikizamini ufite';

  @override
  String planUntil(String plan, String date) {
    return '$plan kugeza $date';
  }

  @override
  String get noLessonPlan => 'Nta gahunda y\'amasomo ufite';

  @override
  String get statExams => 'Ibizamini';

  @override
  String get statPassed => 'Watsinze';

  @override
  String get statAverage => 'Impuzandengo';

  @override
  String get statBest => 'Byiza cyane';

  @override
  String get statsCaption => 'Bivuye ku bizamini 10 biheruka';

  @override
  String get recentExams => 'Ibizamini bya vuba';

  @override
  String get noExamsTitle => 'Nta bizamini urakora';

  @override
  String get noExamsMessage =>
      'Ibisubizo byawe bizagaragara hano umaze gukora ikizamini cya mbere.';

  @override
  String get passed => 'Watsinze';

  @override
  String get notPassed => 'Watsinzwe';

  @override
  String get allCategories => 'Byose';

  @override
  String lessonsCompleted(int done, int total) {
    return 'Warangije amasomo $done kuri $total';
  }

  @override
  String get logInForLessons => 'Injira ufungure amasomo yawe.';

  @override
  String get noLessonsTitle => 'Nta masomo abonetse';

  @override
  String get statusLocked => 'Rirafunze';

  @override
  String get statusNotStarted => 'Ntiriratangira';

  @override
  String get statusInProgress => 'Uracyaryiga';

  @override
  String get statusCompleted => 'Ryarangiye';

  @override
  String get tierFree => 'Ubuntu';

  @override
  String get lockedTitle => 'Iri somo rirafunze';

  @override
  String get lockedMessage =>
      'Gahunda yawe ntiyemerera iri somo, cyangwa yarangiye.';

  @override
  String get lockedGuestMessage =>
      'Injira urebe niba gahunda yawe yemerera iri somo.';

  @override
  String get playerComingTitle => 'Kureba isomo ntibiraboneka';

  @override
  String get playerComingMessage =>
      'Kureba amasomo muri porogaramu biracyakorwa.';

  @override
  String get heroTitle => 'Itegure gukora ikizamini cya provisoire.';

  @override
  String get heroDesc =>
      'Itoze ibibazo 20 mu minota 20 kandi wige amategeko y\'umuhanda.';

  @override
  String get faqTitle => 'Ibibazo';

  @override
  String get faqRefundQuestion => 'Ese nshobora gusubizwa amafaranga?';

  @override
  String get faqRefundAnswer =>
      'Iyo ugize ikibazo mu gihe umaze amasaha munsi ya 2 nyuma yo kwishyura kandi utakoresha sisitemu, ushobora gusaba gusubizwa amafaranga uhamagaye +250786105077.';

  @override
  String get faqExamQuestion => 'Ibizamini mubitangira ku kihe gihe?';

  @override
  String get faqExamAnswer =>
      'Ibizamini biraboneka amasaha 24/7. Ushobora gutangira ikizamini igihe cyose ushaka.';

  @override
  String get plansTitle => 'Gahunda';

  @override
  String get plansEmpty => 'Nta biciro bibonetse ubu.';

  @override
  String get planExams => 'Ibizamini gusa';

  @override
  String get planBundles => 'Twiga n\'ibizamini';

  @override
  String get taglineExam => 'Ibizamini gusa';

  @override
  String get taglineLearning => 'Amasomo yuzuye';

  @override
  String get taglineBundle => 'Ibizamini n\'amasomo';

  @override
  String get mostPopular => 'IKUNZWE';

  @override
  String get promotion => 'PROMOTION';

  @override
  String get buyNow => 'Gura nonaha';

  @override
  String priceRwf(String amount) {
    return '$amount RWF';
  }

  @override
  String get buyOrRenew => 'Gura cyangwa wongere gahunda';

  @override
  String get viewPlans => 'Reba gahunda';

  @override
  String get noAccountSeePlans => 'Nta konti ufite? Reba gahunda';

  @override
  String get linkFailed => 'Telefoni yawe ntiyashoboye gufungura ibi.';

  @override
  String get buyPlanTitle => 'Gura gahunda';

  @override
  String get planUnavailable => 'Iyi gahunda ntikiboneka';

  @override
  String get stageDetails => 'Amakuru';

  @override
  String get stagePay => 'Kwishyura';

  @override
  String get stageConfirm => 'Kwemeza';

  @override
  String get payPhoneLabel => 'Nimero ya MTN uzishyuriraho';

  @override
  String get payPhoneInvalid =>
      'Andika nimero ya MTN: imibare 10 itangira na 078 cyangwa 079.';

  @override
  String get momoNameLabel => 'Amazina ari kuri konti yawe ya MoMo';

  @override
  String get momoNameRequired => 'Andika amazina ari kuri konti yawe ya MoMo.';

  @override
  String get payingForAccount => 'Urishyurira konti yawe';

  @override
  String mtnRequired(String phone) {
    return 'MoMo isaba nimero ya MTN (078 cyangwa 079), ariko konti yawe ikoresha indi. Hamagara $phone.';
  }

  @override
  String get continueLabel => 'Komeza';

  @override
  String dialInstruction(String phone) {
    return 'Kanda iyi kode kuri $phone';
  }

  @override
  String get openDialer => 'Fungura aho bahamagarira';

  @override
  String get dialerFailed =>
      'Ntibyakunze gufungura. Koporora kode uyikande wowe ubwawe.';

  @override
  String get copyCode => 'Koporora kode';

  @override
  String get codeCopied => 'Kode yakoporowe';

  @override
  String checkRecipient(String name) {
    return 'Reba ko izina rigaragara ari $name.';
  }

  @override
  String get approvePin =>
      'Emeza ukoresheje PIN ya MoMo. Iyi porogaramu ntiyigera iyikubaza.';

  @override
  String get havePaid => 'Nishyuye';

  @override
  String get changeDetails => 'Subira ku makuru';

  @override
  String notReceived(String phone) {
    return 'Nta bwishyu turabona. Tegereza amasegonda 30 wongere urebe. Niba amafaranga yavuyeho, hamagara $phone.';
  }

  @override
  String get confirmedTitle => 'Ubwishyu bwakiriwe';

  @override
  String get confirmedMessage => 'Uburenganzira bwawe bushya burakora.';

  @override
  String get goToExams => 'Jya ku bizamini';

  @override
  String get smsTitle => 'Twakiriye ubwishyu';

  @override
  String smsHelp(String phone) {
    return 'Nta SMS nyuma y\'iminota mike? Hamagara $phone';
  }

  @override
  String get showCodeAgain => 'Ongera werekane kode';

  @override
  String get examReady => 'Witeguye ikizamini?';

  @override
  String get examQuestions => 'Ibibazo';

  @override
  String get examMinutes => 'Iminota';

  @override
  String get examPassMark => 'Ngo utsinde';

  @override
  String get examRuleOneAnswer =>
      'Buri kibazo gifite igisubizo kimwe cy\'ukuri.';

  @override
  String get examRuleChange =>
      'Ushobora guhindura ibisubizo mbere yo kohereza.';

  @override
  String get examRuleSubmit =>
      'Iyo umaze kohereza, ntushobora guhindura ibisubizo.';

  @override
  String get examInAppSoon =>
      'Gukorera ibizamini muri porogaramu biracyakorwa. Ubu koresha urubuga.';

  @override
  String get openWebsite => 'Fungura urubuga';

  @override
  String moreFeatures(int count) {
    return 'Ibindi $count';
  }

  @override
  String get showLess => 'Gabanya';

  @override
  String get forgotPasswordLink => 'Wibagiwe ijambo ry\'ibanga?';

  @override
  String get errorInvalidCredentials =>
      'Nimero cyangwa ijambo ry\'ibanga si byo.';

  @override
  String get errorAccountDisabled => 'Iyi konti ntikora. Hamagara ubufasha.';

  @override
  String get errorDeviceBlocked =>
      'Iyi telefone yarafunzwe. Hamagara ubufasha.';

  @override
  String get errorPurchasesNotAvailable =>
      'Kugura muri porogaramu ntibirashoboka. Gahunda zicungirwa kuri website.';

  @override
  String get deviceLimitTitle => 'Telefone ni nyinshi';

  @override
  String get deviceLimitBody =>
      'Konti yawe yinjiye kuri telefone nyinshi zishoboka. Hitamo imwe uvanaho, hanyuma winjire kuri iyi.';

  @override
  String get deviceRemoveAndLogIn => 'Vanaho wiyinjirize';

  @override
  String deviceLastSeen(String date) {
    return 'Yakoreshejwe $date';
  }

  @override
  String get deviceUnnamed => 'Telefone ya Android';

  @override
  String get cancel => 'Reka';

  @override
  String get recoverTitle => 'Hindura ijambo ry\'ibanga';

  @override
  String get recoverIntro =>
      'Andika nimero yawe. Tuzakohereza kode y\'imibare 6 kuri SMS.';

  @override
  String get recoverSend => 'Ohereza kode';

  @override
  String recoverCodeSent(String phone) {
    return 'Twohereje kode kuri $phone. Ikora rimwe gusa kandi imara iminota 10.';
  }

  @override
  String get recoverCodeLabel => 'Kode y\'imibare 6';

  @override
  String get recoverNewPasswordLabel => 'Ijambo ry\'ibanga rishya';

  @override
  String get recoverNewPasswordHint => 'Nibura inyuguti 8';

  @override
  String get recoverSave => 'Bika ijambo ry\'ibanga';

  @override
  String get recoverDone =>
      'Ijambo ry\'ibanga ryabitswe. Injira ukoresheje irishya.';

  @override
  String get recoverBackToLogin => 'Subira ku kwinjira';

  @override
  String get errorCodeInvalid => 'Iyo kode si yo.';

  @override
  String get errorCodeExpired => 'Iyo kode yararangiye. Saba indi.';

  @override
  String get errorCodeLocked => 'Wagerageje kenshi. Saba indi kode.';

  @override
  String get errorWeakPassword => 'Koresha nibura inyuguti 8.';

  @override
  String get errorWaitMoment => 'Tegereza akanya mbere yo kongera gusaba.';

  @override
  String get codeRequired => 'Andika kode y\'imibare 6.';

  @override
  String get devicesTitle => 'Telefone zanjye';

  @override
  String get devicesIntro =>
      'Izi telefone zinjiye muri konti yawe. Vanaho izo udakoresha cyangwa utazi.';

  @override
  String get deviceThisPhone => 'Iyi telefone';

  @override
  String get deviceRemove => 'Vanaho';

  @override
  String get deviceRemoveConfirm => 'Vanaho iyi telefone? Izasohoka.';

  @override
  String get devicesEmpty => 'Nta telefone ibonetse.';

  @override
  String get myPlanTitle => 'Gahunda yanjye n\'ubwishyu';

  @override
  String get examCreditsTitle => 'Ibizamini usigaranye';

  @override
  String validUntil(String date) {
    return 'Bikora kugeza $date';
  }

  @override
  String get learningPlanTitle => 'Gahunda y\'amasomo';

  @override
  String get noLearningPlan => 'Ufite amasomo y\'ubuntu gusa.';

  @override
  String get paymentHistoryTitle => 'Amateka y\'ubwishyu';

  @override
  String get paymentsEmpty => 'Nta bwishyu burabaho.';

  @override
  String get paymentConfirmed => 'Bwemejwe';

  @override
  String get paymentUnderReview => 'Burimo gusuzumwa';

  @override
  String get paymentRejected => 'Ntibwemewe';

  @override
  String invoiceNumber(String number) {
    return 'Inyemezabwishyu $number';
  }

  @override
  String get manageOnWebsite =>
      'Gahunda n\'ubwishyu bicungirwa kuri website. Gahunda yawe igaragara hano nyuma yo kwishyura.';

  @override
  String get notificationsTitle => 'Amatangazo';

  @override
  String get notificationsEmpty => 'Nta matangazo.';

  @override
  String notifPaymentConfirmed(String plan) {
    return 'Twakiriye ubwishyu: $plan';
  }

  @override
  String notifNewDevice(String device) {
    return 'Telefone nshya yinjiye muri konti yawe: $device';
  }

  @override
  String get notifPasswordChanged => 'Ijambo ry\'ibanga ryawe ryahinduwe.';

  @override
  String notifExamPassed(int score, int total) {
    return 'Igisubizo cy\'ikizamini: $score kuri $total. Watsinze.';
  }

  @override
  String notifExamFailed(int score, int total) {
    return 'Igisubizo cy\'ikizamini: $score kuri $total. Ntiwatsinze.';
  }

  @override
  String get notifUnknown => 'Itangazo rishya';

  @override
  String get markAllRead => 'Siga byose nk\'ibyasomwe';

  @override
  String get updateRequiredTitle => 'Vugurura porogaramu';

  @override
  String get updateRequiredBody =>
      'Iyi verisiyo ntigikoreshwa. Vugurura Umuhanda Academy kuri Google Play ukomeze.';

  @override
  String get navMyPlan => 'Gahunda yanjye n\'ubwishyu';

  @override
  String get navDevices => 'Telefone zanjye';

  @override
  String get navNotifications => 'Amatangazo';

  @override
  String attemptsLeftCount(int count) {
    return 'Usigaranye ibizamini $count';
  }

  @override
  String get noExamAttempts => 'Nta bizamini ufite.';

  @override
  String get examHubIntro =>
      'Ibibazo 20, iminota 20. Ugomba gusubiza neza 12 kugira ngo utsinde.';

  @override
  String get examStart => 'Tangira ikizamini';

  @override
  String get examStartNeedsAttempts =>
      'Nta bigeragezo bisigaye. Gahunda zicungirwa kuri website.';

  @override
  String get examStartNeedsSignIn => 'Injira kugira ngo ukore ikizamini.';

  @override
  String get examStartNeedsInternet => 'Gutangira ikizamini bisaba interineti.';

  @override
  String get examResume => 'Komeza ikizamini cyawe';

  @override
  String get examPastResults => 'Ibisubizo byashize';

  @override
  String get examHistoryEmpty => 'Nta kizamini urakora.';

  @override
  String get examAttemptsNote =>
      'Gutangira ikizamini bikoresha igeragezo rimwe.';

  @override
  String examQuestionOf(int n, int total) {
    return 'Ikibazo $n kuri $total';
  }

  @override
  String examTimeLeft(String time) {
    return 'Hasigaye $time';
  }

  @override
  String get examPrevious => 'Ibibanza';

  @override
  String get examNext => 'Ibikurikira';

  @override
  String get examFinish => 'Soza';

  @override
  String get examSubmitTitle => 'Ohereza ibisubizo byawe?';

  @override
  String examSubmitBody(int answered, int total) {
    return 'Wasubije $answered kuri $total. Ntushobora kubihindura nyuma.';
  }

  @override
  String get examSubmit => 'Ohereza';

  @override
  String get examKeepGoing => 'Komeza';

  @override
  String get examQuestionList => 'Ibibazo';

  @override
  String get examImageUnavailable => 'Ifoto ntishoboye kuboneka.';

  @override
  String get examTimeUp => 'Igihe cyarangiye. Ibisubizo byawe biri koherezwa.';

  @override
  String get examLeaveTitle => 'Uva mu kizamini?';

  @override
  String get examLeaveBody =>
      'Ibisubizo byawe bibitswe kuri iyi telefone kandi igihe kirakomeza. Ushobora gusubira mu kizamini ukoresheje urupapuro rw\'Ibizamini.';

  @override
  String get examLeave => 'Va';

  @override
  String get errorExamAccessDenied =>
      'Nta bigeragezo bisigaye cyangwa igihe cyawe cyarangiye.';

  @override
  String get errorExamExpired => 'Igihe cy\'iki kizamini cyarangiye.';

  @override
  String get errorExamClosed => 'Iki kizamini cyararangiye.';

  @override
  String get resultTitle => 'Igisubizo cyawe';

  @override
  String get resultPassed => 'Watsinze';

  @override
  String get resultFailed => 'Ntiwatsinze';

  @override
  String resultScore(int score, int total) {
    return '$score kuri $total';
  }

  @override
  String get resultPassMark => 'Amanota yo gutsinda: 12 kuri 20';

  @override
  String get resultReview => 'Subiramo ibisubizo byawe';

  @override
  String get resultYourAnswer => 'Igisubizo cyawe';

  @override
  String get resultCorrectAnswer => 'Igisubizo nyacyo';

  @override
  String get resultNoAnswer => 'Nta gisubizo';

  @override
  String get resultCorrect => 'Ni cyo';

  @override
  String get resultWrong => 'Si cyo';

  @override
  String get explanationTitle => 'Ibisobanuro';

  @override
  String get explanationWarning =>
      'Nuhitamo igisubizo urabona ibisobanuro, ntushobora kongera kugihindura.';

  @override
  String get explanationFinal => 'Igisubizo cyawe ntigishobora guhinduka.';

  @override
  String get explanationShow => 'Reba ibisobanuro';

  @override
  String get explanationLoading => 'Turimo gushaka ibisobanuro';

  @override
  String get offlineBanner =>
      'Nta interineti ufite. Amasomo wabitse n\'ibizamini byo hanze y\'interineti biracyakora.';

  @override
  String get offlineSectionTitle => 'Ibizamini nta interineti';

  @override
  String get offlineSectionIntro =>
      'Tegura ibizamini ubu, ubikore nyuma nta interineti. Bihita bikoresha ibigeragezo byawe.';

  @override
  String get offlinePrepare => 'Tegura ibizamini byo hanze y\'interineti';

  @override
  String get offlinePreparing => 'Biri gutegurwa…';

  @override
  String offlineReady(int count) {
    return 'Ibizamini $count byiteguye';
  }

  @override
  String offlineUseBefore(String date) {
    return 'Bikore mbere ya $date';
  }

  @override
  String get offlineTake => 'Kora ikizamini nta interineti';

  @override
  String get offlineSaved =>
      'Cyabitswe. Igisubizo cyawe kizagaragara usubiye kuri interineti.';

  @override
  String get offlineNoneReady => 'Nta bizamini byiteguye.';

  @override
  String get offlineWaitingResult => 'Birategereje koherezwa';

  @override
  String get offlineNeedsRegisteredPhone =>
      'Ibizamini byo hanze y\'interineti bisaba ko winjiye kuri iyi telefone.';

  @override
  String get errorPackAlreadyIssued =>
      'Ufite ibizamini bitarakorwa. Bikore mbere.';

  @override
  String syncWaiting(int count) {
    return '$count birategereje koherezwa';
  }

  @override
  String get syncNow => 'Ohereza ubu';

  @override
  String get syncSending => 'Biri koherezwa…';

  @override
  String get syncRejectedTitle => 'Ntibyemewe';

  @override
  String syncRejectedExam(String reason) {
    return 'Ikizamini cyo hanze y\'interineti ntikiremewe: $reason';
  }

  @override
  String get syncDismiss => 'Hisha';

  @override
  String get syncReasonExpired => 'ntikoherejwe mu gihe';

  @override
  String get syncReasonUsed => 'cyari cyoherejwe';

  @override
  String get syncReasonOther => 'seriveri yarabyanze';

  @override
  String syncLogoutWarning(int count) {
    return 'Ibizamini $count byo hanze y\'interineti ntibiroherezwa. Injira kuri iyi telefone nyuma ubyohereze.';
  }

  @override
  String get lessonVideoNeedsInternet =>
      'Amashusho akenera interineti. Dosiye wabitse zirakora.';

  @override
  String get lessonWatchedLabel => 'Wayarebye';

  @override
  String get lessonMarkWatched => 'Siga nk\'ayarebwe';

  @override
  String get lessonVideoUnavailable => 'Iri somo nta shusho rifite.';

  @override
  String get lessonFilesTitle => 'Dosiye zo kwiga';

  @override
  String get lessonNoFiles => 'Nta dosiye z\'iri somo.';

  @override
  String get fileDownload => 'Bika kuri iyi telefone';

  @override
  String get fileSaved => 'Cyabitswe kuri iyi telefone';

  @override
  String get fileOpen => 'Fungura';

  @override
  String get fileRemove => 'Kivana kuri iyi telefone';

  @override
  String get fileDownloading => 'Biri kubikwa…';

  @override
  String get fileNeedsInternet =>
      'Ihuze na interineti kugira ngo ubike iyi dosiye.';

  @override
  String fileSizeKb(String kb) {
    return '$kb KB';
  }

  @override
  String get errorFileOpen =>
      'Nta porogaramu kuri iyi telefone ishobora gufungura iyi dosiye.';

  @override
  String get lessonOpen => 'Fungura isomo';

  @override
  String get paidHasPassword =>
      'Twohereje ijambo ry\'ibanga rishya kuri telefoni yawe muri SMS. Rikoreshe winjire urebe uburenganzira bwawe.';

  @override
  String paidPasswordSent(String phone) {
    return 'Twohereje ijambo ry\'ibanga kuri $phone muri SMS. Rikoreshe igihe uzongera kwinjira.';
  }

  @override
  String get errorNotAvailableYet =>
      'Iyi serivisi ntirashyirwa kuri seriveri. Ongera ugerageze nyuma.';
}
