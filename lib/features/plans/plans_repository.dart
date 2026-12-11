import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/exceptions/app_failure.dart';
import '../../core/network/api_client.dart';

enum PlanType { exam, learning, bundle }

/// The two kinds of purchase a student chooses between.
enum PlanGroup {
  lessonsAndExams,
  examsOnly;

  bool contains(Plan plan) =>
      (this == examsOnly) == (plan.type == PlanType.exam);
}

/// One entry of `GET plans`. Prices and features are managed in the web admin,
/// so none are written into the app.
class Plan {
  const Plan({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.features,
    this.language,
    this.isPopular = false,
    this.isPromotion = false,
  });

  factory Plan.fromJson(Json json) {
    final price = json.require<int>('price');
    if (price <= 0) throw const UnexpectedResponseFailure();
    return Plan(
      id: json.require<String>('id'),
      name: json.require<String>('displayName'),
      type: switch (json.require<String>('type')) {
        'EXAM' => PlanType.exam,
        'LEARNING' => PlanType.learning,
        'BUNDLE' => PlanType.bundle,
        _ => throw const UnexpectedResponseFailure(),
      },
      price: price,
      features: json
          .requireObjects('features')
          .map((feature) => feature.require<String>('label'))
          .toList(),
      language: json.optional<String>('language')?.toLowerCase(),
      isPopular: json.optional<bool>('isPopular') ?? false,
      isPromotion: json.optional<bool>('isPromotion') ?? false,
    );
  }

  final String id;
  final String name;
  final PlanType type;

  /// Rwandan francs. The payment is matched to the plan by this amount.
  final int price;
  final List<String> features;

  /// The language the plan is sold in (`rw`, `en` or `fr`). A plan only opens
  /// content in its own language.
  final String? language;
  final bool isPopular;
  final bool isPromotion;
}

class PlansRepository {
  const PlansRepository(this._api);

  final ApiClient _api;

  /// Active plans, cheapest first. The server falls back to Kinyarwanda.
  Future<List<Plan>> fetch({required String languageCode}) async {
    final data = await _api.get('plans', query: {'locale': languageCode});
    return data.requireObjects('plans').map(Plan.fromJson).toList();
  }
}

final plansRepositoryProvider = Provider<PlansRepository>(
  (ref) => PlansRepository(ref.watch(apiClientProvider)),
);

final plansProvider = FutureProvider.autoDispose.family<List<Plan>, String>(
  (ref, languageCode) =>
      ref.watch(plansRepositoryProvider).fetch(languageCode: languageCode),
);

/// The language whose plans a signed-in student is looking at, when it is not
/// the app's own. Null means the app's language. A student cannot switch the
/// app to a language they have no plan in, so this is how they find and buy one.
final plansLanguageProvider = StateProvider.autoDispose<String?>((ref) => null);
