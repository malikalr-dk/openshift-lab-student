#!/usr/bin/env bash
# Baca endpoint satu backend Service melalui port-forward lokal sementara.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lab-common.sh"
s13_init
command -v curl >/dev/null || s13_fail 'curl belum tersedia.'
s13_deployment
s13_service
color=$(jq -er '[.spec.template.spec.containers[] | select(.name=="api") | .env[]? | select(.name=="COLOR") | .value] | if length==1 then .[0] else error("COLOR tidak unik") end' <<<"$DEP_JSON") || s13_fail 'COLOR tidak bisa dibaca.'
[[ $color == blue || $color == green ]] || s13_fail 'COLOR bukan blue atau green.'
s13_oc rollout status "deploy/$LAB_R" --timeout=4m
log=$(mktemp "$LAB_DIR/pf.XXXXXX")
pf=''
cleanup() {
  if [[ -n $pf ]]; then kill "$pf" 2>/dev/null || true; wait "$pf" 2>/dev/null || true; fi
  rm -f -- "$log"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
s13_oc port-forward --address=127.0.0.1 "svc/$LAB_R" :8080 >"$log" 2>&1 &
pf=$!
for i in {1..15}; do
  kill -0 "$pf" 2>/dev/null || break
  port=$(sed -nE 's/^Forwarding from 127\.0\.0\.1:([0-9]+) -> 8080[[:space:]]*$/\1/p' "$log" | head -n1)
  if [[ $port =~ ^[0-9]+$ && $port -ge 1 && $port -le 65535 ]]; then
    body=$(curl --noproxy '*' -fsS --max-time 5 "http://127.0.0.1:$port/health") || s13_fail 'Endpoint /health gagal diakses.'
    [[ $body == "UP-$color-true" ]] || { echo "Respons /health harus UP-$color-true." >&2; exit 1; }
    printf '%s\n' "$body"
    exit 0
  fi
  sleep 1
done
echo 'Port-forward belum siap. Periksa status Service/Pod dan izin port-forward.' >&2
cat "$log" >&2
exit 1
