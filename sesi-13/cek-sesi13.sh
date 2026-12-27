#!/usr/bin/env bash
# Cek sesi 13. Pakai: bash cek-sesi13.sh install|upgrade|rollback|hpa|scale|down
set -eu
phase=${1:-}
rel=${2:-}
case $phase in
  install|upgrade|rollback|hpa|scale|down) ;;
  *)
    echo 'Pakai: bash cek-sesi13.sh install'
    echo 'Lanjut: upgrade, rollback, hpa, scale, down'
    exit 2
    ;;
esac
if [[ ${3:-} != '' ]] || [[ -n $rel && ! $rel =~ ^saldo-h13-[0-9]+-[0-9]+$ ]]; then
  echo 'Pakai: bash cek-sesi13.sh install'
  echo 'Lanjut: upgrade, rollback, hpa, scale, down'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
need_cmd helm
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
  out=$(oc --context "$ctx" -n "$ns" --request-timeout=15s "$@" 2>"$err")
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

to_epoch() {
  local t=$1
  t=${t%Z}
  t=${t%%.*}
  t=${t/+00:00/}
  if date -u -d "$t" +%s >/dev/null 2>&1; then
    date -u -d "$t" +%s
  else
    date -j -u -f '%Y-%m-%dT%H:%M:%S' "$t" +%s
  fi
}

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

if [[ -z $rel ]]; then
  set +e
  listed=$(helm list -n "$ns" --kube-context "$ctx" -q 2>/dev/null)
  list_rc=$?
  set -e
  [[ $list_rc -eq 0 ]] || belum_bisa 'Tidak bisa membaca daftar Helm. Cek login dan koneksi.'
  matches=$(printf '%s\n' "$listed" | grep -E '^saldo-h13-[0-9]+-[0-9]+$' || true)
  count=$(printf '%s\n' "$matches" | grep -c . || true)
  [[ $count -eq 1 ]] || {
    [[ $count -eq 0 ]] && belum_sesuai 'Release Helm latihan belum ada. Install chart dulu.'
    belum_bisa 'Ada lebih dari satu release latihan. Hapus yang tidak dipakai.'
  }
  rel=$matches
fi

state_root=$HOME/.openshift-selfcheck/sesi13/$(printf '%s' "$ctx|$ns|$rel" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"

need_prev() {
  local prev=$1
  [[ -f $state_root/$prev.json ]] || belum_bisa "Jalankan dulu: bash cek-sesi13.sh $prev"
}
case $phase in
  upgrade) need_prev install ;;
  rollback) need_prev upgrade ;;
  hpa) need_prev rollback ;;
  scale) need_prev hpa ;;
  down) need_prev scale ;;
esac

expected=1
[[ $phase == upgrade ]] && expected=2
[[ $phase == rollback ]] && expected=3
[[ $phase == hpa || $phase == scale || $phase == down ]] && expected=4

set +e
hist=$(helm history "$rel" -n "$ns" --kube-context "$ctx" -o json 2>/dev/null)
hist_rc=$?
set -e
[[ $hist_rc -eq 0 ]] || belum_sesuai "Riwayat Helm $rel belum bisa dibaca."
hist_ok=$(jq -r --argjson n "$expected" '
  (map(.revision) == [range(1; $n+1)])
  and (.[-1].status == "deployed")
' <<<"$hist")
[[ $hist_ok == true ]] || belum_sesuai "Riwayat Helm harus sampai revisi $expected dan status deployed."
if [[ $expected -ge 3 ]]; then
  rb=$(jq -r '.[2].description // empty' <<<"$hist")
  rb_lc=$(printf '%s' "$rb" | tr '[:upper:]' '[:lower:]')
  [[ $rb_lc == *'rollback to 1'* ]] || belum_sesuai 'Revisi 3 harus mencatat rollback ke 1.'
fi

oc_json deploy get deploy "$rel" -o json
replicas=$(jq -r '.spec.replicas // 0' <<<"$deploy")
gen=$(jq -r '.metadata.generation // 0' <<<"$deploy")
observed=$(jq -r '.status.observedGeneration // 0' <<<"$deploy")
status_replicas=$(jq -r '.status.replicas // 0' <<<"$deploy")
updated=$(jq -r '.status.updatedReplicas // 0' <<<"$deploy")
ready_replicas=$(jq -r '.status.readyReplicas // 0' <<<"$deploy")
available=$(jq -r '.status.availableReplicas // 0' <<<"$deploy")
target=1
[[ $phase == scale ]] && target=2
if [[ $replicas != "$target" || $observed -lt $gen || $status_replicas != "$replicas" || $updated != "$replicas" || $ready_replicas != "$replicas" || $available != "$replicas" ]]; then
  belum_sesuai "Deployment harus memiliki $target replika yang sudah Ready dan Available. Cek: oc get deploy $rel"
fi
dep_uid=$(jq -r '.metadata.uid' <<<"$deploy")
[[ -n $dep_uid && $dep_uid != null ]] || belum_bisa 'UID Deployment tidak tersedia.'
jq -e --arg rel "$rel" --arg ns "$ns" '
  .metadata.name == $rel and .metadata.namespace == $ns
  and .metadata.annotations["meta.helm.sh/release-namespace"] == $ns
  and .metadata.labels["app.kubernetes.io/managed-by"] == "Helm"
  and .spec.selector.matchLabels == {instance:$rel}
  and .spec.template.metadata.labels.instance == $rel
  and (.spec.template.spec.containers | length == 1)
  and any(.spec.template.spec.containers[]?;
    .name == "api" and .resources.requests.cpu == "100m"
    and .resources.limits.cpu == "500m"
    and any(.env[]?; .name == "TESTKEY" and .valueFrom.secretKeyRef.name == "saldo-secret" and .valueFrom.secretKeyRef.key == "TESTKEY"))
' >/dev/null <<<"$deploy" || belum_sesuai 'Kepemilikan, selector atau konfigurasi Deployment berbeda dari chart latihan.'
release=$(jq -r '.metadata.annotations["meta.helm.sh/release-name"] // empty' <<<"$deploy")
color=$(jq -r '[.spec.template.spec.containers[0].env[]? | select(.name == "COLOR") | .value] | .[0] // empty' <<<"$deploy")
want_color=blue
[[ $expected -eq 2 ]] && want_color=green
[[ $release == "$rel" && $color == "$want_color" ]] \
  || belum_sesuai "Release dan COLOR harus sesuai tahap ini. COLOR sekarang: ${color:-kosong}."

if [[ $phase != install ]]; then
  old_dep=$(jq -r '.dep // empty' "$state_root/install.json")
  [[ -n $old_dep ]] || belum_bisa 'Catatan tahap install rusak. Ulangi dari install.'
  [[ $dep_uid == "$old_dep" ]] || belum_sesuai 'Deployment harus sama sejak install.'
fi

if [[ $expected -ge 4 ]]; then
  oc_json hpa get hpa "$rel" -o json
  hpa_ok=$(jq -r --arg rel "$rel" '
    .spec.scaleTargetRef == {apiVersion:"apps/v1",kind:"Deployment",name:$rel}
    and .spec.minReplicas == 1
    and .spec.maxReplicas == 2
    and (.spec.metrics | length == 1)
    and any(.spec.metrics[]?; .type == "Resource" and .resource.name == "cpu" and .resource.target.type == "Utilization" and .resource.target.averageUtilization == 50)
    and .spec.behavior.scaleDown.stabilizationWindowSeconds == 60
  ' <<<"$hpa")
  [[ $hpa_ok == true ]] || belum_sesuai 'HPA harus menarget Deployment apps/v1, CPU 50%, replika 1-2, dan scale-down stabilization 60 detik.'
  jq -e --arg rel "$rel" --arg ns "$ns" '
    .metadata.name == $rel and .metadata.namespace == $ns
    and .metadata.annotations["meta.helm.sh/release-name"] == $rel
    and .metadata.annotations["meta.helm.sh/release-namespace"] == $ns
    and .metadata.labels["app.kubernetes.io/managed-by"] == "Helm"
    and (.metadata.uid | type == "string" and length > 0)
  ' >/dev/null <<<"$hpa" || belum_sesuai 'HPA bukan milik release Helm latihan.'
  metric=$(jq -r '[.status.currentMetrics[]? | select(.resource.name == "cpu") | .resource.current.averageUtilization] | .[0] // empty' <<<"$hpa")
  [[ $metric =~ ^[0-9]+$ ]] || belum_bisa "Metrik CPU belum tersedia. Cek: oc describe hpa $rel"
  target=1
  [[ $phase == scale ]] && target=2
  current=$(jq -r '.status.currentReplicas // empty' <<<"$hpa")
  desired=$(jq -r '.status.desiredReplicas // empty' <<<"$hpa")
  spec_rep=$(jq -r '.spec.replicas // empty' <<<"$deploy")
  [[ $current == "$target" && $desired == "$target" && $spec_rep == "$target" ]] \
    || belum_sesuai "HPA dan Deployment harus menunjukkan $target replika."
  hpa_uid=$(jq -r '.metadata.uid' <<<"$hpa")
  if [[ $phase != hpa ]]; then
    prev=hpa
    [[ $phase == down ]] && prev=scale
    old_hpa=$(jq -r '.hpa // empty' "$state_root/$prev.json")
    since=$(jq -r '.checked // empty' "$state_root/$prev.json")
    [[ -n $old_hpa && -n $since ]] || belum_bisa "Catatan tahap $prev rusak. Ulangi dari $prev."
    [[ $hpa_uid == "$old_hpa" ]] || belum_sesuai 'HPA harus sama sejak awal pengamatan.'
    oc_json events get events -o json
    since_epoch=$(to_epoch "$since") || belum_bisa 'Waktu catatan tahap sebelumnya tidak valid.'
    now_epoch=$(date -u +%s)
    found=$(jq -r --arg uid "$hpa_uid" --arg target "$target" '
      [.items[]
       | select(.involvedObject.uid == $uid and .reason == "SuccessfulRescale")
       | select((.message // "") | test("New size: " + $target + "\\b"))
       | (.series.lastObservedTime // .lastTimestamp // .deprecatedLastTimestamp // .eventTime // "")]
      | .[] | if . == "" then "<missing>" else . end
    ' <<<"$events")
    ok=0
    missing_time=0
    if [[ -n $found ]]; then
      while IFS= read -r stamp; do
        [[ -n $stamp && $stamp != "<missing>" ]] || { missing_time=1; continue; }
        t=$(to_epoch "$stamp") || { missing_time=1; continue; }
        if [[ $t -gt $since_epoch && $t -le $now_epoch ]]; then
          ok=1
        fi
      done <<<"$found"
    fi
    if [[ $ok != 1 && $missing_time == 1 ]]; then
      belum_bisa 'Waktu Event HPA tidak tersedia.'
    fi
    [[ $ok == 1 ]] || belum_sesuai "Belum ada Event HPA SuccessfulRescale baru ke $target replika."
  fi
fi

# Score includes the actual /health body. A temporary loopback port-forward tests one backend.
oc_json svc get svc "$rel" -o json
jq -e --arg rel "$rel" --arg ns "$ns" '
  .metadata.name == $rel and .metadata.namespace == $ns
  and .metadata.annotations["meta.helm.sh/release-name"] == $rel
  and .metadata.annotations["meta.helm.sh/release-namespace"] == $ns
  and .metadata.labels["app.kubernetes.io/managed-by"] == "Helm"
  and .spec.selector == {instance:$rel}
  and any(.spec.ports[]?; .port == 8080 and .targetPort == 8080)
' >/dev/null <<<"$svc" || belum_sesuai 'Service latihan tidak sesuai.'
pf_log=$(mktemp)
pf=''
cleanup_pf() {
  if [[ -n $pf ]]; then kill "$pf" 2>/dev/null || true; wait "$pf" 2>/dev/null || true; fi
  rm -f -- "$pf_log"
}
trap cleanup_pf EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
oc --context "$ctx" -n "$ns" port-forward --address=127.0.0.1 "svc/$rel" :8080 >"$pf_log" 2>&1 &
pf=$!
port=''
for i in {1..15}; do
  kill -0 "$pf" 2>/dev/null || break
  port=$(sed -nE 's/^Forwarding from 127\.0\.0\.1:([0-9]+) -> 8080[[:space:]]*$/\1/p' "$pf_log" | head -n1)
  [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] && break
  sleep 1
done
[[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]] || belum_bisa 'Port-forward belum siap. Periksa izin dan Pod.'
health_rc=0
body=$(curl --noproxy '*' -fsS --max-time 5 "http://127.0.0.1:$port/health") || health_rc=$?
[[ $health_rc != 22 ]] || belum_sesuai 'Endpoint /health tidak mengembalikan HTTP sukses.'
[[ $health_rc == 0 ]] || belum_bisa 'Endpoint /health tidak dapat dihubungi.'
[[ $body == "UP-$want_color-true" ]] || belum_sesuai "Respons /health harus UP-$want_color-true."
echo "Respons /health: $body"
cleanup_pf
trap - EXIT INT TERM

now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
if [[ $expected -ge 4 ]]; then
  jq -n --arg dep "$dep_uid" --arg hpa "$hpa_uid" --arg checked "$now" \
    '{dep:$dep, hpa:$hpa, checked:$checked}' > "$state_root/$phase.json"
else
  jq -n --arg dep "$dep_uid" '{dep:$dep}' > "$state_root/$phase.json"
fi
if [[ $phase == install ]]; then
  rm -f "$state_root/upgrade.json" "$state_root/rollback.json" "$state_root/hpa.json" "$state_root/scale.json" "$state_root/down.json"
fi

score=10/80
[[ $phase == upgrade ]] && score=20/80
[[ $phase == rollback ]] && score=40/80
[[ $phase == hpa ]] && score=50/80
[[ $phase == scale ]] && score=70/80
[[ $phase == down ]] && score=80/80
echo "Lulus. Tahap $phase sesuai. Skor otomatis $score."
echo 'Respons API terverifikasi melalui satu backend. Simpan grafik dan Events.'
echo 'Simpan hasil ini.'
