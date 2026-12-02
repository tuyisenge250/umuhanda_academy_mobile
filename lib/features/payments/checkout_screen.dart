import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/config/app_config.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/utils/external_links.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../core/widgets/state_view.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';
import '../authentication/phone_number.dart';
import '../dashboard/student_repository.dart';
import '../lessons/lessons_repository.dart';
import '../plans/plans_repository.dart';
import 'payment_repository.dart';

/// Buying one plan with MTN MoMo.
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({required this.planId, super.key});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(localeControllerProvider).languageCode;
    final userId = ref.watch(currentUserIdProvider);

    return AsyncContent<List<Plan>>(
      value: ref.watch(plansProvider(language)),
      onRetry: () => ref.invalidate(plansProvider(language)),
      builder: (plans) {
        final plan = plans.where((p) => p.id == planId).firstOrNull;
        if (plan == null) {
          return StateView(
            icon: Icons.sell_outlined,
            title: l10n.planUnavailable,
            actionLabel: l10n.viewPlans,
            onAction: () => context.go(AppRoutes.plans),
          );
        }
        // A new key starts over if the student signs in or out.
        return _Checkout(
          key: ValueKey('${plan.id}/$userId'),
          plan: plan,
          userId: userId,
        );
      },
    ).inScaffold(l10n.buyPlanTitle);
  }
}

extension on Widget {
  Widget inScaffold(String title) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(child: this),
  );
}

enum _Step { details, pay, confirmed, checkSms }

class _Checkout extends ConsumerStatefulWidget {
  const _Checkout({required this.plan, required this.userId, super.key});

  final Plan plan;

  /// Null for a visitor who is not signed in.
  final String? userId;

  @override
  ConsumerState<_Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends ConsumerState<_Checkout> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();

  _Step _step = _Step.details;
  bool _busy = false;
  String? _notice;

  /// The number the student will pay from.
  String _payingNumber = '';

  /// Proves to the server that this phone started this purchase.
  String? _claimSecret;

  /// Access before paying, and after the payment is seen.
  Entitlement? _before;
  Entitlement? _after;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Runs one server action at a time and shows its failure.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _notice = failureMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continueAsStudent(StudentProfile profile) => _run(() async {
    // Remembered so that new access can be recognised afterwards.
    final before = await ref
        .read(paymentRepositoryProvider)
        .entitlement(widget.userId!);
    final checkout = await ref
        .read(paymentRepositoryProvider)
        .startCheckout(
          phoneNumber: profile.phoneNumber,
          planId: widget.plan.id,
          languageCode: ref.read(localeControllerProvider).languageCode,
        );
    if (!mounted) return;
    setState(() {
      _before = before;
      _claimSecret = checkout.claimSecret;
      _payingNumber = profile.phoneNumber;
      _step = _Step.pay;
    });
  });

  Future<void> _continueAsVisitor() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final number = normalizeRwandanPhone(_phone.text)!;
    await _run(() async {
      final checkout = await ref
          .read(paymentRepositoryProvider)
          .startCheckout(
            phoneNumber: number,
            planId: widget.plan.id,
            name: _name.text.trim(),
            languageCode: ref.read(localeControllerProvider).languageCode,
          );
      if (!mounted) return;
      setState(() {
        _claimSecret = checkout.claimSecret;
        _payingNumber = number;
        _step = _Step.pay;
      });
    });
  }

  Future<void> _checkPayment() async {
    final userId = widget.userId;
    final l10n = AppLocalizations.of(context);
    // A visitor has no session, so the server cannot show their account. It
    // answers the one question that matters: was THIS purchase paid? If so, an
    // SMS code is on its way and they choose their password with it.
    if (userId == null) {
      await _run(() async {
        final paid = await ref
            .read(paymentRepositoryProvider)
            .isPaid(phoneNumber: _payingNumber, claimSecret: _claimSecret ?? '');
        if (!mounted) return;
        if (paid) {
          setState(() => _step = _Step.checkSms);
        } else {
          setState(() => _notice = l10n.notReceived(supportPhoneNumber));
        }
      });
      return;
    }
    await _run(() async {
      final now = await ref.read(paymentRepositoryProvider).entitlement(userId);
      if (!mounted) return;
      if (_before!.isIncreasedBy(now)) {
        ref.invalidate(dashboardProvider(userId));
        ref.invalidate(lessonsProvider);
        setState(() {
          _after = now;
          _step = _Step.confirmed;
        });
      } else {
        setState(() => _notice = l10n.notReceived(supportPhoneNumber));
      }
    });
  }

  void _backToDetails() => setState(() {
    _step = _Step.details;
    _notice = null;
  });

  @override
  Widget build(BuildContext context) {
    final onPayStep = _step == _Step.pay;
    // The system back button returns to the details first.
    return PopScope(
      canPop: !onPayStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToDetails();
      },
      child: switch (_step) {
        _Step.details => _details(context),
        _Step.pay => _pay(context),
        _Step.confirmed => _confirmed(context),
        _Step.checkSms => _checkSms(context),
      },
    );
  }

  Widget _summary(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SurfaceBox(
      filled: true,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: [
          Text(
            widget.plan.name,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            l10n.priceRwf(formatAmount(widget.plan.price)),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _busyButton(String label, VoidCallback onPressed) => FilledButton(
    onPressed: _busy ? null : onPressed,
    child: _busy
        ? const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          )
        : Text(label),
  );

  List<Widget> _noticeBlock() => [
    if (_notice != null) ...[
      NoticeBox(_notice!),
      const SizedBox(height: AppSpacing.lg),
    ],
  ];

  Widget _details(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final userId = widget.userId;

    return PageBody(
      children: [
        const _Progress(current: 0),
        const SizedBox(height: AppSpacing.lg),
        _summary(context),
        const SizedBox(height: AppSpacing.xl),
        // Exams and the lesson player are not built yet: say so before money
        // changes hands.
        NoticeBox(l10n.inAppNotice),
        const SizedBox(height: AppSpacing.xl),
        if (userId == null) ...[
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  key: const Key('payPhoneField'),
                  controller: _phone,
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.payPhoneLabel,
                    hintText: '078XXXXXXX',
                    errorMaxLines: 3,
                  ),
                  validator: (value) {
                    final number = normalizeRwandanPhone(value ?? '');
                    return number != null && isMtnNumber(number)
                        ? null
                        : l10n.payPhoneInvalid;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  key: const Key('payNameField'),
                  controller: _name,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.momoNameLabel,
                    errorMaxLines: 2,
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l10n.momoNameRequired
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ..._noticeBlock(),
          _busyButton(l10n.continueLabel, _continueAsVisitor),
        ] else
          ..._studentDetails(context, userId),
      ],
    );
  }

  List<Widget> _studentDetails(BuildContext context, String userId) {
    final l10n = AppLocalizations.of(context);
    final dashboard = ref.watch(dashboardProvider(userId));
    final profile = dashboard.valueOrNull?.profile;

    if (profile == null) {
      if (dashboard.hasError && !dashboard.isLoading) {
        return [
          NoticeBox(failureMessage(l10n, dashboard.error!)),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () => ref.invalidate(dashboardProvider(userId)),
            child: Text(l10n.tryAgain),
          ),
        ];
      }
      return [Text(l10n.loading, textAlign: TextAlign.center)];
    }

    if (!isMtnNumber(profile.phoneNumber)) {
      return [NoticeBox(l10n.mtnRequired(supportPhoneNumber))];
    }

    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.person_outline, color: AppColors.blue),
        title: Text(l10n.payingForAccount),
        subtitle: Text('${profile.displayName} · ${profile.phoneNumber}'),
      ),
      const SizedBox(height: AppSpacing.lg),
      ..._noticeBlock(),
      _busyButton(l10n.continueLabel, () => _continueAsStudent(profile)),
    ];
  }

  Widget _pay(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final config = ref.watch(appConfigProvider);
    final code = momoUssdCode(
      merchantCode: config.momoMerchantCode,
      amount: widget.plan.price,
    );

    return PageBody(
      children: [
        const _Progress(current: 1),
        const SizedBox(height: AppSpacing.lg),
        _summary(context),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.dialInstruction(_payingNumber),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        SurfaceBox(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () async {
            final failed = l10n.dialerFailed;
            final opened = await ref.read(linkOpenerProvider)(dialerLink(code));
            if (!opened && mounted) setState(() => _notice = failed);
          },
          icon: const Icon(Icons.dialpad),
          label: Text(l10n.openDialer),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: code));
            messenger.showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
          },
          icon: const Icon(Icons.copy),
          label: Text(l10n.copyCode),
        ),
        const SizedBox(height: AppSpacing.xl),
        NumberedStep(
          number: 1,
          title: l10n.checkRecipient(config.momoRecipientName),
        ),
        NumberedStep(number: 2, title: l10n.approvePin),
        ..._noticeBlock(),
        _busyButton(l10n.havePaid, _checkPayment),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _busy ? null : _backToDetails,
          child: Text(l10n.changeDetails),
        ),
      ],
    );
  }

  Widget _confirmed(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final access = _after!;
    final examEnd = access.examExpiresAt;
    final planName = access.planName;
    final planEnd = access.planExpiresAt;

    return PageBody(
      children: [
        _Outcome(
          icon: Icons.check,
          title: l10n.confirmedTitle,
          message: l10n.confirmedMessage,
        ),
        const SizedBox(height: AppSpacing.xl),
        SurfaceBox(
          filled: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${l10n.attemptsLeft}: ${access.examAttempts}'),
              if (examEnd != null && access.examAttempts > 0)
                Text(l10n.accessEnds(formatDateTime(examEnd))),
              if (planName != null)
                Text(
                  planEnd == null
                      ? planName
                      : l10n.planUntil(planName, formatDateTime(planEnd)),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          onPressed: () => context.go(AppRoutes.home),
          child: Text(l10n.goHome),
        ),
      ],
    );
  }

  Widget _checkSms(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageBody(
      children: [
        _Outcome(
          icon: Icons.sms_outlined,
          title: l10n.smsTitle,
          message: l10n.smsMessage(_payingNumber),
          pending: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.smsHelp(supportPhoneNumber), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          key: const Key('choosePassword'),
          onPressed: () =>
              context.go(AppRoutes.forgotPassword, extra: _payingNumber),
          child: Text(l10n.choosePassword),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: () => context.go(AppRoutes.signIn, extra: _payingNumber),
          child: Text(l10n.haveAPasswordLogIn),
        ),
      ],
    );
  }
}

/// Which of the three stages the student is on.
class _Progress extends StatelessWidget {
  const _Progress({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.stageDetails, l10n.stagePay, l10n.stageConfirm];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, label) in labels.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Semantics(
              selected: index == current,
              child: Column(
                children: [
                  Container(
                    height: 4,
                    color: index == current
                        ? AppColors.orange
                        : index < current
                        ? AppColors.blue
                        : AppColors.divider,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${index + 1}. $label',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: index == current
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.icon,
    required this.title,
    required this.message,
    this.pending = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xxl),
          CircleAvatar(
            radius: 44,
            backgroundColor: pending ? AppColors.orangeFill : AppColors.blue,
            child: Icon(
              icon,
              size: 44,
              color: pending ? AppColors.orange : AppColors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(title, style: text.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
