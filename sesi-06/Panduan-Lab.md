# Panduan lab sesi 6: OpenShift Networking, Service & Route


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi6.sh`. Simpan sebagai `~/cek-sesi6.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Route
Service
Tujuan sesi
Anda akan membuat Service dan Route, lalu menguji API dari dalam cluster dan dari browser.
Fokus latihan
Akses API melalui DNS internal dan HTTPS dari luar cluster
Sebelum mulai
Periksa Pod saldo-api. Pastikan /health mengembalikan UP-green-true.
Pemeriksaan awal
Gunakan Web Terminal untuk perintah oc. Siapkan browser untuk menguji URL HTTPS.
Unduh checker dan panduan lab
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi6.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Gunakan project Sandbox masing-masing dan Web Terminal. Gunakan aplikasi fiktif yang melayani HTTP pada 0.0.0.0:8080 dan GET /health. Route Sandbox dapat diakses publik. Gunakan data fiktif dan periksa sertifikat HTTPS. Pastikan izin membaca Pod, Deployment dan EndpointSlice, menjalankan pods/exec serta membuat dan menghapus Service dan Route.

oc project
oc rollout status deployment/saldo-api --timeout=90s
oc get pods -o wide
oc get svc/saldo-uji route/saldo-uji --ignore-not-found

Nama saldo-uji harus kosong untuk kedua jenis resource. Jika sudah terpakai, pilih project latihan lain yang siap. Bila klien-lab belum ada, instruktur dapat memakai image lab yang mendukung UID acak, sleep dan curl. Jalankan langkah berikut hanya jika klien-lab belum ada. Gunakan image yang telah disetujui untuk latihan.

IMAGE_KLIEN=registry.access.redhat.com/ubi9/ubi:latest

oc run klien-lab --image="$IMAGE_KLIEN" --restart=Never --command -- sleep 7200
oc wait --for=condition=Ready pod/klien-lab --timeout=90s
oc exec klien-lab -- curl --version

Catat siapa yang membuat Pod ini agar hanya pemilik yang membersihkannya.

Kubernetes   /   Service
https://kubernetes.io/docs/concepts/services-networking/service/

`````

## Slide 6

`````text
Service discovery
Service Discovery
ClusterIP
DNS
Dalam satu project
Pod klien-lab cukup memakai nama saldo-uji. DNS mencari Service itu di namespace Pod klien.
Dari project lain
Jika Service ada di project lab-a, gunakan saldo-uji.lab-a. Kebijakan jaringan tetap menentukan apakah koneksi diizinkan.
DNS cluster menerjemahkan nama Service bertipe ClusterIP menjadi alamat IP virtual yang bisa digunakan klien.
Project OpenShift berkaitan dengan namespace Kubernetes. Gunakan lab-a hanya sebagai contoh nama namespace. Pada Pod dengan konfigurasi DNS cluster standar, nama lengkap mengikuti pola service.namespace.svc.domain-cluster.

Untuk menunjukkan pencarian DNS sebelum saldo-uji dibuat, gunakan Service lama bila tersedia.
oc get svc saldo-api
oc exec klien-lab -- curl -sS -o /dev/null -w '%{remote_ip}\n' --noproxy '*' --max-time 5 http://saldo-api:8080/health

Pada lab tanpa proxy perantara, bandingkan IP yang dilaporkan dengan ClusterIP Service lama.

Kubernetes   /   DNS for Services and Pods
https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
`````

## Slide 7

`````text
Pemilihan Pod
Selector dan Label Pod
ClusterIP
DNS
Service saldo-uji akan memakai selector app=saldo-api. Kubernetes mencocokkannya dengan label Pod di project yang sama.
Label yang cocok
Pod dengan app=saldo-api menjadi kandidat. Nama Deployment saja tidak menentukan kecocokan.
Kesiapan endpoint
EndpointSlice mencatat IP, port, dan kondisi endpoint. Cari alamat Pod dengan ready bernilai true.
Lihat selector Deployment dan label dari Pod aktif.
oc get deploy saldo-api -o jsonpath='{.spec.selector.matchLabels}'
oc get pods -l app=saldo-api --show-labels

Dalam lab, hanya Pod API yang memiliki label tersebut. Jika ada Pod lain yang cocok, perbaiki penyiapan lab sebelum membuat Service. Gunakan konfigurasi bawaan publishNotReadyAddresses yang bernilai false. Endpoint yang tercatat belum tentu siap menerima koneksi.

Kubernetes   /   EndpointSlices
https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
`````

## Slide 10

`````text
Praktik Service
Konfigurasi Service saldo-uji
Endpoint
Selector
Buat Service dari Deployment yang sudah ada. Perintah oc expose menggunakan selector Deployment tersebut.
OpenShift Web Terminal
oc expose deploy/saldo-api --name=saldo-uji --port=8080 --target-port=8080
oc describe svc saldo-uji
Periksa ClusterIP, selector app=saldo-api dan port TCP 8080.
Pastikan project masih benar dan nama uji belum terpakai. Jalankan perintah berikut sekali.
oc expose deploy/saldo-api --name=saldo-uji --port=8080 --target-port=8080
oc describe svc saldo-uji

Catat bahwa kelompok membuat Service ini hanya jika perintah berhasil. Jika muncul AlreadyExists, jangan hapus atau ambil alih objek tersebut. Periksa kembali project dan pemilik objek. Minta kelas mencari baris Selector, Port, TargetPort dan Endpoints.

Kubernetes   /   Service
https://kubernetes.io/docs/concepts/services-networking/service/
`````

## Slide 11

`````text
Pemetaan port
Port Service dan Port Container
Endpoint
Selector
Komponen
Konfigurasi lab
Peran
Service
port = 8080
Port tujuan klien internal
Service
targetPort = 8080
Port tujuan pada Pod
Aplikasi
HTTP di 0.0.0.0:8080
Proses menerima koneksi
Jika hanya port Service berubah ke 80, klien memakai 80 dan aplikasi tetap memakai 8080.
Tampilkan nilai port dalam urutan port lalu targetPort.
oc get svc saldo-uji -o jsonpath='{.spec.ports[0].port}{" -> "}{.spec.ports[0].targetPort}{"\n"}'


Kubernetes   /   Service
https://kubernetes.io/docs/concepts/services-networking/service/
`````

## Slide 12

`````text
Praktik EndpointSlice
IP Endpoint dan IP Pod
Endpoint
Selector
Sebelum membuka Route, periksa apakah Service sudah memiliki tujuan yang siap menerima koneksi.
IP Pod
oc get pods -l app=saldo-api -o wide

Contoh IP Pod yang siap adalah 10.128.2.31.
Tujuan Service
Cari 10.128.2.31 di EndpointSlice milik saldo-uji. Periksa port 8080 dan kondisi ready pada alamat itu.
Jalankan kedua perintah ini di project latihan.
oc get pods -l app=saldo-api -o wide
oc get endpointslices.discovery.k8s.io -l kubernetes.io/service-name=saldo-uji -o yaml

Cocokkan endpoints[].addresses dan conditions.ready dalam entri yang sama, lalu periksa ports[].port pada slice itu. Baca semua slice bila jumlahnya lebih dari satu. Jika belum muncul, tunggu sinkronisasi dan ulangi. Bila tetap kosong, bandingkan selector Service dengan label Pod. Bila ready bernilai false, lihat oc describe pod pada Pod terkait.

Kubernetes   /   EndpointSlices
https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
`````

## Slide 13

`````text
Praktik HTTP
Pengujian HTTP dari Pod Klien
Endpoint
Selector
Jalankan curl di dalam klien-lab. Dua contoh berikut memakai alamat dan port yang sama.
Host
Port
Path
Contoh hasil
saldo-uji
8080
/health
HTTP 200
saldo-uji
8080
/healt
HTTP 404
HTTP 404 menunjukkan ada respons HTTP. Periksa path dan aplikasi yang menjawab.
Gunakan permintaan pertama sebagai hasil pembanding. Permintaan kedua sengaja memakai path yang salah.
oc exec klien-lab -- curl --noproxy '*' -sS -i --max-time 5 http://saldo-uji:8080/health
oc exec klien-lab -- curl --noproxy '*' -sS -i --max-time 5 http://saldo-uji:8080/healt

Contoh respons pertama adalah HTTP 200 dengan UP-green-true setelah konfigurasi sesi sebelumnya. Sesuaikan dengan konfigurasi aktual. Respons untuk path salah bergantung pada aplikasi. Jika permintaan pertama gagal, periksa nama, endpoint, port dan akses internal sebelum membuat Route.

Kubernetes   /   DNS for Services and Pods
https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
`````

## Slide 17

`````text
Praktik Route
Konfigurasi Edge Route
TLS
Route
Gunakan sertifikat bawaan router lab dan biarkan OpenShift membuat nama host untuk saldo-uji.
OpenShift Web Terminal
oc create route edge saldo-uji --service=saldo-uji --port=8080
oc get route saldo-uji
Browser menghubungi router pada port 443. Router meneruskan permintaan ke backend pada port 8080.
Jalankan hanya pada router latihan yang disetujui.
oc create route edge saldo-uji --service=saldo-uji --port=8080
oc get route saldo-uji

Catat keberhasilan pembuatan untuk tahap pembersihan. Pada router standar lab, 443 menerima HTTPS dari klien. Port 8080 adalah port endpoint. Tanpa pembatasan path, Route ini dapat meneruskan permintaan ke semua path aplikasi. Gunakan hanya /health dalam uji eksternal.

Red Hat   /   OpenShift 4.19 Routes
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ingress_and_load_balancing/routes
`````

## Slide 18

`````text
Status Route
Status Admitted pada Route
TLS
Route
Baca kondisi Admitted pada router yang melayani jaringan latihan. Contoh berikut menunjukkan dua kemungkinan.
Admitted = True
Router menerima aturan untuk host tersebut. Lanjutkan dengan uji HTTPS dari laptop.
Admitted = False
Baca reason dan message. Jika host sudah dipakai, periksa pemiliknya bersama instruktur.
Periksa nama router, host, dan kondisi pada setiap entri.
oc get route saldo-uji -o jsonpath='{range .status.ingress[*]}{.routerName}{" "}{.host}{" "}{.conditions}{"\n"}{end}'

Bila belum ada status, tunggu beberapa detik dan ulangi. Status kosong belum membuktikan penolakan. Pastikan host berasal dari router lab yang benar. Detail skema ada di https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/network_apis/route-route-openshift-io-v1

Red Hat   /   OpenShift 4.19 Routes
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ingress_and_load_balancing/routes
`````

## Slide 19

`````text
Praktik HTTPS
Pengujian HTTPS dari Browser
TLS
Route
Permintaan HTTPS
curl -sS -i --max-time 10 "https://$HOST/health"
Contoh respons
HTTP 200 dengan isi UP-green-true. Bandingkan status dan isi dengan hasil dari Pod klien-lab.
Buka https://HOST/health di browser. Ganti HOST dengan host Route. Untuk melihat status HTTP, gunakan curl di terminal.
Di Bash pada laptop, ambil host dari Route yang sudah diterima.
HOST=$(oc get route saldo-uji -o jsonpath='{.spec.host}')
printf '%s\n' "$HOST"

Pastikan HOST terisi dan cocok dengan domain router lab sebelum melanjutkan.
curl -sS -i --max-time 10 "https://$HOST/health"

Jika CA lab belum dipercaya, gunakan berkas CA dari instruktur dengan opsi --cacert /lokasi/ca-lab.pem. Jangan lewati verifikasi TLS. Hasil dapat berupa UP-blue-true bila COLOR masih blue. Keberhasilan /health hanya menunjukkan kondisi endpoint tersebut pada saat pengujian.

Red Hat   /   OpenShift 4.19 Routes
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ingress_and_load_balancing/routes
`````

## Slide 20

`````text
Analisis hasil
Diagnosis Koneksi HTTPS
TLS
Route
Misalkan uji internal menghasilkan HTTP 200. Bandingkan dua gejala dari laptop sebelum mengubah konfigurasi.
Could not resolve host
Laptop gagal menemukan alamat host. Cocokkan HOST dengan Route, lalu periksa DNS dan koneksi ke jaringan lab.
HTTP 503
Ada komponen HTTP yang menjawab. Periksa sumber respons, status Route, Service tujuan, port dan kesiapan endpoint.
oc describe route saldo-uji
oc describe svc saldo-uji
oc get endpointslices -l kubernetes.io/service-name=saldo-uji -o yaml

Jika semua target sesuai, periksa jalur dari router ke Pod bersama pengelola lab. Kode 503 juga bisa berasal dari aplikasi atau proxy. Hindari restart tanpa bukti.

Red Hat   /   OpenShift 4.19 Routes
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/ingress_and_load_balancing/routes
`````

## Slide 21

`````text
Lab kelompok · 35 menit
Dua Service untuk Satu Aplikasi
Route
Service
Situasi
Ada dua Service bernama saldo-api dan saldo-uji. Keduanya memberikan hasil yang sama saat Anda meminta /saldo.
Tugas kelompok
Tentukan apakah kedua Service mengirim permintaan ke Pod yang sama. Periksa selector dan alamat endpoint.
Prediksi
Jelaskan dampak berhentinya satu-satunya Pod yang siap terhadap akses melalui kedua Service.
Gunakan hasil pemeriksaan untuk menjawab. Biarkan Pod tetap berjalan.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Dua ClusterIP dapat mengarah ke Pod yang sama. Jika satu-satunya endpoint berhenti, kedua Service kehilangan tujuan sampai ada Pod siap lainnya.
`````

## Slide 22

`````text
Lab kelompok · Pengujian
Pemeriksaan Endpoint Kedua Service
Route
Service
Bandingkan ClusterIP kedua Service. Lalu cari IP Pod pada kolom ENDPOINTS dan cocokkan dengan hasil baris terakhir.
OpenShift Web Terminal
oc get svc saldo-api saldo-uji -o wide
oc get endpointslice -l kubernetes.io/service-name=saldo-api
oc get endpointslice -l kubernetes.io/service-name=saldo-uji
oc get pods -l app=saldo-api -o wide
Periksa kondisi ready pada EndpointSlice. Uji /health dan /saldo melalui kedua Route.
Dua ClusterIP dapat mengarah ke Pod yang sama. Jika satu-satunya endpoint berhenti, kedua Service kehilangan tujuan sampai ada Pod siap lainnya.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi6.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 23

`````text
Lab kelompok · Analisis
Jumlah Service dan Ketersediaan Pod
Route
Service
Misalkan satu-satunya Pod yang siap berhenti. Jelaskan apa yang terjadi sebelum Pod pengganti siap.
Alamat Service
Bandingkan ClusterIP kedua Service. Setiap alamat mewakili satu Service dan tidak menunjukkan jumlah Pod.
Tujuan permintaan
Cocokkan IP endpoint dengan label Pod. Agar permintaan tetap terlayani, perlu ada Pod lain yang siap dan sesuai selector.
Dua ClusterIP dapat mengarah ke Pod yang sama. Jika satu-satunya endpoint berhenti, kedua Service kehilangan tujuan sampai ada Pod siap lainnya.
`````

## Slide 24

`````text
Pemeriksaan mandiri
Self-Check & Verification
Route
Service
Biarkan klien-lab, Service saldo-uji dan Route saldo-uji tetap ada selama checker berjalan.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi6.sh

Lulus. Service, Route, dan akses dari klien-lab sesuai sesi 6. Skor otomatis 80/80.
Jika akses internal berhasil, periksa juga host Route, terminasi TLS dan Service tujuan.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi6.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Dua ClusterIP dapat mengarah ke Pod yang sama. Jika satu-satunya endpoint berhenti, kedua Service kehilangan tujuan sampai ada Pod siap lainnya.
`````

## Slide 25

`````text
Latihan kelas
Kriteria Penilaian Praktik
Route
Service
Tahap
Poin
Kriteria
Service
40
Deployment siap. Selector saldo-uji cocok dengan Pod saldo-api dan port tujuan 8080.
Akses API
40
Endpoint siap. Uji dari klien-lab dan melalui Route menghasilkan respons API yang sesuai.
Diskusi tim
20
Cocokkan IP endpoint dengan Pod (10) dan jelaskan dampak jika Pod itu berhenti (10).
Simpan daftar endpoint dan hasil pengujian dari kedua jalur.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Dua ClusterIP dapat mengarah ke Pod yang sama. Jika satu-satunya endpoint berhenti, kedua Service kehilangan tujuan sampai ada Pod siap lainnya.
`````

## Slide 26

`````text
Setelah praktik
Pembersihan Route dan Service Latihan
Route
Service
Periksa nama project. Hapus tiga resource ini hanya jika Anda membuatnya dalam latihan.
Di Web Terminal
oc delete route saldo-uji
oc delete svc saldo-uji
oc delete Pod klien-lab
Setelah dihapus
Buka /health melalui Route saldo-api. Pertahankan Service saldo-api dan Pod aplikasi untuk sesi berikutnya.
Hapus akses sementara
Periksa nama project. Hapus tiga resource ini hanya jika Anda membuatnya dalam latihan.
Di Web Terminal
oc delete route saldo-uji
oc delete svc saldo-uji
oc delete pod klien-lab
Setelah dihapus
Buka /health melalui Route saldo-api. Pertahankan Service saldo-api dan Pod aplikasi untuk sesi berikutnya.
`````
