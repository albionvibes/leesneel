import 'package:flutter/foundation.dart';

/// Среда приложения: prod — один аккаунт на устройство; dev — несколько тестовых.
enum AppEnvironment {
  development,
  production,
}

class AppConfig {
  AppConfig._();

  static const _envDefine = String.fromEnvironment(
    'APP_ENV',
    defaultValue: '',
  );

  /// Prod: `flutter run --dart-define=APP_ENV=prod`
  /// Dev по умолчанию в debug-сборках.
  static AppEnvironment get environment {
    if (_envDefine == 'prod') return AppEnvironment.production;
    if (_envDefine == 'dev') return AppEnvironment.development;
    return kReleaseMode
        ? AppEnvironment.production
        : AppEnvironment.development;
  }

  static bool get isDev => environment == AppEnvironment.development;
  static bool get isProd => environment == AppEnvironment.production;
}
