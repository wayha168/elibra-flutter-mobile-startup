import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/theme_picker.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _email;
  late final TextEditingController _password;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePassword = true;
  bool _googleReady = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController();
    _password = TextEditingController();
    _initGoogle();
  }

  Future<void> _initGoogle() async {
    try {
      final clientId = await AuthApi.instance.fetchGoogleClientId();
      await GoogleSignIn.instance.initialize(
        clientId: clientId,
        serverClientId: clientId,
      );
      if (mounted) setState(() => _googleReady = true);
    } catch (_) {
      if (mounted) setState(() => _googleReady = true);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
    );
  }

  Future<void> _signIn() async {
    final s = context.s;
    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || password.isEmpty) {
      AppToast.error(context, s.emailPasswordRequired);
      return;
    }

    setState(() => _loading = true);
    AppToast.loading(context, s.signingIn);
    try {
      final result = await AuthApi.instance.login(
        email: email,
        password: password,
      );
      if (!mounted) return;
      AppToast.success(
        context,
        result.message?.isNotEmpty == true
            ? result.message!
            : '${s.welcome}, ${result.user.displayName}',
      );
      _goHome();
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, context.s.errorGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final s = context.s;
    setState(() => _googleLoading = true);
    AppToast.loading(context, s.signingInGoogle);
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw ApiException(
          message: 'Google did not return an ID token.',
          statusCode: 401,
        );
      }
      final result = await AuthApi.instance.loginWithGoogle(
        idToken: idToken,
        credential: idToken,
      );
      if (!mounted) return;
      AppToast.success(
        context,
        result.message?.isNotEmpty == true
            ? result.message!
            : '${s.welcome}, ${result.user.displayName}',
      );
      _goHome();
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, context.s.googleSignInFailed);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final busy = _loading || _googleLoading;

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
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Align(
                        alignment: Alignment.centerRight,
                        child: ThemeModeDropdown(),
                      ),
                      const SizedBox(height: 24),
                      const AppLogoMark(size: 56),
                      const SizedBox(height: 10),
                      Text(
                        s.appName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          color: p.brand700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.tagline,
                        textAlign: TextAlign.center,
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
                              s.welcome,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.signInSubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: s.email,
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.mail_outline_rounded,
                            ),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: s.password,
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
                                onPressed: busy
                                    ? null
                                    : () {
                                        AppToast.info(
                                          context,
                                          s.resetLinkSent,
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
                                child: Text(
                                  s.forgotPassword,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            AppButton(
                              label: _loading ? s.signingIn : s.signIn,
                              onPressed: busy ? null : _signIn,
                            ),
                            const SizedBox(height: 10),
                            const OrDivider(),
                            const SizedBox(height: 10),
                            AppButton(
                              label: _googleLoading
                                  ? s.googleShort
                                  : s.continueGoogle,
                              onPressed: busy || !_googleReady
                                  ? null
                                  : _signInWithGoogle,
                              variant: AppButtonVariant.outline,
                            ),
                            const SizedBox(height: 10),
                            AppButton(
                              label: s.continueGuest,
                              onPressed: busy ? null : _goHome,
                              variant: AppButtonVariant.outline,
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: busy
                                  ? null
                                  : () {
                                      Navigator.of(context)
                                          .pushNamed(AppRoutes.register);
                                    },
                              child: Text.rich(
                                TextSpan(
                                  text: s.newHere,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: s.createAccount,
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
