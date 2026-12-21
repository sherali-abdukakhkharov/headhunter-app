import 'package:dio/dio.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/core/network/dio_provider.dart';
import 'package:jobbridge_app/src/features/admin/domain/admin_profiles.dart';
import 'package:jobbridge_app/src/features/profile/data/profile_repository.dart';
import 'package:jobbridge_app/src/features/profile/domain/field_schema.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'admin_profiles_repository.g.dart';

/// An account's profiles, as an administrator reads them (§10.2, §10.4).
///
/// Its own repository rather than more of `AdminRepository`, which is already
/// the longest file in the feature; the transport is the same Dio instance.
///
/// Every call here is a logged read of protected data on the server (§11.1),
/// so nothing is fetched until the section that shows it is on screen.
class AdminProfilesRepository {
  const AdminProfilesRepository(this._dio);

  final Dio _dio;

  /// `GET /admin/users/:userId/employer`.
  ///
  /// A 404 is `employer.profile_not_found`: the account took the employer
  /// role and never saved the form. The caller draws that as a state, not as
  /// a failure — it is the answer to "why is this employer not counted".
  ///
  /// Each call names its path literally rather than through a shared helper:
  /// `wire_contract_test.dart` reads each repository's dio calls for a quoted
  /// path and checks every one against the backend's controllers, and a path
  /// held in a variable is one it cannot see.
  Future<AdminEmployerView> employer(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/admin/users/$userId/employer',
      );

      return AdminEmployerView.fromJson(_body(response.data));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// `GET /admin/users/:userId/candidate`. Always succeeds for a real
  /// account; `profile.isStarted` false means the form was never saved.
  Future<AdminCandidateView> candidate(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/admin/users/$userId/candidate',
      );

      return AdminCandidateView.fromJson(_body(response.data));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  static Map<String, dynamic> _body(Map<String, dynamic>? data) =>
      data ??
      (throw const ApiException('The server returned an empty response.'));
}

@riverpod
AdminProfilesRepository adminProfilesRepository(Ref ref) =>
    AdminProfilesRepository(ref.watch(dioProvider));

/// The employer section of §10.4's user screen. Not kept alive: each read is
/// logged, and a cache would keep showing a status somebody since changed.
@riverpod
Future<AdminEmployerView> adminEmployer(Ref ref, String userId) =>
    ref.watch(adminProfilesRepositoryProvider).employer(userId);

/// The candidate's anketa on §10.4's user screen. Not kept alive, as above.
@riverpod
Future<AdminCandidateView> adminCandidate(Ref ref, String userId) =>
    ref.watch(adminProfilesRepositoryProvider).candidate(userId);

/// The candidate form's declaration for [category], to read an anketa by.
///
/// The same request the candidate's own form makes, so a field's label is the
/// one the candidate answered and its kind says how to show the value. An
/// administrator adding a field at runtime (§10.3) therefore needs no client
/// change here either.
@riverpod
Future<FieldSchema> adminCandidateSchema(Ref ref, String category) =>
    ref.watch(profileRepositoryProvider).fetchSchema(category);
