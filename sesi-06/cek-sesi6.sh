#!/usr/bin/env bash
# Cek sesi 6. Pakai: bash cek-sesi6.sh
set -eu
if [[ ${1:-} != '' ]]; then
  echo 'Pakai: bash cek-sesi6.sh'
  exit 2
fi

belum_bisa() { echo "Belum bisa dicek. $1"; exit 2; }
belum_sesuai() { echo "Belum sesuai. $1"; exit 1; }
need_cmd() { command -v "$1" >/dev/null || belum_bisa "Perintah $1 tidak ada di terminal ini."; }
need_cmd oc
need_cmd jq
need_cmd curl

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

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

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

rev=$(jq -r '.metadata.annotations["deployment.kubernetes.io/revision"] // empty' <<<"$deploy")
[[ $rev =~ ^[1-9][0-9]*$ ]] || belum_bisa 'Tunggu Deployment mencatat revisi, lalu ulangi.'
dep_uid=$(jq -r '.metadata.uid' <<<"$deploy")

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
ready_uids=$(jq -c --arg rs "$active" '
  [.items[]
   | select(.metadata.deletionTimestamp == null)
   | select(any(.metadata.ownerReferences[]?; .controller == true and .uid == $rs))
   | select(any(.status.conditions[]?; .type == "Ready" and .status == "True"))
   | .metadata.uid] | sort
' <<<"$pods_json")
ready_count=$(jq 'length' <<<"$ready_uids")
[[ $ready_count == "$replicas" ]] || belum_sesuai 'Pod Ready belum sesuai revisi aktif saldo-api.'

oc_json svc get svc saldo-uji -o json
selector_ok=$(jq -r --argjson labels "$(jq '.spec.template.metadata.labels' <<<"$deploy")" '
  (.spec.selector // {}) as $sel
  | ($sel | length) > 0
  and ([$sel | to_entries[] | $labels[.key] == .value] | all)
  and any(.spec.ports[]?; .port == 8080 and (.protocol // "TCP") == "TCP" and (.targetPort == 8080 or .targetPort == "http"))
' <<<"$svc")
[[ $selector_ok == true ]] || belum_sesuai 'Service saldo-uji harus memilih app=saldo-api di port 8080.'

oc_json slices get endpointslices -l kubernetes.io/service-name=saldo-uji -o json
endpoint_uids=$(jq -c '
  [.items[]
   | select(any(.ports[]?; .port == 8080 and (.protocol // "TCP") == "TCP"))
   | .endpoints[]?
   | select(.conditions.ready == true)
   | .targetRef.uid] | unique | sort
' <<<"$slices")
[[ $(jq 'length' <<<"$endpoint_uids") -gt 0 ]] || belum_sesuai 'EndpointSlice belum punya endpoint Ready.'
[[ $endpoint_uids == "$ready_uids" ]] || belum_sesuai 'Endpoint Ready tidak cocok dengan Pod revisi aktif.'

oc_json route get route saldo-uji -o json
host=$(jq -r '.spec.host // empty' <<<"$route")
route_ok=$(jq -r --arg host "$host" '
  .spec.to.name == "saldo-uji"
  and .spec.tls.termination == "edge"
  and ($host | test("^[a-z0-9.-]+\\.apps\\.[a-z0-9.-]+$"))
  and any(.status.ingress[]?; .host == $host and any(.conditions[]?; .type == "Admitted" and .status == "True"))
' <<<"$route")
[[ $route_ok == true ]] || belum_sesuai 'Route edge saldo-uji belum diterima router.'

check_url() {
  local path=$1 expect=$2 out code body
  set +e
  out=$(curl -q --max-time 10 --max-filesize 8192 -sS -w '\n%{http_code}' "https://$host/$path")
  rc=$?
  set -e
  [[ $rc -eq 0 ]] || belum_bisa "Tidak bisa membuka https://$host/$path"
  code=${out##*$'\n'}
  body=${out%$'\n'*}
  body=${body%$'\r'}
  [[ $code == 200 && $body == "$expect" ]] || belum_sesuai "GET /$path harus HTTP 200 dan isi $expect. Sekarang HTTP $code."
}
check_url health UP-green-true
check_url saldo 150000

client=$(oc --context "$ctx" -n "$ns" exec klien-lab -- curl --noproxy '*' -fsS --max-time 6 http://saldo-uji:8080/health 2>/dev/null) \
  || belum_sesuai 'Pod klien-lab belum bisa membuka Service saldo-uji.'
[[ $client == UP-green-true ]] || belum_sesuai 'Dari klien-lab, /health harus berisi UP-green-true.'

echo 'Lulus. Service, Route, dan akses dari klien-lab sesuai sesi 6. Skor otomatis 80/80.'
echo "Host $host"
echo 'Simpan hasil ini.'
