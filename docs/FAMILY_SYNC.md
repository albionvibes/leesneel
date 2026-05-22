# Leesneel — семья, сессия, синхронизация

Документ для разработчиков и агентов: **как устроено сейчас в коде**, что обязательно соблюдать при правках и что ещё не сделано.

---

## 1. Продуктовая модель

| Сущность | Смысл |
|----------|--------|
| **Семья (`familyId`)** | Связка одного Атлета (ребёнок) и одного Регулятора (родитель). Общий сейф, расписание, контракты. |
| **Пользователь (`userId`)** | Локальный ID участника в семье. У Атлета и Регулятора **разные** `userId`. |
| **Профиль (`UserProfile`)** | Роль, имя, компаньон. **`familyId` и `userId` обязательны.** `lastInviteCode` — код для второй роли, **дублируется** в `FamilyRecord.storedInviteCode`; при входе подтягивается из семьи, если в профиле пусто. Показ: вкладка **Профиль** (`ключ: …`). |
| **Код приглашения** | Формат `ABCD-EFGH-JKLM`. **Без срока действия.** Одноразовый. Хранится в реестре как SHA-256, не plaintext. |

Связка **симметричная**:

- Регулятор может **создать семью** → выдать код Атлету **или** **ввести код**, если семью создал Атлет.
- Атлет — то же самое наоборот.

Ограничение v1: в семье максимум **один** Атлет и **один** Регулятор (`FamilyRecord.hasAthlete` / `hasRegulator`).

---

## 2. Запуск приложения (критично)

Единственная точка входа UI: `lib/main.dart` → `_AppRoot` → смотрит **только** корневой `UserProvider`.

```
Старт
  → UserProvider.load()
  → isOnboarded?
       ДА  → AuthenticatedShell (MainScreen + SafeProvider + FamilyProvider)
       НЕТ → RoleSelectionPage (онбординг с нуля)
```

### Когда `isOnboarded == true`

Все условия **одновременно** (`lib/providers/user_provider.dart`):

1. `onboarding_complete_v1 == true`
2. Профиль из `user_profile` (или восстановлен из `dev_accounts_v1`, затем записан в `user_profile`)
3. Валидные `userId` + `familyId`

### Завершение онбординга

`lib/screens/system_activated_page.dart`:

1. `UserProvider.completeOnboarding(profile, openScheduleTab: …)`
2. `Navigator.popUntil((route) => route.isFirst)` — снять стек онбординга
3. `_AppRoot` перестраивается и показывает `AuthenticatedShell`

**Нельзя** после онбординга создавать второй `UserProvider` или `pushAndRemoveUntil` на отдельное дерево с `MainScreen` — это ломало сессию (исправлено).

`AuthenticatedShell` (`lib/screens/authenticated_shell.dart`) — единственное место, где поднимаются `SafeProvider(familyId: …)`, `FamilyProvider`, `BottomNavProvider`. Профиль всегда из **корневого** `UserProvider`.

---

## 3. Онбординг (маршрут экранов)

| Шаг | Файл | Действие |
|-----|------|----------|
| 1 | `role_selection_page.dart` | `AppRole.athlete` / `regulator` |
| 2 | `companion_selection_page.dart` | имя + `companionId` |
| 3 | `account_linking_page.dart` | «Есть ключ» / «Создать семью и ключ» |
| 4 | `parent_key_page.dart` | показ кода или `redeemCode` |
| 5 | `sport_selection_page.dart` | спорт |
| 6 | `system_activated_page.dart` | `completeOnboarding` |

Связка: `OnboardingLinkService` → `FamilyRepository`.

- Создание семьи: `setupFamily` → `createFamilyWithAthleteInvite` или `createFamilyWithRegulatorInvite`
- Ввод кода: `redeemCode` → `redeemInvite` с `InviteTargetRole` (роль вводящего должна совпадать с `targetRole` в приглашении)

---

## 4. Данные семьи и сейфа

### Реестр семей (локально на устройстве)

`FamilyRepository` → `SharedPreferences` ключ `families_registry_v1`:

```json
{
  "families": { "family_<id>": { ... FamilyRecord } },
  "invitesByHash": { "<sha256>": { ... FamilyInviteRecord, "targetRole": "athlete"|"regulator" } }
}
```

`FamilyRecord`: `regulatorUserId`, `athleteUserId`, имена, `createdBy` (кто создал семью).

**Важно для прода:** реестр **не синхронизируется между телефонами**. Код, созданный на телефоне A, на телефоне B **не найдётся**, пока не подключён сервер (§8).

### Сейф (общий для семьи)

`SafeRepository(familyId: profile.familyId)`:

| Ключ prefs | Содержимое |
|------------|------------|
| `safe_dashboard_<familyId>` | `SafeDashboardData` JSON |
| `safe_deposit_categories_<familyId>` | категории вкладов |

Старые ключи `safe_dashboard` / `safe_deposit_categories` мигрируют в family-scoped при первом `load` с `familyId`.

`SafeProvider` — единственный мутатор UI для баланса, расписания, контрактов, фото вкладов.

---

## 5. Dev vs Production

Конфиг: `lib/config/app_environment.dart`

| Сборка | Условие |
|--------|---------|
| **development** | `flutter run` (debug), или `--dart-define=APP_ENV=dev` |
| **production** | `flutter run --dart-define=APP_ENV=prod`, или release без `APP_ENV` |

### Профиль и сессия (dev и prod)

| Что | Где |
|-----|-----|
| **Текущий аккаунт (всегда)** | `user_profile` — один JSON, источник для входа при старте и после «Выйти» |
| Флаг сессии | `onboarding_complete_v1` |
| Вкладка после онбординга регулятора | `initial_nav_index_v1` (опционально `1`) |

### Только development

| Что | Где |
|-----|-----|
| Список тест-аккаунтов | `dev_accounts_v1` |
| Активный для переключения | `dev_active_account_id_v1` |
| UI | Профиль → **«Dev: сменить аккаунт»** |

При завершении онбординга и смене dev-аккаунта профиль **дублируется** в `user_profile`. Смена `APP_ENV` dev↔prod не обнуляет сессию: при пустом `user_profile` делается восстановление из `dev_accounts_v1`.

**Сценарий теста двух ролей на одном Mac:**

1. Онбординг Регулятор → создать ключ → завершить.
2. Dev-меню → «Новый онбординг».
3. Онбординг Атлет → ввести тот же ключ → завершить.
4. Dev-меню → переключиться между аккаунтами без повторного онбординга.

«Выйти» не удаляет `user_profile`: `load()` сразу восстанавливает тот же аккаунт. Второй тест-аккаунт — только dev-меню в Профиле.

---

## 6. Ключи SharedPreferences (справочник)

| Ключ | Назначение |
|------|------------|
| `onboarding_complete_v1` | Сессия: онбординг пройден |
| `initial_nav_index_v1` | Стартовая вкладка (0/1) |
| `user_profile` | Prod-профиль |
| `dev_accounts_v1` | Dev: все тест-профили |
| `dev_active_account_id_v1` | Dev: активный `userId` |
| `families_registry_v1` | Семьи + хэши приглашений |
| `safe_dashboard_<familyId>` | Данные сейфа |
| `safe_deposit_categories_<familyId>` | Категории вкладов |
| `device_user_id_v1` | Legacy fallback для пустого `userId` |

---

## 7. Карта файлов (куда лезть)

```
lib/
  main.dart                    # _AppRoot, ветка онбординг / main
  config/app_environment.dart
  models/user_profile.dart
  models/family_models.dart    # FamilyRecord, InviteTargetRole, ошибки redeem
  providers/user_provider.dart # СЕССИЯ — главный источник правды для «залогинен ли»
  providers/safe_provider.dart
  providers/family_provider.dart
  repositories/session_repository.dart
  repositories/user_repository.dart
  repositories/dev_account_repository.dart
  repositories/family_repository.dart
  repositories/safe_repository.dart
  services/onboarding_link_service.dart
  services/invite_code_service.dart
  services/sync/remote_sync_client.dart      # интерфейс API
  services/sync/family_sync_coordinator.dart # local + pull/push (заглушка)
  screens/authenticated_shell.dart
  screens/account_linking_page.dart
  screens/parent_key_page.dart
  widgets/dev_tools_sheet.dart
test/family_repository_test.dart
```

---

## 8. Сервер (задумано, **не подключено**)

Целевая схема: **локально сначала**, затем дублирование на сервер.

| Слой | Статус |
|------|--------|
| `RemoteSyncClient` | Интерфейс + `NoopRemoteSyncClient` (пустая реализация) |
| `FamilySyncCoordinator` | `load`/`save` сейфа: local + опциональный pull/push |
| `UserProvider.completeOnboarding` | Вызывает `pushUserProfile` в noop |

### Что реализовать для прод-сервера

1. **Класс** `HttpRemoteSyncClient implements RemoteSyncClient` (или Firebase — отдельный адаптер).
2. **Подмена в одном месте** (например фабрика в `main.dart` / DI), не в UI.
3. **Эндпоинты (минимум):**

```
POST   /v1/families                    # создатель семьи
POST   /v1/invites/redeem               # body: { code, role, displayName }
GET    /v1/families/{id}/dashboard      # SafeDashboardData
PUT    /v1/families/{id}/dashboard      # + version / etag
POST   /v1/families/{id}/contributions/{id}/photo  # multipart
GET/PUT /v1/users/me/profile
```

4. **Заменить** `FamilyRepository` на сетевой для `createFamily` / `redeemInvite` в prod — иначе коды не работают между устройствами.
5. **Auth:** JWT после регистрации; `userId` с сервера, не `_newId('user')` на клиенте.

Пока сервера нет — cross-device pairing **не работает**; работает только QA на **одном** устройстве (dev-аккаунты + локальный реестр).

---

## 9. Инварианты (не ломать)

1. Один корневой `UserProvider` на всё приложение.
2. `isOnboarded` требует `familyId` — без связки нельзя в `MainScreen`.
3. `SafeProvider` всегда с `familyId` из активного профиля.
4. Код приглашения: проверка роли через `invite.targetRole` vs `redeemerRole`.
5. Не добавлять второй стек с отдельным провайдером после онбординга.

---

## 10. Чеклист ручной проверки

- [ ] Prod: онбординг → kill app → снова открыть → **MainScreen**, не роль.
- [ ] Dev: два аккаунта, переключение в dev-меню, данные сейфа по `familyId` совпадают у пары.
- [ ] Регулятор создал код → Атлет ввёл → семья полная в `families_registry_v1`, сейф по `familyId` общий.
- [ ] Атлет создал код → Регулятор ввёл — симметричный сценарий.
- [ ] Неверный код / код другой роли — сообщение об ошибке, не переход дальше.
- [ ] «Выйти» → снова **MainScreen** (тот же аккаунт, без выбора). Dev: смена — только dev-меню в Профиле.

---

## 11. Тесты

```bash
flutter test test/family_repository_test.dart
```

Покрывают локальный `FamilyRepository` (создание, redeem, wrong role, повторное использование кода).

---

## 12. Частые ошибки при разработке

| Симптом | Причина |
|---------|---------|
| Каждый запуск — онбординг | Нет `onboarding_complete_v1` или невалидный профиль (нет `familyId`) |
| «Новый» регулятор видит старую семью | **Баг (исправлен):** один `userId` на всех через `getOrCreateDeviceUserId` → `ValueKey` не менялся, провайдеры не пересоздавались. Сейчас: уникальный `userId` на онбординг, `ValueKey(userId_familyId)` |
| В dev списке два «ee» | Разные аккаунты с одним именем — смотреть суффикс `user`/`family` в dev-меню |
| Атлет не находит ключ родителя | Разные устройства, локальный `families_registry_v1` |
| После онбординга чёрный экран | Второй `UserProvider` в `pushAndRemoveUntil` (не использовать) |

---

*Последняя синхронизация документа с кодом: семья v1, симметричные ключи, сессия через `SessionRepository`, dev-аккаунты, сервер — заглушка.*
