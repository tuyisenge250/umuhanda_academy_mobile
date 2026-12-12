import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/state_view.dart';
import '../../features/account/devices_screen.dart';
import '../../features/account/my_plan_screen.dart';
import '../../features/account/notifications_screen.dart';
import '../../features/authentication/auth_controller.dart';
import '../../features/authentication/forgot_password_screen.dart';
import '../../features/authentication/sign_in_screen.dart';
import '../../features/exams/exam_history_screen.dart';
import '../../features/exams/exam_models.dart';
import '../../features/exams/exam_result_screen.dart';
import '../../features/exams/exam_run_screen.dart';
import '../../features/examinations/examinations_screen.dart';
import '../../features/landing/landing_screen.dart';
import '../../features/lessons/lesson_detail_screen.dart';
import '../../features/lessons/lessons_screen.dart';
import '../../features/payments/checkout_screen.dart';
import '../../features/plans/plans_repository.dart';
import '../../features/plans/plans_screen.dart';
import '../../features/profile/account_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../l10n/app_localizations.dart';
import 'app_routes.dart';
import 'app_shell.dart';

export 'app_routes.dart';

/// The tabs are open to guests: the welcome page, plans and lesson list are
/// public, and screens that need an account show a sign-in prompt in place of
/// private data.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    redirect: (context, state) {
      // The welcome page is for visitors. A student, at launch or coming back
      // to it, goes on to where a student starts.
      if (state.matchedLocation == AppRoutes.home) return _studentStart(ref);
      if (state.matchedLocation == AppRoutes.signIn &&
          ref.read(currentUserIdProvider) != null) {
        return AppRoutes.signedInStart;
      }
      // Sign-in-only release: there is nowhere to pay inside the app.
      if (state.matchedLocation.startsWith('/pay/') &&
          !ref.read(appConfigProvider).purchasesEnabled) {
        return AppRoutes.plans;
      }
      return null;
    },
    routes: [
      // These are outside the shell, so they cover the bottom navigation.
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const _Welcome(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => SignInScreen(
          initialPhone: state.extra is String ? state.extra as String : null,
        ),
      ),
      // Tapping the link in an SMS. A visitor is signed in with it. A student
      // who is already signed in stays on their own account: a link must not
      // swap it.
      GoRoute(
        path: AppRoutes.loginLink,
        redirect: (context, state) => _studentStart(ref),
        builder: (context, state) {
          // The same names the website reads.
          final query = state.uri.queryParameters;
          return SignInScreen(
            // Another link starts the page again with its own details.
            key: ValueKey(state.uri),
            initialPhone: query['phone_number'] ?? query['phone'],
            initialPassword: query['password'],
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(
          initialPhone: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.examRun,
        // Needs the open exam it was given; without one there is nothing to show.
        redirect: (context, state) =>
            state.extra is ExamSession ? null : AppRoutes.exams,
        builder: (context, state) =>
            ExamRunScreen(session: state.extra! as ExamSession),
      ),
      GoRoute(
        path: AppRoutes.examResultPattern,
        builder: (context, state) => ExamResultScreen(
          resultId: state.pathParameters['id']!,
          preloaded: state.extra is ExamResult ? state.extra as ExamResult : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.examHistory,
        builder: (context, state) => const ExamHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.lessonPattern,
        builder: (context, state) =>
            LessonDetailScreen(lessonId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.myPlan,
        builder: (context, state) => const MyPlanScreen(),
      ),
      GoRoute(
        path: AppRoutes.devices,
        builder: (context, state) => const DevicesScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.plans,
        builder: (context, state) => PlansScreen(
          group: PlanGroup.values
              .asNameMap()[state.uri.queryParameters['group']],
        ),
      ),
      GoRoute(
        path: AppRoutes.checkoutPattern,
        builder: (context, state) =>
            CheckoutScreen(planId: state.pathParameters['planId']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          _branch(AppRoutes.lessons, const LessonsScreen()),
          _branch(AppRoutes.exams, const ExaminationsScreen()),
          _branch(AppRoutes.progress, const ProgressScreen()),
          _branch(AppRoutes.account, const AccountScreen()),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        body: StateView(
          icon: Icons.error_outline,
          title: l10n.pageNotFound,
          actionLabel: l10n.navHome,
          onAction: () => context.go(AppRoutes.home),
        ),
      );
    },
  );
  ref.onDispose(router.dispose);
  return router;
});

/// A student who is signed in starts on the exams; a visitor stays on the
/// welcome page. Reading the saved sign-in does not use the network.
Future<String?> _studentStart(Ref ref) async =>
    await ref.read(authControllerProvider.future) is SignedIn
    ? AppRoutes.signedInStart
    : null;

/// What the welcome page shows. A student never sees it: they are sent on
/// before it is built, so only a placeholder is shown meanwhile.
class _Welcome extends ConsumerWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(authControllerProvider).valueOrNull) {
        SignedOut(:final sessionExpired) => LandingScreen(
          sessionExpired: sessionExpired,
        ),
        _ => const Scaffold(body: SafeArea(child: LoadingPlaceholder())),
      };
}

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => screen)],
);
