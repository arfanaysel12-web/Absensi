import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/bottom_nav_bar.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'students_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  bool _scanActive = false;

  @override
  void initState() {
    super.initState();
    // Tarik data dari REST API (fallback ke dummy bila backend mati).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AttendanceProvider>().syncFromApi();
    });
  }


  List<BottomNavItem> _items(bool isStudent) {
    if (isStudent) {
      return const [
        BottomNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Beranda', index: 0),
        BottomNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: 'Riwayat', index: 1),
        BottomNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profil', index: 2),
      ];
    }
    return const [
      BottomNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Beranda', index: 0),
      BottomNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: 'Riwayat', index: 1),
      BottomNavItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: 'Siswa', index: 2),
      BottomNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profil', index: 3),
    ];
  }

  Widget _pageFor(int index, bool isStudent) {
    final pages = isStudent
        ? [const DashboardScreen(), const HistoryScreen(), const ProfileScreen()]
        : [const DashboardScreen(), const HistoryScreen(), const StudentsScreen(), const ProfileScreen()];
    return pages[index];
  }

  void _openScan() async {
    setState(() => _scanActive = true);
    await Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => const ScanScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
                  .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          );
        },
      ),
    );
    if (mounted) setState(() => _scanActive = false);
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = context.watch<AuthProvider>().isStudent;
    final items = _items(isStudent);

    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.topCenter,
            children: [...previousChildren, ?currentChild],
          );
        },
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _pageFor(_currentIndex, isStudent),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        items: items,
        scanActive: _scanActive,
        onTap: (index) => setState(() => _currentIndex = index),
        onScanTap: _openScan,
      ),
    );
  }
}


