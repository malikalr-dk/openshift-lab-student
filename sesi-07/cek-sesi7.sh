#!/usr/bin/env bash
# Cek sesi 7. Pakai: bash cek-sesi7.sh awal|tengah|akhir
set -eu
phase=${1:-}
if [[ $phase != awal && $phase != tengah && $phase != akhir ]]; then
  echo 'Pakai: bash cek-sesi7.sh awal'
  echo 'Setelah isolasi-cek aktif: bash cek-sesi7.sh tengah'
  echo 'Setelah isolasi-cek dihapus: bash cek-sesi7.sh akhir'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
if command -v sha256sum >/dev/null; then
  hash_cmd=(sha256sum)
elif command -v shasum >/dev/null; then
  hash_cmd=(shasum -a 256)
else
  belum_bisa 'Perintah sha256sum tidak ada di terminal ini.'
fi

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
      belum_sesuai "Resource belum ada: $*"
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

oc_optional() {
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
      printf -v "$dest" '%s' ''
      return 0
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

state_root=$HOME/.openshift-selfcheck/sesi7/$(printf '%s' "$ctx|$ns" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
awal_state=$state_root/awal.json
tengah_state=$state_root/tengah.json

if [[ $phase == tengah && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi7.sh awal'
fi
if [[ $phase == akhir && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi7.sh awal'
fi
if [[ $phase == akhir && ! -f $tengah_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi7.sh tengah'
fi

oc_json deploy get deploy saldo-api -o json
replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
if [[ $replicas -lt 1 || $observed -lt $gen || $status_replicas != "$replicas" || $updated != "$replicas" || $ready_replicas != "$replicas" || $available != "$replicas" ]]; then
  belum_sesuai 'Rollout saldo-api belum selesai. Cek: oc rollout status deploy/saldo-api'
fi

oc_json pod get pod cek-saldo -o json
if jq -e '.metadata.deletionTimestamp != null' <<<"$pod" >/dev/null; then
  belum_bisa 'Pod cek-saldo masih dihapus. Tunggu sebentar, lalu ulangi.'
fi
pod_ok=$(jq -r '
  ((.status.conditions // []) | any(.type == "Ready" and .status == "True"))
  and (.metadata.labels.lab == "cek-saldo")
' <<<"$pod")
[[ $pod_ok == true ]] || belum_sesuai 'Pod cek-saldo harus Ready dan berlabel lab=cek-saldo.'
pod_uid=$(jq -r '.metadata.uid' <<<"$pod")

oc_json svc get svc saldo-api -o json
ip=$(jq -r '.spec.clusterIP // empty' <<<"$svc")
[[ $ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || belum_sesuai 'Service saldo-api harus punya ClusterIP IPv4.'

if [[ $phase != awal ]]; then
  old_pod=$(jq -r '.pod // empty' "$awal_state")
  old_ip=$(jq -r '.ip // empty' "$awal_state")
  [[ -n $old_pod && -n $old_ip ]] || belum_bisa 'Catatan tahap awal rusak. Ulangi dari awal.'
  [[ $old_pod == "$pod_uid" && $old_ip == "$ip" ]] \
    || belum_sesuai 'Pod cek-saldo atau IP Service berubah. Ulangi dari awal dengan Pod yang sama.'
fi

oc_optional policy get networkpolicy isolasi-cek -o json
if [[ $phase == tengah ]]; then
  [[ -n $policy ]] || belum_sesuai 'NetworkPolicy isolasi-cek belum ada.'
  policy_ok=$(jq -r '
    .spec.podSelector == {"matchLabels":{"lab":"cek-saldo"}}
    and ((.spec.policyTypes // []) | index("Egress") != null)
    and ((.spec.egress // []) | length == 0)
  ' <<<"$policy")
  [[ $policy_ok == true ]] || belum_sesuai 'isolasi-cek harus memilih lab=cek-saldo dan menutup semua egress.'
else
  [[ -z $policy ]] || belum_sesuai 'isolasi-cek tidak boleh terpasang di tahap ini.'
fi

set +e
probe=$(oc --context "$ctx" -n "$ns" exec cek-saldo -- sh -c \
  'curl -s --noproxy '\''*'\'' --connect-timeout 3 --max-time 6 -o /dev/null -w '\''%{http_code}'\'' "$1"; echo " rc=$?"' \
  probe "http://$ip:8080/health" 2>/dev/null)
probe_rc=$?
set -e
[[ $probe_rc -eq 0 ]] || belum_sesuai 'Tidak bisa menjalankan curl di dalam Pod cek-saldo.'
probe=${probe//$'\r'/}
probe=${probe%$'\n'}

if [[ $phase == tengah ]]; then
  [[ $probe == '000 rc=28' ]] || belum_sesuai 'Dari cek-saldo, koneksi ke saldo-api harus timeout. Tunggu sebentar, lalu ulangi.'
else
  [[ $probe == '200 rc=0' ]] || belum_sesuai 'Dari cek-saldo, /health harus HTTP 200.'
fi

if [[ $phase == awal ]]; then
  jq -n --arg pod "$pod_uid" --arg ip "$ip" '{pod:$pod, ip:$ip}' > "$awal_state"
  rm -f "$tengah_state"
  echo 'Lulus. Klien cek-saldo mendapat HTTP 200. Skor tahap ini 20/80.'
  echo "ClusterIP $ip"
  echo 'Simpan hasil ini. Jangan ganti Pod cek-saldo sebelum selesai.'
  exit 0
fi

if [[ $phase == tengah ]]; then
  jq -n --arg pod "$pod_uid" --arg ip "$ip" '{pod:$pod, ip:$ip}' > "$tengah_state"
  echo 'Lulus. Setelah isolasi-cek, klien timeout. Skor otomatis 60/80.'
  echo "ClusterIP $ip"
  echo 'Timeout saja belum cukup. Bandingkan hasil awal dan hasil tengah.'
  echo 'Simpan hasil ini.'
  exit 0
fi

echo 'Lulus. Setelah isolasi-cek dihapus, klien mendapat HTTP 200 lagi. Skor otomatis 80/80.'
echo "ClusterIP $ip"
echo 'Simpan hasil ini.'
