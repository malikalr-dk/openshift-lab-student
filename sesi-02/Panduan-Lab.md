# Panduan lab sesi 2: Kubernetes Fundamentals & Core Resources


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi2.sh`. Simpan sebagai `~/cek-sesi2.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
oc
Kubernetes
Tujuan sesi
Setelah sesi ini, Anda bisa membaca manifest Deployment, memeriksa status Pod, dan menjelaskan cara Service mengarahkan permintaan ke Pod.
Fokus latihan
Dua replika aplikasi dan penggantian satu Pod oleh ReplicaSet
Sebelum mulai
Masuk ke OpenShift Sandbox. Pastikan Anda bisa membuka project latihan dan Web Terminal.
Target latihan
Gunakan project pribadi. Nama sesi2-demo harus tersedia sebelum membuat Deployment baru.
Buka Developer Sandbox
Panduan aktivasi akun
Unduh checker dan panduan lab
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi2.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan token.
`````

## Slide 16

`````text
Bagian 03
Manifest YAML dan Desired State
Manifest mendeskripsikan konfigurasi yang diinginkan. Status resource menunjukkan kondisi yang sedang berjalan
Tampilkan konfigurasi yang sama dengan contoh cek saldo. Jelaskan bahwa tim mendeskripsikan hasil yang diinginkan dan Kubernetes mengatur langkah untuk mencapainya.
`````

## Slide 17

`````text
Manifest YAML
Struktur Manifest Deployment
Kubernetes
YAML
apiVersion dan kind
Kedua field ini menentukan versi API dan jenis resource yang dibuat.
metadata.name
Nama Deployment di project ini adalah saldo-api.
spec.replicas
Kubernetes mempertahankan dua replika sesuai target.
Cuplikan manifest Deployment
apiVersion: apps/v1
kind: Deployment
metadata:
  name: saldo-api
spec:
  replicas: 2
Bagian selector dan template ada di slide 19.
Cuplikan ini hanya untuk dibaca. Manifest Deployment lengkap juga memerlukan selector dan template beserta spesifikasi container.
`````

## Slide 20

`````text
Manifest Service
Service Port dan Target Port
Kubernetes
YAML
selector
Service mencari Pod dengan label app: saldo-api di namespace yang sama.
port dan targetPort
Aplikasi lain mengakses saldo-api di port 80. Service meneruskan koneksi ke port 8080 pada Pod yang siap.
Hasil koneksi
Service meneruskan permintaan ke endpoint Pod yang siap menerima koneksi.
Contoh YAML Service
apiVersion: v1
kind: Service
metadata:
  name: saldo-api
spec:
  selector:
    app: saldo-api
  ports:
    - port: 80
      targetPort: 8080
Contoh ini menggunakan port 80 pada Service dan 8080 pada Pod.
Jika aplikasi di dalam Pod mendengarkan pada port 8080, targetPort harus mengarah ke port tersebut. Service dan Deployment dapat mempunyai nama yang sama karena jenis resource berbeda.
`````

## Slide 21

`````text
Status workload
Status Replika Deployment
Kubernetes
YAML
Satu Pod sudah melayani permintaan cek saldo. Aplikasi di Pod pengganti masih dalam proses startup.
oc get deployment saldo-api
NAME
READY
UP-TO-DATE
AVAILABLE
AGE
saldo-api
1/2
2
1
12m
READY 1/2 berarti satu dari dua replika sudah siap. Lihat daftar Pod untuk mencari tahu Pod mana yang belum siap.
Ini contoh output, bukan hasil dari akun peserta. Perintah oc get meminta ringkasan resource melalui CLI OpenShift. Angka kiri pada READY adalah replika yang siap dan angka kanan adalah target.
UP-TO-DATE menunjukkan jumlah replika dengan template terkini. AVAILABLE menunjukkan replika yang sudah siap selama durasi minimum yang ditentukan. Keduanya bisa berbeda.
`````

## Slide 22

`````text
Bagian 04
Praktik di Web Terminal
Gunakan Deployment sesi2-demo untuk mengamati perubahan jumlah Pod. Latihan ini menggunakan container yang menjalankan sleep
Bedakan contoh saldo-api di materi dengan sesi2-demo yang dibuat dalam praktik ini. Deployment latihan menjalankan sleep sehingga peserta bisa mengamati Pod tanpa perlu menyiapkan aplikasi.
`````

## Slide 23

`````text
Praktik CLI  ·  01
Project Aktif di Web Terminal
oc
Kubernetes
Klik ikon >_ di konsol OpenShift untuk membuka Web Terminal. Gunakan perintah oc untuk melihat project yang aktif.
Web Terminal
oc project -q
Cocokkan hasilnya dengan nama project Sandbox Anda. Jika berbeda, periksa kembali pilihan project sebelum membuat Deployment.
Jika terminal meminta project saat pertama dibuka, pilih project milik peserta. Pastikan terminal sudah siap dan perintah pertama menampilkan project yang benar. Jangan gunakan project sistem.
Jelaskan pola oc get diikuti jenis resource dan nama bila ingin memeriksa satu objek. No resources found bisa berarti project masih kosong. Jika Forbidden muncul, periksa project dan akses bersama instruktur.
`````

## Slide 24

`````text
Praktik CLI  ·  02
Deployment dengan Dua Replika
oc
Kubernetes
Kedua Pod menjalankan sleep selama satu jam. Selama itu, Anda bisa mengamati cara Kubernetes mengelola Pod.
Web Terminal
IMG=registry.access.redhat.com/ubi9/ubi-minimal:latest
oc create deployment sesi2-demo --image=$IMG --replicas=2 -- sleep 3600
oc get deployment sesi2-demo
Perhatikan kolom READY. Jika masih 0/2 atau 1/2, tunggu beberapa saat lalu jalankan kembali perintah terakhir.
Jika sesi2-demo sudah ada, pastikan itu milik peserta dan sesuai dengan latihan sebelum melanjutkan. Jika milik pihak lain, jangan ubah atau hapus. Jalankan dua baris di terminal yang sama. Setelah sleep berakhir, container dapat dimulai ulang. Nama image dalam contoh dapat disesuaikan dengan image latihan yang tersedia.
`````

## Slide 25

`````text
Praktik CLI  ·  03
Konfigurasi dan Status Deployment
oc
Kubernetes
metadata.name
Nama Deployment ini adalah sesi2-demo.
spec.replicas
Deployment meminta dua replika.
status.readyReplicas
Jumlah replika yang sudah siap. Jika belum ada, bagian ini bisa belum muncul di YAML.
oc get deployment sesi2-demo -o yaml
Jalankan oc get deployment sesi2-demo tanpa opsi YAML. Cocokkan kedua angka dengan kolom READY. Jika semua Pod sudah siap, hasil 2/2 sudah sesuai target.
`````

## Slide 26

`````text
Praktik CLI  ·  04
Status Pod dan Container
oc
Kubernetes
oc get pods -l app=sesi2-demo
Opsi -l membatasi hasil ke Pod dengan label app=sesi2-demo. Pada contoh ini, Pod kedua masih dibuat.
NAME
READY
STATUS
RESTARTS
sesi2-demo-758df8b9bc-4tkpj
1/1
Running
0
sesi2-demo-758df8b9bc-m5jqx
0/1
ContainerCreating
0
Pada Pod, READY 1/1 berarti satu container sudah siap. Pada Deployment, READY 1/2 berarti satu dari dua replika sudah siap.
Ini contoh output. Nama dan status Pod dapat berbeda di tiap project. Bila kedua Pod sudah siap, lanjutkan ke pemeriksaan Events. Jangan hapus Pod sebelum checker menyimpan hasil awal.
`````

## Slide 27

`````text
Praktik CLI  ·  05
Pod Conditions dan Events
oc
Kubernetes
Pemilihan Pod
Pilih satu Pod dari kolom NAME. Jika ada Pod yang belum siap, gunakan nama Pod tersebut untuk mengganti NAMA_POD.
Conditions
Cari baris Ready. Nilai True berarti Pod siap. Jika nilainya False, lihat bagian Events.
Events
Cari pesan Pulling dan Pulled. Keduanya menunjukkan kapan node mulai dan selesai mengambil image.
Web Terminal
oc describe pod NAMA_POD
Gunakan nama Pod dari hasil oc get pods.
Gunakan nama dari terminal peserta, bukan nama ilustrasi. Baca urutan waktu, alasan dan pesan event. Pulling saja belum menunjukkan kegagalan. Events bisa kosong jika sudah kedaluwarsa.
`````

## Slide 28

`````text
Lab kelompok · ±35 menit
Penggantian Pod oleh ReplicaSet
oc
Kubernetes
Kondisi awal
Gunakan Deployment sesi2-demo. Pastikan dua Pod berstatus Ready dan catat kedua namanya.
Persiapan checker
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi2.sh di Web Terminal.
Sebelum menghapus Pod
bash ~/cek-sesi2.sh awal
Simpan hasil 40/80 sebelum melanjutkan.
Unduh checker dan panduan lab
Bagi peran dalam tim. Satu peserta mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan perubahan. Gunakan Deployment dari praktik sebelumnya. Jangan membuat Deployment kedua. Anggarkan sekitar 35 menit termasuk diskusi dan verifikasi. Ambil checker dari folder sesi di repositori peserta.
Jalankan oc get deployment sesi2-demo. Tunggu READY 2/2. Tunjukkan baris Pod awal dan skor 40/80 dari tahap awal. Jangan lanjutkan jika checker belum berhasil.
`````

## Slide 29

`````text
Lab kelompok · Pengamatan
Perubahan Identitas Pod
oc
Kubernetes
Pilih salah satu nama dari baris Pod awal. Ganti NAMA_POD dengan nama lengkap Pod tersebut. Hapus hanya Pod itu.
Web Terminal
oc delete pod NAMA_POD
oc get pods -l app=sesi2-demo
oc describe pod NAMA_BARU
Ganti NAMA_BARU dengan nama Pod pengganti. Tunggu sampai kedua Pod siap dan catat satu event dari Pod baru.
Gunakan project dan terminal yang sama. Jangan menghapus ReplicaSet atau Deployment. Perintah oc delete pod dapat menunggu hingga penghapusan selesai. Jika Pod pengganti sudah Ready saat daftar muncul, bandingkan nama dan UID-nya dengan hasil awal. Jangan mengulang penghapusan. Bila Events kosong, segera cek oc get events dan cari nama Pod baru.
`````

## Slide 30

`````text
Lab kelompok · Verifikasi
Self-Check & Verification
oc
Kubernetes
Jalankan pemeriksaan kedua dari terminal yang sama. Bandingkan nama Pod lama dan Pod baru dengan catatan tim.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi2.sh akhir

Lulus. Satu Pod berganti, Deployment tetap sama. Skor otomatis 80/80.
ReplicaSet sesi2-demo-84db95dc8f
Pod lama sesi2-demo-84db95dc8f-n7z4v
Pod baru sesi2-demo-84db95dc8f-x4v2b
Simpan hasil ini.
Satu UID berubah, satu UID bertahan, dan dua replika kembali siap pada ReplicaSet yang sama.
Contoh simulasi ini mengikuti keluaran cek-sesi2.sh. Nama Pod tiap tim akan berbeda. Tahap akhir membandingkan UID Pod serta UID ReplicaSet dan Deployment. Pastikan generasi Deployment tidak berubah. Skor 80/80 mencakup kedua tahap, tidak perlu ditambah lagi dengan skor awal. Jika Pod lama masih Terminating, tunggu dan ulangi akhir. Jangan jalankan awal lagi kecuali ingin memulai latihan dari awal.
`````

## Slide 31

`````text
Lab kelompok · Penilaian
Kriteria Penilaian Praktik
oc
Kubernetes
Tahap
Poin
Kriteria
Sebelum
40
Checker mencatat dua Pod Ready yang dikelola oleh satu ReplicaSet.
Sesudah
40
Satu Pod berganti. Kedua Pod Ready dan ReplicaSet yang mengelolanya tetap sama.
Diskusi tim
20
Jelaskan peran ReplicaSet (10 poin) dan arti satu event pada Pod pengganti (10 poin).
Simpan hasil kedua pemeriksaan dan satu event dari Pod pengganti.
Skor otomatis maksimal 80 poin. Berikan 10 poin jika tim bisa menjelaskan bahwa ReplicaSet menjaga dua replika sesuai target Deployment. Berikan 10 poin lagi jika tim mengaitkan event yang benar dengan proses pembuatan Pod baru. Bila keterbatasan akses menghalangi pengujian, tandai bagian itu belum terverifikasi dan jadwalkan uji ulang.
`````

## Slide 32

`````text
Lab kelompok · Setelah praktik
Pembersihan Resource Latihan
oc
Kubernetes
Pastikan Anda masih berada di project yang sama. Setelah mencatat hasil lab, hapus Deployment sesi2-demo yang Anda buat.
Web Terminal
oc project -q
oc delete deployment sesi2-demo
oc get deploy,rs,pods -l app=sesi2-demo
Tunggu sampai Deployment, ReplicaSet, dan Pod latihan tidak muncul lagi di daftar.
Jika memakai Deployment milik instruktur, berhenti setelah memeriksa status. Instruktur yang membersihkan resource tersebut. Sebelum menghapus, konfirmasi project aktif dan kepemilikan resource.
Penghapusan Deployment juga memicu penghapusan ReplicaSet dan Pod miliknya. Pod dapat terlihat sebentar dalam status Terminating. Ulangi pengecekan sampai hasilnya kosong.
`````
