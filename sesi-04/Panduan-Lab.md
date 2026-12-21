# Panduan lab sesi 4: Deploying Spring Boot Application


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi4.sh`. Simpan sebagai `~/cek-sesi4.sh`. Web Terminal tidak perlu Python.

## Siapkan direktori build dari Git

Jika memakai paket instruktur dan ~/saldo-lab sudah lengkap, lewati langkah salin ini. Jika memakai Git, jalankan dari folder openshift-lab-student hasil clone:

~~~bash
if [[ -e "$HOME/saldo-lab" || -L "$HOME/saldo-lab" ]]; then
  printf '%s\n' 'Folder ~/saldo-lab sudah ada; periksa isinya, jangan ditimpa.'
elif [[ -f sesi-04/saldo-lab/pom.xml && -f sesi-04/saldo-lab/Dockerfile && -d sesi-04/saldo-lab/src ]]; then
  mkdir "$HOME/saldo-lab" &&
    cp -R sesi-04/saldo-lab/pom.xml sesi-04/saldo-lab/Dockerfile sesi-04/saldo-lab/src "$HOME/saldo-lab/"
else
  printf '%s\n' 'Buka folder openshift-lab-student hasil clone, lalu ulangi langkah ini.'
fi
~~~

Sebelum menjalankan build, masuk ke ~/saldo-lab dan periksa bahwa pom.xml, Dockerfile, dan src/ tersedia. Gunakan direktori ini juga untuk build ulang di Sesi 5. Deploy.yaml tidak perlu disalin untuk binary build.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
OpenShift
Spring Boot
Tujuan sesi
Anda akan melakukan build aplikasi Spring Boot, menjalankannya di OpenShift, lalu menguji API melalui Route dan log aplikasi.
Fokus latihan
Build image dan deployment API cek saldo di OpenShift
Sebelum mulai
Buka Web Terminal di project latihan. Siapkan ~/saldo-lab dari paket instruktur atau ikuti langkah Git di panduan lab.
Pemeriksaan awal
Periksa nama project dengan oc project -q. Pastikan nama saldo-api belum dipakai.
Unduh checker dan panduan lab
Siapkan direktori saldo-lab sebelum kelas atau susun bersama peserta dari contoh pom.xml, SaldoApp.java dan Dockerfile di catatan sesi ini. Gunakan file latihan sesi 4. Paket demo CI/CD sesi 14 memakai endpoint berbeda.

Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi4.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Sebelum kelas, coba alur pada Sandbox yang akan dipakai. Pastikan project mendukung build Docker, registry internal, Route dengan sertifikat tepercaya, akses Docker Hub dan Maven Central, serta kuota untuk build dan aplikasi. Bila dibatasi, gunakan project pelatihan dengan fasilitas yang sama.
Jalankan di Bash, satu perintah setiap kali.
oc whoami
oc project
oc version
curl --version
oc get quota,limitrange
for r in buildconfigs imagestreams imagestreamtags deployments services routes; do echo "$r"; oc auth can-i create "$r"; done
oc get bc,is,deploy,svc,route
Periksa izin unggah juga dengan oc auth can-i create buildconfigs.build.openshift.io --subresource=instantiatebinary bila tersedia. Pastikan nama saldo dan saldo-api belum dipakai. Jangan menimpa resource milik kelompok lain.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc

`````

## Slide 7

`````text
Dockerfile
Multi-stage Build
Dockerfile
JAR
Dockerfile memakai dua tahap agar image aplikasi cukup berisi Java Runtime dan JAR beserta komponen dasar sistem.
Tahap build
Maven dan JDK 17 mengompilasi kode. Perintah mvn package menghasilkan target/saldo.jar.
Tahap runtime
Salin JAR ke /app.jar. Perintah java -jar /app.jar menjalankan aplikasi dengan pengguna non-root.
Masih di direktori saldo-lab, jalankan blok berikut.
cat > Dockerfile <<'EOF'
FROM docker.io/library/maven:3.9-eclipse-temurin-17 AS builder
WORKDIR /build
COPY pom.xml .
COPY src ./src
RUN mvn -B package

FROM docker.io/library/eclipse-temurin:17-jre
COPY --from=builder /build/target/saldo.jar /app.jar
USER 1001
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app.jar"]
EOF
pwd
find . -type f
Pastikan hanya ada tiga berkas tadi. OpenShift dapat menetapkan UID lain sesuai kebijakan project. JAR harus dapat dibaca UID tersebut. EXPOSE mendokumentasikan port, sedangkan proses Java yang membuka port. Periksa ketersediaan image sebelum kelas di https://hub.docker.com/_/maven dan https://hub.docker.com/_/eclipse-temurin .

Red Hat   /   Creating build inputs
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/builds_using_buildconfig/creating-build-inputs
`````

## Slide 10

`````text
Praktik di Web Terminal
Binary Build dengan BuildConfig
Deployment
BuildConfig
Dari direktori saldo-lab, buat BuildConfig satu kali. Kirim isi direktori ke cluster untuk memulai build.
OpenShift Web Terminal
oc new-build --binary --strategy=docker --name=saldo
oc start-build saldo --from-dir=. --follow --wait
oc get builds
Periksa status Complete sebelum menggunakan image hasil build.
Jalankan dari direktori yang sudah diperiksa.
cd "$HOME/saldo-lab"
oc new-build --binary --strategy=docker --name=saldo
oc get bc saldo -o jsonpath='{.spec.output.to.name}'; echo
oc start-build saldo --from-dir=. --follow --wait
Hasil yang diharapkan dari pemeriksaan output adalah saldo:latest. Titik menunjuk ke direktori aktif. Binary merujuk pada cara pengiriman berkas, sehingga kita dapat mengunggah kode sumber. Jika build perlu diulang, jalankan kembali start-build dengan direktori lengkap. BuildConfig cukup dibuat sekali.

Red Hat   /   Creating build inputs
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/builds_using_buildconfig/creating-build-inputs
`````

## Slide 11

`````text
Status build
Status Build dan ImageStream
Deployment
BuildConfig
Objek
Perintah
Yang diperiksa
BuildConfig
oc get bc saldo
Strategi Docker
Build
oc get builds
Build terbaru Complete
Tag image
oc get istag saldo:latest
Tag tersedia di project
Lanjutkan jika build yang baru selesai berstatus Complete dan tag hasilnya tersedia.
Catat nama build yang baru dijalankan. Contoh untuk build pertama di project bersih.
oc get builds --sort-by=.metadata.creationTimestamp
oc logs build/saldo-1
oc describe build/saldo-1
Ganti saldo-1 sesuai keluaran aktual. Jika status Failed, periksa kesalahan pertama yang relevan di log Maven atau penarikan base image. Pada build ulang yang gagal, latest masih dapat menunjuk ke hasil lama. Jangan memberi tag pada hasil lama secara tidak sengaja.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 12

`````text
Pemilihan image
Image Tag dan Digest
Deployment
BuildConfig
Tag 1.0 memudahkan tim menyebut versi aplikasi. Gunakan digest untuk memeriksa apakah dua tag merujuk ke image yang sama.
Buat tag 1.0
oc tag saldo:latest saldo:1.0
Periksa digest
Bandingkan nilai image.metadata.name pada kedua tag. Keduanya harus menunjuk ke digest yang sama.
Jalankan sekali setelah memastikan tidak ada build lain yang mengganti latest.
oc tag saldo:latest saldo:1.0
oc get istag saldo:latest saldo:1.0 -o custom-columns=TAG:.metadata.name,DIGEST:.image.metadata.name
IMAGE=$(oc get istag saldo:1.0 -o jsonpath='{.image.dockerImageReference}')
echo "$IMAGE"
Tunggu sampai kedua digest sama. Pastikan IMAGE memuat alamat registry internal, project, dan saldo@sha256 diikuti digest. Jika kosong atau belum sesuai, hentikan dan periksa oc describe is saldo. Tag bisa dipindahkan. Kita akan menggunakan referensi lengkap dengan digest.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 13

`````text
Manifest Deployment
Port Aplikasi dan Readiness Probe
Deployment
BuildConfig
Satu replika menjalankan image yang baru dipilih. Dua pengaturan mengacu ke port yang sama.
Pengaturan
Nama port
Nomor
Path
Container
http
8080
—
Readiness
http
8080
/health
Probe mengirim HTTP langsung ke Pod. Service dan Route belum perlu dibuat.
Gunakan shell yang masih menyimpan IMAGE. Blok ini memasukkan nilai variabel ke manifest. Simpan manifest di luar direktori build.
cat > "$HOME/saldo-deploy.yaml" <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: saldo-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: saldo-api
  template:
    metadata:
      labels:
        app: saldo-api
    spec:
      containers:
      - name: saldo-api
        image: "$IMAGE"
        ports:
        - name: http
          containerPort: 8080
        readinessProbe:
          httpGet:
            port: http
            path: /health
          periodSeconds: 5
          timeoutSeconds: 2
        resources:
          requests:
            cpu: 100m
            memory: 256Mi
          limits:
            cpu: 500m
            memory: 512Mi
EOF
cat "$HOME/saldo-deploy.yaml"
Periksa image, label Pod dan selector. Sesuaikan sumber daya dengan kuota latihan jika perlu. Probe HTTP menerima kode 200 sampai 399 dan tidak membaca isi respons.

Kubernetes   /   Readiness and Startup Probes
https://kubernetes.io/docs/concepts/workloads/pods/probes/
`````

## Slide 14

`````text
Praktik rollout
Rollout Deployment saldo-api
Deployment
BuildConfig
1   Terapkan
Kirim manifest dengan oc apply.
2   Tarik image
Node mengambil image jika diperlukan.
3   Uji Pod
Kubelet memanggil GET /health.
4   Verifikasi
Pastikan satu replika tersedia.
Gunakan oc rollout status deployment/saldo-api untuk mengikuti prosesnya.
Jalankan perintah secara berurutan.
oc apply -f "$HOME/saldo-deploy.yaml"
oc rollout status deployment/saldo-api --timeout=180s
oc get deployment saldo-api
oc get pods -l app=saldo-api
oc get deploy saldo-api -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
Harapkan pesan successfully rolled out, READY 1/1, AVAILABLE 1 dan referensi image yang sama dengan IMAGE. Batas 180 detik hanya menghentikan penantian CLI. Cluster masih dapat melanjutkan rollout.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 15

`````text
Diagnosis awal
Diagnosis Rollout
Deployment
BuildConfig
Pending
Periksa event penjadwalan dan ketersediaan CPU atau memori.
ImagePullBackOff
Cocokkan alamat image dan periksa izin untuk menariknya dari registry.
Running, READY 0/1
Periksa apakah aplikasi sudah berjalan dan probe mencapai /health di port 8080.
Baca event untuk menemukan penyebab sebelum menjalankan build ulang.
Bandingkan keluaran perintah berikut.
oc describe deployment saldo-api
oc describe pod -l app=saldo-api
oc get events --sort-by=.metadata.creationTimestamp
oc logs deployment/saldo-api --tail=50
Jika container sempat restart, jalankan oc logs deployment/saldo-api --previous --tail=50. Log aplikasi belum tersedia bila penarikan image gagal. Kegagalan readiness saja tidak me-restart container. Perbaiki masalah dan ulangi pemeriksaan rollout sebelum lanjut.

Kubernetes   /   Readiness and Startup Probes
https://kubernetes.io/docs/concepts/workloads/pods/probes/
`````

## Slide 17

`````text
Akses API
Service dan Edge Route
HTTPS
Route
Service memilih Pod berlabel app=saldo-api. Edge Route menggunakan TLS antara browser dan router.
OpenShift Web Terminal
oc expose deployment saldo-api --port=8080 --target-port=http
oc create route edge saldo-api --service=saldo-api
oc get route saldo-api
Jika selector tidak sesuai dengan label Pod, Service tidak memiliki endpoint untuk meneruskan traffic.
Jalankan kedua perintah pada layar satu kali. Service ini hanya memiliki satu port.
oc expose deployment saldo-api --port=8080 --target-port=http
oc create route edge saldo-api --service=saldo-api
oc describe svc saldo-api
oc get endpointslice -l kubernetes.io/service-name=saldo-api
oc describe route saldo-api
Periksa selector, alamat backend dan status penerimaan Route oleh router. Jika selector salah, Service tidak menemukan Pod meskipun Pod siap. TLS edge melindungi koneksi klien ke router. Pada latihan ini router meneruskan HTTP ke backend. Route dapat diakses publik, jadi hanya gunakan data fiktif.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 18

`````text
Uji HTTPS
Health Check melalui HTTPS
HTTPS
Route
Salin nama host dari oc get route saldo-api ke variabel HOST. Gunakan nama host tanpa awalan https://.
Perintah
curl -i https://$HOST/health
Contoh hasil
HTTP 200
UP-blue-false
Isi variabel sebelum menjalankan curl.
HOST=$(oc get route saldo-api -o jsonpath='{.spec.host}')
echo "$HOST"
curl -i --max-time 10 "https://$HOST/health"
echo
Pastikan nama host terisi dan respons berisi UP-blue-false. Versi HTTP serta header bisa berbeda. false sesuai dengan TESTKEY yang belum diisi. Jika DNS belum siap, periksa kembali Route dan tunggu propagasi. Jika sertifikat ditolak, periksa nama host dan CA, jangan menonaktifkan verifikasi TLS.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 19

`````text
Uji fungsi
Access Log Aplikasi
HTTPS
Route
Kirim permintaan
curl -i https://$HOST/saldo

Hasil yang diharapkan adalah HTTP 200 dengan isi 150000.
Baca log aplikasi
oc logs deployment/saldo-api --tail=30

Cari baris GET /saldo setelah permintaan.
Setiap permintaan ke /saldo menghasilkan satu baris log. Bandingkan waktu Anda mengirim permintaan dengan waktu di log.
Gunakan terminal yang sama.
curl -i --max-time 10 "https://$HOST/saldo"
echo
oc logs deployment/saldo-api --since=2m --timestamps
Cocokkan waktu permintaan dengan baris GET /saldo. Kode latihan hanya mencatat nama endpoint. Tidak ada log per permintaan /health agar probe tidak memenuhi log. Nilai tetap 150000 membuktikan handler contoh bekerja. Dalam sistem nyata, korelasi permintaan serentak memerlukan identitas permintaan yang aman.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 20

`````text
Diagnosis HTTP
Diagnosis Akses Route
HTTPS
Route
Bandingkan dua permintaan ke host yang sama. Aplikasi contoh hanya melayani /health dan /saldo.
HTTP 404 pada /
Alamat dasar tidak memiliki handler. Periksa path sebelum mengubah image atau me-restart Pod.
HTTP 503 pada /health
Jika router mengembalikan 503, periksa Service tujuan, port dan ketersediaan endpoint yang siap.
Demonstrasikan perbedaan path tanpa mengubah workload.
curl -sS -o /dev/null -w '%{http_code}\n' "https://$HOST/"
curl -sS -o /dev/null -w '%{http_code}\n' "https://$HOST/health"
Harapkan 404 lalu 200. Untuk kasus 503, tentukan dahulu sumber respons. Gunakan oc describe route saldo-api, oc describe svc saldo-api dan oc get pods -l app=saldo-api --show-labels. Kode HTTP saja tidak cukup untuk menetapkan penyebab.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
`````

## Slide 21

`````text
Lab kelompok · 35 menit
HTTP 404 pada Root Path
OpenShift
Spring Boot
Laporan
Setelah rollout, rekan Anda membuka alamat Route di browser. Ia mendapat HTTP 404 dan meminta tim melakukan build ulang.
Prediksi
Tentukan apa yang seharusnya terjadi saat pengguna membuka alamat dasar, /health, dan /saldo.
Pengujian
Bandingkan ketiga respons dari host yang sama. Gunakan log untuk memastikan permintaan cek saldo sampai ke aplikasi.
Putuskan apakah tim perlu mengubah URL, memperbaiki Route, atau melakukan build ulang.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Contoh yang diharapkan adalah 404 di / dan 200 pada /health serta /saldo. Aplikasi tidak menyediakan handler di /. Perbaiki tautan yang dipakai rekan. Jangan menyimpulkan penyebab hanya dari satu kode HTTP. Jika hasil berbeda, periksa host, Pod, selector, dan log.
`````

## Slide 22

`````text
Lab kelompok · Pengujian
Pengujian Endpoint API
OpenShift
Spring Boot
Jalankan perintah berikut di Web Terminal. Catat kode HTTP setiap permintaan dan isi respons untuk kedua endpoint API.
OpenShift Web Terminal
HOST=$(oc get route saldo-api -o jsonpath='{.spec.host}')
curl -i "https://$HOST/"
curl -i "https://$HOST/health"
curl -i "https://$HOST/saldo"
oc logs deploy/saldo-api --since=2m --timestamps
Cari entri GET /saldo pada log aplikasi. Cocokkan waktunya dengan waktu pengujian.
Contoh yang diharapkan adalah 404 di / dan 200 pada /health serta /saldo. Aplikasi tidak menyediakan handler di /. Perbaiki tautan yang dipakai rekan. Jangan menyimpulkan penyebab hanya dari satu kode HTTP. Jika hasil berbeda, periksa host, Pod, selector, dan log.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi4.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 23

`````text
Lab kelompok · Analisis
HTTP Status dan Log Aplikasi
OpenShift
Spring Boot
Host yang sama menghasilkan 404 untuk / dan 200 untuk /health serta /saldo. Identifikasi komponen yang merespons.
Alamat dasar
Aplikasi latihan hanya menyediakan dua endpoint. Jelaskan mengapa membuka alamat dasar bisa menghasilkan 404 meskipun API aktif.
Transaksi cek saldo
Cocokkan angka 150000 dengan catatan GET /saldo. Jelaskan apa yang dibuktikan oleh respons dan apa yang dibuktikan oleh log.
Contoh yang diharapkan adalah 404 di / dan 200 pada /health serta /saldo. Aplikasi tidak menyediakan handler di /. Perbaiki tautan yang dipakai rekan. Jangan menyimpulkan penyebab hanya dari satu kode HTTP. Jika hasil berbeda, periksa host, Pod, selector, dan log.
`````

## Slide 24

`````text
Pemeriksaan mandiri
Self-Check & Verification
OpenShift
Spring Boot
Jalankan checker sebelum memasang konfigurasi sesi 5. Pastikan tag 1.0 dan latest masih menunjuk ke image yang sama.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi4.sh

Lulus. Build, Deployment, Route, dan API sesuai sesi 4. Skor otomatis 80/80.
Jika /health menampilkan UP-blue-false, TESTKEY memang belum dipasang pada tahap ini.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi4.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Contoh yang diharapkan adalah 404 di / dan 200 pada /health serta /saldo. Aplikasi tidak menyediakan handler di /. Perbaiki tautan yang dipakai rekan. Jangan menyimpulkan penyebab hanya dari satu kode HTTP. Jika hasil berbeda, periksa host, Pod, selector, dan log.
`````

## Slide 25

`````text
Latihan kelas
Kriteria Penilaian Praktik
OpenShift
Spring Boot
Tahap
Poin
Kriteria
Image
40
Build terakhir selesai. Digest 1.0 dan latest sama, dan Deployment memakai digest itu.
Akses API
40
Rollout selesai. Service dan Route aktif. API memberi UP-blue-false dan saldo 150000.
Diskusi tim
20
Jelaskan penyebab 404 pada alamat dasar (10) dan cocokkan permintaan dengan log (10).
Simpan URL yang diuji, kode HTTP, dan potongan log GET /saldo.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Contoh yang diharapkan adalah 404 di / dan 200 pada /health serta /saldo. Aplikasi tidak menyediakan handler di /. Perbaiki tautan yang dipakai rekan. Jangan menyimpulkan penyebab hanya dari satu kode HTTP. Jika hasil berbeda, periksa host, Pod, selector, dan log.
`````

## Slide 26

`````text
Setelah praktik
Konfigurasi untuk Sesi 5
OpenShift
Spring Boot
Gunakan kembali saldo-api pada sesi 5. Simpan source code, Dockerfile, dan manifest di lokasi yang bisa Anda buka kembali.
Jika kelas berlanjut
Pertahankan BuildConfig, ImageStream, Deployment, Service, dan Route latihan. Catat digest image 1.0.
Jika lab berakhir
Setelah instruktur memastikan aplikasi tidak dipakai lagi, hapus hanya resource latihan milik Anda. Periksa ulang daftar resource.
Siapkan aplikasi untuk sesi berikutnya
Gunakan kembali saldo-api pada sesi 5. Simpan source code, Dockerfile, dan manifest di lokasi yang bisa Anda buka kembali.
Jika kelas berlanjut
Pertahankan BuildConfig, ImageStream, Deployment, Service, dan Route latihan. Catat digest image 1.0.
Jika lab berakhir
Setelah instruktur memastikan aplikasi tidak dipakai lagi, hapus hanya resource latihan milik Anda. Periksa ulang daftar resource.
`````

## Slide 31

`````text
praktik kelas
praktik kelas
Hacktiv8
Hacktiv8 Indonesia
Referensi
Spring
Developing Your First Application
Red Hat
Creating build inputs
Red Hat
OpenShift CLI (oc)
Kubernetes
Readiness and Startup Probes
Arahkan peserta ke panduan Spring untuk struktur JAR, dokumentasi Red Hat untuk binary build dan CLI, serta panduan Kubernetes untuk perilaku probe.
Lewati pembersihan jika project akan digunakan lagi. Untuk praktik mandiri yang sudah selesai, pastikan project benar dan semua objek berikut hanya milik latihan ini.
oc project
oc delete route/saldo-api svc/saldo-api deployment/saldo-api
oc delete bc/saldo is/saldo
oc get bc,is,deploy,svc,route
Jika berkas tidak lagi diperlukan, hapus hanya berkas latihan yang dibuat sendiri.
rm -i "$HOME/saldo-deploy.yaml" "$HOME/saldo-lab/pom.xml" "$HOME/saldo-lab/Dockerfile" "$HOME/saldo-lab/src/main/java/lab/SaldoApp.java"
Jangan menghapus project bersama.

Red Hat   /   OpenShift CLI (oc)
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc

https://docs.spring.io/spring-boot/3.5/tutorial/first-application/index.html
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/builds_using_buildconfig/creating-build-inputs
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html/cli_tools/openshift-cli-oc
https://kubernetes.io/docs/concepts/workloads/pods/probes/
`````
