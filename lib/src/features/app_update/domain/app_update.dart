import 'package:flutter/foundation.dart';

/// The two stores, which review and publish on their own schedules.
///
/// The same release reaches them on different days, so a policy is per store:
/// forcing Android must not lock out an iPhone whose store has nothing yet.
enum AppPlatform {
  android('android', 'Android', 'Google Play'),
  ios('ios', 'iOS', 'App Store');

  const AppPlatform(this.wire, this.displayName, this.storeName);

  /// What `GET /app/update` and `PUT /admin/app-versions/:platform` take.
  final String wire;

  /// The operating system's own name. A proper noun, so never translated.
  final String displayName;

  /// The store's own name. A proper noun, so never translated (§2.4).
  final String storeName;

  /// The platform this build is running on.
  static AppPlatform get current =>
      defaultTargetPlatform == TargetPlatform.iOS ? ios : android;

  /// The production listing an update is installed from.
  ///
  /// Always the **production** listing, whatever flavor this is: there is one
  /// app in each store, and both are https so the `/links` channel — which
  /// refuses every other scheme — opens them. The store app claims these URLs
  /// on both platforms, so the user lands on the listing, not a web page.
  Uri get storeUrl => switch (this) {
    android => Uri.parse(
      'https://play.google.com/store/apps/details?id=com.jobbridge.app',
    ),
    ios => Uri.parse('https://apps.apple.com/app/id6839993476'),
  };
}

/// What this build should do about being out of date.
enum AppUpdateKind {
  /// Current, or nobody has said otherwise. Also the answer to every failure:
  /// a check that could not be made must never stop anybody using the app.
  none,

  /// A newer version is in the store. Offered once per version; the user may
  /// carry on.
  optional,

  /// This version is below the minimum. Nothing else is reachable until the
  /// app is updated.
  required;

  static AppUpdateKind fromWire(Object? value) => switch (value) {
    'optional' => optional,
    'required' => required,
    // Including a value a later server adds: an answer this build cannot
    // read is not a reason to block it.
    _ => none,
  };
}

/// `GET /app/update`'s answer.
@immutable
class AppUpdateCheck {
  const AppUpdateCheck({
    required this.kind,
    this.latestVersion,
    this.minimumVersion,
  });

  factory AppUpdateCheck.fromJson(Map<String, dynamic> json) => AppUpdateCheck(
    kind: AppUpdateKind.fromWire(json['update']),
    latestVersion: json['latestVersion'] as String?,
    minimumVersion: json['minimumVersion'] as String?,
  );

  static const none = AppUpdateCheck(kind: AppUpdateKind.none);

  final AppUpdateKind kind;
  final String? latestVersion;
  final String? minimumVersion;

  @override
  bool operator ==(Object other) =>
      other is AppUpdateCheck &&
      other.kind == kind &&
      other.latestVersion == latestVersion &&
      other.minimumVersion == minimumVersion;

  @override
  int get hashCode => Object.hash(kind, latestVersion, minimumVersion);
}

/// One store's policy, as the administrator screen reads and writes it.
@immutable
class AppVersionPolicy {
  const AppVersionPolicy({this.latestVersion, this.minimumVersion});

  factory AppVersionPolicy.fromJson(Map<String, dynamic> json) =>
      AppVersionPolicy(
        latestVersion: json['latestVersion'] as String?,
        minimumVersion: json['minimumVersion'] as String?,
      );

  /// The newest version live in the store; every older build is offered it.
  final String? latestVersion;

  /// Every build below this must update before it can be used.
  final String? minimumVersion;
}

/// `GET /admin/app-versions`: both stores at once.
@immutable
class AppVersionPolicies {
  const AppVersionPolicies({required this.android, required this.ios});

  factory AppVersionPolicies.fromJson(Map<String, dynamic> json) =>
      AppVersionPolicies(
        android: AppVersionPolicy.fromJson(
          (json['android'] as Map<String, dynamic>?) ?? const {},
        ),
        ios: AppVersionPolicy.fromJson(
          (json['ios'] as Map<String, dynamic>?) ?? const {},
        ),
      );

  final AppVersionPolicy android;
  final AppVersionPolicy ios;

  AppVersionPolicy of(AppPlatform platform) => switch (platform) {
    AppPlatform.android => android,
    AppPlatform.ios => ios,
  };
}

/// `1.38.0` and nothing else: what the server's `rankOf` accepts.
final appVersionPattern = RegExp(r'^\d{1,3}\.\d{1,3}\.\d{1,3}$');

/// The version **name** out of what the native side reports.
///
/// The `/push` channel's `appVersion` answers `1.38.0 (51)` — name and build
/// number — for the device registration. The update check compares names,
/// because the build number differs between the two stores for one release
/// (builds 48 and 49 were iOS-only re-uploads of 1.36.0). Null when there is
/// nothing usable, which the caller treats as "do not check".
String? versionNameOf(String? reported) {
  if (reported == null) return null;

  final name = reported.split(' ').first.trim();

  return appVersionPattern.hasMatch(name) ? name : null;
}

/// `a` compared with `b`, both `1.38.0`-shaped: negative when `a` is older.
///
/// Numeric per component, never as text: as strings, "1.9.0" sorts after
/// "1.10.0". Only the administrator screen compares — the verdict a user gets
/// is the server's.
int compareAppVersions(String a, String b) {
  final left = a.split('.').map(int.parse).toList();
  final right = b.split('.').map(int.parse).toList();

  for (var i = 0; i < 3; i++) {
    final difference = left[i] - right[i];
    if (difference != 0) return difference;
  }

  return 0;
}
