import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jobbridge_app/l10n/generated/app_l10n.dart';
import 'package:jobbridge_app/src/core/auth/session_controller.dart';
import 'package:jobbridge_app/src/core/auth/session_state.dart';
import 'package:jobbridge_app/src/core/config/app_config.dart';
import 'package:jobbridge_app/src/core/design/design.dart';
import 'package:jobbridge_app/src/core/l10n/app_locale.dart';
import 'package:jobbridge_app/src/core/l10n/locale_controller.dart';
import 'package:jobbridge_app/src/core/network/api_exception.dart';
import 'package:jobbridge_app/src/core/router/app_router.dart';
import 'package:jobbridge_app/src/features/account/data/locale_sync.dart';
import 'package:jobbridge_app/src/features/app_update/presentation/app_update_gate.dart';
import 'package:jobbridge_app/src/features/dictionaries/data/dictionary_providers.dart';
import 'package:jobbridge_app/src/features/dictionaries/domain/dictionary_type.dart';
import 'package:jobbridge_app/src/features/notifications/presentation/push_host.dart';

/// Root widget: wires the router and theme together.
class JobBridgeApp extends ConsumerWidget {
  const JobBridgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(activeLocaleProvider);

    // Repositories build an ApiException with no BuildContext in reach, so the
    // wording for a failure the *server* could not word — offline, timeout, a
    // proxy's HTML error page — is installed here instead of threaded through
    // 117 call sites. Done on build rather than in an effect because it is an
    // assignment, and a language change has to reach it before the first
    // request made afterwards. See ApiException.installLocalizations.
    ApiException.installLocalizations(locale);

    // Prefetch the dictionaries once a session exists (§3.3). The first form a
    // candidate opens needs six of them at once, and six cold round trips in
    // sequence is the difference between a form that appears and one that
    // assembles itself while the user watches.
    //
    // Here rather than in `SessionController`, which is `core/` and has no
    // business reaching into a feature, and rather than in a shell, which
    // rebuilds. This is the composition root, which is where cross-feature
    // wiring belongs.
    //
    // `listen`, not `watch`: warming is a side effect of *becoming* signed in,
    // and watching would re-run it on every unrelated session change. Failures
    // are swallowed inside the provider — a prefetch that fails costs a
    // lazy fetch later, not a screen.
    ref.listen(sessionControllerProvider, (previous, next) {
      if (previous is SessionActive || next is! SessionActive) return;
      ref.read(warmDictionariesProvider(DictionaryType.all).future).ignore();

      // §3.2's other half: the language is stored on the account, so it has to
      // follow the user to a device they have just signed in on. Same place and
      // same reasoning as the warm-up — the composition root is where a feature
      // gets wired to a session, and `core/l10n` cannot reach a repository.
      ref.read(localeSyncProvider).reconcile().ignore();
    });

    return MaterialApp.router(
      // From the flavor, so the Android task switcher names the build the same
      // way the launcher does. Deliberately not localized - §2.4 forbids
      // translating proper names, and someone reporting a bug should be able to
      // say which build they are on whatever language they read the app in.
      title: AppConfig.flavor.displayName,
      debugShowCheckedModeBanner: false,
      theme: HhTheme.light,
      locale: locale.locale,
      localizationsDelegates: const [
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // AppLocale.supportedLocales, *not* AppL10n.supportedLocales: the
      // generated list drops the Uzbek script codes, which would let locale
      // resolution collapse uz-Cyrl onto plain uz - silently serving Latin to
      // a Cyrillic user. See AppLocale for the full explanation.
      supportedLocales: AppLocale.supportedLocales,
      // No darkTheme. The design confirms a single light scheme as final for
      // v1, so supplying a dark one would invent decisions the client has not
      // approved. (Every colour is already a semantic token, which is what will
      // make a v2 dark palette cheap.)
      routerConfig: router,
      builder: (context, child) {
        // The design caps effective text scale at 2.0x: beyond that a sticky
        // action bar eats the scroll area on a 320pt device, and clamping is
        // the lesser failure. Controls still grow with the label up to the cap.
        final scaler = MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: 2);
        // Push (§9.2) sits here rather than around MaterialApp because it needs
        // the active interface variant to name the Android notification
        // channel, and `Localizations` is only above this point. It renders its
        // child unchanged and never rebuilds on a session change.
        //
        // The update gate (docs/APP_UPDATES.md) sits inside the clamp, so the
        // blocking screen scales like every other, and above the Navigator,
        // so a required update stops every route rather than one of them.
        return PushHost(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: AppUpdateGate(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}
