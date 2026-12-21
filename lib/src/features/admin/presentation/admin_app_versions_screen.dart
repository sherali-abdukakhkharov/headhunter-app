import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/features/app_update/data/app_update_repository.dart';
import 'package:jobbridge_app/src/features/app_update/domain/app_update.dart';

/// Required and optional updates, per store (docs/APP_UPDATES.md).
///
/// Two numbers for each store: the **latest** version it has published, which
/// offers every older build the update, and the **required minimum**, below
/// which a build is blocked until it updates.
///
/// ## Set a version only once the store has it
///
/// The one rule the screen exists to carry. App Review can take two days, and
/// a user sent to update to a version the store does not have yet finds no
/// button — or, for a required one, a locked app with no way out. So the
/// screen says it at the top, and a minimum is confirmed in words naming the
/// store before it is sent.
///
/// ## The server checks it too
///
/// Format, a minimum without a latest, and a minimum above the latest are all
/// refused by `PUT /admin/app-versions/:platform` as well; this screen states
/// them on the field first so the button is never enabled for a request that
/// would fail (MT-013).
class AdminAppVersionsScreen extends ConsumerWidget {
  const AdminAppVersionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final policies = ref.watch(adminAppVersionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminAppVersionsTitle)),
      body: switch (policies) {
        // Error first: retry is disabled app-wide, so a failure is terminal.
        AsyncValue(hasError: true, :final error?) => Padding(
          padding: const EdgeInsets.all(HhSpace.gutter),
          child: HhErrorState(
            title: failureTitle(error, l10n),
            message: error is ApiException
                ? error.message
                : l10n.stateErrorBody,
            retryLabel: l10n.commonRetry,
            onRetry: () => ref.invalidate(adminAppVersionsProvider),
          ),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.all(HhSpace.gutter),
          children: [
            HhNotice(
              title: l10n.adminAppVersionsTitle,
              message: l10n.adminAppVersionsBody,
              iconPath: HhIconPath.infoCircle,
            ),
            const SizedBox(height: HhSpace.lg),
            for (final platform in AppPlatform.values)
              _PlatformEditor(
                key: ValueKey(platform),
                platform: platform,
                policy: value.of(platform),
              ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _PlatformEditor extends ConsumerStatefulWidget {
  const _PlatformEditor({
    required this.platform,
    required this.policy,
    super.key,
  });

  final AppPlatform platform;
  final AppVersionPolicy policy;

  @override
  ConsumerState<_PlatformEditor> createState() => _PlatformEditorState();
}

class _PlatformEditorState extends ConsumerState<_PlatformEditor> {
  late final _latest = TextEditingController(
    text: widget.policy.latestVersion ?? '',
  );
  late final _minimum = TextEditingController(
    text: widget.policy.minimumVersion ?? '',
  );

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The button's state is derived from what is typed, so it is recomputed
    // as it is typed.
    _latest.addListener(_onChanged);
    _minimum.addListener(_onChanged);
  }

  @override
  void dispose() {
    _latest.dispose();
    _minimum.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  static String? _read(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  String? get _latestValue => _read(_latest);
  String? get _minimumValue => _read(_minimum);

  String? _latestError(AppL10n l10n) {
    final latest = _latestValue;
    if (latest != null && !appVersionPattern.hasMatch(latest)) {
      return l10n.adminAppVersionsInvalid;
    }
    return null;
  }

  String? _minimumError(AppL10n l10n) {
    final minimum = _minimumValue;
    if (minimum == null) return null;
    if (!appVersionPattern.hasMatch(minimum)) {
      return l10n.adminAppVersionsInvalid;
    }

    final latest = _latestValue;
    if (latest == null) return l10n.adminAppVersionsNeedsLatest;
    if (appVersionPattern.hasMatch(latest) &&
        compareAppVersions(minimum, latest) > 0) {
      return l10n.adminAppVersionsAboveLatest;
    }
    return null;
  }

  bool get _changed =>
      _latestValue != widget.policy.latestVersion ||
      _minimumValue != widget.policy.minimumVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final latestError = _latestError(l10n);
    final minimumError = _minimumError(l10n);
    final valid = latestError == null && minimumError == null;

    return Padding(
      padding: const EdgeInsets.only(bottom: HhSpace.sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Proper nouns, so not translated (§2.4).
          Text(
            '${widget.platform.displayName} · ${widget.platform.storeName}',
            style: HhTypography.subtitle,
          ),
          const SizedBox(height: HhSpace.md),
          HhTextField(
            label: l10n.adminAppVersionsLatest,
            controller: _latest,
            hintText: '1.38.0',
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
            ],
            errorText: latestError,
          ),
          const SizedBox(height: HhSpace.xs),
          Text(
            l10n.adminAppVersionsLatestHelp,
            style: HhTypography.caption.copyWith(color: HhColors.inkMuted),
          ),
          const SizedBox(height: HhSpace.md),
          HhTextField(
            label: l10n.adminAppVersionsMinimum,
            controller: _minimum,
            hintText: '1.38.0',
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
            ],
            errorText: minimumError,
          ),
          const SizedBox(height: HhSpace.xs),
          Text(
            l10n.adminAppVersionsMinimumHelp,
            style: HhTypography.caption.copyWith(color: HhColors.inkMuted),
          ),
          const SizedBox(height: HhSpace.md),
          if (_error case final message?) ...[
            Text(
              message,
              style: HhTypography.caption.copyWith(color: HhColors.error),
            ),
            const SizedBox(height: HhSpace.sm),
          ],
          HhButton(
            label: l10n.commonSave,
            loading: _saving,
            // From the same values the save sends, so the button and what
            // pressing it would do cannot disagree.
            onPressed: valid && _changed && !_saving ? _save : null,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final latest = _latestValue;
    final minimum = _minimumValue;

    // Confirmed whenever the minimum is set or moved: that is the change that
    // locks people out, and the only one worth a second tap.
    if (minimum != null && minimum != widget.policy.minimumVersion) {
      final confirmed = await HhConfirmDialog.show(
        context,
        title: l10n.adminAppVersionsConfirmTitle(minimum),
        message: l10n.adminAppVersionsConfirmBody(
          widget.platform.displayName,
          minimum,
          widget.platform.storeName,
        ),
        confirmLabel: l10n.adminAppVersionsConfirm,
        cancelLabel: l10n.commonCancel,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref
          .read(appUpdateRepositoryProvider)
          .setPolicy(
            widget.platform,
            latestVersion: latest,
            minimumVersion: minimum,
          );

      ref.invalidate(adminAppVersionsProvider);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.adminAppVersionsSaved)),
      );
    } on ApiException catch (e) {
      // The server's words: it names the version it refused.
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
