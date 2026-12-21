import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/core/network/dio_provider.dart';
import 'package:jobbridge_app/src/core/storage/preferences_provider.dart';
import 'package:jobbridge_app/src/features/app_update/domain/app_update.dart';
import 'package:jobbridge_app/src/features/notifications/data/push_platform.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_update_repository.g.dart';

/// Required and optional updates (docs/APP_UPDATES.md).
///
/// The check is the server's — `GET /app/update` compares this build's version
/// with the policy an administrator set for its store — and the policy is
/// written from the admin screen through the other two calls.
class AppUpdateRepository {
  const AppUpdateRepository(this._dio);

  final Dio _dio;

  /// `GET /app/update` — public, so it answers a signed-out phone too.
  Future<AppUpdateCheck> check(AppPlatform platform, String version) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/app/update',
        queryParameters: {'platform': platform.wire, 'version': version},
      );

      return AppUpdateCheck.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /admin/app-versions` — both stores' policies.
  Future<AppVersionPolicies> policies() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/admin/app-versions',
      );

      return AppVersionPolicies.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `PUT /admin/app-versions/:platform` — replaces one store's policy.
  ///
  /// Both values are sent every time and a null clears one, so the request
  /// says the whole policy rather than a difference the server would have to
  /// reconcile.
  Future<AppVersionPolicies> setPolicy(
    AppPlatform platform, {
    required String? latestVersion,
    required String? minimumVersion,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/admin/app-versions/${platform.wire}',
        data: {
          'latestVersion': latestVersion,
          'minimumVersion': minimumVersion,
        },
      );

      return AppVersionPolicies.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

@riverpod
AppUpdateRepository appUpdateRepository(Ref ref) =>
    AppUpdateRepository(ref.watch(dioProvider));

/// What this build should do about being out of date.
///
/// **It never fails, and it never blocks while it is asking.** Loading, an
/// error, a build that cannot name its own version, and a server that has no
/// policy all mean "carry on": a check that could not be made is no reason to
/// stop anybody using the app. The one exception is the last answer: a build
/// that was told `required` stays blocked through a failed re-check, or going
/// offline would be a way round the update.
@Riverpod(keepAlive: true)
class AppUpdateStatus extends _$AppUpdateStatus {
  /// How often a foreground return may ask again, unless the build is blocked.
  static const recheckInterval = Duration(minutes: 30);

  DateTime? _askedAt;

  @override
  Future<AppUpdateCheck> build() => _ask(fallback: AppUpdateCheck.none);

  /// Asks again, as the app returns to the foreground.
  ///
  /// A blocked build asks every time — the administrator may have lifted the
  /// minimum, and a user who updated in the store comes back as a new process
  /// anyway. Anything else asks at most every [recheckInterval].
  Future<void> recheck() async {
    final current = state.value ?? AppUpdateCheck.none;
    final askedAt = _askedAt;

    if (current.kind != AppUpdateKind.required &&
        askedAt != null &&
        DateTime.now().difference(askedAt) < recheckInterval) {
      return;
    }

    state = AsyncData(await _ask(fallback: current));
  }

  Future<AppUpdateCheck> _ask({required AppUpdateCheck fallback}) async {
    _askedAt = DateTime.now();

    final version = versionNameOf(
      await ref.read(pushPlatformProvider).appVersion(),
    );
    if (version == null) return AppUpdateCheck.none;

    try {
      return await ref
          .read(appUpdateRepositoryProvider)
          .check(AppPlatform.current, version);
    } on Object catch (e) {
      debugPrint('[update] check failed, keeping ${fallback.kind.name}: $e');
      return fallback;
    }
  }
}

/// The optional update the user said "later" to, so it is offered once per
/// version rather than at every launch.
@Riverpod(keepAlive: true)
class DismissedUpdate extends _$DismissedUpdate {
  static const preferenceKey = 'app_update.dismissed_version';

  @override
  Future<String?> build() async =>
      (await ref.watch(sharedPreferencesProvider.future)).getString(
        preferenceKey,
      );

  Future<void> dismiss(String version) async {
    state = AsyncData(version);
    final preferences = await ref.read(sharedPreferencesProvider.future);
    await preferences.setString(preferenceKey, version);
  }
}

/// Both stores' policies, for the administrator screen. Re-read after a save.
@riverpod
Future<AppVersionPolicies> adminAppVersions(Ref ref) =>
    ref.watch(appUpdateRepositoryProvider).policies();
