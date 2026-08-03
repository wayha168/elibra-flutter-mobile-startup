import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/theme_picker.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _email;
  late final TextEditingController _password;
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: 'alex@greenvalley.edu');
    _password = TextEditingController(text: 'password123');
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }

  Future<void> _signIn() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email and password are required')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthApi.instance.login(email: email, password: password);
      if (!mounted) return;
      _goHome();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: const ThemeModeDropdown(),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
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
                        'Your school library, anywhere.',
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
                              'Welcome',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sign in to access your school library.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'Email',
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.mail_outline_rounded,
                            ),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: 'Password',
                              controller: _password,
                              obscureText: _obscurePassword,
                              prefixIcon: Icons.lock_outline_rounded,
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
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _loading
                                    ? null
                                    : () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Reset link sent to your email',
                                            ),
                                          ),
                                        );
                                      },
                                style: TextButton.styleFrom(
                                  foregroundColor: p.brand600,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Forgot password?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            AppButton(
                              label: _loading ? 'Signing in…' : 'Sign in',
                              onPressed: _loading ? null : _signIn,
                            ),
                            const SizedBox(height: 10),
                            const OrDivider(),
                            const SizedBox(height: 10),
                            AppButton(
                              label: 'Continue with school ID',
                              onPressed: _loading ? null : _goHome,
                              variant: AppButtonVariant.outline,
                            ),
                            const SizedBox(height: 12),
                            Text.rich(
                              TextSpan(
                                text: 'New here? ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Create account',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: p.brand600,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
