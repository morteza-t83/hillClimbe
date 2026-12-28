# Local setup

1. Install Flutter 3.47.7 with Dart 3.13.5, JDK 17, and the Android SDK and command-line tools. Use the Android SDK version selected by the Flutter Gradle plugin.
2. Run `flutter doctor -v` and complete the Android toolchain setup. Run `flutter doctor --android-licenses` if prompted.
3. Connect an Android device with debugging enabled or start an Android emulator. Check that it appears in `flutter devices`.
4. From the repository root, run `flutter pub get` and `flutter run`.

Run `flutter analyze` and `flutter test` before opening a pull request. Run `flutter build apk --release` for a local APK at `build/app/outputs/flutter-apk/app-release.apk`. The scaffold uses Android debug signing for installable development APKs.
