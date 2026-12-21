/// Required and optional app updates (docs/APP_UPDATES.md).
///
/// The owner's rule, 2026-12-21: an optional update may be skipped; a required
/// one must stop every user until they update. These pin the wire, the
/// provider's refusal to ever block on a failure, the gate's two surfaces, and
/// the administrator screen that sets the policy.
library;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/links/link_opener.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/features/admin/presentation/admin_app_versions_screen.dart';
import 'package:jobbridge_app/src/features/app_update/data/app_update_repository.dart';
import 'package:jobbridge_app/src/features/app_update/domain/app_update.dart';
import 'package:jobbridge_app/src/features/app_update/presentation/app_update_gate.dart';
import 'package:jobbridge_app/src/features/notifications/data/push_platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records every request and answers with [body].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);

  final Map<String, Object?> body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakePush implements PushPlatform {
  _FakePush(this.version);

  final String? version;

  @override
  Future<String?> appVersion() async => version;

  @override
  Future<void> configureChannel({
    required String name,
    required String description,
  }) async {}
}

/// Answers each check with the next of [answers]; an [Exception] is thrown.
class _FakeRepository implements AppUpdateRepository {
  _FakeRepository(this.answers);

  final List<Object> answers;
  final checks = <String>[];
  final saved = <(AppPlatform, String?, String?)>[];

  @override
  Future<AppUpdateCheck> check(AppPlatform platform, String version) async {
    checks.add('${platform.wire} $version');
    final answer = answers.length > 1 ? answers.removeAt(0) : answers.first;
    if (answer is Exception) throw answer;
    return answer as AppUpdateCheck;
  }

  @override
  Future<AppVersionPolicies> policies() async => const AppVersionPolicies(
    android: AppVersionPolicy(latestVersion: '1.38.0'),
    ios: AppVersionPolicy(),
  );

  @override
  Future<AppVersionPolicies> setPolicy(
    AppPlatform platform, {
    required String? latestVersion,
    required String? minimumVersion,
  }) async {
    saved.add((platform, latestVersion, minimumVersion));
    return policies();
  }
}

class _FakeLinks implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<void> open(Uri url) async => opened.add(url);
}

const _required = AppUpdateCheck(
  kind: AppUpdateKind.required,
  latestVersion: '1.39.0',
  minimumVersion: '1.39.0',
);

const _optional = AppUpdateCheck(
  kind: AppUpdateKind.optional,
  latestVersion: '1.39.0',
);

/// A child with state, to prove the gate never rebuilds the app beneath it.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => setState(() => _taps++),
        child: Text('taps $_taps'),
      ),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required List<Object> overrides,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: overrides.cast(),
      child: MaterialApp(
        theme: HhTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        // Where `app.dart` puts it: in the builder, above the Navigator.
        builder: (context, navigator) =>
            AppUpdateGate(child: navigator ?? const SizedBox.shrink()),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the wire', () {
    test('the check sends the platform and the version name', () async {
      final adapter = _Adapter({
        'update': 'optional',
        'latestVersion': '1.39.0',
        'minimumVersion': null,
      });
      final repository = AppUpdateRepository(
        Dio(BaseOptions(baseUrl: 'https://example.test'))
          ..httpClientAdapter = adapter,
      );

      final check = await repository.check(AppPlatform.ios, '1.38.0');

      expect(check, _optional);
      final request = adapter.requests.single;
      expect('${request.method} ${request.path}', 'GET /app/update');
      expect(request.queryParameters, {'platform': 'ios', 'version': '1.38.0'});
    });

    test('a policy is written whole, nulls and all', () async {
      final adapter = _Adapter({
        'android': {'latestVersion': '1.39.0', 'minimumVersion': null},
        'ios': {'latestVersion': null, 'minimumVersion': null},
      });
      final repository = AppUpdateRepository(
        Dio(BaseOptions(baseUrl: 'https://example.test'))
          ..httpClientAdapter = adapter,
      );

      await repository.policies();
      final view = await repository.setPolicy(
        AppPlatform.android,
        latestVersion: '1.39.0',
        minimumVersion: null,
      );

      expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
        'GET /admin/app-versions',
        'PUT /admin/app-versions/android',
      ]);
      // An explicit null clears the minimum: omitting it would say the same
      // to this server, but the request should say what it means.
      expect(adapter.requests.last.data, {
        'latestVersion': '1.39.0',
        'minimumVersion': null,
      });
      expect(view.android.latestVersion, '1.39.0');
    });
  });

  group('reading versions', () {
    test('the name is taken from what the native side reports', () {
      expect(versionNameOf('1.38.0 (51)'), '1.38.0');
      expect(versionNameOf('1.38.0'), '1.38.0');
      expect(versionNameOf(null), isNull);
      expect(versionNameOf('seed'), isNull);
    });

    test('versions compare as numbers, never as text', () {
      expect(compareAppVersions('1.9.0', '1.10.0'), isNegative);
      expect(compareAppVersions('1.38.0', '1.38.0'), 0);
      expect(compareAppVersions('2.0.0', '1.99.99'), isPositive);
    });

    test('an answer this build cannot read never blocks it', () {
      expect(AppUpdateKind.fromWire('mandatory'), AppUpdateKind.none);
      expect(AppUpdateKind.fromWire(null), AppUpdateKind.none);
    });
  });

  group('the status', () {
    ProviderContainer container(_FakeRepository repository, String? version) {
      final c = ProviderContainer(
        retry: (retryCount, error) => null,
        overrides: [
          pushPlatformProvider.overrideWithValue(_FakePush(version)),
          appUpdateRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('asks with this build’s version name', () async {
      final repository = _FakeRepository([_optional]);
      final c = container(repository, '1.38.0 (51)');

      expect(await c.read(appUpdateStatusProvider.future), _optional);
      expect(repository.checks, ['android 1.38.0']);
    });

    test('a build that cannot name itself is not asked about', () async {
      final repository = _FakeRepository([_required]);
      final c = container(repository, null);

      expect(await c.read(appUpdateStatusProvider.future), AppUpdateCheck.none);
      expect(repository.checks, isEmpty);
    });

    test('a failed check lets the user in', () async {
      final repository = _FakeRepository([const ApiException('offline')]);
      final c = container(repository, '1.38.0');

      expect(await c.read(appUpdateStatusProvider.future), AppUpdateCheck.none);
    });

    test(
      'but a blocked build stays blocked through a failed re-check',
      () async {
        final repository = _FakeRepository([
          _required,
          const ApiException('offline'),
        ]);
        final c = container(repository, '1.38.0');

        expect(await c.read(appUpdateStatusProvider.future), _required);
        await c.read(appUpdateStatusProvider.notifier).recheck();

        // Asked again at once — a blocked build is never throttled — and the
        // failure kept the last answer rather than opening the app.
        expect(repository.checks, hasLength(2));
        expect(c.read(appUpdateStatusProvider).value, _required);
      },
    );

    test('anything else is not asked again within the interval', () async {
      final repository = _FakeRepository([_optional]);
      final c = container(repository, '1.38.0');

      await c.read(appUpdateStatusProvider.future);
      await c.read(appUpdateStatusProvider.notifier).recheck();

      expect(repository.checks, hasLength(1));
    });
  });

  group('the gate', () {
    List<Object> overrides(AppUpdateCheck answer, _FakeLinks links) => [
      pushPlatformProvider.overrideWithValue(_FakePush('1.38.0 (51)')),
      appUpdateRepositoryProvider.overrideWithValue(_FakeRepository([answer])),
      linkOpenerProvider.overrideWithValue(links),
    ];

    testWidgets('a required update replaces the whole app', (tester) async {
      final links = _FakeLinks();
      await _pump(
        tester,
        const _Counter(),
        overrides: overrides(_required, links),
      );

      expect(find.text('taps 0'), findsNothing);
      expect(find.text('Update JobBridge to continue'), findsOneWidget);
      expect(find.text('Version 1.39.0 or newer is needed.'), findsOneWidget);
      // No way past it: no "later", nothing to dismiss.
      expect(find.text('Later'), findsNothing);

      await tester.tap(find.text('Update'));
      await tester.pump();

      expect(links.opened, [AppPlatform.android.storeUrl]);
    });

    testWidgets('an optional one is offered beneath the app', (tester) async {
      final links = _FakeLinks();
      await _pump(
        tester,
        const _Counter(),
        overrides: overrides(_optional, links),
      );

      expect(find.text('taps 0'), findsOneWidget);
      expect(find.text('A new version is available'), findsOneWidget);
      expect(find.text('JobBridge 1.39.0 is in Google Play.'), findsOneWidget);

      await tester.tap(find.text('Update'));
      await tester.pump();
      expect(links.opened, [AppPlatform.android.storeUrl]);
    });

    testWidgets('"later" hides it for that version, and keeps the app as it '
        'was', (tester) async {
      await _pump(
        tester,
        const _Counter(),
        overrides: overrides(_optional, _FakeLinks()),
      );

      await tester.tap(find.text('taps 0'));
      await tester.pump();
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(find.text('A new version is available'), findsNothing);
      // The bar went and the screen beneath kept its state: the gate never
      // swaps the Router out from under the app.
      expect(find.text('taps 1'), findsOneWidget);

      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString(DismissedUpdate.preferenceKey), '1.39.0');
    });

    testWidgets('a dismissed version is not offered again', (tester) async {
      SharedPreferences.setMockInitialValues({
        DismissedUpdate.preferenceKey: '1.39.0',
      });
      await _pump(
        tester,
        const _Counter(),
        overrides: overrides(_optional, _FakeLinks()),
      );

      expect(find.text('A new version is available'), findsNothing);
    });

    testWidgets('a current build sees nothing', (tester) async {
      await _pump(
        tester,
        const _Counter(),
        overrides: overrides(AppUpdateCheck.none, _FakeLinks()),
      );

      expect(find.text('taps 0'), findsOneWidget);
      expect(find.text('Update'), findsNothing);
    });
  });

  group('the administrator screen', () {
    Future<_FakeRepository> pumpScreen(WidgetTester tester) async {
      final repository = _FakeRepository([AppUpdateCheck.none]);
      await _pump(
        tester,
        const AdminAppVersionsScreen(),
        overrides: [
          pushPlatformProvider.overrideWithValue(_FakePush(null)),
          appUpdateRepositoryProvider.overrideWithValue(repository),
        ],
      );
      return repository;
    }

    // Android's two fields come first: latest, then minimum.
    Finder field(int index) => find.byType(HhTextField).at(index);
    HhButton save(WidgetTester tester) =>
        tester.widget<HhButton>(find.widgetWithText(HhButton, 'Save').first);

    testWidgets('shows what is set', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Android · Google Play'), findsOneWidget);
      // The field's own text, not a `find.text`: every empty field shows
      // `1.38.0` as its hint.
      String typed(int index) => tester
          .widget<EditableText>(
            find.descendant(
              of: field(index),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;
      expect(typed(0), '1.38.0');
      expect(typed(1), isEmpty);
      // Nothing changed yet, so there is nothing to save.
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('refuses a minimum above the latest on the field', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.enterText(field(1), '1.39.0');
      await tester.pump();

      expect(find.text('Cannot be above the latest version.'), findsOneWidget);
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('refuses a version that is not three numbers', (tester) async {
      await pumpScreen(tester);

      await tester.enterText(field(0), '1.39');
      await tester.pump();

      expect(find.text('Write the version as 1.38.0.'), findsOneWidget);
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('a required version is confirmed before it is sent', (
      tester,
    ) async {
      final repository = await pumpScreen(tester);

      await tester.enterText(field(1), '1.38.0');
      await tester.pump();
      await tester.tap(find.widgetWithText(HhButton, 'Save').first);
      await tester.pumpAndSettle();

      expect(find.text('Make 1.38.0 required?'), findsOneWidget);
      expect(repository.saved, isEmpty);

      await tester.tap(find.text('Make required'));
      await tester.pumpAndSettle();

      expect(repository.saved, [(AppPlatform.android, '1.38.0', '1.38.0')]);
    });

    testWidgets('a new latest version alone is saved without asking', (
      tester,
    ) async {
      final repository = await pumpScreen(tester);

      await tester.enterText(field(0), '1.39.0');
      await tester.pump();
      await tester.tap(find.widgetWithText(HhButton, 'Save').first);
      await tester.pumpAndSettle();

      expect(find.text('Make 1.39.0 required?'), findsNothing);
      expect(repository.saved, [(AppPlatform.android, '1.39.0', null)]);
    });
  });
}
