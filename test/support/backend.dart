import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:umuhanda_academy/core/storage/session_store.dart';

import 'fakes.dart';

/// An unsigned token shaped like the server's.
String fakeToken({String userId = 'u1', DateTime? expiresAt}) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final expiry = expiresAt ?? DateTime.utc(2027);
  return [
    part({'alg': 'none'}),
    part({'id': userId, 'exp': expiry.millisecondsSinceEpoch ~/ 1000}),
    'signature',
  ].join('.');
}

ResponseBody success(Object data) =>
    jsonResponse({'success': true, 'data': data});

ResponseBody failure(int status, [String? code]) =>
    jsonResponse({'success': false, 'error': 'Ikosa', 'code': ?code}, status);

StoredSession fakeSession({
  String userId = 'u1',
  String refreshToken = 'refresh-0',
  DateTime? accessExpiresAt,
  DateTime? refreshExpiresAt,
}) => StoredSession(
  accessToken: fakeToken(userId: userId, expiresAt: accessExpiresAt),
  refreshToken: refreshToken,
  userId: userId,
  deviceId: 'd1',
  accessExpiresAt: accessExpiresAt ?? DateTime.utc(2027),
  refreshExpiresAt: refreshExpiresAt ?? DateTime.utc(2027, 3),
);

/// The body of a v1 sign-in or refresh answer.
Map<String, Object?> tokenPair({
  String userId = 'u1',
  String refreshToken = 'refresh-1',
  DateTime? accessExpiresAt,
  String language = 'EN',
}) => {
  'accessToken': fakeToken(userId: userId, expiresAt: accessExpiresAt),
  'accessTokenExpiresAt': (accessExpiresAt ?? DateTime.utc(2027)).toIso8601String(),
  'refreshToken': refreshToken,
  'refreshTokenExpiresAt': DateTime.utc(2027, 3).toIso8601String(),
  'user': {'id': userId, 'language': language, 'role': 'STUDENT', 'phone_number': '0780000000'},
  'device': {'id': 'd1', 'status': 'ACTIVE'},
};

/// Test fixtures shaped like the web routes' responses. Invented data, used
/// only by tests.
class FakeBackend {
  late final FakeAdapter adapter = FakeAdapter(_respond);

  bool offline = false;

  /// Replaces the answer for a path such as `v1/auth/login`.
  final Map<String, ResponseBody Function()> overrides = {};

  /// The account that `v1/auth/login` signs in.
  String userId = 'u1';

  /// Whether the server says the purchase started by `payments/checkout` was paid.
  bool checkoutPaid = false;

  /// Paid, but the number already has a password, so nobody is signed in.
  bool claimHasPassword = false;

  /// The account a new student is signed in as by paying.
  String claimUserId = 'u1';

  /// Set to a code to make the next offline sync refuse every operation.
  String? syncRefusal;

  /// When set, `v1/examinations/attempts/a1/submit` answers with this failure.
  ResponseBody Function()? submitOverride;

  /// Offline packs as an earlier version issued them: no right answers.
  bool packsWithoutAnswers = false;

  /// Questions that have an explanation.
  Set<String> described = {};

  /// Answers made final by showing the right one.
  final Map<String, String> revealed = {};

  /// What the exam start has produced, for assertions.
  int attemptsStarted = 0;
  final Set<String> seenStartKeys = {};

  /// How many times the refresh route has been called.
  int refreshes = 0;

  /// The language saved on the first student's account.
  String accountLanguage = 'EN';

  /// The languages that student's plans cover. All of them unless a test narrows it.
  List<String> allowedLanguages = ['RW', 'EN', 'FR'];

  /// `v1/me` leaves `languages` out, as a server that does not manage them yet.
  bool serverWithoutLanguages = false;

  /// What `v1/me` says the student has (`entitlements`). Left out while null.
  /// A test changes it to play an administrator giving or ending a plan.
  Map<String, Object?>? entitlements;

  /// Plans for each app language (`rw`, `en`, `fr`). When a language is not in
  /// here the two fixed plans below are returned, whatever the language.
  Map<String, List<Map<String, Object?>>> plansByLanguage = {};

  /// What the first student has paid for, changeable during a test.
  int attempts = 42;
  String phone = '0780000000';

  List<RequestOptions> requestsTo(String path) =>
      adapter.requests.where((r) => r.uri.path == '/api/$path').toList();

  Future<ResponseBody> _respond(RequestOptions options) async {
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final path = options.uri.path.replaceFirst('/api/', '');
    final override = overrides[path];
    if (override != null) return override();

    final signedIn = options.headers.containsKey('cookie');
    return switch (path) {
      'v1/auth/login' => success(
        tokenPair(userId: userId, language: accountLanguage),
      ),
      'v1/auth/refresh' => success(
        tokenPair(
          userId: userId,
          refreshToken: 'refresh-${++refreshes}',
          language: accountLanguage,
        ),
      ),
      'v1/me' => success({
        'user': {
          'id': userId,
          'name': 'TEST STUDENT',
          'phone_number': phone,
          'language': accountLanguage,
          'role': 'STUDENT',
          'status': 'ACTIVE',
        },
        if (!serverWithoutLanguages)
          'languages': {'current': accountLanguage, 'allowed': allowedLanguages},
        if (entitlements != null) 'entitlements': entitlements,
      }),
      'v1/me/language' => _setLanguage(options),
      'v1/auth/logout' => success({'loggedOut': true}),
      'v1/auth/devices' => success({
        'currentDeviceId': 'd1',
        'devices': [
          device('d1', 'Android phone'),
          device('d2', 'Old phone'),
        ],
      }),
      'v1/examinations/attempts' => _startAttempt(options),
      'v1/examinations/attempts/a1' => success(_attempt('a1')),
      'v1/examinations/attempts/a1/submit' => _submit(options),
      'v1/examinations/attempts/a1/reveal' => _reveal(options),
      'v1/examinations/results' => success({
        'results': [
          {'id': 'r1', 'score': 2, 'total': 3, 'percent': 66.7, 'passed': true, 'taken_at': '2026-11-30T08:00:00.000Z', 'duration_sec': 600, 'attemptId': 'a0'},
        ],
        'nextCursor': null,
      }),
      'v1/examinations/results/r1' => success(_graded(const {'q1': 'o1a', 'q2': 'o2a', 'q3': 'o3b'}, resultId: 'r1')),
      'v1/offline/exam-packs' => _pack(),
      'v1/sync' => _sync(options),
      'lessons/1' => success({'lesson': _lessonDetail('1', open: true)}),
      'lessons/2' => success({'lesson': _lessonDetail('2', open: signedIn)}),
      'v1/auth/devices/d2' => success({'revoked': true}),
      'v1/auth/devices/d1' => success({'revoked': true}),
      'v1/entitlements' => success({
        'current': {
          'exam': {
            'remaining': 7,
            'expiresAt': '2026-12-20T00:00:00.000Z',
            'active': true,
          },
          'learning': {
            'tier': 'PRO',
            'expiresAt': '2026-12-25T00:00:00.000Z',
            'planName': 'TEST PLAN',
          },
        },
        'history': [],
      }),
      'v1/payments' => success({
        'payments': [
          {
            'id': 'momo_1',
            'invoiceNumber': 'UMU-2026-000007',
            'amountRwf': 5000,
            'paidAt': '2026-12-01T08:00:00.000Z',
            'plan': {'name': 'TEST BUNDLE', 'type': 'BUNDLE'},
            'status': 'CONFIRMED',
            'verifiedByProvider': false,
          },
        ],
        'nextCursor': null,
      }),
      'v1/notifications' => success({
        'unread': 1,
        'notifications': [
          {
            'id': 'n1',
            'type': 'payment_confirmed',
            'data': {'plan': 'TEST BUNDLE', 'amountRwf': 5000},
            'createdAt': '2026-12-01T08:00:01.000Z',
            'readAt': null,
          },
        ],
      }),
      'v1/notifications/read' => success({'marked': 1}),
      'v1/app/version-policy' => success({
        'platform': 'ANDROID',
        'version': options.uri.queryParameters['version'],
        'minimumSupported': null,
        'recommended': null,
        'updateRequired': false,
        'updateRecommended': false,
        'message': null,
      }),
      'users/u1' => success({
        'user': {
          ...user('TEST STUDENT', attempts: attempts),
          'phone_number': phone,
        },
      }),
      'plans' => success({
        'plans':
            plansByLanguage[options.uri.queryParameters['locale']] ??
            [
              plan('p1', 'TEST DAY', 'EXAM', 1000, popular: true),
              plan('p2', 'TEST BUNDLE', 'BUNDLE', 7000),
            ],
      }),
      'payments/checkout' => jsonResponse({
        'success': true,
        'data': {
          'invoiceNumber': 'UMU-2026-000009',
          'amountRwf': 1000,
          'plan': {'id': 'p1', 'displayName': 'TEST DAY', 'type': 'EXAM'},
          'expiresAt': '2026-12-01T11:00:00.000Z',
          'validMinutes': 60,
          'claimSecret': 'claim-secret-0123456789abcdef0123456789abcdef',
        },
      }, 201),
      'v1/payments/claim' => success(
        !checkoutPaid
            ? {'paid': false}
            : claimHasPassword
            ? {'paid': true, 'signedIn': false, 'reason': 'HAS_PASSWORD'}
            : {'paid': true, 'signedIn': true, ...tokenPair(userId: claimUserId, language: accountLanguage)},
      ),
      'users/create_with_phone' => jsonResponse({
        'success': true,
        'data': {
          'user': {'id': 'someone'},
        },
      }, 201),
      'users/u2' => success({'user': user('SECOND STUDENT', attempts: 3)}),
      'subscriptions' => success({
        'subscription': {
          'tier': 'PREMIER',
          'expiresAt': '2026-12-07T12:00:00.000Z',
          'plan': {'displayName': 'TEST PLAN'},
        },
        'streak': {
          'currentStreak': 4,
          'longestStreak': 9,
          'lastActiveAt': '2026-12-01T06:00:00.000Z',
        },
      }),
      'results' => success({
        'stats': {
          'total': 2,
          'passed': 1,
          'failed': 1,
          // Whole numbers arrive without a decimal point.
          'avgPercent': 62.5,
          'bestPercent': 75,
          'passRate': 50,
        },
        'recent': [result(15, passed: true), result(10, passed: false)],
      }),
      'lessons' => success({
        'lessons': [
          lesson('1', 'First lesson', 'Signs', open: signedIn, passed: true),
          lesson('2', 'Second lesson', 'Rules', open: signedIn),
        ],
      }),
      _ => failure(404),
    };
  }

  static Map<String, Object?> question(String n, {String? image}) => {
    'id': 'q$n',
    'question': 'Question $n?',
    'imagePath': image,
    'categoryId': null,
    'options': [
      for (final k in ['a', 'b', 'c']) {'id': 'o$n$k', 'text': 'Answer $n$k', 'order': k.codeUnitAt(0) - 97},
    ],
  };

  static List<Map<String, Object?>> questions({String? image}) => [
    question('1', image: image),
    question('2'),
    question('3'),
  ];

  Map<String, Object?> _attempt(String id) => {
    'attemptId': id,
    'status': 'STARTED',
    'deadlineAt': untimed ? null : '2026-12-01T10:20:00.000Z',
    'durationSec': untimed ? null : 1200,
    'questions': questions(image: examImage),
    'revealed': [for (final e in revealed.entries) _shown(e.key, e.value)],
  };

  static String _right(String questionId) => '${questionId.replaceFirst('q', 'o')}a';

  String _why(Object? questionId) => described.contains(questionId) ? 'Why $questionId' : '';

  Map<String, Object?> _shown(String questionId, String optionId) => {
    'questionId': questionId,
    'selectedOptionId': optionId,
    'correctOptionId': _right(questionId),
    'isCorrect': optionId == _right(questionId),
    'description': _why(questionId),
  };

  /// What the server does when a student asks for a language: only one their
  /// plans cover is accepted.
  ResponseBody _setLanguage(RequestOptions o) {
    final code = ((o.data as Map)['language'] as String).toUpperCase();
    if (!allowedLanguages.contains(code)) {
      return failure(403, 'LANGUAGE_NOT_IN_PLAN');
    }
    accountLanguage = code;
    return success({
      'languages': {'current': accountLanguage, 'allowed': allowedLanguages},
    });
  }

  /// The first choice stays, as on the server.
  ResponseBody _reveal(RequestOptions o) {
    final body = o.data as Map;
    final questionId = body['questionId'] as String;
    revealed.putIfAbsent(questionId, () => body['optionId'] as String);
    return success(_shown(questionId, revealed[questionId]!));
  }

  /// A picture on the first question of every exam, or null.
  String? examImage;

  /// The exam was asked for without a deadline, as a chat.
  bool untimed = false;

  ResponseBody _startAttempt(RequestOptions o) {
    untimed = o.data is Map && (o.data as Map)['untimed'] == true;
    return success(attemptJson());
  }

  /// What a successful exam start returns.
  Map<String, Object?> attemptJson() {
    attemptsStarted++;
    return _attempt('a1');
  }

  /// Marks an answer right when it is option "a", like the fixtures say.
  Map<String, Object?> _graded(Map<String, String> answers, {String resultId = 'r-new'}) {
    final review = [
      for (final q in questions(image: examImage))
        {
          'id': q['id'],
          'question': q['question'],
          'imagePath': q['imagePath'],
          'options': q['options'],
          'correctOptionId': '${'${q['id']}'.replaceFirst('q', 'o')}a',
          'selectedOptionId': answers[q['id']] ?? '',
          'isCorrect': answers[q['id']] == '${'${q['id']}'.replaceFirst('q', 'o')}a',
          'description': described.contains(q['id']) ? 'Why ${q['id']}' : null,
        },
    ];
    final score = review.where((r) => r['isCorrect'] == true).length;
    return {
      'resultId': resultId,
      'attemptId': 'a1',
      'score': score,
      'total': 3,
      'percent': score / 3 * 100,
      'passed': score >= 2,
      'review': review,
    };
  }

  ResponseBody _submit(RequestOptions o) {
    final override = submitOverride;
    if (override != null) return override();
    final body = o.data as Map;
    return success(_graded((body['answers'] as Map).cast<String, String>()));
  }

  int packsIssued = 0;
  ResponseBody _pack() {
    packsIssued++;
    return jsonResponse({
      'success': true,
      'data': {
        'packId': 'pack-$packsIssued',
        'issuedAt': '2026-12-01T10:00:00.000Z',
        'expiresAt': '2026-12-04T10:00:00.000Z',
        'tickets': [
          for (final n in [1, 2])
            {
              'ticketId': 'ticket-$packsIssued-$n',
              'token': 'signed.ticket.$packsIssued$n',
              'expiresAt': '2026-12-04T10:00:00.000Z',
              'questions': [
                for (final q in questions(image: examImage))
                  {
                    ...q,
                    if (!packsWithoutAnswers)
                      'explanation': {
                        'correctOptionId': _right('${q['id']}'),
                        'description': _why(q['id']),
                      },
                  },
              ],
            },
        ],
      },
    }, 201);
  }

  /// Applies every operation, grading offline exams the way the server would.
  ResponseBody _sync(RequestOptions o) {
    final ops = ((o.data as Map)['operations'] as List).cast<Map>();
    return success({
      'results': [
        for (final op in ops)
          if (syncRefusal != null)
            {
              'operationId': op['operationId'],
              'status': 'REJECTED',
              'error': {'code': syncRefusal, 'message': 'x'},
            }
          else
            {
              'operationId': op['operationId'],
              'status': 'APPLIED',
              'result': op['type'] == 'EXAM_SUBMIT'
                  ? _graded((op['answers'] as Map).cast<String, String>(), resultId: 'r-${op['ticketId']}')
                  : {'merged': true},
            },
      ],
    });
  }

  /// `GET lessons/{id}`: a locked lesson has no video and no files.
  static Map<String, Object?> _lessonDetail(String id, {required bool open}) => {
    'id': id,
    'title': id == '1' ? 'First lesson' : 'Second lesson',
    'description': open ? 'All about road signs.' : null,
    'tier': id == '1' ? 'FREE' : 'BASIC',
    'accessible': open,
    'video': open ? {'id': 'v$id', 'youtube_id': 'yt$id', 'imagePath': null} : null,
    'resources': open
        ? [
            {
              'id': 'f$id',
              'title': 'Signs $id.pdf',
              'fileUrl': 'https://files.example.test/signs$id.pdf',
              'fileSizeKb': 120,
              'type': 'LESSON',
            },
          ]
        : <Object>[],
    'progress': null,
  };

  static Map<String, Object?> device(String id, String name) => {
    'id': id,
    'deviceName': name,
    'osVersion': 'Android 14',
    'appVersion': '1.0.0',
    'status': 'ACTIVE',
    'registeredAt': '2026-11-01T08:00:00.000Z',
    'lastSeenAt': '2026-12-01T08:00:00.000Z',
  };

  static Map<String, Object?> user(String name, {required int attempts}) => {
    'id': 'u',
    'name': name,
    'phone_number': '0780000000',
    'language': 'EN',
    'access': [
      {'remaining_times': attempts, 'expires_exam': '2026-12-03T12:00:00.000Z'},
    ],
  };

  static Map<String, Object?> plan(
    String id,
    String name,
    String type,
    int price, {
    bool popular = false,
    String language = 'RW',
  }) => {
    'id': id,
    'language': language,
    'displayName': name,
    'type': type,
    'price': price,
    'isPopular': popular,
    'isPromotion': false,
    'features': [
      for (var i = 1; i <= 5; i++) {'label': '$name feature $i', 'order': i},
    ],
  };

  static Map<String, Object?> result(int score, {required bool passed}) => {
    'id': 'r$score',
    'score': score,
    'total': 20,
    'passed': passed,
    'percent': score * 5,
    'taken_at': '2026-11-30T08:00:00.000Z',
  };

  static Map<String, Object?> lesson(
    String id,
    String title,
    String category, {
    required bool open,
    bool passed = false,
    bool watched = false,
    String tier = 'BASIC',
  }) => {
    'id': id,
    'title': title,
    'description': null,
    'order': int.parse(id),
    'tier': tier,
    'accessible': open,
    'category': {'id': category, 'name': category, 'icon': null},
    'video': {'id': 'v$id', 'imagePath': null, 'duration': null},
    'freePreviewUrl': null,
    'resourceCount': 0,
    'questionCount': 0,
    'progress': open && (passed || watched)
        ? {'videoWatched': true, 'quizPassed': passed, 'completedAt': null}
        : null,
  };
}
