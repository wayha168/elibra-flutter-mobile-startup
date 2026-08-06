import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/theme_picker.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _confirm;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _email = TextEditingController();
    _password = TextEditingController();
    _confirm = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
    });
  }

  bool _validateClient() {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final confirm = _confirm.text;

    String? nameError;
    String? emailError;
    String? passwordError;
    String? confirmError;

    if (name.isEmpty) nameError = 'Name is required';
    if (email.isEmpty) {
      emailError = 'Email is required';
    } else if (!_emailRegex.hasMatch(email)) {
      emailError = 'Enter a valid email address';
    }
    if (password.isEmpty) {
      passwordError = 'Password is required';
    } else if (password.length < 8) {
      passwordError = 'Password must be at least 8 characters';
    }
    if (confirm.isEmpty) {
      confirmError = 'Please confirm your password';
    } else if (password != confirm) {
      confirmError = 'Passwords do not match';
    }

    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
    });

    return nameError == null &&
        emailError == null &&
        passwordError == null &&
        confirmError == null;
  }

  void _applyApiErrors(ApiException e) {
    setState(() {
      _nameError = e.fieldError('name') ?? _nameError;
      _emailError = e.fieldError('email') ?? _emailError;
      _passwordError = e.fieldError('password') ?? _passwordError;
      _confirmError = e.fieldError('password_confirmation') ??
          e.fieldError('confirm-password') ??
          _confirmError;
    });
  }

  Future<void> _register() async {
    _clearFieldErrors();
    if (!_validateClient()) return;

    setState(() => _loading = true);
    AppToast.loading(context, 'Creating account…');
    try {
      final result = await AuthApi.instance.register(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        passwordConfirmation: _confirm.text,
      );
      if (!mounted) return;
      AppToast.success(
        context,
        result.message?.isNotEmpty == true
            ? result.message!
            : 'Welcome, ${result.user.displayName}',
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 422) {
        _applyApiErrors(e);
      }
      AppToast.error(context, e.displayMessage);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AmbientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 28),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: p.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          const ThemeModeDropdown(),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const AppLogoMark(size: 56),
                      const SizedBox(height: 10),
                      Text(
                        'E-Libra',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          color: p.brand700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create your library account.',
                        style: TextStyle(
                          fontSize: 13,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      GlassPanel(
                        strong: true,
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Sign up',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Join as a reader and start exploring.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'Name',
                              controller: _name,
                              prefixIcon: Icons.person_outline_rounded,
                              errorText: _nameError,
                              onChanged: (_) {
                                if (_nameError != null) {
                                  setState(() => _nameError = null);
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: 'Email',
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.mail_outline_rounded,
                              errorText: _emailError,
                              onChanged: (_) {
                                if (_emailError != null) {
                                  setState(() => _emailError = null);
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: 'Password',
                              controller: _password,
                              obscureText: _obscurePassword,
                              prefixIcon: Icons.lock_outline_rounded,
                              errorText: _passwordError,
                              onChanged: (_) {
                                if (_passwordError != null) {
                                  setState(() => _passwordError = null);
                                }
                              },
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: 'Confirm password',
                              controller: _confirm,
                              obscureText: _obscureConfirm,
                              prefixIcon: Icons.lock_outline_rounded,
                              errorText: _confirmError,
                              onChanged: (_) {
                                if (_confirmError != null) {
                                  setState(() => _confirmError = null);
                                }
                              },
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirm = !_obscureConfirm;
                                  });
                                },
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            AppButton(
                              label: _loading
                                  ? 'Creating account…'
                                  : 'Create account',
                              onPressed: _loading ? null : _register,
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _loading
                                  ? null
                                  : () {
                                      if (Navigator.of(context).canPop()) {
                                        Navigator.of(context).pop();
                                      } else {
                                        Navigator.of(context)
                                            .pushReplacementNamed(
                                          AppRoutes.login,
                                        );
                                      }
                                    },
                              child: Text.rich(
                                TextSpan(
                                  text: 'Already have an account? ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Sign in',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: p.brand600,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
