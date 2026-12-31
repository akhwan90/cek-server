# Cek Server

Audit lokal Linux dengan Bash, GNU findutils, coreutils dan iproute2.
Skrip memeriksa akun lokal, login SSH, proses, perubahan konfigurasi dan soket.
Jurnal SSH mencakup 24 jam terakhir jika tersedia. Jika kosong, skrip membaca
hingga 5000 baris terakhir auth.log atau secure tanpa batas waktu.

## Cara menggunakan

Unduh versi terbaru dari cabang `main` di [akhwan90/cek-server](https://github.com/akhwan90/cek-server).
Jalankan perintah berikut di direktori pribadi yang kosong.

```bash
base=https://raw.githubusercontent.com/akhwan90/cek-server/main
curl -fsSL "$base/cek-server.sh" -o cek-server.sh &&
curl -fsSL "$base/SHA256SUMS" -o SHA256SUMS &&
sha256sum -c SHA256SUMS
```

Lanjutkan hanya jika hasil verifikasi menunjukkan `cek-server.sh: OK`.
Cocokkan hash dengan penerbit melalui saluran tepercaya dan periksa isi skrip sebelum menjalankannya.

Jalankan audit dengan `sudo` agar skrip dapat membaca log dan berkas yang dilindungi.

```bash
sudo bash cek-server.sh
```

Untuk melihat status keluar, jalankan `echo $?` segera setelah audit selesai.
Status keluar 0 berarti tidak ada peringatan, 1 ada peringatan, 2 pemeriksaan terbatas,
dan 3 ada peringatan sekaligus pemeriksaan terbatas. Periksa temuan secara manual.
Pembaruan resmi juga bisa memicu peringatan. Simpan laporan secara privat karena
dapat memuat akun dan IP. Audit ini tidak menjamin server bebas kompromi.
