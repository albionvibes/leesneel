# leesneel

Flutter-приложение Leesneel (Атлет / Регулятор).

## Архитектура (семья, сессия, sync)

Подробная документация для разработки и агентов: **[docs/FAMILY_SYNC.md](docs/FAMILY_SYNC.md)** — потоки, ключи SharedPreferences, dev/prod, карта файлов, контракт сервера.

## Запуск на macOS

### Установка зависимостей (Homebrew)

Если Homebrew ещё не установлен:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Установка всего необходимого для сборки и запуска:

```bash
# Flutter SDK
brew install --cask flutter

# Xcode (полная версия — из App Store, обязательна для iOS/macOS)
# Открой App Store → найди "Xcode" → Установить.
# После установки открой Xcode один раз и прими лицензию.

# Командные инструменты Xcode (если Xcode ещё не ставил — минимум для компиляции)
xcode-select --install

# CocoaPods (нужен для iOS и macOS сборки Flutter)
brew install cocoapods
```

Проверка окружения:

```bash
flutter doctor
# При необходимости: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

### Команды для запуска приложения

Из корня проекта выполните по порядку:

```bash
# 1. Проверить окружение (Flutter, Xcode, устройства)
flutter doctor

# 2. Установить зависимости Dart/Flutter
flutter pub get

# 3. Запуск на macOS (десктопное приложение)
flutter run -d macos
```

### Запуск на других платформах с Mac

**iOS (симулятор):**

```bash
# Установить поды для iOS (если ещё не ставили или обновляли зависимости)
cd ios && pod install && cd ..

# Запустить на симуляторе (выбрать устройство при запросе или указать явно)
flutter run -d ios
# или конкретный симулятор:
flutter run -d "iPhone 16"
```

**Только проверить сборку без запуска:**

```bash
flutter build macos    # сборка под macOS
flutter build ios      # сборка под iOS
```

### Если что-то пошло не так

- **`flutter doctor`** — показывает, чего не хватает (Xcode, лицензии, подключённые устройства).
- **Очистка и повторная установка подов (iOS):**  
  `cd ios && rm -rf Pods Podfile.lock && pod install && cd ..`
- **Очистка кэша Flutter:**  
  `flutter clean && flutter pub get`

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
