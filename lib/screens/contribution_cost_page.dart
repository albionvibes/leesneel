import 'package:flutter/material.dart';

import '../theme/leesneel_layout.dart';

/// Страница настройки стоимости вкладов (открывается с плитки на дашборде родителя).
class ContributionCostPage extends StatelessWidget {
  const ContributionCostPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Настроить стоимость вкладов',
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LeesneelLayout.gutter,
            vertical: 24,
          ),
          child: Text(
            'Здесь можно установить цены за вклады. Экран в разработке.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
