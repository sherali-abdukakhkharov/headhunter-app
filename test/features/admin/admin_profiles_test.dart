/// An account's profiles as an administrator reads them (2026-12-21).
///
/// The client's administrator could not see which vacancies a company had,
/// lost an employer from view once it was approved, could not read a
/// candidate's anketa, and could not tell an employer who never saved the form
/// from one who did not exist. These pin the wire for the two reads that
/// answer that, and the small pieces of screen logic around them.
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n_en.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/core/router/routes.dart';
import 'package:jobbridge_app/src/features/admin/data/admin_profiles_repository.dart';
import 'package:jobbridge_app/src/features/admin/domain/admin_dashboard.dart';
import 'package:jobbridge_app/src/features/admin/domain/user_search_filters.dart';
import 'package:jobbridge_app/src/features/admin/presentation/user_detail_screen.dart';

const _userId = 'b0000000-0000-4000-8000-000000000000';

final Map<String, Object?> _employerBody = {
  'profile': {
    'type': 'company',
    'verificationStatus': 'verified',
    'completenessPercent': 100,
    'isComplete': true,
    'canPublish': true,
    'missingFields': <Object>[],
    'publicName': 'Unnemega',
    'verifiedAt': '2026-12-21T19:06:00+05:00',
  },
  'vacancies': [
    {
      'id': 'v1',
      'title': 'Omborchi',
      'status': 'active',
      'createdAt': '2026-12-20T10:00:00+05:00',
      'publishedAt': '2026-12-21T09:00:00+05:00',
      'applications': 3,
    },
    {
      'id': 'v2',
      'title': null,
      'status': 'draft',
      'createdAt': '2026-12-19T10:00:00+05:00',
      'publishedAt': null,
      'applications': 0,
    },
  ],
};

final Map<String, Object?> _candidateBody = {
  'profile': {
    'isStarted': true,
    'category': 'physical_industrial',
    'visibility': 'searchable',
    'completenessPercent': 80,
    'isComplete': false,
    'isSearchable': false,
    'missingFields': <Object>[],
    'fields': {'full_name': 'Test Nomzod'},
  },
  'experience': [
    {
      'id': 'e1',
      'roleTitle': 'Haydovchi',
      'startedOn': '2020-01-01',
      'isCurrent': true,
    },
  ],
  'education': [
    {'id': 'd1', 'levelId': 'lvl-1'},
  ],
  'attachments': [
    {
      'id': 'f1',
      'purposeCode': 'cv',
      'fileName': 'cv.pdf',
      'mimeType': 'application/pdf',
      'sizeBytes': 16,
      'createdAt': '2026-12-21T10:00:00+05:00',
      'downloadPath': '/admin/users/$_userId/files/f1',
    },
  ],
};

/// Records every request and answers as the routes do — or 404 for an
/// employer, when [noEmployer] is set.
class _Adapter implements HttpClientAdapter {
  _Adapter({this.noEmployer = false});

  final bool noEmployer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final isEmployer = options.path.endsWith('/employer');

    if (isEmployer && noEmployer) {
      return ResponseBody.fromString(
        jsonEncode({
          'statusCode': 404,
          'code': 'employer.profile_not_found',
          'message': 'Employer profile not found.',
        }),
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString(
      jsonEncode(isEmployer ? _employerBody : _candidateBody),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

AdminProfilesRepository _repository(_Adapter adapter) =>
    AdminProfilesRepository(
      Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter,
    );

String _route(RequestOptions r) =>
    '${r.method} ${r.path.replaceAll('/$_userId/', '/:userId/')}';

void main() {
  group('the wire contract', () {
    test('both reads use the verb and path the server declares', () async {
      final adapter = _Adapter();
      final repository = _repository(adapter);

      await repository.employer(_userId);
      await repository.candidate(_userId);

      expect(adapter.requests.map(_route), [
        'GET /admin/users/:userId/employer',
        'GET /admin/users/:userId/candidate',
      ]);
    });

    // Read from the backend's own decorators, so a renamed route fails here
    // rather than as a 404 on the administrator's phone. Skipped on a runner
    // that has only this repository checked out.
    final controller = File(
      '../headhunter-backend/src/modules/admin/'
      'user-profiles-admin.controller.ts',
    );
    final absent = controller.existsSync()
        ? false
        : 'headhunter-backend is not checked out beside this repo';

    test('and the backend declares exactly those', () {
      final source = controller.readAsStringSync();
      final base = RegExp(
        r"@Controller\('([^']*)'\)",
      ).firstMatch(source)!.group(1);
      final declared = RegExp(
        r"^\s*@Get\('([^']*)'\)",
        multiLine: true,
      ).allMatches(source).map((m) => 'GET /$base/${m.group(1)}').toSet();

      expect(
        declared,
        containsAll([
          'GET /admin/users/:userId/employer',
          'GET /admin/users/:userId/candidate',
        ]),
      );
    }, skip: absent);
  });

  group('parsing', () {
    test('an employer arrives with every vacancy, in any status', () async {
      final view = await _repository(_Adapter()).employer(_userId);

      expect(view.profile.publicName, 'Unnemega');
      expect(view.vacancies.map((v) => v.status), ['active', 'draft']);
      expect(view.vacancies.first.applications, 3);
      expect(view.vacancies.first.publishedAt?.wallClock.hour, 9);
      expect(view.vacancies.last.title, isNull);
      expect(view.vacancies.last.publishedAt, isNull);
    });

    test('no profile is a 404 the screen can tell apart', () async {
      await expectLater(
        _repository(_Adapter(noEmployer: true)).employer(_userId),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('a candidate arrives with history and the admin file path', () async {
      final view = await _repository(_Adapter()).candidate(_userId);

      expect(view.profile.isStarted, isTrue);
      expect(view.profile.fields['full_name'], 'Test Nomzod');
      expect(view.experience.single.roleTitle, 'Haydovchi');
      expect(view.education.single.levelId, 'lvl-1');
      expect(
        view.attachments.single.downloadPath,
        '/admin/users/$_userId/files/f1',
      );
    });
  });

  group('the account history says what happened', () {
    final l10n = AppL10nEn();

    test('a sign-up writes no code on the screen', () {
      expect(historyReasonText('registration', l10n), isNull);
      expect(historyReasonText(null, l10n), isNull);
      expect(historyReasonText('', l10n), isNull);
    });

    test('the two Telegram codes are worded', () {
      expect(
        historyReasonText('registration_telegram', l10n),
        l10n.adminUserHistoryViaTelegram,
      );
      expect(
        historyReasonText('telegram_account_linked', l10n),
        l10n.adminUserHistoryTelegramLinked,
      );
    });

    test("an administrator's reason is shown whole", () {
      expect(
        historyReasonText('Spam vacancies', l10n),
        'Spam vacancies',
      );
    });
  });

  group('employers without a profile', () {
    test('the dashboard reads the count, and zero from an older server', () {
      Map<String, dynamic> body({int? withoutProfile}) => {
        'period': {'from': '2026-11-22', 'to': '2026-12-21'},
        'candidates': {'total': 1, 'new': 1},
        'employers': {'total': 20, 'new': 5},
        'employersWithoutProfile': ?withoutProfile,
        'awaitingVerification': 5,
        'awaitingModeration': 2,
        'activeVacancies': 0,
        'applications': 0,
        'openComplaints': 0,
        'restrictedUsers': 0,
        'blockedUsers': 0,
      };

      expect(
        AdminDashboard.fromJson(
          body(withoutProfile: 22),
        ).employersWithoutProfile,
        22,
      );
      expect(AdminDashboard.fromJson(body()).employersWithoutProfile, 0);
    });

    test('the search sends the flag only when it is set', () {
      expect(
        const UserSearchFilters(withoutEmployerProfile: true).toQuery(),
        {'withoutEmployerProfile': 'true'},
      );
      expect(const UserSearchFilters().toQuery(), isEmpty);
    });

    test("the dashboard figure's link names the flag and the period", () {
      final uri = Uri.parse(
        Routes.adminUsersWithoutEmployerProfile(
          from: '2026-11-22',
          to: '2026-12-21',
        ),
      );

      expect(uri.path, Routes.adminUsers);
      expect(uri.queryParameters, {
        Routes.adminUserNoEmployerProfileParam: 'true',
        Routes.adminUserFromParam: '2026-11-22',
        Routes.adminUserToParam: '2026-12-21',
      });
    });
  });

  test('the profile screens are children of the account', () {
    expect(
      Routes.adminUserEmployerFor(_userId),
      '${Routes.adminUserFor(_userId)}/employer',
    );
    expect(
      Routes.adminUserCandidateFor(_userId),
      '${Routes.adminUserFor(_userId)}/candidate',
    );
    expect(
      Routes.adminUserEmployerVacancyFor(_userId, 'v1'),
      '${Routes.adminUserFor(_userId)}/employer/v1',
    );
  });
}
