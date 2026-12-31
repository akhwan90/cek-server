#!/bin/bash
# Audit lokal Linux. Jalankan dengan ./cek-server.sh atau bash cek-server.sh
set -u
export LC_ALL=C PATH=/usr/sbin:/usr/bin:/sbin:/bin
unset GLOBIGNORE
alerts=0
limited=0
warn() { printf '[TINJAU] %s\n' "$1"; alerts=$((alerts+1)); }
skip() { printf '[TERBATAS] %s\n' "$1"; limited=1; }
# Hindari karakter kontrol dari nama berkas dan isi log di terminal.
show() { printf '%s\n' "$1" | tr -cd '[:print:]\n' | head -n 40; }

printf 'Audit Linux | %s | %s\n' "$(uname -n)" "$(date -Is)"
if (( EUID != 0 )); then skip 'Tanpa root, sebagian log, proses dan kunci SSH mungkin tidak terlihat.'; fi

printf '\n== Akun lokal ==\n'
if accounts=$(awk -F: '($3=="0" && $1!="root") || ($1=="root" && $3!="0") {print $1, "UID=" $3}' /etc/passwd); then
    if [[ -n $accounts ]]; then warn 'UID administrator tidak biasa'; show "$accounts"; fi
else skip 'Gagal membaca /etc/passwd'; fi
if empty=$(awk -F: '$2=="" {print $1}' /etc/shadow 2>/dev/null); then
    if [[ -n $empty ]]; then warn 'Kolom kata sandi kosong di shadow'; show "$empty"; fi
else skip 'Tidak dapat membaca /etc/shadow'; fi

printf '\n== SSH ==\n'
logs=''
if command -v journalctl >/dev/null; then
    logs=$(journalctl --since '24 hours ago' -t sshd -t sshd-session --no-pager -q -o short-iso 2>/dev/null) || logs=''
fi
if [[ -n $logs ]]; then
    echo 'Sumber jurnal SSH selama 24 jam terakhir'
else
    for file in /var/log/auth.log /var/log/secure; do
        if [[ -f $file && -r $file ]] && logs=$(tail -n 5000 "$file" | tr -d "\000"); then
            echo "Sumber $file, maksimal 5000 baris terakhir tanpa batas waktu"
            logs=$(grep -E 'sshd(-session)?\[' <<< "$logs")
            break
        fi
    done
fi
if [[ -z $logs ]]; then
    skip 'Tidak ada catatan SSH yang dapat diperiksa.'
else
    failures=$(awk '/Failed (password|publickey|keyboard-interactive)/ {
        for(i=1;i<NF;i++) if($i=="from") ip=$(i+1)
        if(ip ~ /^[0-9A-Fa-f:.]+$/) count[ip]++
        ip=""
    } END {for(a in count) if(count[a]>=5) print count[a],a}' <<< "$logs" | sort -rn)
    if [[ -n $failures ]]; then warn 'Sedikitnya 5 kegagalan SSH per IP (jumlah, IP)'; show "$failures"; fi
    if grep -qE 'Accepted .* for root from ' <<< "$logs"; then warn 'Login SSH root berhasil'; fi
    echo 'Login berhasil, maksimal 10 terakhir (waktu, akun, IP)'
    awk '/Accepted .* for .* from / {
        for(i=1;i<=NF-3;i++) if($i=="for" && $(i+2)=="from")
            print ($1 ~ /^[0-9]+-/ ? $1 : $1" "$2" "$3),$(i+1),$(i+3)
    }' <<< "$logs" | tail -n 10 | tr -cd '[:print:]\n'
fi

printf '\n== Proses ==\n'
for exe in /proc/[0-9]*/exe; do
    path=$(readlink "$exe" 2>/dev/null) || continue
    case "$path" in
        /tmp/*|/var/tmp/*|/dev/shm/*|/memfd:*|*' (deleted)')
            pid=${exe%/exe}
            warn "Eksekusi dari lokasi sementara, memori atau berkas terhapus, PID ${pid##*/}"
            printf '  %q\n' "$path" ;;
    esac
done

printf '\n== Perubahan dalam 24 jam terakhir ==\n'
targets=()
for item in /etc/cron* /var/spool/cron /etc/systemd/system /etc/ssh /etc/sudoers* /etc/ld.so.preload; do
    [[ -e $item || -L $item ]] && targets+=("$item")
done
while IFS=: read -r user pass uid gid desc home shell; do
    [[ $home == /* ]] || continue
    for item in "$home"/.ssh/authorized_keys{,2}; do
        [[ -e $item || -L $item ]] && targets+=("$item")
    done
done < /etc/passwd
if (( ${#targets[@]} )); then
    if ! changes=$(find -P "${targets[@]}" \( -type f -o -type l \) \( -mmin -1440 -o -cmin -1440 \) -print 2>/dev/null); then
        skip 'Sebagian lokasi konfigurasi tidak dapat dibaca.'
    fi
    if [[ -n $changes ]]; then warn 'Perubahan konfigurasi atau kunci akses (maksimal 40 baris)'; show "$changes"; fi
else skip 'Lokasi konfigurasi tidak ditemukan.'; fi

printf '\n== Soket TCP/UDP yang mendengarkan (maksimal 40 baris) ==\n'
if sockets=$(ss -lntup 2>/dev/null); then show "$sockets"
else skip 'Gagal menjalankan ss. Periksa ketersediaan iproute2.'; fi

printf '\nJumlah peringatan: %d. Cocokkan dengan aktivitas admin dan pembaruan terjadwal.\n' "$alerts"
echo 'Audit ini tidak dapat menjamin server bebas kompromi.'
# Status bit: 1 = peringatan, 2 = cakupan terbatas.
exit $(( (alerts > 0) + 2 * limited ))
