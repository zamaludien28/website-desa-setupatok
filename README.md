# website-desa-setupatok
# Website Desa Setupatok (versi Supabase)

Website Desa Setupatok, Kecamatan Mundu, Kabupaten Cirebon 45173. Front end statis di GitHub Pages, data dan login admin di Supabase.

## Siapa bisa melihat apa
| Data | Publik | Pemegang kode ajuan | Admin |
|---|---|---|---|
| Profil, perangkat, berita | Lihat | Lihat | Kelola |
| Status pengajuan | Tidak | Lihat (butuh kode) | Kelola |
| Data pemohon, KTP, KK | Tidak | Lihat milik sendiri | Lihat semua |
| Pengaduan | Hanya kirim | Hanya kirim | Lihat dan kelola |

Tabel `pengajuan` dan `berkas` tidak punya aturan baca untuk publik (Row Level Security). Warga hanya bisa memanggil fungsi `buat_pengajuan`, `cek_status`, `lihat_pengajuan`, dan `lihat_berkas`, dan semuanya menuntut kode pelacakan (12 karakter acak) yang dibuat server. NIK tidak bisa dipakai untuk mencari pengajuan.

## Pemasangan
1. Buat proyek di supabase.com.
2. SQL Editor: tempel isi `supabase.sql`, lalu Run.
3. Authentication > Sign In / Providers > Email: **matikan "Allow new users to sign up"**.
4. Authentication > Users > Add user: email `admin@setupatok.example` (ID login = `admin`), isi password, centang auto confirm.
5. Jalankan di SQL Editor: `insert into admins select id from auth.users where email='admin@setupatok.example';`
6. Project Settings > API: salin **Project URL** dan **anon public key** ke `SB_URL` dan `SB_KEY` di bagian atas script `index.html`. Kunci anon memang boleh publik. **Jangan pernah memakai service_role key di sini.**
7. Unggah `index.html` ke GitHub, aktifkan Pages (Settings > Pages > branch main, root).

Untuk admin tambahan: buat user baru dengan email `ID@setupatok.example`, lalu masukkan id-nya ke tabel `admins`.

## Catatan penting
- Berkas disimpan di database (kolom teks, maks. sekitar 700 KB per berkas). Paket gratis Supabase 500 MB cukup untuk sekitar seribu pengajuan. Hapus pengajuan lama secara berkala.
- Kirim pengajuan bisa disalahgunakan bot. Aktifkan CAPTCHA atau pembatasan laju di Supabase bila mulai ada spam.
- Data KTP dan KK adalah data pribadi (UU PDP). Batasi siapa yang memegang akun admin dan hapus berkas yang sudah tidak diperlukan.
- `index-lokal-demo.html` adalah versi tanpa Supabase (data di browser saja), hanya untuk uji tampilan.

## Pemberitahuan WhatsApp
Di tab Pengajuan ada tombol WhatsApp yang membuka pesan siap kirim (status dan kode) ke nomor pemohon. Admin menekan kirim sendiri. Lihat `PANDUAN.md` untuk langkah pemasangan lengkap.

## Cek status dengan NIK
Warga yang lupa kode bisa cek status memakai NIK **dan** nomor HP yang didaftarkan. Hasilnya hanya status dan catatan, tanpa data diri dan tanpa berkas. Untuk melihat berkas tetap perlu kode pelacakan. Bila sudah memasang `supabase.sql` versi lama, jalankan `supabase-tambahan-nik.sql` sekali. Admin bisa mencari pengajuan dengan NIK di kolom pencarian tab Pengajuan dan mengirim ulang kode lewat tombol WhatsApp.
