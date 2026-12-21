# Panduan lab sesi 9: Oracle Integration, Database Backup & Recovery


**Checker:** checker sesi ini ada di folder yang sama, file `cek-sesi9.sh`. Simpan sebagai `~/cek-sesi9.sh`. Web Terminal tidak perlu Python.

## Kesiapan project untuk latihan Oracle

Sebelum praktik, instruktur memeriksa setiap project yang dipakai: Deployment dan Service oracle, koneksi LABAPP ke FREEPDB1, saldo-jdbc beserta konfigurasi dan Secret yang sesuai, izin pods/exec dan deployment/scale, SQL*Plus serta expdp dan impdp di terminal klien, direktori LAB_DP yang dapat ditulis, dan /tmp/verify.sql yang dapat dibaca di Pod Oracle. Jika ada yang belum siap, jalankan sebagai demo, bukan praktik mandiri atau hasil penilaian terverifikasi.

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Oracle
JDBC
Tujuan sesi
Anda akan memeriksa koneksi JDBC, lalu membandingkan tabel sumber dengan hasil impor Oracle Data Pump.
Fokus latihan
Verifikasi koneksi JDBC dan pemulihan satu tabel latihan dengan Oracle Data Pump
Akses database
Gunakan saldo-jdbc dan Oracle yang disiapkan instruktur. Pastikan akun LABAPP terhubung ke FREEPDB1.
Pemeriksaan awal
Siapkan SQL*Plus, expdp, impdp dan verify.sql. Jalankan perintah itu di terminal klien Oracle yang disediakan instruktur, apa pun OS laptop peserta. Nama host oracle hanya berlaku di jaringan tempat Service oracle tersedia. Praktik mandiri hanya jika Oracle dan saldo-jdbc sudah disiapkan di project latihan, LABAPP bisa masuk ke FREEPDB1, serta LAB_DP dan /tmp/verify.sql sudah diperiksa instruktur. Jika belum siap, ikuti demo dan tandai tahap terkait belum terverifikasi.
Buka terminal klien dari Web Terminal: `oc exec -it deploy/oracle -- bash -lc 'export ORACLE_HOME=/opt/oracle/product/26ai/dbhomeFree; export PATH=$ORACLE_HOME/bin:$PATH; exec bash'`. Perintah `sqlplus`, `expdp`, dan `impdp` di panduan ini dijalankan di shell itu.
Unduh checker dan panduan lab
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi9.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.

Gunakan saldo-jdbc sebagai salinan khusus latihan dari saldo-api. Pastikan namanya belum dipakai. Sediakan image yang memiliki Spring JDBC, driver Oracle, dan runner di catatan bagian koneksi. Jangan mengubah Deployment saldo-api milik sesi 4. Gunakan kembali oracle-config, oracle-secret dan Service oracle dari sesi 8.

Gunakan project latihan yang telah disiapkan dengan Deployment saldo-jdbc dan Service oracle. Jika belum tersedia, hentikan tahap JDBC dan minta instruktur menyiapkannya.
Di terminal OpenShift, jalankan
oc project
oc get deploy saldo-jdbc
oc get svc oracle
oc get endpointslice -l kubernetes.io/service-name=oracle -o yaml
Periksa port Service, alamat backend, dan kondisi ready. Hentikan praktik bila project keliru. Peserta memerlukan izin untuk memperbarui Deployment, mengubah jumlah replika, serta membaca log.

Spring Boot   /   SQL Databases
https://docs.spring.io/spring-boot/reference/data/sql.html

`````

## Slide 6

`````text
Konfigurasi Spring Boot
Konfigurasi dan Kredensial Oracle
JDBC
Spring Boot
ConfigMap oracle-config
SPRING_DATASOURCE_URL berisi alamat JDBC yang mengarah ke FREEPDB1.
Secret oracle-secret
SPRING_DATASOURCE_USERNAME berisi LABAPP. SPRING_DATASOURCE_PASSWORD menyimpan kata sandi akun latihan.
Spring Boot membaca alamat dan kredensial dari tiga variabel lingkungan saat aplikasi dimulai.
Instruktur menyediakan oracle-secret dengan tepat dua key tersebut lewat mekanisme pengelolaan Secret di lab. Jangan cetak nilainya. Buat ConfigMap baru jika belum tersedia.
oc create configmap oracle-config --from-literal=SPRING_DATASOURCE_URL=jdbc:oracle:thin:@//oracle:1521/FREEPDB1
oc get configmap oracle-config -o jsonpath='{.data.SPRING_DATASOURCE_URL}'
Tetap gunakan saldo-config dan saldo-secret untuk /health. Pisahkan key Oracle agar tidak saling menimpa. Batasi akses baca Secret dan akses untuk membuat Pod yang dapat memakainya.
https://kubernetes.io/docs/concepts/configuration/secret/

Spring Boot   /   SQL Databases
https://docs.spring.io/spring-boot/reference/data/sql.html
`````

## Slide 7

`````text
Praktik koneksi
Query ID 42 dari saldo-jdbc
JDBC
Spring Boot
Gunakan tabel SALDO_LAB berisi satu baris fiktif. Aplikasi mencari catatan sandbox dan membaca ID-nya.
Siapkan tabel
Instruktur memasukkan ID 42 dan catatan sandbox, lalu menjalankan COMMIT agar aplikasi dapat membaca baris itu.
Jalankan saldo-jdbc
Pasang kedua sumber konfigurasi Oracle di Deployment. Jalankan satu replika dan periksa log Pod baru.
Di terminal klien, instruktur masuk sebagai pemilik schema latihan. Ketik kata sandi hanya di prompt.
sqlplus -L LABAPP@//oracle:1521/FREEPDB1
SHOW USER
SHOW CON_NAME
SELECT object_name FROM user_objects WHERE object_name IN ('SALDO_LAB','SALDO_UJI');
Lanjutkan hanya jika pengguna dan PDB sesuai dan kedua nama belum digunakan.
CREATE TABLE saldo_lab (id NUMBER, catatan VARCHAR2(30));
INSERT INTO saldo_lab VALUES (42,'sandbox');
COMMIT;
EXIT
Pada Deployment latihan yang masih berskala nol, pasang referensi ke sumber konfigurasi.
oc set env deployment/saldo-jdbc --from=configmap/oracle-config
oc set env deployment/saldo-jdbc --from=secret/oracle-secret
oc scale deployment/saldo-jdbc --replicas=1
oc rollout status deployment/saldo-jdbc --timeout=120s
oc logs deployment/saldo-jdbc --tail=100 | grep JDBC_CHECK
Jika instruktur telah menyiapkan baris, periksa isinya sebelum melanjutkan dan lewati pembuatan tabel serta INSERT.

Spring Boot   /   SQL Databases
https://docs.spring.io/spring-boot/reference/data/sql.html
`````

## Slide 14

`````text
Praktik ekspor
Ekspor Tabel dengan expdp
expdp
Data Pump
1   Sumber
Catat satu baris (42, sandbox).
2   Direktori
Gunakan objek direktori LAB_DP.
3   Ekspor
Buat file saldo09.dmp di server.
4   Log
Cari SALDO_LAB dan jumlah baris ekspor.
Periksa status akhir job dan setiap error sebelum memakai file dump.
DBA menyiapkan objek DIRECTORY LAB_DP di FREEPDB1 yang mengarah ke direktori khusus di server Oracle. Proses Oracle perlu akses sistem berkas. Untuk lab terisolasi ini LABAPP membutuhkan CREATE SESSION, CREATE TABLE, kuota tablespace, serta READ dan WRITE pada LAB_DP. Di produksi pisahkan wewenang ekspor dari akun aplikasi. Pastikan nama file dump dan log belum dipakai di direktori.
Di SQL*Plus sebagai LABAPP, jalankan
SELECT COUNT(*) FROM saldo_lab;
SELECT id, catatan FROM saldo_lab;
EXIT
Dari shell terminal klien, masukkan kata sandi di prompt.
expdp LABAPP@//oracle:1521/FREEPDB1 DIRECTORY=LAB_DP TABLES=SALDO_LAB DUMPFILE=saldo09.dmp LOGFILE=saldo09_exp.log
Periksa keluaran dan log server. Harapkan satu baris diekspor dan job selesai tanpa error. Jika file sudah ada, gunakan nama baru dan sesuaikan semua langkah berikutnya.

Oracle   /   Data Pump Export Parameters
https://docs.oracle.com/en/database/oracle/oracle-database/26/sutil/parameters-available-command-line-mode-export-oracle-data-pump.html
`````

## Slide 17

`````text
Praktik impor
Pemetaan Tabel dengan REMAP_TABLE
SQL
impdp
Parameter REMAP_TABLE mengarahkan isi SALDO_LAB dari file dump ke tabel baru di schema latihan.
Sumber tetap aktif
Aplikasi tetap menggunakan SALDO_LAB. Biarkan tabel ini utuh sebagai pembanding.
Tujuan terpisah
Gunakan SALDO_UJI di schema LABAPP. Pastikan nama ini belum dipakai sebelum impor.
Periksa nama tabel tujuan sebelum impor. Tabel yang sudah ada dapat menyebabkan Data Pump melewati proses impor.
Masuk kembali ke SQL*Plus sebagai LABAPP di FREEPDB1.
SELECT object_name FROM user_objects WHERE object_name = 'SALDO_UJI';
EXIT
Harapkan nol baris. Bila nama terpakai, pilih nama baru dan gunakan secara konsisten. Jika impor melewati tabel lama, baris yang terlihat mungkin berasal dari latihan sebelumnya. Hindari opsi penggantian atau pengosongan tabel. Contoh ini memakai tabel sederhana tanpa indeks dan constraint bernama yang dapat berbenturan.

Oracle   /   Data Pump Import Parameters
https://docs.oracle.com/en/database/oracle/oracle-database/26/sutil/parameters-available-command-line-mode-import-oracle-data-pump.html
`````

## Slide 18

`````text
Oracle Data Pump Import
Impor Tabel dengan impdp
SQL
impdp
Jalankan impdp dari terminal klien Oracle. Masukkan password saat diminta dan gunakan file dump yang sudah diperiksa.
Oracle Data Pump Import
impdp LABAPP@//oracle:1521/FREEPDB1 \
  DIRECTORY=LAB_DP DUMPFILE=saldo09.dmp \
  TABLES=SALDO_LAB REMAP_TABLE=SALDO_LAB:SALDO_UJI \
  LOGFILE=saldo09_imp.log
Periksa log impor. Satu baris harus masuk ke LABAPP.SALDO_UJI tanpa error atau objek yang dilewati.
Di shell terminal klien, jalankan satu perintah berikut dan ketik kata sandi saat diminta.
impdp LABAPP@//oracle:1521/FREEPDB1 DIRECTORY=LAB_DP DUMPFILE=saldo09.dmp TABLES=SALDO_LAB REMAP_TABLE=SALDO_LAB:SALDO_UJI LOGFILE=saldo09_imp.log
TABLES memilih nama di dalam dump. REMAP_TABLE menentukan nama baru. Periksa saldo09_imp.log di server. Jika job gagal atau ada objek yang dilewati, catat pesan Oracle dan selidiki sebelum melanjutkan. Jangan menjalankan impor berulang kali ke nama tujuan yang sama.

Oracle   /   Data Pump Import Parameters
https://docs.oracle.com/en/database/oracle/oracle-database/26/sutil/parameters-available-command-line-mode-import-oracle-data-pump.html
`````

## Slide 19

`````text
Verifikasi SQL
Perbandingan Jumlah dan Isi Baris
SQL
impdp
Jumlah baris
SELECT COUNT(*) FROM saldo_uji;

Hasil yang diharapkan adalah 1.
Nilai baris
SELECT id, catatan FROM saldo_uji;

Cari ID 42 dan catatan sandbox.
Hasil ekspor mencatat satu baris. Periksa juga nilai pada kedua kolom di tabel hasil impor.
Masuk kembali memakai sqlplus -L LABAPP@//oracle:1521/FREEPDB1 dan jalankan kedua query. Bandingkan hasilnya dengan catatan sebelum ekspor. Untuk demonstrasi tambahan, periksa perbedaan dua arah.
SELECT id, catatan FROM saldo_lab MINUS SELECT id, catatan FROM saldo_uji;
SELECT id, catatan FROM saldo_uji MINUS SELECT id, catatan FROM saldo_lab;
Kedua query harus menghasilkan nol baris pada data latihan yang tidak berubah. MINUS membandingkan nilai unik sehingga tabel dengan duplikat memerlukan pemeriksaan tambahan.

Oracle   /   Data Pump Import Parameters
https://docs.oracle.com/en/database/oracle/oracle-database/26/sutil/parameters-available-command-line-mode-import-oracle-data-pump.html
`````

## Slide 21

`````text
Lab kelompok · 35 menit
Validasi Hasil Impor
Oracle
JDBC
Temuan
SALDO_LAB dan SALDO_UJI masing-masing berisi satu baris. Rekan Anda menyimpulkan bahwa proses impor berhasil.
Uji data
Cari baris yang hanya ada di SALDO_LAB. Setelah itu, tukar urutan tabel untuk mencari baris tambahan di SALDO_UJI.
Tugas kelompok
Jelaskan apa yang bisa luput jika tim hanya membandingkan jumlah baris atau hanya memeriksa satu arah.
Gunakan koneksi LABAPP di FREEPDB1. Pertahankan kedua tabel selama pengujian.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
MINUS dua arah membandingkan pasangan id dan catatan yang berbeda. Duplikat identik tidak terlihat oleh MINUS. Bandingkan juga jumlah baris dan, jika perlu, frekuensi per pasangan. Penilaian memerlukan Oracle yang siap.
`````

## Slide 22

`````text
Lab kelompok · Pengujian
Perbandingan Data dengan MINUS
Oracle
JDBC
MINUS menampilkan baris unik dari query pertama yang tidak ada di hasil query kedua. Jalankan kedua query di SQL*Plus.
SQL*Plus
SELECT id, catatan FROM saldo_lab
MINUS SELECT id, catatan FROM saldo_uji;
SELECT id, catatan FROM saldo_uji
MINUS SELECT id, catatan FROM saldo_lab;
Pastikan kedua query menghasilkan no rows selected dan bandingkan COUNT(*) pada masing-masing tabel.
MINUS dua arah membandingkan pasangan id dan catatan yang berbeda. Duplikat identik tidak terlihat oleh MINUS. Bandingkan juga jumlah baris dan, jika perlu, frekuensi per pasangan. Penilaian memerlukan Oracle yang siap.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi9.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
`````

## Slide 23

`````text
Lab kelompok · Analisis
Perubahan Nilai dan Baris Tambahan
Oracle
JDBC
Bayangkan dua situasi berikut tanpa mengubah tabel. Tentukan query mana yang bisa mengungkap masalahnya.
Catatan berubah
Mengubah catatan dari sandbox menjadi test tanpa mengubah ID 42 tidak memengaruhi COUNT(*). Bandingkan nilai tiap kolom.
Baris tambahan
SALDO_LAB MINUS SALDO_UJI tidak menunjukkan baris tambahan di SALDO_UJI. Gunakan arah sebaliknya untuk menemukannya.
MINUS dua arah membandingkan pasangan id dan catatan yang berbeda. Duplikat identik tidak terlihat oleh MINUS. Bandingkan juga jumlah baris dan, jika perlu, frekuensi per pasangan. Penilaian memerlukan Oracle yang siap.
`````

## Slide 24

`````text
Pemeriksaan mandiri
Self-Check & Verification
Oracle
JDBC
Jalankan baris pertama di Web Terminal. Jalankan baris kedua di SQL*Plus terminal klien. Sebelum menjalankan @/tmp/verify.sql, pastikan instruktur sudah menyalin file ke path itu di Pod Oracle. Unduhan di Web Terminal belum berada di Pod.
Web Terminal dan SQL*Plus     /     Contoh hasil simulasi
bash ~/cek-sesi9.sh
@/tmp/verify.sql

Lulus. Log JDBC_CHECK sesuai. Skor JDBC 40/80. Tambahkan hasil verify.sql satu kali.
Jumlahkan skor JDBC dan restore satu kali. Jika Oracle belum tersedia, catat tahap yang belum diuji.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Ambil checker dari folder sesi di repositori peserta. Simpan sebagai ~/cek-sesi9.sh di Web Terminal. Tidak perlu Python. Periksa oc project -q. Pakai project Sandbox milikmu. Jangan bagikan akun atau token.
MINUS dua arah membandingkan pasangan id dan catatan yang berbeda. Duplikat identik tidak terlihat oleh MINUS. Bandingkan juga jumlah baris dan, jika perlu, frekuensi per pasangan. Penilaian memerlukan Oracle yang siap.
`````

## Slide 25

`````text
Latihan kelas
Kriteria Penilaian Praktik
Oracle
JDBC
Tahap
Poin
Kriteria
Koneksi JDBC
40
Log saldo-jdbc memuat JDBC_CHECK=LABAPP:FREEPDB1:42.
Hasil impor
40
verify.sql menemukan tepat satu baris berisi ID 42 dan catatan sandbox di setiap tabel.
Diskusi tim
20
Jelaskan keterbatasan COUNT(*) (10) dan alasan membandingkan dua arah (10).
Simpan log job, hasil query dan kedua skor. Sembunyikan kredensial.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
MINUS dua arah membandingkan pasangan id dan catatan yang berbeda. Duplikat identik tidak terlihat oleh MINUS. Bandingkan juga jumlah baris dan, jika perlu, frekuensi per pasangan. Penilaian memerlukan Oracle yang siap.
`````

## Slide 26

`````text
Setelah praktik
Penyimpanan Log dan Hasil Verifikasi
Oracle
JDBC
Pastikan instruktur sudah memeriksa data hasil impor dan log dari aplikasi.
Di SQL*Plus
Tutup koneksi dengan EXIT. Pertahankan SALDO_LAB. Serahkan pembersihan tabel uji dan file dump kepada instruktur.
Di OpenShift
Kembalikan jumlah replika saldo-jdbc ke nilai awal jika Anda mengubahnya. Pertahankan Secret dan PVC yang masih digunakan.
Simpan hasil sebelum menutup sesi
Pastikan instruktur sudah memeriksa data hasil impor dan log dari aplikasi.
Di SQL*Plus
Tutup koneksi dengan EXIT. Pertahankan SALDO_LAB. Serahkan pembersihan tabel uji dan file dump kepada instruktur.
Di OpenShift
Kembalikan jumlah replika saldo-jdbc ke nilai awal jika Anda mengubahnya. Pertahankan Secret dan PVC yang masih digunakan.
`````
