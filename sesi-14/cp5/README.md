# ALP Checkpoint 5

Baca [panduan peserta](../Panduan-Peserta.md). Gunakan [starter peserta](participant/) jika perlu menyiapkan ulang aplikasi latihan. Sesuaikan placeholder `$IMAGE` di manifest dengan image project latihan Anda. Gunakan data fiktif.

Simpan [cek-alp.sh](cek-alp.sh) sebagai `~/cek-alp.sh` di Web Terminal. Pastikan `oc project -q` menunjukkan project Sandbox yang ditugaskan. Jalankan perintah sesuai kondisi masing-masing, bukan sekaligus:

```bash
bash ~/cek-alp.sh baseline
bash ~/cek-alp.sh incident
bash ~/cek-alp.sh rollback
bash ~/cek-alp.sh recovery
```

Pulihkan probe ke /health. Jika template hasil rollback sudah sama dengan baseline, tambahkan anotasi baru di spec.template.metadata.annotations, misalnya lab.openshift.local/recovery: "cp5-1". Gunakan nilai baru bila sudah dipakai. Jangan ubah image atau pengaturan lain. Terapkan manifest, pastikan revisi bertambah dan Pod baru Ready, lalu jalankan checker recovery.

Checker memerlukan Bash, oc, jq, curl, dan sha256sum atau shasum.

Gunakan satu project selama empat tahap. Simpan hasil sebelum melanjutkan. Skor pada tahap pemulihan adalah kumulatif, bukan poin tambahan untuk dijumlahkan.
