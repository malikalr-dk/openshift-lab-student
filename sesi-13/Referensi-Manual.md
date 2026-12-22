# Referensi opsional: Menulis chart Helm secara manual

Bagian ini untuk peserta yang ingin mempelajari cara menulis YAML dan fungsi Bash dari awal setelah mengikuti praktik utama. **Jangan campur langkah manual ini dengan release yang dibuat menggunakan siapkan-lab.sh.** Jika memilih mencoba langkah manual, koordinasikan dengan instruktur dan gunakan release latihan baru serta project milik sendiri. Cuplikan berikut berasal dari panduan awal dan bukan alur lab mandiri; perhatikan bahwa checker pada praktik utama sudah disiapkan di direktori kerja, sedangkan cuplikan manual menggunakan path home. Jangan menyalin token atau kredensial nyata.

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
