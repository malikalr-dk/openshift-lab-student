# OpenShift Fundamentals · Materi peserta

Materi praktik Sesi 2–14. Gunakan hanya akun dan project Sandbox latihan milik Anda. Jangan pakai data, akun, atau kredensial produksi.

- [Persiapan Red Hat Developer Sandbox](persiapan/Panduan-Aktivasi-Sandbox.txt)
- Checker di folder masing-masing sesi memeriksa hasil latihan. Web Terminal tidak perlu Python untuk checker Bash. Sesi 12 dijalankan di laptop dengan Ansible; Sesi 9 memerlukan lingkungan Oracle yang sudah disiapkan.
- Gunakan file panduan dari sesi yang sedang berjalan. Jangan menjalankan seluruh cuplikan perintah sekaligus.

## Unduh materi dari terminal

Untuk lab OpenShift, jalankan perintah di **Web Terminal** dalam project Sandbox Anda. Untuk Sesi 12 (Ansible), gunakan terminal di laptop dengan Python 3.12–3.14. Pilih salah satu cara berikut.

Sebelum memakai checker OpenShift, pastikan command -v oc dan command -v jq menampilkan lokasi program. Untuk checker yang memerlukan checksum, sediakan sha256sum atau shasum. Praktik HTTP memakai curl; Sesi 13 juga memakai Helm. Jika ada alat yang tidak tersedia, beri tahu instruktur sebelum mulai.

### 1. Git: ambil semua panduan, kode, dan checker

Clone sekali. Setelah itu, buka folder sesi yang sedang dikerjakan.

```bash
git clone https://github.com/malikalr-dk/openshift-lab-student.git
cd openshift-lab-student
```

Jika panduan memakai path `~/cek-sesi2.sh`, `~/cek-sesi3.sh`, atau `~/cek-alp.sh`, salin checker dari hasil clone. Pilih baris yang sesuai dengan sesi Anda:

```bash
cp sesi-02/cek-sesi2.sh "$HOME/cek-sesi2.sh"
cp sesi-03/cek-sesi3.sh "$HOME/cek-sesi3.sh"
cp sesi-14/cp5/cek-alp.sh "$HOME/cek-alp.sh"
```

Untuk build aplikasi Sesi 4 dan Sesi 5, ikuti [penyiapan folder saldo-lab](sesi-04/Panduan-Lab.md#siapkan-direktori-build-dari-git) setelah clone.

Sesi 13 memerlukan chart dan helper di seluruh folder sesi, bukan hanya checker. Ikuti [persiapan Sesi 13](sesi-13/README.md) di lokasi clone lokal Anda.

### 2. curl: ambil satu checker tanpa clone

Jalankan hanya baris untuk sesi Anda. Perintah ini mengunduh checker, bukan kode atau panduan lab.

```bash
# Sesi 2
curl -fL https://raw.githubusercontent.com/malikalr-dk/openshift-lab-student/main/sesi-02/cek-sesi2.sh -o "$HOME/cek-sesi2.sh"
# Sesi 3
curl -fL https://raw.githubusercontent.com/malikalr-dk/openshift-lab-student/main/sesi-03/cek-sesi3.sh -o "$HOME/cek-sesi3.sh"
# Sesi 14 (CP5)
curl -fL https://raw.githubusercontent.com/malikalr-dk/openshift-lab-student/main/sesi-14/cp5/cek-alp.sh -o "$HOME/cek-alp.sh"
```

Untuk sesi lain, buka file checker dari daftar sesi di bawah, lalu salin alamat **Raw** dan gunakan nama file yang tercantum di panduan.

## Materi sesi

- [sesi-02: Kubernetes Fundamentals & Core Resources](sesi-02/README.md)
- [sesi-03: OpenShift Platform, Project & CLI](sesi-03/README.md)
- [sesi-04: Deploying Spring Boot Application](sesi-04/README.md)
- [sesi-05: Image Registry, ConfigMap & Secret](sesi-05/README.md)
- [sesi-06: OpenShift Networking, Service & Route](sesi-06/README.md)
- [sesi-07: Network Policy, Firewall & Connectivity Troubleshooting](sesi-07/README.md)
- [sesi-08: Persistent Storage & Database Integration](sesi-08/README.md)
- [sesi-09: Oracle Integration, Database Backup & Recovery](sesi-09/README.md)
- [sesi-10: OpenShift Security: SCC, RBAC & Service Accounts](sesi-10/README.md)
- [sesi-11: OpenShift Observability & Troubleshooting](sesi-11/README.md)
- [sesi-12: Ansible Fundamentals & Playbook Automation](sesi-12/README.md)
- [sesi-13: Helm Charts, Application Management & Autoscaling](sesi-13/README.md)
- [sesi-14: CI/CD dan ALP Checkpoint 5](sesi-14/README.md)
