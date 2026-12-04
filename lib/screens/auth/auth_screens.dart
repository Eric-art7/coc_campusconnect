import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

enum AuthMode { login, signup, forgot }

class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key});
  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _field = TextEditingController();
  AuthMode _mode = AuthMode.login;
  int? _year;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _field.dispose();
    super.dispose();
  }

  void _switch(AuthMode m) => setState(() {
    _mode = m;
    _error = null;
    _info = null;
  });

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      if (_mode == AuthMode.login) {
        await AuthService.signIn(_email.text, _password.text);
      } else if (_mode == AuthMode.signup) {
        await AuthService.register(
          email: _email.text,
          password: _password.text,
          fullName: _name.text,
          fieldOfStudy: _field.text.trim().isEmpty ? null : _field.text.trim(),
          yearOfStudy: _year,
        );
      } else {
        await AuthService.sendPasswordReset(_email.text);
        _info =
            'If an account exists for that email, a reset link is on its way.';
      }
    } catch (e) {
      _error = friendlyError(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final title = switch (_mode) {
      AuthMode.login => 'CampusConnect',
      AuthMode.signup => 'Create your account',
      AuthMode.forgot => 'Reset password',
    };
    final subtitle = switch (_mode) {
      AuthMode.login => 'Your university community, in one place',
      AuthMode.signup => 'Join your campus community',
      AuthMode.forgot => 'Enter your university email to reset your password',
    };
    final cta = switch (_mode) {
      AuthMode.login => 'Log in',
      AuthMode.signup => 'Create account',
      AuthMode.forgot => 'Send reset link',
    };

    return Scaffold(
      backgroundColor: p.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF393DAE), Color(0xFF762DE1), Color(0xFFE33194)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // App icon
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: campusGradient,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.school_outlined,
                            size: 29,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: p.muted,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: 'University email',
                            hintText: 'you@university.edu',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              size: 20,
                            ),
                          ),
                          validator: (v) =>
                              (v == null ||
                                  !v.contains('@') ||
                                  v.trim().length < 5)
                              ? 'Enter a valid email.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        if (_mode != AuthMode.forgot) ...[
                          TextFormField(
                            controller: _password,
                            obscureText: _hide,
                            autofillHints: [
                              _mode == AuthMode.login
                                  ? AutofillHints.password
                                  : AutofillHints.newPassword,
                            ],
                            decoration: InputDecoration(
                              labelText: 'Password',
                              hintText: _mode == AuthMode.login
                                  ? 'Password'
                                  : 'At least 12 characters',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                size: 20,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _hide
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _hide = !_hide),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return 'Enter your password.';
                              if (_mode == AuthMode.signup && v.length < 12)
                                return 'Use at least 12 characters.';
                              return null;
                            },
                          ),
                        ],
                        if (_mode == AuthMode.signup) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.name],
                            decoration: InputDecoration(
                              labelText: 'Full name',
                              hintText: 'Your name',
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                size: 20,
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your name.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _field,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Field of study (optional)',
                              hintText: 'e.g. Computer Science',
                              prefixIcon: const Icon(
                                Icons.school_outlined,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<int>(
                            initialValue: _year,
                            decoration: InputDecoration(
                              labelText: 'Year of study (optional)',
                              prefixIcon: const Icon(
                                Icons.numbers_outlined,
                                size: 20,
                              ),
                            ),
                            items: [
                              for (var y = 1; y <= 8; y++)
                                DropdownMenuItem(
                                  value: y,
                                  child: Text('Year $y'),
                                ),
                            ],
                            onChanged: (v) => setState(() => _year = v),
                          ),
                        ],
                        if (_mode == AuthMode.login)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _switch(AuthMode.forgot),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (_error != null) ErrorNote(_error!),
                        if (_info != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              _info!,
                              style: TextStyle(color: p.success, fontSize: 13),
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(cta, style: Txt.button(context)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _mode == AuthMode.login
                                  ? 'New here?'
                                  : 'Already a member?',
                              style: TextStyle(color: p.muted, fontSize: 13),
                            ),
                            TextButton(
                              onPressed: () => _switch(
                                _mode == AuthMode.login
                                    ? AuthMode.signup
                                    : AuthMode.login,
                              ),
                              child: Text(
                                _mode == AuthMode.login
                                    ? 'Create an account'
                                    : 'Log in',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
