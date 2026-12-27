#!/usr/bin/env bash
# Pantau scale-down secara read-only, hanya sesudah checker scale berhasil.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lab-common.sh"
s13_init
[[ -f $LAB_DIR/.cpu-scale-ready ]] || s13_fail 'Dua replika siap belum teramati oleh helper uji CPU. Jangan melanjutkan.'
s13_deployment
s13_hpa
s13_require_stage scale
echo 'Menunggu satu replika, maksimal 20 kali pemeriksaan dengan jeda 10 detik. Waktu API dapat menambah durasi.'
for i in {1..20}; do
  s13_deployment
  s13_hpa
  s13_status || true
  if s13_ready 1; then
    echo 'Satu replika siap teramati. Jalankan checker down dan simpan hasil!'
    printf 'bash ./cek-sesi13.sh down "%s"\n' "$LAB_R"
    s13_read describe hpa "$LAB_R" || true
    exit 0
  fi
  [[ $i == 20 ]] || sleep 10
done
echo 'Scale down belum teramati. Catat kondisi aktual, jangan mengubah jumlah replika secara manual.' >&2
s13_read describe hpa "$LAB_R" || true
exit 1
