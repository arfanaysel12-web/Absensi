import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../providers/attendance_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/gradient_avatar.dart';

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nisController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  String _className = 'X RPL 1';
  String _gender = 'Laki-laki';

  @override
  void dispose() {
    _nameController.dispose();
    _nisController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();

    final student = Student(
      id: 's${DateTime.now().millisecondsSinceEpoch}',
      nis: _nisController.text.trim(),
      name: name,
      className: _className,
      gender: _gender,
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      faceRegistered: false,
      attendanceRate: 1.0,
    );

    context.read<AttendanceProvider>().addStudent(student);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Siswa "$name" berhasil ditambahkan'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Siswa'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
          children: [
            Center(
              child: GradientAvatar(initials: '?', size: 84, fontSize: 30),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Foto profil akan diambil saat pendaftaran wajah',
                style: TextStyle(fontSize: 11.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45)),
              ),
            ),
            const SizedBox(height: 22),
            _label('Nama Lengkap'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              validator: (v) => v == null || v.trim().length < 3 ? 'Nama minimal 3 karakter' : null,
              decoration: const InputDecoration(hintText: 'cth. Arfan Aysel', prefixIcon: Icon(Icons.person_outline_rounded, size: 20)),
            ),
            const SizedBox(height: 15),
            _label('NIS (Nomor Induk Siswa)'),
            TextFormField(
              controller: _nisController,
              keyboardType: TextInputType.number,
              validator: (v) => v == null || v.trim().isEmpty ? 'NIS wajib diisi' : null,
              decoration: const InputDecoration(hintText: 'cth. 2210016', prefixIcon: Icon(Icons.badge_outlined, size: 20)),
            ),
            const SizedBox(height: 15),
            _label('Kelas'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['X RPL 1', 'X RPL 2', 'XI RPL 1', 'XI RPL 2'].map((c) => _selectable(c, _className == c)).toList(),
            ),
            const SizedBox(height: 15),
            _label('Jenis Kelamin'),
            Row(
              children: [
                Expanded(child: _selectable('Laki-laki', _gender == 'Laki-laki')),
                const SizedBox(width: 8),
                Expanded(child: _selectable('Perempuan', _gender == 'Perempuan')),
              ],
            ),
            const SizedBox(height: 15),
            _label('No. HP Orang Tua'),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'cth. 0812-3456-7890', prefixIcon: Icon(Icons.phone_iphone_rounded, size: 20)),
            ),
            const SizedBox(height: 15),
            _label('Alamat'),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Alamat tempat tinggal', prefixIcon: Icon(Icons.location_on_outlined, size: 20)),
            ),
            const SizedBox(height: 26),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded, size: 19),
              label: const Text('Simpan Data Siswa'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.75))),
    );
  }

  Widget _selectable(String label, bool selected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          if (label.contains('RPL')) {
            _className = label;
          } else {
            _gender = label;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : Theme.of(context).inputDecorationTheme.fillColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? Colors.transparent : AppColors.navy900.withValues(alpha: 0.07)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.white : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}
