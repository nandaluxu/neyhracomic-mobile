# NeyhraComic Mobile (Flutter + Rust)

Aplikasi Android native untuk platform baca komik **NeyhraComic** (`https://comic.neyhraplayground.my.id`) yang dibangun menggunakan **Flutter** (UI 60–120fps) dan **Rust Core** via `flutter_rust_bridge` v2 (HTTP client, URL normalizer, image prefetcher, dan disk cache SQLite).

## Fitur Utama
- **Arsitektur Hybrid Flutter + Rust (`flutter_rust_bridge` v2)**:
  - HTTP client Rust (`reqwest` + `tokio`) dengan `Authorization: Bearer <token>`, header `X-Neyhra-Nsfw: 1`, retry otomatis, dan timeout terkendali.
  - Image & Chapter Prefetcher + Disk Cache lokal (`rusqlite` + eviction batas ukuran cache).
  - Normalisasi URL relatif (`/media/u/...`, `/media/ch/...`, `/api/img?...`) ke `https://comic.neyhraplayground.my.id`.
- **Desain Dark Editorial Sharp-Cornered**:
  - Sudut tajam `6px–8px`, font display `Anton` + body `Poppins`, logo monogram `NC` yang berubah warna otomatis.
  - **7 Tema Warna Aksen Dinamis** (0ms live switch, tersimpan lokal di `SharedPreferences`): GraphLime, CyberCyan, Crimson, Amethyst, Amber Gold, Sakura, Emerald.
- **Halaman Lengkap**:
  - Onboarding 4 Langkah (Profil + modal Galeri Preset / Acak / Upload+Crop / URL, Selera min. 3 genre, Tema live preview, Kartu Sambutan).
  - Beranda (Hero, Lanjut Baca, Filter 2x2, Terbaru & Populer), Series, Genre (filter SFW/NSFW & sub-genre 18+ terpisah).
  - Detail Komik & Reader Webtoon (prefetch halaman berikutnya dari Rust, pinch-to-zoom, tap tengah toggle HUD, scrubber anti-auto-hide, auto-sync progress, unduh offline).
  - Profil, Edit Profil, Profil Publik (`/u/:username` support avatar & banner GIF animasi, statistik baca tetap tampil meski riwayat disembunyikan, badge Rank F–EX & Level).
  - Leaderboard (podium tangga `#2 | #1 | #3` + daftar `#4` ke bawah).
  - Pengaturan lengkap (Baca, Tampilan, Privasi, Selera Baca, Akun, Kelola Cache & Unduhan).

## Build Otomatis via GitHub Actions
1. Push seluruh isi folder ini ke branch `main` di repositori GitHub kamu.
2. Buka tab **Actions** -> pilih workflow **Build Android APK (Flutter + Rust)** -> klik **Run workflow** (atau otomatis berjalan setiap `push` ke `main`).
3. Unduh hasil APK (`arm64-v8a`, `armeabi-v7a`, dan opsional `universal`) di bagian **Artifacts** lalu install langsung di HP Android.

## Pengembangan Lokal
```bash
# 1. Install toolchain Rust & generator bridge
rustup target add aarch64-linux-android armv7-linux-androideabi
cargo install cargo-ndk flutter_rust_bridge_codegen --version 2.6.0

# 2. Generate binding Dart <-> Rust
flutter_rust_bridge_codegen generate

# 3. Compile Rust native libs (.so) untuk Android
cd rust
cargo ndk -t arm64-v8a -t armeabi-v7a -o ../android/app/src/main/jniLibs build --release
cd ..

# 4. Build APK Flutter
flutter pub get
flutter build apk --release --split-per-abi
```
