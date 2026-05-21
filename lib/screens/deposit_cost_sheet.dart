import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/deposit_categories.dart';
import '../providers/safe_provider.dart';
import '../theme/leesneel_layout.dart';

/// Модальное окно настройки стоимости вкладов (как на скрине).
/// Данные загружаются из провайдера и сохраняются для родителя и ребёнка.
/// [onSaved] вызывается после успешного сохранения (контекст шита не видит провайдеры корня, поэтому переключение вкладки передаётся снаружи).
void showDepositCostSheet(BuildContext context, {VoidCallback? onSaved}) {
  final safe = context.read<SafeProvider>();
  final saved = safe.data.depositCategories;
  final initial = saved.isNotEmpty
      ? saved.map((c) => _copyCategoryStatic(c)).toList()
      : defaultDepositCategories.map((c) => _copyCategoryStatic(c)).toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => _DepositCostSheet(
        scrollController: scrollController,
        initialCategories: initial,
        safeProvider: safe,
        onSaved: onSaved,
      ),
    ),
  );
}

DepositCategory _copyCategoryStatic(DepositCategory c) {
  return DepositCategory(
    id: c.id,
    title: c.title,
    icon: c.icon,
    subcategories: c.subcategories
        .map((s) => DepositSubcategory(
              id: s.id,
              title: s.title,
              costMH: s.costMH,
              active: s.active,
            ))
        .toList(),
  );
}

class _DepositCostSheet extends StatefulWidget {
  const _DepositCostSheet({
    required this.scrollController,
    required this.initialCategories,
    required this.safeProvider,
    this.onSaved,
  });

  final ScrollController scrollController;
  final List<DepositCategory> initialCategories;
  final SafeProvider safeProvider;
  final VoidCallback? onSaved;

  @override
  State<_DepositCostSheet> createState() => _DepositCostSheetState();
}

class _DepositCostSheetState extends State<_DepositCostSheet> {
  static const _surfaceColor = Color(0xFF0D1016);
  static const _green = Color(0xFF16FF76);
  static final _errorColor = Colors.red.shade400;

  late List<DepositCategory> _categories;
  bool _showValidationErrors = false;

  @override
  void initState() {
    super.initState();
    _categories = widget.initialCategories.map((c) => _copyCategory(c)).toList();
  }

  DepositCategory _copyCategory(DepositCategory c) {
    return DepositCategory(
      id: c.id,
      title: c.title,
      icon: c.icon,
      subcategories: c.subcategories
          .map((s) => DepositSubcategory(
                id: s.id,
                title: s.title,
                costMH: s.costMH,
                active: s.active,
              ))
          .toList(),
    );
  }

  void _setSubcategoryCost(int catIndex, int subIndex, int value) {
    setState(() {
      _showValidationErrors = false;
      final subs = List<DepositSubcategory>.from(_categories[catIndex].subcategories);
      subs[subIndex] = subs[subIndex].copyWith(costMH: value);
      _categories[catIndex] = _categories[catIndex].copyWith(subcategories: subs);
    });
  }

  void _setSubcategoryActive(int catIndex, int subIndex, bool active) {
    setState(() {
      final subs = List<DepositSubcategory>.from(_categories[catIndex].subcategories);
      subs[subIndex] = subs[subIndex].copyWith(active: active);
      _categories[catIndex] = _categories[catIndex].copyWith(subcategories: subs);
    });
  }

  void _setSubcategoryTitle(int catIndex, int subIndex, String title) {
    setState(() {
      _showValidationErrors = false;
      final subs = List<DepositSubcategory>.from(_categories[catIndex].subcategories);
      subs[subIndex] = subs[subIndex].copyWith(title: title);
      _categories[catIndex] = _categories[catIndex].copyWith(subcategories: subs);
    });
  }

  bool _isCustomSubcategory(DepositSubcategory sub) => sub.id.startsWith('custom_');

  /// Возвращает текст ошибки, если есть незаполненные поля; иначе null.
  String? _validate() {
    for (final cat in _categories) {
      for (final sub in cat.subcategories) {
        if (_isCustomSubcategory(sub) && sub.title.trim().isEmpty) return '';
        if (sub.costMH <= 0) return '';
      }
    }
    return null;
  }

  String? _getTitleError(int catIndex, int subIndex) {
    if (!_showValidationErrors) return null;
    final sub = _categories[catIndex].subcategories[subIndex];
    if (!_isCustomSubcategory(sub)) return null;
    if (sub.title.trim().isNotEmpty) return null;
    return 'Введите название';
  }

  String? _getCostError(int catIndex, int subIndex) {
    if (!_showValidationErrors) return null;
    final sub = _categories[catIndex].subcategories[subIndex];
    if (sub.costMH > 0) return null;
    return 'Укажите стоимость';
  }

  void _addCustomSubcategory(int catIndex) {
    setState(() {
      final cat = _categories[catIndex];
      final newSub = DepositSubcategory(
        id: 'custom_${cat.id}_${DateTime.now().millisecondsSinceEpoch}',
        title: '',
        costMH: 10,
        active: true,
      );
      final subs = List<DepositSubcategory>.from(cat.subcategories)..add(newSub);
      _categories[catIndex] = cat.copyWith(subcategories: subs);
    });
  }

  void _removeCustomSubcategory(int catIndex, int subIndex) {
    setState(() {
      final subs = List<DepositSubcategory>.from(_categories[catIndex].subcategories)
        ..removeAt(subIndex);
      _categories[catIndex] = _categories[catIndex].copyWith(subcategories: subs);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              8,
              LeesneelLayout.gutter,
              12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Настроить стоимость вкладов',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Установите награду в Монетах Нила за каждый вид вклада и выберите активные подкатегории.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withOpacity(0.65),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  color: Colors.white.withOpacity(0.8),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(
                LeesneelLayout.gutter,
                0,
                LeesneelLayout.gutter,
                16,
              ),
              children: _categories.asMap().entries.map((entry) {
                final i = entry.key;
                final cat = entry.value;
                return _buildCategoryCard(theme, i, cat);
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              LeesneelLayout.gutter,
              8,
              LeesneelLayout.gutter,
              24,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.black,
                  minimumSize: const Size.fromHeight(48),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 20,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Сохранить'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _save() async {
    if (_validate() != null) {
      setState(() => _showValidationErrors = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Заполните отмеченные поля'),
            backgroundColor: Colors.orange.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    await widget.safeProvider.setDepositCategories(_categories);
    if (mounted) {
      Navigator.of(context).pop();
      widget.onSaved?.call();
    }
  }

  Widget _buildHandle(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.3),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(ThemeData theme, int catIndex, DepositCategory category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(category.icon, color: _green, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  category.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ...category.subcategories.asMap().entries.map((entry) {
            final subIndex = entry.key;
            final sub = entry.value;
            return _buildSubcategoryRow(theme, catIndex, subIndex, sub);
          }),
          _buildAddCustomRow(theme, catIndex),
        ],
      ),
    );
  }

  Widget _buildAddCustomRow(ThemeData theme, int catIndex) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _addCustomSubcategory(catIndex),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(Icons.add_circle_outline, color: _green.withOpacity(0.9), size: 24),
                const SizedBox(width: 10),
                Text(
                  'Своё',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: _green.withOpacity(0.95),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubcategoryRow(
    ThemeData theme,
    int catIndex,
    int subIndex,
    DepositSubcategory sub,
  ) {
    final isCustom = _isCustomSubcategory(sub);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _setSubcategoryActive(catIndex, subIndex, !sub.active),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  sub.active ? Icons.check_circle : Icons.radio_button_unchecked_rounded,
                  color: sub.active ? _green : Colors.white.withOpacity(0.4),
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: isCustom
                ? TextFormField(
                    key: ValueKey('title_${catIndex}_$subIndex'),
                    initialValue: sub.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.06),
                      errorText: _getTitleError(catIndex, subIndex),
                      errorStyle: theme.textTheme.bodySmall?.copyWith(
                        color: _errorColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: _green, width: 1),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: _errorColor, width: 1),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: _errorColor, width: 1.5),
                      ),
                    ),
                    onChanged: (value) => _setSubcategoryTitle(catIndex, subIndex, value),
                  )
                : Text(
                    sub.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
          ),
          if (isCustom)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: Icon(Icons.close, size: 20, color: Colors.white.withOpacity(0.5)),
                onPressed: () => _removeCustomSubcategory(catIndex, subIndex),
                style: IconButton.styleFrom(
                  padding: const EdgeInsets.all(4),
                  minimumSize: const Size(32, 32),
                ),
              ),
            ),
          SizedBox(
            width: 72,
            child: TextFormField(
              key: ValueKey('cost_${catIndex}_$subIndex'),
              initialValue: sub.costMH > 0 ? '${sub.costMH}' : '',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
                errorText: _getCostError(catIndex, subIndex),
                errorStyle: theme.textTheme.bodySmall?.copyWith(
                  color: _errorColor,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _green, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _errorColor, width: 1),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _errorColor, width: 1.5),
                ),
                suffixText: 'MH',
                suffixStyle: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white.withOpacity(0.5),
                ),
              ),
              onChanged: (value) {
                final n = int.tryParse(value);
                _setSubcategoryCost(catIndex, subIndex, n ?? 0);
              },
            ),
          ),
        ],
      ),
    );
  }
}
