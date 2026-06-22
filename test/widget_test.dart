// test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Basic widget test: AppBar and text present', (WidgetTester tester) async {
    // Build a small app to test
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Login with OTP')),
          body: const Center(child: Text('Enter your phone number')),
        ),
      ),
    );

    // Verify AppBar title exists
    expect(find.text('Login with OTP'), findsOneWidget);

    // Verify body text exists
    expect(find.text('Enter your phone number'), findsOneWidget);
  });
}
