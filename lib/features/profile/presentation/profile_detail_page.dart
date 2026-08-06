import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

class ProfileDetailPage extends StatefulWidget {
  const ProfileDetailPage({super.key});

  @override
  State<ProfileDetailPage> createState() => _ProfileDetailPageState();
}

class _ProfileDetailPageState extends State<ProfileDetailPage> {
  final _auth = AuthApi.instance;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuth);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    super.dispose();
  }

  void _onAuth() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (!_auth.isLoggedIn) {
      AppToast.error(context, 'Please sign in first');
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      }
      return;
    }

    setState(() => _loading = true);
    AppToast.loading(context, 'Loading profile…');
    try {
      final user = await _auth.me();
      if (!mounted) return;
      if (user != null) {
        AppToast.success(context, 'Profile loaded');
      } else {
        AppToast.error(context, 'No profile data returned');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, 'Failed to load profile');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    AppToast.loading(context, 'Signing out…');
    try {
      await _auth.logout();
      if (!mounted) return;
      AppToast.success(context, 'Signed out');
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, 'Sign out failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = _auth.currentUser;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
                    ),
                    Expanded(
                      child: Text(
                        'Profile details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _loading ? null : _load,
                      icon: _loading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.brand600,
                              ),
                            )
                          : Icon(Icons.refresh_rounded, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: user == null
                    ? Center(
                        child: _loading
                            ? CircularProgressIndicator(color: p.brand600)
                            : Text(
                                'No user data',
                                style: TextStyle(color: p.textSecondary),
                              ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                        children: [
                          Center(
                            child: Container(
                              width: 84,
                              height: 84,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [p.brand400, p.brand600],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.glow,
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Text(
                                user.initial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            user.displayName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.email,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          GlassPanel(
                            borderRadius: BorderRadius.circular(20),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            child: Column(
                              children: [
                                _InfoRow(label: 'User ID', value: user.id),
                                _InfoRow(label: 'Name', value: user.name ?? '—'),
                                _InfoRow(label: 'Email', value: user.email),
                                _InfoRow(
                                  label: 'Status',
                                  value: user.status?.isNotEmpty == true
                                      ? user.status!
                                      : '—',
                                ),
                                _InfoRow(
                                  label: 'Role',
                                  value: user.roleName?.isNotEmpty == true
                                      ? user.roleName!
                                      : (user.roleId ?? '—'),
                                ),
                                _InfoRow(
                                  label: 'Subscription',
                                  value: user.userSubscribe ? 'Active' : 'None',
                                ),
                                _InfoRow(
                                  label: 'Trial ends',
                                  value: _fmt(user.trialEndsAt),
                                ),
                                _InfoRow(
                                  label: 'Email verified',
                                  value: _fmt(user.emailVerifiedAt),
                                ),
                                _InfoRow(
                                  label: 'Last seen',
                                  value: _fmt(user.lastSeenAt),
                                ),
                                _InfoRow(
                                  label: 'Member since',
                                  value: _fmt(user.createdAt),
                                ),
                                _InfoRow(
                                  label: 'Updated',
                                  value: _fmt(user.updatedAt),
                                ),
                                _InfoRow(
                                  label: 'Stripe customer',
                                  value: user.stripeCustomerId ?? '—',
                                ),
                                // _InfoRow(
                                //   label: 'PayWay',
                                //   value: user.paywayAccount ?? '—',
                                // ),
                                // _InfoRow(
                                //   label: 'Bakong',
                                //   value: user.bakongAccount ?? '—',
                                //   isLast: true,
                                // ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          AppButton(
                            label: 'Refresh profile',
                            onPressed: _loading ? null : _load,
                          ),
                          const SizedBox(height: 10),
                          AppButton(
                            label: 'Sign out',
                            variant: AppButtonVariant.outline,
                            onPressed: _loading ? null : _logout,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(String? value) {
    if (value == null || value.isEmpty || value == 'null') return '—';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final local = parsed.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 120,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, color: p.borderSoft),
      ],
    );
  }
}
