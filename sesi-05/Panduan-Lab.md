# Panduan lab sesi 5: Image Registry, ConfigMap & Secret


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi5.sh`. Simpan sebagai `~/cek-sesi5.sh`. Web Terminal tidak perlu Python.

Gunakan kembali [folder build dari Sesi 4](../sesi-04/Panduan-Lab.md#siapkan-direktori-build-dari-git). Jika belum ada, ikuti langkah salin di panduan tersebut.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Secret
ConfigMap
Registry
Tujuan sesi
Anda akan membandingkan dua versi image dan mengubah respons /health melalui ConfigMap dan Secret.
Fokus latihan
Pemeriksaan versi image dan perubahan konfigurasi API tanpa build ulang
Sebelum mulai
Gunakan saldo-api dari sesi 4. Pastikan /health mengembalikan UP-blue-false.
Pemeriksaan awal
Buka ~/saldo-lab. Jika belum ada, ikuti panduan Sesi 4. Catat digest saldo:1.0 sebelum build.
Unduh checker dan panduan lab
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi5.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Instruktur perlu menyediakan registry internal aktif, akses build, izin mengelola ConfigMap dan Secret dummy, serta izin mengubah Deployment. Gunakan satu project terpisah per kelompok. Pertahankan shell Bash yang sama sepanjang praktik.

oc whoami
oc project
oc get bc/saldo istag/saldo:1.0 deploy/saldo-api svc/saldo-api route/saldo-api
oc rollout status deploy/saldo-api --timeout=180s
HOST=$(oc get route saldo-api -o jsonpath='{.spec.host}')
cek_saldo() { curl -fsS --max-time 10 "https://$HOST/health" && echo; }
cek_saldo

Gunakan Route edge dengan sertifikat yang dipercaya terminal. Jika CA lab belum dipercaya, minta berkas CA dari instruktur dan tambahkan opsi --cacert dengan path berkas pada curl. Jika resource belum ada, siapkan ulang aplikasi sesi sebelumnya. Pastikan aplikasi membaca COLOR dan mendeteksi TESTKEY yang tidak kosong.

Red Hat   /   4.18 · Builds using BuildConfig
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/builds_using_buildconfig/index

`````

## Slide 4

`````text
Bagian 01
Image Registry dan Tag
Registry menyimpan image. Tag memberi nama pada versi tertentu, sedangkan digest mengidentifikasi isi image
Catat acuan awal di terminal. Deployment latihan berisi satu container bernama saldo-api dan menggunakan referensi image lengkap dengan digest.

image_aktif() { oc get deploy saldo-api -o jsonpath='{.spec.template.spec.containers[0].image}'; }
AWAL=$(image_aktif)
echo "$AWAL"
oc get istag saldo:1.0 -o jsonpath='{.image.dockerImageReference}{"\n"}'

Cocokkan kedua referensi hingga seluruh bagian sha256. Jika berbeda, telusuri asal Deployment sebelum melanjutkan. Latihan mengasumsikan tidak ada pemicu otomatis dari saldo:latest.

Red Hat   /   OpenShift 4.18 · Images
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/images/index

Pengantar diskusi
Jika tag latest berubah, image mana yang digunakan Pod yang sudah berjalan?
`````

## Slide 5

`````text
Build biner
Tujuan Build dan Image Registry
Digest
ImageStream
1   Source code
Kirim isi direktori build melalui oc start-build.
2   Build image
OpenShift menjalankan instruksi dalam Dockerfile.
3   Push image
Build mengirim hasil ke registry internal.
Periksa tujuan build di BuildConfig saldo sebelum menjalankan oc start-build.
Periksa konfigurasi dan isi direktori yang digunakan pada sesi sebelumnya.

oc get bc saldo -o jsonpath='{.spec.source.type}{" "}{.spec.strategy.type}{" "}{.spec.output.to.kind}{" "}{.spec.output.to.name}{"\n"}'
cd "$HOME/saldo-lab"
pwd
ls -la

Harapkan Binary Docker ImageStreamTag saldo:latest. Tinjau seluruh isi direktori, termasuk subdirektori. Gunakan hanya konteks build latihan yang memuat Dockerfile dan berkas aplikasi yang diperlukan. Jangan sertakan kredensial, konfigurasi pribadi, atau berkas lain. Jika Web Terminal berganti, pulihkan direktori latihan dahulu.

oc start-build saldo --from-dir=. --follow
oc get builds -l buildconfig=saldo

Tunggu status Complete. Periksa nama build yang dicetak oleh oc start-build. Jika gagal, hentikan praktik penandaan dan periksa log build tersebut dengan oc logs build/NAMA_BUILD.

Red Hat   /   4.18 · Builds using BuildConfig
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/builds_using_buildconfig/index
`````

## Slide 6

`````text
ImageStream
Registry dan ImageStream
Digest
ImageStream
Registry internal
Registry menyimpan isi image dalam repositori project, termasuk lapisan sistem dan aplikasi.
ImageStream saldo
OpenShift mencatat referensi image beserta riwayat tag. Tag latest menunjuk ke hasil build yang baru dikirim.
Setelah push berhasil, buka ImageStream saldo untuk melihat tag yang tersedia.
Jalankan perintah berikut untuk mengaitkan repositori dengan tag.

oc get is saldo
oc describe is saldo
oc get istag saldo:latest -o jsonpath='{.image.dockerImageReference}{"\n"}'


Red Hat   /   OpenShift 4.18 · Images
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/images/index
`````

## Slide 7

`````text
Penandaan versi
Image Tag 1.1
Digest
ImageStream
Dalam latihan ini, saldo:1.1 menandai hasil build baru. Versi 1.0 tetap melayani permintaan.
Tag saldo:1.1
oc tag saldo:latest saldo:1.1

Tag 1.1 merujuk ke image yang ditunjuk latest saat perintah dijalankan.
Digest sha256
Bandingkan digest kedua tag. Nilai yang sama menunjukkan bahwa kedua tag menunjuk ke isi image yang sama.
Pastikan tidak ada build lain yang berjalan atau menulis latest selama latihan. Periksa dahulu apakah tag tujuan ada.

oc get istag saldo:1.1

Lanjutkan hanya jika hasilnya NotFound. Jangan timpa tag yang sudah digunakan.

oc tag saldo:latest saldo:1.1
oc get istag saldo:latest saldo:1.1 -o custom-columns='TAG:.metadata.name,DIGEST:.image.metadata.name'

Tunggu sinkronisasi jika tag belum muncul. Secara default tag 1.1 tidak ikut bergerak saat latest berubah, tetapi pengguna berizin dapat menimpanya. Build ulang dari kode yang sama bisa menghasilkan digest yang sama atau berbeda. Nomor versi di sini hanya contoh.

Red Hat   /   OpenShift 4.18 · Images
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/images/index
`````

## Slide 8

`````text
Verifikasi image
Identitas Image pada Pod
Digest
ImageStream
Bandingkan hasil build dengan referensi yang dipakai aplikasi.
1   Build
Pastikan status build Complete.
2   Tag
Catat digest saldo:1.1.
3   Deployment
Cek acuan awal dari saldo:1.0.
4   Pod
Periksa image pada spesifikasi Pod.
Deployment latihan tetap mengacu ke digest awal karena tidak ada pemicu dari latest.
Bandingkan acuan Deployment dengan spesifikasi setiap Pod.

echo "$AWAL"
image_aktif && echo
oc get pods -l app=saldo-api -o custom-columns='POD:.metadata.name,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready'
cek_saldo

Cari referensi yang sama dengan AWAL dan respons UP-blue-false. Referensi pada spesifikasi menunjukkan image yang diminta. Status Ready dan respons API melengkapi pemeriksaan. Jangan simpulkan versi berubah hanya dari keberhasilan push.

Red Hat   /   OpenShift 4.18 · Images
https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/images/index
`````

## Slide 10

`````text
Konfigurasi aplikasi
Konfigurasi Aplikasi dan Kredensial
Secret
ConfigMap
COLOR di ConfigMap
Tim boleh melihat pilihan warna. Simpan COLOR dengan nilai awal blue di saldo-config.
TESTKEY di Secret
Simpan nilai uji di saldo-secret. Aplikasi latihan hanya melaporkan apakah TESTKEY terisi.
Kedua nilai dibaca sebagai variabel lingkungan ketika container saldo-api mulai berjalan.
ConfigMap cocok untuk data yang boleh diketahui pembaca konfigurasi. Secret membantu mengatur siapa yang dapat membaca data sensitif. Keduanya harus berada di project yang sama dengan Pod yang merujuknya.

oc get configmap saldo-config
oc get secret saldo-secret -o name

Pada project baru kedua objek seharusnya belum ada. Jika objek sudah ada, periksa asalnya bersama instruktur sebelum melakukan perubahan. Jangan menghapus objek milik pengguna lain.

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````

## Slide 12

`````text
Praktik konfigurasi
Pembuatan ConfigMap dan Secret
Secret
ConfigMap
Gunakan nilai fiktif untuk TESTKEY. Periksa nilai COLOR dan nama key pada Secret.
OpenShift Web Terminal
oc create configmap saldo-config --from-literal=COLOR=blue
oc create secret generic saldo-secret --from-literal=TESTKEY=dummy-lab
oc get configmap saldo-config -o jsonpath='{.data.COLOR}'
oc describe secret saldo-secret
Perintah describe menampilkan nama key dan ukuran data. Jaga agar isi Secret tidak muncul di layar.
Jalankan hanya di project latihan yang sudah diperiksa.

oc create configmap saldo-config --from-literal=COLOR=blue
oc create secret generic saldo-secret --from-literal=TESTKEY=dummy-lab
oc get configmap saldo-config -o jsonpath='{.data.COLOR}{"\n"}'
oc get secret saldo-secret -o go-template='{{range $k,$v := .data}}{{println $k}}{{end}}'

Harapkan blue dan TESTKEY. Template hanya mencetak nama key, tetapi perintah tetap memerlukan akses baca Secret. Nilai dummy boleh diketik untuk demo ini. Kredensial riil dapat terekam dalam riwayat shell dan daftar proses jika diketik sebagai argumen. Ikuti prosedur pengelolaan kredensial organisasi untuk data riil.

Kubernetes   /   Secrets
https://kubernetes.io/docs/concepts/configuration/secret/
`````

## Slide 13

`````text
Template Pod
Environment Variable pada Pod
Secret
ConfigMap
Tambahkan dua entri env pada container saldo-api melalui valueFrom.
Variabel
Sumber
Nama objek
Key
COLOR
ConfigMap
saldo-config
COLOR
TESTKEY
Secret
saldo-secret
TESTKEY
Nama variabel di aplikasi dan nama key pada objek bisa berbeda. Di sini keduanya sama.
Pastikan container bernama saldo-api dan belum memiliki kedua entri env. Gunakan satu strategic merge patch agar kedua referensi masuk dalam satu revisi.

oc patch deployment saldo-api --type=strategic --patch "$(cat <<'YAML'
spec:
  template:
    spec:
      containers:
      - name: saldo-api
        env:
        - name: COLOR
          valueFrom:
            configMapKeyRef:
              name: saldo-config
              key: COLOR
        - name: TESTKEY
          valueFrom:
            secretKeyRef:
              name: saldo-secret
              key: TESTKEY
YAML
)"


Kubernetes   /   Secrets
https://kubernetes.io/docs/concepts/configuration/secret/
`````

## Slide 14

`````text
Rollout awal
Verifikasi Konfigurasi
Secret
ConfigMap
1   Template
Deployment mendapat dua referensi.
2   Pod baru
Deployment mengganti Pod lama.
3   Container
Proses membaca COLOR dan TESTKEY.
4   API
/health merespons UP-blue-true.
Warna masih blue. Perubahan false menjadi true menunjukkan bahwa TESTKEY kini terisi.
oc rollout status deploy/saldo-api --timeout=180s
oc get pods -l app=saldo-api
cek_saldo

Tunggu kesiapan Pod dan respons UP-blue-true. Jika rollout melewati batas waktu, baca event Pod baru dengan oc describe pod NAMA_POD. Pada CreateContainerConfigError, periksa sumber dan key yang disebut dalam event. Jangan menyimpulkan sukses hanya dari respons Pod lama.

Panduan Deployment https://kubernetes.io/docs/concepts/workloads/controllers/deployment/

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````

## Slide 15

`````text
Akses ke Secret
Perlindungan Nilai Secret
Secret
ConfigMap
Di terminal
Tampilkan nama key saja. Hindari keluaran YAML, isi variabel lingkungan, dan log sensitif.
Di endpoint
Gunakan indikator true hanya untuk aplikasi latihan. Status ini tidak menguji autentikasi.
Di cluster
Batasi akses baca Secret serta izin membuat Pod yang bisa memasang Secret tersebut.
Base64 dapat dibalik. Periksa juga apakah cluster mengenkripsi Secret saat disimpan.
Jelaskan bahwa data Secret dapat dibaca oleh pihak berizin. Encoding base64 tidak memberi perlindungan kriptografis. Minta pengelola cluster memastikan kebijakan enkripsi penyimpanan dan hak akses minimum.

oc auth can-i get secret/saldo-secret
oc auth can-i create pods

Hasil yes menunjukkan izin tindakan terkait. Pengguna yang dapat membuat Pod di project berpotensi mengakses Secret secara tidak langsung. Jangan melakukan demonstrasi pengambilan isinya.

Kubernetes   /   Secrets
https://kubernetes.io/docs/concepts/configuration/secret/
`````

## Slide 16

`````text
Bagian 03
Konfigurasi Saat Rollout
Perubahan ConfigMap tidak memperbarui environment variable pada proses yang sudah berjalan. Pod baru membaca nilai terbaru
Kembali ke terminal semula. Catat nama Pod dan respons terakhir. Hindari build atau perubahan lain selama pengamatan.

oc get pods -l app=saldo-api
cek_saldo

Mulai hanya jika respons UP-blue-true. Dalam latihan ini tidak ada controller tambahan yang memulai rollout otomatis saat ConfigMap berubah.

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/

Pengantar diskusi
Mengapa aplikasi masih membaca blue setelah COLOR diubah menjadi green?
`````

## Slide 17

`````text
Eksperimen
Perubahan COLOR pada ConfigMap
env
Rollout
Perbarui satu key pada ConfigMap. Biarkan Deployment tetap seperti semula.
Nilai pada objek
Setelah perubahan disimpan, data.COLOR pada saldo-config bernilai green.
Nilai pada proses
Container yang sedang berjalan menerima COLOR=blue saat mulai. Proses itu masih memakai nilai awal.
Selama Pod lama melayani permintaan, /health masih menunjukkan warna blue.
Jalankan patch terlebih dahulu dan beri kesempatan kepada kelas untuk memprediksi respons.

oc patch configmap saldo-config --type=merge -p '{"data":{"COLOR":"green"}}'
oc get configmap saldo-config -o jsonpath='{.data.COLOR}{"\n"}'

Hasil pembacaan objek seharusnya green. Tunggu sebelum menjalankan restart agar peserta sempat mengamati perbedaan antara nilai tersimpan dan nilai yang sedang digunakan.

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````

## Slide 18

`````text
Hasil pengamatan
Environment Variable pada Pod Aktif
env
Rollout
Periksa dua sumber pada waktu yang sama, sebelum mengganti Pod.
ConfigMap
green
GET /health
UP-blue-true
cek_saldo
oc get pods -l app=saldo-api

Bandingkan nama dan jumlah restart Pod dengan catatan sebelumnya. Jika container sudah dimulai ulang, nilainya bisa berubah lebih awal. Jika Pod tetap berjalan, environment proses lama tidak ikut berubah ketika objek diperbarui.

Bedakan mekanisme ini dari volume ConfigMap biasa. File pada volume dapat diperbarui setelah jeda dan aplikasi perlu membaca ulang file. Mount subPath tidak menerima pembaruan otomatis tersebut.

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````

## Slide 19

`````text
Praktik rollout
Rollout Restart
env
Rollout
Ganti Pod agar aplikasi membaca nilai COLOR yang baru. Selama rollout, Pod lama dan baru bisa melayani permintaan.
OpenShift Web Terminal
oc rollout restart deployment/saldo-api
oc rollout status deployment/saldo-api
oc get pods -l app=saldo-api
cek_saldo
Setelah rollout selesai, /health mengembalikan UP-green-true dengan digest image yang sama.
oc rollout restart deployment/saldo-api
oc rollout status deployment/saldo-api --timeout=180s
oc get pods -l app=saldo-api -o custom-columns='POD:.metadata.name,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready'
cek_saldo
echo "$AWAL"
image_aktif && echo

Bandingkan dua referensi lengkap dan periksa Pod baru. Jika hasil API masih blue, periksa apakah Route menuju Service yang benar dan apakah Pod lama masih menerima trafik. Nilai true saja tidak membuktikan bahwa kredensial valid.

Perintah OpenShift CLI https://docs.redhat.com/en/documentation/openshift_container_platform/4.18/html-single/cli_tools/index

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````

## Slide 21

`````text
Lab kelompok · 35 menit
Versi Image pada Deployment
Secret
ConfigMap
Registry
Laporan
Rekan Anda melihat warna berubah menjadi green setelah build. Ia menyimpulkan bahwa versi 1.1 sudah aktif.
Periksa image
Cari digest untuk tag 1.0 dan 1.1. Cocokkan keduanya dengan image di template Deployment saldo-api.
Periksa warna
Bandingkan nilai COLOR dan respons /health. Jelaskan perubahan mana yang membuat aplikasi menampilkan green.
Pertahankan konfigurasi green selama pengujian.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Tag 1.1 mencatat hasil build. Deployment tetap merujuk digest 1.0. Jika digest sama, isi kedua image identik. Pod baru membaca green saat container mulai.
`````

## Slide 22

`````text
Lab kelompok · Pengujian
Perbandingan Tag dan Digest
Secret
ConfigMap
Registry
Jalankan perintah ini di project yang sama. Pada setiap referensi image, cari bagian yang dimulai dengan sha256.
OpenShift Web Terminal
oc get istag saldo:1.0 saldo:1.1 -o custom-columns=IMAGE:.image.dockerImageReference
oc get deploy saldo-api -o jsonpath='{.spec.template.spec.containers[0].image}'
oc get cm saldo-config -o jsonpath='{.data.COLOR}'
Buka /health dan /saldo pada Route saldo-api. Catat kedua respons tanpa menampilkan isi Secret.
Tag 1.1 mencatat hasil build. Deployment tetap merujuk digest 1.0. Jika digest sama, isi kedua image identik. Pod baru membaca green saat container mulai.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi5.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 23

`````text
Lab kelompok · Analisis
Perubahan Image dan Konfigurasi
Secret
ConfigMap
Registry
Gunakan digest untuk menjelaskan versi image dan nilai COLOR untuk menjelaskan warna yang muncul di /health.
Jika digest berbeda
Bandingkan digest pada Pod template dengan kedua tag. Periksa referensi image yang perlu diubah untuk beralih versi.
Jika digest sama
Jika kedua digest sama, kedua tag mengacu ke image yang sama. Tag 1.1 saja tidak membuktikan adanya perubahan isi.
Tag 1.1 mencatat hasil build. Deployment tetap merujuk digest 1.0. Jika digest sama, isi kedua image identik. Pod baru membaca green saat container mulai.
`````

## Slide 24

`````text
Pemeriksaan mandiri
Self-Check & Verification
Secret
ConfigMap
Registry
Jalankan checker setelah rollout selesai. Biarkan COLOR bernilai green dan Deployment menggunakan digest 1.0.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi5.sh

Lulus. Tag 1.1, konfigurasi, Route, dan API sesuai sesi 5. Skor otomatis 80/80.
Jika /health masih menampilkan blue, periksa kapan Pod dibuat dan bagaimana COLOR dibaca.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi5.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Tag 1.1 mencatat hasil build. Deployment tetap merujuk digest 1.0. Jika digest sama, isi kedua image identik. Pod baru membaca green saat container mulai.
`````

## Slide 25

`````text
Latihan kelas
Kriteria Penilaian Praktik
Secret
ConfigMap
Registry
Tahap
Poin
Kriteria
Build dan tag
40
Build selesai. Tag latest dan 1.1 menunjuk ke digest yang sama. Deployment memakai digest 1.0.
Konfigurasi
40
Referensi kedua key benar. Setelah rollout, /health memberi UP-green-true dan /saldo memberi 150000.
Diskusi tim
20
Simpan digest dan respons API. Jangan sertakan nilai TESTKEY.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Tag 1.1 mencatat hasil build. Deployment tetap merujuk digest 1.0. Jika digest sama, isi kedua image identik. Pod baru membaca green saat container mulai.
`````

## Slide 26

`````text
Setelah praktik
Konfigurasi untuk Sesi 6
Secret
ConfigMap
Registry
Sesi berikutnya menggunakan Pod yang sama untuk menguji akses dari dalam dan luar cluster.
Pertahankan
Simpan saldo-config, saldo-secret, kedua tag image, serta Deployment, Service dan Route saldo-api.
Sebelum keluar
Pastikan /health masih menampilkan UP-green-true. Simpan alamat Route agar bisa digunakan kembali.
Siapkan saldo-api untuk sesi jaringan
Sesi berikutnya menggunakan Pod yang sama untuk menguji akses dari dalam dan luar cluster.
Pertahankan
Simpan saldo-config, saldo-secret, kedua tag image, serta Deployment, Service dan Route saldo-api.
Sebelum keluar
Pastikan /health masih menampilkan UP-green-true. Simpan alamat Route agar bisa digunakan kembali.
`````

## Slide 29

`````text
Rangkuman
Rangkuman Sesi 5
Secret
ConfigMap
Registry
01
Registry menyimpan image. Tag menunjuk ke versi image yang dapat berubah.
02
Digest mengidentifikasi isi image yang dirujuk Deployment.
03
ConfigMap menyimpan COLOR. Secret menyimpan TESTKEY yang aksesnya perlu dibatasi.
04
Container membaca kedua variabel saat mulai. Setelah COLOR berubah, ganti Pod melalui rollout.
Jika melanjutkan seri, pertahankan saldo-api, kedua objek konfigurasi dan COLOR=green. Pastikan cek_saldo menghasilkan UP-green-true.

Hanya untuk mengakhiri praktik terpisah dan kembali ke konfigurasi awal tanpa env, jalankan langkah berikut pada resource yang dibuat kelas. Periksa bahwa tidak ada aplikasi lain yang merujuk objek ini.

oc set env deploy/saldo-api COLOR- TESTKEY-
oc rollout status deploy/saldo-api --timeout=180s
cek_saldo

Lanjutkan hanya jika rollout berhasil dan respons kembali UP-blue-false.

oc delete configmap saldo-config
oc delete secret saldo-secret
oc delete istag saldo:1.1

Penghapusan tag kandidat mempertahankan tag 1.0 dan latest. Tag latest tetap menunjuk ke hasil build latihan. Jangan hapus BuildConfig atau ImageStream yang masih dipakai.

Kubernetes   /   ConfigMaps
https://kubernetes.io/docs/concepts/configuration/configmap/
`````
