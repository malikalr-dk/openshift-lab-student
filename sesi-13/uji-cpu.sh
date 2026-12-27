#!/usr/bin/env bash
# Satu uji CPU terbatas di release yang didaftarkan oleh setup, setelah checker hpa.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lab-common.sh"
s13_init
local_timeout=""
for cmd in timeout gtimeout; do
  if command -v "$cmd" >/dev/null && "$cmd" --version 2>/dev/null | grep -q 'GNU coreutils'; then
    local_timeout="$cmd"
    break
  fi
done
[[ -n $local_timeout ]] || s13_fail 'GNU timeout/gtimeout diperlukan untuk membatasi proses lokal.'
s13_deployment
s13_hpa
s13_require_stage hpa
bash "$LAB_DIR/cek-prasyarat-hpa.sh"
s13_ready 1 || s13_fail 'Pastikan HPA memiliki metrik CPU, target/current 1 dan Deployment 1/1 Ready. Simpan checker hpa dahulu.'
[[ $(s13_read auth can-i create pods --subresource=exec) == yes ]] || s13_fail 'Tidak ada izin exec. Gunakan contoh hitungan di slide.'
jq -e --arg image "$LAB_IMAGE" '
  .spec.template.spec.containers | length == 1 and any(.[]; .name == "api" and .image == $image
  and .resources.requests.cpu == "100m" and .resources.limits.cpu == "500m")
' >/dev/null <<<"$DEP_JSON" || s13_fail 'Image, CPU request atau CPU limit berbeda dari latihan.'

# Pilih hanya Pod Ready yang dikendalikan ReplicaSet milik Deployment terdaftar.
uid=$(jq -r '.metadata.uid' <<<"$DEP_JSON")
rs=$(s13_read get rs -l "instance=$LAB_R" -o json) || s13_fail 'ReplicaSet tidak bisa dibaca.'
rs_uids=$(jq -c --arg uid "$uid" '[.items[] | select(any(.metadata.ownerReferences[]?; .controller == true and .kind == "Deployment" and .uid == $uid)) | .metadata.uid]' <<<"$rs")
pods=$(s13_read get pods -l "instance=$LAB_R" -o json) || s13_fail 'Pod tidak bisa dibaca.'
pod=$(jq -er --argjson owners "$rs_uids" --arg image "$LAB_IMAGE" '
  [.items[]
   | select(.metadata.deletionTimestamp == null and .status.phase == "Running")
   | select(any(.metadata.ownerReferences[]?; .controller == true and .kind == "ReplicaSet" and (.uid as $u | $owners | index($u) != null)))
   | select((.spec.containers | length) == 1)
   | select(any(.spec.containers[]?; .name == "api" and .image == $image and .resources.requests.cpu == "100m" and .resources.limits.cpu == "500m"))
   | select(any(.status.containerStatuses[]?; .name == "api" and .ready == true))
   | .metadata.name]
  | if length == 1 then .[0] else error("Pod Ready milik release tidak unik") end' <<<"$pods") || s13_fail 'Tidak menemukan tepat satu Pod Ready yang aman untuk uji CPU.'
remote_timeout=$(s13_read exec "pod/$pod" -c api -- timeout --version) || s13_fail 'GNU timeout tidak tersedia di container. Gunakan contoh hitungan.'
grep -q 'GNU coreutils' <<<"$remote_timeout" || s13_fail 'GNU timeout diperlukan untuk menjamin beban berhenti.'
# Marker dibuat atomik sebelum uji; jangan ulangi beban setelah percobaan gagal/interupsi.
# Marker hanya lokal, bukan bukti checker.
if ! (set -o noclobber; printf '%s\n' "$pod" > "$LAB_DIR/.cpu-started") 2>/dev/null; then
  s13_fail 'Uji CPU telah dicoba pada release ini. Jangan mengulangi beban tanpa arahan instruktur.'
fi
echo "Uji CPU maksimal 90 detik pada Pod $pod (container api)."
# Timeout remote membatasi beban bahkan bila koneksi/Web Terminal terputus.
# Timeout lokal membatasi sesi oc exec jika koneksi macet.
"$local_timeout" --preserve-status -k 5s 110s oc --context "$LAB_CTX" -n "$LAB_NS" exec "pod/$pod" -c api -- timeout -k 2s 90s sh -c 'while :; do :; done' &
uji=$!
cleanup() {
  if [[ -n ${uji:-} ]]; then kill "$uji" 2>/dev/null || true; wait "$uji" 2>/dev/null || true; fi
}
trap cleanup EXIT
trap 'echo "Uji dihentikan. Timeout remote tetap membatasi proses maksimal 90 detik. Jangan ulangi uji." >&2; exit 130' INT
trap 'exit 143' TERM
for i in {1..11}; do
  kill -0 "$uji" 2>/dev/null || break
  s13_status || true
  sleep 10
done
rc=0
wait "$uji" || rc=$?
uji=''
# 124 normal untuk GNU timeout remote. --preserve-status mencegah timeout lokal
# yang mematikan oc terlihat seperti 124. Status HPA/Deployment tetap menentukan tahap.
if [[ $rc != 124 ]]; then
  s13_fail "Uji CPU berhenti dengan status $rc. Timeout remote tetap membatasi beban. Catat hasil dan jangan ulangi uji tanpa instruktur."
fi
echo 'Proses uji telah berhenti. Memeriksa apakah dua replika sudah siap.'
for i in {1..4}; do
  s13_deployment
  s13_hpa
  s13_status || true
  if s13_ready 2; then
    printf '%s\n' 'two-ready' > "$LAB_DIR/.cpu-scale-ready"
    echo 'HPA dan Deployment menunjukkan dua replika siap. Jalankan checker scale sekarang:'
    printf 'bash ./cek-sesi13.sh scale "%s"\n' "$LAB_R"
    echo 'Jika checker belum sesuai, catat hasil dan jangan mengulang upgrade atau uji CPU.'
    exit 0
  fi
  [[ $i == 4 ]] || sleep 10
done
echo 'Dua replika siap belum teramati. Simpan status dan Events ketika tersedia, hentikan tahap scale. Jangan mengklaim lulus.' >&2
s13_read describe hpa "$LAB_R" || true
exit 1
