import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/sports_icons.dart';
import '../theme/leesneel_theme.dart';
import '../models/contract_draft.dart';
import '../models/safe_dashboard_data.dart';
import '../models/user_profile.dart';
import '../providers/user_provider.dart';
import '../theme/leesneel_layout.dart';

/// Модальное окно создания контракта (Регулятор) или запроса контракта (Атлет).
/// Одна форма для двух ролей с разными заголовками и кнопкой.
/// [editing] - если передан, форма открывается в режиме редактирования
/// существующей награды (доступно только Регулятору).
Future<ContractDraft?> showNewContractSheet(
  BuildContext context, {
  SmartContractGoal? editing,
}) {
  final profile = context.read<UserProvider>().profile!;
  return showModalBottomSheet<ContractDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => _NewContractSheet(
        profile: profile,
        scrollController: scrollController,
        editing: editing,
      ),
    ),
  );
}

class _NewContractSheet extends StatefulWidget {
  const _NewContractSheet({
    required this.profile,
    required this.scrollController,
    this.editing,
  });

  final UserProfile profile;
  final ScrollController scrollController;
  final SmartContractGoal? editing;

  @override
  State<_NewContractSheet> createState() => _NewContractSheetState();
}

class _NewContractSheetState extends State<_NewContractSheet>
    with SingleTickerProviderStateMixin {
  static const _rewardNameKey = 'rewardName';
  static const _costKey = 'cost';

  final _formKey = GlobalKey<FormBuilderState>();
  String? _imagePath;
  String? _selectedEmoji;
  late TabController _imageTabController;

  bool get _isRegulator => widget.profile.isRegulator;
  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _imageTabController = TabController(length: 2, vsync: this);
    final editing = widget.editing;
    if (editing != null) {
      _imagePath = editing.imagePath;
      _selectedEmoji = editing.sportEmoji;
      if (_imagePath != null && _imagePath!.isNotEmpty) {
        _imageTabController.index = 0;
      } else if (_selectedEmoji != null && _selectedEmoji!.isNotEmpty) {
        _imageTabController.index = 1;
      }
    }
  }

  @override
  void dispose() {
    _imageTabController.dispose();
    super.dispose();
  }

  String get _title {
    if (_isEditing) return 'Редактировать награду';
    return _isRegulator ? 'Предложить награду' : 'Договориться о награде';
  }

  String get _submitButtonLabel {
    if (_isEditing) return 'Сохранить';
    return _isRegulator ? 'Добавить на рынок' : 'Отправить запрос';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.colorScheme.primary;
    final surfaceColor = const Color(0xFF0D1016);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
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
              16,
            ),
            child: Row(
              children: [
                Text(
                  _title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  color: Colors.white.withOpacity(0.8),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: widget.scrollController,
              padding: const EdgeInsets.symmetric(
                horizontal: LeesneelLayout.gutter,
              ),
              child: FormBuilder(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                initialValue: {
                  _rewardNameKey: widget.editing?.title ?? '',
                  _costKey: widget.editing != null
                      ? widget.editing!.targetCoins.toString()
                      : '',
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildRewardNameField(theme, surfaceColor),
                    const SizedBox(height: 20),
                    _buildPhotoSection(theme, surfaceColor, green),
                    const SizedBox(height: 20),
                    _buildCostField(theme, surfaceColor, green),
                    const SizedBox(height: 32),
                    _buildSubmitButton(theme, green),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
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

  Widget _buildRewardNameField(ThemeData theme, Color surfaceColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Название награды',
          style: theme.textTheme.labelLarge?.copyWith(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        const SizedBox(height: 8),
        FormBuilderTextField(
          name: _rewardNameKey,
          decoration: InputDecoration(
            hintText: 'Например: Новые бутсы Nike / Поход в кино',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: LeesneelLayout.gutter,
              vertical: 14,
            ),
          ),
          style: const TextStyle(color: Colors.white),
          validator: FormBuilderValidators.compose([
            FormBuilderValidators.required(
              errorText: 'Введите название награды',
            ),
            FormBuilderValidators.minLength(2, errorText: 'Минимум 2 символа'),
          ]),
        ),
      ],
    );
  }

  Widget _buildPhotoSection(ThemeData theme, Color surfaceColor, Color green) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Фото (опционально)',
          style: theme.textTheme.labelLarge?.copyWith(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                controller: _imageTabController,
                labelColor: green,
                unselectedLabelColor: Colors.white.withOpacity(0.5),
                indicatorColor: green,
                indicatorWeight: 2,
                tabs: const [
                  Tab(text: 'Загрузить'),
                  Tab(text: 'Выбрать'),
                ],
              ),
              SizedBox(
                height: 200,
                child: TabBarView(
                  controller: _imageTabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildUploadTab(theme, surfaceColor),
                    _buildSelectIconsTab(theme, green),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUploadTab(ThemeData theme, Color surfaceColor) {
    final hasImage = _imagePath != null;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: _pickImage,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              style: BorderStyle.solid,
            ),
          ),
          child: hasImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(_imagePath!),
                    fit: BoxFit.cover,
                    height: 88,
                    width: 88,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 28,
                      color: Colors.white.withOpacity(0.5),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Загрузить фото',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (xFile != null && mounted) {
      setState(() {
        _imagePath = xFile.path;
        _selectedEmoji = null;
      });
    }
  }

  Widget _buildSelectIconsTab(ThemeData theme, Color green) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 6,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemCount: sportsIcons.length,
        itemBuilder: (context, index) {
          final emoji = sportsIcons[index];
          final isSelected = _selectedEmoji == emoji;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedEmoji = emoji;
                _imagePath = null;
              });
            },
            child: Container(
              decoration: BoxDecoration(
                color: isSelected
                    ? green.withOpacity(0.25)
                    : Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? green : Colors.white.withOpacity(0.1),
                  width: isSelected ? 2 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                emoji,
                style: LeesneelTheme.cardEmoji,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCostField(ThemeData theme, Color surfaceColor, Color green) {
    final isCostEditable = _isRegulator;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Стоимость в Монетах Нила',
          style: theme.textTheme.labelLarge?.copyWith(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        const SizedBox(height: 8),
        FormBuilderTextField(
          name: _costKey,
          readOnly: !isCostEditable,
          enabled: isCostEditable,
          keyboardType: isCostEditable ? TextInputType.number : null,
          decoration: InputDecoration(
            hintText: isCostEditable ? 'Укажите стоимость' : 'Родитель оценит',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: green, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: LeesneelLayout.gutter,
              vertical: 14,
            ),
            suffixIcon: isCostEditable
                ? null
                : Icon(
                    Icons.lock_outline,
                    size: 20,
                    color: Colors.white.withOpacity(0.5),
                  ),
          ),
          style: const TextStyle(color: Colors.white),
          validator: isCostEditable
              ? FormBuilderValidators.compose([
                  FormBuilderValidators.required(
                    errorText: 'Укажите стоимость',
                  ),
                  FormBuilderValidators.numeric(errorText: 'Только число'),
                  (value) {
                    if (value == null || value.isEmpty) return null;
                    final n = int.tryParse(value);
                    if (n == null || n < 0)
                      return 'Введите неотрицательное число';
                    return null;
                  },
                ])
              : null,
          valueTransformer: (value) => value?.trim(),
        ),
        if (!isCostEditable) ...[
          const SizedBox(height: 8),
          Text(
            'Родитель решит, сколько это стоит',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withOpacity(0.5),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton(ThemeData theme, Color green) {
    return FilledButton(
      onPressed: _submit,
      style: FilledButton.styleFrom(
        backgroundColor: green,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(_submitButtonLabel),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.saveAndValidate()) return;
    final values = _formKey.currentState!.value;
    final rewardName = values[_rewardNameKey] as String? ?? '';
    final costRaw = values[_costKey];
    final costCoins = _parseCost(costRaw);

    final draft = ContractDraft(
      rewardName: rewardName.trim(),
      costCoins: costCoins,
      imagePath: _imagePath,
      sportEmoji: _selectedEmoji,
    );
    if (mounted) {
      Navigator.of(context).pop(draft);
      // TODO: отправить контракт/запрос в бэкенд или локальное хранилище
    }
  }

  int _parseCost(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
