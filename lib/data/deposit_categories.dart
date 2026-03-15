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
