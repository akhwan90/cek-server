# Cek Server

Audit lokal Linux dengan Bash, GNU findutils, coreutils dan iproute2.
Skrip memeriksa akun lokal, login SSH, proses, perubahan konfigurasi dan soket.
Jurnal SSH mencakup 24 jam terakhir jika tersedia. Jika kosong, skrip membaca
hingga 5000 baris terakhir auth.log atau secure tanpa batas waktu.

## Unduh dari repositori publik GitHub

Ganti PEMILIK dengan nama akun atau organisasi penerbit. Jalankan di direktori pribadi.

```bash
base=https://raw.githubusercontent.com/PEMILIK/cek-server/v1.0.0
curl -fsSL "$base/cek-server.sh" -o cek-server.sh &&
curl -fsSL "$base/SHA256SUMS" -o SHA256SUMS &&
sha256sum -c SHA256SUMS
```

Cocokkan hash dengan penerbit melalui saluran tepercaya dan periksa isi skrip sebelum menjalankan.

```bash
sudo bash cek-server.sh
```

Status keluar 0 berarti tidak ada peringatan, 1 ada peringatan, 2 pemeriksaan terbatas,
dan 3 ada peringatan sekaligus pemeriksaan terbatas. Periksa temuan secara manual.
Pembaruan resmi juga bisa memicu peringatan. Simpan laporan secara privat karena
dapat memuat akun dan IP. Audit ini tidak menjamin server bebas kompromi.
