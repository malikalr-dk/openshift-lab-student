# Sesi 14 · panduan peserta

Sesi ini terdiri atas dua bagian. **Sebelum jeda:** konsep CI/CD dan demo langsung oleh instruktur. **Sesudah jeda:** praktik ALP di project Sandbox peserta.

## Sebelum jeda (~110 menit): CI/CD dan demo

| Blok | Kegiatan |
|------|-------------------|
| Konsep CI/CD | Pahami alur commit → build/test → push image → deploy lewat Git |
| Demo rilis | Lihat Jenkins build, push ke GHCR, Argo CD sync, rilis A→B, lalu rollback lewat Git |
| Mobile | Pengantar rilis Android/iOS; tidak ada build APK wajib untuk peserta |

Jika perlu, periksa kuota project Sandbox melalui **Web Console**. Ini persiapan ALP, bukan penilaian sesi 14.

## Sesudah jeda (~85 menit) — ALP Checkpoint 5

Objek lab (dari sesi 4–8): Deployment `saldo-api`, Route, ConfigMap/Secret, PVC `saldo-file`, Pod uji `saldo-uji` dengan penanda di `/data/tanda`.

1. Ambil [cek-alp.sh](cp5/cek-alp.sh) dari repositori peserta. Simpan sebagai `~/cek-alp.sh`.
2. `oc project -q` — project berakhiran `-dev`.
3. Jalankan berurutan di project yang sama:

```bash
bash ~/cek-alp.sh baseline
bash ~/cek-alp.sh incident
bash ~/cek-alp.sh rollback
bash ~/cek-alp.sh recovery
```

Simpan output setiap tahap. Untuk rollback di Sandbox, gunakan `oc rollout undo` (slide 31–32 PPT).

Pulihkan probe ke /health. Jika template hasil rollback sudah sama dengan baseline, tambahkan anotasi baru di spec.template.metadata.annotations, misalnya lab.openshift.local/recovery: "cp5-1". Gunakan nilai baru bila sudah dipakai. Jangan ubah image atau pengaturan lain. Terapkan manifest, pastikan revisi bertambah dan Pod baru Ready, lalu jalankan checker recovery.

Jika PVC saldo-file sudah dihapus saat cleanup Sesi 8, buat ulang PVC dan Pod saldo-uji, lalu siapkan /data/tanda sebelum baseline.

Ketentuan pengumpulan diberikan di kelas. Rujukan checker: [panduan CP5](cp5/README.md).
