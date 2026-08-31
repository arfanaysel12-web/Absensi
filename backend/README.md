# Attendify Backend — REST API PHP + MySQL

## Struktur

```
backend/
├── api/                  # Endpoint REST (JSON)
│   ├── login.php             POST   login user -> token
│   ├── dashboard.php         GET    statistik per role
│   ├── students.php          GET    daftar siswa (+search & filter kelas)
│   │                         POST   tambah siswa (+kartu otomatis)
│   ├── student_detail.php    GET    detail siswa + rekap + riwayat
│   │                         PUT    edit siswa
│   │                         DELETE hapus siswa (cascade)
│   ├── attendance.php        GET    absensi satu tanggal
│   │                         POST   check-in (student_id / card_code)
│   ├── history.php           GET    riwayat absensi (filter lengkap)
│   └── scan_card.php         POST   scan QR kartu pelajar + auto check-in
├── config/               # config.php, database.php (PDO), cors.php
├── helpers/              # response.php (envelope JSON), validation.php
├── models/               # User, Student, Attendance, Setting (prepared statements)
└── database/
    └── db_attendify.sql  # Schema 7 tabel + FK + seed data
```

## Setup XAMPP / Laragon

1. Import database:
   - Buka **phpMyAdmin** -> Import -> pilih `backend/database/db_attendify.sql`
   - Atau via terminal:
     ```
     C:\xampp\mysql\bin\mysql.exe -u root < backend\database\db_attendify.sql
     ```

2. Akses API — pilih salah satu:
   - **Apache**: salin folder `backend` ke `C:\xampp\htdocs\attendify_backend`,
     lalu API tersedia di `http://localhost/attendify_backend/api/...`
   - **PHP built-in server** (dari folder project):
     ```
     C:\xampp\php\php.exe -S 0.0.0.0:8090 -t backend
     ```
     API tersedia di `http://localhost:8090/api/...`

3. Sesuaikan `lib/config/app_config.dart` di Flutter dengan URL di atas.
   Untuk **emulator Android**, ganti `localhost` menjadi `10.0.2.2`.

## Akun Demo

| Role  | Email                    | Password  |
|-------|--------------------------|-----------|
| Admin | admin@attendify.sch.id   | admin123  |
| Guru  | guru@attendify.sch.id    | guru123   |
| Siswa | siswa@attendify.sch.id   | siswa123  |

Kartu pelajar contoh: `ATD-2210001` s/d `ATD-2210015`
(kartu `ATD-2210005` nonaktif, `ATD-2210011` hilang — untuk test error).

## Catatan

- Semua query memakai **prepared statement** (PDO) dan input divalidasi.
- Envelope response konsisten: `{success, message, data, errors}`.
- Login mengembalikan token Bearer (masa aktif 24 jam, kolom `users.api_token`).
- Check-in otomatis menentukan status `hadir`/`terlambat` berdasarkan setting
  `check_in_time` pada tabel `settings`.
