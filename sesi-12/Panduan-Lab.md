# Panduan lab sesi 12: Ansible Fundamentals & Playbook Automation


**Pembaruan lokal sesi 12:** checker sesi ini ada di folder yang sama, file `cek-sesi12.sh`. Pakai di laptop. Checker menjalankan salinan `cek.yml` di localhost untuk menghasilkan laporan baru. Periksa dahulu `inventory.yml`, `cek.yml` dan `status.j2`. Jalankan checker dari folder lab Ansible.

## Slide 1

`````text
Ansible Fundamentals
& Playbook Automation
Sesi 12     /     praktik kelas
Pemeriksaan layanan HTTP dan pemakaian disk di localhost dengan Ansible
Tim operasi ingin mengecek dua hal sebelum pergantian shift. Apakah saldo-api merespons sesuai harapan? Berapa persen kapasitas disk yang terpakai? Ajak kelas merancang satu perintah yang bisa dijalankan lagi tanpa menulis ulang laporan yang isinya masih sama.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html

`````

## Slide 3

`````text
Persiapan
Tujuan Sesi dan Persiapan Praktik
Playbook
Ansible
Tujuan sesi
Anda akan membuat playbook untuk memeriksa disk dan respons HTTP, lalu melihat kapan Ansible memperbarui laporan.
Fokus latihan
Pemeriksaan layanan HTTP dan pemakaian disk di localhost dengan Ansible
Lingkungan lokal
Gunakan macOS, Linux, atau WSL dengan Python 3.12–3.14. Siapkan dua terminal di folder lab.
Pemeriksaan awal
Gunakan localhost sebagai target dan port 8080 untuk server HTTP latihan. Siapkan checker di laptop.
Unduh checker dan panduan lab
Buka slide 4 sebelum memulai praktik. Ikuti waktu pemeriksaan yang tertera pada setiap tahap.
Unduh cek-sesi12.sh dari folder sesi dan simpan di direktori home laptop. Aktifkan virtualenv Ansible. Jalankan checker dari folder lab. Jika alat belum tersedia, tunda penilaian.

Gunakan Bash atau Zsh. Pada Windows, buka kedua terminal di distro WSL2 yang sama. Gunakan folder home Linux. Siapkan Python 3.12–3.14 dengan modul venv dan pip serta akses ke repositori paket yang diizinkan. Contoh ini memakai folder baru. Jika nama folder sudah ada, pilih nama baru dan sesuaikan semua perintah. Hentikan langkah jika ada perintah yang gagal.

Terminal A
python3.12 --version
mkdir "$HOME/ansible-saldo"
cd "$HOME/ansible-saldo"
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install 'ansible-core==2.21.*'
ansible-playbook --version
curl --version

Jika memakai Python 3.13 atau 3.14, gunakan interpreter tersebut pada kedua perintah di atas. Keberhasilan server membuka port akan diperiksa saat simulasi dimulai. Jika port terpakai, pilih port kosong dan sesuaikan semua URL latihan, termasuk di cek.yml. Di terminal checker, atur LAB_HTTP_PORT ke port yang sama, misalnya export LAB_HTTP_PORT=18080. Tidak perlu VM tambahan, cluster, akses root, atau SSH.

https://docs.ansible.com/projects/ansible/latest/installation_guide/intro_installation.html
https://docs.ansible.com/projects/ansible/latest/reference_appendices/release_and_maintenance.html

Ansible   /   Building an inventory
https://docs.ansible.com/projects/ansible/latest/getting_started/get_started_inventory.html

`````

## Slide 4

`````text
Panduan praktik
Urutan Pemeriksaan Lab
Playbook
Ansible
Lokasi file
Aktifkan virtualenv dan buka folder yang berisi inventory.yml, cek.yml dan status.txt. Biarkan server HTTP berjalan.
Batas awal
Setelah playbook selesai dengan batas 85%, jalankan
bash ~/cek-sesi12.sh normal
Batas sementara
Setelah playbook selesai dengan -e batas=0, jalankan
bash ~/cek-sesi12.sh alert
Simpan kedua hasil sebelum menguji respons HTTP yang salah atau mengubah batas lagi.
Kapan checker dijalankan?
Lokasi file
Aktifkan virtualenv dan buka folder yang berisi inventory.yml, cek.yml dan status.txt. Biarkan server HTTP berjalan.
Batas awal
Setelah playbook selesai dengan batas 85%, jalankan
bash ~/cek-sesi12.sh normal
Batas sementara
Setelah playbook selesai dengan -e batas=0, jalankan
bash ~/cek-sesi12.sh alert
Simpan kedua hasil sebelum menguji respons HTTP yang salah atau mengubah batas lagi.
`````

## Slide 5

`````text
Bagian 01
Ansible dan Inventory
Ansible menjalankan tugas pada host yang tercantum di inventory. Latihan ini menggunakan koneksi lokal pada laptop peserta

Ansible   /   Building an inventory
https://docs.ansible.com/projects/ansible/latest/getting_started/get_started_inventory.html

Pengantar diskusi
Bagaimana cara memeriksa laptop sendiri dengan Ansible?
`````

## Slide 6

`````text
Ansible di laptop
Arsitektur Ansible
Module
Inventory
1   Control node
Terminal menjalankan Ansible dan membaca playbook.
2   Inventory
Grup lab memuat satu host bernama localhost.
3   Managed host
Ansible menjalankan modul di localhost lewat koneksi lokal.
Periksa daftar target sebelum menjalankan task yang bisa mengubah file.
Di terminal A, buat inventory.yml. Pertahankan indentasi dengan spasi.

cat > inventory.yml <<'YAML'
lab:
  hosts:
    localhost:
      ansible_connection: local
      ansible_python_interpreter: "{{ ansible_playbook_python }}"
YAML

ansible-inventory -i inventory.yml --graph
ansible lab -i inventory.yml --list-hosts

Harapkan satu host, localhost, di grup lab. Modul lokal memakai interpreter dari lingkungan Ansible yang aktif. Koneksi local menjalankan proses dengan akun lokal yang menjalankan Ansible.

https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/local_connection.html

Ansible   /   Building an inventory
https://docs.ansible.com/projects/ansible/latest/getting_started/get_started_inventory.html
`````

## Slide 7

`````text
Perintah ad hoc
Modul ping dan Respons pong
Module
Inventory
Modul ping
ansible lab -i inventory.yml -m ping

Respons pong menunjukkan Ansible bisa menjalankan modul Python di host tujuan.
Modul command
ansible lab -i inventory.yml -m command -a 'df -Pk /'

Cari persentase pemakaian filesystem root pada baris data.
Perintah ad hoc memanggil satu modul untuk target yang dipilih. Jalankan dua pemeriksaan di grup lab.
Di terminal A, jalankan kedua perintah secara terpisah.

ansible lab -i inventory.yml -m ansible.builtin.ping
ansible lab -i inventory.yml -m ansible.builtin.command -a 'df -Pk /'

Jelaskan bahwa -i memilih inventory, -m memilih modul, dan -a mengirim argumen. Nama lengkap modul memperjelas asal koleksi. Ping Ansible menguji eksekusi Python. Untuk mengecek aplikasi kita masih perlu permintaan HTTP. Modul command dapat menampilkan CHANGED walaupun df hanya membaca data. Nanti kita atur pelaporan perubahan di playbook.

https://docs.ansible.com/projects/ansible/latest/command_guide/intro_adhoc.html
https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/ping_module.html

Ansible   /   Building an inventory
https://docs.ansible.com/projects/ansible/latest/getting_started/get_started_inventory.html
`````

## Slide 8

`````text
Simulasi saldo-api
Simulasi Endpoint /health
Module
Inventory
Server HTTP Python menyajikan satu file lokal agar setiap peserta bisa mengubah respons layanan.
Terminal B
Jalankan server di 127.0.0.1 pada port 8080. Biarkan proses aktif selama latihan.
Terminal A
curl -i http://127.0.0.1:8080/health

Cari status HTTP 200 dan teks UP-blue-true pada baris terakhir.
Di terminal B, buat direktori khusus agar server hanya menyajikan file latihan.

cd "$HOME/ansible-saldo"
source .venv/bin/activate
mkdir www
printf '%s\n' 'UP-blue-true' > www/health
python -m http.server 8080 --bind 127.0.0.1 --directory www

Di terminal A, jalankan
curl --noproxy '*' -i http://127.0.0.1:8080/health

Pastikan terminal B mencatat GET /health. Jika server gagal membuka port, selesaikan konflik port sebelum membaca hasil curl. Teks UP-blue-true menyimulasikan respons aplikasi pada konfigurasi blue dengan TESTKEY tersedia. Latihan ini tidak mengakses Secret atau database.

https://docs.python.org/3/library/http.server.html

Ansible   /   URI module
https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/uri_module.html
`````

## Slide 9

`````text
Alur pemeriksaan
Alur Pemeriksaan Host
Module
Inventory
Playbook menggabungkan pemeriksaan terpisah dalam urutan yang bisa diulang.
1   Pilih host
Pilih grup lab di inventory.
2   Ukur disk
Baca persentase dari df.
3   Uji HTTP
Periksa status dan isi respons.
4   Tulis hasil
Perbarui status.txt bila perlu.
Jika respons salah, hentikan proses sebelum menulis laporan baru.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 10

`````text
Bagian 02
Struktur Playbook
Playbook berisi urutan task untuk membaca pemakaian disk, memeriksa layanan, dan menulis hasilnya ke file
Gunakan terminal A untuk menyusun cek.yml secara bertahap. Perlihatkan perbedaan antara variabel yang ditentukan di awal dan hasil yang baru tersedia setelah modul berjalan. Semua blok berikut ditulis dari direktori ansible-saldo.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html

Pengantar diskusi
Bagaimana Ansible mengubah hasil perintah dan respons HTTP menjadi laporan?
`````

## Slide 11

`````text
Struktur YAML
Host dan Variable pada Playbook
Task
YAML
Bagian hosts menentukan target. Variable pada bagian vars menyimpan URL, ambang pemakaian disk, dan respons yang diharapkan.
YAML     /     Bagian awal cek.yml
- name: Periksa saldo-api lokal
  hosts: lab
  gather_facts: false
  vars:
    url: http://127.0.0.1:8080/health
    batas: 85
    harapan: UP-blue-true
Tambahkan tasks sejajar dengan vars. Latihan ini membaca data secara langsung melalui modul Ansible.
Buat bagian awal cek.yml. Tambahkan setiap blok lanjutan satu kali dengan operator >>. Jika mengulang dari awal, jalankan kembali blok ini terlebih dahulu.

cat > cek.yml <<'YAML'
- name: Periksa saldo-api lokal
  hosts: lab
  gather_facts: false
  vars:
    url: http://127.0.0.1:8080/health
    batas: 85
    harapan: UP-blue-true
  tasks:
YAML


Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 12

`````text
Pilihan modul
Modul Ansible untuk Pemeriksaan Host
Task
YAML
Modul
Masukan
Hasil yang dipakai
command
df -Pk /
disk.stdout_lines
uri
URL /health
api.status dan api.content
template
status.j2
status.txt di folder latihan
Gunakan register untuk menyimpan hasil task selama play berjalan.
Ajak kelas menelusuri asal nama disk dan api. Keduanya dipilih saat menulis register. Nama field seperti stdout_lines dan content mengikuti keluaran modul. Tampilkan bantuan lokal sesuai versi yang terpasang.

ansible-doc ansible.builtin.command
ansible-doc ansible.builtin.uri
ansible-doc ansible.builtin.template

Tekan q untuk keluar jika bantuan terbuka di pager. Cari return_content dan bagian RETURN VALUES pada uri.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 13

`````text
Task pembacaan
Pembacaan Pemakaian Disk
Task
YAML
Pada contoh keluaran df, angka 72% menunjukkan bagian kapasitas filesystem yang sudah terpakai.
Simpan keluaran df
register: disk
changed_when: false

Tugas ini hanya membaca disk. Jika perintah gagal, Ansible melaporkan kegagalan.
Baca baris data
Cari angka pertama yang diikuti tanda %. Simpan nilainya sebagai pemakaian dan tampilkan di terminal.
Tambahkan task berikut di terminal A.

cat >> cek.yml <<'YAML'
    - name: Baca kapasitas root
      ansible.builtin.command: df -Pk /
      register: disk
      changed_when: false

    - name: Ambil persentase pertama
      ansible.builtin.set_fact:
        pemakaian: "{{ disk.stdout_lines[-1] | regex_search('[0-9]+%') }}"

    - name: Pastikan format dikenali
      ansible.builtin.assert:
        that:
          - pemakaian is string
          - pemakaian | length > 0

    - name: Tampilkan pemakaian root
      ansible.builtin.debug:
        var: pemakaian
YAML

Bandingkan dengan df -Pk / di terminal. Periksa bahwa persentase pertama pada baris terakhir menunjukkan pemakaian blok. Jika format berbeda, sesuaikan pembacaan sebelum lanjut. Data ini hanya mewakili filesystem root yang dilihat host, termasuk bila host berupa distro WSL2.

https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/command_module.html

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 14

`````text
Task HTTP
Validasi HTTP Status dan Isi Respons
Task
YAML
Konfigurasi yang diharapkan adalah blue. Bandingkan isi respons dengan nilai harapan.
HTTP
Isi respons
Harapan
Hasil
200
UP-blue-true
UP-blue-true
Lolos
200
UP-green-true
UP-blue-true
Gagal
Respons dengan warna yang salah menggagalkan pemeriksaan meski server menjawab HTTP 200.
Lanjutkan cek.yml dengan dua task. Modul uri memeriksa kode HTTP lalu assert membandingkan isi respons.

cat >> cek.yml <<'YAML'
    - name: Minta status layanan
      ansible.builtin.uri:
        url: "{{ url }}"
        status_code: 200
        return_content: true
        use_proxy: false
        follow_redirects: none
        timeout: 5
      register: api

    - name: Periksa isi respons
      ansible.builtin.assert:
        that:
          - (api.content | trim) == harapan
        fail_msg: "Respons /health berbeda dari nilai harapan"
YAML

return_content menyediakan isi respons. Filter trim membuang spasi dan baris baru di kedua ujung. Jika koneksi gagal atau status HTTP salah, play berhenti di task uri untuk host ini.

Ansible   /   URI module
https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/uri_module.html
`````

## Slide 15

`````text
Template Jinja
Format Laporan status.txt
Task
YAML
1   Layanan
Ambil teks dari api.content.
2   Ambang
Bandingkan pemakaian dengan batas.
3   Kondisi
Tulis OK atau WASPADA.
4   File
Simpan sebagai status.txt.
Angka aktual tetap terlihat di terminal. File hanya menyimpan respons, ambang, dan kondisi disk.
Buat template di sebelah cek.yml. Gunakan pembatas heredoc dengan tanda kutip agar isi template tetap utuh.

cat > status.j2 <<'JINJA'
layanan={{ api.content | trim }}
batas={{ batas }}%
disk={{ 'WASPADA' if (pemakaian[:-1] | int) >= (batas | int) else 'OK' }}
JINJA

Potongan [:-1] membuang tanda persen terakhir. Filter int mengubah hasilnya menjadi angka sebelum perbandingan. Contoh 84% masih OK, sedangkan 85% menjadi WASPADA. Dua angka berbeda dalam kategori yang sama tidak perlu mengubah file. Menambahkan waktu eksekusi akan membuat isi file terus berubah.

https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/template_module.html

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 16

`````text
Task dan handler
Pemicu Handler
Task
YAML
template
Ansible membandingkan hasil render status.j2 dan mode file dengan kondisi status.txt.
notify
Jika task template melaporkan changed, Ansible menjadwalkan handler bernama Umumkan hasil.
handlers
Setelah seluruh task selesai, handler menampilkan pesan bahwa laporan diperbarui.
Nama pada notify harus cocok dengan nama handler yang dituju.
Lengkapi cek.yml dengan blok ini. Letakkan handlers sejajar dengan tasks.

cat >> cek.yml <<'YAML'
    - name: Simpan ringkasan
      ansible.builtin.template:
        src: status.j2
        dest: "{{ playbook_dir }}/status.txt"
        mode: '0600'
      notify: Umumkan hasil

  handlers:
    - name: Umumkan hasil
      ansible.builtin.debug:
        msg: "status.txt diperbarui untuk {{ inventory_hostname }}"
YAML

cat cek.yml
ansible-playbook -i inventory.yml cek.yml --syntax-check
ansible-playbook -i inventory.yml cek.yml --list-hosts

Pastikan pemeriksaan sintaks berhasil dan hanya localhost yang dipilih. Kedua perintah ini belum memeriksa HTTP. Handler hanya menampilkan pesan lokal. Bila beberapa task memberi tahu handler yang sama sebelum saat eksekusinya, handler itu cukup berjalan sekali.

Ansible   /   Handlers
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html
`````

## Slide 17

`````text
Bagian 03
Idempotensi dan Handler
Saat input tetap sama, eksekusi berikutnya seharusnya tidak mengubah laporan. Handler berjalan jika task yang memanggilnya melaporkan perubahan
Minta kelas memperkirakan apa yang terjadi pada task pembacaan disk, permintaan HTTP, file laporan, dan handler. Pastikan server di terminal B masih hidup. Untuk percobaan awal gunakan direktori latihan baru tanpa status.txt.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html

Pengantar diskusi
Kapan playbook perlu menulis ulang status.txt dan menjalankan handler?
`````

## Slide 18

`````text
Praktik pertama
PLAY RECAP dan Hasil Pemeriksaan
Recap
Handler
Jalankan playbook di terminal A dan perhatikan bagian PLAY RECAP untuk localhost.
Perintah
ansible-playbook -i inventory.yml cek.yml
cat status.txt
Contoh jika disk 72%
layanan=UP-blue-true
batas=85%
disk=OK
Saat status.txt dibuat untuk pertama kali, task yang menulis file melaporkan perubahan.
Jalankan dari direktori latihan.

ansible-playbook -i inventory.yml cek.yml && cat status.txt

Jika belum ada status.txt dan semua pemeriksaan lolos, harapkan changed=1, unreachable=0 dan failed=0. Cari task Simpan ringkasan serta RUNNING HANDLER untuk Umumkan hasil. Modul debug pada handler menampilkan pesan tanpa menambah hitungan perubahan. Apabila pemakaian aktual mencapai 85% atau lebih, isi yang sesuai adalah disk=WASPADA. Ambang ini hanya contoh.

Ansible   /   Handlers
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html
`````

## Slide 19

`````text
Uji idempotensi
Idempotensi Playbook
Recap
Handler
Bandingkan dua ringkasan berikut jika isi dan mode file sudah sesuai setelah eksekusi pertama.
Pertama, file baru
changed=1   failed=0

Task template membuat laporan dan memicu handler.
Kedua, file sudah sesuai
changed=0   failed=0

Ansible tetap membaca disk dan meminta /health. Handler tidak berjalan.
Jalankan kembali perintah yang sama.

ansible-playbook -i inventory.yml cek.yml


Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 20

`````text
Variabel saat eksekusi
Pengujian Ambang Disk
Recap
Handler
Gunakan nilai sementara 0% untuk menguji status WASPADA tanpa memenuhi disk. Jalankan di terminal A.
Terminal lokal
ansible-playbook -i inventory.yml cek.yml -e batas=0
cat status.txt

# Nilai yang diperiksa
batas=0%
disk=WASPADA
Simpan hasil tahap alert. Jalankan kembali tanpa -e untuk menggunakan batas 85% dari cek.yml.
Simpan hasil normal sebelum mengubah batas. Jalankan bash ~/cek-sesi12.sh alert setelah perintah pertama dengan batas=0 berhasil.

Di terminal A, bandingkan tiga eksekusi. Opsi -e memberikan nilai variabel khusus untuk satu eksekusi.

ansible-playbook -i inventory.yml cek.yml -e batas=0 --diff
cat status.txt
ansible-playbook -i inventory.yml cek.yml -e batas=0
ansible-playbook -i inventory.yml cek.yml --diff
cat status.txt

Dengan masukan lain tetap, harapkan changed berturut-turut 1, 0, 1. Nilai ambang tertulis di file sehingga perubahan ambang tetap terlihat walaupun kondisi disk sebelumnya sudah WASPADA. Hindari mengisi disk untuk memaksakan peringatan.

Ansible   /   Handlers
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html
`````

## Slide 21

`````text
Simulasi gangguan
Laporan Setelah Kegagalan Task
Recap
Handler
Ganti isi /health menjadi UP-green-true. Pertahankan harapan di playbook pada UP-blue-true.
Periksa titik gagal
Task uri menerima HTTP 200. Task assert mendeteksi perbedaan warna sehingga play berhenti sebelum penulisan file.
Pulihkan layanan
Kembalikan respons ke UP-blue-true dan jalankan ulang. Periksa failed=0 sebelum memakai laporan.
Di terminal A, ubah hanya file respons.

printf '%s\n' 'UP-green-true' > www/health
curl --noproxy '*' -i http://127.0.0.1:8080/health
ansible-playbook -i inventory.yml cek.yml
cat status.txt

Harapkan failed=1 dan file lama masih memuat blue. File itu merekam hasil terakhir yang lolos. Status eksekusi terbaru menentukan apakah hasilnya boleh digunakan. Pulihkan simulasi.

printf '%s\n' 'UP-blue-true' > www/health
ansible-playbook -i inventory.yml cek.yml && cat status.txt

Jika laporan sebelumnya sudah cocok, pemulihan dapat menghasilkan changed=0. Isi file www/health diubah secara manual di luar playbook.

Ansible   /   URI module
https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/uri_module.html
`````

## Slide 22

`````text
Lab kelompok · 35 menit
Perbandingan Nilai dengan Ambang Disk
Playbook
Ansible
Situasi
Pada contoh ini, pemakaian disk dan ambang peringatan sama-sama 72%. Uji nilai yang dihasilkan oleh kondisi >=.
Uji batas
Baca pemakaian disk di laptop Anda. Gunakan angka yang sama sebagai batas, lalu jalankan playbook dua kali.
Tugas kelompok
Cocokkan hasil dengan operator perbandingan di template. Jelaskan kapan handler berjalan pada percobaan kedua.
Gunakan respons UP-blue-true dan angka aktual dari laptop Anda.
Gunakan hasil praktik yang sudah ada. Bagi peran dalam tim berisi 3–4 peserta. Satu orang mengoperasikan terminal di project miliknya, satu mencatat hasil, dan satu menjelaskan temuannya. Rotasikan peran pada kesempatan berikutnya. Alokasikan sekitar 35 menit termasuk pengujian dan diskusi, di luar persiapan lingkungan.
Template memakai >= sehingga nilai yang sama menghasilkan WASPADA. Jika isi file tetap sama, tugas template tidak melaporkan perubahan dan tidak memicu handler. changed=0 hanya diharapkan jika semua input stabil.
`````

## Slide 23

`````text
Lab kelompok · Pengujian
Pengujian Tepat pada Ambang Disk
Playbook
Ansible
Jalankan df di terminal A. Ganti 72 dengan angka pada kolom pemakaian disk Anda, tanpa tanda persen.
Terminal lokal
df -Pk /
B=72
ansible-playbook -i inventory.yml cek.yml -e batas="$B"
cat status.txt
ansible-playbook -i inventory.yml cek.yml -e batas="$B"
Jika pemakaian disk berubah di tengah uji, ulangi dengan angka terbaru.
Template memakai >= sehingga nilai yang sama menghasilkan WASPADA. Jika isi file tetap sama, tugas template tidak melaporkan perubahan dan tidak memicu handler. changed=0 hanya diharapkan jika semua input stabil.
`````

## Slide 24

`````text
Lab kelompok · Analisis
Operator Perbandingan dan Handler
Playbook
Ansible
Bandingkan pemakaian dan batas di status.txt. Lalu cari nilai changed pada PLAY RECAP untuk kedua eksekusi.
Nilai sama
Saat kedua angka sama, kondisi >= bernilai benar, sedangkan > bernilai salah. Bandingkan hasilnya dengan isi status.txt.
Input tetap
Jika isi laporan tetap, task penulisan tidak mengirim notifikasi baru. Cocokkan nilai changed dengan eksekusi handler.
Template memakai >= sehingga nilai yang sama menghasilkan WASPADA. Jika isi file tetap sama, tugas template tidak melaporkan perubahan dan tidak memicu handler. changed=0 hanya diharapkan jika semua input stabil.
`````

## Slide 25

`````text
Pemeriksaan mandiri
Self-Check & Verification
Playbook
Ansible
Simpan hasil normal dan alert sebelum uji batas. Jalankan perintah ini ketika laporan masih memakai batas 0%.
Perintah dan contoh hasil simulasi
bash ~/cek-sesi12.sh alert

Lulus. Laporan normal sesuai, playbook menghasilkan status.txt baru. Skor tahap ini 40/80.
Lulus. Laporan alert sesuai, playbook menghasilkan status.txt baru. Skor otomatis 80/80.
Jika batas sudah diubah, jalankan kembali playbook dengan -e batas=0 sebelum memeriksa alert.
Simpan satu hasil per tahap sebelum mengubah kondisi lab. Jika checker menampilkan Belum bisa dicek, periksa izin dan prasyarat sebelum melanjutkan. Hasil yang tercantum adalah contoh simulasi, bukan hasil uji langsung di akun peserta.
Template memakai >= sehingga nilai yang sama menghasilkan WASPADA. Jika isi file tetap sama, tugas template tidak melaporkan perubahan dan tidak memicu handler. changed=0 hanya diharapkan jika semua input stabil.
`````

## Slide 26

`````text
Latihan kelas
Kriteria Penilaian Praktik
Playbook
Ansible
Tahap
Poin
Kriteria
Batas 85%
40
Playbook berhasil dijalankan ulang. Respons HTTP, laporan peserta dan laporan baru sesuai dengan batas awal 85%.
Batas 0%
40
Playbook berhasil dijalankan ulang dengan batas 0%. Respons tetap sesuai dan kedua laporan menunjukkan WASPADA.
Diskusi tim
20
Jelaskan hasil saat kedua angka sama (10) dan kapan handler dijalankan (10).
Simpan dua laporan dan PLAY RECAP dari percobaan dengan batas yang sama.
Checker memberi maksimal 80 poin dari hasil praktik. Tinjau dua jawaban kelompok secara terpisah, masing-masing maksimal 10 poin. Beri 10 jika jawaban benar dengan bukti, 5 jika baru sebagian dan 0 jika tidak ada bukti. Jangan menjumlahkan skor kumulatif antartahap. Penilaian ini digunakan untuk latihan kelas.
Template memakai >= sehingga nilai yang sama menghasilkan WASPADA. Jika isi file tetap sama, tugas template tidak melaporkan perubahan dan tidak memicu handler. changed=0 hanya diharapkan jika semua input stabil.
`````

## Slide 27

`````text
Setelah praktik
Pemulihan Konfigurasi Lokal
Playbook
Ansible
Pastikan www/health kembali berisi UP-blue-true. Biarkan server HTTP berjalan sampai pengujian terakhir selesai.
Terminal A
Jalankan ansible-playbook -i inventory.yml cek.yml tanpa opsi -e. Pastikan batas di status.txt kembali 85%.
Terminal B
Hentikan server HTTP dengan Ctrl+C di terminal yang menjalankannya. Simpan inventory, playbook dan template.
Kembalikan pengaturan awal
Pastikan www/health kembali berisi UP-blue-true. Biarkan server HTTP berjalan sampai pengujian terakhir selesai.
Terminal A
Jalankan ansible-playbook -i inventory.yml cek.yml tanpa opsi -e. Pastikan batas di status.txt kembali 85%.
Terminal B
Hentikan server HTTP dengan Ctrl+C di terminal yang menjalankannya. Simpan inventory, playbook dan template.
`````

## Slide 28

`````text
Diskusi kelas
Telusuri tiga hasil yang berbeda
Playbook
Ansible
Ping berhasil
Ansible menerima pong, tetapi uri gagal terhubung. Apa yang perlu dicek berikutnya?
Disk tepat 85%
Mengapa laporan menunjukkan WASPADA sementara ringkasan tetap menampilkan failed=0?
Handler selalu muncul
Apa akibatnya jika kita menambahkan waktu eksekusi ke dalam status.j2?
Untuk kasus pertama, cek terminal B, port, alamat, dan curl dari lingkungan yang sama. Pong hanya membuktikan modul bisa berjalan. Pada kasus kedua, operator >= memasukkan 85% ke kondisi peringatan. Kebijakan lab tetap mengizinkan pembuatan laporan. Pada kasus ketiga, waktu yang selalu berbeda membuat template berubah sehingga handler terpicu. Jika perlu riwayat, simpan waktu di log eksekusi terpisah.

Ansible   /   Handlers
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html
`````

## Slide 30

`````text
Rangkuman
Rangkuman Sesi 12
Playbook
Ansible
01
Inventory menentukan host yang diperiksa.
02
Playbook membaca penggunaan disk dan memeriksa isi respons HTTP.
03
Variabel batas memungkinkan Anda menguji peringatan tanpa memenuhi disk.
04
Handler berjalan saat tugas yang memanggil notify melaporkan perubahan.
Akhiri latihan dengan menghentikan server menggunakan Ctrl+C di terminal B, lalu jalankan deactivate dan cd "$HOME" di terminal itu. Di terminal A, pastikan lokasi dan isi folder sudah benar sebelum membersihkan artefak.

cd "$HOME/ansible-saldo"
pwd
ls -la
rm -f www/health status.txt
rmdir www
deactivate

Simpan inventory.yml, cek.yml, status.j2 dan .venv untuk penggunaan ulang. Jika ingin membersihkan seluruh latihan, periksa bahwa .venv memang dibuat khusus di folder tadi. Hapus hanya file latihan dan lingkungan tersebut.

rm -f inventory.yml cek.yml status.j2
rm -r .venv
cd "$HOME"
rmdir ansible-saldo

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 31

`````text
Sesi berikutnya
Helm dan pengelolaan aplikasi
Playbook
Ansible
Chart dan values
Pelajari bagaimana Helm mengisi template manifest dari values.yaml serta mengelola versi release.
Autoscaling
Telusuri hubungan antara resource request, metrik pemakaian, dan keputusan untuk menambah replika.
Di sesi 13, Anda akan mengubah konfigurasi aplikasi melalui Helm dan mengamati HPA saat beban CPU berubah.
Hubungkan dengan contoh batas disk yang diubah lewat variabel. Pada sesi berikutnya peserta akan mengganti nilai konfigurasi chart, melihat manifest yang dihasilkan, lalu menelusuri upgrade dan rollback. Jelaskan bahwa sintaks template Helm berbeda dari Jinja.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
`````

## Slide 32

`````text
praktik kelas
praktik kelas
Hacktiv8
Hacktiv8 Indonesia
Referensi
Ansible
Building an inventory
Ansible
Ansible playbooks
Ansible
URI module
Ansible
Handlers
Gunakan panduan inventory saat host tidak terpilih. Buka panduan playbook untuk meninjau struktur task, dokumentasi uri untuk opsi HTTP, dan panduan handler untuk perilaku notify. Untuk detail yang sesuai dengan instalasi lokal, jalankan ansible-doc ansible.builtin.template atau ansible-doc ansible.builtin.uri.

Ansible   /   Ansible playbooks
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html

https://docs.ansible.com/projects/ansible/latest/getting_started/get_started_inventory.html
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html
https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/uri_module.html
https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html
`````
