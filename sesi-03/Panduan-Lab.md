# Panduan lab sesi 3: OpenShift Platform, Project & CLI


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi3.sh`. Simpan sebagai `~/cek-sesi3.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
oc
OpenShift
Tujuan sesi
Anda akan mencari Deployment yang sama di Web Console dan di terminal, lalu menjelaskan mengapa daftar Pod bisa kosong.
Fokus latihan
Pemeriksaan project dan status Deployment melalui Web Console dan CLI
Sebelum mulai
Masuk ke OpenShift Sandbox dengan akun Anda. Catat nama project yang tersedia.
Pemeriksaan awal
Buka Web Terminal lewat ikon >_ di bagian atas konsol.
Buka Developer Sandbox
Panduan aktivasi akun
Unduh checker dan panduan lab
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi3.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Panduan akun

Buka https://sandbox.redhat.com/ dan pilih OpenShift. Jika akun masih menunggu persetujuan, ikuti demo instruktur. Gunakan project masing-masing. Daftar workload boleh kosong. Jika Web Terminal meminta lokasi workspace, pilih project latihan. Tunggu sampai shell siap. Terminal dapat membuat Pod pendukungnya sendiri. Catat kondisi ini sebagai titik awal.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc

`````

## Slide 10

`````text
Praktik · Web Console
Pemilihan Project di Web Console
CLI
Web Console
Home → Projects
Cari project milik Anda. Catat nama persisnya dari kolom Name untuk dipakai di terminal.
Workloads → Deployments
Pilih project tadi di bagian atas halaman. Hapus filter pencarian dan periksa apakah sudah ada Deployment.
Buka OpenShift dari halaman Sandbox. Periksa project yang dipilih sebelum mencari aplikasi.

Red Hat   /   Projects
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/building_applications/projects
`````

## Slide 11

`````text
Web Terminal
Identitas dan Konteks CLI
CLI
Web Console
Tujuan
Perintah
Hasil yang dicari
Cek akun
oc whoami
Nama pengguna
Cek cluster
oc whoami --show-server
Alamat API cluster
Cek project
oc project -q
Nama project aktif
Web Terminal memakai sesi login konsol. Periksa akun dan project sebelum menjalankan perintah lain.
Buka Web Terminal dari toolbar konsol. Jalankan tiga perintah di tabel. Jika identitas atau nama project berbeda dari yang Anda harapkan, berhenti dan periksa sesi login. Hindari menampilkan token. Opsi login dari terminal lokal hanya diperlukan di luar Web Terminal.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 12

`````text
Praktik · Project
Project Aktif di Terminal
CLI
Web Console
Ganti lab-a dengan nama project Anda. Perintah oc project -q menampilkan nama project yang aktif.
Pilih dari daftar
oc get projects
oc project lab-a
oc project -q
Periksa satu project
LAB=$(oc project -q)
oc get pods -n "$LAB"
Opsi -n memilih project untuk satu perintah.
Masih di terminal yang sama, jalankan perintah berikut. Ketik nama project Anda pada prompt.

oc get projects
read -r -p 'Nama project lab > ' LAB
oc project "$LAB"
oc project -q
oc get pods -n "$LAB"

Hentikan praktik bila perpindahan project gagal atau hasil oc project -q berbeda dari nama yang ditugaskan. Nilai LAB dipakai kembali sampai pembersihan. Jika membuka terminal baru, ulangi verifikasi dan pengisian variabel.

Red Hat   /   Projects
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/building_applications/projects
`````

## Slide 13

`````text
Pemeriksaan akses
Pemeriksaan Hak Akses
CLI
Web Console
Gunakan oc auth can-i untuk memeriksa satu tindakan pada satu jenis resource di project tujuan.
Resource
Lihat daftar
Buat
Hapus
deployments
list
create
delete
pods
list
—
—
Jawaban yes berlaku untuk tindakan yang ditanyakan. Periksa izin hapus sebelum membuat objek.
Jalankan satu per satu. Tanda garis menunjukkan tindakan yang tidak diperlukan dalam latihan.

oc auth can-i list pods -n "$LAB"
oc auth can-i list deployments.apps -n "$LAB"
oc auth can-i get deployments.apps -n "$LAB"
oc auth can-i create deployments.apps -n "$LAB"
oc auth can-i delete deployments.apps -n "$LAB"

Harapkan yes untuk semua pemeriksaan. Bila hanya boleh membaca, ikuti demonstrasi instruktur untuk langkah tulis. Izin create belum menjamin objek diterima karena kebijakan admission atau kuota juga dapat membatasi permintaan.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 14

`````text
Praktik · Inventaris awal
Daftar Resource dalam Project
CLI
Web Console
1   Project
oc project -q
2   Deployment
oc get deployments
3   Pod
oc get pods
4   Konsol
Bandingkan kedua daftar di Workloads.
Bandingkan hasil ini dengan daftar setelah Anda membuat saldo-demo.
Minta operator menjalankan perintah berikut dan anggota lain membandingkan hasilnya dengan konsol.

oc project -q
oc get deployments -n "$LAB"
oc get pods -n "$LAB"

Untuk project kosong, kedua perintah terakhir dapat menampilkan No resources found. Pastikan belum ada Deployment bernama saldo-demo. Jika sudah ada, jangan mengubahnya. Minta instruktur menyediakan project kosong atau nama latihan lain yang konsisten untuk seluruh langkah berikutnya.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 15

`````text
Membaca respons API
Daftar Kosong dan Akses Ditolak
CLI
Web Console
No resources found
Permintaan daftar berhasil. Tidak ada objek yang cocok dengan project dan filter.
Forbidden
Server menolak tindakan tersebut. Periksa akun, project, dan izin yang dibutuhkan.
NotFound
Objek yang diminta berdasarkan nama tidak ditemukan. Periksa jenis, ejaan, dan project.
Daftar kosong dan permintaan yang ditolak memberi informasi yang berbeda.
Contoh untuk project kosong dengan izin baca yang sesuai.

oc get deployments -n "$LAB"
oc get deployment saldo-demo -n "$LAB"

Perintah pertama meminta daftar. Perintah kedua meminta satu nama sehingga NotFound wajar sebelum objek dibuat. Bila muncul Forbidden, periksa oc whoami dan gunakan oc auth can-i sesuai tindakan. Jangan sengaja mencoba akses ke project lain.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 17

`````text
Praktik · Membuat objek
Deployment Tanpa Replika
Pod
Deployment
Pastikan project aktif sudah benar dan nama saldo-demo masih tersedia. Gunakan image dasar Red Hat.
OpenShift Web Terminal
IMG=registry.access.redhat.com/ubi9/ubi-minimal:latest
oc create deployment saldo-demo --image="$IMG" --replicas=0
oc get deployment saldo-demo
Opsi --replicas=0 menyimpan konfigurasi Deployment tanpa menjalankan Pod.
Periksa ulang nama project dan pastikan nama saldo-demo belum dipakai. Jalankan hanya di project yang telah diverifikasi.

IMAGE=registry.access.redhat.com/ubi9/ubi-minimal:latest
oc create deployment saldo-demo --image="$IMAGE" --replicas=0 -n "$LAB"

Harapkan deployment.apps/saldo-demo created. Catat siapa yang berhasil membuatnya untuk langkah pembersihan. Bila muncul AlreadyExists, jangan menghapus atau menimpa objek tersebut. Bila kebijakan registry membatasi image, gunakan referensi image dasar yang disetujui instruktur. Tidak ada Pod yang perlu menarik image pada target nol. Pembuatan objek ini belum menguji image.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 18

`````text
Praktik · Membaca status
Status READY 0/0
Pod
Deployment
Jalankan oc get deployment saldo-demo. Bandingkan kedua angka pada kolom READY.
NAME          READY
saldo-demo     0/0
Siap dibanding target
Angka kiri menunjukkan jumlah replika siap. Angka kanan menunjukkan jumlah yang diminta.
Tampilkan hasil lengkap, lalu pisahkan nilai target dari spesifikasi objek.

oc get deployment saldo-demo -n "$LAB"
oc get deployment saldo-demo -n "$LAB" -o jsonpath='{.spec.replicas}'
echo

Nilai target harus 0. Bandingkan dengan contoh hipotetis 0/1. Keduanya memiliki nol replika siap, tetapi pada contoh kedua ada satu replika yang masih dibutuhkan. Jangan menambah replika dalam praktik ini.

Kubernetes   /   Deployments
https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
`````

## Slide 19

`````text
Praktik · Verifikasi
Perbandingan Web Console dan CLI
Pod
Deployment
Deployments
Buka saldo-demo. Pada tab YAML, cari spec.replicas. Nilai 0 sesuai dengan angka kanan di kolom READY.
Daftar Pod
Kosongkan filter dan bandingkan dengan hasil oc get pods. Periksa apakah ada Pod milik saldo-demo.
Pastikan project di konsol sama dengan hasil oc project -q. Lalu buka kembali kedua daftar di Workloads.
Gunakan tab YAML hanya untuk membaca. Tunjukkan jalur spec.replicas di tingkat Deployment. Kembali ke terminal dan periksa daftar tanpa filter.

oc get deployments -n "$LAB"
oc get pods -n "$LAB"

Bila hasil berbeda, periksa URL API, akun, project, jenis resource, dan filter. Muat ulang tampilan untuk mengurangi selisih waktu pengamatan. Kesimpulan terbatas pada objek dan jumlah replika. Belum ada layanan HTTP yang diuji.

Kubernetes   /   Deployments
https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
`````

## Slide 20

`````text
Lab kelompok · 35 menit
Filter Nama Deployment
oc
OpenShift
Laporan
Rekan Anda membuka halaman Deployments dan tidak menemukan saldo-demo. Ia ingin membuatnya lagi.
Uji di konsol
Di halaman Deployments, cari saldo-lama pada filter nama. Biarkan filter tetap aktif saat Anda membuka terminal.
Tugas kelompok
Cari saldo-demo di terminal. Tentukan apakah Deployment terhapus, salah project, atau hanya tersembunyi oleh filter.
Jangan buat ulang saldo-demo sebelum mengetahui penyebabnya.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Hasil pencarian kosong karena filter berada di halaman Deployments. oc get deployment saldo-demo memeriksa objek langsung berdasarkan nama. Dengan target nol, tidak adanya Pod sesuai konfigurasi.
`````

## Slide 21

`````text
Lab kelompok · Pengujian
Pencarian Deployment melalui CLI
oc
OpenShift
Cocokkan project di terminal dengan project di Web Console. Jalankan ketiga perintah berikut.
OpenShift Web Terminal
oc project -q
oc get deployment saldo-demo
oc get pods -l app=saldo-demo
Hapus filter nama di Web Console. Bandingkan daftar Deployment dan Pod sebelum dan sesudah perubahan.
Hasil pencarian kosong karena filter berada di halaman Deployments. oc get deployment saldo-demo memeriksa objek langsung berdasarkan nama. Dengan target nol, tidak adanya Pod sesuai konfigurasi.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi3.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 22

`````text
Lab kelompok · Analisis
Filter dan Status Replika
oc
OpenShift
Gunakan satu hasil dari terminal dan satu dari Web Console untuk menjelaskan apa yang dialami rekan Anda.
Halaman Deployments
Cocokkan nama dan project pada hasil oc get deployment dengan daftar di konsol setelah filter dihapus.
Halaman Pods
Buka YAML saldo-demo dan cari spec.replicas. Jelaskan hubungan angka itu dengan kolom READY dan jumlah Pod.
Hasil pencarian kosong karena filter berada di halaman Deployments. oc get deployment saldo-demo memeriksa objek langsung berdasarkan nama. Dengan target nol, tidak adanya Pod sesuai konfigurasi.
`````

## Slide 23

`````text
Pemeriksaan mandiri
Self-Check & Verification
oc
OpenShift
Jalankan checker saat saldo-demo masih ada di project latihan. Biarkan targetnya nol.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi3.sh

Lulus. saldo-demo ada, target 0, dan tidak ada Pod. Skor otomatis 80/80.
Simpan hasil ini.
Jika target sudah nol tetapi masih ada Pod, periksa label dan pemilik Pod sebelum mengambil tindakan.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi3.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Hasil pencarian kosong karena filter berada di halaman Deployments. oc get deployment saldo-demo memeriksa objek langsung berdasarkan nama. Dengan target nol, tidak adanya Pod sesuai konfigurasi.
`````

## Slide 24

`````text
Latihan kelas
Kriteria Penilaian Praktik
oc
OpenShift
Tahap
Poin
Kriteria
Target
40
Deployment saldo-demo menetapkan nol replika.
Status aktual
40
Controller sudah membaca target. Tidak ada Pod berlabel app=saldo-demo.
Diskusi tim
20
Jelaskan efek filter pada daftar (10) dan arti READY 0/0 (10).
Simpan hasil CLI dan tampilan konsol setelah filter dihapus.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Hasil pencarian kosong karena filter berada di halaman Deployments. oc get deployment saldo-demo memeriksa objek langsung berdasarkan nama. Dengan target nol, tidak adanya Pod sesuai konfigurasi.
`````

## Slide 25

`````text
Setelah praktik
Pembersihan Deployment Latihan
oc
OpenShift
Cocokkan nama project dan Deployment dengan catatan awal. Hapus hanya saldo-demo yang Anda buat.
Di terminal
oc delete deployment saldo-demo

oc get deployments
Di Web Console
Kosongkan filter pencarian. Pastikan saldo-demo sudah hilang dan Deployment lain tetap ada.
Hanya operator pembuat objek yang menjalankan langkah berikut. Cocokkan project aktif, isi LAB dan nama yang tampil dengan catatan awal.

oc project -q
echo "$LAB"
oc get deployment saldo-demo -n "$LAB"

Jika semuanya sesuai dan objek memang dibuat oleh Anda, jalankan perintah berikut.

oc delete deployment saldo-demo -n "$LAB"
oc get deployments -n "$LAB"
oc get pods -n "$LAB"

Pastikan daftar kembali seperti semula. Jangan menghapus project. Tutup terminal jika sudah selesai.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````
