#!/usr/bin/env bash
# Jalankan dengan source ./siapkan-lab.sh dari salinan lokal repositori peserta.
# Tidak membuat resource di cluster dan tidak menimpa direktori atau file lama.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  echo 'Pakai: source ./siapkan-lab.sh' >&2
  exit 2
fi

_s13_setup() {
  local src ctx ns image image_tag version r lab names helm_names pods attempt required resource verb
  src=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || return 1
  for required in oc jq helm curl mktemp cp; do
    command -v "$required" >/dev/null || { echo "Perintah $required belum tersedia." >&2; return 2; }
  done
  if ! command -v sha256sum >/dev/null && ! command -v shasum >/dev/null; then
    echo 'Checksum checker memerlukan sha256sum atau shasum.' >&2
    return 2
  fi
  ctx=$(oc config current-context) || return 2
  [[ -n $ctx && $ctx != *$'\n'* && $ctx != *$'\r'* ]] || { echo 'Konteks kubeconfig tidak valid.' >&2; return 2; }
  ns=$(oc --context "$ctx" project -q) || return 2
  if [[ ! $ns =~ ^[a-z0-9][a-z0-9-]*-dev$ || $ns == kube-* || $ns == openshift-* ]]; then
    echo 'Pilih project Sandbox milik sendiri (akhiran -dev) sebelum melanjutkan.' >&2
    return 2
  fi
  version=$(helm version --short) || return 2
  [[ $version == v3.* ]] || { echo 'Latihan memerlukan Helm 3.' >&2; return 2; }
  # Baseline Helm harus dapat membuat, memperbarui, dan membersihkan resource.
  for resource in deployments.apps services secrets; do
    for verb in create patch delete; do
      [[ $(oc --context "$ctx" -n "$ns" auth can-i "$verb" "$resource") == yes ]] || {
        echo "Izin $verb $resource tidak tersedia di project latihan." >&2; return 2;
      }
    done
  done
  [[ $(oc --context "$ctx" -n "$ns" auth can-i create pods --subresource=portforward) == yes ]] || {
    echo 'Izin port-forward tidak tersedia. Minta bantuan instruktur.' >&2; return 2;
  }
  # HPA/exec/metrics dapat dibatasi Sandbox. Helm dasar masih dapat dipraktikkan.
  if [[ $(oc --context "$ctx" -n "$ns" auth can-i create horizontalpodautoscalers.autoscaling) != yes ||
        $(oc --context "$ctx" -n "$ns" auth can-i create pods --subresource=exec) != yes ]]; then
    echo 'Catatan: izin HPA atau exec belum tersedia. Gunakan demo/hitungan instruktur untuk bagian tersebut.' >&2
  fi
  # Tidak membaca isi Secret untuk ditampilkan.
  oc --context "$ctx" -n "$ns" get secret saldo-secret -o name || {
    echo 'Secret saldo-secret belum ada atau tidak bisa dibaca. Siapkan melalui latihan sebelumnya.' >&2; return 2;
  }
  image_tag=${SALDO_IMAGE_TAG:-saldo:1.0}
  if [[ ! $image_tag =~ ^[a-z0-9][a-z0-9.-]*:[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]]; then
    echo 'SALDO_IMAGE_TAG harus berbentuk nama-imagestream:tag di project latihan.' >&2
    return 2
  fi
  image=$(oc --context "$ctx" -n "$ns" get istag "$image_tag" -o jsonpath='{.image.dockerImageReference}') || return 2
  if [[ ! $image =~ ^[a-zA-Z0-9._:/-]+@sha256:[a-f0-9]{64}$ ]]; then
    echo "Tag $image_tag harus menunjuk ke image dengan digest sha256. Minta bantuan instruktur." >&2
    return 2
  fi
  # Cari nama release yang tidak bertabrakan dengan resource yang sudah ada.
  for attempt in {1..10}; do
    r="saldo-h13-$RANDOM-$RANDOM"
    helm_names=$(helm list -n "$ns" --kube-context "$ctx" --all --filter "^$r$" -q) || return 2
    names=$(oc --context "$ctx" -n "$ns" get "deploy/$r" "svc/$r" "hpa/$r" --ignore-not-found -o name) || return 2
    pods=$(oc --context "$ctx" -n "$ns" get pods,rs -l "instance=$r" -o name) || return 2
    if [[ -z $helm_names && -z $names && -z $pods ]]; then break; fi
  done
  [[ $attempt != 10 || ( -z $helm_names && -z $names && -z $pods ) ]] || {
    echo 'Belum menemukan nama release yang kosong.' >&2; return 2;
  }
  [[ $(oc config current-context) == "$ctx" && $(oc --context "$ctx" project -q) == "$ns" ]] || {
    echo 'Konteks atau project berubah; hentikan setup.' >&2; return 2;
  }
  lab=$(mktemp -d "$HOME/saldo-h13.XXXXXX") || return 1
  # Hanya salin ke direktori baru yang barusan dibuat. Tidak menimpa file home lama.
  if ! (
    umask 077
    cp -R -- "$src/saldo" "$lab/saldo" &&
    cp -- "$src"/{lab-common,cek-lab,cek-saldo,cek-prasyarat-hpa,uji-cpu,pantau-down,cek-sesi13}.sh "$lab/" &&
    printf 'image: "%s"\ncolor: blue\nautoscaling: false\n' "$image" > "$lab/saldo/values.yaml" &&
    printf '%s\n' "$ctx" "$ns" "$r" "$image" > "$lab/.s13-lab"
  ); then
    echo "Gagal menyiapkan file di $lab. Jangan lanjutkan." >&2
    return 1
  fi
  # Setelah preflight dan persiapan berkas berhasil, baru pindah ke direktori baru.
  cd -- "$lab" || return 1
  export NS="$ns" R="$r" IMAGE="$image" LAB="$lab"
  printf '\nProject: %s\nRelease: %s\nLokasi chart: %s/saldo\nImage: %s\n' "$NS" "$R" "$LAB" "$IMAGE"
  echo 'Persiapan selesai. Belum ada resource baru di cluster. Jalankan helm lint ./saldo.'
  echo 'Jangan pindah konteks/project atau menjalankan setup lagi di tengah latihan.'
}
# Tidak mengubah opsi shell pemanggil.
if _s13_setup; then
  unset -f _s13_setup
  return 0
else
  unset -f _s13_setup
  return 1
fi
