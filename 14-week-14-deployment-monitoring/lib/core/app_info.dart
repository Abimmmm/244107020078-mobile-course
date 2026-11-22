class AppInfo {
  const AppInfo._();

  /// Dapat dioverride saat build:
  /// `flutter build appbundle --dart-define=APP_VERSION=1.3.0+15`
  static const version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.2.0+14',
  );

  static const channel = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static bool get isBeta => channel == 'beta';
}
