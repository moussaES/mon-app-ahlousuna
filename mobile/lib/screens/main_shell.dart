import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'collectes_screen.dart';
import 'evenements_screen.dart';
import 'home_screen.dart';
import 'membres_screen.dart';

class MainShell extends StatefulWidget {
  final VoidCallback onLogout;
  const MainShell({super.key, required this.onLogout});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _goToTab(int idx) => setState(() => _index = idx);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onLogout: widget.onLogout, onSwitchTab: _goToTab),
      const CollectesScreen(),
      const EvenementsScreen(),
      const MembresScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goToTab,
          backgroundColor: AppColors.surface,
          indicatorColor: Colors.transparent,
          height: 68,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: Color(0xFF5E6460)),
              selectedIcon: Icon(Icons.home_outlined, color: AppColors.primary),
              label: 'Accueil',
            ),
            NavigationDestination(
              icon: Icon(Icons.credit_card_outlined, color: Color(0xFF5E6460)),
              selectedIcon: Icon(Icons.credit_card_outlined, color: AppColors.primary),
              label: 'Collectes',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined, color: Color(0xFF5E6460)),
              selectedIcon: Icon(Icons.calendar_today_outlined, color: AppColors.primary),
              label: 'Événements',
            ),
            NavigationDestination(
              icon: Icon(Icons.group_outlined, color: Color(0xFF5E6460)),
              selectedIcon: Icon(Icons.group_outlined, color: AppColors.primary),
              label: 'Membres',
            ),
          ],
        ),
      ),
    );
  }
}
