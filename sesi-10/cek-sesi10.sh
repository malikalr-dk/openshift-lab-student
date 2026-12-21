#!/usr/bin/env bash
# Cek sesi 10. Pakai: bash cek-sesi10.sh awal|grant|revoke
set -eu
phase=${1:-}
run=${2:-}
if [[ $phase != awal && $phase != grant && $phase != revoke ]] || [[ ${3:-} != '' ]] || [[ -n $run && ! $run =~ ^saldo-[0-9]+-[0-9]+$ ]]; then
  echo 'Pakai: bash cek-sesi10.sh awal'
  echo 'Setelah RoleBinding dibuat: bash cek-sesi10.sh grant'
  echo 'Setelah RoleBinding dihapus: bash cek-sesi10.sh revoke'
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

ctx=$(oc config current-context 2>/dev/null) || belum_bisa 'Belum login. Buka Web Terminal lagi.'
ns=$(oc --context "$ctx" project -q 2>/dev/null) || belum_bisa 'Project belum bisa dibaca.'
[[ $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'
[[ $ns != kube-* && $ns != openshift-* ]] || belum_bisa 'Project aktif bukan project Sandbox milikmu. Jalankan: oc project -q'

if [[ -z $run ]]; then
  oc_json sas get sa -o json
  matches=$(jq -r '.items[].metadata.name' <<<"$sas" | grep -E '^saldo-[0-9]+-[0-9]+-op$' | sed 's/-op$//' || true)
  count=$(printf '%s\n' "$matches" | grep -c . || true)
  [[ $count -eq 1 ]] || {
    [[ $count -eq 0 ]] && belum_sesuai 'ServiceAccount latihan belum ada. Buat objek sesi 10 dulu.'
    belum_bisa 'Ada lebih dari satu putaran latihan. Hapus yang tidak dipakai.'
  }
  run=$matches
fi

op=$run-op
app=$run-app
cm=$run-config
sec=$run-secret

state_root=$HOME/.openshift-selfcheck/sesi10/$(printf '%s' "$ctx|$ns|$run" | "${hash_cmd[@]}" | awk '{print $1}' | cut -c1-24)
mkdir -p "$state_root"
awal_state=$state_root/awal.json
grant_state=$state_root/grant.json

if [[ $phase == grant && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi10.sh awal'
fi
if [[ $phase == revoke && ! -f $awal_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi10.sh awal'
fi
if [[ $phase == revoke && ! -f $grant_state ]]; then
  belum_bisa 'Jalankan dulu: bash cek-sesi10.sh grant'
fi

oc_json bindings get rolebindings.rbac.authorization.k8s.io -o json

check_pod() {
  local ident=$1 dest=$2
  local pod ready sa scc uid
  oc_json pod get pod "$ident" -o json
  if jq -e '.metadata.deletionTimestamp != null' <<<"$pod" >/dev/null; then
    belum_bisa "Pod $ident masih dihapus. Tunggu sebentar, lalu ulangi."
  fi
  ready=$(jq -r '(.status.conditions // []) | any(.type == "Ready" and .status == "True")' <<<"$pod")
  sa=$(jq -r '.spec.serviceAccountName // empty' <<<"$pod")
  scc=$(jq -r '.metadata.annotations["openshift.io/scc"] // empty' <<<"$pod")
  uid=$(jq -r '.metadata.uid // empty' <<<"$pod")
  [[ $ready == true && $sa == "$ident" && -n $scc && -n $uid ]] \
    || belum_sesuai "Pod $ident harus Ready, memakai ServiceAccount sendiri, dan punya anotasi SCC."
  printf -v "$dest" '%s' "$uid"
}

bindings_for() {
  local ident=$1
  jq -c --arg ident "$ident" --arg ns "$ns" '
    [.items[]
     | select(any(.subjects[]?;
         .kind == "ServiceAccount"
         and .name == $ident
         and ((.namespace // $ns) == $ns)))]
  ' <<<"$bindings"
}

check_role() {
  local ident=$1 res=$2 target=$3
  local role ok
  oc_json role get role "$ident" -o json
  ok=$(jq -r --arg res "$res" --arg target "$target" '
    (.rules | length) == 1
    and .rules[0].resources == [$res]
    and .rules[0].verbs == ["get"]
    and .rules[0].apiGroups == [""]
    and .rules[0].resourceNames == [$target]
  ' <<<"$role")
  [[ $ok == true ]] || belum_sesuai "Role $ident harus hanya mengizinkan get pada $target."
}

check_grant_binding() {
  local ident=$1 mine ok
  mine=$(bindings_for "$ident")
  ok=$(jq -r --arg ident "$ident" --arg ns "$ns" '
    length == 1
    and .[0].metadata.name == $ident
    and .[0].roleRef.kind == "Role"
    and .[0].roleRef.name == $ident
    and (.[0].subjects | length) == 1
    and .[0].subjects[0].kind == "ServiceAccount"
    and .[0].subjects[0].name == $ident
    and ((.[0].subjects[0].namespace // $ns) == $ns)
  ' <<<"$mine")
  [[ $ok == true ]] || belum_sesuai "Harus ada tepat satu RoleBinding $ident untuk ServiceAccount itu."
}

probe() {
  local ident=$1 expect=$2
  local out rc
  set +e
  out=$(oc --context "$ctx" -n "$ns" exec -i "$ident" -c uji -- python3 - "$app" "$cm" "$sec" <<'PY' 2>/dev/null
import http.client, os, ssl, sys
from pathlib import Path
p = Path("/var/run/secrets/kubernetes.io/serviceaccount")
ns = (p/"namespace").read_text().strip()
ctx = ssl.create_default_context(cafile=str(p/"ca.crt"))
auth = "Bearer " + (p/"token").read_text().strip()
for kind, name in zip(("pods","configmaps","secrets"), sys.argv[1:]):
    conn = http.client.HTTPSConnection(
        os.environ["KUBERNETES_SERVICE_HOST"],
        int(os.environ["KUBERNETES_SERVICE_PORT_HTTPS"]),
        context=ctx, timeout=8)
    path = f"/api/v1/namespaces/{ns}/{kind}/{name}"
    conn.request("GET", path, headers={"Authorization": auth})
    print(kind, conn.getresponse().status)
    conn.close()
PY
)
  rc=$?
  set -e
  [[ $rc -eq 0 ]] || belum_sesuai "Tidak bisa menguji akses dari Pod $ident."
  out=${out//$'\r'/}
  got=$(printf '%s\n' "$out" | awk '/^(pods|configmaps|secrets)[[:space:]]+[0-9][0-9][0-9][[:space:]]*$/ {print $1, $2}')
  [[ $got == "$expect" ]] || belum_sesuai "Hasil GET dari $ident belum sesuai tahap ini."
}

check_pod "$op" op_uid
check_pod "$app" app_uid

if [[ $phase != awal ]]; then
  old_op=$(jq -r '.op // empty' "$awal_state")
  old_app=$(jq -r '.app // empty' "$awal_state")
  [[ -n $old_op && -n $old_app ]] || belum_bisa 'Catatan tahap awal rusak. Ulangi dari awal.'
  [[ $old_op == "$op_uid" && $old_app == "$app_uid" ]] \
    || belum_sesuai 'Kedua Pod harus sama dengan tahap awal.'
fi

if [[ $phase == grant ]]; then
  check_role "$op" pods "$app"
  check_role "$app" configmaps "$cm"
  check_grant_binding "$op"
  check_grant_binding "$app"
  probe "$op" $'pods 200\nconfigmaps 403\nsecrets 403'
  probe "$app" $'pods 403\nconfigmaps 200\nsecrets 403'
  jq -n --arg op "$op_uid" --arg app "$app_uid" '{op:$op, app:$app}' > "$grant_state"
  echo 'Lulus. Dua GET yang diizinkan berhasil, sisanya ditolak. Skor otomatis 60/80.'
  echo 'Simpan hasil ini.'
  exit 0
fi

mine_op=$(bindings_for "$op")
mine_app=$(bindings_for "$app")
[[ $(jq 'length' <<<"$mine_op") == 0 && $(jq 'length' <<<"$mine_app") == 0 ]] \
  || belum_sesuai 'Masih ada RoleBinding untuk ServiceAccount latihan.'
probe "$op" $'pods 403\nconfigmaps 403\nsecrets 403'
probe "$app" $'pods 403\nconfigmaps 403\nsecrets 403'

if [[ $phase == awal ]]; then
  jq -n --arg op "$op_uid" --arg app "$app_uid" '{op:$op, app:$app}' > "$awal_state"
  rm -f "$grant_state"
  echo 'Lulus. Kedua ServiceAccount masih ditolak. Skor tahap ini 20/80.'
  echo 'Simpan hasil ini sebelum membuat RoleBinding.'
  exit 0
fi

echo 'Lulus. Setelah RoleBinding dihapus, enam GET kembali ditolak. Skor otomatis 80/80.'
echo 'Simpan hasil ini.'
