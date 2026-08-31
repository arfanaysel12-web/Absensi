import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/attendance_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/student_tile.dart';
import 'add_student_screen.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();
    final results = provider.filteredStudents;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Data Siswa', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 22)),
                        const SizedBox(height: 3),
                        Text(
                          '${provider.students.length} siswa terdaftar',
                          style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5), fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      PageRouteBuilder(
                        transitionDuration: const Duration(milliseconds: 380),
                        pageBuilder: (_, _, _) => const AddStudentScreen(),
                        transitionsBuilder: (_, animation, _, child) {
                          return SlideTransition(
                            position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                            child: FadeTransition(opacity: animation, child: child),
                          );
                        },
                      ),
                    ),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [BoxShadow(color: AppColors.blue600.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.white, size: 21),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
              child: TextField(
                controller: _searchController,
                onChanged: provider.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari nama, NIS, atau kelas...',
                  prefixIcon: Icon(Icons.search_rounded, size: 21, color: Theme.of(context).colorScheme.primary),
                  suffixIcon: provider.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded, size: 18, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.4)),
                          onPressed: () {
                            _searchController.clear();
                            provider.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                itemCount: provider.classNames.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final name = provider.classNames[index];
                  return _classChip(name, provider.classFilter == name);
                },
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: results.isEmpty
                    ? _emptyState()
                    : RefreshIndicator(
                        key: ValueKey('${provider.classFilter}_${provider.searchQuery}'),
                        color: AppColors.blue600,
                        onRefresh: () async => Future.delayed(const Duration(milliseconds: 400)),
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 350 + index * 30),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Transform.translate(
                                  offset: Offset(0, 20 * (1 - value)),
                                  child: Opacity(opacity: value, child: child),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 11),
                                child: StudentTile(
                                  student: results[index],
                                  onTap: () {
                                    FocusScope.of(context).unfocus();
                                    Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => StudentDetailScreen(studentId: results[index].id),
                                    ));
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _classChip(String name, bool selected) {
    return GestureDetector(
      onTap: () => context.read<AttendanceProvider>().setClassFilter(name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : (Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : AppColors.white),
          borderRadius: BorderRadius.circular(13),
          boxShadow: selected ? [BoxShadow(color: AppColors.blue600.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))] : [],
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? AppColors.white : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.65),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search_rounded, size: 64, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.25)),
          const SizedBox(height: 14),
          Text('Siswa tidak ditemukan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6))),
          const SizedBox(height: 5),
          Text('Coba kata kunci lain atau ganti filter kelas', style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45))),
        ],
      ),
    );
  }
}


