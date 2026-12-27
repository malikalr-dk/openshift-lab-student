#!/usr/bin/env bash
# Preflight read-only sebelum HPA diaktifkan dan sebelum uji CPU.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lab-common.sh"
s13_init
s13_deployment
jq -e '
  .spec.replicas == 1 and .status.readyReplicas == 1 and .status.availableReplicas == 1
  and .status.updatedReplicas == 1 and (.status.observedGeneration // 0) >= .metadata.generation
  and (.spec.template.spec.containers | length == 1)
  and any(.spec.template.spec.containers[]; .name=="api" and .resources.requests.cpu=="100m"
    and .resources.limits.cpu=="500m" and .resources.requests.memory=="256Mi" and .resources.limits.memory=="512Mi")
' >/dev/null <<<"$DEP_JSON" || s13_fail 'Deployment harus stabil 1/1 dengan resource sesuai chart.'
for verb in create patch delete; do
  [[ $(s13_read auth can-i "$verb" horizontalpodautoscalers.autoscaling) == yes ]] || s13_fail "Izin $verb HPA tidak tersedia."
done
[[ $(s13_read auth can-i create pods --subresource=exec) == yes ]] || s13_fail 'Izin exec tidak tersedia.'
top=$(s13_read adm top pods -l "instance=$LAB_R" --no-headers) || s13_fail 'Metrics API belum bisa dibaca.'
[[ $(grep -cE '^[^[:space:]]+[[:space:]]+[0-9]+m?[[:space:]]+[0-9]+(Ki|Mi|Gi)?([[:space:]]|$)' <<<"$top" || true) -eq 1 ]] || s13_fail 'Metrik satu Pod belum tersedia atau Pod belum stabil. Tunggu dan cek lagi.'
printf '%s\n' "$top"
quota=$(s13_read get resourcequota -o json) || s13_fail 'ResourceQuota tidak dapat dibaca. Minta instruktur memeriksa.'
# Kuantitas CPU/memory: konversi ke core/byte. Nilai tak dikenal harus diperiksa manual.
if ! findings=$(jq -r '
  def qty:
    tostring | [capture("^(?<v>[0-9]+(?:\\.[0-9]+)?)(?<u>n|u|m|k|K|M|G|T|P|E|Ki|Mi|Gi|Ti|Pi|Ei)?$")] | (if length==1 then .[0] else error("quantity tidak dikenal") end) as $q
    | ($q.v|tonumber) * ({"":1,n:0.000000001,u:0.000001,m:0.001,k:1000,K:1000,M:1000000,G:1000000000,T:1000000000000,P:1000000000000000,E:1000000000000000000,Ki:1024,Mi:1048576,Gi:1073741824,Ti:1099511627776,Pi:1125899906842624,Ei:1152921504606846976}[$q.u // ""]);
  {"pods":1,"count/pods":1,"requests.cpu":0.1,"cpu":0.1,"limits.cpu":0.5,
   "requests.memory":268435456,"memory":268435456,"limits.memory":536870912} as $extra
  | .items[] as $q
  | ($q.status.hard // $q.spec.hard // {}) | to_entries[]
  | select($extra[.key] != null)
  | .key as $k
  | if $q.status.used[$k] == null then "\($q.metadata.name) \($k): usage belum tersedia"
    else (.value|qty) as $hard | ($q.status.used[$k]|qty) as $used
    | select($hard - $used + 0.0000000001 < $extra[$k])
    | "\($q.metadata.name) \($k): kapasitas tersisa tidak cukup untuk satu Pod tambahan"
    end
' <<<"$quota"); then
  s13_fail 'Format ResourceQuota belum bisa dipastikan. Minta instruktur memeriksa.'
fi
[[ -z $findings ]] || s13_fail "$findings"
echo 'Preflight HPA sesuai: metrik satu Pod tersedia dan quota yang terbaca cukup untuk satu Pod tambahan.'
echo 'Kuota tidak menjamin scheduler menerima Pod; amati Events dan status Ready setelah scale.'
