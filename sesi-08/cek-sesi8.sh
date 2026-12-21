#!/usr/bin/env bash
# Cek sesi 8. Pakai: bash cek-sesi8.sh awal|akhir|jdbc
set -eu
phase=${1:-}
if [[ $phase != awal && $phase != akhir && $phase != jdbc ]]; then
  echo 'Pakai: bash cek-sesi8.sh awal'
  echo 'Setelah Pod diganti: bash cek-sesi8.sh akhir'
  echo 'Setelah oracle-config dibuat: bash cek-sesi8.sh jdbc'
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

oc_text() {
  local dest=$1
  shift
  local out err rc
  err=$(mktemp)
  set +e
  out=$(oc --context "$ctx" -n "$ns" "$@" 2>"$err")
  rc=$?
  set -e
  if [[ $rc -ne 0 ]]; then
    if grep -qi forbidden "$err"; then
      rm -f "$err"
      belum_bisa 'Akses ditolak. Cek project dan izin.'
    fi
    rm -f "$err"
    belum_sesuai 'Tidak bisa membaca file di dalam Pod saldo-uji.'
  fi
  rm -f "$err"
  out=${out//$'\r'/}
  out=${out%"${out##*[![:space:]]}"}
  out=${out#"${out%%[![:space:]]*}"}
  printf -v "$dest" '%s' "$out"
}

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

state_root=$HOME/.openshift-selfcheck/sesi8/$(printf '%s' "$ctx|$ns" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
awal_state=$state_root/awal.json
akhir_state=$state_root/akhir.json

if [[ $phase == akhir && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi8.sh awal'
fi
if [[ $phase == jdbc && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi8.sh awal'
fi
if [[ $phase == jdbc && ! -f $akhir_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi8.sh akhir'
fi

if [[ $phase == jdbc ]]; then
  oc_json cm get cm oracle-config -o json
  url=$(jq -r '.data.SPRING_DATASOURCE_URL // empty' <<<"$cm")
  [[ $url == 'jdbc:oracle:thin:@//oracle:1521/FREEPDB1' ]] \
    || belum_sesuai 'ConfigMap oracle-config harus berisi URL jdbc:oracle:thin:@//oracle:1521/FREEPDB1'
  echo 'Lulus. URL JDBC di oracle-config sesuai. Skor otomatis 80/80.'
  echo 'Cek key Secret dan koneksi port Oracle sesuai slide. Jangan cetak password.'
  echo 'Simpan hasil ini.'
  exit 0
fi

oc_json pvc get pvc saldo-file -o json
pvc_phase=$(jq -r '.status.phase // empty' <<<"$pvc")
pv=$(jq -r '.spec.volumeName // empty' <<<"$pvc")
pvc_uid=$(jq -r '.metadata.uid // empty' <<<"$pvc")
[[ $pvc_phase == Bound && -n $pv && -n $pvc_uid ]] || belum_sesuai 'PVC saldo-file harus Bound dan sudah punya PV.'

oc_json pod get pod saldo-uji -o json
if jq -e '.metadata.deletionTimestamp != null' <<<"$pod" >/dev/null; then
  belum_bisa 'Pod saldo-uji masih dihapus. Tunggu sebentar, lalu ulangi.'
fi
ready=$(jq -r '(.status.conditions // []) | any(.type == "Ready" and .status == "True")' <<<"$pod")
[[ $ready == true ]] || belum_sesuai 'Pod saldo-uji harus Ready.'
pod_uid=$(jq -r '.metadata.uid' <<<"$pod")

mount_ok=$(jq -r '
  (.spec.volumes // []) as $vols
  | (.spec.containers[0].volumeMounts // []) as $mounts
  | ($mounts | map(select(.mountPath == "/data")) | .[0].name) as $data
  | ($mounts | map(select(.mountPath == "/kerja")) | .[0].name) as $kerja
  | ($vols | map(select(.name == $data)) | .[0].persistentVolumeClaim.claimName) == "saldo-file"
    and (($vols | map(select(.name == $kerja)) | .[0].emptyDir) | type) == "object"
' <<<"$pod")
[[ $mount_ok == true ]] || belum_sesuai 'Pod saldo-uji harus memasang PVC saldo-file di /data dan emptyDir di /kerja.'

oc_text mark exec saldo-uji -- cat /data/tanda
[[ -n $mark ]] || belum_sesuai 'File /data/tanda harus berisi data.'

if [[ $phase == awal ]]; then
  oc_text kerja exec saldo-uji -- cat /kerja/tanda
  [[ $mark == "$pod_uid" && $kerja == "$pod_uid" ]] \
    || belum_sesuai 'Kedua file penanda harus berisi UID Pod saldo-uji yang sedang berjalan.'
  jq -n --arg pod "$pod_uid" --arg pvc "$pvc_uid" --arg pv "$pv" --arg file "$mark" \
    '{pod:$pod, pvc:$pvc, pv:$pv, file:$file}' > "$awal_state"
  rm -f "$akhir_state"
  echo 'Lulus. Kedua file berisi UID Pod pertama. Skor tahap ini 20/80.'
  echo "UID Pod $pod_uid"
  echo "PV $pv"
  echo 'Simpan hasil ini sebelum menghapus Pod.'
  exit 0
fi

old_pod=$(jq -r '.pod // empty' "$awal_state")
old_pvc=$(jq -r '.pvc // empty' "$awal_state")
old_pv=$(jq -r '.pv // empty' "$awal_state")
old_file=$(jq -r '.file // empty' "$awal_state")
[[ -n $old_pod && -n $old_pvc && -n $old_pv && -n $old_file ]] \
  || belum_bisa 'Catatan tahap awal rusak. Ulangi dari awal.'
[[ $pod_uid != "$old_pod" ]] || belum_sesuai 'Pod saldo-uji belum berganti. Hapus Pod, buat ulang, lalu cek lagi.'
[[ $pvc_uid == "$old_pvc" && $pv == "$old_pv" && $mark == "$old_file" ]] \
  || belum_sesuai 'PVC, PV, atau isi /data/tanda berubah. Jangan tulis ulang file penanda.'

set +e
hilang=$(oc --context "$ctx" -n "$ns" exec saldo-uji -- bash -c 'test ! -e /kerja/tanda && echo hilang' 2>/dev/null)
hilang_rc=$?
set -e
hilang=${hilang//$'\r'/}
hilang=${hilang%$'\n'}
[[ $hilang_rc -eq 0 && $hilang == hilang ]] || belum_sesuai 'File sementara /kerja/tanda harus hilang setelah Pod diganti.'

jq -n --arg pod "$pod_uid" '{pod:$pod}' > "$akhir_state"
echo 'Lulus. Pod berganti, penanda di PV tetap, file sementara hilang. Skor otomatis 60/80.'
echo "UID Pod baru $pod_uid"
echo "PV $pv"
echo 'Simpan hasil ini.'
