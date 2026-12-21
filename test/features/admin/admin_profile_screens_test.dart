/// The two screens an administrator reads an account's profiles on, rendered.
///
/// Headless, so this proves what is drawn and that it lays out at 360pt — not
/// what a device shows. The QA pass confirms the rest.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/features/admin/data/admin_profiles_repository.dart';
import 'package:jobbridge_app/src/features/admin/domain/admin_profiles.dart';
import 'package:jobbridge_app/src/features/admin/presentation/admin_candidate_screen.dart';
import 'package:jobbridge_app/src/features/admin/presentation/admin_employer_screen.dart';
import 'package:jobbridge_app/src/features/dictionaries/data/dictionary_providers.dart';
import 'package:jobbridge_app/src/features/dictionaries/domain/dictionary_item.dart';
import 'package:jobbridge_app/src/features/profile/domain/field_schema.dart';

const _userId = 'usr-1';

AdminEmployerView _employer({
  String status = 'verified',
  List<Map<String, dynamic>> vacancies = const [],
}) => AdminEmployerView.fromJson({
  'profile': {
    'type': 'company',
    'verificationStatus': status,
    'completenessPercent': 100,
    'isComplete': true,
    'canPublish': status == 'verified',
    'missingFields': const <Object>[],
    'publicName': 'Unnemega',
    'legalName': 'Unnemega MChJ',
    'contactPersonName': 'Aziz',
    'description': 'Qurilish materiallari',
  },
  'vacancies': vacancies,
});

AdminCandidateView _candidate({bool started = true}) =>
    AdminCandidateView.fromJson({
      'profile': {
        'isStarted': started,
        'category': started ? 'physical_industrial' : null,
        'visibility': 'searchable',
        'completenessPercent': started ? 60 : 0,
        'isComplete': false,
        'isSearchable': false,
        'missingFields': const <Object>[],
        'fields': started
            ? const {'full_name': 'Test Nomzod', 'region_id': 'reg-1'}
            : const <String, dynamic>{},
      },
      'experience': started
          ? const [
              {
                'id': 'e1',
                'roleTitle': 'Haydovchi',
                'employerName': 'Avto Trans',
                'startedOn': '2020-01-01',
                'isCurrent': true,
              },
            ]
          : const <Object>[],
      'education': const <Object>[],
      'attachments': const <Object>[],
    });

final _schema = FieldSchema.fromJson(const {
  'category': 'physical_industrial',
  'schemaVersion': 1,
  'locale': 'en',
  'sections': [
    {
      'code': 'personal',
      'label': 'About you',
      'editor': 'engine',
      'fields': [
        {'code': 'full_name', 'kind': 'text', 'label': 'Full name'},
        {
          'code': 'region_id',
          'kind': 'dictionary_single',
          'label': 'Region',
          'dictionaryType': 'region',
        },
        {'code': 'birth_date', 'kind': 'date', 'label': 'Date of birth'},
      ],
    },
    {
      'code': 'experience',
      'label': 'Experience',
      'editor': 'bespoke',
      'endpoint': '/candidates/me/experience',
    },
  ],
});

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  List<Object> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        ...overrides.cast(),
        dictionaryProvider('region').overrideWith(
          (ref) => const [
            DictionaryItem(
              id: 'reg-1',
              code: 'tashkent',
              label: 'Tashkent',
              sortOrder: 1,
              isActive: true,
            ),
          ],
        ),
        dictionaryProvider('industry').overrideWith(
          (ref) => const <DictionaryItem>[],
        ),
      ],
      child: MaterialApp(
        theme: HhTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('the employer screen', () {
    testWidgets('shows the company and every vacancy with its status', (
      tester,
    ) async {
      await _pump(
        tester,
        const AdminEmployerScreen(userId: _userId),
        overrides: [
          adminEmployerProvider(_userId).overrideWith(
            (ref) async => _employer(
              vacancies: [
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
            ),
          ),
        ],
      );

      expect(find.text('Unnemega'), findsWidgets);
      expect(find.text('Unnemega MChJ'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Omborchi'), 200);
      expect(find.text('Vacancies (2)'), findsOneWidget);
      expect(find.text('Published 2026-12-21'), findsOneWidget);
      expect(find.text('3 applications'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Untitled vacancy'), 200);
      expect(find.text('Created 2026-12-19'), findsOneWidget);
      expect(find.text('No applications'), findsOneWidget);
    });

    testWidgets('an empty field says so rather than leaving a blank', (
      tester,
    ) async {
      await _pump(
        tester,
        const AdminEmployerScreen(userId: _userId),
        overrides: [
          adminEmployerProvider(
            _userId,
          ).overrideWith((ref) async => _employer()),
        ],
      );

      // Contact phone, region, district and address are absent.
      expect(find.text('Not given'), findsWidgets);
    });

    testWidgets('no profile is explained, not an error', (tester) async {
      await _pump(
        tester,
        const AdminEmployerScreen(userId: _userId),
        overrides: [
          adminEmployerProvider(_userId).overrideWith(
            (ref) async => throw const ApiException(
              'Employer profile not found.',
              statusCode: 404,
            ),
          ),
        ],
      );

      expect(
        find.text('The employer profile is not filled in'),
        findsOneWidget,
      );
      expect(find.text('Something went wrong'), findsNothing);
    });
  });

  group('the candidate screen', () {
    testWidgets('reads the anketa by the schema, labels and all', (
      tester,
    ) async {
      await _pump(
        tester,
        const AdminCandidateScreen(userId: _userId),
        overrides: [
          adminCandidateProvider(
            _userId,
          ).overrideWith((ref) async => _candidate()),
          adminCandidateSchemaProvider(
            'physical_industrial',
          ).overrideWith((ref) async => _schema),
        ],
      );

      // The schema, then the dictionary under it: two futures deep.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('About you'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Test Nomzod'), findsOneWidget);
      // A bound id, resolved — never `reg-1` on screen (BR-13).
      expect(find.text('Tashkent'), findsOneWidget);
      expect(find.text('reg-1'), findsNothing);
      // An unanswered question is said, not left blank.
      expect(find.text('Not given'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Haydovchi'), 200);
      expect(find.text('Avto Trans'), findsOneWidget);
    });

    testWidgets('a never-saved profile says so', (tester) async {
      await _pump(
        tester,
        const AdminCandidateScreen(userId: _userId),
        overrides: [
          adminCandidateProvider(
            _userId,
          ).overrideWith((ref) async => _candidate(started: false)),
        ],
      );

      expect(
        find.text('The candidate has not filled in the profile'),
        findsOneWidget,
      );
    });
  });
}
