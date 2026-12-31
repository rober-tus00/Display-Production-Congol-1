# USG Production Control Center — Congol 1

Aplikasi web/PWA untuk monitoring dan input produksi garment PT Ungaran Sari Garments — Congol 1.

## Isi repository

- `index.html` — aplikasi utama dan fitur antarmuka.
- `manifest.json`, `sw.js` — metadata PWA dan service worker.
- `icon-192.png`, `icon-512.png` — ikon aplikasi.
- `database.sql` — skema database Supabase.
- `supabase/functions/pcc-users/index.ts` — Supabase Edge Function `pcc-users`.
- `docs/DEPLOYMENT.md` — panduan deployment dan pemeriksaan sebelum online.
- `CHANGELOG.md` — catatan perubahan.

## Menjalankan secara lokal

Buka `index.html` melalui browser modern. Karena aplikasi memuat beberapa library dari CDN, koneksi internet mungkin diperlukan. Mode lokal/demo dan mode cloud mengikuti konfigurasi di dalam `index.html`.

## Deployment

Baca [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) sebelum menghubungkan aplikasi ke database atau mempublikasikannya.

## Identitas versi ini

Nama tampilan aplikasi menggunakan **CONGOL 1**. Identitas teknis autentikasi yang sudah ada (termasuk domain email internal `@usgcongol.example.com`) sengaja tidak diubah agar tidak memutus akun dan integrasi yang sudah dikonfigurasi. Ubah hanya melalui rencana migrasi terpisah jika memang diperlukan.

## Catatan keamanan

Jangan pernah memasukkan Supabase `service_role` key ke file frontend atau repository. Publishable/anon key memang dapat berada di frontend, tetapi seluruh tabel dan fungsi tetap harus dilindungi oleh RLS serta validasi server-side. Periksa kebijakan pada `database.sql` sebelum menggunakan data produksi.

## Status

Paket ini disiapkan sebagai baseline GitHub untuk identitas Congol 1. Belum diklaim telah diuji terhadap project Supabase atau lingkungan produksi perusahaan.
