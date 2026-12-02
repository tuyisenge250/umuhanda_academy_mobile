import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../dashboard/student_repository.dart';

/// The MTN MoMo "pay merchant" code, as shown on the website.
String momoUssdCode({required String merchantCode, required int amount}) =>
    '*182*8*1*$merchantCode*$amount#';

/// Opens the dialer with the code filled in. `#` must travel as `%23`, which
/// [Uri] takes care of.
Uri dialerLink(String ussdCode) => Uri(scheme: 'tel', path: ussdCode);

/// MoMo is an MTN service.
bool isMtnNumber(String normalizedPhone) =>
    normalizedPhone.startsWith('078') || normalizedPhone.startsWith('079');

/// What a student has paid for, as the server reports it.
class Entitlement {
  const Entitlement({
    required this.examAttempts,
    this.examExpiresAt,
    this.planName,
    this.planExpiresAt,
  });

  final int examAttempts;
  final DateTime? examExpiresAt;
  final String? planName;
  final DateTime? planExpiresAt;

  /// True when [later] shows access that was not there before, which is how a
  /// processed payment becomes visible. Using up attempts never counts.
  bool isIncreasedBy(Entitlement later) {
    bool extended(DateTime? after, DateTime? before) =>
        after != null && (before == null || after.isAfter(before));

    return later.examAttempts > examAttempts ||
        extended(later.examExpiresAt, examExpiresAt) ||
        extended(later.planExpiresAt, planExpiresAt) ||
        (later.planName != null && planName == null);
  }
}

class PaymentRepository {
  const PaymentRepository(this._api, this._students);

  final ApiClient _api;
  final StudentRepository _students;

  /// The website's step before paying: makes sure an account exists for the
  /// number, so the payment can be matched to it. The returned id is ignored.
  Future<void> prepareAccount({
    required String phoneNumber,
    required String name,
    required String languageCode,
  }) async {
    await _api.post(
      'users/create_with_phone',
      body: {
        'phone_number': phoneNumber,
        'name': name,
        'language': languageCode,
      },
    );
  }

  /// Read fresh from the server each time.
  Future<Entitlement> entitlement(String userId) async {
    final (profile, plan) = await _students.access(userId);
    return Entitlement(
      examAttempts: profile.examAccess?.remainingAttempts ?? 0,
      examExpiresAt: profile.examAccess?.expiresAt,
      planName: plan.planName,
      planExpiresAt: plan.planExpiresAt,
    );
  }
}

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(
    ref.watch(apiClientProvider),
    ref.watch(studentRepositoryProvider),
  ),
);
