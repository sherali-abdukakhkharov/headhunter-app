import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/files/attachment_opener.dart';
import 'package:jobbridge_app/src/core/format/vacancy_pay.dart';
import 'package:jobbridge_app/src/core/format/work_category.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/features/admin/data/admin_profiles_repository.dart';
import 'package:jobbridge_app/src/features/admin/domain/admin_profiles.dart';
import 'package:jobbridge_app/src/features/dictionaries/domain/dictionary_type.dart';
import 'package:jobbridge_app/src/features/dictionaries/presentation/dictionary_label.dart';
import 'package:jobbridge_app/src/features/profile/domain/field_schema.dart';
import 'package:jobbridge_app/src/features/profile/domain/history_record.dart';
import 'package:jobbridge_app/src/shared/domain/attachment.dart';

/// A candidate's anketa, read-only, as an administrator needs it (§10.4).
///
/// Drawn from the **same schema** the candidate's own form is drawn from, so
/// every label is the question the candidate answered and every bound id is
/// resolved through the dictionary (BR-13). Nothing here edits: an
/// administrator acts on the account, not on what the candidate wrote (§2.4).
///
/// Every read is logged on the server (§11.1), which is why this is a screen
/// of its own rather than a section of the account.
class AdminCandidateScreen extends ConsumerWidget {
  const AdminCandidateScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final view = ref.watch(adminCandidateProvider(userId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminUserCandidateProfile)),
      body: switch (view) {
        AsyncValue(hasError: true, :final error?) => ListView(
          padding: const EdgeInsets.all(HhSpace.gutter),
          children: [
            HhErrorState(
              title: failureTitle(error, l10n),
              message: error is ApiException
                  ? error.message
                  : l10n.stateErrorBody,
              retryLabel: l10n.commonRetry,
              onRetry: () => ref.invalidate(adminCandidateProvider(userId)),
            ),
          ],
        ),
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminCandidateProvider(userId).future),
          child: _Body(view: value),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view});

  final AdminCandidateView view;

  /// The schema to read the fields by before an occupation fixes the category.
  /// Any category serves — the core sections appear in all five — and it is
  /// the candidate form's own choice for the same moment.
  static const _categoryBeforeOccupation = 'professional';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final profile = view.profile;
    final category = workCategoryFromWire(profile.category);

    return ListView(
      padding: const EdgeInsets.all(HhSpace.gutter),
      children: [
        if (!profile.isStarted)
          // Said, never left blank: "the candidate never saved the form" and
          // "the screen failed" look identical as an empty list.
          HhNotice(
            title: l10n.adminCandidateNotStartedTitle,
            message: l10n.adminCandidateNotStartedBody,
            iconPath: HhIconPath.infoCircle,
          )
        else
          HhCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (category != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: HhMetaChip(
                      label: workCategoryLabel(category, l10n),
                      iconPath: HhIconPath.briefcase,
                    ),
                  ),
                const SizedBox(height: HhSpace.sm),
                Text(
                  l10n.candidateCompleteness(profile.completenessPercent),
                  style: HhTypography.bodyStrong,
                ),
                const SizedBox(height: HhSpace.xs),
                Text(
                  switch (profile.visibility) {
                    'searchable' => l10n.profileVisibilitySearchable,
                    'visible_after_apply' => l10n.profileVisibilityAfterApply,
                    _ => l10n.profileVisibilityHidden,
                  },
                  style: HhTypography.caption,
                ),
                // The visibility is the candidate's choice; whether search
                // actually shows them also needs a complete profile. Said
                // apart, because "visible" over a profile nobody can find is
                // the question an administrator would be asked to explain.
                if (!profile.isComplete)
                  Text(
                    l10n.adminCandidateIncomplete,
                    style: HhTypography.caption.copyWith(
                      color: HhColors.inkMuted,
                    ),
                  ),
              ],
            ),
          ),

        if (profile.isStarted) ...[
          const SizedBox(height: HhSpace.md),
          _Fields(
            category: profile.category ?? _categoryBeforeOccupation,
            values: profile.fields,
          ),
        ],

        const SizedBox(height: HhSpace.sectionGap),
        Text(l10n.adminCandidateExperience, style: HhTypography.subtitle),
        const SizedBox(height: HhSpace.md),
        if (view.experience.isEmpty)
          _Nothing(l10n.adminCandidateNoExperience)
        else
          for (final record in view.experience) ...[
            _ExperienceCard(record: record),
            const SizedBox(height: HhSpace.sm),
          ],

        const SizedBox(height: HhSpace.sectionGap),
        Text(l10n.adminCandidateEducation, style: HhTypography.subtitle),
        const SizedBox(height: HhSpace.md),
        if (view.education.isEmpty)
          _Nothing(l10n.adminCandidateNoEducation)
        else
          for (final record in view.education) ...[
            _EducationCard(record: record),
            const SizedBox(height: HhSpace.sm),
          ],

        const SizedBox(height: HhSpace.sectionGap),
        Text(l10n.attachmentsTitle, style: HhTypography.subtitle),
        const SizedBox(height: HhSpace.md),
        if (view.attachments.isEmpty)
          _Nothing(l10n.adminCandidateNoFiles)
        else
          HhCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final file in view.attachments) _FileRow(file: file),
              ],
            ),
          ),
      ],
    );
  }
}

/// The schema's engine sections, each field with its answer.
///
/// Bespoke sections are skipped here: their data is the experience and
/// education lists drawn below, which arrive in the same response.
class _Fields extends ConsumerWidget {
  const _Fields({required this.category, required this.values});

  final String category;
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final schema = ref.watch(adminCandidateSchemaProvider(category));

    return switch (schema) {
      AsyncValue(hasError: true, :final error?) => HhErrorState(
        title: failureTitle(error, l10n),
        message: error is ApiException ? error.message : l10n.stateErrorBody,
        retryLabel: l10n.commonRetry,
        onRetry: () => ref.invalidate(adminCandidateSchemaProvider(category)),
      ),
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final section in value.sections)
            if (section.isEngine && section.renderableFields.isNotEmpty) ...[
              HhCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(section.label, style: HhTypography.bodyStrong),
                    const SizedBox(height: HhSpace.md),
                    for (final field in section.renderableFields)
                      _FieldRow(field: field, value: values[field.code]),
                  ],
                ),
              ),
              const SizedBox(height: HhSpace.md),
            ],
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.all(HhSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

/// One question and the candidate's answer, by the field's declared kind.
class _FieldRow extends ConsumerWidget {
  const _FieldRow({required this.field, required this.value});

  final SchemaField field;
  final Object? value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final answer = _answer(context, ref, l10n);

    return Padding(
      padding: const EdgeInsets.only(bottom: HhSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(field.label, style: HhTypography.label),
          const SizedBox(height: 2),
          answer ??
              Text(
                l10n.adminFieldNotGiven,
                style: HhTypography.body.copyWith(color: HhColors.inkMuted),
              ),
        ],
      ),
    );
  }

  /// The answer as a widget, or null where there is none.
  Widget? _answer(BuildContext context, WidgetRef ref, AppL10n l10n) {
    final value = this.value;
    if (value == null) return null;
    if (value is String && value.trim().isEmpty) return null;
    if (value is List && value.isEmpty) return null;

    Widget text(String s) => Text(s, style: HhTypography.body);

    switch (field.kind) {
      case FieldKind.text ||
          FieldKind.longText ||
          FieldKind.url ||
          FieldKind.phone ||
          FieldKind.date:
        return value is String ? text(value) : null;
      case FieldKind.int_ || FieldKind.decimal:
        return value is num ? text('$value') : null;
      case FieldKind.bool_:
        return value is bool
            ? text(value ? l10n.commonYes : l10n.commonNo)
            : null;
      case FieldKind.dictionarySingle:
        final type = field.dictionaryType;
        if (type == null || value is! String) return null;
        return DictionaryLabel(type: type, id: value, style: HhTypography.body);
      case FieldKind.dictionaryMulti:
        final type = field.dictionaryType;
        if (type == null || value is! List) return null;
        final labels = [
          for (final id in value.whereType<String>())
            optionalLabel(ref, type: type, id: id) ?? '…',
        ];
        return text(labels.join(', '));
      case FieldKind.dictionaryLeveled:
        final type = field.dictionaryType;
        final levelType = field.levelDictionaryType;
        if (type == null || value is! List) return null;
        final rows = [
          for (final row in value.whereType<Map<dynamic, dynamic>>())
            [
              optionalLabel(ref, type: type, id: row['itemId'] as String?) ??
                  '…',
              if (levelType != null)
                ?optionalLabel(
                  ref,
                  type: levelType,
                  id: row['levelId'] as String?,
                ),
            ].join(' — '),
        ];
        return text(rows.join('\n'));
      case FieldKind.moneyRange:
        if (value is! Map) return null;
        final from = value['from'];
        final to = value['to'];
        return text(
          formatPay(
            l10n,
            negotiable: value['isNegotiable'] == true,
            from: from is num ? from.toInt() : null,
            to: to is num ? to.toInt() : null,
          ),
        );
      case FieldKind.dateRange || FieldKind.unknown:
        return null;
    }
  }
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.record});

  final ExperienceRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final end = record.isCurrent ? l10n.experiencePresent : record.endedOn;

    return HhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(record.roleTitle, style: HhTypography.bodyStrong),
          if (record.employerName case final name? when name.isNotEmpty)
            Text(
              name,
              style: HhTypography.caption.copyWith(color: HhColors.inkMuted),
            ),
          Text(
            // Three cases, as on the candidate's own card: an end date the
            // candidate did not give prints no end rather than "Present".
            end == null ? record.startedOn : '${record.startedOn} — $end',
            style: HhTypography.caption.copyWith(color: HhColors.inkMuted),
          ),
          if (record.responsibilities case final body? when body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: HhSpace.sm),
              child: Text(body, style: HhTypography.caption),
            ),
        ],
      ),
    );
  }
}

class _EducationCard extends StatelessWidget {
  const _EducationCard({required this.record});

  final EducationRecord record;

  @override
  Widget build(BuildContext context) {
    final detail = [
      ?record.institution,
      ?record.specialization,
      ?record.graduationYear?.toString(),
    ].where((s) => s.isNotEmpty).join(' · ');

    return HhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DictionaryLabel(
            type: DictionaryType.educationLevel,
            id: record.levelId,
            style: HhTypography.bodyStrong,
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: HhTypography.caption.copyWith(color: HhColors.inkMuted),
            ),
        ],
      ),
    );
  }
}

/// One file, opened through the platform channel on tap.
///
/// Nothing is prefetched: every download is a logged read (§11.1), so the
/// bytes are fetched when an administrator asks for them and not before.
class _FileRow extends ConsumerStatefulWidget {
  const _FileRow({required this.file});

  final Attachment file;

  @override
  ConsumerState<_FileRow> createState() => _FileRowState();
}

class _FileRowState extends ConsumerState<_FileRow> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: _busy ? null : _open,
      borderRadius: HhRadius.inputAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: HhSpace.sm),
        child: Row(
          children: [
            if (_busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              )
            else
              const HhIcon(
                HhIconPath.document,
                size: 18,
                color: HhColors.inkMuted,
              ),
            const SizedBox(width: HhSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.file.fileName,
                    style: HhTypography.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // A purpose *code*, so the code label (MT-009).
                  DictionaryCodeLabel(
                    type: DictionaryType.filePurpose,
                    code: widget.file.purposeCode,
                    style: HhTypography.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _open() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppL10n.of(context);

    try {
      await ref
          .read(attachmentOpenerProvider)
          .open(
            // Followed verbatim: the server rewrote it to the administrator's
            // route, which checks the file belongs to this account.
            downloadPath: widget.file.downloadPath,
            fileId: widget.file.id,
            fileName: widget.file.fileName,
          );
    } on NoViewerException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.fileNoViewer)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: HhTypography.body.copyWith(color: HhColors.inkMuted),
  );
}
