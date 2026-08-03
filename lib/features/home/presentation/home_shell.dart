import 'package:flutter/material.dart';
import 'package:elibra_app/features/home/presentation/home_page.dart';
import 'package:elibra_app/shared/widgets/bottom_nav.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  HomeTab _tab = HomeTab.home;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _tab.index,
                children: const [
                  HomePage(),
                  _PlaceholderTab(title: 'Explore', subtitle: 'Browse trending titles'),
                  _PlaceholderTab(title: 'My Library', subtitle: 'Loans and saved books'),
                  _PlaceholderTab(title: 'Profile', subtitle: 'Account and themes'),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: BottomNavBar(
                  active: _tab,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(fontSize: 14, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
