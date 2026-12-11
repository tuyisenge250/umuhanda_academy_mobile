import 'package:flutter/material.dart';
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
import '../../core/widgets/failure_text.dart';
import '../../l10n/app_localizations.dart';
import '../../core/sync/sync_controller.dart';
import '../authentication/auth_controller.dart';
import '../dashboard/student_repository.dart';
import 'language_access.dart';

/// Profile details are read only: the server offers students no way to edit
/// them.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navAccount)),
      body: PageBody(
        children: [
          if (userId != null) ...[
            _Profile(userId),
            const SizedBox(height: AppSpacing.xl),
          ],
          Text(l10n.language, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          _LanguagePicker(userId: userId),
          const SizedBox(height: AppSpacing.lg),
          SurfaceBox(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (userId != null) ...[
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(l10n.navMyPlan),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.myPlan),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.notifications_none),
                    title: Text(l10n.navNotifications),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.notifications),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.phone_android),
                    title: Text(l10n.navDevices),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.devices),
                  ),
                  const Divider(),
                ],
                ListTile(
                  leading: const Icon(Icons.sell_outlined),
                  title: Text(l10n.plansTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.plans),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.call_outlined),
                  title: Text(l10n.callSupport(supportPhoneNumber)),
                  onTap: () => openLink(context, ref, supportCallLink),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: const Text('WhatsApp'),
                  onTap: () => openLink(context, ref, supportWhatsAppLink),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.faqTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          SurfaceBox(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Question(l10n.faqRefundQuestion, l10n.faqRefundAnswer),
                const Divider(),
                _Question(l10n.faqExamQuestion, l10n.faqExamAnswer),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          if (userId == null)
            FilledButton(
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.logIn),
            )
          else ...[
            // Exams done offline stay on this phone until they are sent.
            if ((ref.watch(pendingCountProvider).valueOrNull ?? 0) > 0) ...[
              NoticeBox(
                l10n.syncLogoutWarning(
                  ref.watch(pendingCountProvider).valueOrNull ?? 0,
                ),
                icon: Icons.cloud_upload_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            OutlinedButton(
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
              child: Text(l10n.logOut),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.logOutNote,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// The three languages. A visitor may pick any, on this phone only. A signed-in
/// student's language is kept on the server, which only allows the languages
/// their plans cover: the others are shown but cannot be chosen.
class _LanguagePicker extends ConsumerStatefulWidget {
  const _LanguagePicker({required this.userId});

  final String? userId;

  @override
  ConsumerState<_LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends ConsumerState<_LanguagePicker> {
  /// Each language is named in itself, so it can be found whatever the current
  /// language is.
  static const _languageNames = {
    'rw': 'Ikinyarwanda',
    'en': 'English',
    'fr': 'Français',
  };

  bool _saving = false;

  Future<void> _choose(Locale locale) async {
    final userId = widget.userId;
    final controller = ref.read(localeControllerProvider.notifier);
    final known = userId == null
        ? null
        : ref.read(languageAccessProvider(userId)).valueOrNull;
    if (userId == null || (known != null && !known.serverDecides)) {
      await controller.select(locale);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(languageRepositoryProvider)
          .change(userId, locale.languageCode);
      await controller.select(locale);
      ref.invalidate(languageAccessProvider(userId));
    } on AppFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(AppLocalizations.of(context), failure)),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(localeControllerProvider);
    final userId = widget.userId;
    final known = userId == null
        ? null
        : ref.watch(languageAccessProvider(userId)).valueOrNull;

    // Kinyarwanda is open to everyone. Until the server has answered, a
    // student otherwise keeps the language they have.
    bool open(Locale locale) {
      if (userId == null || locale.languageCode == 'rw') return true;
      if (known == null) return locale == selected;
      return !known.serverDecides || known.allowed.contains(locale.languageCode);
    }

    return SurfaceBox(
      padding: EdgeInsets.zero,
      child: RadioGroup<Locale>(
        groupValue: selected,
        onChanged: (locale) {
          if (locale != null && !_saving) _choose(locale);
        },
        child: Column(
          children: [
            for (final locale in supportedAppLocales)
              RadioListTile<Locale>(
                value: locale,
                enabled: open(locale) && !_saving,
                title: Text(_languageNames[locale.languageCode]!),
                subtitle: open(locale) ? null : Text(l10n.languageNotInPlan),
              ),
            if (_saving) const LinearProgressIndicator(minHeight: 2),
          ],
        ),
      ),
    );
  }
}

/// Name and number. Left out while loading or if loading fails, so that logging
/// out and changing language always work.
class _Profile extends ConsumerWidget {
  const _Profile(this.userId);

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(dashboardProvider(userId)).valueOrNull?.profile;
    if (profile == null) return const SizedBox.shrink();

    return SurfaceBox(
      filled: true,
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.blueFill,
          foregroundColor: AppColors.black,
          child: Text(profile.displayName.characters.first.toUpperCase()),
        ),
        title: Text(
          profile.displayName,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(profile.phoneNumber),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.question, this.answer);

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      childrenPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(
        question,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      children: [Text(answer)],
    );
  }
}
