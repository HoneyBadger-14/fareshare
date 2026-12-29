import 'package:fareshare_mobile/auth/auth_repository.dart';
import 'package:fareshare_mobile/auth/sign_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('requires an email and password before submitting',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SignInScreen(authRepository: PreviewAuthRepository()),
    ));

    await tester.ensureVisible(find.byKey(const Key('emailSignInButton')));
    await tester.tap(find.byKey(const Key('emailSignInButton')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(find.text('Preview complete'), findsNothing);
  });

  testWidgets('valid preview input reaches the preview result', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SignInScreen(
        authRepository: PreviewAuthRepository(),
        previewMode: true,
      ),
    ));

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'demo@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'fictional-password',
    );
    await tester.ensureVisible(find.byKey(const Key('emailSignInButton')));
    await tester.tap(find.byKey(const Key('emailSignInButton')));
    await tester.pumpAndSettle();

    expect(find.text('Preview complete'), findsOneWidget);
    expect(find.text('demo@example.com'), findsOneWidget);
    expect(
      find.text(
          'This was a UI preview. No account or server session was created.'),
      findsOneWidget,
    );
  });

  testWidgets('Google reports missing provider setup', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SignInScreen(authRepository: UnconfiguredAuthRepository()),
    ));

    await tester.ensureVisible(find.byKey(const Key('googleSignInButton')));
    await tester.tap(find.byKey(const Key('googleSignInButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('signInError')), findsOneWidget);
  });
}
