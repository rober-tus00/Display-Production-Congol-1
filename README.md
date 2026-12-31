# USG Production Control Center — Congol 1

Aplikasi web/PWA untuk monitoring dan input produksi garment PT Ungaran Sari Garments — Congol 1.

## Isi repository

- `index.html` — aplikasi utama.
- `manifest.json`, `sw.js` — metadata PWA dan service worker.
- `icon-192.png`, `icon-512.png` — ikon aplikasi.
- `database.sql` — skema database Supabase dari paket sumber awal.
- `supabase/functions/pcc-users/index.ts` — Supabase Edge Function `pcc-users`.
- `docs/DEPLOYMENT.md` — panduan unggah dan pemeriksaan.
- `CHANGELOG.md` — catatan perubahan.

## Deployment GitHub Pages

Repository ini menggunakan file statis. Pada GitHub buka **Settings → Pages**, pilih **Deploy from a branch**, branch `main`, folder `/ (root)`, lalu simpan.

## Penting sebelum penggunaan produksi

- Gunakan project Supabase staging untuk pengujian awal.
- Tinjau URL dan publishable/anon key Supabase di `index.html`.
- Jangan pernah menaruh `service_role` key atau secret di frontend atau repository.
- Tinjau RLS, role, CORS, dan validasi server-side sebelum menghubungkan data produksi.
- Jangan menjalankan `database.sql` pada database aktif sebelum backup dan review.
- Identitas tampilan diubah menjadi **CONGOL 1**. Domain autentikasi internal lama sengaja tidak diubah agar tidak memutus akun yang sudah ada.

## Status

Paket ini merupakan pembaruan file untuk repository GitHub yang sudah ada. Pengujian end-to-end dengan Supabase dan akun produksi belum dilakukan.


### Dashboard interaction update
Dual-style A/B line summaries can be swiped horizontally. Authorized users can open Line Information editing from the Main Dashboard using the Edit action on a line card. Existing role permissions remain in force.
