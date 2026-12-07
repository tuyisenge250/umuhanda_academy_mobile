// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Umuhanda Academy';

  @override
  String get navHome => 'Accueil';

  @override
  String get navLessons => 'Cours';

  @override
  String get navExams => 'Examens';

  @override
  String get navAccount => 'Compte';

  @override
  String get language => 'Langue';

  @override
  String get pageNotFound => 'Page introuvable';

  @override
  String get logIn => 'Se connecter';

  @override
  String get logOut => 'Se déconnecter';

  @override
  String get logOutNote => 'Supprime votre connexion de ce téléphone.';

  @override
  String get welcomeBack => 'Bon retour';

  @override
  String get signInHint =>
      'Connectez-vous avec le numéro de téléphone de votre compte.';

  @override
  String get phoneLabel => 'Numéro de téléphone';

  @override
  String get phoneRequired => 'Entrez votre numéro de téléphone.';

  @override
  String get phoneInvalid =>
      'Entrez un numéro à 10 chiffres commençant par 073, 078 ou 079.';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get passwordHint =>
      'Celui reçu par SMS, ou celui que vous avez choisi';

  @override
  String get passwordRequired => 'Entrez votre mot de passe.';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get passwordBySms =>
      'Après votre paiement, nous envoyons votre mot de passe par SMS.';

  @override
  String forgotPassword(String phone) {
    return 'Mot de passe oublié ? Appelez le $phone';
  }

  @override
  String callSupport(String phone) {
    return 'Assistance : $phone';
  }

  @override
  String get errorNoAccount => 'Aucun compte n\'utilise ce numéro.';

  @override
  String get errorWrongPassword => 'Mot de passe incorrect. Réessayez.';

  @override
  String get errorTooManyAttempts =>
      'Trop de tentatives. Attendez une minute, puis réessayez.';

  @override
  String get errorOffline => 'Vérifiez votre connexion internet et réessayez.';

  @override
  String get errorServer =>
      'Le serveur a rencontré un problème. Réessayez plus tard.';

  @override
  String get errorGeneric => 'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get errorDeviceClock =>
      'Vérifiez la date et l\'heure de votre téléphone, puis réessayez.';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get offlineTitle => 'Pas de connexion internet';

  @override
  String get loadFailedTitle => 'Chargement impossible';

  @override
  String get refreshFailed =>
      'Actualisation impossible. Informations précédentes affichées.';

  @override
  String get loading => 'Chargement';

  @override
  String get close => 'Fermer';

  @override
  String get sessionEnded => 'Votre session a expiré. Reconnectez-vous.';

  @override
  String get greeting => 'Bonjour';

  @override
  String streakDays(int days) {
    return 'Série : $days j';
  }

  @override
  String get attemptsLeft => 'Essais d\'examen restants';

  @override
  String accessEnds(String date) {
    return 'Accès jusqu\'au $date';
  }

  @override
  String get noExamAccess => 'Aucun accès actif aux examens';

  @override
  String planUntil(String plan, String date) {
    return '$plan jusqu\'au $date';
  }

  @override
  String get noLessonPlan => 'Aucune formule de cours';

  @override
  String get statExams => 'Examens';

  @override
  String get statPassed => 'Réussis';

  @override
  String get statAverage => 'Moyenne';

  @override
  String get statBest => 'Meilleur';

  @override
  String get statsCaption => 'Sur vos 10 derniers examens';

  @override
  String get recentExams => 'Examens récents';

  @override
  String get noExamsTitle => 'Aucun examen pour le moment';

  @override
  String get noExamsMessage =>
      'Vos résultats s\'affichent ici après votre premier examen.';

  @override
  String get passed => 'Réussi';

  @override
  String get notPassed => 'Échoué';

  @override
  String get allCategories => 'Tout';

  @override
  String lessonsCompleted(int done, int total) {
    return '$done cours terminés sur $total';
  }

  @override
  String get logInForLessons => 'Connectez-vous pour ouvrir vos cours.';

  @override
  String get noLessonsTitle => 'Aucun cours trouvé';

  @override
  String get statusLocked => 'Verrouillé';

  @override
  String get statusNotStarted => 'Pas commencé';

  @override
  String get statusInProgress => 'En cours';

  @override
  String get statusCompleted => 'Terminé';

  @override
  String get tierFree => 'Gratuit';

  @override
  String get lockedTitle => 'Ce cours est verrouillé';

  @override
  String get lockedMessage =>
      'Votre formule n\'inclut pas ce cours, ou elle a expiré.';

  @override
  String get lockedGuestMessage =>
      'Connectez-vous pour voir si votre formule inclut ce cours.';

  @override
  String get playerComingTitle => 'Lecteur de cours pas encore disponible';

  @override
  String get playerComingMessage =>
      'La lecture des cours dans l\'application est en cours de développement.';

  @override
  String get heroTitle => 'Préparez-vous à passer l\'examen provisoire.';

  @override
  String get heroDesc =>
      'Entraînez-vous sur 20 questions en 20 minutes et apprenez le code de la route.';

  @override
  String get faqTitle => 'Questions';

  @override
  String get faqRefundQuestion => 'Puis-je être remboursé ?';

  @override
  String get faqRefundAnswer =>
      'Si vous rencontrez un problème dans les 2 heures suivant le paiement et que vous n\'avez pas utilisé le système, vous pouvez demander un remboursement en appelant le +250786105077.';

  @override
  String get faqExamQuestion => 'Quand puis-je passer les examens ?';

  @override
  String get faqExamAnswer =>
      'Les examens sont disponibles 24h/24 et 7j/7. Vous pouvez commencer un examen quand vous le souhaitez.';

  @override
  String get plansTitle => 'Forfaits';

  @override
  String get plansEmpty => 'Aucun tarif disponible pour le moment.';

  @override
  String get planExams => 'Examens uniquement';

  @override
  String get planBundles => 'Cours et examens';

  @override
  String get taglineExam => 'Examens uniquement';

  @override
  String get taglineLearning => 'Cours complets';

  @override
  String get taglineBundle => 'Examens et cours';

  @override
  String get mostPopular => 'LE PLUS POPULAIRE';

  @override
  String get promotion => 'PROMOTION';

  @override
  String get buyNow => 'Acheter maintenant';

  @override
  String priceRwf(String amount) {
    return '$amount RWF';
  }

  @override
  String get buyOrRenew => 'Acheter ou renouveler un forfait';

  @override
  String get viewPlans => 'Voir les forfaits';

  @override
  String get noAccountSeePlans => 'Pas de compte ? Voir les forfaits';

  @override
  String get linkFailed => 'Votre téléphone n\'a pas pu ouvrir ceci.';

  @override
  String get buyPlanTitle => 'Acheter un forfait';

  @override
  String get planUnavailable => 'Ce forfait n\'est plus disponible';

  @override
  String get stageDetails => 'Infos';

  @override
  String get stagePay => 'Payer';

  @override
  String get stageConfirm => 'Confirmer';

  @override
  String get payPhoneLabel => 'Numéro MTN utilisé pour payer';

  @override
  String get payPhoneInvalid =>
      'Entrez un numéro MTN : 10 chiffres commençant par 078 ou 079.';

  @override
  String get momoNameLabel => 'Nom sur votre compte MoMo';

  @override
  String get momoNameRequired => 'Entrez le nom de votre compte MoMo.';

  @override
  String get payingForAccount => 'Paiement pour votre compte';

  @override
  String mtnRequired(String phone) {
    return 'MoMo nécessite un numéro MTN (078 ou 079), mais votre compte en utilise un autre. Appelez le $phone.';
  }

  @override
  String get continueLabel => 'Continuer';

  @override
  String dialInstruction(String phone) {
    return 'Composez ce code depuis le $phone';
  }

  @override
  String get openDialer => 'Ouvrir le clavier téléphonique';

  @override
  String get dialerFailed =>
      'Le clavier ne s\'est pas ouvert. Copiez le code et composez-le.';

  @override
  String get copyCode => 'Copier le code';

  @override
  String get codeCopied => 'Code copié';

  @override
  String checkRecipient(String name) {
    return 'Vérifiez que le nom affiché est $name.';
  }

  @override
  String get approvePin =>
      'Confirmez avec votre code PIN MoMo. L\'application ne le demande jamais.';

  @override
  String get havePaid => 'J\'ai payé';

  @override
  String get changeDetails => 'Retour aux informations';

  @override
  String notReceived(String phone) {
    return 'Aucun paiement reçu pour le moment. Attendez environ 30 secondes et réessayez. Si vous avez été débité, appelez le $phone.';
  }

  @override
  String get confirmedTitle => 'Paiement reçu';

  @override
  String get confirmedMessage => 'Votre nouvel accès est actif.';

  @override
  String get goToExams => 'Aller aux examens';

  @override
  String get smsTitle => 'Paiement reçu';

  @override
  String smsHelp(String phone) {
    return 'Rien après quelques minutes ? Appelez le $phone';
  }

  @override
  String get showCodeAgain => 'Afficher à nouveau le code';

  @override
  String get examReady => 'Prêt pour l\'examen ?';

  @override
  String get examQuestions => 'Questions';

  @override
  String get examMinutes => 'Minutes';

  @override
  String get examPassMark => 'Pour réussir';

  @override
  String get examRuleOneAnswer => 'Chaque question a une seule bonne réponse.';

  @override
  String get examRuleChange =>
      'Vous pouvez modifier vos réponses avant d\'envoyer.';

  @override
  String get examRuleSubmit =>
      'Après l\'envoi, vos réponses ne peuvent plus être modifiées.';

  @override
  String get examInAppSoon =>
      'Les examens dans l\'application sont en cours de développement. Utilisez le site pour le moment.';

  @override
  String get openWebsite => 'Ouvrir le site';

  @override
  String moreFeatures(int count) {
    return '+$count de plus';
  }

  @override
  String get showLess => 'Réduire';

  @override
  String get forgotPasswordLink => 'Mot de passe oublié ?';

  @override
  String get errorInvalidCredentials => 'Numéro ou mot de passe incorrect.';

  @override
  String get errorAccountDisabled =>
      'Ce compte n\'est pas actif. Contactez le support.';

  @override
  String get errorDeviceBlocked =>
      'Ce téléphone est bloqué. Contactez le support.';

  @override
  String get errorPurchasesNotAvailable =>
      'L\'achat n\'est pas encore disponible dans l\'application. Les offres se gèrent sur notre site.';

  @override
  String get deviceLimitTitle => 'Trop de téléphones';

  @override
  String get deviceLimitBody =>
      'Votre compte est connecté sur le nombre maximum de téléphones. Choisissez-en un à retirer, puis connectez-vous sur celui-ci.';

  @override
  String get deviceRemoveAndLogIn => 'Retirer et se connecter';

  @override
  String deviceLastSeen(String date) {
    return 'Dernière utilisation $date';
  }

  @override
  String get deviceUnnamed => 'Téléphone Android';

  @override
  String get cancel => 'Annuler';

  @override
  String get recoverTitle => 'Réinitialiser le mot de passe';

  @override
  String get recoverIntro =>
      'Entrez votre numéro. Nous vous enverrons un code à 6 chiffres par SMS.';

  @override
  String get recoverSend => 'Envoyer le code';

  @override
  String recoverCodeSent(String phone) {
    return 'Nous avons envoyé un code au $phone. Il ne sert qu\'une fois et expire dans 10 minutes.';
  }

  @override
  String get recoverCodeLabel => 'Code à 6 chiffres';

  @override
  String get recoverNewPasswordLabel => 'Nouveau mot de passe';

  @override
  String get recoverNewPasswordHint => 'Au moins 8 caractères';

  @override
  String get recoverSave => 'Enregistrer';

  @override
  String get recoverDone =>
      'Mot de passe enregistré. Connectez-vous avec le nouveau.';

  @override
  String get recoverBackToLogin => 'Retour à la connexion';

  @override
  String get errorCodeInvalid => 'Ce code n\'est pas correct.';

  @override
  String get errorCodeExpired => 'Ce code a expiré. Demandez-en un nouveau.';

  @override
  String get errorCodeLocked =>
      'Trop de codes erronés. Demandez-en un nouveau.';

  @override
  String get errorWeakPassword => 'Utilisez au moins 8 caractères.';

  @override
  String get errorWaitMoment => 'Patientez un instant avant de redemander.';

  @override
  String get codeRequired => 'Entrez le code à 6 chiffres.';

  @override
  String get devicesTitle => 'Mes téléphones';

  @override
  String get devicesIntro =>
      'Ces téléphones sont connectés à votre compte. Retirez ceux que vous n\'utilisez pas ou ne reconnaissez pas.';

  @override
  String get deviceThisPhone => 'Ce téléphone';

  @override
  String get deviceRemove => 'Retirer';

  @override
  String get deviceRemoveConfirm =>
      'Retirer ce téléphone ? Il sera déconnecté.';

  @override
  String get devicesEmpty => 'Aucun téléphone trouvé.';

  @override
  String get myPlanTitle => 'Mon offre et mes paiements';

  @override
  String get examCreditsTitle => 'Tentatives d\'examen';

  @override
  String validUntil(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String get learningPlanTitle => 'Offre de cours';

  @override
  String get noLearningPlan => 'Vous avez accès aux cours gratuits.';

  @override
  String get paymentHistoryTitle => 'Historique des paiements';

  @override
  String get paymentsEmpty => 'Aucun paiement pour le moment.';

  @override
  String get paymentConfirmed => 'Confirmé';

  @override
  String get paymentUnderReview => 'En cours de vérification';

  @override
  String get paymentRejected => 'Refusé';

  @override
  String invoiceNumber(String number) {
    return 'Facture $number';
  }

  @override
  String get manageOnWebsite =>
      'Les offres et paiements se gèrent sur notre site. Votre offre apparaît ici après paiement.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'Aucune notification.';

  @override
  String notifPaymentConfirmed(String plan) {
    return 'Paiement reçu : $plan';
  }

  @override
  String notifNewDevice(String device) {
    return 'Un nouveau téléphone s\'est connecté : $device';
  }

  @override
  String get notifPasswordChanged => 'Votre mot de passe a été modifié.';

  @override
  String notifExamPassed(int score, int total) {
    return 'Résultat : $score sur $total. Réussi.';
  }

  @override
  String notifExamFailed(int score, int total) {
    return 'Résultat : $score sur $total. Non réussi.';
  }

  @override
  String get notifUnknown => 'Nouvelle notification';

  @override
  String get markAllRead => 'Tout marquer comme lu';

  @override
  String get updateRequiredTitle => 'Mettez à jour l\'application';

  @override
  String get updateRequiredBody =>
      'Cette version n\'est plus prise en charge. Mettez à jour Umuhanda Academy depuis Google Play pour continuer.';

  @override
  String get navMyPlan => 'Mon offre et mes paiements';

  @override
  String get navDevices => 'Mes téléphones';

  @override
  String get navNotifications => 'Notifications';

  @override
  String attemptsLeftCount(int count) {
    return '$count tentatives restantes';
  }

  @override
  String get noExamAttempts => 'Vous n\'avez aucune tentative d\'examen.';

  @override
  String get examHubIntro =>
      '20 questions, 20 minutes. Il faut 12 bonnes réponses pour réussir.';

  @override
  String get examStart => 'Commencer l\'examen';

  @override
  String get examStartNeedsAttempts =>
      'Vous n\'avez plus de tentatives. Les offres se gèrent sur notre site.';

  @override
  String get examStartNeedsSignIn => 'Connectez-vous pour passer un examen.';

  @override
  String get examStartNeedsInternet =>
      'Démarrer un examen nécessite une connexion internet.';

  @override
  String get examResume => 'Reprendre votre examen';

  @override
  String get examPastResults => 'Résultats précédents';

  @override
  String get examHistoryEmpty => 'Aucun examen passé.';

  @override
  String get examAttemptsNote => 'Démarrer un examen utilise une tentative.';

  @override
  String examQuestionOf(int n, int total) {
    return 'Question $n sur $total';
  }

  @override
  String examTimeLeft(String time) {
    return '$time restant';
  }

  @override
  String get examPrevious => 'Précédent';

  @override
  String get examNext => 'Suivant';

  @override
  String get examFinish => 'Terminer';

  @override
  String get examSubmitTitle => 'Envoyer vos réponses ?';

  @override
  String examSubmitBody(int answered, int total) {
    return '$answered réponses sur $total. Vous ne pourrez plus les modifier.';
  }

  @override
  String get examSubmit => 'Envoyer';

  @override
  String get examKeepGoing => 'Continuer';

  @override
  String get examQuestionList => 'Questions';

  @override
  String get examImageUnavailable => 'L\'image n\'a pas pu être chargée.';

  @override
  String get examTimeUp => 'Le temps est écoulé. Vos réponses sont envoyées.';

  @override
  String get examLeaveTitle => 'Quitter l\'examen ?';

  @override
  String get examLeaveBody =>
      'Vos réponses sont enregistrées sur ce téléphone et le temps continue. Vous pouvez revenir depuis la page Examens.';

  @override
  String get examLeave => 'Quitter';

  @override
  String get errorExamAccessDenied =>
      'Vous n\'avez plus de tentatives, ou votre accès a pris fin.';

  @override
  String get errorExamExpired => 'Le temps de cet examen est écoulé.';

  @override
  String get errorExamClosed => 'Cet examen est déjà terminé.';

  @override
  String get resultTitle => 'Votre résultat';

  @override
  String get resultPassed => 'Réussi';

  @override
  String get resultFailed => 'Non réussi';

  @override
  String resultScore(int score, int total) {
    return '$score sur $total';
  }

  @override
  String get resultPassMark => 'Note pour réussir : 12 sur 20';

  @override
  String get resultReview => 'Revoir vos réponses';

  @override
  String get resultYourAnswer => 'Votre réponse';

  @override
  String get resultCorrectAnswer => 'Bonne réponse';

  @override
  String get resultNoAnswer => 'Pas de réponse';

  @override
  String get resultCorrect => 'Correct';

  @override
  String get resultWrong => 'Incorrect';

  @override
  String get explanationTitle => 'Explication';

  @override
  String get explanationWarning =>
      'Choisir une réponse affiche l\'explication. Vous ne pourrez plus la changer.';

  @override
  String get explanationFinal => 'Votre réponse est maintenant définitive.';

  @override
  String get explanationShow => 'Voir l\'explication';

  @override
  String get explanationLoading => 'Chargement de l\'explication';

  @override
  String get offlineBanner =>
      'Vous êtes hors ligne. Les cours enregistrés et les examens hors ligne fonctionnent.';

  @override
  String get offlineSectionTitle => 'Examens sans internet';

  @override
  String get offlineSectionIntro =>
      'Préparez des examens maintenant et passez-les plus tard sans internet. Ils utilisent vos tentatives tout de suite.';

  @override
  String get offlinePrepare => 'Préparer des examens hors ligne';

  @override
  String get offlinePreparing => 'Préparation…';

  @override
  String offlineReady(int count) {
    return '$count examens prêts';
  }

  @override
  String offlineUseBefore(String date) {
    return 'À passer avant le $date';
  }

  @override
  String get offlineTake => 'Passer un examen hors ligne';

  @override
  String get offlineSaved =>
      'Enregistré. Votre résultat apparaîtra à la reconnexion.';

  @override
  String get offlineNoneReady => 'Aucun examen prêt.';

  @override
  String get offlineWaitingResult => 'En attente d\'envoi';

  @override
  String get offlineNeedsRegisteredPhone =>
      'Les examens hors ligne nécessitent d\'être connecté sur ce téléphone.';

  @override
  String get errorPackAlreadyIssued =>
      'Vous avez déjà des examens hors ligne à terminer. Passez-les d\'abord.';

  @override
  String syncWaiting(int count) {
    return '$count en attente d\'envoi';
  }

  @override
  String get syncNow => 'Envoyer maintenant';

  @override
  String get syncSending => 'Envoi…';

  @override
  String get syncRejectedTitle => 'Non accepté';

  @override
  String syncRejectedExam(String reason) {
    return 'Un examen hors ligne n\'a pas été accepté : $reason';
  }

  @override
  String get syncDismiss => 'Ignorer';

  @override
  String get syncReasonExpired => 'il n\'a pas été envoyé à temps';

  @override
  String get syncReasonUsed => 'il a déjà été envoyé';

  @override
  String get syncReasonOther => 'le serveur l\'a refusé';

  @override
  String syncLogoutWarning(int count) {
    return '$count examens hors ligne ne sont pas encore envoyés. Reconnectez-vous plus tard sur ce téléphone pour les envoyer.';
  }

  @override
  String get lessonVideoNeedsInternet =>
      'Les vidéos nécessitent internet. Vos fichiers enregistrés fonctionnent.';

  @override
  String get lessonWatchedLabel => 'Vu';

  @override
  String get lessonMarkWatched => 'Marquer comme vu';

  @override
  String get lessonVideoUnavailable => 'Ce cours n\'a pas de vidéo.';

  @override
  String get lessonFilesTitle => 'Fichiers d\'étude';

  @override
  String get lessonNoFiles => 'Aucun fichier pour ce cours.';

  @override
  String get fileDownload => 'Enregistrer sur ce téléphone';

  @override
  String get fileSaved => 'Enregistré sur ce téléphone';

  @override
  String get fileOpen => 'Ouvrir';

  @override
  String get fileRemove => 'Retirer de ce téléphone';

  @override
  String get fileDownloading => 'Enregistrement…';

  @override
  String get fileNeedsInternet =>
      'Connectez-vous à internet pour enregistrer ce fichier.';

  @override
  String fileSizeKb(String kb) {
    return '$kb Ko';
  }

  @override
  String get errorFileOpen => 'Aucune application ne peut ouvrir ce fichier.';

  @override
  String get lessonOpen => 'Ouvrir le cours';

  @override
  String get paidHasPassword =>
      'Nous avons envoyé un nouveau mot de passe sur votre téléphone par SMS. Connectez-vous avec pour voir votre accès.';

  @override
  String paidPasswordSent(String phone) {
    return 'Nous avons envoyé votre mot de passe au $phone par SMS. Utilisez-le pour vous reconnecter.';
  }

  @override
  String get errorNotAvailableYet =>
      'Ce service n\'est pas encore disponible sur le serveur. Réessayez plus tard.';
}
