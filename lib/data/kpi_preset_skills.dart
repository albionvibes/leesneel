import '../models/kpi_models.dart';

/// Предустановленные навыки по виду спорта для KPI-Дневника.
abstract final class KpiPresetSkills {
  static const _football = [
    KpiSkillTemplate(name: 'Точные передачи', unit: 'шт.'),
    KpiSkillTemplate(name: 'Удары в цель', unit: 'шт.'),
    KpiSkillTemplate(name: 'Отборы / перехваты', unit: 'шт.'),
    KpiSkillTemplate(name: 'Голы + ассисты', unit: 'шт.'),
    KpiSkillTemplate(name: 'Пройденное расстояние', unit: 'км'),
  ];

  static const _boxing = [
    KpiSkillTemplate(name: 'Точные удары', unit: 'шт.'),
    KpiSkillTemplate(name: 'Блоки / защита', unit: 'шт.'),
    KpiSkillTemplate(name: 'Серии без промаха', unit: 'шт.'),
    KpiSkillTemplate(name: 'Время работы на мешке', unit: 'мин.'),
    KpiSkillTemplate(name: 'Раунды без пропуска', unit: 'шт.'),
  ];

  static const _tennis = [
    KpiSkillTemplate(name: 'Точные подачи', unit: 'шт.'),
    KpiSkillTemplate(name: 'Эйсы', unit: 'шт.'),
    KpiSkillTemplate(name: 'Виннеры', unit: 'шт.'),
    KpiSkillTemplate(name: 'Выигранные розыгрыши', unit: '%'),
    KpiSkillTemplate(name: 'Двойные ошибки', unit: 'шт.', isDescending: true),
  ];

  static const _hockey = [
    KpiSkillTemplate(name: 'Точные передачи', unit: 'шт.'),
    KpiSkillTemplate(name: 'Броски в створ', unit: 'шт.'),
    KpiSkillTemplate(name: 'Голы', unit: 'шт.'),
    KpiSkillTemplate(name: 'Голевые передачи', unit: 'шт.'),
    KpiSkillTemplate(name: 'Отборы шайбы', unit: 'шт.'),
  ];

  static const _swimming = [
    KpiSkillTemplate(name: 'Время на дистанции', unit: 'сек.', isDescending: true),
    KpiSkillTemplate(name: 'Длина гребка', unit: 'м'),
    KpiSkillTemplate(name: 'Гребков на бассейн', unit: 'шт.', isDescending: true),
    KpiSkillTemplate(name: 'Время поворота', unit: 'сек.', isDescending: true),
    KpiSkillTemplate(name: 'Дистанция за тренировку', unit: 'м'),
  ];

  static List<KpiSkillTemplate> forSport(String? sportId) {
    switch (sportId) {
      case 'football':
        return _football;
      case 'boxing':
        return _boxing;
      case 'tennis':
        return _tennis;
      case 'hockey':
        return _hockey;
      case 'swimming':
        return _swimming;
      default:
        return const [];
    }
  }
}
