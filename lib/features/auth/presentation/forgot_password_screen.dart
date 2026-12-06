import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/square_back_button.dart';
import '../data/auth_providers.dart';
import 'auth_form_helpers.dart';

/// "Forgot password?" – asks for the email and sends a reset link.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email});

  /// Email already typed on the login screen.
  final String? email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email ?? '');
  bool _loading = false;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sentTo = _email.text.trim());
    } catch (error) {
      if (mounted) showAuthSnackBar(context, friendlyAuthMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentTo = _sentTo;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: SquareBackButton(),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      sentTo == null
                          ? 'Forgot your\npassword?'
                          : 'Check your\nemail',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontSize: 36,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      sentTo == null
                          ? "Enter your email and we'll send you a link to "
                                'choose a new password.'
                          : 'We sent a reset link to $sentTo. Open it on '
                                'this phone to choose a new password.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.muted,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (sentTo == null) ...[
                      TextFormField(
                        key: const Key('forgot_email'),
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _send(),
                        validator: AuthValidators.email,
                        decoration: const InputDecoration(
                          hintText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('forgot_send'),
                        onPressed: _loading ? null : _send,
                        child: LoadingLabel(
                          loading: _loading,
                          label: 'Send reset link',
                        ),
                      ),
                    ] else ...[
                      const Icon(
                        Icons.mark_email_read_outlined,
                        size: 72,
                        color: AppColors.amber,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => context.pop(),
                        child: const Text('Back to sign in'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _sentTo = null),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.ink,
                        ),
                        child: const Text("Didn't get it? Send again"),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
