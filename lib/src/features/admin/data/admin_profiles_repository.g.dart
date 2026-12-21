// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_profiles_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adminProfilesRepository)
final adminProfilesRepositoryProvider = AdminProfilesRepositoryProvider._();

final class AdminProfilesRepositoryProvider
    extends
        $FunctionalProvider<
          AdminProfilesRepository,
          AdminProfilesRepository,
          AdminProfilesRepository
        >
    with $Provider<AdminProfilesRepository> {
  AdminProfilesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminProfilesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminProfilesRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminProfilesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AdminProfilesRepository create(Ref ref) {
    return adminProfilesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminProfilesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminProfilesRepository>(value),
    );
  }
}

String _$adminProfilesRepositoryHash() =>
    r'e27b65b6fd46098e363297946168ba306fcab0cc';

/// The employer section of §10.4's user screen. Not kept alive: each read is
/// logged, and a cache would keep showing a status somebody since changed.

@ProviderFor(adminEmployer)
final adminEmployerProvider = AdminEmployerFamily._();

/// The employer section of §10.4's user screen. Not kept alive: each read is
/// logged, and a cache would keep showing a status somebody since changed.

final class AdminEmployerProvider
    extends
        $FunctionalProvider<
          AsyncValue<AdminEmployerView>,
          AdminEmployerView,
          FutureOr<AdminEmployerView>
        >
    with
        $FutureModifier<AdminEmployerView>,
        $FutureProvider<AdminEmployerView> {
  /// The employer section of §10.4's user screen. Not kept alive: each read is
  /// logged, and a cache would keep showing a status somebody since changed.
  AdminEmployerProvider._({
    required AdminEmployerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'adminEmployerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$adminEmployerHash();

  @override
  String toString() {
    return r'adminEmployerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AdminEmployerView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AdminEmployerView> create(Ref ref) {
    final argument = this.argument as String;
    return adminEmployer(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminEmployerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$adminEmployerHash() => r'9221c897f02b3693d8b0e4f8cd5e15cc543f04bb';

/// The employer section of §10.4's user screen. Not kept alive: each read is
/// logged, and a cache would keep showing a status somebody since changed.

final class AdminEmployerFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<AdminEmployerView>, String> {
  AdminEmployerFamily._()
    : super(
        retry: null,
        name: r'adminEmployerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The employer section of §10.4's user screen. Not kept alive: each read is
  /// logged, and a cache would keep showing a status somebody since changed.

  AdminEmployerProvider call(String userId) =>
      AdminEmployerProvider._(argument: userId, from: this);

  @override
  String toString() => r'adminEmployerProvider';
}

/// The candidate's anketa on §10.4's user screen. Not kept alive, as above.

@ProviderFor(adminCandidate)
final adminCandidateProvider = AdminCandidateFamily._();

/// The candidate's anketa on §10.4's user screen. Not kept alive, as above.

final class AdminCandidateProvider
    extends
        $FunctionalProvider<
          AsyncValue<AdminCandidateView>,
          AdminCandidateView,
          FutureOr<AdminCandidateView>
        >
    with
        $FutureModifier<AdminCandidateView>,
        $FutureProvider<AdminCandidateView> {
  /// The candidate's anketa on §10.4's user screen. Not kept alive, as above.
  AdminCandidateProvider._({
    required AdminCandidateFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'adminCandidateProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$adminCandidateHash();

  @override
  String toString() {
    return r'adminCandidateProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AdminCandidateView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AdminCandidateView> create(Ref ref) {
    final argument = this.argument as String;
    return adminCandidate(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminCandidateProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$adminCandidateHash() => r'97e8835af611070d098836c1204d760160d23d33';

/// The candidate's anketa on §10.4's user screen. Not kept alive, as above.

final class AdminCandidateFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<AdminCandidateView>, String> {
  AdminCandidateFamily._()
    : super(
        retry: null,
        name: r'adminCandidateProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The candidate's anketa on §10.4's user screen. Not kept alive, as above.

  AdminCandidateProvider call(String userId) =>
      AdminCandidateProvider._(argument: userId, from: this);

  @override
  String toString() => r'adminCandidateProvider';
}

/// The candidate form's declaration for [category], to read an anketa by.
///
/// The same request the candidate's own form makes, so a field's label is the
/// one the candidate answered and its kind says how to show the value. An
/// administrator adding a field at runtime (§10.3) therefore needs no client
/// change here either.

@ProviderFor(adminCandidateSchema)
final adminCandidateSchemaProvider = AdminCandidateSchemaFamily._();

/// The candidate form's declaration for [category], to read an anketa by.
///
/// The same request the candidate's own form makes, so a field's label is the
/// one the candidate answered and its kind says how to show the value. An
/// administrator adding a field at runtime (§10.3) therefore needs no client
/// change here either.

final class AdminCandidateSchemaProvider
    extends
        $FunctionalProvider<
          AsyncValue<FieldSchema>,
          FieldSchema,
          FutureOr<FieldSchema>
        >
    with $FutureModifier<FieldSchema>, $FutureProvider<FieldSchema> {
  /// The candidate form's declaration for [category], to read an anketa by.
  ///
  /// The same request the candidate's own form makes, so a field's label is the
  /// one the candidate answered and its kind says how to show the value. An
  /// administrator adding a field at runtime (§10.3) therefore needs no client
  /// change here either.
  AdminCandidateSchemaProvider._({
    required AdminCandidateSchemaFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'adminCandidateSchemaProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$adminCandidateSchemaHash();

  @override
  String toString() {
    return r'adminCandidateSchemaProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FieldSchema> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FieldSchema> create(Ref ref) {
    final argument = this.argument as String;
    return adminCandidateSchema(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminCandidateSchemaProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$adminCandidateSchemaHash() =>
    r'36dfc5ad064d3caedbc34e3aac21b233431bcd27';

/// The candidate form's declaration for [category], to read an anketa by.
///
/// The same request the candidate's own form makes, so a field's label is the
/// one the candidate answered and its kind says how to show the value. An
/// administrator adding a field at runtime (§10.3) therefore needs no client
/// change here either.

final class AdminCandidateSchemaFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FieldSchema>, String> {
  AdminCandidateSchemaFamily._()
    : super(
        retry: null,
        name: r'adminCandidateSchemaProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The candidate form's declaration for [category], to read an anketa by.
  ///
  /// The same request the candidate's own form makes, so a field's label is the
  /// one the candidate answered and its kind says how to show the value. An
  /// administrator adding a field at runtime (§10.3) therefore needs no client
  /// change here either.

  AdminCandidateSchemaProvider call(String category) =>
      AdminCandidateSchemaProvider._(argument: category, from: this);

  @override
  String toString() => r'adminCandidateSchemaProvider';
}
