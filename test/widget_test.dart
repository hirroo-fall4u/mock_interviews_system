import 'package:ai_mock_interview/core/constants/app_constants.dart';
import 'package:ai_mock_interview/core/utils/validators.dart';
import 'package:ai_mock_interview/shared/widgets/app_logo.dart';
import 'package:ai_mock_interview/shared/widgets/app_text_field.dart';
import 'package:ai_mock_interview/shared/widgets/score_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppBrandHeader and ScoreBadge render expected content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppBrandHeader(),
              ScoreBadge(score: 8.5, spacedSlash: true),
            ],
          ),
        ),
      ),
    );

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text('8.5 / 10'), findsOneWidget);
  });

  testWidgets('Phone AppTextField accepts only up to 10 digits without spaces or letters', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextField(
            label: 'Phone Number',
            controller: controller,
            hintText: '9820451729',
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (v) => AppValidators.validatePhone(v, required: true),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '09876 54321kjhgfds99');
    expect(controller.text, '0987654321');
    controller.dispose();
  });
}
