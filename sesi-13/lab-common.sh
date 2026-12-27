#!/usr/bin/env bash
# Fungsi internal untuk helper Sesi 13. Jangan source langsung dari URL.
s13_fail() { echo "Belum bisa dilanjutkan. $*" >&2; exit 2; }
s13_oc() { oc --context "$LAB_CTX" -n "$LAB_NS" "$@"; }
s13_read() { oc --context "$LAB_CTX" -n "$LAB_NS" --request-timeout=15s "$@"; }

s13_init() {
  local active active_ns need
  for need in oc jq helm; do command -v "$need" >/dev/null || s13_fail "Perintah $need belum ada."; done
  LAB_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || s13_fail 'Lokasi helper tidak ditemukan.'
  [[ -f $LAB_DIR/.s13-lab ]] || s13_fail 'Jalankan source ./siapkan-lab.sh dari repositori peserta terlebih dahulu.'
  {
    IFS= read -r LAB_CTX && IFS= read -r LAB_NS && IFS= read -r LAB_R && IFS= read -r LAB_IMAGE
  } < "$LAB_DIR/.s13-lab" || s13_fail 'Catatan setup tidak lengkap.'
  [[ -n $LAB_CTX && $LAB_NS =~ ^[a-z0-9][a-z0-9-]*-dev$ && $LAB_NS != kube-* && $LAB_NS != openshift-* &&
     $LAB_R =~ ^saldo-h13-[0-9]+-[0-9]+$ && $LAB_IMAGE =~ ^[a-zA-Z0-9._:/-]+@sha256:[a-f0-9]{64}$ ]] || s13_fail 'Catatan setup tidak sesuai format.'
  active=$(oc config current-context) || s13_fail 'Periksa login.'
  active_ns=$(oc --context "$active" project -q) || s13_fail 'Project aktif tidak dapat dibaca.'
  [[ $active == "$LAB_CTX" && $active_ns == "$LAB_NS" ]] || s13_fail 'Konteks/project aktif berbeda dari saat setup. Hentikan.'
  [[ ${R:-} == "$LAB_R" && ${NS:-} == "$LAB_NS" && ${IMAGE:-} == "$LAB_IMAGE" ]] || s13_fail 'Variabel R, NS atau IMAGE berbeda dari saat setup. Gunakan terminal yang sama.'
}
s13_owned() {
  # Verifikasi annotations Helm dan namespace; tidak cukup hanya dengan nama.
  jq -e --arg r "$LAB_R" --arg ns "$LAB_NS" '
    .metadata.name == $r and .metadata.namespace == $ns
    and .metadata.annotations["meta.helm.sh/release-name"] == $r
    and .metadata.annotations["meta.helm.sh/release-namespace"] == $ns
    and .metadata.labels["app.kubernetes.io/managed-by"] == "Helm"
  ' >/dev/null <<<"$1"
}
s13_deployment() {
  DEP_JSON=$(s13_read get deploy "$LAB_R" -o json) || s13_fail 'Deployment latihan belum bisa dibaca.'
  s13_owned "$DEP_JSON" || s13_fail 'Deployment bukan milik release Helm latihan ini.'
  jq -e --arg r "$LAB_R" --arg image "$LAB_IMAGE" '
    .spec.selector.matchLabels.instance == $r
    and .spec.template.metadata.labels.instance == $r
    and any(.spec.template.spec.containers[]?; .name == "api" and .image == $image)
  ' >/dev/null <<<"$DEP_JSON" || s13_fail 'Selector atau image Deployment berbeda dari chart latihan.'
}
s13_service() {
  SVC_JSON=$(s13_read get svc "$LAB_R" -o json) || s13_fail 'Service latihan belum bisa dibaca.'
  s13_owned "$SVC_JSON" || s13_fail 'Service bukan milik release Helm latihan ini.'
  jq -e --arg r "$LAB_R" '.spec.selector == {instance:$r} and any(.spec.ports[]?; .port == 8080 and .targetPort == 8080)' >/dev/null <<<"$SVC_JSON" || s13_fail 'Selector atau port Service berbeda dari chart latihan.'
}
s13_hpa() {
  HPA_JSON=$(s13_read get hpa "$LAB_R" -o json) || s13_fail 'HPA belum tersedia.'
  s13_owned "$HPA_JSON" || s13_fail 'HPA bukan milik release Helm latihan ini.'
  jq -e --arg r "$LAB_R" '
    .spec.scaleTargetRef == {apiVersion:"apps/v1",kind:"Deployment",name:$r}
    and .spec.minReplicas == 1 and .spec.maxReplicas == 2
    and (.spec.metrics | length == 1)
    and any(.spec.metrics[]?; .type == "Resource" and .resource.name == "cpu" and .resource.target.type == "Utilization" and .resource.target.averageUtilization == 50)
    and .spec.behavior.scaleDown.stabilizationWindowSeconds == 60
  ' >/dev/null <<<"$HPA_JSON" || s13_fail 'Konfigurasi HPA berbeda dari chart latihan.'
}
s13_ready() {
  local target=$1
  jq -e --argjson n "$target" '
    .spec.replicas == $n and (.status.observedGeneration // 0) >= .metadata.generation
    and .status.replicas == $n and .status.updatedReplicas == $n
    and .status.readyReplicas == $n and .status.availableReplicas == $n
  ' >/dev/null <<<"$DEP_JSON" &&
  jq -e --argjson n "$target" '
    .status.currentReplicas == $n and .status.desiredReplicas == $n
    and any(.status.currentMetrics[]?; .resource.name == "cpu" and (.resource.current.averageUtilization | type) == "number")
  ' >/dev/null <<<"$HPA_JSON"
}
s13_status() {
  s13_read get hpa "$LAB_R"
  s13_read get deploy "$LAB_R"
}

s13_require_stage() {
  # Original checker stores cumulative evidence by context, namespace and release.
  # Read its existing marker only; never create, erase or modify checker evidence.
  local phase=$1 digest file dep_uid hpa_uid
  local -a hashes
  if command -v sha256sum >/dev/null; then hashes=(sha256sum)
  elif command -v shasum >/dev/null; then hashes=(shasum -a 256)
  else s13_fail 'Checker memerlukan sha256sum atau shasum.'; fi
  digest=$(printf '%s' "$LAB_CTX|$LAB_NS|$LAB_R" | "${hashes[@]}" | awk '{print $1}' | cut -c1-24)
  file="$HOME/.openshift-selfcheck/sesi13/$digest/$phase.json"
  dep_uid=$(jq -r '.metadata.uid' <<<"$DEP_JSON")
  hpa_uid=$(jq -r '.metadata.uid' <<<"$HPA_JSON")
  [[ -f $file ]] && jq -e --arg dep "$dep_uid" --arg hpa "$hpa_uid" '
    .dep == $dep and .hpa == $hpa and (.checked | type) == "string" and (.checked | length) > 0
  ' "$file" >/dev/null 2>&1 || s13_fail "Simpan hasil Lulus checker $phase untuk Deployment dan HPA ini dahulu."
}
