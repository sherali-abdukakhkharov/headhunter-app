# Required and optional updates

Owner direction, 2026-12-21: when a release comes out it is either **optional** —
users are told and may carry on with the version they have — or **required** —
every user on an older version is stopped at launch until they update. This is how
that works, and what a developer does when cutting a release.

## The two kinds

| | What the user sees | When to use it |
|---|---|---|
| **Optional** | A bar under the app: "A new version is available", with **Update** and **Later**. "Later" hides it until the *next* version. | Almost always. New features, fixes, copy changes. |
| **Required** | The app is replaced by one screen: "Update JobBridge to continue", with one button that opens the store. No way past it. | Only when an old build would **break or do harm**: an API contract it depends on is gone, a security or data-protection fix, a legal requirement. |

Prefer keeping the backend compatible with old builds over forcing an update. A
required update locks out everyone who cannot update right now — no space on the
phone, a slow connection, an old OS the new build does not support. It is the last
resort, not the release process.

## ⚠️ Only builds from 1.38.0 obey it

The check lives in the app. **1.37.0 and every earlier build have no idea it
exists**, so they never show the bar or the block, whatever the policy says. A
required update can therefore only stop users who are already on 1.38.0 or later.
Before relying on a required update to protect the server, check how many users are
still on older builds — `sessions.app_version` and `device_tokens.app_version` on
the backend record what each phone reported.

## How it works

```
 app launch / back to foreground
        │
        ▼
 GET /app/update?platform=android&version=1.38.0      (public, no token)
        │
        ▼
 server compares with the administrator's policy for that store:
   version < minimum            → "required"
   minimum ≤ version < latest   → "optional"
   otherwise / nothing set      → "none"
```

- **The policy is two version numbers per store**: the *latest* version the store
  has published, and the *required minimum*. Android and iOS are separate, because
  Google and Apple approve the same release on different days.
- **Versions are compared by name** (`1.38.0`), numerically per component, never by
  build number: one release has different build numbers in the two stores (builds
  48 and 49 were iOS-only re-uploads of 1.36.0).
- **The answer is the server's.** The app sends its own version and does what it is
  told; the comparison lives in one place (`verdictFor` in the backend).
- **It never blocks on a failure.** Offline, a timeout, a server error, a build
  that cannot read its own version — all mean "carry on". The one exception: a
  build already told `required` stays blocked through a failed re-check, or going
  into airplane mode would be a way round it.
- **When it asks:** at launch, and when the app returns to the foreground — every
  time while blocked (so lifting a minimum takes effect on the next return), at
  most every 30 minutes otherwise.
- **It is above the Navigator.** `AppUpdateGate` sits in `MaterialApp.router`'s
  `builder`, so a required update stops every route: signed in or out, any role,
  any deep link or notification tap.
- **Signed-out phones are covered too.** `GET /app/update` is `@Public` — the
  sign-in flow is the part of an old build most likely to have broken.

## Cutting a release

The usual steps (bump `pubspec.yaml`, CHANGELOG entry, tag — see the README's
"Cutting a release"), then the stores. **The update policy is the last step, and it
is per store:**

1. **Wait until the store has published the version.**
   - Google Play: *Publishing overview* shows no "Changes in review", or the
     listing on a phone offers the update. Managed publishing is **off** since
     2026-12-21, so an approved release goes live on its own.
   - App Store: the version is **Ready for Distribution** in App Store Connect.

   Never earlier. App Review can take two days; a user sent to update to a version
   the store does not have yet finds no Update button — and if it was required,
   they are locked out with no way forward.

2. **Open the app as an administrator → Users tab → App versions.**

3. **For that store, set "Latest version in the store"** to the new version.
   Everyone older now gets the optional bar.

4. **Only if this release must be forced, also set "Required minimum"** to the new
   version (or to the oldest version that still works). The screen asks for
   confirmation in words before it sends it.

5. **Repeat for the other store** when it publishes.

Every change is written to the audit log (`platform.app_versions_changed`, with the
store and both values before and after).

### Undoing a required update

Clear **Required minimum** on the same screen and save. Blocked phones pick it up
the next time they return to the foreground.

If the administrator's own phone is locked out by the minimum, and no other
administrator can reach the screen, delete the setting on the server — absent
means "no opinion":

```powershell
docker exec headhunter-postgres psql -U headhunter -d headhunter -c "DELETE FROM platform_settings WHERE key = 'app_update.android.minimum'"
```

(`app_update.ios.minimum` for iOS; `…latest` for the optional one.)

## Where the code is

| | |
|---|---|
| Public check | `headhunter-backend/src/modules/app-updates/` — `AppUpdatesController` (`GET /app/update`), `AppUpdateService` (`verdictFor`, storage) |
| Administrator API | `headhunter-backend/src/modules/admin/app-versions-admin.controller.ts` — `GET /admin/app-versions`, `PUT /admin/app-versions/:platform` |
| Storage | `platform_settings`, keys `app_update.<android\|ios>.<latest\|minimum>`, each a version **rank** (`1.38.0` → `1_038_000`, `rankOf` in `releases/`) |
| App: wire and state | `lib/src/features/app_update/data/app_update_repository.dart` — `AppUpdateStatus` (the check, the fail-open rule, the re-check interval), `DismissedUpdate` ("later", per version, in shared preferences) |
| App: screens | `lib/src/features/app_update/presentation/app_update_gate.dart` — `AppUpdateGate`, `RequiredUpdateScreen`, `OptionalUpdateBar`; mounted in `lib/src/app.dart` |
| App: administrator | `lib/src/features/admin/presentation/admin_app_versions_screen.dart`, route `Routes.adminAppVersions` |
| Store links | `AppPlatform.storeUrl` — the production listings, opened through the `/links` channel (https only, so no plugin) |
| Tests | `test/features/app_update/app_update_test.dart`; backend `app-update.service.spec.ts`, `app-update.int.spec.ts` |

## Why not the stores' own mechanisms

- **Play's in-app updates API** is Android-only and every Flutter wrapper for it
  applies the Kotlin Gradle Plugin — the list this app keeps from growing (see
  CLAUDE.md, "The native code is three MethodChannels"). It also cannot express
  "required" by itself: Play only reports that an update exists, and the app still
  has to decide whether to block.
- **The App Store has nothing equivalent.**
- **Reading the store's latest version from the client** (iTunes lookup, scraping
  Play) would announce a version the moment it is live in *one country* or one
  rollout percentage, and still could not say which releases are required.

So the policy is a decision a person makes, after the store has published, and the
server is where it is written down.
