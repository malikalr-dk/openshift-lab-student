#!/usr/bin/env bash
# Cek sesi 12. Pakai: bash cek-sesi12.sh normal|alert
set -eu
phase=${1:-}
opt=${2:-}
if [[ $phase != normal && $phase != alert ]] || [[ ${3:-} != '' ]] || [[ -n $opt && $opt != --run-local ]]; then
  echo 'Pakai: bash cek-sesi12.sh normal'
  echo 'Setelah batas=0: bash cek-sesi12.sh alert'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }

need_cmd curl
need_cmd df
need_cmd ansible-playbook
need_cmd awk
if command -v sha256sum >/dev/null; then
  hash_cmd=(sha256sum)
elif command -v shasum >/dev/null; then
  hash_cmd=(shasum -a 256)
else
  belum_bisa 'Perintah sha256sum tidak ada di terminal ini.'
fi

for f in inventory.yml cek.yml status.j2 status.txt; do
  [[ -f $f && ! -L $f ]] || belum_bisa "Perlu file biasa di folder lab: $f"
done

port=${LAB_HTTP_PORT:-8080}
[[ $port =~ ^[1-9][0-9]{0,4}$ && $port -le 65535 ]] || belum_bisa 'LAB_HTTP_PORT harus antara 1 dan 65535.'

state_root=$HOME/.openshift-selfcheck/sesi12/$(pwd | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
normal_state=$state_root/normal
if [[ $phase == alert && ! -f $normal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi12.sh normal'
fi

set +e
health=$(curl -q --noproxy '*' --max-time 10 --max-filesize 8192 -sS -w '\n%{http_code}' "http://127.0.0.1:$port/health")
health_rc=$?
set -e
[[ $health_rc -eq 0 ]] || belum_bisa "Tidak bisa membuka http://127.0.0.1:$port/health"
code=${health##*$'\n'}
body=${health%$'\n'*}
body=${body#"${body%%[![:space:]]*}"}
body=${body%"${body##*[![:space:]]}"}
[[ $code == 200 && $body == UP-blue-true ]] \
  || belum_sesuai "GET /health harus HTTP 200 dan isi UP-blue-true. Sekarang HTTP $code."

used=$(df -Pk / | awk 'END {gsub(/%/, "", $5); print $5}')
[[ $used =~ ^[0-9]+$ ]] || belum_bisa 'Tidak bisa membaca pemakaian disk.'
limit=85
[[ $phase == alert ]] && limit=0
disk=OK
[[ $used -ge $limit ]] && disk=WASPADA
expected=$(printf 'layanan=UP-blue-true\nbatas=%s%%\ndisk=%s' "$limit" "$disk")
report=$(cat status.txt)
report=${report%$'\n'}
[[ $report == "$expected" ]] || belum_sesuai 'Isi status.txt belum sesuai endpoint, ambang, dan df.'

tmp=$(mktemp -d)
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT
cp inventory.yml cek.yml status.j2 "$tmp/"
cmd=(ansible-playbook -i inventory.yml cek.yml --limit localhost -e ansible_connection=local)
[[ $phase == alert ]] && cmd+=(-e batas=0)
set +e
(cd "$tmp" && "${cmd[@]}" >/dev/null 2>/dev/null)
play_rc=$?
set -e
[[ $play_rc -eq 0 ]] || belum_sesuai 'Playbook gagal saat diuji ulang. Periksa PLAY RECAP dan template status.j2.'
[[ -f $tmp/status.txt && ! -L $tmp/status.txt ]] \
  || belum_sesuai 'Playbook tidak menghasilkan status.txt baru.'
fresh=$(cat "$tmp/status.txt")
fresh=${fresh%$'\n'}
[[ $fresh == "$expected" ]] || belum_sesuai 'Playbook menghasilkan status.txt yang belum sesuai.'

if [[ $phase == normal ]]; then
  : > "$normal_state"
  echo 'Lulus. Laporan normal sesuai, playbook menghasilkan status.txt baru. Skor tahap ini 40/80.'
  echo 'Simpan hasil ini. Jalankan ulang playbook dan tunjukkan changed=0.'
  exit 0
fi

echo 'Lulus. Laporan alert sesuai, playbook menghasilkan status.txt baru. Skor otomatis 80/80.'
echo 'Simpan hasil ini. Jalankan ulang playbook dan tunjukkan changed=0.'
