import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/settings_controller.dart';
import '../screens/inventory/inventory_screen.dart';
import '../screens/map/map_hub_screen.dart';
import '../screens/progress/progress_screen.dart';
import '../screens/study/study_screen.dart';
import '../services/sfx.dart';
import '../utils/color_utils.dart';
import '../widgets/settings_sheet.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int _index = 0;
  late final AnimationController _animationController;
  late final SettingsController _settings;

  final _pages = const [
    MapHubScreen(),
    InventoryScreen(),
    StudyScreen(),
    ProgressScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _settings = SettingsController();
    _animationController = AnimationController(vsync: this, duration: 300.ms)
      ..value = 1.0;
    Sfx.init().then((_) {
      if (_settings.musicEnabled) {
        Sfx.playAmbient();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    Sfx.stopAmbient();
    super.dispose();
  }

  void _onTabTapped(int index) {
    _animationController.forward(from: 0.0);
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories, size: isDesktop ? 32 : 28),
            SizedBox(width: isDesktop ? 16 : 12),
            Text(
              'EPHESIANS QUEST',
              style: GoogleFonts.cinzelDecorative(
                fontWeight: FontWeight.w700,
                fontSize: isDesktop ? 24 : 20,
                letterSpacing: 2,
                fontFeatures: const [
                  FontFeature.disable('kern'),
                ],
              ),
            )
          ],
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _animationController,
        child: _pages[_index],
      ),
      bottomNavigationBar:
          isDesktop ? _buildDesktopNavigation() : _buildMobileNavigation(),
    );
  }

  Widget _buildMobileNavigation() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: faded(Colors.brown[800]!, 0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabTapped,
        backgroundColor: const Color(0xFF8A6B3D),
        indicatorColor: const Color(0xFF6B4F2D),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Journey',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Study',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8A6B3D),
        boxShadow: [
          BoxShadow(
            color: faded(Colors.brown[800]!, 0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            DesktopNavItem(
              icon: Icons.explore,
              label: 'Journey',
              isSelected: _index == 0,
              onTap: () => _onTabTapped(0),
            ),
            DesktopNavItem(
              icon: Icons.workspace_premium,
              label: 'Rewards',
              isSelected: _index == 1,
              onTap: () => _onTabTapped(1),
            ),
            DesktopNavItem(
              icon: Icons.menu_book,
              label: 'Study',
              isSelected: _index == 2,
              onTap: () => _onTabTapped(2),
            ),
            DesktopNavItem(
              icon: Icons.insights,
              label: 'Progress',
              isSelected: _index == 3,
              onTap: () => _onTabTapped(3),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SettingsSheet(),
    );
    if (!mounted) return;
    if (_settings.musicEnabled) {
      await Sfx.playAmbient();
    } else {
      await Sfx.stopAmbient();
    }
  }
}

class DesktopNavItem extends StatelessWidget {
  const DesktopNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6B4F2D) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
