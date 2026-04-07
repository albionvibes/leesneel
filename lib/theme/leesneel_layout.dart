/// Горизонтальный отступ контента от краёв экрана и модальных шитов.
/// Меняйте только [gutter] — внутренние скроллы не дублируют это значение.
abstract final class LeesneelLayout {
  LeesneelLayout._();

  static const double gutter = 12;
}
