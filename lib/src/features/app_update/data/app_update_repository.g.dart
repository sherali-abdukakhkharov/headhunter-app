// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_update_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appUpdateRepository)
final appUpdateRepositoryProvider = AppUpdateRepositoryProvider._();

final class AppUpdateRepositoryProvider
    extends
        $FunctionalProvider<
          AppUpdateRepository,
          AppUpdateRepository,
          AppUpdateRepository
        >
    with $Provider<AppUpdateRepository> {
  AppUpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateRepositoryHash();

  @$internal
  @override
  $ProviderElement<AppUpdateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppUpdateRepository create(Ref ref) {
    return appUpdateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppUpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppUpdateRepository>(value),
    );
  }
}

String _$appUpdateRepositoryHash() =>
    r'da4b2d317a89ca56448b96774d6eb2c0246a4c9d';

/// What this build should do about being out of date.
///
/// **It never fails, and it never blocks while it is asking.** Loading, an
/// error, a build that cannot name its own version, and a server that has no
/// policy all mean "carry on": a check that could not be made is no reason to
/// stop anybody using the app. The one exception is the last answer: a build
/// that was told `required` stays blocked through a failed re-check, or going
/// offline would be a way round the update.

@ProviderFor(AppUpdateStatus)
final appUpdateStatusProvider = AppUpdateStatusProvider._();

/// What this build should do about being out of date.
///
/// **It never fails, and it never blocks while it is asking.** Loading, an
/// error, a build that cannot name its own version, and a server that has no
/// policy all mean "carry on": a check that could not be made is no reason to
/// stop anybody using the app. The one exception is the last answer: a build
/// that was told `required` stays blocked through a failed re-check, or going
/// offline would be a way round the update.
final class AppUpdateStatusProvider
    extends $AsyncNotifierProvider<AppUpdateStatus, AppUpdateCheck> {
  /// What this build should do about being out of date.
  ///
  /// **It never fails, and it never blocks while it is asking.** Loading, an
  /// error, a build that cannot name its own version, and a server that has no
  /// policy all mean "carry on": a check that could not be made is no reason to
  /// stop anybody using the app. The one exception is the last answer: a build
  /// that was told `required` stays blocked through a failed re-check, or going
  /// offline would be a way round the update.
  AppUpdateStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateStatusHash();

  @$internal
  @override
  AppUpdateStatus create() => AppUpdateStatus();
}

String _$appUpdateStatusHash() => r'cb8290575e95014265fb12bf131b5e95153b72a0';

/// What this build should do about being out of date.
///
/// **It never fails, and it never blocks while it is asking.** Loading, an
/// error, a build that cannot name its own version, and a server that has no
/// policy all mean "carry on": a check that could not be made is no reason to
/// stop anybody using the app. The one exception is the last answer: a build
/// that was told `required` stays blocked through a failed re-check, or going
/// offline would be a way round the update.

abstract class _$AppUpdateStatus extends $AsyncNotifier<AppUpdateCheck> {
  FutureOr<AppUpdateCheck> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AppUpdateCheck>, AppUpdateCheck>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AppUpdateCheck>, AppUpdateCheck>,
              AsyncValue<AppUpdateCheck>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The optional update the user said "later" to, so it is offered once per
/// version rather than at every launch.

@ProviderFor(DismissedUpdate)
final dismissedUpdateProvider = DismissedUpdateProvider._();

/// The optional update the user said "later" to, so it is offered once per
/// version rather than at every launch.
final class DismissedUpdateProvider
    extends $AsyncNotifierProvider<DismissedUpdate, String?> {
  /// The optional update the user said "later" to, so it is offered once per
  /// version rather than at every launch.
  DismissedUpdateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dismissedUpdateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dismissedUpdateHash();

  @$internal
  @override
  DismissedUpdate create() => DismissedUpdate();
}

String _$dismissedUpdateHash() => r'f4882bf0290630c995592048b8152c038047eaff';

/// The optional update the user said "later" to, so it is offered once per
/// version rather than at every launch.

abstract class _$DismissedUpdate extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Both stores' policies, for the administrator screen. Re-read after a save.

@ProviderFor(adminAppVersions)
final adminAppVersionsProvider = AdminAppVersionsProvider._();

/// Both stores' policies, for the administrator screen. Re-read after a save.

final class AdminAppVersionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppVersionPolicies>,
          AppVersionPolicies,
          FutureOr<AppVersionPolicies>
        >
    with
        $FutureModifier<AppVersionPolicies>,
        $FutureProvider<AppVersionPolicies> {
  /// Both stores' policies, for the administrator screen. Re-read after a save.
  AdminAppVersionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminAppVersionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminAppVersionsHash();

  @$internal
  @override
  $FutureProviderElement<AppVersionPolicies> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppVersionPolicies> create(Ref ref) {
    return adminAppVersions(ref);
  }
}

String _$adminAppVersionsHash() => r'6effde4778443b33bba625b7862ecc5f0375bae9';
