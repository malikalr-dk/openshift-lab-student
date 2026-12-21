#!/usr/bin/env bash
# Cek sesi 2. Pakai: bash cek-sesi2.sh awal|akhir
set -eu
phase=${1:-}
if [[ $phase != awal && $phase != akhir ]]; then
  echo 'Pakai: bash cek-sesi2.sh awal'
  echo 'Setelah satu Pod diganti: bash cek-sesi2.sh akhir'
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
      belum_sesuai "Resource belum ada. Cek nama Deployment sesi2-demo."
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

state_root=$HOME/.openshift-selfcheck/sesi2/$(printf '%s' "$ctx|$ns" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
state=$state_root/awal.json

if [[ $phase == akhir && ! -f $state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi2.sh awal'
fi

oc_json deploy get deploy sesi2-demo -o json
replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
[[ $replicas == 2 ]] || belum_sesuai 'Deployment sesi2-demo harus meminta 2 replika.'

gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
if [[ $observed -lt $gen || $status_replicas != 2 || $updated != 2 || $ready_replicas != 2 || $available != 2 ]]; then
  belum_sesuai 'Dua Pod belum siap. Tunggu, lalu cek: oc get deploy sesi2-demo'
fi

dep_uid=$(jq -r '.metadata.uid' <<<"$deploy")
oc_json rs_json get rs -l app=sesi2-demo -o json
rs_uid=$(jq -r --arg dep "$dep_uid" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(.spec.replicas == 2)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $dep))
   | .metadata.uid] | unique | if length == 1 then .[0] else empty end
' <<<"$rs_json")
[[ -n $rs_uid ]] || belum_sesuai 'Harus ada tepat satu ReplicaSet yang mengelola 2 replika.'
rs_name=$(jq -r --arg uid "$rs_uid" '.items[] | select(.metadata.uid == $uid) | .metadata.name' <<<"$rs_json")

oc_json pods_json get pods -l app=sesi2-demo -o json
if jq -e 'any(.items[]?; .metadata.deletionTimestamp != null)' <<<"$pods_json" >/dev/null; then
  belum_bisa 'Pod lama masih dihapus. Tunggu sebentar, lalu ulangi.'
fi
pod_count=$(jq '[.items[]?] | length' <<<"$pods_json")
[[ $pod_count == 2 ]] || belum_sesuai 'Harus ada tepat dua Pod sesi2-demo.'
bad=$(jq -r --arg rs "$rs_uid" '
  [.items[]
   | select(
       (.metadata.ownerReferences | any(.controller == true and .uid == $rs) | not)
       or ((.status.conditions // []) | any(.type == "Ready" and .status == "True") | not)
     )
   | .metadata.name] | length
' <<<"$pods_json")
[[ $bad == 0 ]] || belum_sesuai 'Kedua Pod harus Ready dan dikelola ReplicaSet yang sama.'

pods_now=$(jq -c '[.items[] | {uid: .metadata.uid, name: .metadata.name}] | sort_by(.name)' <<<"$pods_json")
if [[ $phase == awal ]]; then
  jq -n --arg dep "$dep_uid" --arg gen "$gen" --arg rs "$rs_uid" --argjson pods "$pods_now" \
    '{deployment:$dep, generation:$gen, replicaset:$rs, pods:$pods}' > "$state"
  echo 'Lulus. Dua Pod siap. Skor tahap ini 40/80.'
  echo "ReplicaSet $rs_name"
  echo 'Pod awal:'
  jq -r '.[].name' <<<"$pods_now"
  echo 'Simpan hasil ini. Jangan hapus Pod sebelum itu.'
  exit 0
fi

old_dep=$(jq -r '.deployment' "$state")
old_gen=$(jq -r '.generation' "$state")
old_rs=$(jq -r '.replicaset' "$state")
[[ $old_dep == "$dep_uid" && $old_gen == "$gen" && $old_rs == "$rs_uid" ]] \
  || belum_sesuai 'Deployment atau ReplicaSet berubah. Ulangi dari awal.'

gone=$(jq -r --argjson now "$pods_now" '
  [.pods[].uid] as $old
  | [$now[].uid] as $new
  | [$old[] | select(. as $u | $new | index($u) | not)]
  | if length == 1 then .[0] else empty end
' "$state")
new=$(jq -r --argjson now "$pods_now" '
  [.pods[].uid] as $old
  | [$now[].uid] as $cur
  | [$cur[] | select(. as $u | $old | index($u) | not)]
  | if length == 1 then .[0] else empty end
' "$state")
[[ -n $gone && -n $new ]] || belum_sesuai 'Harus tepat satu Pod yang berganti.'

old_name=$(jq -r --arg uid "$gone" '.pods[] | select(.uid == $uid) | .name' "$state")
new_name=$(jq -r --arg uid "$new" '.[] | select(.uid == $uid) | .name' <<<"$pods_now")
echo 'Lulus. Satu Pod berganti, Deployment tetap sama. Skor otomatis 80/80.'
echo "ReplicaSet $rs_name"
echo "Pod lama $old_name"
echo "Pod baru $new_name"
echo 'Simpan hasil ini.'
