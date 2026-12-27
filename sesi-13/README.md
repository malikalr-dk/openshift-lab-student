# Sesi 13: Helm Charts, Application Management & Autoscaling

**Lingkungan:** OpenShift Web Terminal, project Sandbox sendiri, Helm 3.
**Target praktik:** install, upgrade, rollback dan HPA.

Gunakan seluruh folder sesi-13 dari clone repositori peserta:

```bash
cd ~/openshift-lab-student/sesi-13
source ./siapkan-lab.sh
```

Ikuti [Panduan praktik](Panduan-Lab.md). Setup memeriksa project dan digest image yang telah disediakan, menyiapkan chart dan helper pada direktori kerja baru, lalu mengatur variabel release. Jalankan perintah Helm langsung di terminal yang sama.

- [Chart](saldo/Chart.yaml) dan [values](saldo/values.yaml).
- [Checker Sesi 13](cek-sesi13.sh), disalin oleh setup ke LAB. Gunakan versi terbaru yang disalin ke LAB.
- [Preflight HPA](cek-prasyarat-hpa.sh), memeriksa izin, metrik, dan kuota sebelum mengaktifkan HPA atau menjalankan beban CPU.
- [Referensi manual (opsional)](Referensi-Manual.md). Jangan campur langkah manual dan praktik utama.

## Image uji HPA untuk instruktur

Image Ubuntu dapat menyediakan GNU coreutils sebagai `gnutimeout`. [Dockerfile image uji](image-uji/Dockerfile) memasang paket GNU dan membuatnya tersedia sebagai `timeout`. Gunakan digest image saldo dari project Sandbox sendiri. Pilih nama build dan ImageStream baru.

```bash
NS=$(oc project -q)
BASE=$(oc -n "$NS" get istag saldo:1.0 -o jsonpath='{.image.dockerImageReference}')
oc -n "$NS" new-build --name saldo-hpa-test --binary --strategy=docker --build-arg "SALDO_BASE_IMAGE=$BASE"
oc -n "$NS" start-build saldo-hpa-test --from-dir=image-uji --follow --wait
export SALDO_IMAGE_TAG=saldo-hpa-test:latest
source ./siapkan-lab.sh
```

Uji di Red Hat Developer Sandbox pada 27 Desember 2026 memverifikasi GNU timeout 9.7, scale-up 1 → 2 dan scale-down 2 → 1 melalui event `SuccessfulRescale`, skor checker 80/80, serta penghapusan release Helm dan resource terkait.
