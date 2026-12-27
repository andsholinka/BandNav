# BandNav — Navigasi iOS Mandiri untuk Huawei Band 11

Aplikasi navigasi turn-by-turn **Native iOS (SwiftUI + Apple MapKit)** yang dirancang khusus untuk mengirim instruksi belokan dengan panah arah (`➡️`, `⬅️`, `⬆️`, `🔄`, `🏁`), jarak, dan ETA secara pintar ke **Huawei Band 11** dari **iPhone 15** — gratis tanpa API key, dan bisa di-build tanpa Mac menggunakan **GitHub Actions + Sideloadly di Windows**.

## Fitur Utama
- **Peta & Pencarian Lokasi Gratis** menggunakan Apple MapKit (`MKLocalSearch` & `MKDirections`) tanpa perlu API key atau kartu kredit.
- **Mode Kendaraan & Jalan Kaki** lengkap dengan estimasi waktu tiba (ETA) dan daftar belokan.
- **Notifikasi Pintar ke Huawei Band 11** via iOS ANCS pada jarak tertentu (default: `500 m`, `150 m`, `40 m`) sehingga band tidak bergetar terus-menerus.
- **Background GPS Tracking** tetap berjalan saat layar iPhone 15 terkunci.
- **Auto-Reroute** otomatis menghitung ulang rute jika keluar jalur > 65 meter.
- **Tombol Tes Band (5 Detik)** untuk langsung mengecek apakah notifikasi sudah masuk ke Huawei Band 11 saat layar iPhone dikunci.

---

## Cara Build `.ipa` Tanpa Mac (Gratis via GitHub Actions)

1. Buat akun gratis di [github.com](https://github.com) (jika belum punya), lalu buat repository baru (misal: `BandNav`, pilih **Public** agar kuota GitHub Actions macOS gratis tanpa batas).
2. Upload seluruh isi folder `BandNav` ini ke repository tersebut (bisa lewat Git di terminal atau upload langsung).
   > Pastikan folder `.github/workflows/build-ios.yml` ikut ter-upload.
3. Buka tab **Actions** di repository GitHub kamu.
4. Klik workflow **Build BandNav iOS IPA** → tunggu sekitar 2–3 menit sampai centang hijau (atau klik **Run workflow** jika ingin memicu manual).
5. Klik run yang sudah selesai → di bagian bawah **Artifacts**, klik **BandNav-iOS-IPA** untuk mengunduh file `BandNav.ipa` (ekstrak `.zip`-nya dulu jika terbungkus zip).

---

## Cara Install `BandNav.ipa` ke iPhone 15 dari Windows

1. Download dan install **Sideloadly** di Windows dari [sideloadly.io](https://sideloadly.io/) (juga pastikan **iTunes** versi non-Microsoft Store atau **Apple Devices** sudah terpasang agar Windows mengenali iPhone 15).
2. Colokkan **iPhone 15** ke laptop Windows dengan kabel USB-C, lalu pilih **Trust This Computer** di layar iPhone.
3. Buka **Sideloadly**:
   - Drag & drop file `BandNav.ipa` ke kotak IPA.
   - Masukkan **Apple ID** kamu (digunakan hanya untuk menandatangani aplikasi secara lokal ke iPhone kamu sendiri).
   - Klik **Start** dan tunggu sampai selesai (`Done`).
4. Di **iPhone 15**:
   - Buka **Settings → General → VPN & Device Management** → ketuk Apple ID kamu → pilih **Trust**.
   - Buka **Settings → Privacy & Security → Developer Mode** → aktifkan (jika diminta, iPhone akan restart sekali).
5. Buka aplikasi **BandNav** di iPhone 15!

> **Catatan akun Apple ID gratis:** Aplikasi yang di-sideload dengan Apple ID gratis berlaku 7 hari. Cukup buka Sideloadly (atau gunakan fitur *Wi-Fi refresh* di Sideloadly / AltStore) untuk memperpanjang tanpa menghapus data.

---

## Pengaturan Agar Muncul di Huawei Band 11

1. **Di iPhone 15:**
   - Buka **Settings → Notifications → BandNav** → aktifkan **Allow Notifications**, centang **Lock Screen / Notification Center / Banners**, dan ubah **Show Previews** menjadi **Always**.
   - Buka **Settings → Privacy & Security → Location Services → BandNav** → pilih **Always** (agar navigasi tetap lancar saat layar iPhone dikunci).
2. **Di aplikasi Huawei Health (iPhone 15):**
   - Buka **Devices → Huawei Band 11 → Notifications**.
   - Aktifkan **Notifications**, lalu aktifkan toggle **BandNav** (jika belum muncul di daftar, jalankan tombol **Tes Band (5 dtk)** di BandNav sekali sambil mengunci layar, atau aktifkan toggle **Other**).
3. **Tes Koneksi:**
   - Buka **BandNav**, ketuk **Tes Band (5 dtk)**, lalu langsung **kunci layar iPhone 15**. Dalam 5 detik, Huawei Band 11 akan bergetar dan menampilkan `➡️ 150 m • Belok Kanan`.
