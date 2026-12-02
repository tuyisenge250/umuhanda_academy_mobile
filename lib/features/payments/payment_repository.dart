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

/// A purchase that has been started on the server.
class Checkout {
  const Checkout({required this.claimSecret, this.invoiceNumber});

  final String claimSecret;
  final String? invoiceNumber;
}

class PaymentRepository {
  const PaymentRepository(this._api, this._students);

  final ApiClient _api;
  final StudentRepository _students;

  /// Starts the purchase on the server: it makes sure there is an account for
  /// the number and records exactly which plan is being bought, so the payment
  /// that arrives is matched to that plan and not guessed from the amount. The
  /// price is the plan's; none is sent from here.
  ///
  /// The returned secret is shown only now. It lets this phone ask later
  /// whether this very purchase was paid.
  Future<Checkout> startCheckout({
    required String phoneNumber,
    required String planId,
    required String languageCode,
    String? name,
  }) async {
    final data = await _api.post(
      'payments/checkout',
      body: {
        'phone_number': phoneNumber,
        'planId': planId,
        'name': ?name,
        'language': languageCode,
      },
    );
    return Checkout(
      claimSecret: data.require<String>('claimSecret'),
      invoiceNumber: data.optional<String>('invoiceNumber'),
    );
  }

  /// Has the payment for this purchase arrived? It never signs anyone in.
  Future<bool> isPaid({
    required String phoneNumber,
    required String claimSecret,
  }) async {
    final data = await _api.post(
      'payments/claim',
      auth: false,
      body: {
        'phone_number': phoneNumber,
        'claimSecret': claimSecret,
        'signIn': false,
      },
    );
    return data['paid'] == true;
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
