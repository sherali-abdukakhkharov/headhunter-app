import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/links/link_opener.dart';
import 'package:jobbridge_app/src/features/app_update/data/app_update_repository.dart';
import 'package:jobbridge_app/src/features/app_update/domain/app_update.dart';

/// Required and optional updates, around the whole app (docs/APP_UPDATES.md).
///
/// Sits in `MaterialApp.router`'s builder, **above the Navigator**, so a
/// required update stops every route — signed in or not, in any role — and no
/// deep link, back gesture or notification tap can get round it. Being above
/// the Navigator is also why neither surface here uses a dialog, a snackbar or
/// a route: there is no Navigator to hold one.
///
/// - `required`: [RequiredUpdateScreen] *instead of* the app.
/// - `optional`: the app, with [OptionalUpdateBar] beneath it until the user
///   updates or says "later" — once per version.
/// - anything else, including every failure: the app, untouched.
///
/// Asked at launch and again when the app returns to the foreground; see
/// [AppUpdateStatus.recheck] for how often.
class AppUpdateGate extends ConsumerStatefulWidget {
  const AppUpdateGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends ConsumerState<AppUpdateGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () =>
          unawaited(ref.read(appUpdateStatusProvider.notifier).recheck()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final check =
        ref.watch(appUpdateStatusProvider).value ?? AppUpdateCheck.none;

    if (check.kind == AppUpdateKind.required) {
      return RequiredUpdateScreen(minimumVersion: check.minimumVersion);
    }

    final dismissed = ref.watch(dismissedUpdateProvider);
    final latest = check.latestVersion;
    final offer =
        check.kind == AppUpdateKind.optional &&
        latest != null &&
        // Only once the stored answer is known, or a dismissed offer flashes
        // up for a frame at every launch.
        dismissed.hasValue &&
        dismissed.value != latest &&
        // Not over the keyboard: the screen beneath has sized itself to the
        // space above it, and the bar would cover the field being typed in.
        MediaQuery.viewInsetsOf(context).bottom == 0;

    // **The same shape whether or not the bar shows.** Swapping the child for
    // a Column when the offer arrives would rebuild the Router beneath it and
    // lose every screen's state; this way only the second child comes and
    // goes.
    return Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            // The bar takes the bottom inset itself, so the app above it must
            // not pad for a system bar it no longer touches.
            removeBottom: offer,
            child: widget.child,
          ),
        ),
        if (offer) OptionalUpdateBar(version: latest),
      ],
    );
  }
}

/// Opens this platform's store listing; false when nothing on the device can.
Future<bool> _openStore(WidgetRef ref) async {
  try {
    await ref.read(linkOpenerProvider).open(AppPlatform.current.storeUrl);
    return true;
  } on NoBrowserException {
    return false;
  }
}

/// Shown instead of the app when this build is below the minimum.
///
/// Nothing else is reachable from here, by design: a required update is the
/// administrator saying this build must not be used — typically because the
/// server it talks to has changed under it.
class RequiredUpdateScreen extends ConsumerStatefulWidget {
  const RequiredUpdateScreen({super.key, this.minimumVersion});

  /// The oldest version still allowed, when the server named one.
  final String? minimumVersion;

  @override
  ConsumerState<RequiredUpdateScreen> createState() =>
      _RequiredUpdateScreenState();
}

class _RequiredUpdateScreenState extends ConsumerState<RequiredUpdateScreen> {
  bool _noStore = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = AppPlatform.current.storeName;

    return Material(
      color: HhColors.white,
      child: SafeArea(
        child: LayoutBuilder(
          // Scrollable at the full height, so a 2.0× text scale on a small
          // phone scrolls rather than overflowing the one button that matters.
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(HhSpace.gutter),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - HhSpace.gutter * 2,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const HhBrandMark(width: 64),
                  const SizedBox(height: HhSpace.xl),
                  Text(
                    l10n.updateRequiredTitle,
                    style: HhTypography.title,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: HhSpace.md),
                  Text(
                    l10n.updateRequiredBody(store),
                    style: HhTypography.body.copyWith(
                      color: HhColors.inkMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (widget.minimumVersion case final version?) ...[
                    const SizedBox(height: HhSpace.sm),
                    Text(
                      l10n.updateRequiredVersion(version),
                      style: HhTypography.caption.copyWith(
                        color: HhColors.inkMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: HhSpace.xl),
                  if (_noStore) ...[
                    Text(
                      l10n.updateNoStore(store),
                      style: HhTypography.caption.copyWith(
                        color: HhColors.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: HhSpace.sm),
                  ],
                  HhButton(
                    label: l10n.updateAction,
                    onPressed: () async {
                      final opened = await _openStore(ref);
                      if (mounted) setState(() => _noStore = !opened);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beneath the app while a newer version is in the store.
///
/// Two buttons rather than `HhNotice`'s close glyph: "later" is a decision
/// the user is making, and the glyph is announced as an unnamed button.
class OptionalUpdateBar extends ConsumerStatefulWidget {
  const OptionalUpdateBar({required this.version, super.key});

  final String version;

  @override
  ConsumerState<OptionalUpdateBar> createState() => _OptionalUpdateBarState();
}

class _OptionalUpdateBarState extends ConsumerState<OptionalUpdateBar> {
  bool _noStore = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = AppPlatform.current.storeName;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HhColors.white,
        boxShadow: HhElevation.sheet,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.all(HhSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HhNotice(
                title: l10n.updateOptionalTitle,
                message: _noStore
                    ? l10n.updateNoStore(store)
                    : l10n.updateOptionalBody(widget.version, store),
                iconPath: HhIconPath.refresh,
              ),
              const SizedBox(height: HhSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: HhButton.secondary(
                      label: l10n.updateLater,
                      compact: true,
                      onPressed: () => unawaited(
                        ref
                            .read(dismissedUpdateProvider.notifier)
                            .dismiss(widget.version),
                      ),
                    ),
                  ),
                  const SizedBox(width: HhSpace.sm),
                  Expanded(
                    child: HhButton(
                      label: l10n.updateAction,
                      compact: true,
                      onPressed: () async {
                        final opened = await _openStore(ref);
                        if (mounted) setState(() => _noStore = !opened);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
