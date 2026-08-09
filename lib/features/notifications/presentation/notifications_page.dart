import 'package:flutter/material.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/commerce_models.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<AppNotification> _items = const [];
  int _unread = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final s = context.s;
    if (!AuthApi.instance.isLoggedIn) {
      setState(() {
        _loading = false;
        _error = s.signInNotifications;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await NotificationsApi.instance.fetch();
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _unread = result.unreadCount;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.s.errorGeneric;
      });
    }
  }

  Future<void> _markAll() async {
    try {
      await NotificationsApi.instance.markAllRead();
      await _load();
      if (mounted) AppToast.success(context, context.s.markedAllRead);
    } on ApiException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    }
  }

  Future<void> _open(AppNotification n) async {
    if (!n.read) {
      try {
        await NotificationsApi.instance.markRead(n.id);
      } catch (_) {}
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_rounded,
                          color: p.textPrimary),
                    ),
                    Expanded(
                      child: Text(
                        s.notifications,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    if (_unread > 0)
                      TextButton(
                        onPressed: _markAll,
                        child: Text(
                          s.readAll,
                          style: TextStyle(color: p.brand600, fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: p.brand600,
                          strokeWidth: 2,
                        ),
                      )
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_error!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: p.textSecondary)),
                                  const SizedBox(height: 12),
                                  TextButton(
                                    onPressed: _load,
                                    child: Text(s.retry),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: _items.isEmpty
                                ? ListView(
                                    children: [
                                      const SizedBox(height: 80),
                                      Icon(Icons.notifications_none_rounded,
                                          size: 40, color: p.textMuted),
                                      const SizedBox(height: 12),
                                      Center(
                                        child: Text(
                                          s.noNotifications,
                                          style: TextStyle(color: p.textMuted),
                                        ),
                                      ),
                                    ],
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 0, 16, 24),
                                    itemCount: _items.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, i) {
                                      final n = _items[i];
                                      return GestureDetector(
                                        onTap: () => _open(n),
                                        child: GlassPanel(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                n.read
                                                    ? Icons
                                                        .notifications_outlined
                                                    : Icons.notifications_active,
                                                color: n.read
                                                    ? p.textMuted
                                                    : p.brand600,
                                                size: 22,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      n.title,
                                                      style: TextStyle(
                                                        fontWeight: n.read
                                                            ? FontWeight.w500
                                                            : FontWeight.w700,
                                                        color: p.textPrimary,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    if (n.body.isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        n.body,
                                                        style: TextStyle(
                                                          color:
                                                              p.textSecondary,
                                                          fontSize: 13,
                                                          height: 1.35,
                                                        ),
                                                      ),
                                                    ],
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
            ],
          ),
        ),
      ),
    );
  }
}
