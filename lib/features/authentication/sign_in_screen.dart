import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/exceptions/app_failure.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/utils/external_links.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'phone_number.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.initialPhone, this.initialPassword, super.key});

  /// Filled in after a payment, so only the password is left to type.
  final String? initialPhone;

  /// From the link in an SMS. With a phone number as well, the student is
  /// signed in at once; if that fails, both stay filled in.
  final String? initialPassword;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initialPhone);
  late final _password = TextEditingController(text: widget.initialPassword);
  bool _obscure = true;
  bool _submitting = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialPhone != null && widget.initialPassword != null) {
      // The form can be checked only once it is on the screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _submit();
      });
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({String? revokeDeviceId}) async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signIn(
            phoneNumber: normalizeRwandanPhone(_phone.text)!,
            password: _password.text.trim(),
            revokeDeviceId: revokeDeviceId,
          );
      TextInput.finishAutofillContext();
      if (!mounted) return;
      context.go(AppRoutes.signedInStart);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _submitting = false;
      });
      // At the device limit the student can swap one of their phones for this one.
      final devices = error is AppFailure ? devicesToReplace(error) : null;
      if (devices != null && devices.isNotEmpty) {
        final chosen = await _chooseDeviceToReplace(devices);
        if (chosen != null && mounted) {
          setState(() => _error = null);
          await _submit(revokeDeviceId: chosen);
        }
      }
    }
  }

  Future<String?> _chooseDeviceToReplace(List<KnownDevice> devices) {
    final l10n = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.deviceLimitTitle),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.sm,
            ),
            child: Text(l10n.deviceLimitBody),
          ),
          for (final device in devices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, device.id),
              child: Text(
                [
                  device.name ?? l10n.deviceUnnamed,
                  if (device.lastSeenAt != null)
                    l10n.deviceLastSeen(formatDateTime(device.lastSeenAt!)),
                ].join(' · '),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final secondary = text.bodyMedium?.copyWith(color: AppColors.textSecondary);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                const _LanguagePicker(),
                const SizedBox(height: AppSpacing.xxl),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandLogo(height: 48),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(l10n.welcomeBack, style: text.headlineMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.signInHint, style: secondary),
                const SizedBox(height: AppSpacing.xxl),
                Form(
                  key: _form,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const Key('phoneField'),
                          controller: _phone,
                          enabled: !_submitting,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.telephoneNumberNational,
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.phoneLabel,
                            hintText: '078XXXXXXX',
                            errorMaxLines: 3,
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return l10n.phoneRequired;
                            }
                            return normalizeRwandanPhone(value!) == null
                                ? l10n.phoneInvalid
                                : null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          key: const Key('passwordField'),
                          controller: _password,
                          enabled: !_submitting,
                          obscureText: _obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            helperText: l10n.passwordHint,
                            helperMaxLines: 2,
                            errorMaxLines: 2,
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? l10n.showPassword
                                  : l10n.hidePassword,
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? l10n.passwordRequired
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  NoticeBox(
                    failureMessage(l10n, _error!),
                    icon: Icons.error_outline,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(l10n.logIn),
                ),
                const SizedBox(height: AppSpacing.xl),
                SurfaceBox(filled: true, child: Text(l10n.passwordBySms)),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  key: const Key('forgotPasswordLink'),
                  onPressed: () => context.push(
                    AppRoutes.forgotPassword,
                    extra: normalizeRwandanPhone(_phone.text),
                  ),
                  child: Text(
                    l10n.forgotPasswordLink,
                    textAlign: TextAlign.center,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(AppRoutes.plans),
                  child: Text(l10n.noAccountSeePlans),
                ),
                TextButton(
                  onPressed: () => openLink(context, ref, supportCallLink),
                  child: Text(
                    l10n.callSupport(supportPhoneNumber),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerRight,
      child: SegmentedButton<Locale>(
        showSelectedIcon: false,
        segments: [
          for (final locale in supportedAppLocales)
            ButtonSegment(
              value: locale,
              label: Text(locale.languageCode.toUpperCase()),
            ),
        ],
        selected: {ref.watch(localeControllerProvider)},
        onSelectionChanged: (selection) => ref
            .read(localeControllerProvider.notifier)
            .select(selection.single),
      ),
    );
  }
}
