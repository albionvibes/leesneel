/// Черновик контракта (данные формы создания/запроса).
class ContractDraft {
  const ContractDraft({
    required this.rewardName,
    required this.costCoins,
    this.imagePath,
    this.sportEmoji,
  });

  final String rewardName;
  final int costCoins;
  /// Путь к загруженному фото (если выбрано «Загрузить фото»).
  final String? imagePath;
  /// Эмодзи спортивной иконки (если выбрано «Выбрать»).
  final String? sportEmoji;

  bool get hasImage => imagePath != null || (sportEmoji != null && sportEmoji!.isNotEmpty);
}
