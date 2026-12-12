# Teman Angka — Native + Rust

Aplikasi latihan berhitung anak (tambah, kurang, kali, bagi sampai 170) dengan desain **3D glossy toy-like** dan maskot burung hantu **Kiko**.

- **Core: Rust murni** (`core/`) — pembangkit soal, petunjuk, langkah penyelesaian, profil PIN (SHA-256 + salt), skor, dan riwayat. Diekspos ke Swift dan Kotlin lewat **UniFFI**.
- **iOS: SwiftUI** (`ios/`), tanpa WebView.
- **Android: Jetpack Compose** (`android/`), tanpa WebView.
- Tanpa internet, tanpa iklan, tanpa akun. Data tersimpan di direktori aplikasi.

## Struktur
```
core/              crate Rust (lib + uniffi-bindgen), unit test
ios/               TemanAngkaApp, SwiftUI screens, Assets.xcassets, project.yml (xcodegen)
android/           Gradle + Compose app
.github/workflows  build APK & IPA unsigned
```

## Alur layar
Splash → Login (nama + PIN) → Beranda (4 kategori, misi harian, statistik) → Pilih level → Kuis (papan soal, petunjuk Kiko, keypad) → Hasil (maskot selebrasi, nilai, catatan soal) → Riwayat (grafik + ekspor CSV/JSON) → Panduan.

## Build
```bash
# core
cd core && cargo test

# Android
cargo ndk -t arm64-v8a -o ../android/app/src/main/jniLibs build --release
cargo run --features cli --bin uniffi-bindgen -- generate --library target/release/libteman_angka_core.so \
  --language kotlin --out-dir ../android/app/src/main/java --no-format
cd ../android && ./gradlew assembleDebug

# iOS
cargo build --release --target aarch64-apple-ios
cargo run --features cli --bin uniffi-bindgen -- generate --library target/release/libteman_angka_core.dylib \
  --language swift --out-dir ../ios/Generated --no-format
cd ../ios && xcodegen generate && xcodebuild -scheme TemanAngka -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
```

## Desain
Palet langit `#4FC3F7 → #81D4FA → #E1F5FE`, tombol 3D hijau/oranye/biru/ungu, kartu putih radius 24, font rounded tebal. Aset maskot dan sprite angka ada di `ios/TemanAngka/Assets.xcassets` dan `android/app/src/main/res/drawable`.
