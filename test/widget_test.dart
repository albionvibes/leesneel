// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:leesneel/main.dart';
import 'package:leesneel/models/onboarding_data.dart';
import 'package:leesneel/models/user_profile.dart';
import 'package:leesneel/screens/sport_selection_page.dart';

void main() {
  testWidgets('LeesneelApp builds', (WidgetTester tester) async {
    await tester.pumpWidget(const LeesneelApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('shows custom sport field when Other is selected', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: SportSelectionPage(data: OnboardingData(role: AppRole.athlete)),
      ),
    );

    expect(find.widgetWithText(TextField, 'Введи вид спорта'), findsNothing);

    await tester.tap(find.text('Другое'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Введи вид спорта'), findsOneWidget);
  });
}
