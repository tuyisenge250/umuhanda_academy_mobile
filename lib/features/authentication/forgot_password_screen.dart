import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/exceptions/app_failure.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import 'auth_repository.dart';
import 'phone_number.dart';

/// Forgotten password, or the first password after paying: an SMS code, then a
/// new password. Nothing here reveals whether a number is registered.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({this.initialPhone, super.key});

  final String? initialPhone;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _State();
}

enum _Step { phone, code, done }

class _State extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initialPhone);
  final _code = TextEditingController();
  final _password = TextEditingController();
  _Step _step = _Step.phone;
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, _Step next) async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      setState(() {
        _step = next;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final phone = normalizeRwandanPhone(_phone.text);
    final repository = ref.read(authRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.signIn),
        ),
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            Text(l10n.recoverTitle, style: text.headlineMedium),
            const SizedBox(height: AppSpacing.lg),
            if (_step == _Step.done) ...[
              NoticeBox(l10n.recoverDone, icon: Icons.check_circle_outline),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.signIn),
                child: Text(l10n.recoverBackToLogin),
              ),
            ] else
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_step == _Step.phone) ...[
                      Text(l10n.recoverIntro),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        key: const Key('recoverPhoneField'),
                        controller: _phone,
                        enabled: !_busy,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.phoneLabel,
                          hintText: '078XXXXXXX',
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? l10n.phoneRequired
                            : normalizeRwandanPhone(v!) == null
                            ? l10n.phoneInvalid
                            : null,
                      ),
                    ] else ...[
                      Text(l10n.recoverCodeSent(phone ?? _phone.text)),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        key: const Key('recoverCodeField'),
                        controller: _code,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        decoration: InputDecoration(
                          labelText: l10n.recoverCodeLabel,
                          counterText: '',
                        ),
                        validator: (v) => RegExp(r'^\d{6}$').hasMatch(v ?? '')
                            ? null
                            : l10n.codeRequired,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        key: const Key('recoverPasswordField'),
                        controller: _password,
                        enabled: !_busy,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: l10n.recoverNewPasswordLabel,
                          helperText: l10n.recoverNewPasswordHint,
                        ),
                        validator: (v) => (v ?? '').length < 8
                            ? l10n.errorWeakPassword
                            : null,
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      NoticeBox(
                        _message(l10n, _error!),
                        icon: Icons.error_outline,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _step == _Step.phone
                                ? _run(
                                    () => repository.requestResetCode(
                                      normalizeRwandanPhone(_phone.text)!,
                                    ),
                                    _Step.code,
                                  )
                                : _run(
                                    () => repository.resetPassword(
                                      phoneNumber: normalizeRwandanPhone(
                                        _phone.text,
                                      )!,
                                      code: _code.text,
                                      newPassword: _password.text,
                                    ),
                                    _Step.done,
                                  ),
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              _step == _Step.phone
                                  ? l10n.recoverSend
                                  : l10n.recoverSave,
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _message(AppLocalizations l10n, Object error) {
    if (error is AppFailure) {
      switch (error.code) {
        case 'OTP_INVALID':
          return l10n.errorCodeInvalid;
        case 'OTP_EXPIRED':
          return l10n.errorCodeExpired;
        case 'OTP_LOCKED':
          return l10n.errorCodeLocked;
        case 'WEAK_PASSWORD':
          return l10n.errorWeakPassword;
        case 'RATE_LIMITED':
          return l10n.errorWaitMoment;
      }
    }
    return failureMessage(l10n, error);
  }
}
