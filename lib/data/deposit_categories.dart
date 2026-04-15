import 'package:flutter/material.dart';

/// Одна подкатегория вклада: название и награда в Монетах Нила.
class DepositSubcategory {
  const DepositSubcategory({
    required this.id,
    required this.title,
    this.costMH = 0,
    this.active = true,
  });

  final String id;
  final String title;
  final int costMH;
  final bool active;

  DepositSubcategory copyWith({
    String? id,
    String? title,
    int? costMH,
    bool? active,
  }) {
    return DepositSubcategory(
      id: id ?? this.id,
      title: title ?? this.title,
      costMH: costMH ?? this.costMH,
      active: active ?? this.active,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'costMH': costMH,
        'active': active,
      };

  static DepositSubcategory fromJson(Map<String, dynamic> json) {
    return DepositSubcategory(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      costMH: json['costMH'] as int? ?? 0,
      active: json['active'] as bool? ?? true,
    );
  }
}

/// Категория вкладов (Спорт, Поведение Чемпиона, Спортивный IQ и т.д.).
class DepositCategory {
  const DepositCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.subcategories,
  });

  final String id;
  final String title;
  final IconData icon;
  final List<DepositSubcategory> subcategories;

  DepositCategory copyWith({
    String? id,
    String? title,
    IconData? icon,
    List<DepositSubcategory>? subcategories,
  }) {
    return DepositCategory(
      id: id ?? this.id,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      subcategories: subcategories ?? this.subcategories,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'iconCodePoint': icon.codePoint,
        'iconFontFamily': icon.fontFamily,
        'subcategories': subcategories.map((s) => s.toJson()).toList(),
      };

  static DepositCategory fromJson(Map<String, dynamic> json) {
    final list = json['subcategories'] as List<dynamic>?;
    return DepositCategory(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      icon: IconData(
        json['iconCodePoint'] as int? ?? Icons.category_rounded.codePoint,
        fontFamily: json['iconFontFamily'] as String?,
      ),
      subcategories: list != null
          ? list
              .map((e) => DepositSubcategory.fromJson(
                  Map<String, dynamic>.from(e as Map)))
              .toList()
          : [],
    );
  }
}

/// Акцентный цвет кнопки вклада на сейфе (как в макете).
Color depositCategorySafeAccentColor(String categoryId) {
  switch (categoryId) {
    case 'sport':
      return const Color(0xFF16FF76);
    case 'champion_behavior':
      return const Color(0xFF4F74FF);
    case 'sports_iq':
      return const Color(0xFF2DD4BF);
    case 'special_project':
      return const Color(0xFFF59E0B);
    default:
      return const Color(0xFF16FF76);
  }
}

/// Подпись кнопки вклада у чемпиона на сейфе («Спецпроект» без префикса «Вклад:»).
String championSafeDepositButtonLabel(DepositCategory category) {
  if (category.id == 'special_project') {
    return category.title;
  }
  return 'Вклад: ${category.title}';
}

String championSafeDepositButtonLabelForId(
  List<DepositCategory> categories,
  String categoryId,
) {
  for (final c in categories) {
    if (c.id == categoryId) {
      return championSafeDepositButtonLabel(c);
    }
  }
  return categoryId;
}

String _normalizedCategoryKey(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9а-я]'), '');
}

/// Приводит id категории к каноническому виду (поддержка legacy-значений).
String canonicalDepositCategoryId(String rawCategoryId) {
  final key = _normalizedCategoryKey(rawCategoryId);
  switch (key) {
    case 'sport':
    case 'sports':
    case 'спорт':
      return 'sport';
    case 'championbehavior':
    case 'behavior':
    case 'behaviour':
    case 'поведениечемпиона':
      return 'champion_behavior';
    case 'sportsiq':
    case 'sportiq':
    case 'iq':
    case 'спортивныйiq':
      return 'sports_iq';
    case 'specialproject':
    case 'special':
    case 'specproject':
    case 'спецпроект':
      return 'special_project';
    default:
      return rawCategoryId.trim();
  }
}

/// Канонический id по id+title (для миграции legacy-категорий).
String canonicalDepositCategoryIdForCategory({
  required String rawCategoryId,
  required String title,
}) {
  final byId = canonicalDepositCategoryId(rawCategoryId);
  if (byId != rawCategoryId.trim()) return byId;

  final titleKey = _normalizedCategoryKey(title);
  switch (titleKey) {
    case 'спорт':
      return 'sport';
    case 'поведениечемпиона':
      return 'champion_behavior';
    case 'спортивныйiq':
      return 'sports_iq';
    case 'спецпроект':
      return 'special_project';
    default:
      return byId;
  }
}

/// Категория события для экрана чемпиона с fallback на подкатегорию.
String resolveScheduleEventCategoryId(
  List<DepositCategory> categories, {
  required String rawCategoryId,
  required String subcategoryTitle,
}) {
  final idx = int.tryParse(rawCategoryId.trim());
  if (idx != null && idx >= 0 && idx < categories.length) {
    return categories[idx].id;
  }

  final canonical = canonicalDepositCategoryId(rawCategoryId);
  for (final c in categories) {
    if (c.id == rawCategoryId || c.id == canonical) {
      return c.id;
    }
  }

  final subcategoryKey = _normalizedCategoryKey(subcategoryTitle);
  for (final c in categories) {
    final matched = c.subcategories.any(
      (s) =>
          _normalizedCategoryKey(s.id) == subcategoryKey ||
          _normalizedCategoryKey(s.title) == subcategoryKey,
    );
    if (matched) return c.id;
  }

  return canonical;
}

/// Дефолтные категории и подкатегории вкладов (как на экране настройки).
List<DepositCategory> get defaultDepositCategories => [
      DepositCategory(
        id: 'sport',
        title: 'Спорт',
        icon: Icons.bolt_rounded,
        subcategories: [
          const DepositSubcategory(id: 'training', title: 'Тренировка', costMH: 20, active: true),
          const DepositSubcategory(id: 'competitions', title: 'Соревнования', costMH: 50, active: true),
        ],
      ),
      DepositCategory(
        id: 'champion_behavior',
        title: 'Поведение Чемпиона',
        icon: Icons.nightlight_round,
        subcategories: [
          const DepositSubcategory(id: 'champion_sleep', title: 'Сон Чемпиона', costMH: 10, active: true),
          const DepositSubcategory(id: 'champion_nutrition', title: 'Питание Чемпиона', costMH: 10, active: true),
        ],
      ),
      DepositCategory(
        id: 'sports_iq',
        title: 'Спортивный IQ',
        icon: Icons.psychology_rounded,
        subcategories: [
          const DepositSubcategory(id: 'reading_sport', title: 'Чтение про спорт', costMH: 15, active: true),
          const DepositSubcategory(id: 'youtube_sport', title: 'Просмотр Youtube про спорт', costMH: 15, active: true),
        ],
      ),
      DepositCategory(
        id: 'special_project',
        title: 'Спецпроект',
        icon: Icons.rocket_launch_rounded,
        subcategories: [
          const DepositSubcategory(id: 'champion_cleaning', title: 'Уборка Чемпиона', costMH: 20, active: true),
          const DepositSubcategory(id: 'champion_homework', title: 'Домашка Чемпиона', costMH: 20, active: true),
          const DepositSubcategory(id: 'help_parents', title: 'Помощь родителям', costMH: 25, active: true),
        ],
      ),
    ];
