# 🌿 Segar POS — Flutter Project

Aplikasi kasir cold beverage lengkap, dibangun dengan Flutter (satu codebase untuk Android & iOS).

---

## 📋 Fitur Lengkap

| Halaman | Fitur |
|---|---|
| 🛒 **Penjualan** | Grid produk (foto real), keranjang, QRIS, struk cetak |
| 📊 **Dashboard** | KPI, chart trend, stok menipis, produk terlaris |
| 📦 **Inventaris** | Bahan Baku, Resep + HPP, Pembelian/PO, Stock Opname, Kartu Stok |
| 🥤 **Produk** | Tambah/edit/hapus produk, toggle aktif, kalkulasi margin |
| 📈 **Laporan** | Chart pendapatan, breakdown per produk, riwayat transaksi |
| ⚙️ **Pengaturan** | Profil toko, manajemen kasir, notifikasi |

---

## 🚀 Cara Setup

### 1. Install Flutter
```bash
# Download Flutter SDK dari https://flutter.dev
# Tambahkan ke PATH, lalu verifikasi:
flutter doctor
```

### 2. Clone / Extract project
```bash
cd segar_pos
```

### 3. Install dependencies
```bash
flutter pub get
```

### 4. Buat folder assets
```bash
mkdir -p assets/images
```

### 5. Run di emulator / device
```bash
# Android emulator
flutter run

# iOS simulator (Mac only)
flutter run -d ios

# Tablet / web (untuk tampilan desktop)
flutter run -d chrome
```

---

## 📦 Dependencies Utama

```yaml
provider: ^6.1.1          # State management
fl_chart: ^0.68.0          # Chart dashboard & laporan
cached_network_image: ^3.3.1 # Foto produk dari URL
qr_flutter: ^4.1.0         # QR code QRIS
google_fonts: ^6.2.1       # Font Outfit
sqflite: ^2.3.2            # Database lokal
pdf + printing             # Cetak struk PDF
```

---

## 🗂️ Struktur Project

```
lib/
├── main.dart                    # Entry point + App Shell + Sidebar
├── theme/
│   └── app_theme.dart           # Warna, font, tema global
├── models/
│   └── models.dart              # Semua model data
├── providers/
│   └── app_provider.dart        # State management + sample data
├── widgets/
│   └── shared_widgets.dart      # Komponen reusable
└── screens/
    ├── sales/
    │   ├── sales_screen.dart     # Grid produk + keranjang
    │   └── receipt_dialog.dart  # QRIS + struk
    ├── dashboard/
    │   └── dashboard_screen.dart
    ├── inventory/
    │   └── inventory_screen.dart # 5 tab lengkap
    ├── products/
    │   └── products_screen.dart
    ├── report/
    │   └── report_screen.dart
    └── settings/
        └── settings_screen.dart
```

---

## 📱 Target Device

Optimal untuk **tablet Android/iOS** (landscape mode, min width 768px).  
Juga bisa dijalankan di desktop (Windows/macOS/Linux) dan web.

---

## 🔧 Langkah Selanjutnya

1. **Database** — Ganti sample data di `app_provider.dart` dengan SQLite (`sqflite`)
2. **API** — Integrasikan dengan backend (REST API / Firebase)
3. **Print** — Aktifkan `bluetooth_print` untuk printer thermal
4. **Auth** — Tambahkan login screen per kasir
5. **Offline** — Data sudah lokal-first, tinggal sync ke cloud

---

*Built with Flutter 3.x · Dart 3.x · Material Design 3*
