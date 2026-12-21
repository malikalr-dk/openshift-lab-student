#!/usr/bin/env bash
# Cek sesi 9. Pakai: bash cek-sesi9.sh
set -eu
if [[ ${1:-} != '' ]]; then
  echo 'Pakai: bash cek-sesi9.sh'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
need_cmd grep

oc_json() {
  local dest=$1
  shift
  local out err rc
  err=$(mktemp)
  set +e
  out=$(oc --context "$ctx" -n "$ns" "$@" 2>"$err")
  rc=$?
  set -e
  if [[ $rc -ne 0 ]]; then
    if grep -q NotFound "$err"; then
      rm -f "$err"
      belum_sesuai 'Deployment saldo-jdbc belum ada.'
    fi
    if grep -qi forbidden "$err"; then
      rm -f "$err"
      belum_bisa 'Akses ditolak. Cek project dan izin.'
    fi
    rm -f "$err"
    belum_bisa 'Tidak bisa membaca cluster. Cek login dan koneksi.'
  fi
  rm -f "$err"
  printf -v "$dest" '%s' "$out"
}

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

oc_json deploy get deploy saldo-jdbc -o json
replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
if [[ $replicas -lt 1 || $observed -lt $gen || $status_replicas != "$replicas" || $updated != "$replicas" || $ready_replicas != "$replicas" || $available != "$replicas" ]]; then
  belum_sesuai 'Rollout saldo-jdbc belum selesai. Cek: oc rollout status deploy/saldo-jdbc'
fi

set +e
logs=$(oc --context "$ctx" -n "$ns" logs deployment/saldo-jdbc --tail=100 2>/dev/null)
logs_rc=$?
set -e
[[ $logs_rc -eq 0 ]] || belum_sesuai 'Log saldo-jdbc belum bisa dibaca. Tunggu Pod siap, lalu ulangi.'
line=$(grep 'JDBC_CHECK=' <<<"$logs" | tail -n 1 || true)
line=${line//$'\r'/}
[[ $line == 'JDBC_CHECK=LABAPP:FREEPDB1:42' ]] \
  || belum_sesuai 'Log saldo-jdbc harus memuat JDBC_CHECK=LABAPP:FREEPDB1:42.'

echo 'Lulus. Log JDBC_CHECK sesuai. Skor JDBC 40/80.'
echo 'Lanjut verify.sql di terminal klien Oracle. Jangan cetak password.'
echo 'Simpan hasil ini.'
