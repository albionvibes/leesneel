/// Тексты, зависящие от выбранного компаньона (Нил / Нилли).
class CompanionCopy {
  CompanionCopy._();

  static bool _isNilli(String companionId) => companionId == 'nilli';

  /// Заголовок: «Академия Нила» / «Академия Нилли».
  static String academyTitle(String companionId) =>
      _isNilli(companionId) ? 'Академия Нилли' : 'Академия Нила';

  /// Форма после «в»: «Академии Нила» / «Академии Нилли».
  static String academyInPrepositional(String companionId) =>
      _isNilli(companionId) ? 'Академии Нилли' : 'Академии Нила';

  static String firstName(String companionId) =>
      _isNilli(companionId) ? 'Нилли' : 'Нил';

  /// Подпись валюты: «Монеты Нила» / «Монеты Нилли».
  static String coinsLabel(String companionId) =>
      'Монеты ${_isNilli(companionId) ? 'Нилли' : 'Нила'}';

  /// Родительный падеж для фразы про накопленные монеты персонажа.
  static String coinsPossessive(String companionId) =>
      _isNilli(companionId) ? 'Нилли' : 'Нилла';
}
