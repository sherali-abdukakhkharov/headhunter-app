import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/core/router/routes.dart';
import 'package:jobbridge_app/src/core/time/zoned_timestamp.dart';
import 'package:jobbridge_app/src/features/admin/data/admin_profiles_repository.dart';
import 'package:jobbridge_app/src/features/admin/domain/admin_profiles.dart';
import 'package:jobbridge_app/src/features/dictionaries/domain/dictionary_type.dart';
import 'package:jobbridge_app/src/features/dictionaries/presentation/dictionary_label.dart';
import 'package:jobbridge_app/src/features/employer/domain/employer_profile.dart';
import 'package:jobbridge_app/src/features/employer/presentation/verification_card.dart';
import 'package:jobbridge_app/src/features/vacancy/presentation/vacancy_status.dart';
import 'package:jobbridge_app/src/shared/format/wall_clock.dart';

/// An employer as §10.2 asks an administrator to judge one: the company, its
/// verification, and **every** vacancy it has created, in any status.
///
/// The moderation queue shows only what is waiting, and verification removes
/// an employer from its queue — so until this screen there was nowhere to see
/// what a company had published, or that an approved employer still existed
/// (the client's administrator, 2026-12-21). A vacancy opens §10.2's review,
/// which offers pause and close on a live one.
class AdminEmployerScreen extends ConsumerWidget {
  const AdminEmployerScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final view = ref.watch(adminEmployerProvider(userId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminUserEmployerProfile)),
      body: switch (view) {
        // 404 first: `employer.profile_not_found` is an answer, not a fault.
        // The account took the role and never saved the form — the dashboard
        // counts profiles, so this is the employer it could not show.
        AsyncValue(hasError: true, error: final ApiException e)
            when e.statusCode == 404 =>
          ListView(
            padding: const EdgeInsets.all(HhSpace.gutter),
            children: [
              HhNotice(
                title: l10n.adminEmployerNoProfileTitle,
                message: l10n.adminEmployerNoProfileBody,
                iconPath: HhIconPath.infoCircle,
              ),
            ],
          ),
        AsyncValue(hasError: true, :final error?) => ListView(
          padding: const EdgeInsets.all(HhSpace.gutter),
          children: [
            HhErrorState(
              title: failureTitle(error, l10n),
              message: error is ApiException
                  ? error.message
                  : l10n.stateErrorBody,
              retryLabel: l10n.commonRetry,
              onRetry: () => ref.invalidate(adminEmployerProvider(userId)),
            ),
          ],
        ),
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminEmployerProvider(userId).future),
          child: _Body(userId: userId, view: value),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.userId, required this.view});

  final String userId;
  final AdminEmployerView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final profile = view.profile;
    final isCompany = profile.type == 'company';

    return ListView(
      padding: const EdgeInsets.all(HhSpace.gutter),
      children: [
        HhCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: HhSpace.sm,
                  runSpacing: HhSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    HhMetaChip(
                      label: isCompany
                          ? l10n.adminEmployerCompany
                          : l10n.adminEmployerIndividual,
                      iconPath: isCompany
                          ? HhIconPath.building
                          : HhIconPath.person,
                    ),
                    verificationBadge(profile.verificationStatus, l10n),
                  ],
                ),
              ),
              const SizedBox(height: HhSpace.md),
              Text(
                // The employer's own words (§2.4), never translated.
                _name(profile) ?? l10n.adminEmployerUnnamed,
                style: HhTypography.subtitle,
              ),
              if (profile.verifiedAt case final at? when at.isNotEmpty) ...[
                const SizedBox(height: HhSpace.xs),
                Text(
                  l10n.adminEmployerVerifiedOn(
                    wallClockDay(ZonedTimestamp.parse(at).wallClock),
                  ),
                  style: HhTypography.caption,
                ),
              ],
              if (profile.verificationReason case final reason?
                  when reason.isNotEmpty) ...[
                const SizedBox(height: HhSpace.sm),
                Text(reason, style: HhTypography.caption),
              ],
            ],
          ),
        ),

        const SizedBox(height: HhSpace.md),
        HhCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isCompany) ...[
                _Field(l10n.employerLegalName, profile.legalName),
                _Field(l10n.employerPublicName, profile.publicName),
                _DictionaryField(
                  l10n.employerIndustry,
                  DictionaryType.industry,
                  profile.industryId,
                ),
                _Field(l10n.employerContactPerson, profile.contactPersonName),
              ] else
                _Field(l10n.employerFullName, profile.fullName),
              _Field(l10n.employerContactPhone, profile.contactPhone),
              _DictionaryField(
                l10n.employerRegion,
                DictionaryType.region,
                profile.regionId,
              ),
              _DictionaryField(
                l10n.employerDistrict,
                DictionaryType.region,
                profile.districtId,
              ),
              _Field(l10n.employerAddress, profile.address),
              _Field(l10n.employerDescription, profile.description),
            ],
          ),
        ),

        const SizedBox(height: HhSpace.sectionGap),
        Text(
          l10n.adminEmployerVacancies(view.vacancies.length),
          style: HhTypography.subtitle,
        ),
        const SizedBox(height: HhSpace.md),
        if (view.vacancies.isEmpty)
          Text(
            // Said, because an employer with no vacancy is the commonest
            // reason this screen is opened: the queue was waiting on them.
            switch (profile.verificationStatus) {
              'verified' => l10n.adminEmployerNoVacancies,
              _ => l10n.adminEmployerNoVacanciesUnverified,
            },
            style: HhTypography.body.copyWith(color: HhColors.inkMuted),
          )
        else
          for (final vacancy in view.vacancies) ...[
            _VacancyRow(userId: userId, vacancy: vacancy),
            const SizedBox(height: HhSpace.md),
          ],
      ],
    );
  }

  /// The name candidates see, then the registered one, then a person's own.
  static String? _name(EmployerProfile profile) => [
    profile.publicName,
    profile.legalName,
    profile.fullName,
  ].whereType<String>().where((s) => s.trim().isNotEmpty).firstOrNull;
}

/// One vacancy: what it is called, what state it is in, and how far it got.
class _VacancyRow extends StatelessWidget {
  const _VacancyRow({required this.userId, required this.vacancy});

  final String userId;
  final AdminEmployerVacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final title = vacancy.title;

    return HhCard(
      // §10.2's review, which serves a vacancy in any status and offers the
      // actions its status allows — pause and close on a live one.
      onTap: () => GoRouter.of(
        context,
      ).go(Routes.adminUserEmployerVacancyFor(userId, vacancy.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: vacancyBadge(vacancy.status, l10n),
          ),
          const SizedBox(height: HhSpace.sm),
          Text(
            title == null || title.trim().isEmpty
                ? l10n.vacancyUntitled
                : title,
            style: HhTypography.bodyStrong,
          ),
          const SizedBox(height: HhSpace.xs),
          Text(
            switch (vacancy.publishedAt) {
              final at? => l10n.adminEmployerVacancyPublished(
                wallClockDay(at.wallClock),
              ),
              _ => l10n.adminEmployerVacancyCreated(
                wallClockDay(vacancy.createdAt.wallClock),
              ),
            },
            style: HhTypography.caption,
          ),
          Text(
            l10n.adminEmployerVacancyApplications(vacancy.applications),
            style: HhTypography.caption,
          ),
        ],
      ),
    );
  }
}

/// A label and the employer's own value, or "not given" — never a blank line,
/// which reads as a field that failed to load.
class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = value?.trim();
    final given = text != null && text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: HhSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: HhTypography.label),
          const SizedBox(height: 2),
          Text(
            given ? text : l10n.adminFieldNotGiven,
            style: given
                ? HhTypography.body
                : HhTypography.body.copyWith(color: HhColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// A bound dictionary id, resolved to its label (BR-13).
class _DictionaryField extends StatelessWidget {
  const _DictionaryField(this.label, this.type, this.id);

  final String label;
  final String type;
  final String? id;

  @override
  Widget build(BuildContext context) {
    final id = this.id;
    if (id == null) return _Field(label, null);

    return Padding(
      padding: const EdgeInsets.only(bottom: HhSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: HhTypography.label),
          const SizedBox(height: 2),
          DictionaryLabel(type: type, id: id, style: HhTypography.body),
        ],
      ),
    );
  }
}
