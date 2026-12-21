# Panduan lab sesi 8: Persistent Storage & Database Integration


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi8.sh`. Simpan sebagai `~/cek-sesi8.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Oracle
Storage
Tujuan sesi
Anda akan membandingkan isi dua direktori setelah Pod diganti dan menyiapkan alamat koneksi ke Oracle.
Fokus latihan
Perbandingan emptyDir dan persistent volume setelah penggantian Pod
Sebelum mulai
Siapkan project yang memiliki kuota PVC 1 GiB. Periksa apakah StorageClass gp3 tersedia.
Pemeriksaan awal
Pastikan nama saldo-file dan saldo-uji belum dipakai untuk PVC dan Pod lain.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi8.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Instruktur menyiapkan satu project per kelompok, image UBI 9 dengan bash dan timeout yang diizinkan cluster, serta storage yang bisa ditulis oleh UID dari OpenShift. Siapkan juga Service oracle dengan backend Oracle latihan, port TCP 1521 dan service name FREEPDB1. Siapkan oracle-secret untuk akun lab LABAPP sesuai bagian konfigurasi. Gunakan Bash pada terminal dengan oc yang sudah login.

oc project -q
oc auth can-i create pvc
oc auth can-i create pods
oc auth can-i create pods --subresource=exec
oc auth can-i delete pods
oc auth can-i create configmaps
oc get sc gp3
oc get svc oracle
oc get pod saldo-uji
oc get pvc saldo-file
oc get cm oracle-config

Periksa nama project dan izin. Bila akses ke StorageClass dibatasi, minta instruktur memastikan nama kelas dan mode binding. Tiga objek terakhir harus belum ada. Jika sudah ada, pindah ke project latihan kosong yang telah disiapkan. Jangan menimpa objek yang tidak dikenal.

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/

`````

## Slide 4

`````text
Panduan praktik
Urutan Pemeriksaan Lab
Oracle
Storage
Pod pertama
Setelah UID ditulis ke kedua file dan sebelum Pod dihapus, jalankan
bash ~/cek-sesi8.sh awal
Pod pengganti
Setelah Pod baru siap, biarkan isi kedua direktori apa adanya. Jalankan
bash ~/cek-sesi8.sh akhir
URL JDBC
Setelah oracle-config dibuat, jalankan
bash ~/cek-sesi8.sh jdbc
Catat UID Pod pertama dan nama PV. Simpan hasil awal sebelum menghapus Pod.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi8.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Kapan checker dijalankan?
Pod pertama
Setelah UID ditulis ke kedua file dan sebelum Pod dihapus, jalankan
bash ~/cek-sesi8.sh awal
Pod pengganti
Setelah Pod baru siap, biarkan isi kedua direktori apa adanya. Jalankan
bash ~/cek-sesi8.sh akhir
URL JDBC
Setelah oracle-config dibuat, jalankan
bash ~/cek-sesi8.sh jdbc
Catat UID Pod pertama dan nama PV. Simpan hasil awal sebelum menghapus Pod.
`````

## Slide 7

`````text
Penyimpanan sementara
Restart Container dan Penggantian Pod
Volume
Pod
Container dibuat ulang
Lapisan tulis container baru dimulai dari image. File di volume emptyDir tetap ada selama Pod yang sama masih berjalan.
Pod diganti
Pod baru mendapat UID baru dan emptyDir yang kosong, meskipun nama Pod serta lokasi direktori sama.
Keduanya terlihat mirip di layar. Periksa UID Pod untuk membedakan apa yang sebenarnya berubah.
Sebutkan syaratnya. Folder harus benar-benar memakai volume emptyDir. Sebuah direktori bernama /tmp saja belum membuktikan jenis penyimpanannya. Tunjukkan cara membandingkan UID setelah Pod uji dibuat.

oc get pod saldo-uji -o jsonpath='{.metadata.uid}{"\n"}'

Restart count bisa berubah tanpa penggantian Pod. Gunakan UID sebagai bukti penggantian.

Kubernetes   /   Volumes
https://kubernetes.io/docs/concepts/storage/volumes/
`````

## Slide 9

`````text
Penyediaan dinamis
Alur Pemasangan Volume
Volume
Pod
StorageClass menentukan bagaimana cluster menyediakan volume untuk sebuah permintaan.
1   PVC
saldo-file meminta 1 GiB.
2   StorageClass
gp3 menentukan penyedia volume.
3   PV
Cluster mengikat volume ke PVC.
4   Mount
Container mengaksesnya lewat /data.
Pada mode WaitForFirstConsumer, cluster menunggu Pod pemakai sebelum menyediakan volume.
Baca alur ini sebagai hubungan antarobjek. Waktu penyediaan PV bergantung pada kelas storage. Nama gp3 khusus untuk lingkungan ini.

oc get sc gp3 -o custom-columns=KELAS:.metadata.name,MODE:.volumeBindingMode,KEBIJAKAN:.reclaimPolicy

Immediate memungkinkan penyediaan segera setelah PVC dibuat. WaitForFirstConsumer mempertimbangkan lokasi Pod yang akan memakai volume. Jika perlu, tunjukkan https://kubernetes.io/docs/concepts/storage/storage-classes/

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/
`````

## Slide 11

`````text
Praktik penyimpanan
Spesifikasi PVC saldo-file
emptyDir
PVC
PVC saldo-file meminta storage sebesar 1 GiB. ReadWriteOnce mengizinkan akses baca tulis dari satu node.
YAML     /     PersistentVolumeClaim saldo-file
spec:
  storageClassName: gp3
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 1Gi
Beberapa Pod pada node yang sama dapat memakai volume ReadWriteOnce secara bersamaan.
Buat PVC satu kali. Gunakan nama kelas yang telah dikonfirmasi instruktur.

oc create -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: saldo-file
spec:
  storageClassName: gp3
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 1Gi
YAML
oc get pvc saldo-file
oc describe pvc saldo-file

Jika muncul AlreadyExists, periksa project sebelum melanjutkan. Jangan menghapus claim untuk mengatasi konflik nama.

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/
`````

## Slide 13

`````text
Praktik penyimpanan
Volume Mount pada Pod
emptyDir
PVC
Gunakan Pod saldo-uji untuk membandingkan dua direktori. Keduanya menerima teks yang sama.
Direktori /kerja
Volume sementara memakai emptyDir. Kubernetes menyiapkan direktori kosong untuk setiap Pod baru.
Direktori /data
Volume bernama arsip merujuk ke PVC saldo-file. Gunakan nama arsip di bagian volumes dan volumeMounts.
Simpan fungsi berikut dalam terminal Bash yang sama agar spesifikasi kedua Pod identik. Image dapat diganti dengan salinan internal yang disetujui. Label Pod uji harus berbeda dari selector Service saldo-api.

buat_pod_saldo() {
oc create -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: saldo-uji
  labels:
    app: saldo-uji
spec:
  automountServiceAccountToken: false
  restartPolicy: Never
  securityContext:
    runAsNonRoot: true
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: uji
      image: registry.access.redhat.com/ubi9/ubi:latest
      command: ["/bin/bash", "-c", "exec sleep 7200"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: ["ALL"]
      resources:
        requests: {cpu: 10m, memory: 32Mi}
        limits: {cpu: 100m, memory: 128Mi}
      volumeMounts:
        - {name: sementara, mountPath: /kerja}
        - {name: arsip, mountPath: /data}
  volumes:
    - name: sementara
      emptyDir: {}
    - name: arsip
      persistentVolumeClaim:
        claimName: saldo-file
YAML
}
buat_pod_saldo
oc wait --for=condition=Ready pod/saldo-uji --timeout=180s
oc get pvc saldo-file
oc describe pod saldo-uji

Tunggu Ready dan Bound. Periksa Mounts, Volumes dan Events bila Pod belum siap. Fungsi ini menggunakan kebijakan OpenShift yang menetapkan UID non-root.

Kubernetes   /   Volumes
https://kubernetes.io/docs/concepts/storage/volumes/
`````

## Slide 15

`````text
Uji persistensi
Penggantian Pod saldo-uji
emptyDir
PVC
1   Hapus Pod
Pertahankan PVC saldo-file.
2   Buat ulang
Gunakan lagi fungsi buat_pod_saldo.
3   Cek UID
Pastikan UID Pod sudah berubah.
4   Baca file
Bandingkan isi /data dan /kerja.
Periksa UID dan kedua direktori, lalu jalankan tahap akhir sebelum menulis file baru.
Setelah Pod baru siap, jalankan bash ~/cek-sesi8.sh akhir. Jangan membuat ulang file penanda.

Jalankan satu per satu di terminal yang sama. Jika perintah gagal, berhenti dan periksa penyebabnya.

oc delete pod saldo-uji --wait=true
buat_pod_saldo
oc wait --for=condition=Ready pod/saldo-uji --timeout=180s
uid_baru=$(oc get pod saldo-uji -o jsonpath='{.metadata.uid}')
pv_baru=$(oc get pvc saldo-file -o jsonpath='{.spec.volumeName}')
echo "$uid_awal -> $uid_baru"
echo "$pv_awal -> $pv_baru"
oc exec saldo-uji -- cat /data/tanda
oc exec saldo-uji -- bash -c 'test ! -e /kerja/tanda && echo "File sementara hilang"'

Harapkan UID berbeda, nama PV tetap, isi /data/tanda sama dengan uid_awal dan file sementara hilang. Jika volume lambat terpasang kembali, baca Events. Jangan paksa pelepasan volume.

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/
`````

## Slide 16

`````text
Diagnosis storage
Diagnosis Akses Volume
emptyDir
PVC
PVC masih Pending
Periksa apakah Pod sudah dibuat. Baca Events pada PVC dan Pod untuk mencari penyebabnya.
FailedMount
Periksa nama claim di spesifikasi Pod dan pesan kegagalan mount dari node.
Permission denied
Periksa UID, grup dan izin direktori dari dalam container sebelum mengubah konfigurasi.
Pisahkan masalah penyediaan volume, pemasangan dan izin akses file.
Gunakan bukti dari tahap yang gagal.

oc describe pvc saldo-file
oc describe pod saldo-uji
oc exec saldo-uji -- id
oc exec saldo-uji -- ls -ld /data /kerja

Dua perintah terakhir memerlukan container berjalan. Periksa dukungan grup volume dan aturan keamanan bersama pengelola cluster bila direktori tidak bisa ditulis. Hindari chmod 777 atau menjalankan container sebagai root. Pertahankan Pod untuk uji jaringan.

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/
`````

## Slide 18

`````text
Dua nama layanan
Struktur URL JDBC Oracle
TCP
JDBC
Dalam project latihan, koneksi memakai dua nama layanan yang diproses oleh komponen berbeda.
Service OpenShift
Nama oracle diterjemahkan oleh DNS cluster. Service mengarahkan trafik TCP port 1521 ke backend.
Layanan Oracle
FREEPDB1 adalah service name yang diminta driver saat membuka sesi melalui listener Oracle.
Koneksi TCP ke port 1521 dapat berhasil meskipun nama layanan Oracle yang diminta salah.
Jawabannya bisa. Pembukaan koneksi TCP belum meminta layanan database tertentu. Tunjukkan tujuan jaringan dan backend yang tersedia.

oc get svc oracle
oc get endpointslice -l kubernetes.io/service-name=oracle

Gunakan nama pendek oracle hanya dari project yang sama. Periksa port, selector dan kesiapan endpoint bila hasilnya kosong. Rujukan DNS cluster tersedia di https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/

Oracle   /   JDBC Data Sources and URLs
https://docs.oracle.com/en/database/oracle/oracle-database/26/jjdbc/data-sources-and-URLs.html
`````

## Slide 19

`````text
Konfigurasi Spring Boot
Konfigurasi Datasource Spring Boot
TCP
JDBC
Gunakan ConfigMap oracle-config khusus untuk alamat datasource. Pertahankan saldo-config untuk pengaturan API.
Nilai URL JDBC
jdbc:oracle:thin:@//oracle:1521/FREEPDB1
Cara membacanya
Driver Oracle Thin menghubungi host oracle pada port 1521 dan meminta layanan FREEPDB1. URL ini tidak memuat kredensial.
Buat ConfigMap dengan nama key yang akan dibaca Spring Boot. Pastikan tidak ada konfigurasi terdahulu yang tertimpa.

oc create configmap oracle-config --from-literal=SPRING_DATASOURCE_URL='jdbc:oracle:thin:@//oracle:1521/FREEPDB1'
oc get cm oracle-config -o jsonpath='{.data.SPRING_DATASOURCE_URL}{"\n"}'

Cocokkan output dengan URL pada layar. Membuat ConfigMap saja belum mengubah Deployment. Tinjau https://kubernetes.io/docs/concepts/configuration/configmap/

Oracle   /   JDBC Data Sources and URLs
https://docs.oracle.com/en/database/oracle/oracle-database/26/jjdbc/data-sources-and-URLs.html
`````

## Slide 20

`````text
Kredensial latihan
Key pada Secret Oracle
TCP
JDBC
Dua key wajib
SPRING_DATASOURCE_USERNAME
SPRING_DATASOURCE_PASSWORD
Pemeriksaan terbatas
Periksa keberadaan kedua key dan pastikan nilainya terisi. Keberhasilan login tetap perlu diuji melalui aplikasi.
Instruktur menyiapkan akun latihan LABAPP dan Secret di project yang sama. Biarkan nilai password tetap tersembunyi.
Gunakan Secret yang telah disiapkan untuk project latihan. Peserta tidak perlu mendapatkan izin baca tambahan atau membuat ulang Secret. Jangan tampilkan isi Secret.

Kubernetes   /   Secrets
https://kubernetes.io/docs/concepts/configuration/secret/
`````

## Slide 21

`````text
Uji jaringan
Koneksi TCP ke Listener Oracle
TCP
JDBC
Gunakan Pod pengganti untuk memeriksa apakah koneksi TCP ke oracle pada port 1521 bisa dibuka.
TCP tersambung
Pod uji dapat menjangkau port tujuan. Login, service name dan hak akses tabel masih perlu diperiksa.
TCP gagal
Periksa resolusi DNS, endpoint Service, listener dan NetworkPolicy. Catat apakah koneksi ditolak atau melewati batas waktu.
Pastikan aturan jaringan lab mengizinkan DNS dan koneksi dari Pod uji. Gunakan image dengan Bash yang mendukung /dev/tcp dan utilitas timeout.

oc exec saldo-uji -- getent hosts oracle
oc exec saldo-uji -- timeout 5 bash -c 'exec 3<>/dev/tcp/oracle/1521 && echo "TCP tersambung"'
oc get networkpolicy

Jika utilitas tidak tersedia, gunakan image diagnostik lab yang disetujui. Timeout dapat disebabkan beberapa hal. Jangan langsung menyimpulkan ada pemblokiran. Label dan identitas saldo-api bisa berbeda dari saldo-uji sehingga pemeriksaan dari aplikasi tetap diperlukan. Lihat https://kubernetes.io/docs/concepts/services-networking/network-policies/

Oracle   /   JDBC Data Sources and URLs
https://docs.oracle.com/en/database/oracle/oracle-database/26/jjdbc/data-sources-and-URLs.html
`````

## Slide 22

`````text
Lab kelompok · 35 menit
Identifikasi Asal File
Oracle
Storage
Temuan
Nama Pod tetap saldo-uji. Di dalam /data/tanda ada UID yang berbeda dari UID Pod yang sedang berjalan.
Telusuri volume
Cari volume yang terpasang di /data. Ikuti namanya sampai Anda menemukan PVC dan PV yang digunakan.
Tugas kelompok
Jelaskan mengapa /data/tanda masih berisi UID lama sedangkan /kerja/tanda sudah hilang.
Gunakan catatan sebelum dan sesudah penggantian Pod. Jangan tulis ulang file penanda.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Nama Pod bisa dipakai kembali. UID baru dan isi file lama menunjukkan dua identitas berbeda. /data memakai PVC yang sama dan /kerja memakai emptyDir baru.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Pemeriksaan UID, Volume dan PVC
Oracle
Storage
Pada hasil describe, periksa bagian Mounts dan Volumes. Cari nama PV pada kolom VOLUME di hasil perintah berikutnya.
OpenShift Web Terminal
oc describe pod saldo-uji
oc get pvc saldo-file -o wide
oc get pod saldo-uji -o jsonpath='{.metadata.uid}'
oc exec saldo-uji -- cat /data/tanda
oc exec saldo-uji -- ls -la /kerja
Bandingkan isi file dengan UID yang Anda simpan sebelum menghapus Pod pertama.
Nama Pod bisa dipakai kembali. UID baru dan isi file lama menunjukkan dua identitas berbeda. /data memakai PVC yang sama dan /kerja memakai emptyDir baru.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi8.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Verifikasi Persistensi Data
Oracle
Storage
Susun penjelasan dari dua pasang data. Gunakan UID untuk mengenali Pod dan nama PV untuk mengenali volume.
Identitas Pod
Bandingkan UID kedua Pod yang bernama saldo-uji. Cocokkan isi file /data/tanda dengan UID Pod pertama.
Lokasi file
Telusuri mount /data ke volume arsip dan PVC saldo-file. Bandingkan dengan mount /kerja yang menggunakan emptyDir.
Nama Pod bisa dipakai kembali. UID baru dan isi file lama menunjukkan dua identitas berbeda. /data memakai PVC yang sama dan /kerja memakai emptyDir baru.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
Oracle
Storage
Setelah menyimpan hasil awal dan akhir, periksa SPRING_DATASOURCE_URL di ConfigMap oracle-config.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi8.sh jdbc

Lulus. Kedua file berisi UID Pod pertama. Skor tahap ini 20/80.
Lulus. Pod berganti, penanda di PV tetap, file sementara hilang. Skor otomatis 60/80.
Lulus. URL JDBC di oracle-config sesuai. Skor otomatis 80/80.
Pemeriksaan ini hanya membaca URL JDBC. Koneksi dan query Oracle diuji di sesi 9.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi8.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Nama Pod bisa dipakai kembali. UID baru dan isi file lama menunjukkan dua identitas berbeda. /data memakai PVC yang sama dan /kerja memakai emptyDir baru.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
Oracle
Storage
Tahap
Poin
Kriteria
File awal
20
Kedua file penanda berisi UID Pod pertama. PVC saldo-file sudah terhubung ke PV.
Pod dan JDBC
60
Pod baru membaca penanda lama dari PV yang sama (40). URL JDBC sesuai dengan service Oracle (20).
Diskusi tim
20
Buktikan Pod berganti lewat UID (10) dan telusuri /data sampai ke PVC (10).
Simpan UID awal dan akhir, nama PV serta isi kedua direktori.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Nama Pod bisa dipakai kembali. UID baru dan isi file lama menunjukkan dua identitas berbeda. /data memakai PVC yang sama dan /kerja memakai emptyDir baru.
`````

## Slide 27

`````text
Setelah praktik
Resource untuk Sesi 9
Oracle
Storage
Pastikan Anda sudah menyimpan hasil pemeriksaan dan mengonfirmasi resource yang akan digunakan kembali.
Pod latihan
Hapus Pod yang Anda buat dengan oc delete pod saldo-uji setelah pengujian selesai.
Data dan konfigurasi
Pertahankan saldo-file dan oracle-config. Biarkan instruktur mengatur penghapusan PVC setelah data selesai digunakan.
Apa yang masih diperlukan di sesi 9?
Pastikan Anda sudah menyimpan hasil pemeriksaan dan mengonfirmasi resource yang akan digunakan kembali.
Pod latihan
Hapus Pod yang Anda buat dengan oc delete pod saldo-uji setelah pengujian selesai.
Data dan konfigurasi
Pertahankan saldo-file dan oracle-config. Biarkan instruktur mengatur penghapusan PVC setelah data selesai digunakan.
`````

## Slide 30

`````text
Rangkuman
Rangkuman Sesi 8
Oracle
Storage
01
UID membedakan dua Pod dengan nama yang sama.
02
emptyDir tersedia selama Pod yang memilikinya masih ada.
03
Pod pengganti dapat memakai PVC yang sama untuk membaca file lama.
04
URL JDBC memuat host, port dan service name. Login memerlukan kredensial.
Bersihkan hanya objek sementara milik kelompok. Pastikan project aktif benar, volume hanya berisi penanda latihan dan tidak dipakai workload lain.

oc project -q
oc delete pod saldo-uji --wait=true

Sesudah demonstrasi, jika PVC memang boleh dibuang, jalankan perintah berikut. Kebijakan Delete dapat menghapus storage beserta seluruh datanya. Pada Retain, koordinasikan penanganan PV dengan pengelola.

oc delete pvc saldo-file

Sisakan oracle-config, oracle-secret dan Service oracle untuk sesi selanjutnya.

Kubernetes   /   Persistent Volumes
https://kubernetes.io/docs/concepts/storage/persistent-volumes/
`````
