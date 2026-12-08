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
