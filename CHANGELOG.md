# Changelog

## Congol 1 — GitHub baseline

- Mengubah identitas tampilan dari CONGOL menjadi CONGOL 1 pada header/splash, judul halaman, dan keluaran laporan yang teridentifikasi.
- Memperbarui nama, short name, dan deskripsi PWA.
- Mengganti nama cache service worker agar browser tidak terus memakai cache versi sebelumnya.
- Menggunakan `index.html`, ikon, manifest, dan service worker dari ZIP terbaru `fileiec1.zip`.
- Memasukkan `database.sql` dan Edge Function `pcc-users` dari paket sumber awal karena tidak tersedia pada ZIP terbaru.
- Menambahkan README dan panduan deployment GitHub/Supabase.
- Tidak mengubah domain email internal, skema database, maupun kredensial Supabase.

## Catatan validasi

Paket telah disusun dan perubahan identitas statis diperiksa. Pengujian end-to-end, integrasi Supabase, RLS, login, input produksi, dan export di lingkungan target masih harus dilakukan.
