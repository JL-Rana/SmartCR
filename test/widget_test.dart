import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// গুরুত্বপূর্ণ: `smart_cr` জায়গায় আপনার pubspec.yaml-এর `name:` লিখুন।
import 'package:smart_cr/screens/login_screen.dart';

void main() {
  // Login screen Firebase ছাড়াই দেখানো যায়, তাই এটা দিয়ে test করছি।
  // বড় পর্দা ধরে নিই, যাতে সব বাটন দেখা যায়।
  Future<void> pumpLoginScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
  }

  testWidgets('Login screen shows the login form', (tester) async {
    await pumpLoginScreen(tester);

    expect(find.text('SmartCR'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Empty login form shows validation errors', (tester) async {
    await pumpLoginScreen(tester);

    await tester.tap(find.text('Login'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Register link opens the registration screen', (tester) async {
    await pumpLoginScreen(tester);

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Already have an account? Login'), findsOneWidget);
  });
}