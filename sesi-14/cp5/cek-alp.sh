#!/usr/bin/env bash
# Cek ALP. Pakai: bash cek-alp.sh baseline|incident|rollback|recovery
set -eu
phase=${1:-}
if [[ $phase != baseline && $phase != incident && $phase != rollback && $phase != recovery ]]; then
  echo 'Pakai: bash cek-alp.sh baseline'
  echo 'Saat rollout macet: bash cek-alp.sh incident'
  echo 'Setelah rollback: bash cek-alp.sh rollback'
  echo 'Setelah perbaikan manifest: bash cek-alp.sh recovery'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
need_cmd curl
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

hash_json() {
  jq -cS . <<<"$1" | "${hash_cmd[@]}" | awk '{print $1}'
}

trim() {
  local s=$1
  s=${s#"${s%%[![:space:]]*}"}
  s=${s%"${s##*[![:space:]]}"}
  printf '%s' "$s"
}

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

state_root=$HOME/.openshift-selfcheck/alp/$(printf '%s' "$ctx|$ns" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
baseline_state=$state_root/baseline.json
incident_state=$state_root/incident.json
rollback_state=$state_root/rollback.json

if [[ $phase != baseline && ! -f $baseline_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-alp.sh baseline'
fi
if [[ $phase == rollback && ! -f $incident_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-alp.sh incident'
fi
if [[ $phase == recovery && ! -f $rollback_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-alp.sh rollback'
fi

oc_json deploy get deploy saldo-api -o json
replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
[[ $replicas == 1 ]] || belum_sesuai 'Deployment saldo-api harus meminta 1 replika.'
rev=$(jq -r '.metadata.annotations["deployment.kubernetes.io/revision"] // empty' <<<"$deploy")
[[ $rev =~ ^[1-9][0-9]*$ ]] || belum_bisa 'Tunggu Deployment mencatat revisi, lalu ulangi.'
dep_uid=$(jq -r '.metadata.uid' <<<"$deploy")
image=$(jq -r '.spec.template.spec.containers[0].image // empty' <<<"$deploy")
path=$(jq -r '.spec.template.spec.containers[0].readinessProbe.httpGet.path // empty' <<<"$deploy")
tpl_hash=$(hash_json "$(jq -c '.spec.template' <<<"$deploy")")
core_hash=$(hash_json "$(jq -c '.spec.template | del(.metadata.annotations)' <<<"$deploy")")
image_hash=$(printf '%s' "$image" | "${hash_cmd[@]}" | awk '{print $1}')

oc_json rs_json get rs -l app=saldo-api -o json
active=$(jq -r --arg dep "$dep_uid" --arg rev "$rev" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $dep))
   | select(.metadata.annotations["deployment.kubernetes.io/revision"] == $rev)
   | .metadata.uid]
  | if length == 1 then .[0] else empty end
' <<<"$rs_json")
[[ -n $active ]] || belum_sesuai 'ReplicaSet revisi aktif tidak ditemukan.'

oc_json pods_json get pods -l app=saldo-api -o json
active_pods=$(jq -c --arg rs "$active" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $rs))]
' <<<"$pods_json")
[[ $(jq 'length' <<<"$active_pods") -gt 0 ]] || belum_bisa 'Tunggu Pod dari ReplicaSet terbaru.'

if [[ $phase != baseline ]]; then
  old_dep=$(jq -r '.deploy // empty' "$baseline_state")
  old_image=$(jq -r '.image // empty' "$baseline_state")
  [[ $dep_uid == "$old_dep" ]] || belum_sesuai 'Deployment harus sama dengan baseline.'
  [[ $image_hash == "$old_image" ]] || belum_sesuai 'Referensi image harus sama dengan baseline.'
fi

check_network() {
  local expect_uids=$1
  local svc slices route host selector_ok endpoint_uids
  oc_json svc get svc saldo-api -o json
  selector_ok=$(jq -r --argjson labels "$(jq '.spec.template.metadata.labels' <<<"$deploy")" '
    (.spec.selector // {}) as $sel
    | ($sel | length) > 0
    and ([$sel | to_entries[] | $labels[.key] == .value] | all)
    and any(.spec.ports[]?; .port == 8080 and (.protocol // "TCP") == "TCP" and (.targetPort == 8080 or .targetPort == "http"))
  ' <<<"$svc")
  [[ $selector_ok == true ]] || belum_sesuai 'Service saldo-api harus memilih app=saldo-api di port 8080.'

  oc_json slices get endpointslices -l kubernetes.io/service-name=saldo-api -o json
  endpoint_uids=$(jq -c '
    [.items[]
     | select(any(.ports[]?; .port == 8080 and (.protocol // "TCP") == "TCP"))
     | .endpoints[]?
     | select(.conditions.ready == true)
     | .targetRef.uid] | unique | sort
  ' <<<"$slices")
  [[ $(jq 'length' <<<"$endpoint_uids") -gt 0 ]] || belum_sesuai 'EndpointSlice belum punya endpoint Ready.'
  [[ $endpoint_uids == "$expect_uids" ]] || belum_sesuai 'Endpoint Ready tidak cocok dengan Pod yang diharapkan.'

  oc_json route get route saldo-api -o json
  host=$(jq -r '.spec.host // empty' <<<"$route")
  local route_ok
  route_ok=$(jq -r --arg host "$host" '
    .spec.to.name == "saldo-api"
    and .spec.tls.termination == "edge"
    and ($host | test("^[a-z0-9.-]+\\.apps\\.[a-z0-9.-]+$"))
    and any(.status.ingress[]?; .host == $host and any(.conditions[]?; .type == "Admitted" and .status == "True"))
  ' <<<"$route")
  [[ $route_ok == true ]] || belum_sesuai 'Route edge saldo-api belum diterima router.'

  local path_name expect out rc code body
  for path_name in health saldo; do
    expect=UP-green-true
    [[ $path_name == saldo ]] && expect=150000
    set +e
    out=$(curl -q --max-time 10 --max-filesize 8192 -sS -w '\n%{http_code}' "https://$host/$path_name")
    rc=$?
    set -e
    [[ $rc -eq 0 ]] || belum_sesuai "GET /$path_name harus HTTP 200 dan isi $expect."
    code=${out##*$'\n'}
    body=$(trim "${out%$'\n'*}")
    [[ $code == 200 && $body == "$expect" ]] || belum_sesuai "GET /$path_name harus HTTP 200 dan isi $expect. Sekarang HTTP $code."
  done
}

check_config() {
  local color_ref secret_ref cm
  color_ref=$(jq -r '.spec.template.spec.containers[0].env[]? | select(.name=="COLOR") | .valueFrom.configMapKeyRef | "\(.name)/\(.key)"' <<<"$deploy")
  secret_ref=$(jq -r '.spec.template.spec.containers[0].env[]? | select(.name=="TESTKEY") | .valueFrom.secretKeyRef | "\(.name)/\(.key)"' <<<"$deploy")
  [[ $color_ref == 'saldo-config/COLOR' ]] || belum_sesuai 'COLOR harus diambil dari ConfigMap saldo-config.'
  [[ $secret_ref == 'saldo-secret/TESTKEY' ]] || belum_sesuai 'TESTKEY harus diambil dari Secret saldo-secret.'
  oc_json cm get cm saldo-config -o json
  [[ $(jq -r '.data.COLOR // empty' <<<"$cm") == green ]] || belum_sesuai 'saldo-config harus memakai COLOR green.'
}

check_volume() {
  local dest=$1
  local pvc pod mark pvc_uid pv
  oc_json pvc get pvc saldo-file -o json
  oc_json pod get pod saldo-uji -o json
  local bound ready mount_ok
  bound=$(jq -r '.status.phase // empty' <<<"$pvc")
  ready=$(jq -r '(.status.conditions // []) | any(.type == "Ready" and .status == "True")' <<<"$pod")
  [[ $bound == Bound && $ready == true ]] || belum_sesuai 'PVC saldo-file harus Bound dan Pod saldo-uji Ready.'
  mount_ok=$(jq -r '
    (.spec.volumes // []) as $vols
    | (.spec.containers[0].volumeMounts // []) as $mounts
    | ($mounts | map(select(.mountPath == "/data")) | .[0].name) as $data
    | ($vols | map(select(.name == $data)) | .[0].persistentVolumeClaim.claimName) == "saldo-file"
  ' <<<"$pod")
  [[ $mount_ok == true ]] || belum_sesuai 'PVC saldo-file harus terpasang di /data pada Pod saldo-uji.'
  set +e
  mark=$(oc --context "$ctx" -n "$ns" exec saldo-uji -- cat /data/tanda 2>/dev/null)
  local mark_rc=$?
  set -e
  mark=$(trim "$mark")
  [[ $mark_rc -eq 0 && -n $mark ]] || belum_sesuai 'File /data/tanda harus berisi data.'
  pvc_uid=$(jq -r '.metadata.uid' <<<"$pvc")
  pv=$(jq -r '.spec.volumeName // empty' <<<"$pvc")
  printf -v "$dest" '%s' "$(jq -nc --arg pvc "$pvc_uid" --arg pv "$pv" --arg file "$(printf '%s' "$mark" | "${hash_cmd[@]}" | awk '{print $1}')" '{pvc:$pvc,pv:$pv,file:$file}')"
}

check_stable() {
  local gen observed status_replicas updated ready_replicas available
  gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
  observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
  status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
  updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
  ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
  available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
  if [[ $observed -lt $gen || $status_replicas != 1 || $updated != 1 || $ready_replicas != 1 || $available != 1 ]]; then
    belum_sesuai 'Rollout saldo-api belum selesai. Cek: oc rollout status deploy/saldo-api'
  fi
}

if [[ $phase == incident ]]; then
  old_rev=$(jq -r '.revision // empty' "$baseline_state")
  old_rs=$(jq -r '.rs // empty' "$baseline_state")
  [[ $rev -gt $old_rev && $path == /wrong ]] || belum_sesuai 'Revisi baru harus memakai path gangguan /wrong.'
  failed=$(jq -c '[.[] | select((.status.conditions // []) | any(.type == "Ready" and .status == "True") | not) | .metadata.uid]' <<<"$active_pods")
  [[ $(jq 'length' <<<"$failed") -gt 0 ]] || belum_sesuai 'Pod revisi baru harus belum Ready.'
  oc_json events get events -o json
  event_ok=$(jq -r --argjson failed "$failed" '
    any(.items[]?;
      (.involvedObject.uid as $u | $failed | index($u))
      and .reason == "Unhealthy"
      and ((.message // "") | test("(^|[^0-9])404([^0-9]|$)"))
      and ((.message // "") | test("readiness"; "i"))
    )
  ' <<<"$events")
  [[ $event_ok == true ]] || belum_sesuai 'Belum ada Event readiness 404 untuk Pod baru. Tunggu probe, lalu cek Events.'
  old_rs_alive=$(jq -r --arg rs "$old_rs" 'any(.items[]?; .metadata.uid == $rs and .metadata.deletionTimestamp == null)' <<<"$rs_json")
  [[ $active != "$old_rs" && $old_rs_alive == true ]] || belum_sesuai 'ReplicaSet baseline harus masih ada.'
  serving=$(jq -c --arg rs "$old_rs" '
    [.items[]
     | select(.metadata.deletionTimestamp == null)
     | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $rs))
     | select(any(.status.conditions[]?; .type == "Ready" and .status == "True"))
     | .metadata.uid] | unique | sort
  ' <<<"$pods_json")
  [[ $(jq 'length' <<<"$serving") == 1 ]] || belum_sesuai 'Harus ada tepat satu Pod baseline yang masih Ready.'
  check_network "$serving"
  jq -n --arg rev "$rev" '{revision:$rev}' > "$incident_state"
  echo 'Lulus. Rollout macet, Pod baseline masih melayani. Skor otomatis 40/80.'
  echo 'Simpan hasil ini.'
  exit 0
fi

check_stable
[[ $path == /health && $(jq 'length' <<<"$active_pods") == 1 ]] || belum_sesuai 'Probe harus /health dan Pod terbaru Ready.'
ready_now=$(jq -r '.[0] | any(.status.conditions[]?; .type == "Ready" and .status == "True")' <<<"$active_pods")
[[ $ready_now == true ]] || belum_sesuai 'Probe harus /health dan Pod terbaru Ready.'
scc_ok=$(jq -r 'all(.[]; (.metadata.annotations["openshift.io/scc"] // "") != "" and (.spec.serviceAccountName // "") != "")' <<<"$active_pods")
[[ $scc_ok == true ]] || belum_sesuai 'Pod harus mencatat SCC dan ServiceAccount.'

if [[ $phase == rollback ]]; then
  inc_rev=$(jq -r '.revision // empty' "$incident_state")
  base_tpl=$(jq -r '.template // empty' "$baseline_state")
  [[ $rev -gt $inc_rev && $tpl_hash == "$base_tpl" ]] \
    || belum_sesuai 'Setelah rollback, template harus kembali sama dengan baseline.'
fi
if [[ $phase == recovery ]]; then
  rb_rev=$(jq -r '.revision // empty' "$rollback_state")
  base_core=$(jq -r '.core // empty' "$baseline_state")
  [[ $rev -ge $rb_rev ]] || belum_sesuai 'Revisi recovery harus setelah rollback.'
  [[ $core_hash == "$base_core" ]] || belum_sesuai 'Template tanpa anotasi harus sama dengan baseline.'
  if [[ $rev == "$rb_rev" ]]; then
    belum_bisa 'Revisi belum berubah sejak rollback. Minta instruktur memeriksa bukti apply.'
  fi
fi

check_config
ready_uids=$(jq -c '[.[] | select(any(.status.conditions[]?; .type == "Ready" and .status == "True")) | .metadata.uid] | unique | sort' <<<"$active_pods")
check_network "$ready_uids"
check_volume volume_now
if [[ $phase != baseline ]]; then
  old_vol=$(jq -c '.volume' "$baseline_state")
  [[ $volume_now == "$old_vol" ]] || belum_sesuai 'PVC, PV, atau isi penanda berubah dari baseline.'
fi

if [[ $phase == baseline ]]; then
  jq -n --arg rs "$active" --arg deploy "$dep_uid" --arg rev "$rev" --arg template "$tpl_hash" --arg core "$core_hash" --arg image "$image_hash" --argjson volume "$volume_now" \
    '{rs:$rs, deploy:$deploy, revision:$rev, template:$template, core:$core, image:$image, volume:$volume}' > "$baseline_state"
  rm -f "$incident_state" "$rollback_state"
  echo 'Lulus. Baseline saldo-api sehat. Skor tahap ini 20/80.'
  echo "Revisi $rev"
  echo 'Simpan hasil ini.'
  exit 0
fi

if [[ $phase == rollback ]]; then
  jq -n --arg rev "$rev" '{revision:$rev}' > "$rollback_state"
  echo 'Lulus. Rollback kembali ke template baseline. Skor otomatis 60/80.'
  echo "Revisi $rev"
  echo 'Simpan riwayat rollback.'
  exit 0
fi

echo 'Lulus. Recovery sesuai baseline. Skor otomatis 80/80.'
echo "Revisi $rev"
echo 'Tunjukkan perbaikan manifest dan bukti apply.'
