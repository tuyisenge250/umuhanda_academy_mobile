import '../../l10n/app_localizations.dart';
import '../exceptions/app_failure.dart';

/// A sentence for the student. The server's own messages are Kinyarwanda only,
/// so the text is chosen from the failure type and code.
String failureMessage(AppLocalizations l10n, Object error) {
  if (error is! AppFailure) return l10n.errorGeneric;
  return switch (error) {
    AppFailure(code: 'USER_NOT_FOUND') => l10n.errorNoAccount,
    AppFailure(code: 'INVALID_PASSWORD') => l10n.errorWrongPassword,
    AppFailure(code: 'INVALID_CREDENTIALS') => l10n.errorInvalidCredentials,
    AppFailure(code: 'TOO_MANY_ATTEMPTS') => l10n.errorTooManyAttempts,
    AppFailure(code: 'ACCOUNT_DISABLED') => l10n.errorAccountDisabled,
    AppFailure(code: 'DEVICE_BLOCKED') => l10n.errorDeviceBlocked,
    AppFailure(code: 'PURCHASES_NOT_AVAILABLE') =>
      l10n.errorPurchasesNotAvailable,
    AppFailure(code: 'LANGUAGE_NOT_IN_PLAN') => l10n.languageNotInPlan,
    AppFailure(code: 'DEVICE_CLOCK') => l10n.errorDeviceClock,
    // A 404 with no code is the server saying the route itself does not exist.
    NotFoundFailure(code: null) => l10n.errorNotAvailableYet,
    NetworkFailure() => l10n.errorOffline,
    RateLimitedFailure() => l10n.errorTooManyAttempts,
    ServerFailure() => l10n.errorServer,
    _ => l10n.errorGeneric,
  };
}
