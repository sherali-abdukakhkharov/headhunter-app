import 'package:flutter/foundation.dart';
import 'package:jobbridge_app/src/core/time/zoned_timestamp.dart';
import 'package:jobbridge_app/src/features/employer/domain/employer_profile.dart';
import 'package:jobbridge_app/src/features/profile/domain/candidate_profile.dart';
import 'package:jobbridge_app/src/features/profile/domain/history_record.dart';
import 'package:jobbridge_app/src/shared/domain/attachment.dart';

/// One row of an employer's vacancy list, as an administrator sees it.
///
/// Mirrors `AdminEmployerVacancyDto` in headhunter-backend — change both
/// together.
@immutable
class AdminEmployerVacancy {
  const AdminEmployerVacancy({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.applications,
    this.title,
    this.publishedAt,
  });

  factory AdminEmployerVacancy.fromJson(Map<String, dynamic> json) =>
      AdminEmployerVacancy(
        id: json['id'] as String,
        title: json['title'] as String?,
        status: json['status'] as String,
        createdAt: ZonedTimestamp.parse(json['createdAt'] as String),
        publishedAt: switch (json['publishedAt']) {
          final String s => ZonedTimestamp.parse(s),
          _ => null,
        },
        applications: (json['applications'] as num?)?.toInt() ?? 0,
      );

  final String id;

  /// Null for a draft abandoned before it had one.
  final String? title;

  /// One of §6.4's six statuses, drawn with `vacancyBadge`.
  final String status;

  final ZonedTimestamp createdAt;
  final ZonedTimestamp? publishedAt;
  final int applications;
}

/// `GET /admin/users/:userId/employer` — the profile exactly as the employer
/// sees it, and every vacancy in any status, newest first.
@immutable
class AdminEmployerView {
  const AdminEmployerView({required this.profile, required this.vacancies});

  factory AdminEmployerView.fromJson(Map<String, dynamic> json) =>
      AdminEmployerView(
        profile: EmployerProfile.fromJson(
          json['profile'] as Map<String, dynamic>,
        ),
        vacancies: [
          for (final row in json['vacancies'] as List<dynamic>? ?? const [])
            AdminEmployerVacancy.fromJson(row as Map<String, dynamic>),
        ],
      );

  final EmployerProfile profile;
  final List<AdminEmployerVacancy> vacancies;
}

/// `GET /admin/users/:userId/candidate` — the anketa: profile fields, work
/// history, education and files.
///
/// `profile.isStarted` false means the candidate never saved the form, which
/// the server says by succeeding rather than by a 404 — the same contract as
/// the candidate's own read.
@immutable
class AdminCandidateView {
  const AdminCandidateView({
    required this.profile,
    required this.experience,
    required this.education,
    required this.attachments,
  });

  factory AdminCandidateView.fromJson(Map<String, dynamic> json) =>
      AdminCandidateView(
        profile: CandidateProfile.fromJson(
          json['profile'] as Map<String, dynamic>,
        ),
        experience: [
          for (final row in json['experience'] as List<dynamic>? ?? const [])
            ExperienceRecord.fromJson(row as Map<String, dynamic>),
        ],
        education: [
          for (final row in json['education'] as List<dynamic>? ?? const [])
            EducationRecord.fromJson(row as Map<String, dynamic>),
        ],
        attachments: [
          for (final row in json['attachments'] as List<dynamic>? ?? const [])
            Attachment.fromJson(row as Map<String, dynamic>),
        ],
      );

  final CandidateProfile profile;
  final List<ExperienceRecord> experience;
  final List<EducationRecord> education;

  /// `downloadPath` is the administrator's route, followed verbatim.
  final List<Attachment> attachments;
}
