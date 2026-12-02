import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

class Device {
  const Device({
    required this.id,
    required this.name,
    required this.lastSeenAt,
    required this.isCurrent,
  });

  final String id;
  final String? name;
  final DateTime? lastSeenAt;
  final bool isCurrent;
}

class ExamBalance {
  const ExamBalance({
    required this.remaining,
    required this.expiresAt,
    required this.active,
  });

  final int remaining;
  final DateTime expiresAt;
  final bool active;
}

class LearningBalance {
  const LearningBalance({
    required this.tier,
    required this.planName,
    this.expiresAt,
  });

  final String tier;
  final String planName;

  /// Null for a plan with no end date.
  final DateTime? expiresAt;
}

class Balances {
  const Balances({this.exam, this.learning});

  final ExamBalance? exam;
  final LearningBalance? learning;

  static Balances fromJson(Json json) {
    final exam = json.optional<Json>('exam');
    final learning = json.optional<Json>('learning');
    return Balances(
      exam: exam == null
          ? null
          : ExamBalance(
              remaining: exam.require<int>('remaining'),
              expiresAt: exam.requireDate('expiresAt'),
              active: exam.require<bool>('active'),
            ),
      learning: learning == null
          ? null
          : LearningBalance(
              tier: learning.require<String>('tier'),
              planName: learning.require<String>('planName'),
              expiresAt: learning.optionalDate('expiresAt'),
            ),
    );
  }
}

enum PaymentStatus { confirmed, underReview, rejected }

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.amountRwf,
    required this.paidAt,
    required this.status,
    this.planName,
    this.invoiceNumber,
  });

  final String id;
  final int amountRwf;
  final DateTime paidAt;
  final PaymentStatus status;
  final String? planName;
  final String? invoiceNumber;
}

class MyPlan {
  const MyPlan({required this.balances, required this.payments});

  final Balances balances;
  final List<PaymentRecord> payments;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.data,
    required this.createdAt,
    required this.read,
  });

  final String id;

  /// Machine name such as `payment_confirmed`. The app writes the sentence in
  /// the student's language; the server sends no text.
  final String type;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final bool read;
}

class NotificationsView {
  const NotificationsView({required this.items, required this.unread});

  final List<AppNotification> items;
  final int unread;
}

class AccountRepository {
  const AccountRepository(this._api);

  final ApiClient _api;

  Future<List<Device>> devices() async {
    final data = await _api.get('v1/auth/devices');
    final current = data.optional<String>('currentDeviceId');
    return data
        .requireObjects('devices')
        .map(
          (d) => Device(
            id: d.require<String>('id'),
            name: d.optional<String>('deviceName'),
            lastSeenAt: d.optionalDate('lastSeenAt'),
            isCurrent: d.require<String>('id') == current,
          ),
        )
        .toList();
  }

  Future<void> revokeDevice(String id) async {
    await _api.delete('v1/auth/devices/${Uri.encodeComponent(id)}');
  }

  /// Just what the student has, without the payment history.
  Future<Balances> balances() async => Balances.fromJson(
    (await _api.get('v1/entitlements')).require<Json>('current'),
  );

  Future<MyPlan> myPlan() async {
    final entitlements = await _api.get('v1/entitlements');
    final payments = await _api.get('v1/payments');
    return MyPlan(
      balances: Balances.fromJson(entitlements.require<Json>('current')),
      payments: payments.requireObjects('payments').map(_payment).toList(),
    );
  }

  PaymentRecord _payment(Json p) {
    final plan = p.optional<Json>('plan');
    return PaymentRecord(
      id: p.require<String>('id'),
      amountRwf: p.require<int>('amountRwf'),
      paidAt: p.requireDate('paidAt'),
      planName: plan?.optional<String>('name'),
      invoiceNumber: p.optional<String>('invoiceNumber'),
      status: switch (p.require<String>('status')) {
        'UNDER_REVIEW' => PaymentStatus.underReview,
        'REJECTED' => PaymentStatus.rejected,
        _ => PaymentStatus.confirmed,
      },
    );
  }

  Future<NotificationsView> notifications() async {
    final data = await _api.get('v1/notifications');
    return NotificationsView(
      unread: data.require<int>('unread'),
      items: data
          .requireObjects('notifications')
          .map(
            (n) => AppNotification(
              id: n.require<String>('id'),
              type: n.require<String>('type'),
              data: (n['data'] is Map)
                  ? Map<String, dynamic>.from(n['data'] as Map)
                  : const {},
              createdAt: n.requireDate('createdAt'),
              read: n['readAt'] != null,
            ),
          )
          .toList(),
    );
  }

  Future<void> markAllRead() async {
    await _api.post('v1/notifications/read', body: <String, Object?>{});
  }
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(apiClientProvider)),
);

// Each provider is keyed by the student, so one student's data is never shown
// to the next person who signs in on the same phone.
final devicesProvider = FutureProvider.autoDispose
    .family<List<Device>, String>(
      (ref, userId) => ref.watch(accountRepositoryProvider).devices(),
    );

final balancesProvider = FutureProvider.autoDispose.family<Balances, String>(
  (ref, userId) => ref.watch(accountRepositoryProvider).balances(),
);

final myPlanProvider = FutureProvider.autoDispose.family<MyPlan, String>(
  (ref, userId) => ref.watch(accountRepositoryProvider).myPlan(),
);

final notificationsProvider = FutureProvider.autoDispose
    .family<NotificationsView, String>(
      (ref, userId) => ref.watch(accountRepositoryProvider).notifications(),
    );
