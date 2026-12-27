# Panduan lab Sesi 13: Helm Charts, Application Management & Autoscaling

Helm adalah package manager Kubernetes. Helm menggunakan chart (paket template YAML) dan values (nilai konfigurasi) untuk menghasilkan manifest Kubernetes. Setiap instalasi menjadi sebuah release. Helm mencatat riwayat perubahan release sehingga kita bisa melakukan upgrade dan rollback.

Pada praktik ini, COLOR pada API cek saldo berubah dari blue menjadi green, lalu kembali ke blue dengan rollback. Setelah itu, HPA (Horizontal Pod Autoscaler) menambah atau mengurangi replika berdasarkan pemakaian CPU.

## 1. Persiapan di Web Terminal Sandbox

Gunakan project Sandbox milik sendiri. Siapkan Bash, Helm 3, oc, jq, curl, serta sha256sum atau shasum untuk checker. Instruktur menyediakan image Spring Boot **saldo:1.0** dengan endpoint /health pada port 8080, dan Secret **saldo-secret** berisi key TESTKEY fiktif yang tidak kosong. HPA memerlukan metrik CPU, kuota untuk dua Pod, izin HPA/exec serta GNU timeout pada Web Terminal dan container (di macOS, GNU gtimeout juga diterima).

Jika `timeout --version` di container tidak menampilkan GNU coreutils, gunakan [image uji yang disiapkan instruktur](README.md#image-uji-hpa-untuk-instruktur).

Jika akun belum siap atau izin HPA/exec dibatasi, ikuti demo instruktur. Jangan mengulang percobaan tanpa memahami penyebabnya.

Ambil seluruh folder (chart, helper, checker, dan panduan), bukan hanya checker. Jalankan dari Web Terminal:

```bash
# Jika belum pernah clone:
git clone https://github.com/malikalr-dk/openshift-lab-student.git "$HOME/openshift-lab-student"
```

Jika sudah punya clone tersebut, periksa dahulu apakah ada perubahan lokal:

```bash
git -C "$HOME/openshift-lab-student" status --short
```

**Hanya jika hasil status kosong**, perbarui salinan:

```bash
git -C "$HOME/openshift-lab-student" pull --ff-only
```

Jika ada perubahan lokal atau pull gagal, minta bantuan instruktur. Jika Git tidak tersedia, minta instruktur menyediakan seluruh salinan folder sesi-13 yang tepercaya; mengunduh satu checker saja tidak cukup untuk praktik ini.

```bash
cd ~/openshift-lab-student/sesi-13
source ./siapkan-lab.sh
```

Script memeriksa project aktif, izin dasar, Secret latihan, dan digest image dari ImageStreamTag saldo:1.0 atau tag yang ditentukan instruktur lewat SALDO_IMAGE_TAG. Script menyiapkan direktori kerja baru di dalam home, menyalin chart dan helper, lalu mengisi variabel berikut dalam terminal yang sama:

- NS: project latihan.
- R: nama release baru dalam format saldo-h13-angka-angka.
- IMAGE: referensi image dengan digest sha256.
- LAB: direktori kerja baru yang berisi chart ./saldo, helper dan checker.

Belum ada resource baru di cluster pada langkah ini. Jika setup gagal, jangan lanjutkan. Gunakan terminal Bash, project, dan release yang sama sepanjang praktik. Jangan menjalankan setup lagi di tengah latihan. Jangan bagikan token, isi Secret, atau kredensial.

## 2. Baca chart sebelum install

```bash
cat saldo/Chart.yaml
cat saldo/values.yaml
helm lint ./saldo
helm template "$R" ./saldo -n "$NS"
```

Chart version adalah 0.1.0 dan appVersion adalah 1.0. Values memuat image yang dipin ke digest, color: blue dan autoscaling: false. Template Deployment memakai nama release dan label instance yang juga dipakai Service. COLOR berasal dari values dan disimpan sebagai env pada Pod, sedangkan TESTKEY berasal dari Secret saldo-secret yang sudah ada. Isi Secret tidak dimasukkan ke dalam chart atau nilai release.

Saat autoscaling belum aktif, hasil render hanya terdiri dari Deployment dan Service. Chart sengaja tidak mengisi spec.replicas agar HPA dapat mengaturnya nanti. Render lokal belum membuktikan izin, kuota, atau image dapat ditarik oleh cluster.

Buka file template yang sudah disediakan untuk memahami hubungan antara chart, values, dan manifest. Jangan menulis ulang YAML untuk praktik utama.

## 3. Install release (revisi 1)

```bash
helm install "$R" ./saldo -n "$NS" --wait --timeout 4m
bash ./cek-saldo.sh
helm history "$R" -n "$NS"
bash ./cek-sesi13.sh install "$R"
```

Contoh kondisi yang diharapkan: deployment READY 1/1, revision 1 berstatus deployed, respons /health UP-blue-true. Helper cek-saldo membuka port-forward sementara pada loopback lokal, menguji /health, dan menutupnya kembali. Respons true hanya menunjukkan TESTKEY terisi, bukan bahwa koneksi database bekerja.

Simpan hasil checker tahap install sebelum upgrade. Bila operasi Helm gagal, berhenti dan minta instruktur memeriksa riwayat Helm dan Events. Jangan mencoba upgrade berulang secara sembarangan karena checker memeriksa revisi yang tepat.

## 4. Upgrade COLOR (revisi 2)

```bash
helm upgrade "$R" ./saldo -n "$NS" --set-string color=green --wait --timeout 4m
bash ./cek-saldo.sh
helm history "$R" -n "$NS"
bash ./cek-sesi13.sh upgrade "$R"
```

Contoh kondisi yang diharapkan: revision 2, respons UP-green-true. Nilai color pada file values.yaml lokal tetap blue; opsi --set-string mengesampingkan nilai itu ketika release di-upgrade. Image digest tetap sama.

Opsional, periksa perubahan nilai dan referensi image:

```bash
helm get values "$R" -n "$NS" --all
oc -n "$NS" get deploy "$R" -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

Simpan hasil checker tahap upgrade sebelum rollback.

## 5. Rollback ke revisi 1 (hasilnya revisi 3)

Periksa history. Pastikan revisi 1 memang berisi konfigurasi awal.

```bash
helm history "$R" -n "$NS"
helm rollback "$R" 1 -n "$NS" --wait --timeout 4m
bash ./cek-saldo.sh
helm history "$R" -n "$NS"
bash ./cek-sesi13.sh rollback "$R"
```

Contoh kondisi yang diharapkan: revisi 3 mencatat rollback ke 1, respons UP-blue-true. Rollback membuat revisi baru berdasarkan konfigurasi lama. Secret di luar chart dan data database tidak ikut dipulihkan.

## 6. Aktifkan HPA (revisi 4)

Tunggu rollout stabil dengan satu Pod Ready. Periksa CPU; bila metrik atau izin tidak tersedia, laporkan keterbatasan tersebut dan ikuti perhitungan/demonstrasi instruktur.

```bash
bash ./cek-prasyarat-hpa.sh
helm template "$R" ./saldo -n "$NS" --set autoscaling=true
helm upgrade "$R" ./saldo -n "$NS" --set autoscaling=true --wait --timeout 4m
oc -n "$NS" get hpa "$R"
oc -n "$NS" describe hpa "$R"
```

Jangan lanjutkan upgrade apabila preflight belum sesuai. Preflight membaca metrik dan ResourceQuota untuk satu Pod tambahan; kapasitas ini tidak menjamin scheduling.

HPA menargetkan CPU utilization 50% dari CPU request 100m, dengan minimum satu dan maksimum dua replika. CPU limit tetap 500m. Stabilization window untuk scale down adalah 60 detik.

Setelah TARGETS menampilkan angka, HPA current dan desired satu serta Deployment READY 1/1, simpan hasil awal:

```bash
bash ./cek-sesi13.sh hpa "$R"
```

Jangan lanjutkan beban CPU bila checker hpa belum Lulus. Jangan menjalankan upgrade lagi untuk menyelesaikan masalah scaling: revisi Helm harus tetap 4.

## 7. Amati scale up

Jalankan hanya setelah checker hpa Lulus dan instruktur mengizinkan beban CPU pada Pod latihan.

```bash
bash ./uji-cpu.sh
```

Helper memeriksa project, release, HPA, image, CPU request/limit, dan Pod Ready milik ReplicaSet Deployment itu. Helper menjalankan beban CPU dengan GNU timeout **maksimal 90 detik** pada satu container api, mencetak status HPA/Deployment saat beban berjalan, lalu memeriksa apakah dua replika siap. Tidak ada trafik ke API dan tidak ada perubahan jumlah replika manual. Uji dilakukan satu kali untuk release ini; bila terinterupsi, jangan mengulang beban karena proses remote mungkin masih berjalan sampai timeout.

**Jika helper mengonfirmasi dua replika siap**, segera jalankan:

```bash
bash ./cek-sesi13.sh scale "$R"
oc -n "$NS" describe hpa "$R"
helm history "$R" -n "$NS"
```

Checker scale juga memerlukan Event SuccessfulRescale baru setelah tahap hpa. Simpan hasil ketika dua replika siap. Jika helper atau checker belum sesuai, catat status HPA, Deployment, dan Events, hentikan tahap ini, dan minta bantuan instruktur. Sandbox mungkin belum memiliki metrik, atau kuota/scheduling/readiness dapat menunda Pod kedua. Jangan membuat replika secara manual dan jangan mengulang upgrade atau beban untuk mengejar skor.

## 8. Amati scale down

Jalankan hanya setelah checker scale Lulus:

```bash
bash ./pantau-down.sh
```

Helper memantau hingga satu replika siap dengan maksimal 20 pemeriksaan dan jeda 10 detik, ditambah waktu panggilan API tanpa mengubah resource. CPU turun tidak berarti HPA langsung menurunkan replika: stabilization window mempertimbangkan rekomendasi selama 60 detik terakhir. Jika target/current replika sudah satu dan Deployment READY 1/1, simpan hasil:

```bash
bash ./cek-sesi13.sh down "$R"
oc -n "$NS" describe hpa "$R"
bash ./cek-saldo.sh
helm history "$R" -n "$NS"
```

Checker down memerlukan Event SuccessfulRescale baru ke satu replika. Jika kondisi belum sesuai, catat hasil sebenarnya. Jangan mengklaim lulus sebelum pemeriksaan berhasil.

## 9. Bukti dan diskusi

Jalankan checker setiap tahap saat kondisi yang sesuai tercapai. Simpan hasil aktual, jangan menjumlahkan skor kumulatif antar tahap.

| Tahap | Kondisi yang diharapkan | Skor otomatis kumulatif |
|---|---|---:|
| install | Helm revisi 1, blue | 10/80 |
| upgrade | Helm revisi 2, green | 20/80 |
| rollback | Helm revisi 3, blue | 40/80 |
| hpa | Helm revisi 4, HPA 1 dan Deployment 1/1 Ready | 50/80 |
| scale | HPA dan Deployment 2, event rescale baru | 70/80 |
| down | HPA dan Deployment 1, event rescale baru | 80/80 |

Enam tahap checker bergantung pada catatan sebelumnya, release yang sama, dan Deployment/HPA yang sama. Jika terminal baru membuat state checker hilang, laporkan ke instruktur. Checker juga memverifikasi respons /health dari satu backend melalui port-forward lokal sementara. Helper cek-saldo tetap berguna untuk pengamatan terpisah. Penilaian diskusi tim tetap 20 poin: jelaskan revisi setelah rollback (10) dan cocokkan event HPA dengan perubahan replika (10).

Diskusi: mengapa riwayat release tetap pada revisi 4 saat jumlah Pod berubah? Cocokkan event HPA dan perubahan target replika dengan perintah helm history. Jika angka CPU turun, kapan HPA boleh mengurangi replika? Gunakan bukti hasil praktik, bukan angka simulasi sebagai hasil observasi.

## 10. Pembersihan

Pastikan proses uji CPU sudah berhenti (timeout remote maksimal 90 detik, jangan lanjut apabila masih berjalan). Simpan bukti. Periksa project dan release:

```bash
bash ./cek-lab.sh
helm list -n "$NS"
```

Jika helper berhasil memverifikasi resource milik release latihan, jalankan **hanya untuk release R tersebut**:

```bash
helm uninstall "$R" -n "$NS" --wait --timeout 4m
helm list -n "$NS"
oc -n "$NS" get "deploy/$R" "svc/$R" "hpa/$R" --ignore-not-found
```

Jangan menghapus saldo-api, saldo-secret, image, atau resource sesi sebelumnya. Jika install gagal sebagian atau kepemilikan resource tidak sesuai, minta instruktur meninjau resource dahulu. File latihan di LAB tetap tersedia untuk ditinjau.

## Referensi

- [Chart siap pakai](saldo/Chart.yaml) dan [values](saldo/values.yaml).
- [Referensi manual opsional](Referensi-Manual.md), untuk mempelajari cara menulis manifest/fungsi sendiri. Jangan mencampur langkahnya dengan praktik utama.
- Checker terbaru tersedia sebagai [cek-sesi13.sh](cek-sesi13.sh). Gunakan salinan checker terbaru yang disiapkan dalam LAB; jangan gunakan salinan lama.
- [Helm 3: Charts](https://helm.sh/docs/v3/topics/charts/), [Using Helm](https://helm.sh/docs/v3/intro/using_helm/)
- [Kubernetes: Resource Management for Pods](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/), [Horizontal Pod Autoscaling](https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/)
