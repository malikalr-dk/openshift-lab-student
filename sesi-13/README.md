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
- [Checker Sesi 13](cek-sesi13.sh), disalin oleh setup ke LAB. Checker lama tetap kompatibel.
- [Referensi manual (opsional)](Referensi-Manual.md). Jangan campur langkah manual dan praktik utama.
