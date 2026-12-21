# Panduan lab sesi 7: Network Policy, Firewall & Connectivity Troubleshooting


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi7.sh`. Simpan sebagai `~/cek-sesi7.sh`. Web Terminal tidak perlu Python.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
TCP
NetworkPolicy
Tujuan sesi
Anda akan menguji koneksi dari satu Pod sebelum, selama, dan setelah NetworkPolicy membatasi aksesnya.
Fokus latihan
Isolasi koneksi keluar dari satu Pod dan diagnosis gangguan akses API
Sebelum mulai
Pastikan saldo-api siap dan Service membuka port 8080. Catat ClusterIP-nya.
Pemeriksaan awal
Periksa izin membuat NetworkPolicy. Gunakan hanya project Sandbox Anda.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi7.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Gunakan satu project latihan per kelompok, Bash interaktif, dan sesi oc yang sudah masuk. Instruktur menyiapkan saldo-api dari sesi sebelumnya dengan /health melalui HTTP, ClusterIP IPv4, targetPort 8080, dan plugin jaringan yang menerapkan NetworkPolicy. Gunakan project tanpa proxy perantara atau service mesh untuk contoh ini.

oc project
NS=$(oc project -q)
oc -n "$NS" get svc saldo-api
oc -n "$NS" get endpointslices -l kubernetes.io/service-name=saldo-api -o yaml
oc -n "$NS" get networkpolicy
oc -n "$NS" auth can-i create pods --subresource=exec
for resource in pods networkpolicies.networking.k8s.io
do
  for action in create delete
  do
    oc -n "$NS" auth can-i "$action" "$resource"
  done
done

Pastikan project sesuai alokasi, ada endpoint dengan conditions.ready bernilai true dan hasil cek izin semuanya yes. Jika akses kurang, gunakan demonstrasi instruktur. Jalankan seluruh praktik dalam terminal yang sama.

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/

`````

## Slide 4

`````text
Panduan praktik
Urutan Pemeriksaan Lab
TCP
NetworkPolicy
Sebelum isolasi
Setelah cek-saldo menerima HTTP 200 dari ClusterIP, jalankan
bash ~/cek-sesi7.sh awal
Saat isolasi
Ketika isolasi-cek aktif dan koneksi timeout, jalankan
bash ~/cek-sesi7.sh tengah
Setelah isolasi
Hapus hanya isolasi-cek, lalu jalankan
bash ~/cek-sesi7.sh akhir
Gunakan Pod cek-saldo yang sama. Simpan hasil setiap tahap sebelum melanjutkan.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi7.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Kapan checker dijalankan?
Sebelum isolasi
Setelah cek-saldo menerima HTTP 200 dari ClusterIP, jalankan
bash ~/cek-sesi7.sh awal
Saat isolasi
Ketika isolasi-cek aktif dan koneksi timeout, jalankan
bash ~/cek-sesi7.sh tengah
Setelah isolasi
Hapus hanya isolasi-cek, lalu jalankan
bash ~/cek-sesi7.sh akhir
Gunakan Pod cek-saldo yang sama. Simpan hasil setiap tahap sebelum melanjutkan.
`````

## Slide 6

`````text
Peta komunikasi
Jalur Koneksi ke saldo-api
WAF
Firewall
1   Sumber
Pod cek-saldo membuka koneksi dari project latihan.
2   Tujuan
Service saldo-api meneruskan trafik ke Pod yang siap.
3   Protokol dan port
Klien mengirim GET /health melalui TCP port 8080.
Catat sumber, tujuan, protokol, port tujuan, dan waktu uji agar tim lain bisa menelusuri koneksi.
Tulis satu baris catatan contoh dengan waktu beserta zona waktunya. Bedakan port sementara milik klien dari port tujuan 8080. Tampilkan konfigurasi Service.

oc -n "$NS" get svc saldo-api -o yaml
oc -n "$NS" get pods -o wide --show-labels

Cocokkan spec.selector dengan label pod, lalu baca port dan targetPort. Keduanya 8080 pada contoh ini. Panduan pemeriksaan Service tersedia di https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/
`````

## Slide 9

`````text
Pemeriksaan awal
Uji Koneksi Internal
WAF
Firewall
Gunakan alamat IP yang sama selama percobaan agar hasilnya tidak bergantung pada DNS.
1   Klien
Buat Pod cek-saldo dengan curl.
2   ClusterIP
Catat IP Service saldo-api.
3   Endpoint
Periksa Pod tujuan dan port 8080.
4   Respons
Hasil yang diharapkan adalah HTTP 200 dari /health.
Jika uji awal gagal, periksa jalur yang ada sebelum menambahkan kebijakan baru.
Jalankan bash ~/cek-sesi7.sh awal sebelum membuat policy.

Pastikan nama dan label berikut belum dipakai. Jika ada objek yang cocok, hentikan praktik dan gunakan project latihan lain.

oc -n "$NS" get pod cek-saldo --ignore-not-found
oc -n "$NS" get pods -l lab=cek-saldo
oc -n "$NS" get networkpolicy isolasi-cek --ignore-not-found

Gunakan image yang disetujui instruktur dan menyediakan curl serta sleep. Contoh berikut memerlukan akses ke registry Red Hat. Instruktur dapat mengganti IMG dengan digest image yang telah disiapkan di registry pelatihan.

IMG=registry.access.redhat.com/ubi9/ubi:latest
oc -n "$NS" run cek-saldo --image="$IMG" --restart=Never --labels=lab=cek-saldo --command -- sleep 7200
oc -n "$NS" wait --for=condition=Ready pod/cek-saldo --timeout=120s
oc -n "$NS" exec cek-saldo -- curl --version
IP=$(oc -n "$NS" get svc saldo-api -o jsonpath='{.spec.clusterIP}')
echo "$IP"

Pastikan IP berupa IPv4. Definisikan fungsi berikut sekali di Bash.

uji_saldo() {
  date -u
  oc -n "$NS" exec cek-saldo -- curl -sS --noproxy '*' --connect-timeout 3 --max-time 6 -o /dev/null -w 'HTTP %{http_code} connect=%{time_connect}\n' "http://$IP:8080/health"
}
uji_saldo

Catat hasil. Setiap pemanggilan membuka koneksi baru. Jika uji gagal, periksa endpoint dan kebijakan awal. Hapus pod buatan sendiri dengan oc -n "$NS" delete pod cek-saldo jika praktik dihentikan. Opsi curl dijelaskan di https://curl.se/docs/manpage.html

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/
`````

## Slide 13

`````text
Kebijakan awal
Pod Selector dan Izin Egress
Egress
Ingress
Sebelum membuat policy, periksa aturan yang sudah ada. Hanya Pod cek-saldo yang boleh memiliki label lab=cek-saldo.
Pemeriksaan di terminal dan contoh YAML
oc get networkpolicy
oc get pods -l lab=cek-saldo

# Contoh bagian spec pada policy isolasi-cek
podSelector: {matchLabels: {lab: cek-saldo}}
policyTypes: [Egress]
egress: []
Izin egress dari policy lain tetap berlaku. Pastikan ingress API mengizinkan akses dari klien.
Jalankan pemeriksaan ini sebelum membuat kebijakan.

oc -n "$NS" get networkpolicy allow-same-namespace -o yaml
oc -n "$NS" get networkpolicy -o yaml
oc -n "$NS" get pods -l lab=cek-saldo --show-labels

Pada aturan ingress, cari from dengan podSelector kosong tanpa namespaceSelector untuk sumber dari namespace yang sama. Periksa pula selector tujuan dan batasan port. Jika aturan egress lain mengizinkan tujuan, gunakan project yang cocok atau bahas perbedaan hasil. Biarkan aturan bawaan tetap utuh.

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/
`````

## Slide 15

`````text
Praktik OpenShift
Penerapan Policy isolasi-cek
Egress
Ingress
1   Pastikan
Uji awal menghasilkan HTTP 200.
2   Buat
Buat kebijakan isolasi-cek.
3   Periksa
Pastikan hanya cek-saldo yang terpilih.
4   Uji ulang
Jalankan uji_saldo ke IP yang sama.
Simpan hasil aktual beserta waktunya, termasuk jika koneksi masih berhasil.
Sebelum menghapus policy, jalankan bash ~/cek-sesi7.sh tengah. Gunakan langkah cleanup di sini hanya jika lab dihentikan.

Lanjutkan hanya jika label unik dan kondisi awal sudah sesuai. Gunakan create agar objek lama tidak tertimpa.

oc -n "$NS" create -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: isolasi-cek
spec:
  podSelector:
    matchLabels:
      lab: cek-saldo
  policyTypes:
    - Egress
  egress: []
YAML

oc -n "$NS" describe networkpolicy isolasi-cek
oc -n "$NS" get pods -l lab=cek-saldo
sleep 5
uji_saldo

Penerapan kebijakan bisa tertunda. Jika masih mendapat 200, tunggu sebentar dan ulangi. Periksa label, gabungan izin, dan dukungan plugin bila 200 tetap muncul. Jika demonstrasi dihentikan, hapus hanya objek yang berhasil dibuat dalam percobaan ini.

oc -n "$NS" delete networkpolicy isolasi-cek
oc -n "$NS" delete pod cek-saldo

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/
`````

## Slide 16

`````text
Interpretasi hasil
Gejala Gangguan Koneksi
Egress
Ingress
Connect timeout
Batas waktu habis saat membuka koneksi. Periksa izin dan jalur paket.
Connection refused
Klien menerima penolakan saat membuka koneksi. Periksa port dan proses yang mendengarkan.
HTTP 403
Ada pihak yang merespons lewat HTTP. Periksa log aplikasi dan perantara yang dilewati.
Catat tahap kegagalan sebelum menentukan tim yang perlu dilibatkan.
Pada pengujian HTTP langsung, curl dapat menulis 000 jika belum menerima status HTTP. Angka itu bukan kode HTTP dari server. Kode keluar 28 bisa muncul saat membuka koneksi atau menunggu transfer. Baca pesan lengkap dan waktu connect. Jika perlu lihat tahapan dengan perintah ini, hanya untuk /health tanpa autentikasi di lab.

oc -n "$NS" exec cek-saldo -- curl -v --noproxy '*' --connect-timeout 3 --max-time 6 "http://$IP:8080/health"

Cari apakah ada baris Connected to sebelum batas waktu habis. Rincian di https://curl.se/docs/manpage.html

AWS   /   What is AWS WAF?
https://docs.aws.amazon.com/waf/latest/developerguide/what-is-aws-waf.html
`````

## Slide 18

`````text
Uji pemulihan
Pemulihan Akses API
Wireshark
DNS
Simpan hasil tahap tengah terlebih dahulu. Hapus isolasi-cek, lalu jalankan tahap akhir saat cek-saldo masih ada.
Saat isolasi aktif
Jika curl melaporkan connect timeout, periksa lagi endpoint dan label klien sebelum menghapus kebijakan.
Setelah pencabutan
Jalankan uji_saldo. Jika HTTP 200 kembali, bandingkan ketiga hasil dan periksa perubahan lain selama uji.
Cocokkan waktu timeout dengan waktu penerapan policy. Pastikan tidak ada perubahan lain selama pengujian.
oc -n "$NS" get endpointslices -l kubernetes.io/service-name=saldo-api -o yaml
oc -n "$NS" get pods -l lab=cek-saldo -o wide
oc -n "$NS" delete networkpolicy isolasi-cek
sleep 5
uji_saldo

Jika endpoint stabil dan tidak ada perubahan lain, pola tersebut mendukung dugaan kuat bahwa isolasi egress menyebabkan kegagalan di lab. Jika akses belum pulih, ulangi setelah propagasi, periksa lagi IP Service, kondisi pod, dan kebijakan tersisa. Jangan menghapus aturan lain untuk mengejar hasil contoh.

Kubernetes   /   Network Policies
https://kubernetes.io/docs/concepts/services-networking/network-policies/
`````

## Slide 19: TCP Handshake di Sisi Klien

Baca urutan paket dari atas ke bawah. Panah menunjukkan arah paket yang terlihat di sisi klien.

```text
Koneksi normal                   Contoh koneksi timeout
Klien :49152   Tujuan :8080       Klien :49152   Tujuan :8080
     ── SYN ──────►                   ── SYN ──────►   0,00 dtk
     ◄─ SYN-ACK ───                   SYN-ACK tidak terlihat
     ── ACK ──────►                   ── SYN ulang ►   1,02 dtk
```

Pada contoh timeout, klien mengirim ulang SYN tanpa balasan SYN-ACK yang terlihat dalam cuplikan. Pengamatan ini belum menunjukkan di mana paket hilang. Bandingkan dengan hasil `curl` sebelum, saat, dan setelah NetworkPolicy aktif.

## Slide 20: Analisis Paket di Wireshark

Demo instruktur ini opsional. Jika tersedia file `.pcap` sintetis, buka dengan **File > Open** dan masukkan filter di bilah **Display Filter**:

- `tcp.port == 8080` menampilkan paket TCP ke dan dari port 8080.
- `tcp.port == 8080 && tcp.flags.syn == 1` menampilkan SYN dan SYN-ACK. Periksa arah paket dan flag ACK untuk membedakan keduanya.

Kalau tidak ada file, gunakan ilustrasi slide 19. Peserta tidak perlu memasang Wireshark atau mengambil trafik produksi. Praktik peserta tetap menggunakan `curl` dan NetworkPolicy di Sandbox.

## Slide 22

`````text
Lab kelompok · 35 menit
Diagnosis DNS dan Koneksi TCP
TCP
NetworkPolicy
Laporan
Koneksi ke ClusterIP sempat timeout saat isolasi aktif. Rekan Anda menduga DNS cluster bermasalah.
Uji ulang
Sesudah isolasi dicabut, akses /health dua kali dari cek-saldo. Gunakan nama Service lalu ClusterIP.
Tugas kelompok
Tentukan uji mana yang memerlukan DNS. Jelaskan apakah gangguan DNS bisa menjelaskan timeout ke alamat IP.
Biarkan Pod cek-saldo tetap berjalan sampai kedua uji selesai.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Uji langsung ke ClusterIP melewati DNS. Pola berhasil, timeout, lalu berhasil lagi mendukung dugaan isolasi egress jika kondisi lain tetap. Satu paket SYN tanpa balasan belum mengidentifikasi penyebab.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Pengujian Nama Service dan ClusterIP
TCP
NetworkPolicy
Gunakan Pod, port, dan path yang sama untuk kedua permintaan. Catat pesan kesalahan jika salah satunya gagal.
OpenShift Web Terminal
IP=$(oc get svc saldo-api -o jsonpath='{.spec.clusterIP}')
for host in saldo-api "$IP"; do
  oc exec cek-saldo -- curl -i --noproxy '*' --max-time 6 "http://$host:8080/health"
done
Bandingkan hasil ini dengan uji ke ClusterIP saat isolasi masih aktif.
Uji langsung ke ClusterIP melewati DNS. Pola berhasil, timeout, lalu berhasil lagi mendukung dugaan isolasi egress jika kondisi lain tetap. Satu paket SYN tanpa balasan belum mengidentifikasi penyebab.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi7.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Resolusi DNS dan Connection Timeout
TCP
NetworkPolicy
Gunakan pesan curl untuk membedakan kegagalan mencari alamat dari kegagalan membuka koneksi.
Nama gagal, IP berhasil
Jika curl menampilkan Could not resolve host, periksa nama Service, namespace klien dan akses ke DNS.
ClusterIP timeout
Permintaan ke IP langsung tidak memerlukan pencarian nama Service. Periksa endpoint serta aturan egress dan ingress.
Uji langsung ke ClusterIP melewati DNS. Pola berhasil, timeout, lalu berhasil lagi mendukung dugaan isolasi egress jika kondisi lain tetap. Satu paket SYN tanpa balasan belum mengidentifikasi penyebab.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
TCP
NetworkPolicy
Jalankan tahap terakhir setelah menghapus isolasi-cek. Gunakan Pod klien yang sama untuk ketiga tahap.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi7.sh akhir

Lulus. Klien cek-saldo mendapat HTTP 200. Skor tahap ini 20/80.
Lulus. Setelah isolasi-cek, klien timeout. Skor otomatis 60/80.
Lulus. Setelah isolasi-cek dihapus, klien mendapat HTTP 200 lagi. Skor otomatis 80/80.
Cocokkan hasil awal, tengah dan akhir. Catat jika ada aturan lain yang juga memilih klien.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi7.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
Uji langsung ke ClusterIP melewati DNS. Pola berhasil, timeout, lalu berhasil lagi mendukung dugaan isolasi egress jika kondisi lain tetap. Satu paket SYN tanpa balasan belum mengidentifikasi penyebab.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
TCP
NetworkPolicy
Tahap
Poin
Kriteria
Akses awal
20
Sebelum isolasi, cek-saldo menerima HTTP 200 dari ClusterIP saldo-api.
Isolasi
60
Saat isolasi, koneksi timeout dengan kode curl 28 (40). Setelah aturan dihapus, HTTP 200 kembali (20).
Diskusi tim
20
Jelaskan peran DNS (10) dan tunjukkan hubungan perubahan policy dengan hasil uji (10).
Simpan hasil tiga tahap dan perbandingan akses dengan nama dan IP.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Uji langsung ke ClusterIP melewati DNS. Pola berhasil, timeout, lalu berhasil lagi mendukung dugaan isolasi egress jika kondisi lain tetap. Satu paket SYN tanpa balasan belum mengidentifikasi penyebab.
`````

## Slide 27

`````text
Setelah praktik
Pembersihan Pod Klien
TCP
NetworkPolicy
Pastikan hasil tahap akhir sudah tersimpan. Gunakan project tempat Anda membuat klien.
Periksa policy
Jalankan oc get networkpolicy. Pastikan isolasi-cek sudah hilang. Biarkan aturan bawaan project tetap ada.
Hapus klien
oc delete pod cek-saldo

Pertahankan Service dan Deployment saldo-api.
Hapus Pod klien
Pastikan hasil tahap akhir sudah tersimpan. Gunakan project tempat Anda membuat klien.
Periksa policy
Jalankan oc get networkpolicy. Pastikan isolasi-cek sudah hilang. Biarkan aturan bawaan project tetap ada.
Hapus klien
oc delete pod cek-saldo

Pertahankan Service dan Deployment saldo-api.
`````
