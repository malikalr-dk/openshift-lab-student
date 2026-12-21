# Panduan lab sesi 13: Helm Charts, Application Management & Autoscaling


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi13.sh`. Simpan sebagai `~/cek-sesi13.sh`. Web Terminal tidak perlu Python.

## Slide 1

`````text
Helm Charts, Application
Management & Autoscaling
Sesi 13     /     praktik kelas
Perubahan konfigurasi dengan Helm dan penyesuaian jumlah replika oleh HPA
Mulai dari dua perubahan pada API cek saldo. Tim ingin mengganti COLOR dari blue ke green. Beberapa menit kemudian, pemakaian CPU meningkat. Tanyakan perubahan mana yang perlu masuk ke riwayat release dan mana yang bisa ditangani oleh cluster.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/

`````

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
HPA
Helm
Tujuan sesi
Anda akan mengubah konfigurasi aplikasi dengan Helm, melakukan rollback, lalu mengamati HPA saat beban CPU berubah.
Fokus latihan
Perubahan konfigurasi dengan Helm dan penyesuaian jumlah replika oleh HPA
Sebelum mulai
Siapkan Bash, Helm 3, oc dan curl. Periksa image saldo:1.0 dan Secret saldo-secret.
Pemeriksaan awal
Periksa metrik CPU dan kuota untuk dua Pod. Gunakan nama release baru di project Sandbox Anda.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi13.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Instruktur menyediakan image Spring Boot latihan dengan /health di port 8080, sh dan GNU timeout, serta saldo-secret berisi TESTKEY fiktif yang tidak kosong. Jika Secret belum ada, buat sesuai latihan konfigurasi. Jangan gunakan kredensial nyata. Pastikan akun dapat mengelola Deployment, Service, Secret release dan HPA di project ini serta membaca Pod. Gunakan satu terminal Bash dengan oc dan Helm pada kubeconfig dan konteks yang sama.

oc whoami --show-server
NS=$(oc project -q)
echo "$NS"
helm version --short
helm list -n "$NS"
oc get quota,limitrange
oc get secret saldo-secret -o name
oc auth can-i create pods --subresource=portforward
oc auth can-i create pods --subresource=exec
oc auth can-i create horizontalpodautoscalers.autoscaling
oc adm top pods
IMAGE=$(oc get istag saldo:1.0 -o jsonpath='{.image.dockerImageReference}')
echo "$IMAGE"

Konfirmasi project latihan dan Helm v3. IMAGE harus memuat alamat registry beserta digest sha256. Jika salah, hentikan dan siapkan ulang tag latihan. Jika metrik belum tersedia, cek lagi sesudah install. Gunakan contoh hitungan bila Sandbox membatasi HPA atau exec.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/

`````

## Slide 4

`````text
Panduan praktik
Tahap Verifikasi Helm dan HPA
HPA
Helm
Revisi 1 dan 2
bash ~/cek-sesi13.sh install "$R"
bash ~/cek-sesi13.sh upgrade "$R"
Revisi 3 dan 4
bash ~/cek-sesi13.sh rollback "$R"
bash ~/cek-sesi13.sh hpa "$R"
Dua lalu satu Pod
bash ~/cek-sesi13.sh scale "$R"
bash ~/cek-sesi13.sh down "$R"
Jalankan satu baris setiap kali tahapnya tercapai. Tunggu satu Pod siap sebelum uji beban.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi13.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Enam tahap pemeriksaan
Revisi 1 dan 2
bash ~/cek-sesi13.sh install "$R"
bash ~/cek-sesi13.sh upgrade "$R"
Revisi 3 dan 4
bash ~/cek-sesi13.sh rollback "$R"
bash ~/cek-sesi13.sh hpa "$R"
Dua lalu satu Pod
bash ~/cek-sesi13.sh scale "$R"
bash ~/cek-sesi13.sh down "$R"
Jalankan satu baris setiap kali tahapnya tercapai. Tunggu satu Pod siap sebelum uji beban.
`````

## Slide 5

`````text
Bagian 01
Helm Chart dan Values
Helm menggunakan template dan values untuk menghasilkan manifest Kubernetes. Periksa hasilnya sebelum membuat release
Bandingkan nama image dengan nama Deployment. Dua Deployment dapat memakai digest yang sama. Beri setiap instalasi nama dan label tersendiri supaya Service hanya memilih Pod miliknya.

Helm 3   /   Charts
https://helm.sh/docs/v3/topics/charts/

Pengantar diskusi
Bagaimana cara menjalankan salinan API dengan konfigurasi yang berbeda?
`````

## Slide 6

`````text
Helm di OpenShift
Struktur Helm Chart
Values
Chart
1   Chart
Chart mengemas template resource Kubernetes.
2   Values
Nilai masukan menentukan image dan COLOR.
3   Release
Helm mencatat tiap instalasi dengan nama tersendiri.
Gunakan nama release untuk Deployment, Service dan label pemilih Pod.
Helm adalah package manager untuk aplikasi Kubernetes. Di sini kita memasang chart lokal ke project OpenShift. Siapkan direktori baru dan nama release acak. Simpan variabel di terminal yang sama.

R=saldo-h13-$RANDOM-$RANDOM
echo "$R"
helm list -n "$NS" --all --filter "^$R$"
oc get "deploy/$R" "svc/$R" "hpa/$R" --ignore-not-found
LAB=$(mktemp -d)
cd "$LAB"
mkdir -p saldo/templates

Pastikan daftar release dan resource dengan nama tersebut kosong. Bila nama sudah terpakai, buat nama acak baru dan ulangi pemeriksaan. Jangan pakai nama saldo-api.

Helm 3   /   Charts
https://helm.sh/docs/v3/topics/charts/
`````

## Slide 7

`````text
File chart
Versi Aplikasi dan Values
Values
Chart
Chart.yaml
Chart saldo memakai version 0.1.0. Kolom appVersion mencatat versi aplikasi 1.0 sebagai informasi.
values.yaml
Nilai color adalah blue. Nilai image menunjuk ke digest saldo:1.0. Kita aktifkan autoscaling setelah latihan rollback.
Chart.yaml berisi identitas paket. File values.yaml menyimpan nilai awal yang akan dibaca template.
Buat dua file dari direktori kerja yang baru. Blok kedua memakai EOF tanpa tanda kutip agar Bash memasukkan nilai IMAGE yang sudah diperiksa.

cat > saldo/Chart.yaml <<'EOF'
apiVersion: v2
name: saldo
version: 0.1.0
appVersion: "1.0"
EOF
cat > saldo/values.yaml <<EOF
image: "$IMAGE"
color: blue
autoscaling: false
EOF

Nilai appVersion tidak mengubah image secara otomatis. Untuk berpindah versi aplikasi, pilih digest baru pada values dan perbarui metadata paket saat menerbitkan chart. Hindari menaruh isi Secret dalam values karena Helm menyimpan informasi release.

Helm 3   /   Charts
https://helm.sh/docs/v3/topics/charts/
`````

## Slide 8

`````text
Template Deployment
Konfigurasi Pod dari Template
Values
Chart
Helm mengganti ekspresi di dalam kurung kurawal ganda saat menghasilkan YAML Kubernetes.
Nama instalasi
{{ .Release.Name }} menjadi nama Deployment. Service memakai nilai yang sama untuk memilih Pod.
Warna aplikasi
{{ .Values.color }} memasok COLOR langsung ke template Pod. Perubahan warna akan memicu rollout.
Berbeda dari latihan ConfigMap, chart ini mengatur COLOR langsung pada env. TESTKEY tetap berasal dari Secret yang sudah ada. Kita sengaja tidak mengisi spec.replicas. Deployment baru dimulai dengan satu replika dan HPA dapat mengaturnya nanti.

cat > saldo/templates/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  selector:
    matchLabels:
      instance: {{ .Release.Name }}
  template:
    metadata:
      labels:
        instance: {{ .Release.Name }}
    spec:
      containers:
        - name: api
          image: {{ .Values.image | quote }}
          ports:
            - containerPort: 8080
          env:
            - name: COLOR
              value: {{ .Values.color | quote }}
            - name: TESTKEY
              valueFrom:
                secretKeyRef:
                  name: saldo-secret
                  key: TESTKEY
          resources:
            requests: {cpu: 100m, memory: 256Mi}
            limits: {cpu: 500m, memory: 512Mi}
          readinessProbe:
            httpGet: {path: /health, port: 8080}
            periodSeconds: 5
            timeoutSeconds: 3
EOF


Helm 3   /   Charts
https://helm.sh/docs/v3/topics/charts/
`````

## Slide 9

`````text
Pemeriksaan lokal
Render Manifest dengan Helm
Values
Chart
Selesaikan template Service dan HPA, lalu periksa hasil render untuk konfigurasi awal.
1   Masukan
Baca nilai image dan color.
2   Lint
Jalankan helm lint ./saldo.
3   Render
Jalankan helm template untuk release uji.
4   Tinjau
Cocokkan nama, label dan port 8080.
Saat autoscaling masih false, hanya Deployment dan Service yang muncul dalam hasil render.
Tambahkan dua file berikut. HPA hanya ikut dirender ketika autoscaling bernilai true.

cat > saldo/templates/service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector:
    instance: {{ .Release.Name }}
  ports:
    - port: 8080
      targetPort: 8080
EOF
cat > saldo/templates/hpa.yaml <<'EOF'
{{ if .Values.autoscaling }}
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: {{ .Release.Name }}
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: {{ .Release.Name }}
  minReplicas: 1
  maxReplicas: 2
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60
{{ end }}
EOF

cat saldo/values.yaml
helm lint ./saldo
helm template "$R" ./saldo -n "$NS"

Cari dua resource dan COLOR bernilai blue. Pastikan tidak ada error lint. Render lokal belum memeriksa izin, kuota atau kemampuan cluster menarik image.

Helm 3   /   Charts
https://helm.sh/docs/v3/topics/charts/
`````

## Slide 10

`````text
Bagian 02
Release dan Rollback
Install, upgrade, dan rollback tercatat dalam riwayat release. Setiap revisi menyimpan konfigurasi yang diterapkan

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/

Pengantar diskusi
Apa yang berubah dalam riwayat Helm ketika kita kembali ke konfigurasi lama?
`````

## Slide 11

`````text
Praktik instalasi
Instalasi Release
Revision
Release
Instalasi
helm install "$R" ./saldo -n "$NS" --wait
Verifikasi API
Akses /health melalui port lokal 18080. Respons UP-blue-true menunjukkan warna awal dan TESTKEY yang terisi.
Helm membuat resource di project latihan. Tunggu rollout selesai sebelum mengirim permintaan pertama.
Setelah instalasi berhasil, jalankan bash ~/cek-sesi13.sh install "$R".

Jalankan dari direktori yang berisi folder saldo. Pastikan port lokal 18080 bebas. Fungsi berikut membuka koneksi ke satu Pod pilihan Service dan menutupnya kembali saat fungsi berakhir.

helm install "$R" ./saldo -n "$NS" --wait --timeout 4m
cek_saldo() (
  oc -n "$NS" rollout status "deploy/$R" --timeout=4m || exit 1
  oc -n "$NS" port-forward "svc/$R" 18080:8080 >pf.log 2>&1 &
  pf=$!
  trap 'kill "$pf" 2>/dev/null || true' EXIT
  for i in {1..15}; do
    kill -0 "$pf" 2>/dev/null || break
    if grep -q 'Forwarding from 127.0.0.1' pf.log; then
      curl -fsS --max-time 5 http://127.0.0.1:18080/health && echo
      exit $?
    fi
    sleep 1
  done
  cat pf.log
  exit 1
)
cek_saldo

Jika install gagal, jangan lanjutkan upgrade. Periksa helm status dan oc describe pod. Port-forward menguji satu backend tanpa melewati Route.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 12

`````text
Bukti instalasi
Status Release dan Kesiapan Pod
Revision
Release
Lapisan
Perintah
Hasil awal
Release
helm history "$R"
Revisi 1, deployed
Deployment
oc get deploy "$R"
READY 1/1
Aplikasi
cek_saldo
UP-blue-true
Cocokkan riwayat Helm, kesiapan Pod dan respons API sebelum mengubah konfigurasi.
Nama project aktif harus tetap sama. Gunakan namespace eksplisit untuk Helm.

helm status "$R" -n "$NS"
helm history "$R" -n "$NS"
oc -n "$NS" get deploy "$R"
oc -n "$NS" get pods -l instance="$R"
cek_saldo

Jelaskan bahwa status deployed mewakili operasi Helm terakhir. Kesiapan Pod dapat berubah kemudian. Respons true hanya membuktikan TESTKEY terisi. Endpoint ini tidak menguji koneksi database.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 13

`````text
Praktik upgrade
Upgrade Konfigurasi COLOR
Revision
Release
Ubah COLOR pada release yang sama. Pertahankan chart dan digest image agar perubahan respons dapat ditelusuri ke konfigurasi.
OpenShift Web Terminal
helm upgrade "$R" ./saldo -n "$NS" --set-string color=green --wait
helm history "$R" -n "$NS"
cek_saldo
Setelah rollout selesai, revisi 2 aktif dan /health mengembalikan UP-green-true.
Setelah versi green siap, jalankan bash ~/cek-sesi13.sh upgrade "$R".

Tinjau hasil render sebelum menerapkan perubahan.

helm template "$R" ./saldo --set-string color=green
helm upgrade "$R" ./saldo -n "$NS" --set-string color=green --wait --timeout 4m
cek_saldo
helm get values "$R" -n "$NS" --all
oc -n "$NS" get deploy "$R" -o jsonpath='{.spec.template.spec.containers[0].image}'; echo

Cocokkan image dengan IMAGE awal. Opsi --set-string mengesampingkan nilai color untuk operasi ini. File values.yaml lokal tetap berisi blue.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 14

`````text
Perbandingan revisi
Perubahan pada Revisi 2
Revision
Release
Bandingkan kondisi setelah dua operasi berhasil pada release baru.
Revisi
Chart
Aplikasi
/health
1
0.1.0
1.0
UP-blue-true
2
0.1.0
1.0
UP-green-true
Revisi bertambah saat konfigurasi berubah, meski versi chart dan aplikasi tetap sama.
Jalankan perintah berikut dan bandingkan warna yang tersimpan.

helm history "$R" -n "$NS"
helm get values "$R" -n "$NS" --revision 1 --all
helm get values "$R" -n "$NS" --revision 2 --all

Riwayat Helm tidak mencatat respons HTTP. Kolom terakhir berasal dari pengamatan saat tiap revisi aktif. Bila ada percobaan yang gagal, gunakan nomor revisi riil dari history.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 15

`````text
Praktik rollback
Rollback ke Konfigurasi Revisi 1
Revision
Release
Pastikan revisi 1 menggunakan color blue. Terapkan kembali konfigurasi tersebut dan periksa riwayat release.
OpenShift Web Terminal
helm history "$R" -n "$NS"
helm rollback "$R" 1 -n "$NS" --wait --timeout 4m
cek_saldo
helm history "$R" -n "$NS"
Rollback menghasilkan revisi 3. Respons /health kembali menjadi UP-blue-true.
Saat revisi 3 siap, jalankan bash ~/cek-sesi13.sh rollback "$R".

Pastikan revisi 1 pada release latihan ini memang berisi konfigurasi yang benar.

helm history "$R" -n "$NS"
helm rollback "$R" 1 -n "$NS" --wait --timeout 4m
cek_saldo
helm history "$R" -n "$NS"

Revisi 1 dan 2 tetap tercatat. Rollback menerapkan kembali konfigurasi release. Secret eksternal dan data Oracle di luar chart tidak ikut dipulihkan.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 16

`````text
Diagnosis release
Diagnosis Respons API
Revision
Release
Nilai masih green
Periksa namespace, nama release dan revisi aktif dengan helm history dan helm get values.
Pod belum siap
Baca event Pod untuk menemukan image yang gagal ditarik atau Secret yang belum ada.
Endpoint keliru
Pastikan port-forward mengarah ke Service release uji. Buka ulang setelah rollout.
Lanjutkan ke uji CPU setelah satu Pod Ready dan /health mengembalikan UP-blue-true.
Jika hasil berbeda, telusuri dari nilai aktif sampai Pod yang benar-benar melayani permintaan.

helm get values "$R" -n "$NS" --all
oc -n "$NS" describe pod -l instance="$R"
oc -n "$NS" get svc "$R" -o jsonpath='{.spec.selector}'; echo
oc -n "$NS" get pods -l instance="$R" --show-labels

Pastikan tidak memakai Route lama milik saldo-api. Gunakan cek_saldo untuk membuka koneksi baru.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 18

`````text
Resource container
CPU Request dan Limit
Replicas
CPU
Satu Pod latihan menjalankan satu container. Satuan 100m setara dengan 0,1 CPU.
Request 100m
Scheduler memperhitungkan 100m saat menempatkan Pod. HPA memakai angka ini untuk menghitung utilisasi.
Limit 500m
Container bisa memakai lebih dari 100m jika CPU tersedia. Kernel membatasi pemakaian di sekitar 500m.
Pemakaian 80m dengan CPU request 100m menghasilkan utilisasi 80%.
Dengan satu container, 80m dibagi 100m menghasilkan 80%. Angka 16% berasal dari membagi 80m dengan limit 500m dan tidak dipakai untuk target ini.

oc -n "$NS" get pod -l instance="$R" -o jsonpath='{.items[0].spec.containers[*].resources}'; echo

Periksa request aktual setelah admission. Jika ada container tambahan, periksa semua request CPU. Batas memori 512Mi juga berlaku. Pemakaian memori berlebih dapat memicu OOM kill, sedangkan batas CPU diterapkan melalui throttling.

Kubernetes   /   Resource Management for Pods
https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
`````

## Slide 19

`````text
Keputusan HPA
Target Utilisasi dan Jumlah Replika
Replicas
CPU
Aktifkan HPA untuk Deployment latihan. Pilih target rata-rata 50% dengan minimum satu dan maksimum dua replika.
Contoh perhitungan
1 × 80% ÷ 50% = 1,6

HPA membulatkannya ke atas menjadi dua replika.
Cara membaca hasil
HPA memperbarui jumlah replika yang diminta. Deployment masih perlu menyiapkan Pod kedua.
Periksa metrik setelah lonjakan CPU saat startup mereda. Pastikan satu Pod stabil sebelum mengaktifkan HPA.

oc adm top pods -n "$NS" -l instance="$R"
helm template "$R" ./saldo --set autoscaling=true
helm upgrade "$R" ./saldo -n "$NS" --set autoscaling=true --wait --timeout 4m
oc -n "$NS" get hpa "$R"
oc -n "$NS" describe hpa "$R"


Kubernetes   /   Horizontal Pod Autoscaling
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/
`````

## Slide 20

`````text
Praktik beban CPU
Scale Up Saat Beban Meningkat
Replicas
CPU
Sebelum uji
oc get hpa "$R" menunjukkan angka pada TARGETS. Jika masih <unknown>, periksa sumber metrik.
Saat uji
Amati TARGETS dan REPLICAS. Cari event SuccessfulRescale lalu cek apakah dua Pod menjadi Ready.
Simpan hasil tahap hpa saat satu Pod siap. Beri beban selama 90 detik, lalu jalankan tahap scale saat dua Pod siap.
Ambil hasil scale dan catat event HPA saat dua replika siap. Simpan hasil helm history saat itu juga.

Hanya untuk salinan latihan di Sandbox yang mengizinkan uji CPU. Periksa dahulu apakah GNU timeout tersedia dan CPU limit benar. Jangan jalankan loop tanpa pembatas. Jika izin, metrik atau utilitas tidak tersedia, gunakan contoh hitungan sebelumnya.

oc -n "$NS" exec "deploy/$R" -- sh -c 'timeout --version'
oc -n "$NS" get hpa "$R"
oc -n "$NS" get deploy "$R"
oc -n "$NS" exec "deploy/$R" -- timeout -k 2s 90s sh -c 'while :; do :; done' &
uji=$!
for i in {1..10}; do
  oc -n "$NS" get hpa "$R"
  oc -n "$NS" get deploy "$R"
  sleep 10
done
wait "$uji" || echo "Status proses uji $?"
oc -n "$NS" describe hpa "$R"

Kode 124 lazim saat GNU timeout mengakhiri proses. Periksa error lain. Uji ini memakai CPU satu container, tanpa mengirim trafik ke API. Gunakan event dan angka aktual. Penambahan Pod bisa tertunda jika metrik belum masuk atau kuota tidak cukup.

Kubernetes   /   Horizontal Pod Autoscaling
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/
`````

## Slide 21

`````text
Setelah uji
Scale Down dan Stabilisasi
Replicas
CPU
Setelah beban berhenti, tunggu sampai satu Pod kembali siap. Simpan hasil tahap down sebelum menghapus release.
CPU mulai turun
Dua Pod dengan utilisasi rata-rata 20% memberi hasil 2 × 20% ÷ 50% = 0,8. HPA membulatkannya menjadi satu.
Jeda penurunan
HPA memilih rekomendasi tertinggi dalam 60 detik terakhir. Jumlah replika bisa bertahan di dua meski CPU sudah turun.
Pantau maksimal 20 putaran dan hentikan dengan Ctrl+C jika sudah kembali stabil. Tunggu sampai proses uji berhenti sebelum melakukan ini.

for i in {1..20}; do
  oc -n "$NS" get hpa "$R"
  oc -n "$NS" get deploy "$R"
  sleep 10
done
oc -n "$NS" describe hpa "$R"
oc adm top pods -n "$NS" -l instance="$R"
cek_saldo

Stabilization window 60 detik adalah pilihan chart latihan. Interval pengumpulan metrik, startup Pod baru, dan rekomendasi terakhir ikut menentukan waktu penurunan. Jika rata-rata masih 35%, pembulatan 2 × 35 ÷ 50 tetap menghasilkan dua. Catat kondisi aktual bila urutannya tidak lengkap.

Kubernetes   /   Horizontal Pod Autoscaling
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/
`````

## Slide 22

`````text
Lab kelompok · 35 menit
Perubahan Replika oleh HPA
HPA
Helm
Kejadian
Sesudah HPA diaktifkan, jumlah Pod berubah dari satu ke dua, lalu kembali ke satu. Rekan Anda menduga ada dua upgrade.
Periksa riwayat
Cari nomor revisi saat HPA mulai aktif. Cocokkan waktu perubahan jumlah replika dengan event pada HPA.
Tugas kelompok
Bedakan perubahan yang dilakukan Helm dari perubahan yang dilakukan HPA. Gunakan satu bukti untuk masing-masing.
Gunakan release yang sama dari instalasi awal hingga beban CPU turun.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Helm mencatat rollback sebagai revisi baru yang memakai konfigurasi sebelumnya. HPA menyesuaikan target replika Deployment tanpa menjalankan helm upgrade. Periksa waktu dan alasan perubahan pada event HPA.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Riwayat Helm dan Event HPA
HPA
Helm
Gunakan variabel R dan NS dari praktik. Jalankan perintah ini saat dua Pod siap dan setelah jumlahnya kembali ke satu.
OpenShift Web Terminal
helm history "$R" -n "$NS"
oc describe hpa "$R" -n "$NS"
oc get deploy "$R" -n "$NS"
oc get hpa "$R" -n "$NS"
Cari event SuccessfulRescale. Bandingkan jumlah replika dan nomor revisi Helm pada kedua waktu.
Helm mencatat rollback sebagai revisi baru yang memakai konfigurasi sebelumnya. HPA menyesuaikan target replika Deployment tanpa menjalankan helm upgrade. Periksa waktu dan alasan perubahan pada event HPA.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi13.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Revisi Release dan Jumlah Replika
HPA
Helm
Bandingkan dua kejadian yang menghasilkan perubahan pada aplikasi. Perhatikan apa yang dicatat oleh setiap alat.
Rollback Helm
Bandingkan kolom DESCRIPTION pada helm history. Rollback menyimpan konfigurasi revisi 1 sebagai revisi baru bernomor 3.
Perubahan oleh HPA
Cocokkan waktu perubahan replika dengan event HPA saat revisi tetap 4. Periksa periode stabilisasi sebelum scale down.
Helm mencatat rollback sebagai revisi baru yang memakai konfigurasi sebelumnya. HPA menyesuaikan target replika Deployment tanpa menjalankan helm upgrade. Periksa waktu dan alasan perubahan pada event HPA.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
HPA
Helm
Jalankan down setelah tahap scale tersimpan dan satu replika kembali siap. Pastikan angka CPU sudah tersedia.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi13.sh down "$R"
Lulus. Tahap down sesuai. Skor otomatis 80/80.
Jika TARGETS masih <unknown>, periksa metrik CPU. Catat tahap yang belum bisa diuji.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi13.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Helm mencatat rollback sebagai revisi baru yang memakai konfigurasi sebelumnya. HPA menyesuaikan target replika Deployment tanpa menjalankan helm upgrade. Periksa waktu dan alasan perubahan pada event HPA.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
HPA
Helm
Tahap
Poin
Kriteria
Helm
40
Install menghasilkan blue (10), upgrade menghasilkan green (10), lalu rollback mengembalikan blue (20).
HPA
40
HPA aktif saat satu replika siap (10), naik ke dua (20), lalu kembali ke satu (10).
Diskusi tim
20
Jelaskan revisi setelah rollback (10) dan cocokkan event HPA dengan perubahan replika (10).
Simpan helm history, status HPA dan jumlah Pod pada setiap tahap.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Helm mencatat rollback sebagai revisi baru yang memakai konfigurasi sebelumnya. HPA menyesuaikan target replika Deployment tanpa menjalankan helm upgrade. Periksa waktu dan alasan perubahan pada event HPA.
`````

## Slide 27

`````text
Setelah praktik
Pembersihan Release Latihan
HPA
Helm
Hentikan uji beban dan simpan hasil tahap down. Periksa nama release dan namespace sebelum menjalankan uninstall.
Periksa release
helm list -n "$NS"

Pastikan R mengarah ke release latihan yang Anda buat.
Hapus dan periksa
helm uninstall "$R" -n "$NS"
helm list -n "$NS"

Pertahankan saldo-api untuk sesi berikutnya.
Hapus release latihan
Hentikan uji beban dan simpan hasil tahap down. Periksa nama release dan namespace sebelum menjalankan uninstall.
Periksa release
helm list -n "$NS"

Pastikan R mengarah ke release latihan yang Anda buat.
Hapus dan periksa
helm uninstall "$R" -n "$NS"
helm list -n "$NS"
`````

## Slide 28

`````text
Diskusi kelas
Mengapa hasil uji bisa berbeda?
HPA
Helm
TARGETS masih <unknown>
Apa yang perlu dicek jika HPA tidak menampilkan persentase CPU?
Dua diminta, satu Ready
Di mana kita mencari penyebab Pod kedua belum siap?
CPU turun ke 35%
Mengapa dua Pod bisa tetap aktif setelah waktu stabilisasi berlalu?
Bahas secara berurutan. Pertama, cek oc describe hpa, ketersediaan metrik Pod dan request CPU tiap container. Sampel awal mungkin belum tersedia. Kedua, bandingkan desired dengan ready lalu periksa event ReplicaSet dan Pod untuk kegagalan kuota, scheduling, pull image atau readiness.

oc -n "$NS" describe rs -l instance="$R"
oc -n "$NS" describe pod -l instance="$R"

Ketiga, hasil 1,4 dibulatkan ke atas menjadi dua. Untuk dua Pod dengan target 50%, hitungan sederhana baru menghasilkan satu ketika rata-rata mencapai 25% atau kurang.

Kubernetes   /   Horizontal Pod Autoscaling
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/
`````

## Slide 30

`````text
Rangkuman
Rangkuman Sesi 13
HPA
Helm
01
Helm menggunakan template dan values untuk membuat manifest.
02
Setiap upgrade dan rollback yang berhasil menambah revisi pada riwayat release.
03
HPA membandingkan pemakaian CPU dengan request untuk menentukan target replika.
04
Amati event dan jumlah Pod yang siap untuk memeriksa hasil scaling.
Simpan riwayat dan hasil pengamatan sebelum menghapus release. Pastikan NS dan R cocok dengan release uji yang tadi dibuat. Hentikan proses uji terlebih dahulu.

echo "$NS $R"
helm history "$R" -n "$NS"
helm uninstall "$R" -n "$NS" --wait --timeout 4m
helm list -n "$NS" --all --filter "^$R$"
oc -n "$NS" get "deploy/$R" "svc/$R" "hpa/$R" --ignore-not-found
oc -n "$NS" get pods -l instance="$R"

Pastikan daftar kosong setelah terminasi selesai. Pertahankan saldo-secret, image, dan resource milik sesi sebelumnya. File chart lokal tetap berada di direktori LAB agar bisa ditinjau kembali.

Helm 3   /   Using Helm
https://helm.sh/docs/v3/intro/using_helm/
`````

## Slide 32

`````text
praktik kelas
praktik kelas
Hacktiv8
Hacktiv8 Indonesia
Referensi
Helm 3
Charts
Helm 3
Using Helm
Kubernetes
Resource Management for Pods
Kubernetes
Horizontal Pod Autoscaling
Gunakan dokumentasi Helm 3 untuk struktur chart dan riwayat operasi release. Rujuk dokumentasi Kubernetes untuk membahas hubungan request dengan limit, perhitungan HPA serta waktu stabilisasi penurunan replika.

Kubernetes   /   Horizontal Pod Autoscaling
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/

https://helm.sh/docs/v3/topics/charts/
https://helm.sh/docs/v3/intro/using_helm/
https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/
`````
