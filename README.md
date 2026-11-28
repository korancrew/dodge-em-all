# Dodge 'em All

Game bertahan hidup 2D untuk tugas kuliah Pemrograman Game (kelompok 3 orang).
Pemain menghindari gelombang (*wave*) musuh dengan perilaku berbeda-beda,
dengan 3 nyawa, sampai menyelesaikan wave 10. Dibangun dari demo resmi Godot
**Dodge the Creeps** (`godot-demo-projects/2d/dodge_the_creeps`, commit `b761b4c`).

- **Engine:** Godot 4.7 (semua anggota memakai versi yang sama)
- **Platform:** Android (utama) dan desktop
- **Scene utama:** `main.tscn`
- **Pengumpulan UTS:** paling lambat Sabtu, 5 Desember 2026
- **Kelompok 1:** Andri Wahidin (26316625027), Arshika Septia Ramadhani (25306622001), Jaka Ramdani (26316625052)

## Cara main

- Hindari semua musuh. Setiap tersentuh musuh, nyawa berkurang 1 dan karakter
  kebal sebentar.
- Saat nyawa terakhir habis, muncul kuis hidup-lagi (sekali per wave). Jawaban benar =
  hidup lagi dengan 1 nyawa, salah = game over.
- Tembak musuh dengan double tap ke arah yang dituju. Karakter harus diam saat menembak.
  Slime hijau yang tertembak langsung pecah jadi 2 slime kecil.
- Ambil item hati yang sesekali muncul untuk menambah nyawa (maksimal 3).
- Skor: +1 per detik bertahan, +1 per musuh tertembak, ditambah bonus 10 × nomor wave setiap wave selesai.
- Selesaikan wave 10 untuk menang. Di akhir setiap wave, pilih lanjut, simpan
  lalu keluar, atau keluar. Simpanan bisa dilanjutkan dari layar judul.

## Kontrol

| Aksi | Keyboard / gamepad | Layar sentuh |
| --- | --- | --- |
| Bergerak | WASD, tombol panah, D-pad, stik kiri | Sentuh di mana saja lalu geser; karakter ikut sejauh jari bergeser |
| Menembak (saat diam) | Double click ke arah tembakan | Double tap ke arah tembakan |
| Mulai | Enter, Spasi | Tap tombol Start |
| Pause | Esc, Start (gamepad) | Tombol pause, tombol Back |

Di laptop, kontrol sentuh bisa dicoba dengan klik dan seret mouse.

## Status fitur

*Terakhir diperbarui: 28 November 2026. Semua fitur sudah ada di `master` (PR #1–#7).*

| # | Fitur | Pemilik | Status | Catatan |
| --- | --- | --- | --- | --- |
| – | Dasar dari demo Dodge the Creeps | – | Selesai | |
| – | Orientasi potret, layar penuh, kontrol sentuh | – | Selesai | |
| 1 | High score tersimpan | C | Selesai | |
| 2 | Tombol pause | C | Selesai | Esc / Start gamepad / tombol Back; pause otomatis saat aplikasi kehilangan fokus |
| 3 | Nyawa (3) + item nyawa gratis | A | Selesai | Ikon hati di kiri atas; kuis hidup-lagi (#9) muncul saat nyawa terakhir habis |
| 4 | Jenis musuh berbeda (min. 3 dari 5) | B | Selesai | Kelima jenis sudah ada: Walker, Swimmer, Chaser, Dasher, Splitter |
| 5 | Wave dan sub-wave, 10 wave | B | Selesai | Termasuk komposisi musuh per sub-wave, batas musuh di layar, debug F2 |
| 6 | Simpan progress di akhir wave | A + C | Selesai | Layar akhir wave (Lanjut / Simpan & Keluar / Keluar); layar judul menampilkan "Lanjutkan" + "Main Baru" (dengan konfirmasi) bila ada simpanan |
| 7 | Menembak | A | Selesai | Double tap ke arah tembakan, hanya saat karakter diam; sprite `*_hit` untuk Walker/Chaser/slime kecil, warna merah untuk Swimmer/Dasher; peluru di collision layer 2; SFX `shoot.wav` dan `enemy_hit.wav` dari `tools/generate_wave_sfx.py` |
| 8 | Latar luar angkasa prosedural & tema visual | Andri | Selesai | Tema tenang (wave 1–3), dramatis (4–7), bahaya (8–10) |
| 9 | Kuis hidup-lagi (1x per wave) & dialog modal | Andri | Selesai | 44 soal: Logika, Python, JavaScript, HTML |
| 10 | Layar credit | C | Selesai | |
| 11 | Audio tambahan per wave | C | Selesai | Pitch musik naik per wave + SFX awal wave, sub-wave, wave selesai, menang |

Perbarui kolom Status setiap fitur masuk ke branch `master`.

### Sisa pekerjaan

- [x] Perbaikan akhir: setelah menang tidak lagi muncul "Game Over", pesan tengah layar membungkus kata
      agar tidak terpotong, kartu Credits final.
- [ ] **APK final** `v1.0` dari `master` terbaru (release, bukan debug), lalu tag `v1.0` dan GitHub Release.
- [ ] **Video presentasi tim** dan pengumpulan (lihat Jadwal dan Pengumpulan).

Pesan sub-wave di HUD ("Wave n/10 · s/3") tidak jadi dibuat; HUD menampilkan "Wave n/10".

## Aturan permainan

**Wave.** Satu wave = 3 sub-wave masing-masing 20 detik, dengan jeda 2 detik di
antaranya. Setiap wave makin cepat dan padat:

- Interval spawn = 1,0 × 0,91^(wave−1) detik (wave 1: 1,0 · wave 5: ±0,69 · wave 10: ±0,43)
- Kecepatan musuh = acak(150, 250) × (1 + 0,05 × (wave−1)) px/detik (wave 10: 218–363)
- Batas musuh di layar sekaligus = 5 + (wave−1); giliran spawn dilewati kalau sudah penuh
- Per sub-wave: komposisi musuh berganti (lihat Jenis musuh); sub-wave 3 di wave 4
  15% lebih padat (pengali interval 0,85)

Rata-rata musuh di layar: ±3 di wave 1, ±4 di wave 3, ±6 di wave 10. Semua angka ada
sebagai `@export` di `wave_manager.gd` dan bisa diubah di Inspector untuk balancing.

Saat menguji dari editor (build debug), tekan **F2** untuk langsung menyelesaikan wave
yang sedang berjalan.

**Jenis musuh.**

| Jenis | Sprite | Perilaku | Mulai muncul |
| --- | --- | --- | --- |
| Walker | Lalat | Lurus dengan arah acak | Wave 1 |
| Swimmer | Ikan hijau | Maju sambil bergelombang | Wave 1 |
| Chaser | Kelelawar | Lambat, membelok ke arah pemain selama 5 detik | Wave 2 |
| Dasher | Lebah | Diam 1 detik sambil berkedip, lalu melesat ke posisi pemain | Wave 3 |
| Splitter | Slime hijau | Lambat, pecah jadi 2 slime biru kecil setelah 2 detik | Wave 4 |

Jenis baru diperkenalkan berdua dengan Walker dulu, baru dicampur di sub-wave
berikutnya. Wave 5–10 memakai campuran acak dari semua jenis. Komposisinya ada di
tabel `WAVES` di `wave_manager.gd`.

**Nyawa.** 3 nyawa awal (maksimal 3), kebal 1,5 detik setelah tertabrak (berkedip,
musuh yang menabrak ikut hilang). Item nyawa muncul acak setiap 10–20 detik hanya
kalau nyawa belum penuh, bertahan 6 detik (berkedip di 2 detik terakhir), dan
muncul minimal 120 px dari pemain.

**Kuis hidup-lagi.** Saat nyawa terakhir habis dan jatah wave ini belum dipakai,
game di-pause dan muncul satu soal. Benar = hidup lagi dengan 1 nyawa dan kebal
3 detik; salah atau waktu habis = game over. Jatah kembali di awal wave berikutnya.

**Simpan progress.** Satu slot simpanan (wave berikutnya, skor, nyawa). Simpanan
dihapus saat game over, menang, atau saat memilih Main Baru (dengan konfirmasi).

## Pembagian tugas

| Anggota | Area | File utama |
| --- | --- | --- |
| A | Player: nyawa, item nyawa, logika simpan progress, (menembak) | `player.*`, `life_pickup.*`, `save_manager.gd` |
| B | Musuh dan wave: jenis musuh, sub-wave, kesulitan | `mob.*`, `enemies/`, `wave_manager.gd` |
| C | UI dan sistem: high score, pause, HUD, layar akhir wave dan judul | `hud.*`, `ui/` |

Kontribusi akhir menurut riwayat commit: **Andri Wahidin** (sistem wave awal, kuis hidup-lagi,
latar dan tema luar angkasa), **Arshika Septia Ramadhani** (pause, credits, audio per wave),
**Jaka Ramdani** (setup dan kontrol, karakter dan musuh, balancing wave, nyawa, simpan progress,
menembak, APK dan video demo).

Satu scene `.tscn` hanya diedit oleh pemiliknya, supaya tidak terjadi konflik merge.

## Jadwal

Jadwal fitur (Oktober–November) sudah selesai; semua fitur masuk `master` 14 November.
Jadwal pengumpulan UTS:

| Tanggal | Target |
| --- | --- |
| 28–29 Nov | Perbaikan akhir, README, Credits |
| 29–30 Nov | APK final `v1.0` dan GitHub Release; naskah video per segmen |
| 1–2 Des | Rekam demo gameplay dan presentasi |
| 2–3 Des | Edit dan ekspor video (MP4 1080p, 8–10 menit) |
| 4 Des | Cek akhir semua link |
| 5 Des | Kumpul (batas: Sabtu, 5 Desember 2026) |

## Pengumpulan

| Item | Isi | Link |
| --- | --- | --- |
| Repository GitHub | Kode lengkap, README ini, tag rilis `v1.0` | https://github.com/korancrew/dodge-em-all |
| APK final | `dodge-em-all-v1.0.apk`, release, di GitHub Releases | *(isi link)* |
| Video presentasi tim | 8–10 menit, ketiga anggota tampil; demo semua fitur sampai layar menang | *(isi link)* |
| GDD / GDLC final | Game Design Document versi 1.0 (PDF) | *(isi link)* |

## Build APK Android

1. Install OpenJDK 17 dan Android SDK (lewat Android Studio).
2. Godot: **Editor → Editor Settings → Export → Android**, isi `Java SDK Path` dan `Android SDK Path`.
3. **Editor → Manage Export Templates → Download and Install**.
4. **Project → Export → Android**, matikan **Export With Debug** (supaya tombol debug F2 tidak aktif),
   simpan ke folder `export/` atau `release/` (keduanya tidak ikut di-commit). Versi aplikasi: `1.0` (code 1).

Untuk tes cepat: aktifkan USB debugging di HP, sambungkan kabel, lalu klik ikon
Android di kanan atas editor.

## Struktur project

```
dodge-em-all/
├── main.tscn / main.gd      # aturan permainan, spawn, skor
├── player.tscn / player.gd  # karakter pemain, kontrol keyboard dan sentuh, nyawa, masa kebal, menembak
├── bullet.tscn / bullet.gd  # peluru pemain
├── life_pickup.*            # item hati (+1 nyawa)
├── mob.tscn / mob.gd        # musuh dasar
├── enemies/                 # walker, swimmer, chaser, dasher, splitter (+ splitter_small)
├── wave_manager.gd          # 10 wave × 3 sub-wave, komposisi musuh, kesulitan, batas musuh
├── hud.tscn / hud.gd        # skor, pesan, tombol, pause
├── credits.gd               # kartu credit dan logika tampilan/skip credit
├── quiz_bank.gd             # bank soal kuis hidup-lagi
├── quiz_panel.gd            # dialog modal kuis hidup-lagi
├── save_manager.gd          # autoload: simpan/muat high score dan progress (user://save.cfg)
├── space_background.*       # latar luar angkasa prosedural dan event acak
├── space_theme.gd           # warna dan gaya UI tema luar angkasa
├── wave_audio.gd            # pengatur audio adaptif wave (pitch naik, WAVE_MUSIC, sfx)
├── validate_quiz.py         # skrip cek kunci jawaban bank soal
├── tools/                   # skrip pembantu (generator sfx sintetis dan ikon nyawa)
│   └── demo/                # perekam video demo otomatis (Movie Maker Godot) + konversi AVI → MP4
├── art/, fonts/             # aset visual dan audio (art/audio/)
└── export/                  # hasil export (diabaikan Git)
```

## Cara kerja Git

1. `git pull` sebelum mulai kerja.
2. Buat branch per fitur: `git checkout -b fitur/nama-fitur`.
3. Commit kecil dan sering, lalu buka Pull Request ke `master`.
4. Folder `.godot/` dan `export/` tidak di-commit (sudah ada di `.gitignore`).

## Kredit

- Kode dan aset dasar dari
  [godotengine/godot-demo-projects](https://github.com/godotengine/godot-demo-projects)
  (lisensi di `LICENSE`, font Xolonium di `fonts/LICENSE.txt`). README asli
  demo disimpan di `README.original.md`.
- Aset tambahan, semuanya berlisensi CC0:
  - Ikon pause, resume, keluar, simpan: [Kenney Game Icons](https://opengameart.org/content/game-icons)
  - Ikon bintang jatah kuis: [Kenney UI Pack](https://kenney.nl/assets/ui-pack)
  - Pemain dan musuh: [Kenney Platformer Pack Redux](https://opengameart.org/content/platformer-pack-redux-360-assets)
    dan [Kenney Platformer Art: More Animations & Enemies](https://opengameart.org/content/platformer-art-more-animations-and-enemies)
  - Musik latar "House In a Forest Loop" oleh [HorrorPen](https://opengameart.org/content/loop-house-in-a-forest) (CC-BY 3.0)
  - Efek suara sintetis wave (`art/audio/*.wav`) dibuat dengan skrip generator Python `tools/generate_wave_sfx.py` (CC0 / Public Domain)
  - Ikon nyawa pixel-art (`art/hearts/heart_full.png`, `heart_empty.png`) dibuat dengan skrip generator Python `tools/generate_hearts.py` (CC0 / Public Domain)
