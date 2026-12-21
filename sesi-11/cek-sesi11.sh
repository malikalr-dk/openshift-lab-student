#!/usr/bin/env bash
# Cek sesi 11. Pakai: bash cek-sesi11.sh incident|recovery
set -eu
phase=${1:-}
if [[ $phase != incident && $phase != recovery ]]; then
  echo 'Pakai: bash cek-sesi11.sh incident'
  echo 'Setelah Pod pengganti siap: bash cek-sesi11.sh recovery'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
need_cmd grep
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
      belum_sesuai 'Deployment saldo-triase belum ada.'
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

last_color() {
  local logs=$1
  printf '%s\n' "$logs" | grep COLOR | tail -n 1 || true
}

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

state_root=$HOME/.openshift-selfcheck/sesi11/$(printf '%s' "$ctx|$ns" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
incident_state=$state_root/incident.json

if [[ $phase == recovery && ! -f $incident_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi11.sh incident'
fi

oc_json deploy get deploy saldo-triase -o json
rev=$(jq -r '.metadata.annotations["deployment.kubernetes.io/revision"] // empty' <<<"$deploy")
[[ $rev =~ ^[1-9][0-9]*$ ]] || belum_bisa 'Tunggu Deployment mencatat revisi, lalu ulangi.'
dep_uid=$(jq -r '.metadata.uid' <<<"$deploy")

oc_json rs_json get rs -l latihan=saldo-triase -o json
active=$(jq -r --arg dep "$dep_uid" --arg rev "$rev" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $dep))
   | select(.metadata.annotations["deployment.kubernetes.io/revision"] == $rev)
   | .metadata.uid]
  | if length == 1 then .[0] else empty end
' <<<"$rs_json")
[[ -n $active ]] || belum_sesuai 'ReplicaSet revisi aktif tidak ditemukan.'

oc_json pods_json get pods -l latihan=saldo-triase -o json
pod_json=$(jq -c --arg rs "$active" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $rs))]
  | if length == 1 then .[0] else empty end
' <<<"$pods_json")
[[ -n $pod_json ]] || belum_sesuai 'Harus ada tepat satu Pod triase milik revisi aktif.'

pod_name=$(jq -r '.metadata.name' <<<"$pod_json")
pod_uid=$(jq -r '.metadata.uid' <<<"$pod_json")
ready=$(jq -r '(.status.conditions // []) | any(.type == "Ready" and .status == "True")' <<<"$pod_json")
restarts=$(jq -r '[.status.containerStatuses[]? | select(.name == "cek") | .restartCount] | .[0] // 0' <<<"$pod_json")

if [[ $phase == incident ]]; then
  [[ $ready != true && $restarts -gt 0 ]] \
    || belum_sesuai 'Pod harus belum Ready dan container cek sudah restart.'

  set +e
  prev_err=$(mktemp)
  prev_logs=$(oc --context "$ctx" -n "$ns" logs "$pod_name" -c cek --tail=20 --previous 2>"$prev_err")
  prev_rc=$?
  set -e
  if [[ $prev_rc -ne 0 ]] && grep -qi forbidden "$prev_err"; then
    rm -f "$prev_err"
    belum_bisa 'Akses ditolak. Cek project dan izin.'
  fi
  rm -f "$prev_err"
  prev_line=""
  if [[ $prev_rc -eq 0 ]]; then
    prev_line=$(last_color "$prev_logs")
  fi

  set +e
  cur_logs=$(oc --context "$ctx" -n "$ns" logs "$pod_name" -c cek --tail=20 2>/dev/null)
  cur_rc=$?
  set -e
  cur_line=""
  [[ $cur_rc -eq 0 ]] && cur_line=$(last_color "$cur_logs")

  if [[ $prev_line == 'ERROR COLOR kosong' || ( -z $prev_line && $cur_line == 'ERROR COLOR kosong' ) ]]; then
    :
  else
    belum_sesuai 'Log insiden harus berisi ERROR COLOR kosong. Jalankan segera setelah restart.'
  fi

  jq -n --arg dep "$dep_uid" --arg pod "$pod_uid" '{dep:$dep, pod:$pod}' > "$incident_state"
  echo 'Lulus. Pod belum Ready, container cek restart, log ERROR COLOR kosong. Skor tahap ini 40/80.'
  echo 'Simpan hasil ini sebelum mengubah COLOR.'
  exit 0
fi

replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
if [[ $replicas -lt 1 || $observed -lt $gen || $status_replicas != "$replicas" || $updated != "$replicas" || $ready_replicas != "$replicas" || $available != "$replicas" ]]; then
  belum_sesuai 'Rollout saldo-triase belum selesai. Cek: oc rollout status deploy/saldo-triase'
fi

old_dep=$(jq -r '.dep // empty' "$incident_state")
old_pod=$(jq -r '.pod // empty' "$incident_state")
[[ -n $old_dep && -n $old_pod ]] || belum_bisa 'Catatan tahap incident rusak. Ulangi dari incident.'
[[ $dep_uid == "$old_dep" ]] || belum_sesuai 'Deployment saldo-triase berubah. Ulangi dari incident.'
[[ $pod_uid != "$old_pod" && $ready == true ]] \
  || belum_sesuai 'Harus ada Pod pengganti yang Ready di Deployment yang sama.'

color=$(jq -r '
  [.spec.template.spec.containers[]? | select(.name == "cek") | .env[]? | select(.name == "COLOR") | .value] | .[0] // empty
' <<<"$deploy")
[[ $color == blue ]] || belum_sesuai 'Template container cek harus memakai COLOR=blue.'

set +e
cur_logs=$(oc --context "$ctx" -n "$ns" logs "$pod_name" -c cek --tail=20 2>/dev/null)
cur_rc=$?
set -e
[[ $cur_rc -eq 0 ]] || belum_sesuai 'Log container cek belum bisa dibaca.'
cur_line=$(last_color "$cur_logs")
[[ $cur_line == 'OK COLOR=blue' ]] || belum_sesuai 'Log container cek harus berisi OK COLOR=blue.'

echo 'Lulus. Pod pengganti Ready dan log OK COLOR=blue. Skor otomatis 80/80.'
echo 'Simpan hasil ini.'
