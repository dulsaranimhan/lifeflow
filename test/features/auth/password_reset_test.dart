import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/theme/app_theme.dart';
import 'package:lifeflow/features/auth/data/auth_providers.dart';
import 'package:lifeflow/features/auth/data/auth_repository.dart';
import 'package:lifeflow/features/auth/presentation/forgot_password_screen.dart';
import 'package:lifeflow/features/auth/presentation/reset_password_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Records calls instead of talking to Supabase.
class _FakeAuth implements AuthRepository {
  final resetEmails = <String>[];
  final newPasswords = <String>[];

  @override
  Future<void> sendPasswordReset(String email) async =>
      resetEmails.add(email.trim());

  @override
  Future<void> updatePassword(String password) async =>
      newPasswords.add(password);

  @override
  Stream<AuthState> authStateChanges() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(_FakeAuth auth, Widget child) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
  child: MaterialApp(theme: AppTheme.light, home: child),
);

void main() {
  testWidgets('forgot password checks the email', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_wrap(auth, const ForgotPasswordScreen()));
    await tester.tap(find.byKey(const Key('forgot_send')));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(auth.resetEmails, isEmpty);
  });

  testWidgets('forgot password sends the link and says so', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(
      _wrap(auth, const ForgotPasswordScreen(email: 'sam@example.com')),
    );
    await tester.tap(find.byKey(const Key('forgot_send')));
    await tester.pumpAndSettle();
    expect(auth.resetEmails, ['sam@example.com']);
    expect(find.text('Check your\nemail'), findsOneWidget);
    expect(find.textContaining('sam@example.com'), findsOneWidget);
  });

  testWidgets('new password must match the confirmation', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_wrap(auth, const ResetPasswordScreen()));
    await tester.enterText(find.byKey(const Key('reset_password')), 'secret1');
    await tester.enterText(find.byKey(const Key('reset_confirm')), 'secret2');
    await tester.tap(find.byKey(const Key('reset_save')));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(auth.newPasswords, isEmpty);
  });

  testWidgets('short new password is rejected', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_wrap(auth, const ResetPasswordScreen()));
    await tester.enterText(find.byKey(const Key('reset_password')), '123');
    await tester.tap(find.byKey(const Key('reset_save')));
    await tester.pump();
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
  });
}
