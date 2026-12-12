abstract final class AppRoutes {
  /// The welcome page. It is for visitors: a signed-in student is sent on to
  /// [signedInStart]. It is not one of the tabs.
  static const home = '/';

  /// The four tabs, in the order they appear.
  static const lessons = '/lessons';
  static const exams = '/exams';
  static const progress = '/progress';
  static const account = '/account';

  /// Where a signed-in student starts: after logging in, and when the app opens.
  static const signedInStart = exams;
  static const signIn = '/sign-in';

  /// The link in the SMS with the password. It is the website's address for
  /// signing in, so the same link opens the app or the website.
  static const loginLink = '/login';
  static const plans = '/plans';
  static const forgotPassword = '/forgot-password';
  static const lessonPattern = '/lesson/:id';
  static String lesson(String id) => '/lesson/${Uri.encodeComponent(id)}';
  static const examRun = '/exam/run';
  static const examHistory = '/exam/history';
  static const examResultPattern = '/exam/result/:id';
  static String examResult(String id) =>
      '/exam/result/${Uri.encodeComponent(id)}';
  static const myPlan = '/my-plan';
  static const devices = '/devices';
  static const notifications = '/notifications';

  /// The plans of one kind; [group] is a `PlanGroup` name.
  static String plansOfKind(String group) =>
      Uri(path: plans, queryParameters: {'group': group}).toString();

  /// Route pattern; build real paths with [checkout].
  static const checkoutPattern = '/pay/:planId';

  static String checkout(String planId) =>
      '/pay/${Uri.encodeComponent(planId)}';
}
