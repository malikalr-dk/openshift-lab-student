# Panduan lab sesi 10: OpenShift Security: SCC, RBAC & Service Accounts


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi10.sh`. Simpan sebagai `~/cek-sesi10.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
RBAC
SCC
Tujuan sesi
Anda akan memberi dua ServiceAccount izin baca yang berbeda dan memeriksa apa yang terjadi ketika izin dicabut.
Fokus latihan
Pembatasan akses API untuk dua ServiceAccount di satu namespace
Sebelum mulai
Periksa project dan izin membuat Role, RoleBinding, ServiceAccount serta Pod latihan.
Pemeriksaan awal
Gunakan satu terminal Bash. Simpan variabel RUN, OP dan APP sampai lab selesai.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi10.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Jalankan secara privat. Cocokkan kedua keluaran pertama dengan penugasan. Jika berbeda, berhenti. Jangan menampilkan konfigurasi login. Gunakan satu konteks sampai pembersihan selesai.

oc whoami --show-server
oc project -q
NS=$(oc project -q)
CTX=$(oc config current-context)
laboc() {
  [[ -n "$NS" && -n "$CTX" ]] || return 1
  oc --context="$CTX" -n "$NS" "$@"
}
laboc get resourcequota
for r in pods serviceaccounts configmaps secrets roles.rbac.authorization.k8s.io rolebindings.rbac.authorization.k8s.io; do
  for v in get create delete; do laboc auth can-i "$v" "$r"; done
done
laboc auth can-i create pods --subresource=exec
laboc auth can-i list serviceaccounts
laboc auth can-i list rolebindings.rbac.authorization.k8s.io
command -v oc && command -v jq

Fasilitator perlu izin membuat Role dan memberikan izin baca objek yang sudah dimilikinya. Jika dibatasi, gunakan hasil contoh untuk diskusi. Jangan tambahkan izin tingkat cluster. Pastikan kedua Pod dapat menarik image Python yang disetujui dan menghubungi API Kubernetes.

Kubernetes   /   Using RBAC Authorization
https://kubernetes.io/docs/reference/access-authn-authz/rbac/

`````

Jika memakai lebih dari satu run latihan dalam satu project, berikan "$RUN" sebagai argumen kedua setelah tahap checker.

## Slide 4

`````text
Panduan praktik
Urutan Pemeriksaan Lab
RBAC
SCC
1. Sebelum izin
Sebelum kedua RoleBinding dibuat.
bash ~/cek-sesi10.sh awal
2. Setelah izin diberikan
Setelah kedua RoleBinding dibuat.
bash ~/cek-sesi10.sh grant
3. Setelah izin dicabut
Setelah kedua RoleBinding dihapus.
bash ~/cek-sesi10.sh revoke
Simpan hasil tiap tahap sebelum lanjut ke langkah berikutnya. Checker memakai project latihan aktif; tidak perlu mengetik RUN di perintah cek.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi10.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Contoh output lengkap ada di slide Verifikasi.
`````

## Slide 8

`````text
Simulasi saldo-api
Identitas Operator dan Aplikasi
SCC
ServiceAccount
Dua Pod sementara memakai ServiceAccount yang berbeda. Keduanya menjadi klien uji API Kubernetes.
Operator simulasi
Petugas operasi perlu melihat status satu Pod aplikasi. ServiceAccount uji mewakili petugas tanpa mengubah akun pengguna.
Aplikasi simulasi
Dalam skenario ini saldo-api mengambil satu ConfigMap lewat API. Pod uji menggantikan aplikasi agar deployment asli tetap utuh.
Operator di sini berarti petugas operasi. Untuk manusia, RoleBinding dapat menunjuk User atau Group. Simulasi ini hanya menguji aturan untuk dua ServiceAccount, tanpa meniru keanggotaan grup petugas asli. Gunakan akhiran unik untuk setiap putaran.

RUN=saldo-$(date +%s)-$RANDOM
OP=$RUN-op
APP=$RUN-app
CM=$RUN-config
SEC=$RUN-secret
printf '%s\n' "$RUN"
laboc create serviceaccount "$OP"
laboc create serviceaccount "$APP"
laboc create configmap "$CM" --from-literal=COLOR=blue
laboc create secret generic "$SEC"

Secret sengaja kosong. ConfigMap dan Secret tersebut menggantikan saldo-config dan saldo-secret selama praktik. Catat objek yang berhasil dibuat. Jika ada kesalahan, hentikan urutan dan bersihkan hanya objek milik putaran ini.

Kubernetes   /   Service Accounts
https://kubernetes.io/docs/concepts/security/service-accounts/
`````

## Slide 9

`````text
Praktik Sandbox
Anotasi SCC dan ServiceAccount
SCC
ServiceAccount
Jalankan dua Pod uji dan bandingkan anotasi serta identitasnya.
1   Buat Pod
Tetapkan serviceAccountName masing-masing.
2   Tunggu
Pastikan kedua Pod berstatus Ready.
3   Baca SCC
Baca anotasi openshift.io/scc.
4   Cek akun
Cocokkan akun dengan tugas Pod.
Siapkan fungsi ini di Bash. Image contoh menyediakan Python untuk permintaan HTTPS. Sesuaikan sumber image dengan mirror resmi lab bila diperlukan.

buat_pod() {
  laboc create -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $1
spec:
  serviceAccountName: $1
  restartPolicy: Never
  securityContext:
    runAsNonRoot: true
    seccompProfile: {type: RuntimeDefault}
  containers:
    - name: uji
      image: registry.access.redhat.com/ubi9/python-311:latest
      command: ["python3", "-c", "import time; time.sleep(3600)"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities: {drop: ["ALL"]}
      resources:
        requests: {cpu: 25m, memory: 64Mi}
        limits: {cpu: 250m, memory: 256Mi}
EOF
}
buat_pod "$OP"
buat_pod "$APP"
laboc wait --for=condition=Ready pod/"$OP" pod/"$APP" --timeout=180s
laboc get pod "$OP" "$APP" -o custom-columns='POD:.metadata.name,SCC:.metadata.annotations.openshift\.io/scc,SA:.spec.serviceAccountName,UID:.spec.containers[0].securityContext.runAsUser'

Setiap Pod menjalankan proses uji selama satu jam jika dibiarkan. Bila Pod gagal dibuat, baca alasan admission. Jika belum Ready, lihat status dengan laboc get pod "$OP" "$APP". Jangan mengubah SCC. Nama SCC aktual bisa berbeda menurut versi dan konfigurasi cluster.

Red Hat   /   Managing security context constraints
https://docs.redhat.com/en/documentation/openshift_container_platform/4.19/html/authentication_and_authorization/managing-pod-security-policies
`````

## Slide 13

`````text
Identitas pemanggil
Identitas Pengguna CLI dan Pod
RoleBinding
Role
Perintah dari terminal dan permintaan dari dalam Pod bisa memberi hasil berbeda.
Terminal fasilitator
oc auth can-i get pods memeriksa izin pengguna CLI yang sedang login. Jawaban yes hanya berlaku untuk konteks permintaan itu.
Proses di dalam Pod
Klien uji memakai token ServiceAccount yang dipasang oleh Kubernetes. Catat jenis objek dan kode HTTP saja.
Jalankan laboc auth can-i get pods sebagai ilustrasi. Fasilitator memakai izin exec untuk memulai klien di Pod. Klien kemudian mengirim permintaan sendiri dengan identitas Pod. Jangan menyalin token dari Pod, menampilkan header otorisasi, atau mematikan verifikasi TLS. Untuk workload yang tidak menghubungi API, pertimbangkan automountServiceAccountToken bernilai false setelah meninjau dependensinya.

Kubernetes   /   Service Accounts
https://kubernetes.io/docs/concepts/security/service-accounts/
`````

## Slide 15

`````text
Praktik Sandbox
Akses Awal ServiceAccount
RoleBinding
Role
1   Pilih Pod
Mulai klien dengan oc exec.
2   Gunakan TLS
Verifikasi server memakai CA dari Pod.
3   Kirim GET
Uji Pod aplikasi, ConfigMap, lalu Secret.
4   Catat hasil
Simpan kode tanpa isi respons.
Simpan hasil tahap awal sebelum membuat RoleBinding.
Definisikan fungsi sekali. Token hanya dibaca di memori proses Python dalam Pod. Klien tidak mengikuti redirect dan tidak mencetak isi respons.

uji_akses() {
  laboc exec -i "$1" -c uji -- python3 - "$APP" "$CM" "$SEC" <<'PY'
import http.client, os, ssl, sys
from pathlib import Path
p = Path("/var/run/secrets/kubernetes.io/serviceaccount")
ns = (p/"namespace").read_text().strip()
ctx = ssl.create_default_context(cafile=str(p/"ca.crt"))
auth = "Bearer " + (p/"token").read_text().strip()
for kind, name in zip(("pods","configmaps","secrets"),sys.argv[1:]):
    conn = http.client.HTTPSConnection(
        os.environ["KUBERNETES_SERVICE_HOST"],
        int(os.environ["KUBERNETES_SERVICE_PORT_HTTPS"]),
        context=ctx, timeout=8)
    path = f"/api/v1/namespaces/{ns}/{kind}/{name}"
    conn.request("GET",path,headers={"Authorization":auth})
    print(kind, conn.getresponse().status)
    conn.close()
PY
}
uji_akses "$OP"
uji_akses "$APP"

Jika sudah ada 200, hentikan pemberian izin dan minta pengelola lab memeriksa hak bawaan. Bila oc exec ditolak, periksa izin fasilitator pada pods/exec. Bedakan kegagalan itu dari kode HTTP yang dicetak Python.

Kubernetes   /   Accessing the API from a Pod
https://kubernetes.io/docs/tasks/run-application/access-api-from-pod/
`````

## Slide 16

`````text
Praktik Sandbox
Pemberian Izin Baca
RoleBinding
Role
Role operator
Gunakan get pada pods dan batasi resourceNames ke nama Pod aplikasi.
Role aplikasi
Gunakan get pada configmaps dan batasi resourceNames ke nama ConfigMap uji.
Dua RoleBinding
Pasangkan setiap Role dengan ServiceAccount yang menjalankan tugas tersebut.
Periksa kembali nama objek, nama akun, dan namespace sebelum menguji ulang.
Lanjutkan bila seluruh hasil awal 403. Dalam lab, nama Role dan akun sengaja sama untuk setiap tugas.

laboc create role "$OP" --verb=get --resource=pods --resource-name="$APP"
laboc create role "$APP" --verb=get --resource=configmaps --resource-name="$CM"
laboc get roles.rbac.authorization.k8s.io "$OP" "$APP" -o yaml
for sa in "$OP" "$APP"; do
  laboc create rolebinding "$sa" --role="$sa" --serviceaccount="$NS:$sa"
done
laboc get rolebindings.rbac.authorization.k8s.io "$OP" "$APP" -o yaml

Periksa rules, roleRef dan subjects. Pastikan apiGroups memuat string kosong untuk core API. Jangan lanjut jika ada kegagalan pembuatan. Untuk petugas asli, contoh rancangan subject adalah kind User dengan nama akun yang disetujui. Jangan buat binding itu di Sandbox.

Kubernetes   /   Using RBAC Authorization
https://kubernetes.io/docs/reference/access-authn-authz/rbac/
`````

## Slide 21

`````text
Pembersihan Sandbox
Pencabutan RoleBinding
API
HTTP
Simpan hasil grant terlebih dahulu. Pertahankan kedua Role untuk diskusi kelompok.
Periksa pencabutan
Hapus kedua RoleBinding uji. Jalankan lagi uji_akses untuk dua akun. Keenam GET seharusnya kembali mendapat 403.
Sesudah pencabutan
Ulangi pemeriksaan dengan revoke. Biarkan Pod dan ServiceAccount tetap ada.
Jalankan langkah berikut di terminal semula setelah hasil grant tersimpan.
laboc delete rolebindings.rbac.authorization.k8s.io "$OP" "$APP"
bash ~/cek-sesi10.sh revoke
Tunda pembersihan sampai lab kelompok selesai.
`````

## Slide 22

`````text
Lab kelompok · 35 menit
Hak Akses Pod dan Log
RBAC
SCC
Permintaan
Tim dukungan ingin membaca log satu Pod. Sebelumnya operator berhasil melihat status Pod itu.
Tinjau izin
Buka Role operator yang masih tersimpan. Periksa verbs, resources dan resourceNames. Bandingkan dengan permintaan log.
Tugas kelompok
Jelaskan apakah Role itu pernah memberikan akses log. Lalu tentukan izin minimum yang perlu diajukan ke admin.
Jangan ubah Role atau memberikan izin tambahan selama diskusi.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Role operator hanya memberi get pada pods untuk satu nama. Akses log memerlukan get pada pods/log untuk nama tersebut dan binding yang sesuai. Tinjau aturan lain sebelum menyimpulkan hak efektif akun.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Pemeriksaan Aturan Role Operator
RBAC
SCC
Setelah kedua RoleBinding dicabut, baca Role yang tersisa. Gunakan terminal tempat Anda mendefinisikan laboc.
OpenShift Web Terminal
laboc get role "$OP" -o yaml
laboc get role "$APP" -o yaml
cat "$OP-grant.txt" "$OP-revoke.txt"
Periksa apakah hasil uji mencakup permintaan ke pods/log. Hindari menyimpulkan izin yang belum diuji.
Role operator hanya memberi get pada pods untuk satu nama. Akses log memerlukan get pada pods/log untuk nama tersebut dan binding yang sesuai. Tinjau aturan lain sebelum menyimpulkan hak efektif akun.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi10.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Resource pods dan Subresource pods/log
RBAC
SCC
Saat operator membuka detail Pod, API memeriksa izin untuk pods. Saat operator meminta log, API memeriksa pods/log.
Saat grant
Periksa resourceNames dan daftar resources. Izin get pada pods tidak otomatis memberikan akses ke pods/log.
Setelah revoke
Setelah RoleBinding dihapus, Role tetap tersimpan. Periksa apakah ada binding lain yang masih memberikan izin kepada akun tersebut.
Role operator hanya memberi get pada pods untuk satu nama. Akses log memerlukan get pada pods/log untuk nama tersebut dan binding yang sesuai. Tinjau aturan lain sebelum menyimpulkan hak efektif akun.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
RBAC
SCC
Setelah kedua RoleBinding dihapus, jalankan revoke. Pertahankan kedua Pod dan Role.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi10.sh revoke

Lulus. Kedua ServiceAccount masih ditolak. Skor tahap ini 20/80.
Lulus. Dua GET yang diizinkan berhasil, sisanya ditolak. Skor otomatis 60/80.
Lulus. Setelah RoleBinding dihapus, enam GET kembali ditolak. Skor otomatis 80/80.
Checker menguji GET dari dalam Pod. Lihat langkah lengkap pada panduan praktik.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi10.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Role operator hanya memberi get pada pods untuk satu nama. Akses log memerlukan get pada pods/log untuk nama tersebut dan binding yang sesuai. Tinjau aturan lain sebelum menyimpulkan hak efektif akun.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
RBAC
SCC
Tahap
Poin
Kriteria
Akses awal
20
SCC Pod teridentifikasi dan keenam permintaan awal menghasilkan HTTP 403.
Perubahan izin
60
Hanya dua GET yang diizinkan saat grant (40). Setelah revoke, enam GET kembali ditolak (20).
Diskusi tim
20
Jelaskan izin untuk log satu Pod (10) dan fungsi RoleBinding saat akses dicabut (10).
Simpan status HTTP tiap tahap dan aturan Role. Hindari menyalin token.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Role operator hanya memberi get pada pods untuk satu nama. Akses log memerlukan get pada pods/log untuk nama tersebut dan binding yang sesuai. Tinjau aturan lain sebelum menyimpulkan hak efektif akun.
`````

## Slide 27

`````text
Setelah praktik
Pembersihan Resource Uji
RBAC
SCC
Gunakan nama yang dibuat dari RUN di terminal semula. Periksa kembali nilai OP dan APP sebelum menghapus resource.
Pod dan izin
laboc delete pod "$OP" "$APP"
laboc delete role "$OP" "$APP"
laboc delete sa "$OP" "$APP"
Data latihan
laboc delete cm "$CM"
laboc delete secret "$SEC"

Biarkan saldo-api tetap berjalan.
Hapus resource percobaan
Gunakan nama yang dibuat dari RUN di terminal semula. Periksa kembali nilai OP dan APP sebelum menghapus resource.
Pod dan izin
laboc delete pod "$OP" "$APP"
laboc delete role "$OP" "$APP"
laboc delete sa "$OP" "$APP"
Data latihan
laboc delete cm "$CM"
laboc delete secret "$SEC"

Biarkan saldo-api tetap berjalan.
`````
