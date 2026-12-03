<div align="center">

<img src="docs/banner.png" alt="Want To Go — Rencanakan perjalanan impianmu, simpan setiap kenangannya." width="100%" />

<br/>

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Backend-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![OpenStreetMap](https://img.shields.io/badge/OpenStreetMap-Places-7EBC6F?style=for-the-badge&logo=openstreetmap&logoColor=white)](https://www.openstreetmap.org)

**[Fitur](#-fitur-utama)** · **[Tampilan](#-tampilan-aplikasi)** · **[Arsitektur](#-arsitektur)** · **[Memulai](#-memulai)** · **[Roadmap](#-roadmap)**

</div>

---

## 📖 Tentang

**Want To Go** adalah aplikasi perencana perjalanan pribadi yang menemani seluruh siklus sebuah trip, mulai dari *"suatu hari aku ingin ke sana"* sampai *"ini kenangan dari perjalanan itu"*.

Simpan tempat impian, tetapkan tanggal dan budget, susun daftar aktivitas, lalu pantau semuanya lewat kalender dan hitung mundur. Setelah pulang, abadikan perjalanan dengan rating, catatan, dan foto.

> 💡 Banyak orang punya daftar tempat impian, tapi jarang yang benar-benar pergi ke sana. Want To Go mengubah daftar itu menjadi **rencana yang terjadwal**.

---

## ✨ Fitur Utama

<table>
  <tr>
    <td width="50%" valign="top">

### 🗓️ Kalender Perjalanan
Lihat semua rencana dalam tampilan bulanan, 2 mingguan, atau mingguan. Penanda warna membedakan rencana (🔵) dan perjalanan selesai (🟢). Kamu juga bisa menambah destinasi langsung dari tanggal di kalender dan melihat ringkasan per bulan.

</td>
    <td width="50%" valign="top">

### ⏳ Hitung Mundur & Pengingat
Beranda menampilkan perjalanan terdekat: *"Besok"*, *"3 hari lagi"*, *"5 jam lagi"*. Kalau keberangkatan tinggal 24 jam lagi atau kurang, kartunya berubah menjadi pengingat supaya kamu tidak lupa.

</td>
  </tr>
  <tr>
    <td valign="top">

### 🗺️ Peta & Pencarian Tempat
Cari destinasi di seluruh dunia dengan **OpenStreetMap Nominatim**, lalu lihat semua destinasimu di **peta interaktif** dengan filter Planned / Completed.

</td>
    <td valign="top">

### ✅ Things To Do & Berbagi
Setiap destinasi punya checklist aktivitasnya sendiri. Bagikan rencana lengkap ke WhatsApp atau aplikasi lain dengan satu ketukan.

</td>
  </tr>
  <tr>
    <td valign="top">

### 💰 Budget Insights
Atur budget dengan nilai preset atau custom, lalu lihat pola pengeluaran perjalananmu dalam grafik interaktif.

</td>
    <td valign="top">

### 📸 Kenangan Perjalanan
Tandai trip sebagai selesai, beri rating ⭐, tulis catatan, dan unggah foto. Semuanya tersimpan di halaman **History**.

</td>
  </tr>
  <tr>
    <td valign="top">

### 🌗 Tema Terang & Gelap
Pilih mode Light, Dark, atau ikuti pengaturan sistem. Pilihanmu tersimpan otomatis.

</td>
    <td valign="top">

### 🔐 Akun & Profil
Registrasi dan login aman dengan Supabase Auth, ditambah profil dengan username unik.

</td>
  </tr>
</table>

---

## 📱 Tampilan Aplikasi

<div align="center">

| Login | Home | Kalender |
| :---: | :---: | :---: |
| <img src="docs/screenshots/login.png" width="230" /> | <img src="docs/screenshots/home.png" width="230" /> | <img src="docs/screenshots/calendar.png" width="230" /> |
| **Tambah Destinasi** | **Detail Destinasi** | **History** |
| <img src="docs/screenshots/add-destination.png" width="230" /> | <img src="docs/screenshots/detail.png" width="230" /> | <img src="docs/screenshots/history.png" width="230" /> |
| **Budget Insights** | **Settings** | |
| <img src="docs/screenshots/budget-insights.png" width="230" /> | <img src="docs/screenshots/settings.png" width="230" /> | |

</div>

---

## 🏗️ Arsitektur

Want To Go memakai arsitektur berlapis yang sederhana. **Pages** (UI) tidak memanggil backend secara langsung, tetapi lewat **Services** sebagai satu pintu akses data.

```mermaid
flowchart LR
    subgraph App["📱 Flutter App"]
        UI["Pages<br/>(Home, Calendar, Detail, ...)"]
        W["Widgets<br/>(PlaceSearchField)"]
        S["Services<br/>(Auth, Destination, Location)"]
        U["Utils<br/>(destination_dates)"]
        P["Providers<br/>(Theme)"]
    end

    UI --> W
    UI --> S
    UI --> U
    UI --> P
    S -->|Auth · Postgres · Storage| SB[("☁️ Supabase")]
    S -->|Geocoding| OSM["🗺️ OpenStreetMap<br/>Nominatim"]
    P -->|preferensi tema| SP[("💾 SharedPreferences")]
```

### Model Data

```mermaid
erDiagram
    PROFILES ||--o{ DESTINATIONS : memiliki
    DESTINATIONS ||--o{ ACTIVITIES : berisi

    PROFILES {
        uuid user_id PK
        text full_name
        text username
        text email
        text gender
        timestamptz username_changed_at
        int username_change_count
    }
    DESTINATIONS {
        uuid id PK
        uuid user_id FK
        text place_name
        text address
        float latitude
        float longitude
        date visit_date
        timestamptz visit_datetime
        numeric budget
        text memo
        text status "planned | completed"
        int rating
        text completed_note
        text completed_photo_url
        timestamptz completed_at
    }
    ACTIVITIES {
        uuid id PK
        uuid destination_id FK
        text title
        int sort_order
        bool is_completed
    }
```

---

## 🛠️ Tech Stack

| Lapisan | Teknologi | Kegunaan |
| --- | --- | --- |
| **Framework** | [Flutter](https://flutter.dev) · Dart 3 | UI lintas platform |
| **Backend** | [Supabase](https://supabase.com) | Auth, database Postgres, storage foto |
| **Lokasi** | [OpenStreetMap Nominatim](https://nominatim.org) | Pencarian tempat & koordinat |
| **Kalender** | [`table_calendar`](https://pub.dev/packages/table_calendar) | Tampilan kalender perjalanan |
| **Peta** | [`flutter_map`](https://pub.dev/packages/flutter_map) | Peta interaktif berbasis OpenStreetMap |
| **Berbagi** | [`share_plus`](https://pub.dev/packages/share_plus) | Share sheet bawaan sistem |
| **Grafik** | [`fl_chart`](https://pub.dev/packages/fl_chart) | Visualisasi budget |
| **Penyimpanan lokal** | [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Preferensi tema |
| **Media** | [`image_picker`](https://pub.dev/packages/image_picker) | Unggah foto kenangan |
| **Format** | [`intl`](https://pub.dev/packages/intl) | Format tanggal & mata uang Rupiah |

---

## 🚀 Memulai

### Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.x
- Akun [Supabase](https://supabase.com) (paket gratis sudah cukup)

### 1. Clone & install

```bash
git clone https://github.com/willsyh/want-to-go.git
cd want-to-go
flutter pub get
```

### 2. Siapkan Supabase

1. Buat project baru di [Supabase Dashboard](https://supabase.com/dashboard).
2. Buat tabel `profiles`, `destinations`, dan `activities` sesuai [Model Data](#model-data) di atas.
3. Aktifkan **Row Level Security** agar setiap pengguna hanya bisa mengakses datanya sendiri (`user_id = auth.uid()`).
4. Buat bucket storage bernama **`destination-memories`** untuk foto kenangan.
5. Salin **Project URL** dan **anon public key** dari *Project Settings → API* ke [`lib/services/supabase_service.dart`](lib/services/supabase_service.dart).

### 3. Jalankan

```bash
flutter run              # perangkat default
flutter run -d windows   # desktop Windows
flutter build apk        # APK Android
```

---

## 🧪 Testing

```bash
flutter test                    # unit & widget test
flutter test integration_test   # integration test end-to-end Sprint 1
```

Hasil pengujian Sprint 1 terdokumentasi di [`TESTING_SPRINT_1.md`](TESTING_SPRINT_1.md) dan [`TESTING_SPRINT_1_FEMALE.md`](TESTING_SPRINT_1_FEMALE.md): **18 skenario**, mulai dari registrasi sampai Budget Insights.

---

## 📂 Struktur Project

```
lib/
├── main.dart                  # Entry point, routing & tema
├── pages/                     # Layar aplikasi
│   ├── home_page.dart             · Upcoming plans & hitung mundur
│   ├── calendar_page.dart         · Kalender perjalanan
│   ├── map_page.dart              · Peta semua destinasi
│   ├── add_destination_page.dart  · Form destinasi baru
│   ├── destination_detail_page.dart · Detail, edit & selesaikan trip
│   ├── history_page.dart          · Kenangan perjalanan
│   ├── budget_insights_page.dart  · Grafik budget
│   └── settings_page.dart         · Tema & akun
├── services/                  # Akses Supabase & API eksternal
├── providers/                 # State management (tema)
├── theme/                     # Palet warna & ThemeData
├── utils/                     # Helper tanggal
└── widgets/                   # Komponen UI reusable
```

---

## 🗺️ Roadmap

- [x] Registrasi, login & profil pengguna
- [x] Pencarian tempat dengan OpenStreetMap
- [x] Buat, edit & selesaikan destinasi
- [x] Things to do per destinasi
- [x] Rating, catatan & foto kenangan
- [x] History & Budget Insights
- [x] Tema Light / Dark / System
- [x] Kalender perjalanan dengan ringkasan bulanan
- [x] Hitung mundur & pengingat di beranda
- [x] Peta interaktif semua destinasi
- [x] Berbagi rencana perjalanan dengan teman
- [x] Dukungan Android & iOS
- [ ] Notifikasi push sebelum keberangkatan
- [ ] Perjalanan multi-hari (tanggal mulai–selesai)

---

## 🤝 Kontribusi

Kontribusi sangat terbuka! Alur kerja project ini:

1. Buat branch dari `main` dengan format **`WAN-<nomor>-<deskripsi>`**, contoh: `WAN-6-Notifikasi`.
2. Commit perubahan dengan pesan yang jelas.
3. Pastikan `flutter analyze` dan `flutter test` lolos.
4. Buka Pull Request ke `main`.

---

<div align="center">

**Want To Go** — dibuat dengan 💙 menggunakan Flutter oleh [@willsyh](https://github.com/willsyh)

<sub>Kalau project ini bermanfaat, beri ⭐ di repository ini!</sub>

</div>
