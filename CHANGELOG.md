# Changelog

## Congol 1 — Repository update

- Menggunakan source aplikasi terbaru dari `fileiec1.zip`.
- Menetapkan identitas tampilan aplikasi menjadi **CONGOL 1**.
- Menyediakan nama file PWA standar: `manifest.json`, `sw.js`, `icon-192.png`, dan `icon-512.png`.
- Menyertakan `database.sql` dan Edge Function `pcc-users` dari paket sumber awal karena tidak ada di ZIP aplikasi terbaru.
- Menambahkan panduan deployment untuk repository GitHub yang sudah ada.
- Tidak mengubah domain autentikasi internal atau kredensial Supabase.

## Validasi

Arsip dan struktur file diperiksa. Login, koneksi Supabase, RLS, input produksi, export, serta deployment live belum diuji.

## Dashboard update — Shift A/B and inline Line Information

- Dual-style line cards now show Shift A and Shift B in a horizontally swipeable section.
- Added an Edit action on eligible Line Performance cards.
- Line Information opens in an overlay from Main Dashboard; it reuses the existing form and permission checks.
- Saving returns the user to Main Dashboard without switching to the Input tab.
- Existing production calculations, storage, and Supabase configuration are retained.
