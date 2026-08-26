## 0.2.0

- Uses Android's system download manager for update APKs, so accepted downloads
  continue while the app is locked, backgrounded, or recreated.
- Restores matching system download tasks on the next app launch before
  retaining SHA-256 verification and the existing installer handoff.

## 0.1.2

- Compiles against Android API 36 in AGP 9 hosts so compatible transitive
  plugins pass AAR metadata validation during a complete APK build.

## 0.1.1

- Supports AGP 9 built-in Kotlin while retaining AGP 8 compatibility.
- Allows compatible `package_info_plus` 10.x releases for AGP 9 hosts.

## 0.1.0

- Extracts GitHub Release update checks, verified APK downloads, and Android
  package-installer handoff into a reusable Flutter plugin.
