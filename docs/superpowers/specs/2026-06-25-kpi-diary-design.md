# KPI-Дневник — Дизайн-спек

**Linear:** SPO-78  
**Дата:** 2026-06-25  
**Статус:** Approved

---

## Контекст

Большинство детей тренируются годами и не умеют ответить «что конкретно я улучшил за месяц». KPI-Дневник решает это: ребёнок выбирает один навык, после каждой тренировки вводит одно число, через месяц видит график роста. Родитель — партнёр, а не аудитор: устанавливает цель и награду, видит прогресс, оставляет комментарии.

Стрик KPI — изолированная механика, не влияет на PRO-рейтинг.

---

## Архитектурное решение

**Подход В:** модели в отдельном `lib/models/kpi_models.dart`, данные хранятся в `SafeDashboardData` (как `AttentionConfig` / `AttentionEntry`), логика в `SafeProvider`. Все паттерны знакомы для CTO.

**График:** библиотека `fl_chart` (добавить в `pubspec.yaml`).

**KPI-шаг:** появляется ПОСЛЕ подтверждения вклада «Спорт Тренировка» (не блокирует отправку).

---

## 1. Модель данных

**Файл:** `lib/models/kpi_models.dart`

```dart
enum KpiGoalStatus { active, archived }
enum KpiGoalChangeStatus { pending, accepted, rejected }

class KpiSkillTemplate {
  final String name;
  final String unit;
  final bool isDescending;
}

class KpiSkill {
  String id;
  String name;
  String unit;
  bool isDescending;
  bool isCustom;
  DateTime createdAt;
}

class KpiGoal {
  String id;
  String skillId;
  double targetValue;
  int streakLength;     // 2–10, дефолт 3
  int streakRewardNc;
  KpiGoalStatus status; // active | archived
  DateTime createdAt;
}

class KpiEntry {
  String id;
  String skillId;
  String? contributionId;
  double value;
  bool achievedGoal;
  String? parentComment;
  DateTime createdAt;
}

class KpiStreak {
  String skillId;
  int currentCount;
  DateTime lastUpdatedAt;
}

class KpiGoalChangeRequest {
  String id;
  String skillId;
  String proposedBy;       // 'athlete' | 'regulator'
  double oldTargetValue;
  double newTargetValue;
  KpiGoalChangeStatus status;
  DateTime createdAt;
}
```

**Поля в `SafeDashboardData`:**

```dart
final List<KpiSkill> kpiSkills;
final List<KpiGoal> kpiGoals;
final List<KpiEntry> kpiEntries;
final List<KpiStreak> kpiStreaks;
final List<KpiGoalChangeRequest> kpiGoalChangeRequests;
final Map<String, int> kpiSkipCounters;        // skillId → счётчик пропусков
final List<String> kpiStreakRewardNotifiedKeys; // ключ: '${skillId}_${completedAtIso}', защита от дублей пушей
```

Все классы: `toJson()`, `fromJson()`, добавляются в `copyWith` / `toJson` / `fromJson` `SafeDashboardData`.

---

## 2. Предустановленные навыки

**Файл:** `lib/data/kpi_preset_skills.dart`

Статический класс `KpiPresetSkills` с методом:

```dart
static List<KpiSkillTemplate> forSport(String? sportId)
```

| sportId | Навыки |
|---|---|
| football | Точные передачи (шт.), Удары в цель (шт.), Отборы/перехваты (шт.), Голы+ассисты (шт.), Пройденное расстояние (км) |
| boxing | Точные удары (шт.), Блоки/защита (шт.), Серии без промаха (шт.), Время работы на мешке (мин.), Раунды без пропуска (шт.) |
| tennis | Точные подачи (шт.), Эйсы (шт.), Виннеры (шт.), Выигранные розыгрыши (%), Двойные ошибки (шт., isDescending) |
| hockey | Точные передачи (шт.), Броски в створ (шт.), Голы (шт.), Голевые передачи (шт.), Отборы шайбы (шт.) |
| swimming | Время на дистанции (сек., isDescending), Длина гребка (м), Гребков на бассейн (шт., isDescending), Время поворота (сек., isDescending), Дистанция за тренировку (м) |
| other / null | Пустой список → только ручной ввод |

---

## 3. Настройка упражнения (родитель)

**Файл:** `lib/screens/kpi_setup_sheet.dart`

Bottom sheet, 2 шага. Открывается кнопкой «Настроить» на карточке `_KpiCardInactive` в ExercisesTab (только для родителя).

**Шаг 1 — Выбор навыка:**
- Список `KpiPresetSkills.forSport(profile.sportId)` с чекбоксами
- Кнопка `+ Свой навык`: поле «Название» + поле «Единица» + toggle «Меньше = лучше»
- Максимум 2 навыка (если выбрано 2 — «Добавить ещё» недоступна)
- CTA «Далее»

**Шаг 2 — Цель и награда** (для каждого выбранного навыка):
- Компаньон-строка Нила/Нилли: объясняет смысл цели
- `TextFormField` «Цель: ___ [единица]» (числовой)
- Stepper «Тренировок подряд для награды» (2–10, дефолт 3)
- `TextFormField` «Награда: ___ NC»
- CTA «Активировать» → `SafeProvider.activateKpiDiary(...)`

После сохранения: `KpiSkill` + `KpiGoal(status: active)` → пуш атлету.

---

## 4. Карточка в ExercisesTab

**Изменения в `lib/screens/exercises_tab.dart`:**

Добавить `_KpiDiaryCard` после `_DetectorCard`. Три состояния:

**Inactive** (нет активных `kpiSkills`):
- Родитель: кнопка «Настроить», компаньон объясняет ценность
- Атлет: компаньон: «Жди — как только родитель настроит KPI-Дневник, ты начнёшь видеть свой прогресс»

**Athlete** (есть активные `kpiSkills`):
- Стрик-бейдж `🔥 N из K`
- Компаньон-строка с мотивирующей фразой
- Мини-превью последних 2 записей (дата + значение + ✓/✗)
- Тап → `KpiDiaryScreen`

**Regulator** (есть активные `kpiSkills`):
- Текущий стрик атлета
- Последняя запись: дата + значение
- Тап → `KpiDiaryParentScreen`

---

## 5. KPI-шаг после вклада

**Изменения в `lib/screens/athlete_sport_contribution_sheet.dart`:**

KPI-шаг показывается только для вкладов категории `categoryId == 'sport'` (тренировки и соревнования). Для sleep/food и других категорий — не показывается.

После успешного `safe.markScheduleSlotPhotoUploaded(...)` — вместо прямого `nav.pop()`:

```
if (activeKpiGoals.isNotEmpty):
  показать KpiEntrySheet (await)
nav.pop()
onContributionConfirmed?.call()
```

**Файл:** `lib/screens/kpi_entry_sheet.dart`

Bottom sheet (можно смахнуть — не блокирует):

- Компаньон-строка Нила/Нилли с аватаркой:
  «Отличная тренировка, [Имя]! Ты и [имя родителя] — одна команда. Хорошая команда работает только на честности. Вводи реальные цифры — только так ты увидишь настоящий прогресс. Твоя цель: [X] [единица]. Сколько сегодня?»
- Для каждого навыка (1–2 блока): название + `TextFormField` числовой
- CTA «Сохранить» → `SafeProvider.saveKpiEntry(...)`
- TextButton «Пропустить» → `SafeProvider.skipKpiEntry(skillId)`

**Логика `saveKpiEntry` в SafeProvider:**
```
achievedGoal = isDescending ? value <= targetValue : value >= targetValue

if achievedGoal:
  streak.currentCount++
  if streak.currentCount == goal.streakLength:
    balanceNc += goal.streakRewardNc
    streak.currentCount = 0
    kpiStreakRewardNotifiedKeys += key  → push KpiStreakReward
else:
  streak.currentCount = 0

kpiSkipCounters[skillId] = 0
создать KpiEntry, сохранить
```

**Логика `skipKpiEntry`:**
```
kpiSkipCounters[skillId]++
if kpiSkipCounters[skillId] >= 3:
  → push KpiMarginCall
  kpiSkipCounters[skillId] = 0
сохранить
```

При завершении стрика — экран-поздравление (аналог confetti overlay из `showContributionSuccessCelebration`):
«🔥 [K] подряд! +[N] NC начислено!»

---

## 6. Экран KPI-Дневника (атлет)

**Файл:** `lib/screens/kpi_diary_screen.dart`

Fullscreen, открывается из `_KpiCardAthlete`.

**Структура:**

```
AppBar: «KPI-Дневник»
[если 2 навыка → TabBar]
─────────────────────────────
Компаньон-строка (аватарка + текст по стрику)
Индикатор стрика: 🔥 2 из 3 к награде
Цель: «15 передач»
─────────────────────────────
[Баннер смены цели если есть pending KpiGoalChangeRequest от родителя]
─────────────────────────────
LineChart (fl_chart):
  - Ось X: даты, Ось Y: значение
  - Пунктир = линия цели
  - Точка зелёная = достигнута, серая = нет
  - Вертикальная пунктирная линия при смене цели
  - Тап → попап (дата + значение + статус + комментарий родителя)
SegmentedButton: 7д · 1м · 3м · 6м · 1г (дефолт 1м)
─────────────────────────────
«Последние записи» (5 штук):
  тайл: дата + значение + ✓/✗ + комментарий если есть
─────────────────────────────
Кнопка «Предложить изменить цель» → KpiGoalChangeSheet
```

**Баннер pending goal change** (если инициировал родитель):
- Компаньон-строка: «[Имя родителя] предлагает повысить цель: 15 → 18. Принять?»
- Кнопки: «Принять» / «Отклонить»

---

## 7. Экран KPI-Дневника (родитель)

**Файл:** `lib/screens/kpi_diary_parent_screen.dart`

Открывается тапом на карточку в `parent_dashboard_page.dart` или из `KpiDiaryParentScreen`.

Тот же `LineChart` + переключатели периода, плюс родительские действия:

- Тап на точку → попап с `TextField` «Комментарий» + «Сохранить» → обновляет `KpiEntry.parentComment`
- Кнопка «Изменить цель / награду» → `KpiGoalChangeSheet`
- Баннер pending goal change если инициировал атлет

**Секция в `parent_dashboard_page.dart`:**
- `_KpiDashboardSection` — GlassCard с именем навыка, стриком, последней записью
- Показывается только если `kpiSkills.isNotEmpty`
- Тап → `KpiDiaryParentScreen`

---

## 8. Смена цели

**Файл:** `lib/screens/kpi_goal_change_sheet.dart`

Bottom sheet, открывается с обеих сторон:

- Текущая цель: «Сейчас: 15 передач»
- `TextFormField` «Новая цель: ___ [единица]»
- CTA «Предложить» → `SafeProvider.proposeKpiGoalChange(...)`
  - Создаёт `KpiGoalChangeRequest(status: pending)`
  - Пуш другому участнику

**При принятии (`acceptKpiGoalChange`):**
- Старый `KpiGoal.status = archived`
- Новый `KpiGoal(status: active, targetValue: newValue)`
- `KpiStreak.currentCount = 0`
- `KpiGoalChangeRequest.status = accepted`
- Пуш обоим: «Цель обновлена: [Y]. Стрик обнулён, начинаем заново!»

---

## 9. Push-уведомления

**Новые файлы в `lib/notifications/`:**

| Файл | ID | ID (test) | Получатель | Триггер |
|---|---|---|---|---|
| `kpi_activated_scheduler.dart` | 20015 | 9983 | Атлет | Родитель активировал |
| `kpi_streak_reward_scheduler.dart` | 20016 | 9982 | Атлет | Стрик завершён |
| `kpi_margin_call_scheduler.dart` | 20017 | 9981 | Атлет | 3 пропуска подряд |
| `kpi_goal_change_proposal_scheduler.dart` | 20018 | 9980 | Другой участник | Предложена смена цели |
| `kpi_goal_accepted_scheduler.dart` | 20019 | 9979 | Оба | Цель принята |
| `kpi_parent_comment_scheduler.dart` | 20020 | 9978 | Атлет | Родитель прокомментировал |

Все schedulers — только `showNow()` (немедленные, триггер — явное действие).

Тексты через `CompanionNotificationCopy` с параметрами `companionId`, именами и значениями.

**Обновить `notification_ids.dart`:** добавить 6 новых классов.

---

## Новые файлы (итого)

| Файл | Тип |
|---|---|
| `lib/models/kpi_models.dart` | Новый |
| `lib/data/kpi_preset_skills.dart` | Новый |
| `lib/screens/kpi_setup_sheet.dart` | Новый |
| `lib/screens/kpi_entry_sheet.dart` | Новый |
| `lib/screens/kpi_diary_screen.dart` | Новый |
| `lib/screens/kpi_diary_parent_screen.dart` | Новый |
| `lib/screens/kpi_goal_change_sheet.dart` | Новый |
| `lib/notifications/kpi_activated_scheduler.dart` | Новый |
| `lib/notifications/kpi_streak_reward_scheduler.dart` | Новый |
| `lib/notifications/kpi_margin_call_scheduler.dart` | Новый |
| `lib/notifications/kpi_goal_change_proposal_scheduler.dart` | Новый |
| `lib/notifications/kpi_goal_accepted_scheduler.dart` | Новый |
| `lib/notifications/kpi_parent_comment_scheduler.dart` | Новый |

## Изменяемые файлы

| Файл | Изменение |
|---|---|
| `pubspec.yaml` | `+ fl_chart` |
| `lib/models/safe_dashboard_data.dart` | + 7 KPI-полей в класс, copyWith, toJson, fromJson |
| `lib/providers/safe_provider.dart` | + activateKpiDiary, saveKpiEntry, skipKpiEntry, proposeKpiGoalChange, acceptKpiGoalChange, addKpiParentComment |
| `lib/screens/exercises_tab.dart` | + _KpiDiaryCard |
| `lib/screens/athlete_sport_contribution_sheet.dart` | + KpiEntrySheet после сабмита |
| `lib/screens/parent_dashboard_page.dart` | + _KpiDashboardSection |
| `lib/notifications/notification_ids.dart` | + 6 новых классов |
