class Student {
  final String id;
  final String nis;
  final String name;
  final String className;
  final String gender;
  final String phone;
  final String address;
  final bool faceRegistered;
  final double attendanceRate;

  const Student({
    required this.id,
    required this.nis,
    required this.name,
    required this.className,
    required this.gender,
    required this.phone,
    required this.address,
    required this.faceRegistered,
    required this.attendanceRate,
  });

  String get initials {
    final parts = name.split(' ');
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'.toUpperCase();
  }

  Student copyWith({
    String? id,
    String? nis,
    String? name,
    String? className,
    String? gender,
    String? phone,
    String? address,
    bool? faceRegistered,
    double? attendanceRate,
  }) {
    return Student(
      id: id ?? this.id,
      nis: nis ?? this.nis,
      name: name ?? this.name,
      className: className ?? this.className,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      faceRegistered: faceRegistered ?? this.faceRegistered,
      attendanceRate: attendanceRate ?? this.attendanceRate,
    );
  }
}
