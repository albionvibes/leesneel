import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/deposit_categories.dart';

/// Модальное окно настройки стоимости вкладов (как на скрине).
/// Стиль и способ открытия совпадают с формой создания контракта.
void showDepositCostSheet(BuildContext context) {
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
      ),
    ),
  );
}

class _DepositCostSheet extends StatefulWidget {
  const _DepositCostSheet({required this.scrollController});

  final ScrollController scrollController;

  @override
  State<_DepositCostSheet> createState() => _DepositCostSheetState();
}

class _DepositCostSheetState extends State<_DepositCostSheet> {
  static const _surfaceColor = Color(0xFF0D1016);
  static const _green = Color(0xFF16FF76);

  late List<DepositCategory> _categories;

  @override
  void initState() {
    super.initState();
    _categories = defaultDepositCategories.map((c) => _copyCategory(c)).toList();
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: _categories.asMap().entries.map((entry) {
                final i = entry.key;
                final cat = entry.value;
                return _buildCategoryCard(theme, i, cat);
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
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

  void _save() {
    // TODO: сохранить настройки (провайдер/репозиторий)
    Navigator.of(context).pop(_categories);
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
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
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
        ],
      ),
    );
  }

  Widget _buildSubcategoryRow(
    ThemeData theme,
    int catIndex,
    int subIndex,
    DepositSubcategory sub,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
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
            child: Text(
              sub.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ),
          SizedBox(
            width: 72,
            child: TextFormField(
              key: ValueKey('${catIndex}_$subIndex'),
              initialValue: sub.costMH > 0 ? '${sub.costMH}' : '',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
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
                suffixText: 'MH',
                suffixStyle: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 12,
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
