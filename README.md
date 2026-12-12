# TemanAngka (Rust)

TemanAngka by EshanRayyan — latihan berhitung anak (tambah, kurang, kali, bagi sampai 170), dibangun ulang dengan **Rust** (core + runtime) dan Tauri v2 untuk iOS & Android.

## Fitur
- 5 mode latihan: perkalian, penjumlahan, pengurangan, pembagian, campuran.
- Level bertingkat (simpanan, pinjam, pasangan 10, bekal perkalian silang).
- Petunjuk & langkah penyelesaian dihitung di Rust.
- Nilai mandiri 0–100 (benar pada percobaan pertama tanpa petunjuk).
- Daftar ulang soal yang belum dikuasai.
- Profil per anak (nama panggilan + PIN 6 digit, di-hash SHA-256 ber-salt), riwayat offline di penyimpanan aplikasi.
- Tanpa iklan, tanpa internet, tanpa akun Google.

## Aset
- `ui/assets/character.png` — maskot dari gambar anak (latar dihapus).
- `ui/assets/numbers.png`, `ui/assets/example.png` — kartu bantu 1–10 dan contoh 1 + 2 = 3.
- Ikon aplikasi dibuat dari maskot yang sama (`src-tauri/icons/`).

## Struktur
- `src-tauri/src/lib.rs` — logika inti (soal, petunjuk, solusi, profil, riwayat) + unit test.
- `src-tauri/src/main.rs` — entry point desktop.
- `ui/` — antarmuka (HTML/CSS/JS) yang dipanggil dari WebView, semua logika via `invoke`.
- `.github/workflows/android.yml` — APK (debug-signed, bisa langsung dipasang) + APK release unsigned.
- `.github/workflows/ios.yml` — IPA unsigned (untuk uji coba via SideStore/TrollStore/Xcode).

## Build
```bash
# Desktop (untuk tes cepat)
cargo tauri dev

# Android
cargo tauri android init
cargo tauri android build --target aarch64 --debug

# iOS
cargo tauri ios init
# xcodebuild tanpa tanda tangan (lihat .github/workflows/ios.yml)
```

## Cara pasang di iPhone (IPA unsigned)
IPA unsigned perlu ditandatangani ulang:
- **SideStore/AltStore**: tanda tangani dengan Apple ID (7 hari perpanjangan).
- **TrollStore** (jailbreak roothide): pasang langsung.
- **Xcode**: buka `src-tauri/gen/apple` di macOS dan build dengan Development Team sendiri.

## Uji logika Rust
```bash
cd src-tauri && cargo test
```
