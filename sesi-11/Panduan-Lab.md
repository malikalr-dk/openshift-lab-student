# Panduan lab sesi 11: OpenShift Observability & Troubleshooting


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi11.sh`. Simpan sebagai `~/cek-sesi11.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Logs
Observability
Tujuan sesi
Anda akan mencari penyebab container restart dan memeriksa apakah perbaikannya berhasil pada Pod pengganti.
Fokus latihan
Diagnosis restart container dan verifikasi pemulihan Deployment saldo-triase
Sebelum mulai
Gunakan simulator saldo-triase di project Anda. Biarkan saldo-api tetap berjalan.
Pemeriksaan awal
Siapkan Web Terminal dan periksa izin membaca Pod, event dan log. Catat UID Deployment latihan.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi11.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Gunakan satu terminal Bash untuk seluruh praktik. Pastikan hanya satu kelompok yang menjalankan skenario ini dalam project tersebut. Instruktur perlu memastikan image UBI 9 Minimal dapat ditarik, tersedia /bin/sh dan sleep, serta kuota cukup untuk satu Pod kecil.

oc whoami --show-server
NS=$(oc project -q)
echo "$NS"
oc auth can-i create deployments.apps -n "$NS"
oc auth can-i patch deployments.apps -n "$NS"
oc auth can-i delete deployments.apps -n "$NS"
oc auth can-i get pods --subresource=log -n "$NS"
oc auth can-i list events -n "$NS"
oc get deploy,rs,pods -n "$NS" -l latihan=saldo-triase
oc get deploy saldo-triase -n "$NS" --ignore-not-found

Cocokkan server dan nama project dengan penugasan. Dua perintah terakhir harus berhasil tanpa daftar objek. Jika sudah ada objek, project keliru, atau akses ditolak, hentikan pembuatan dan gunakan demonstrasi instruktur. Jangan mengganti nama objek milik peserta lain atau memperluas izin sendiri.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc

`````

## Slide 4

`````text
Panduan praktik
Urutan Pemeriksaan Lab
Logs
Observability
Saat insiden
Catat UID dengan oc get pod "$POD" -o jsonpath='{.metadata.uid}' setelah container pertama kali restart.
Sebelum perbaikan
Saat log sebelumnya memuat ERROR COLOR kosong, jalankan
bash ~/cek-sesi11.sh incident
Setelah rollout
Saat Pod pengganti siap dan log memuat OK COLOR=blue, jalankan
bash ~/cek-sesi11.sh recovery
Simpan log Pod lama sebelum mengubah COLOR. Log itu bisa hilang saat Pod diganti.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi11.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Kapan checker dijalankan?
Saat insiden
Catat UID dengan oc get pod "$POD" -o jsonpath='{.metadata.uid}' setelah container pertama kali restart.
Sebelum perbaikan
Saat log sebelumnya memuat ERROR COLOR kosong, jalankan
bash ~/cek-sesi11.sh incident
Setelah rollout
Saat Pod pengganti siap dan log memuat OK COLOR=blue, jalankan
bash ~/cek-sesi11.sh recovery
Simpan log Pod lama sebelum mengubah COLOR. Log itu bisa hilang saat Pod diganti.
`````

## Slide 6

`````text
Simulasi di Sandbox
Ketersediaan Replika
Events
Status
1   Buat Deployment
Jalankan simulasi startup di project latihan.
2   Cari Pod
Gunakan label latihan=saldo-triase.
3   Amati restart
Bandingkan READY dan RESTARTS pada dua waktu.
Simulator memeriksa konfigurasi awal tanpa mengubah saldo-api.
Jalankan setelah pemeriksaan awal. Gunakan create agar objek yang sudah ada tidak ditimpa. Simpan UID dari respons pembuatan untuk memeriksa identitas objek sebelum mengubah atau menghapusnya. Instruktur dapat menyiapkan simulator sebelum kelas dan menyimpan terminal ini untuk demonstrasi.

DID=$(oc create -n "$NS" -o jsonpath='{.metadata.uid}' -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: saldo-triase
  labels:
    latihan: saldo-triase
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      latihan: saldo-triase
  template:
    metadata:
      labels:
        latihan: saldo-triase
    spec:
      automountServiceAccountToken: false
      containers:
        - name: cek
          image: registry.access.redhat.com/ubi9/ubi-minimal:latest
          command: ["/bin/sh", "-c"]
          args:
            - |
              if [ -z "$COLOR" ]; then
                echo "ERROR COLOR kosong" >&2
                exit 1
              fi
              echo "OK COLOR=$COLOR"
              exec sleep 1800
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 100m
              memory: 64Mi
YAML
)
echo "$DID"

Jika gagal atau UID kosong, jangan jalankan tahap perubahan atau penghapusan. Gunakan image yang sudah disetujui instruktur bila registry dibatasi. Recreate dipilih agar revisi lama dihentikan sebelum penggantinya dibuat. Simulator tidak membuka port dan tidak menerima traffic.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 7

`````text
Status workload
Status Pembuatan Pod
Events
Status
Belum ada Pod
Periksa project, label, dan jumlah replika. Cari event FailedCreate pada ReplicaSet jika targetnya satu tetapi jumlah Pod masih nol.
Pod sudah ada
Baca READY, STATUS, RESTARTS, dan AGE. Catat nama Pod sebelum membuka event atau log container.
Bandingkan target Deployment, jumlah Pod yang dibuat ReplicaSet, dan jumlah container yang siap.
Jalankan perintah berikut untuk melihat hubungan ketiga objek.

oc get deploy saldo-triase -n "$NS"
oc get rs,pods -n "$NS" -l latihan=saldo-triase
oc describe deploy saldo-triase -n "$NS"
oc describe rs -n "$NS" -l latihan=saldo-triase

Jika daftar kosong, cek ulang oc project -q, lalu periksa selector di hasil describe Deployment. Tunggu sebentar dan ulangi. Jika Deployment belum membuat ReplicaSet, baca Conditions dan Events pada Deployment. Jika ReplicaSet sudah ada dengan DESIRED 1 dan CURRENT 0, baca pesan FailedCreate, misalnya penolakan karena kuota. Catat pesan yang relevan dan minta instruktur meninjau batas project. Jangan membuat Deployment kedua. Lanjutkan pemeriksaan Pod hanya bila Pod sudah ada.

Panduan pendamping https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 8

`````text
Status container
Kolom READY pada Pod
Events
Status
Pada Pod dengan satu container, angka ini berarti container belum siap. Penyebabnya masih perlu diperiksa.
STATUS
Running bisa muncul saat pemeriksaan kesiapan belum lulus. CrashLoopBackOff menunjukkan jeda sebelum percobaan restart berikutnya.
RESTARTS
Jika angkanya bertambah pada Pod yang sama, cari alasan proses terakhir berhenti. Pod pengganti punya riwayat sendiri.
oc get pods -n "$NS" -l latihan=saldo-triase -w

Setelah melihat beberapa perubahan, hentikan tampilan dengan Ctrl+C. Pada simulator, proses dapat selesai begitu cepat sehingga Running tidak terlihat. Status dapat bergantian antara Error dan CrashLoopBackOff. STATUS di CLI merangkum kondisi yang relevan dan bisa berbeda dari phase Pod. Simulator ini tidak memasang readiness probe. Contoh probe di layar menjelaskan kondisi aplikasi lain.

Kubernetes   /   Pod Lifecycle
https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
`````

## Slide 9

`````text
Bukti gangguan
Urutan Kejadian Insiden
Events
Status
Gunakan nama Pod dan rentang waktu yang sama ketika membandingkan bukti.
1   Status
Identifikasi container yang berhenti.
2   Event
Periksa tindakan kubelet.
3   Log
Baca pesan terakhir proses.
4   Metrics
Periksa tren CPU dan memori.
Ambil bukti dari Pod lama sebelum menjalankan perbaikan yang akan menggantinya.
Catat waktu UTC dengan date -u. Setelah memastikan hanya ada satu Pod simulator, simpan namanya.

POD=$(oc get pods -n "$NS" -l latihan=saldo-triase -o jsonpath='{.items[0].metadata.name}')
echo "$POD"
oc describe pod "$POD" -n "$NS"

Jika nama kosong, kembali ke ReplicaSet. Cari bagian State, Last State, Restart Count dan Events. Event dapat digabung atau kedaluwarsa. Log lokal juga bisa hilang setelah Pod diganti. Hindari menyalin seluruh keluaran describe dari workload riil karena bisa memuat nilai konfigurasi sensitif.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 11

`````text
Event Pod
Status Image Pull
Metrics
Logs
ImagePullBackOff
Baca alasan kegagalan pull. Cocokkan alamat registry, nama image, tag, dan izin akses dengan konfigurasi yang disetujui.
Container sempat mulai
Event Started menunjukkan container sempat berjalan. Jika proses berhenti, baca Last State dan log dari percobaan sebelumnya.
Cari pesan sebelum BackOff. Pesan itu membantu membedakan kegagalan saat mengunduh image dan saat menjalankan proses.
oc get events -n "$NS" --field-selector "involvedObject.kind=Pod,involvedObject.name=$POD" --sort-by=.metadata.creationTimestamp
oc describe pod "$POD" -n "$NS"

Urutan ini mengikuti waktu pembuatan objek event. Untuk event berulang, baca juga waktu terakhir dan jumlah kemunculan. Contoh manifest unknown mengarahkan pemeriksaan ke referensi image. Pesan unauthorized mengarahkan pemeriksaan ke akses registry. Jangan meminta isi pull secret. Jika gagal menarik image simulator, selesaikan masalah itu bersama instruktur sebelum melanjutkan.

Rujukan https://kubernetes.io/docs/concepts/containers/images/

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 13

`````text
Log aplikasi
Log Container Sebelum Restart
Metrics
Logs
Gunakan nama Pod yang mengalami restart. Opsi --previous mengambil log dari container cek sebelum restart terakhir di Pod tersebut.
OpenShift Web Terminal
oc logs "$POD" -c cek --previous

# Contoh pesan simulator
ERROR COLOR kosong
Simpan hasil tahap incident sebelum mengganti Pod agar log lama masih dapat diperiksa.
oc logs -n "$NS" "$POD" -c cek --timestamps --tail=20
oc logs -n "$NS" "$POD" -c cek --previous --timestamps --tail=20

Perintah singkat di layar memakai project aktif. Gunakan versi lengkap di atas agar konsisten. Jika belum ada instans sebelumnya, baca log saat ini dan ulangi setelah RESTARTS naik. Jika Pod sudah hilang, opsi ini tidak memulihkan log Pod lama. Gunakan catatan yang sudah disimpan atau sistem log terpusat bila tersedia.

Rujukan https://kubernetes.io/docs/reference/kubectl/generated/kubectl_logs/

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 14

`````text
Pemakaian resource
Pemakaian Resource dan Limit
Metrics
Logs
Contoh terpisah untuk satu container. Angka pemakaian berikut hanya ilustrasi.
Resource
Request
Limit
Pemakaian
CPU
10m
100m
25m
Memori
32Mi
64Mi
58Mi
Satu sampel tidak menunjukkan puncak pemakaian sebelum proses berhenti.
oc adm top pod "$POD" --containers -n "$NS"
oc get pod "$POD" -n "$NS" -o jsonpath='{.spec.containers[?(@.name=="cek")].resources}'

Request menjadi dasar penjadwalan. CPU 100m berarti sepersepuluh unit CPU. Mi berarti mebibyte. Pada contoh, 58Mi melebihi request namun masih di bawah limit. Saat pemakaian CPU mencapai limit, kernel dapat membatasi waktu CPU untuk container. Tekanan memori dapat memicu penghentian proses oleh kernel. Untuk OOMKilled, periksa juga kemungkinan tekanan memori pada node bersama pengelola cluster. Jangan memicu OOM sebagai percobaan.

Pod yang cepat berhenti mungkin tidak menghasilkan sampel. Bila metrics belum tersedia, ulangi setelah perbaikan. Bila akses ditolak, catat keterbatasannya.

Kubernetes   /   Resource Management for Pods
https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
`````

## Slide 16

`````text
Diagnosis sementara
Penyebab Container Berhenti
Metrics
Logs
Fakta
Proses menulis ERROR COLOR kosong lalu berakhir dengan exit code 1.
Dugaan
Simulator berhenti karena variabel COLOR belum diisi saat startup.
Cara menguji
Periksa konfigurasi COLOR pada template. Isi satu variabel itu lalu pantau Pod pengganti.
Bukti yang ada mengarahkan pemeriksaan ke konfigurasi startup.

oc get deploy saldo-triase -n "$NS" -o go-template='{{range .spec.template.spec.containers}}{{if eq .name "cek"}}{{range .env}}{{if eq .name "COLOR"}}{{.name}}{{end}}{{end}}{{end}}{{end}}'

Pada manifest latihan, env dan envFrom tidak didefinisikan. Keluaran kosong dari perintah yang berhasil berarti tidak ada entri langsung bernama COLOR. Pada aplikasi lain, periksa juga envFrom dan konfigurasi bawaan image sebelum menyimpulkan bahwa variabel hilang. Jangan menampilkan semua variabel lingkungan.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 18

`````text
Praktik di Sandbox
Perbaikan Konfigurasi COLOR
UID
Rollout
Simpan hasil incident. Cocokkan UID Deployment dengan catatan awal sebelum mengubah COLOR.
Sebelum
Container cek berhenti saat COLOR kosong. Simpan waktu, pesan terakhir, dan jumlah restart Pod lama.
Perubahan
Isi COLOR dengan blue pada template Deployment. Tunggu rollout hingga replika baru siap.
Menghapus Pod tanpa mengubah template akan membuat Pod baru dengan konfigurasi yang sama.
Jalankan di terminal semula. Pemeriksaan UID mencegah perubahan jika nama digunakan kembali oleh Deployment berbeda.

milik_latihan() {
  [ -n "$NS" ] && [ -n "$DID" ] &&
  [ "$(oc get deploy saldo-triase -n "$NS" -o jsonpath='{.metadata.uid}')" = "$DID" ]
}
if milik_latihan; then
  oc set env deployment/saldo-triase -n "$NS" COLOR=blue &&
  oc rollout status deployment/saldo-triase -n "$NS" --timeout=120s
else
  echo "Identitas objek tidak cocok. Hentikan praktik."
fi

Menghapus Pod saja menghasilkan Pod pengganti dari template yang sama. Jika rollout melewati batas waktu, periksa kembali Deployment, ReplicaSet, event dan Pod baru. Jangan mengubah saldo-api.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 19

`````text
Hasil yang diharapkan
Identitas Pod Sebelum dan Sesudah Rollout
UID
Rollout
Contoh berikut menunjukkan perubahan yang diharapkan. Jumlah restart pada Pod lama bisa berbeda.
Pod lama
READY 0/1
RESTARTS 3
ERROR COLOR kosong
Pod baru
READY 1/1
RESTARTS 0
OK COLOR=blue
Setelah rollout berhasil, pastikan hanya satu Pod simulator yang aktif.

oc get pods -n "$NS" -l latihan=saldo-triase
BARU=$(oc get pods -n "$NS" -l latihan=saldo-triase -o jsonpath='{.items[0].metadata.name}')
echo "$POD -> $BARU"
oc logs -n "$NS" "$BARU" -c cek --timestamps --tail=10

Periksa bahwa nama berubah dan pesan baru sesuai. Angka nol pada Pod baru tidak menghapus riwayat kegagalan Pod lama. Jika masih ada Pod lama yang sedang berhenti, tunggu hingga tersisa satu lalu ulangi pemilihan nama.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 20

`````text
Verifikasi
Stabilitas Jumlah Restart
UID
Rollout
Selama pengamatan
Periksa apakah READY tetap 1/1 dan RESTARTS tetap nol. Rekam CPU dan memori jika tersedia.
Batas kesimpulan
Simulator hanya menjalankan pemeriksaan awal lalu sleep. Kesiapan API saldo-api masih perlu diuji lewat /health.
Bandingkan dua pengamatan pada Pod baru yang sama dengan jeda satu menit.
date -u
oc get pod "$BARU" -n "$NS"
sleep 60
date -u
oc get pod "$BARU" -n "$NS"
oc adm top pod "$BARU" -n "$NS" --containers

Apabila Pod berubah lagi, cari penyebab pergantian dan catat namanya. Simulator menjalankan sleep selama 30 menit setelah COLOR terisi. Selesaikan pengamatan dan hapus objek latihan sebelum waktu itu habis, karena Deployment akan memulai ulang container yang selesai. Simulator tidak menyediakan /health. Untuk API sebenarnya, gunakan prosedur verifikasi Route dan endpoint dari sesi jaringan.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/cli_tools/openshift-cli-oc
`````

## Slide 22

`````text
Lab kelompok · 35 menit
Perubahan Nilai RESTARTS
Logs
Observability
Laporan
Rekan Anda melihat RESTARTS turun dari 3 ke 0 setelah rollout. Ia mengira riwayat restart Pod lama sudah dihapus.
Uji dugaan
Bandingkan UID sebelum dan sesudah rollout. Amati kembali status Pod baru setelah satu menit.
Tugas kelompok
Jelaskan perubahan nilai RESTARTS dan tunjukkan bukti terpisah bahwa perbaikan berhasil.
Gunakan angka dari project Anda. Jumlah restart awal tiap kelompok bisa berbeda.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
RESTARTS mencatat restart container dalam satu Pod. Pod pengganti memiliki UID dan hitungan sendiri. Bukti perbaikan mencakup konfigurasi, log sukses dan dua pengamatan stabil. Batasi kesimpulan pada durasi uji.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Pengamatan Pod Pengganti
Logs
Observability
Gunakan variabel BARU dari praktik. Catat UID, nilai READY dan RESTARTS. Ulangi pada Pod dengan nama yang sama.
OpenShift Web Terminal
oc get pod "$BARU" -o jsonpath='{.metadata.uid}'
oc get pod "$BARU"
oc logs "$BARU" -c cek --timestamps
sleep 60
oc get pod "$BARU"
Jika nama Pod sudah berubah, cari penyebabnya sebelum membandingkan kedua pengamatan.
RESTARTS mencatat restart container dalam satu Pod. Pod pengganti memiliki UID dan hitungan sendiri. Bukti perbaikan mencakup konfigurasi, log sukses dan dua pengamatan stabil. Batasi kesimpulan pada durasi uji.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi11.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Verifikasi Pemulihan Aplikasi
Logs
Observability
Bandingkan catatan insiden dengan dua pengamatan setelah perbaikan. Sertakan waktu setiap pengamatan.
Pod lama
Cocokkan ERROR COLOR kosong dengan exit code dan waktu restart. Opsi --previous menampilkan log dari container sebelumnya.
Pod baru
Periksa log OK COLOR=blue dan bandingkan jumlah restart pada UID yang sama selama satu menit.
RESTARTS mencatat restart container dalam satu Pod. Pod pengganti memiliki UID dan hitungan sendiri. Bukti perbaikan mencakup konfigurasi, log sukses dan dua pengamatan stabil. Batasi kesimpulan pada durasi uji.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
Logs
Observability
Jalankan recovery saat Pod pengganti sudah siap. Gunakan project dan terminal yang sama seperti saat incident.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi11.sh recovery

Lulus. Pod belum Ready, container cek restart, log ERROR COLOR kosong. Skor tahap ini 40/80.
Lulus. Pod pengganti Ready dan log OK COLOR=blue. Skor otomatis 80/80.
Jika checker tidak menemukan kondisi awal, periksa apakah hasil incident tersimpan di terminal yang sama.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi11.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
RESTARTS mencatat restart container dalam satu Pod. Pod pengganti memiliki UID dan hitungan sendiri. Bukti perbaikan mencakup konfigurasi, log sukses dan dua pengamatan stabil. Batasi kesimpulan pada durasi uji.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
Logs
Observability
Tahap
Poin
Kriteria
Insiden
40
Pod belum siap, terjadi restart dan log sebelumnya memuat ERROR COLOR kosong.
Pemulihan
40
Deployment yang sama memiliki Pod pengganti yang siap dengan log OK COLOR=blue.
Diskusi tim
20
Jelaskan perubahan RESTARTS lewat UID (10) dan tunjukkan hasil dua pengamatan (10).
Simpan UID kedua Pod, log dan status dengan waktu pengamatan.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
RESTARTS mencatat restart container dalam satu Pod. Pod pengganti memiliki UID dan hitungan sendiri. Bukti perbaikan mencakup konfigurasi, log sukses dan dua pengamatan stabil. Batasi kesimpulan pada durasi uji.
`````

## Slide 27

`````text
Setelah praktik
Pembersihan Simulator saldo-triase
Logs
Observability
Gunakan fungsi milik_latihan di terminal semula untuk mencocokkan UID Deployment dengan catatan awal.
Periksa pemilik
Jalankan milik_latihan terlebih dahulu. Jika UID berbeda, hentikan pembersihan dan periksa nama project.
Hapus simulator
if milik_latihan; then
  oc delete deploy saldo-triase
fi

Pastikan saldo-api tetap ada.
Hapus simulator saldo-triase
Gunakan fungsi milik_latihan di terminal semula untuk mencocokkan UID Deployment dengan catatan awal.
Periksa pemilik
Jalankan milik_latihan terlebih dahulu. Jika UID berbeda, hentikan pembersihan dan periksa nama project.
Hapus simulator
if milik_latihan; then
  oc delete deploy saldo-triase
fi

Pastikan saldo-api tetap ada.
`````

## Slide 31

`````text
Sesi berikutnya
Ansible Fundamentals & Playbook Automation
Logs
Observability
Lingkungan lokal
Gunakan terminal macOS, Linux atau WSL2 di Windows. Ansible akan menjalankan tugas di localhost.
Dari perintah ke playbook
Mulai dengan satu pemeriksaan ad hoc, lalu susun task dalam playbook agar pemeriksaan bisa diulang.
Di sesi 12, Anda akan memakai Ansible untuk memeriksa kapasitas disk dan respons HTTP secara berulang.
`````
