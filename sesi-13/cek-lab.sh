#!/usr/bin/env bash
# Pemeriksaan read-only sebelum menghapus release latihan.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lab-common.sh"
s13_init
s13_deployment
s13_service
helm status "$LAB_R" -n "$LAB_NS" --kube-context "$LAB_CTX"
printf '\nProject yang terdaftar: %s\nRelease yang terdaftar: %s\n' "$LAB_NS" "$LAB_R"
echo 'Periksa nama tersebut sebelum uninstall. Helper ini tidak menghapus resource.'
