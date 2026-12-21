#!/usr/bin/env bash
# Cek sesi 3. Pakai: bash cek-sesi3.sh
set -eu
if [[ ${1:-} != '' ]]; then
  echo 'Pakai: bash cek-sesi3.sh'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq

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
      belum_sesuai 'Deployment saldo-demo belum ada.'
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

oc_json deploy get deploy saldo-demo -o json
replicas=$(jq -r '.spec.replicas // -1' <<<"$deploy")
[[ $replicas == 0 ]] || belum_sesuai 'Deployment saldo-demo harus meminta 0 replika.'

gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
if [[ $observed -lt $gen || $status_replicas != 0 ]]; then
  belum_sesuai 'Cluster belum selesai membaca target 0. Tunggu, lalu cek: oc get deploy saldo-demo'
fi

oc_json pods_json get pods -l app=saldo-demo -o json
pod_count=$(jq '[.items[]?] | length' <<<"$pods_json")
[[ $pod_count == 0 ]] || belum_sesuai 'Masih ada Pod berlabel app=saldo-demo.'

echo 'Lulus. saldo-demo ada, target 0, dan tidak ada Pod. Skor otomatis 80/80.'
echo 'Simpan hasil ini.'
