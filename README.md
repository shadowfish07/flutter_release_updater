# flutter_release_updater

Reusable Android self-update plumbing for Flutter applications distributed as
APK files on GitHub Releases. The package is UI-independent and provides:

- semantic-version checks against `releases/latest`, with a configurable cache;
- APK selection plus a required SHA-256 from GitHub's asset digest or
  `checksums.txt`;
- Android system-managed download that continues through locking, backgrounding,
  and Flutter process recreation;
- package name, version code, and signing-certificate checks on Android;
- handoff to Android's system package installer and explicit handling of the
  per-app "install unknown apps" setting.

## Android permission boundary

The plugin manifest declares `android.permission.REQUEST_INSTALL_PACKAGES`.
Android requires this special access when an ordinary app asks to install an
APK that it downloaded. Switching from `ACTION_VIEW` to `PackageInstaller`
does not remove that requirement. The plugin does not request the privileged
`INSTALL_PACKAGES` permission and cannot install silently.

If an application must avoid this permission, use a trusted-store update API
instead; that changes the workflow because the store owns download and install.
The evaluated alternatives and primary Android/Xiaomi references are recorded
in [`docs/android_install_permission.md`](docs/android_install_permission.md).

## Use as a dependency

```yaml
dependencies:
  flutter_release_updater:
    path: ../flutter_release_updater
```

After the standalone repository is available remotely, applications can pin a
tag or commit directly:

```yaml
dependencies:
  flutter_release_updater:
    git:
      url: https://github.com/shadowfish07/flutter_release_updater.git
      ref: v0.2.0
```

Version `0.2.0` supports both the Kotlin Gradle Plugin used by Flutter 3.35 /
AGP 8 hosts and built-in Kotlin used by Flutter 3.47 / AGP 9 hosts. Existing
AGP 9 applications with an older lockfile should resolve
`package_info_plus` 10.2.1 or newer; pinning `package_info_plus: ^10.2.1` in
the host is sufficient when the old transitive version remains locked.

Create and start the controller once near application startup:

```dart
final updates = await UpdateController.production(
  repository: 'shadowfish07/NextPlay',
  userAgent: 'NextPlay-update-check',
  cacheKeyPrefix: 'nextplay.update',
  // Optional for repositories containing more than one APK:
  apkAssetMatcher: (name) => name.endsWith('-android.apk'),
);
await updates.start();
```

Expose the controller to application code as the `ReleaseUpdater` interface so
tests can inject a lightweight fake without constructing platform services.
Observe it as a `Listenable`. Show
`availableUpdate`, `status`, `downloadProgress`, and `errorMessage` in the host
application's own UI. Call `checkNow()` for an explicit check and
`downloadAndInstall()` after user confirmation. If status becomes
`permissionRequired`, Android has opened the app-specific system setting; call
`downloadAndInstall()` again after the user returns.

On Android, an accepted update is handed to the operating system's download
manager. It continues while the app is locked, backgrounded, or recreated; on
the next app launch the controller reconnects to that task before verifying its
SHA-256 and opening the installer.

For controller-level tests, construct `UpdateController` directly and inject a
`ReleaseService`, `ApkInstaller`, `ApkDownloader`, preferences, and a fake
clock. For host application tests, implement `ReleaseUpdater` with a fake.

To exercise the real GitHub boundary without downloading an APK:

```bash
dart run tool/live_github_smoke.dart shadowfish07/gamebox 0.0.0
```

This repository currently has no license file, so the package intentionally
uses `publish_to: none` and is not ready for pub.dev publication.
