# Architecture Decision Records (ADR) — Modul C

## ADR-1: Koordinasi Pencapaian Lintas Modul melalui AchievementTracker
Author: Andi Arjuna Putra (Junnzxy)

**Context:** Sistem pencapaian (`FR-PCP-01` s.d. `FR-PCP-03`) harus mengevaluasi 6 pencapaian yang dipicu dari tiga modul berbeda: memberi makan dan adopsi di Modul A (`Sahabat Pertama`, `Dokter Hewan`, `Keluarga Besar`, `Tumbuh Dewasa`), perubahan saldo dompet di Modul B maupun TW-04 (`Juragan`), dan klaim hadiah ekspedisi di Modul C (`Penjelajah`). Sesuai `NFR-ARS-05`, `NFR-ARS-06`, dan `NFR-ARS-07`, repository tidak boleh saling mengenal, logika lintas repository harus berada di domain/use-case layer, dan setiap perubahan data diumumkan melalui `ChangeNotifier`.

**Decision:** Memisahkan logika evaluasi pencapaian ke kelas domain `AchievementTracker` (`lib/domain/use_cases/achievement_tracker.dart`) yang mengamati `PetRepository`, `WalletRepository`, dan `ExpeditionRepository` via `addListener`, serta menerima event aksi spesifik (`onPetFed`, `onPetAdopted`, `evaluateOnTimeAdvance`) dari use case Modul A melalui callback di `lib/dependencies.dart`. Sebelum `AchievementTracker` mencatat transaksi koin `"Pencapaian: <nama>"` ke `WalletRepository`, status pencapaian ditandai terbuka lebih dulu lewat `AchievementRepository.markUnlocked`.

**Rationale:** Mengacu pada *Flutter Official App Architecture Guide* (*Domain Layer & Data Layer*), sebuah repository hanya bertanggung jawab atas satu sumber data dan tidak boleh bergantung pada repository lain; logika bisnis yang menggabungkan beberapa repository harus diletakkan di domain layer (`UseCase` / domain coordinator). Selain itu, dokumentasi `ChangeNotifier` di Flutter menekankan pembaruan state guard sebelum memicu notifikasi hilir agar listener tidak masuk ke loop rekursif.

**Rejected alternative:** Menaruh pengecekan pencapaian langsung di dalam `WalletRepositoryImpl`, `PetRepositoryImpl`, dan `ExpeditionRepositoryImpl`. Alternatif ini ditolak karena melanggar `NFR-ARS-05` (repository menjadi saling bergantung), mengacaukan tanggung jawab persistensi, dan menyulitkan unit testing dengan fake repository.

**Consequences:** Modul A, B, dan C tetap terisolasi dan dapat diuji terpisah dengan fake repository (`NFR-TST-01`). Biaya tambahannya adalah `Dependencies` (`lib/dependencies.dart`) harus menyambungkan callback serta listener `AchievementTracker` dan memanggil `dispose()` saat aplikasi ditutup. Penambahan pencapaian baru di masa depan cukup dilakukan di `ExpeditionRules` dan `AchievementTracker` tanpa mengubah kode repository.

---

## ADR-2: Penyelesaian Ekspedisi Saat Waktu Maju dengan Urutan Deterministik
Author: Andi Arjuna Putra (Junnzxy)

**Context:** Pada `FR-WKT-02` dan `FR-EKS-04`, saat waktu maju satu atau beberapa jam, peliharaan yang sedang berekspedisi harus tetap mengalami `Hunger +5` pada jam `endHour`, baru kemudian status ekspedisinya berakhir dan berubah menjadi satu `PendingReward` untuk diklaim. Selain itu, `AdvanceTimeUseCase` berada di Modul A yang tidak boleh bergantung langsung pada `ExpeditionRepositoryImpl` di Modul C (`NFR-ARS-05`, `NFR-ARS-06`).

**Decision:** Mempertahankan status ekspedisi tetap aktif di `ExpeditionRepository` hingga langkah `onCheckFinishedExpeditions(nextHour)` dipanggil di akhir setiap iterasi jam dalam `AdvanceTimeUseCase.call`. Urutan per jam di `AdvanceTimeUseCase` adalah: (1) periksa `isPetOnExpedition(pet.id)` untuk menerapkan `Hunger +5` dan `Age +1`, (2) simpan `GameClock` dan `PetRepository`, (3) beri uang saku jika `nextHour % 24 == 0`, (4) panggil `ExpeditionRepository.completeFinishedExpeditions(nextHour)` untuk memindahkan ekspedisi dengan `endHour <= currentHour` menjadi `PendingReward`, dan (5) panggil `onEvaluateAchievements(nextHour, survivingPets)`.

**Rationale:** Mengacu pada prinsip *Dependency Inversion* dalam *Flutter App Architecture* dan buku acuan *Clean Architecture* (Robert C. Martin), modul inti waktu (`AdvanceTimeUseCase`) mendefinisikan abstraksi berupa parameter fungsi/callback (`isPetOnExpedition`, `onCheckFinishedExpeditions`, `onEvaluateAchievements`) sementara composition root (`lib/dependencies.dart`) menyuntikkan implementasi Modul C. Hal ini menjaga arah ketergantungan tetap bersih dan menghindari ketergantungan sirkular antar modul.

**Rejected alternative:** Mengubah status ekspedisi menjadi selesai lebih dulu sebelum menghitung stat jam `nextHour`, atau membiarkan `ExpeditionScreen` mengecek `currentHour >= endHour` di layer UI saat layar dibuka. Alternatif pertama melanggar `FR-EKS-04` karena pet kehilangan `Hunger +5` di jam terakhir ekspedisi; alternatif kedua melanggar `NFR-ARS-02` dan menyebabkan `PetViewModel` di tab Pets tidak mengetahui bahwa pet sudah pulang sebelum tab Expeditions dibuka.

**Consequences:** Perilaku `FR-EKS-04` dan `FR-WKT-02` menjadi deterministik di setiap lompatan waktu (baik lewat `Lewati 1 Jam` maupun `Tidur` 3 jam), serta mudah diverifikasi lewat unit test tanpa UI. Sebagai konsekuensinya, setiap callback opsional di `AdvanceTimeUseCase` wajib disambungkan di `lib/dependencies.dart`; jika lupa disambungkan, ekspedisi tidak akan pernah menghasilkan hadiah pending.

---

## ADR-3: Memisahkan Kontrak Repository dan Implementasinya
Author: Jovian Pieter

**Context:** Modul A, B, dan C saling membutuhkan data (contoh: `FeedPetUseCase` butuh stok barang dari Modul B, `PlayPetUseCase` & `AdoptPetUseCase` butuh saldo koin dari Modul B, dan Modul B/C butuh jam saat ini dari `GameClockRepository` Modul A). Sesuai `NFR-ARS-06` dan `NFR-ARS-07`, antar modul tidak boleh saling mengakses implementasi langsung dan semua layar harus otomatis ikut berubah saat jam atau data pet berubah.

**Decision:** Semua kontrak repository dibuat sebagai **abstract class** turunan `ChangeNotifier` di `lib/domain/repositories/` (`PetRepository`, `GameClockRepository`, `WalletRepository`, `InventoryRepository`, `ShopRepository`, `ExpeditionRepository`, `AchievementRepository`). Sementara kode penyimpanannya diletakkan terpisah di `lib/data/repositories/` (`PetRepositoryImpl`, `GameClockRepositoryImpl`, dll.) dan digabungkan di satu file `lib/dependencies.dart` (`NFR-ARS-04`).

**Rationale:** Mengacu pada *Flutter Guide to App Architecture* (pola Repository & *Single Source of Truth*): memisahkan kontrak abstrak dari implementasi membuat setiap bagian kode hanya bergantung pada interface, sehingga lebih rapi dan mudah diuji.

**Rejected alternative:** Langsung meng-import kelas `Impl` (seperti `WalletRepositoryImpl` atau `PetRepositoryImpl`) di modul lain. Ditolak karena melanggar `NFR-ARS-06`, membuat antar modul saling terikat, dan menyulitkan pembuatan fake repository untuk unit test (`NFR-TST-01`).

**Consequences:** Kerja tim per modul jadi lebih mudah karena bisa dikerjakan paralel dan gampang dites memakai `FakePetRepository` serta `FakeGameClockRepository`. Kekurangannya, kita harus membuat file interface tambahan dan sepakat dengan tim setiap kali mengubah nama method kontrak.

---

## ADR-4: Implementasi Twist Kelompok TW-04 dan TW-10 di Modul A
Author: Jovian Pieter

**Context:** Kelompok mendapat twist **TW-04** (main 3 kali berturut-turut dengan pet sama tanpa waktu maju dapat bonus +10 koin) dan **TW-10** (jika Energi jadi 0 karena waktu maju, pet otomatis tidur 3 jam) sesuai *Appendix A*. Kedua aturan ini berkaitan dengan `FR-PET-03`, `FR-PET-04`, `FR-WKT-02`, dan harus tetap tersimpan saat aplikasi ditutup (`NFR-DAT-01`) dengan angka aturan di satu tempat (`NFR-ARS-10`).

**Decision:** Angka aturan disimpan di `PetRules` (`playStreakTarget`, `playStreakBonusCoins`, `forcedSleepDurationHours`). Untuk **TW-04**, data streak (`lastPlayedPetId`, `playStreakCount`) disimpan di `PetRepository` / `PetRepositoryImpl`, dicek di `PlayPetUseCase` untuk memberi bonus koin, dan di-reset ke `0` oleh `AdvanceTimeUseCase` saat jam maju. Untuk **TW-10**, `AdvanceTimeUseCase` mengecek jika energi menyentuh `0` lalu mengisi `remainingSleepHours = 3` pada model `Pet`, dan `PlayPetUseCase`, `SleepPetUseCase`, serta `StartExpeditionUseCase` menolak aksi selama `pet.isSleeping` bernilai `true`.

**Rationale:** Mengacu pada *Flutter Guide to App Architecture* (bagian *Domain Layer — Use Cases*): aturan bisnis yang menggabungkan beberapa proses (ubah stat pet, jam, dan koin) harus ditaruh di UseCase, bukan di ViewModel atau UI, supaya kode tetap rapi dan mudah diuji (`NFR-ARS-05`).

**Rejected alternative:** Menyimpan hitungan streak `TW-04` dan status tidur paksa `TW-10` sebagai variabel biasa di `PetViewModel`. Ditolak karena datanya akan hilang saat aplikasi ditutup (`NFR-DAT-01`) dan tidak bisa dibaca oleh Modul C saat mengecek apakah pet boleh berangkat ekspedisi.

**Consequences:** Kedua twist otomatis tersimpan ke penyimpanan lokal, berlaku konsisten di semua tab, dan mudah diuji lewat unit test. Biayanya, `PetRepositoryImpl` perlu menyimpan 2 data tambahan (`lastPlayedPetId`, `playStreakCount`) dan model `Pet` menyimpan field `remainingSleepHours`.
