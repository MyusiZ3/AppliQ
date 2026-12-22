import '../../constants/app_enums.dart';
import 'base_language.dart';

class IdLanguage implements BaseLanguage {
  // Navigation
  @override
  String get navHome => 'Home';
  @override
  String get navApplications => 'Lamaran';
  @override
  String get navSchedule => 'Jadwal';
  @override
  String get navStats => 'Statistik';
  @override
  String get navAnalytics => 'Analitik';
  @override
  String get navProfile => 'Profil';

  // Common Actions & Labels
  @override
  String get cancel => 'Batal';
  @override
  String get save => 'Simpan';
  @override
  String get delete => 'Hapus';
  @override
  String get edit => 'Edit';
  @override
  String get close => 'Tutup';
  @override
  String get search => 'Cari...';
  @override
  String get filter => 'Filter';
  @override
  String get sort => 'Urutkan';
  @override
  String get reset => 'Reset';
  @override
  String get apply => 'Terapkan';
  @override
  String get confirm => 'Konfirmasi';
  @override
  String get done => 'Selesai';
  @override
  String get back => 'Kembali';
  @override
  String get retry => 'Coba Lagi';
  @override
  String get loading => 'Memuat...';
  @override
  String get empty => 'Tidak ada data';
  @override
  String get comingSoon => 'Segera Hadir';
  @override
  String get viewAll => 'Lihat Semua';
  @override
  String get openInDrive => 'Buka di Google Drive';
  @override
  String get scheduleDateLabel => 'Jadwal';
  @override
  String get connectionIssueTitle => 'Koneksi Sedang Terkendala';
  @override
  String get connectionIssueDesc => 'Tidak dapat terhubung ke server. Periksa jaringan internet Anda atau coba sesaat lagi.';
  @override
  String get offlineModeBanner => 'Mode Offline • Menampilkan data tersimpan';
  @override
  String get syncingData => 'Menyinkronkan data...';

  // Home Screen
  @override
  String get greetingMorning => 'Selamat Pagi';
  @override
  String get greetingAfternoon => 'Selamat Siang';
  @override
  String get greetingEvening => 'Selamat Sore';
  @override
  String get greetingNight => 'Selamat Malam';
  @override
  String get homeSubtitle => 'Pantau perjalanan karirmu hari ini';
  @override
  String get homeSearchHint => 'Cari perusahaan atau posisi...';
  @override
  String get statTotal => 'Total Lamaran';
  @override
  String get statActive => 'Sedang Proses';
  @override
  String get statInterview => 'Interview';
  @override
  String get statOffering => 'Offering';
  @override
  String get recentApplications => 'Lamaran Terbaru';
  @override
  String get quickAddApplication => 'Lamaran';
  @override
  String get quickSchedule => 'Jadwal';
  @override
  String get quickTemplate => 'Template';
  @override
  String get quickExport => 'Ekspor';
  @override
  String get quickAddTooltip => 'Catat lamaran kerja baru';
  @override
  String get upcomingReminders => 'Pengingat Mendatang';
  @override
  String get noReminders => 'Tidak ada jadwal atau interview mendatang';
  @override
  String get emptyRecentApps => 'Belum ada lamaran tersimpan';
  @override
  String get emptyRecentAppsDesc => 'Mulai tambahkan lowongan pekerjaan yang sedang kamu ikuti.';
  @override
  String get addFirstApp => 'Catat Lamaran Pertama';
  @override
  String get applicationSummary => 'Ringkasan Lamaran';
  @override
  String get statsButton => 'Statistik';
  @override
  String get appliedLabel => 'Dilamar';
  @override
  String get nextSchedule => 'Jadwal Terdekat';
  @override
  String get openMeetingLink => 'Buka Link Meeting';
  @override
  String get viewDetails => 'Lihat Detail';
  @override
  String get followUpNeeded => 'Perlu Follow-up';
  @override
  String get sendFollowUpEmail => 'Kirim Email Follow-up';
  @override
  String get appliedCompanies => 'Perusahaan Dilamar';
  @override
  String get noAppliedCompanies => 'Belum ada daftar perusahaan yang dilamar.';
  @override
  String get salaryUndisclosed => 'Gaji Dirahasiakan';
  @override
  String get perMonth => '/ bln';
  @override
  String positionsCount(int count) => '$count Posisi';
  @override
  String applicationsCount(int count) => '$count Lamaran';
  @override
  String staleAppSingle(String company) => 'Lamaran di $company sudah > 7 hari tanpa kabar status.';
  @override
  String staleAppMulti(int count, String company) => '$count lamaran termasuk di $company sudah > 7 hari tanpa respon.';

  // Applications List Screen
  @override
  String get applicationsTitle => 'Daftar Lamaran';
  @override
  String get allStatusTab => 'Semua';
  @override
  String get searchApplicationPlaceholder => 'Cari posisi, perusahaan, lokasi...';
  @override
  String get filterStatus => 'Filter Status';
  @override
  String get filterPortal => 'Portal Lowongan';
  @override
  String get filterWorkSystem => 'Sistem Kerja';
  @override
  String get filterEmploymentType => 'Tipe Pekerjaan';
  @override
  String get sortNewest => 'Paling Baru Dilamar';
  @override
  String get sortOldest => 'Paling Lama Dilamar';
  @override
  String get sortCompanyAZ => 'Perusahaan (A - Z)';
  @override
  String get sortSalaryHighest => 'Gaji Tertinggi';
  @override
  String get sortStarredFirst => 'Ditandai Dahulu';
  @override
  String get noApplicationsFound => 'Tidak ada lamaran yang sesuai kriteria';
  @override
  String get clearFilters => 'Reset Filter';
  @override
  String get deleteApplicationConfirmTitle => 'Hapus Lamaran?';
  @override
  String get deleteApplicationConfirmMessage => 'Lamaran ini dan seluruh riwayat tahap interview akan dihapus permanen.';
  @override
  String get listView => 'Tampilan List';
  @override
  String get kanbanBoard => 'Papan Kanban';
  @override
  String get starred => 'Ditandai';
  @override
  String get emptyKanban => 'Kosong';
  @override
  String get noApplicationsYet => 'Belum Ada Lamaran';
  @override
  String get noApplicationsYetMsg => 'Mulai catat lowongan dan tahapan lamaran kerjamu dengan rapi.';
  @override
  String get newApplicationBtn => 'Catat Lamaran Baru';

  // Application Detail Screen
  @override
  String get applicationDetailTitle => 'Detail Lamaran';
  @override
  String get overviewTab => 'Ringkasan';
  @override
  String get timelineTab => 'Tahapan & Catatan';
  @override
  String get companyInfo => 'Informasi Perusahaan';
  @override
  String get salaryDetails => 'Ekspektasi & Penawaran Gaji';
  @override
  String get salaryExpectation => 'Ekspektasi Gaji';
  @override
  String get salaryOffered => 'Penawaran Gaji';
  @override
  String get appliedOn => 'Dilamar pada';
  @override
  String get notesTitle => 'Catatan Tambahan';
  @override
  String get noNotes => 'Belum ada catatan untuk lamaran ini.';
  @override
  String get jobUrlLabel => 'Tautan Lowongan Kerja';
  @override
  String get openJobUrl => 'Buka Link';
  @override
  String get updateStatus => 'Ubah Status';
  @override
  String get selectNewStatus => 'Pilih Status Lamaran';
  @override
  String get addTimelineStage => 'Tambah Catatan Tahap';
  @override
  String get editTimelineStage => 'Edit Catatan Tahap';
  @override
  String get deleteTimelineStage => 'Hapus Tahap';
  @override
  String get stageNameLabel => 'Nama Tahap (cth: HR Interview, User Test)';
  @override
  String get stageDateLabel => 'Tanggal / Jadwal';
  @override
  String get stageNotesLabel => 'Catatan / Pertanyaan / Feedback';
  @override
  String get cvAttachmentTitle => 'Attached Document';
  @override
  String get savedInDrive => 'Tersimpan di Google Drive';
  @override
  String get uploadCvToDrive => 'Upload Dokumen';
  @override
  String get manageAttachment => 'Kelola Berkas Lampiran';
  @override
  String get deleteFromDrive => 'Hapus Permanen dari Google Drive';
  @override
  String get detachOnly => 'Lepas Lampiran Saja';
  @override
  String get updateStageStatusTitle => 'Update Status Tahap';
  @override
  String get stageOptionPassed => 'Lolos / Selesai';
  @override
  String get stageOptionNext => 'Lanjut Tahap Berikutnya';
  @override
  String get stageOptionOffering => 'Diterima / Offering';
  @override
  String get stageOptionWaiting => 'Menunggu (Waiting)';
  @override
  String get stageOptionFailed => 'Tidak Lolos (Gagal)';
  @override
  String get deleteStageConfirmTitle => 'Hapus Catatan Tahap?';
  @override
  String get deleteStageConfirmMessage => 'Catatan tahap wawancara ini akan dihapus.';
  @override
  String get noStagesRecorded => 'Belum ada catatan tahapan wawancara.';
  @override
  String get addStagePrompt => 'Tambahkan jadwal interview, tes teknikal, atau review berkas.';
  @override
  String get interviewerLabel => 'Pewawancara / Tim HR';
  @override
  String get interviewerHint => 'Cth: Budi (HR Lead)';
  @override
  String get meetingLinkLabel => 'Link Meeting / Video Call';
  @override
  String get meetingLinkHint => 'https://meet.google.com/...';
  @override
  String get openMeetingButton => 'Buka Link Pertemuan';
  @override
  String get quickStagesTitle => 'Pilihan Cepat Tahapan';
  @override
  String get stageStatusResult => 'Hasil / Status Tahap';
  @override
  String get stageNotesPlaceholder => 'Pertanyaan yang ditanyakan, kesan, kisi-kisi...';
  @override
  String get editApplicationTooltip => 'Edit Lamaran';
  @override
  String get deleteTooltip => 'Hapus';
  @override
  String get jobSourceLabel => 'Sumber Lowongan';
  @override
  String get openUrl => 'Buka URL';
  @override
  String get attachedDriveFiles => 'Berkas & CV (Google Drive)';
  @override
  String get noCvAttached => 'Belum ada berkas CV yang dilampirkan. Edit lamaran untuk mengupload ke Google Drive.';
  @override
  String get recruitmentStages => 'Tahapan Rekrutmen';
  @override
  String get addStageBtn => 'Tambah Tahap';
  @override
  String get noStagesMsg => 'Belum ada jadwal wawancara atau tahapan tes dicatat.';
  @override
  String get editStage => 'Edit Tahap';
  @override
  String get deleteStage => 'Hapus Tahap';
  @override
  String get deleteStageConfirm => 'Hapus Tahap?';
  @override
  String deleteStageMsg(String stageName) => 'Hapus tahap "$stageName" dari lamaran ini?';
  @override
  String get stageDeletedSuccess => 'Tahap berhasil dihapus';
  @override
  String get stageResultUpdated => 'Status tahap berhasil diperbarui';

  // Application Form Screen
  @override
  String get createApplicationTitle => 'Tambah Lamaran Baru';
  @override
  String get editApplicationTitle => 'Edit Data Lamaran';
  @override
  String get vacancyInfoSection => 'Informasi Lowongan';
  @override
  String get companyNameLabel => 'Nama Perusahaan *';

  @override
  String get aboutCompany => 'Tentang Perusahaan';

  @override
  String get companyAboutHint => 'Tulis deskripsi singkat perusahaan';

  @override
  String get companyAboutEmpty => 'Belum ada deskripsi.';

  @override
  String get companyAboutLoadError => 'Deskripsi gagal dimuat.';

  @override
  String get companyAboutReload => 'Muat ulang Tentang Perusahaan';

  @override
  String get companyAboutTooLong => 'Deskripsi maksimal 2.000 karakter.';

  @override
  String get companyAboutNewHelp => 'Deskripsi yang sudah ada bisa diubah lewat Edit Perusahaan.';

  @override
  String get companyAboutAlreadyExists => 'Lamaran tersimpan. Deskripsi perusahaan yang sudah ada tetap digunakan.';

  @override
  String get companyAboutSaveError => 'Lamaran tersimpan. Deskripsi perusahaan gagal disimpan. Coba lagi lewat Edit Perusahaan.';
  @override
  String get companyNameHint => 'e.g. GoTo, Shopee, BCA, Telkom';
  @override
  String get companyNameRequired => 'Nama perusahaan wajib diisi';
  @override
  String get positionTitleLabel => 'Posisi / Role *';
  @override
  String get positionTitleHint => 'e.g. Flutter Developer, Product Manager';
  @override
  String get positionTitleRequired => 'Posisi pekerjaan wajib diisi';
  @override
  String get locationLabel => 'Lokasi Perusahaan';
  @override
  String get locationHint => 'e.g. Jakarta Selatan, Remote, Bandung';
  @override
  String get workTypeAndSystemSection => 'Tipe & Sistem Kerja';
  @override
  String get employmentTypeLabel => 'Tipe Pekerjaan';
  @override
  String get workSystemLabel => 'Sistem Kerja';
  @override
  String get jobPortalSection => 'Portal / Sumber Lowongan';
  @override
  String get otherPortalHint => 'Tuliskan nama portal atau sumber';
  @override
  String get jobUrlSection => 'Tautan Lowongan';
  @override
  String get jobUrlHint => 'https://linkedin.com/jobs/...';
  @override
  String get currentStatusSection => 'Status Saat Ini';
  @override
  String get appliedDateLabel => 'Tanggal Melamar';
  @override
  String get salarySection => 'Ekspektasi & Penawaran Gaji';
  @override
  String get salaryExpectationHint => 'Cth: 15.000.000 (Ekspektasi)';
  @override
  String get salaryOfferedHint => 'Cth: 16.500.000 (Ditawarkan)';
  @override
  String get notesSection => 'Catatan Tambahan';
  @override
  String get notesHint => 'Kebutuhan loker, kontak referral, poin penting...';
  @override
  String get saveApplicationButton => 'Simpan Lamaran';
  @override
  String get updateApplicationButton => 'Simpan Perubahan';

  // Dashboard / Analytics Screen
  @override
  String get analyticsTitle => 'Analitik Karir';
  @override
  String get pipelineFunnel => 'Kategori Status';
  @override
  String get systemsAndPortals => 'Sistem & Portal';
  @override
  String get successRateTitle => 'Tingkat Keberhasilan Lamaran';
  @override
  String get interviewCallsRate => 'Panggilan Interview';
  @override
  String get hiredRate => 'Diterima Kerja';
  @override
  String get topPortals => 'Portal Kerja Paling Efektif';
  @override
  String get monthlyApplications => 'Aktivitas Lamaran Bulanan';
  @override
  String get responseRate => 'Rasio Dipanggil Interview';
  @override
  String get offerRate => 'Rasio Diterima / Offer';
  @override
  String get totalApplicationsMetric => 'Total Lamaran';
  @override
  String get interviewStageMetric => 'Total Interview';
  @override
  String get offeringMetric => 'Total Offering';
  @override
  String get hiredMetric => 'Diterima Kerja';
  @override
  String get statusDistribution => 'Distribusi Status Lamaran';
  @override
  String get stageMilestones => 'Pencapaian Tahap (Funnel)';
  @override
  String get currentStatusTab => 'Status Terkini';
  @override
  String get milestonesReached => 'Pencapaian Tahap:';
  @override
  String get everInterviewed => 'Pernah Interview';
  @override
  String get everOffered => 'Pernah Offering';
  @override
  String get workSystemDistribution => 'Distribusi Sistem Kerja';
  @override
  String get noWorkSystemData => 'Belum ada data sistem kerja';
  @override
  String get portalSources => 'Sumber Portal Lowongan';
  @override
  String get noPortalData => 'Belum ada data portal lowongan';
  @override
  String get noAnalyticsDataTitle => 'Belum Ada Data Statistik';
  @override
  String get noAnalyticsDataMessage => 'Statistik, rasio panggilan interview, dan efektivitas portal loker akan dihitung otomatis saat kamu mulai mencatat lamaran.';

  // Schedule Screen
  @override
  String get scheduleTitle => 'Jadwal & Agenda';
  @override
  String get searchScheduleHint => 'Cari perusahaan, posisi, atau tahap...';
  @override
  String get upcomingTab => 'Mendatang';
  @override
  String get allAgendaTab => 'Semua Agenda';
  @override
  String get noScheduleTitle => 'Belum Ada Jadwal';
  @override
  String get noScheduleMessage => 'Belum ada tahapan interview atau deadline yang tersimpan. Jadwal akan otomatis muncul saat kamu mencatat agenda.';
  @override
  String get refreshSchedule => 'Perbarui Jadwal';
  @override
  String get noScheduleFoundTitle => 'Tidak Ada Jadwal Ditemukan';
  @override
  String noScheduleFoundMessage(String query) => 'Tidak ada agenda wawancara atau tahapan yang cocok dengan kata kunci "$query".';
  @override
  String get resetSearch => 'Reset Pencarian';
  @override
  String get noUpcomingScheduleTitle => 'Tidak Ada Jadwal Mendatang';
  @override
  String get noUpcomingScheduleMessage => 'Semua jadwal sudah terlewati atau belum ada agenda baru yang dijadwalkan.';
  @override
  String get noPastScheduleMessage => 'Belum ada catatan tahapan atau wawancara.';
  @override
  String get sectionOverdue => 'Terlewat';
  @override
  String get sectionOverdueSubtitle => 'Jadwal belum selesai/diupdate';
  @override
  String get sectionToday => 'Hari Ini';
  @override
  String get sectionTodaySubtitle => 'Agenda yang harus diikuti hari ini';
  @override
  String get sectionThisWeek => 'Minggu Ini';
  @override
  String get sectionThisWeekSubtitle => 'Agenda dalam 7 hari ke depan';
  @override
  String get sectionUpcoming => 'Mendatang';
  @override
  String get sectionUpcomingSubtitle => 'Agenda lebih dari 7 hari ke depan';
  @override
  String get sectionHistory => 'Riwayat Selesai';
  @override
  String get sectionHistorySubtitle => 'Agenda yang sudah selesai/terlewati';
  @override
  String get interviewerPrefix => 'Pewawancara: ';
  @override
  String get openMeetingRoom => 'Buka Link Pertemuan';
  @override
  String get syncToCalendar => 'Sync ke Kalender';
  @override
  String get calendarSyncSuccess => 'Membuka Google Calendar...';
  @override
  String statusUpdatedTo(String status) => 'Status diubah ke $status';
  @override
  String get dragToMove => 'Tahan & geser untuk ubah status';

  // Profile & Settings Screen
  @override
  String get profileTitle => 'Profil & Pengaturan';
  @override
  String get accountSection => 'Akun';
  @override
  String get preferencesSection => 'Preferensi Aplikasi';
  @override
  String get dataSection => 'Data & Cadangan';
  @override
  String get aboutSection => 'Tentang AppliQ';
  @override
  String get themeSetting => 'Tema Tampilan';
  @override
  String get accentSetting => 'Gaya Warna Aksen';
  @override
  String get languageSetting => 'Pilih Bahasa';
  @override
  String get notificationsSetting => 'Notifikasi & Pengingat';
  @override
  String get exportDataSetting => 'Export Data (Excel / CSV / PDF)';
  @override
  String get googleDriveSetting => 'Integrasi Google Drive';
  @override
  String get connected => 'Terhubung';
  @override
  String get disconnected => 'Belum Terhubung';
  @override
  String get disconnectDriveConfirm => 'Putuskan Google Drive?';
  @override
  String get disconnectDriveMessage => 'Kamu bisa menghubungkan kembali akun kapan saja untuk upload berkas CV.';
  @override
  String get logoutButton => 'Keluar Akun';
  @override
  String get logoutConfirmTitle => 'Keluar dari AppliQ?';
  @override
  String get logoutConfirmMessage => 'Semua datamu tetap tersimpan aman di cloud dan dapat diakses kembali saat login.';
  @override
  String get appVersion => 'Versi AppliQ';

  // Edit Profile Screen
  @override
  String get editProfileTitle => 'Edit Profile';
  @override
  String get googleEmailLabel => 'Email Akun Google';
  @override
  String get googleEmailDesc => 'Disinkronkan dari Google';
  @override
  String get fullNameLabel => 'Nama Lengkap';
  @override
  String get fullNameHint => 'Masukkan nama lengkap';
  @override
  String get fullNameEmptyError => 'Nama lengkap tidak boleh kosong';
  @override
  String get usernameLabel => 'Username';
  @override
  String get phoneLabel => 'Nomor Telepon / WhatsApp';
  @override
  String get targetRoleLabel => 'Posisi Impian / Target Role';
  @override
  String get targetRoleHint => 'Contoh: Flutter Developer / UI Designer';
  @override
  String get saveChangesButton => 'Save Changes';
  @override
  String get deleteAccountButton => 'Delete Account';
  @override
  String get deleteAccountConfirmTitle => 'Hapus Akun Permanen?';
  @override
  String get deleteAccountConfirmMessage => 'Seluruh data lamaran, riwayat interview, dan catatan kamu akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.';
  @override
  String get profileUpdatedSuccess => 'Profil berhasil diperbarui!';
  @override
  String get accountDeletedSuccess => 'Akun berhasil dihapus';

  // Notification Sheet
  @override
  String get notificationCenterTitle => 'Pusat Notifikasi';
  @override
  String get noUrgentReminders => 'Tidak ada tindak lanjut';
  @override
  String activeRemindersCount(int count) => '$count pengingat aktif';
  @override
  String get pushNotificationTestTitle => 'Push Notification Popup';
  @override
  String get pushNotificationTestDesc => 'Tes pop-up alarm di status bar perangkat.';
  @override
  String get testNotificationButton => 'Tes Notif';
  @override
  String get testNotificationSentToast => 'Notifikasi uji coba berhasil dikirim ke perangkat!';
  @override
  String get interviewAgendaSection => 'Agenda';
  @override
  String get followUpNeededSection => 'Tindak lanjut';
  @override
  String appliedDaysAgo(int days) => 'Dilamar $days hari lalu';
  @override
  String get emailHrButton => 'Kontak HR';
  @override
  String get markAsReadButton => 'Tandai dibaca';
  @override
  String get markAllAsReadButton => 'Tandai semua dibaca';
  @override
  String get markedAsReadToast => 'Notifikasi ditandai sudah dibaca.';
  @override
  String get markedAllAsReadToast => 'Semua pengingat follow-up ditandai dibaca.';
  @override
  String get allSchedulesSafeTitle => 'Semua sudah beres';
  @override
  String get allSchedulesSafeDesc => 'Jadwal wawancara, tes, dan pengingat tindak lanjut akan muncul di sini.';

  // HR Templates Sheet
  @override
  String get hrTemplatesSheetTitle => 'Template Pesan HR';
  @override
  String get hrTemplatesSheetSubtitle => 'Format email profesional siap salin & pakai.';
  @override
  String get categoryAll => 'Semua';
  @override
  String get categoryFollowUp => 'Follow-up';
  @override
  String get categoryInterview => 'Interview';
  @override
  String get categoryOffering => 'Offering';
  @override
  String get copySubjectButton => 'Salin Subject';
  @override
  String get copyBodyButton => 'Salin Body Email';
  @override
  String copiedToast(String label) => '$label berhasil disalin ke clipboard!';

  // Language Modal
  @override
  String get languageModalTitle => 'Pilih Bahasa (Language)';
  @override
  String get languageModalSubtitle => 'Pilih bahasa antarmuka aplikasi';
  @override
  String get languageIdName => 'Bahasa Indonesia';
  @override
  String get languageIdSubtitle => 'Bahasa Indonesia (Standar)';
  @override
  String get languageEnName => 'English';
  @override
  String get languageEnSubtitle => 'English (United States)';
  @override
  String get languageJaName => '日本語';
  @override
  String get languageJaSubtitle => 'Japanese (Nihongo)';
  @override
  String get languageKoName => '한국어';
  @override
  String get languageKoSubtitle => 'Korean (Hangugeo)';
  @override
  String get languageComingSoonToast => 'Bahasa ini akan segera hadir pada update berikutnya!';

  // Export Sheet
  @override
  String get exportSheetTitle => 'Export Data Lamaran';
  @override
  String get exportSheetSubtitle => 'Unduh laporan data lamaran kerjamu';
  @override
  String get exportFormat => 'Format Berkas';
  @override
  String get exportDateRange => 'Rentang Waktu';
  @override
  String get exportAllTime => 'Semua Waktu';
  @override
  String get exportThisMonth => 'Bulan Ini';
  @override
  String get exportLast3Months => '3 Bulan Terakhir';
  @override
  String get exportThisYear => 'Tahun Ini';
  @override
  String get exportButton => 'Export & Bagikan Berkas';
  @override
  String get exportSuccess => 'Data berhasil diexport!';
  @override
  String get exportEmpty => 'Tidak ada data lamaran untuk diexport.';

  // Toasts & Snackbars
  @override
  String get errorOccurred => 'Terjadi kesalahan. Silakan coba lagi.';
  @override
  String get successSaved => 'Lamaran berhasil dicatat.';
  @override
  String get successUpdated => 'Lamaran berhasil diperbarui.';
  @override
  String get successDeleted => 'Lamaran berhasil dihapus.';
  @override
  String get fileUploadedDrive => 'Berkas berhasil diupload ke Google Drive.';
  @override
  String get fileDeletedDrive => 'Berkas berhasil dihapus dari Google Drive.';
  @override
  String get attachmentDetached => 'Lampiran berkas berhasil dilepaskan.';
  @override
  String get fillRequiredFields => 'Isi nama perusahaan dan posisi terlebih dahulu.';

  // Login Screen
  @override
  String get loginTagline => 'Kelola & pantau setiap tahapan\nlamaran kerjamu secara real-time.';
  @override
  String get signInWithGoogle => 'Sign in with Google';
  @override
  String get termsPrefix => 'Dengan masuk, kamu menyetujui ';
  @override
  String get termsOfService => 'Ketentuan Layanan';
  @override
  String get andConjunction => ' dan ';
  @override
  String get privacyPolicy => 'Kebijakan Privasi';
  @override
  String get termsContent => 'Dengan menggunakan AppliQ, kamu setuju untuk menggunakan aplikasi ini untuk keperluan pencatatan lamaran kerja secara bertanggung jawab. Data kamu disimpan secara aman menggunakan protokol enkripsi standar industri.';
  @override
  String get privacyContent => 'AppliQ menghormati dan menjaga privasi datamu. Seluruh data lamaran, profil, dan kontak hanya dapat diakses oleh pemilik akun dan tidak pernah dibagikan kepada pihak ketiga tanpa persetujuan eksplisit.';
  @override
  String welcomeUser(String name) => 'Selamat datang, $name!';

  // Status Feedback Text
  @override
  String get feedbackSubmittedToday => 'Dikirim hari ini';
  @override
  String feedbackSubmittedDaysAgo(int days) => 'Dikirim $days hari yang lalu';
  @override
  String get feedbackNoResponse30Days => 'Tidak ada respon > 30 hari';
  @override
  String get feedbackStayMotivated => 'Semangat, masih ada kesempatan lainnya';
  @override
  String feedbackCurrentStage(String stageName) => 'Kamu sedang dalam tahap $stageName';

  // Legal (Terms of Service & Privacy Policy Modals)
  @override
  String get termsModalTitle => 'Ketentuan Layanan';
  @override
  String get termsModalSubtitle => 'Ketentuan Resmi AppliQ';
  @override
  List<Map<String, String>> get termsCards => [
    {
      'title': '1. Penerimaan Ketentuan (Acceptance of Terms)',
      'content': 'Dengan mendaftar, mengakses, atau menggunakan platform aplikasi AppliQ, Anda menyatakan setuju untuk terikat oleh Ketentuan Layanan ini. Jika Anda tidak menyetujui salah satu klausul dalam ketentuan ini, Anda disarankan untuk tidak melanjutkan penggunaan layanan kami.',
    },
    {
      'title': '2. Akun & Keamanan Data Pengguna',
      'content': 'Anda bertanggung jawab penuh untuk menjaga kerahasiaan kredensial autentikasi akun Google Anda. Seluruh aktivitas yang terjadi di bawah akun Anda merupakan tanggung jawab Anda pribadi. AppliQ tidak bertanggung jawab atas kerugian yang timbul akibat kelalaian dalam menjaga akses akun.',
    },
    {
      'title': '3. Layanan Pelacak & Manajemen Lamaran',
      'content': 'AppliQ menyediakan perangkat lunak pelacak lamaran kerja terpadu (Job Tracker), pencatatan jadwal interview, kalkulasi statistik tingkat konversi, serta penyimpanan data pendukung karir. Layanan ini disediakan sebagaimana adanya ("as is") untuk membantu produktivitas pencarian kerja Anda.',
    },
    {
      'title': '4. Hak Kekayaan Intelektual & Hak Cipta',
      'content': 'Seluruh elemen antarmuka (UI/UX), desain grafis, maskot kucing 3D, logo AppliQ, arsitektur, dan kode sumber adalah karya orisinil serta hak cipta eksklusif milik Muhamad Sidik / Arch Studio (@Imyusi_). Dilarang keras menyalin, mereproduksi, mendistribusikan ulang, merekayasa balik (reverse-engineer), atau mengklaim kepemilikan atas aplikasi ini tanpa izin tertulis resmi dari pemilik hak cipta.',
    },
    {
      'title': '5. Batasan Tanggung Jawab & Jaminan',
      'content': 'AppliQ tidak menjamin hasil penerimaan kerja di perusahaan target mana pun. Kami berupaya maksimal menjaga keandalan server dan sinkronisasi data, namun tidak bertanggung jawab atas gangguan konektivitas pihak ketiga.',
    },
    {
      'title': '6. Perubahan Ketentuan Layanan',
      'content': 'Kami berhak memperbarui Ketentuan Layanan ini sewaktu-waktu guna mematuhi regulasi atau penambahan fitur baru. Pembaruan akan ditampilkan melalui halaman ini dengan tanggal efektif yang tertera.',
    },
  ];

  @override
  String get privacyModalTitle => 'Kebijakan Privasi Pengguna';
  @override
  String get privacyModalSubtitle => 'Privasi Terenkripsi';
  @override
  List<Map<String, String>> get privacyCards => [
    {
      'title': '1. Informasi yang Kami Kumpulkan',
      'content': 'Kami mengumpulkan informasi yang Anda berikan secara langsung saat menggunakan AppliQ, meliputi: data profil Google (nama, alamat email, URL foto avatar), data entri lamaran kerja (nama perusahaan, posisi, status, gaji, catatan tahapan interview), serta preferensi pengaturan lokal.',
    },
    {
      'title': '2. Cara Kami Menggunakan Informasi Anda',
      'content': 'Informasi Anda hanya digunakan untuk memfungsikan fitur pelacak lamaran: sinkronisasi database cloud Supabase, penjadwalan reminder interview, pembuatan statistik analitik pribadi, serta pengoptimalan pengalaman antarmuka aplikasi.',
    },
    {
      'title': '3. Enkripsi & Keamanan Database',
      'content': 'Seluruh data ditransmisikan menggunakan enkripsi TLS/HTTPS dan disimpan di database Supabase dengan pengamanan Row-Level Security (RLS). Hanya akun terautentikasi Anda yang memiliki izin membaca dan mengubah data lamaran Anda sendiri.',
    },
    {
      'title': '4. Tidak Ada Penjualan Data ke Pihak Ketiga',
      'content': 'AppliQ berjanji tidak akan pernah menjual, menyewakan, atau membagikan data riwayat lamaran dan data pribadi Anda kepada pengiklan atau pihak ketiga mana pun tanpa persetujuan eksplisit dari Anda.',
    },
    {
      'title': '5. Hak Kontrol & Penghapusan Akun Total',
      'content': 'Anda berhak setiap saat untuk memperbarui informasi profil, mengekspor riwayat lamaran, atau menghapus seluruh akun beserta database terkait secara permanen melalui tombol "Delete Account" di menu Edit Profil.',
    },
  ];

  @override
  String get faqSheetTitle => 'Pertanyaan Umum (FAQ)';
  @override
  String get faqSheetSubtitle => 'Panduan lengkap fitur utama dan penggunaan AppliQ';

  @override
  List<Map<String, String>> get faqList => [
    {
      'q': 'Apa itu AppliQ dan bagaimana cara kerjanya?',
      'a': 'AppliQ adalah asisten pelacak lamaran kerja cerdas yang membantu Anda mencatat setiap lamaran, mengelola tahapan seleksi (Kanban & List), menjadwalkan agenda wawancara, menyiapkan template pesan HR, hingga mengevaluasi rasio kelolosan karir secara komprehensif.',
    },
    {
      'q': 'Bagaimana cara menggunakan tampilan Kanban Board (Drag & Drop)?',
      'a': 'Pada tab Lamaran, tekan ikon toggle tampilan di kanan atas untuk beralih ke mode Kanban Board. Anda dapat menekan dan menggeser (drag & drop) kartu lamaran antar kolom status (Applied, Interview, Offering, Rejected) untuk memperbarui progres secara instan.',
    },
    {
      'q': 'Kapan status "Perlu Follow-up" muncul dan bagaimana notifikasinya?',
      'a': 'Lamaran berstatus "Applied" yang belum ada pembaruan lebih dari 7 hari otomatis ditandai sebagai "Perlu Follow-up" di Home screen. Sistem juga mengirimkan notifikasi pengingat otomatis tepat di hari ke-7 agar Anda tidak melewatkan momentum menghubungi rekruter.',
    },
    {
      'q': 'Bagaimana cara memanfaatkan Template Pesan HR?',
      'a': 'Buka kartu lamaran atau tekan tombol aksi "Template Pesan HR". Tersedia pesan komunikasi profesional siap pakai dalam 4 bahasa (Indonesia, Inggris, Jepang, Korea) untuk follow-up status, konfirmasi wawancara, pengumpulan tes teknis, hingga negosiasi gaji. Teks dapat langsung disalin ke clipboard.',
    },
    {
      'q': 'Format file apa saja yang didukung untuk Ekspor Data Lamaran?',
      'a': 'Fitur Ekspor di tab Analitik mendukung dua format utama: spreadsheet Excel (.xlsx) dengan tata letak rapi, auto-width kolom, dan styling header warna pastel, serta dokumen PDF formal yang siap dicetak atau dibagikan.',
    },
    {
      'q': 'Bagaimana cara kerja pengingat jadwal interview?',
      'a': 'Saat menambahkan atau mengubah tahapan interview di detail lamaran, tentukan tanggal serta jamnya. Pastikan toggle "Notifikasi & Pengingat" di Pengaturan Profil dalam keadaan aktif agar sistem dapat memicu alarm pengingat sebelum sesi dimulai.',
    },
    {
      'q': 'Bagaimana cara membaca Funnel Analitik Karir?',
      'a': 'Di tab Analitik, grafik funnel menampilkan tingkat konversi lamaran secara real-time dari Applied ➔ Interview ➔ Offering ➔ Diterima. Metrik ini membantu Anda mengevaluasi efektivitas resume dan performa interview Anda.',
    },
    {
      'q': 'Apakah data riwayat gaji, lamaran, dan dokumen saya aman?',
      'a': 'Sangat aman. AppliQ menerapkan enkripsi TLS dan sistem keamanan Row-Level Security (RLS) di Supabase. Tidak ada pengguna lain yang dapat mengakses portofolio, CV, berkas lamaran, maupun catatan nominal gaji Anda.',
    },
    {
      'q': 'Apakah AppliQ mendukung Mode Gelap (Dark Mode) dan Monokrom?',
      'a': 'Ya. Anda dapat menyesuaikan tampilan visual di Pengaturan Profil. Tersedia pilihan Mode Terang, Mode Gelap, serta Mode Monokrom minimalis modern yang hemat baterai.',
    },
    {
      'q': 'Bagaimana cara mengubah bahasa antarmuka aplikasi?',
      'a': 'Buka Profil ➔ Pengaturan Bahasa. Anda dapat memilih dari 4 bahasa: Bahasa Indonesia, English, 日本語 (Jepang), atau 한국어 (Korea). Seluruh antarmuka, format tanggal, dan template pesan HR akan otomatis menyesuaikan.',
    },
  ];

  // Settings & Bottom Sheets
  @override
  String get generalSettingsTitle => 'Pengaturan Umum';
  @override
  String get generalSettingsSubtitle => 'Kustomisasi tampilan & preferensi aplikasi';
  @override
  String get appearanceSection => 'TAMPILAN';
  @override
  String get darkModeTitle => 'Mode Gelap';
  @override
  String get darkModeDesc => 'Beralih antara tema gelap dan terang';
  @override
  String get monochromeTitle => 'Mode Monokrom';
  @override
  String get monochromeDesc => 'Gunakan tema hitam-putih minimalis';
  @override
  String get preferencesFormatSection => 'PREFERENSI & FORMAT';
  @override
  String get appLanguageTitle => 'Bahasa Aplikasi';
  @override
  String get appLanguageDesc => 'Pilih bahasa antarmuka';
  @override
  String get defaultCurrencyTitle => 'Mata Uang Default';
  @override
  String get defaultCurrencyDesc => 'Format mata uang untuk gaji';
  @override
  String get dateFormatTitle => 'Format Tanggal';
  @override
  String get dateFormatDesc => 'Tampilan tanggal di seluruh aplikasi';
  @override
  String get feedbackHapticSection => 'INTERAKSI & URUTAN';
  @override
  String get hapticTitle => 'Getaran Haptic Feedback';
  @override
  String get hapticDesc => 'Umpan balik getar saat mengetuk tombol aksi';
  @override
  String get defaultSortTitle => 'Urutan Lamaran Default';
  @override
  String get defaultSortDesc => 'Pengurutan otomatis daftar lamaran';
  @override
  String get sortPickerTitle => 'Urutan Lamaran Default';
  @override
  String get sortPickerSubtitle => 'Metode pengurutan otomatis daftar lamaran';
  @override
  String get sortOptionNewest => 'Terbaru Ditambahkan';
  @override
  String get sortOptionNewestDesc => 'Menampilkan lamaran paling baru di posisi teratas';
  @override
  String get sortOptionClosest => 'Deadline Terdekat';
  @override
  String get sortOptionClosestDesc => 'Memprioritaskan lamaran dengan jadwal terdekat';
  @override
  String get sortOptionCompanyAZ => 'Nama Perusahaan A-Z';
  @override
  String get sortOptionCompanyAZDesc => 'Mengurutkan secara alfabetis nama perusahaan';
  @override
  String get sortOptionSalary => 'Gaji Tertinggi';
  @override
  String get sortOptionSalaryDesc => 'Menampilkan tawaran gaji tertinggi lebih dulu';
  @override
  String get securitySettingsTitle => 'Keamanan & Autentikasi';
  @override
  String get securitySettingsSubtitle => 'Perlindungan akun Google & database cloud';
  @override
  String get cloudSyncTitle => 'Google Drive Cloud Sync';
  @override
  String get cloudSyncSubtitle => 'Penyimpanan lampiran berkas resume & portofolio';

  @override
  String get quickResume => 'CV ATS';

  @override
  String get menuExperienceTitle => 'Experience';
  @override
  String get menuExperienceSubtitle => 'CV ATS & Cover Letter';
  @override
  String get resumeBuilderTitle => 'Experience & Resume';
  @override
  String get previewCvAts => 'Preview CV ATS';
  @override
  String get coverLetterTitle => 'Cover Letter';
  @override
  String get documentPreviewTitle => 'Preview Dokumen';
  @override
  String get customizeCoverLetter => 'Sesuaikan Cover Letter';
  @override
  String get digitalSignature => 'Tanda Tangan Digital';
  @override
  String get uploadSignature => 'Upload Tanda Tangan';
  @override
  String get changeSignature => 'Ganti Tanda Tangan';
  @override
  String get signatureActive => 'Tanda tangan aktif';
  @override
  String get applyChanges => 'Terapkan Perubahan';
  @override
  String get saveResume => 'Simpan Data';

  // Resume Builder Sections
  @override
  String get rbSectionContactTitle => 'Header & Kontak';
  @override
  String get rbSectionContactSubtitle => 'Nama, kontak, dan link profil profesional';
  @override
  String get rbSectionSummaryTitle => 'Profil Personal';
  @override
  String get rbSectionSummarySubtitle => 'Deskripsi singkat diri & keunggulan profesional';
  @override
  String get rbSectionEducationTitle => 'Riwayat Pendidikan';
  @override
  String rbSectionEducationSubtitle(int count) => '$count riwayat pendidikan tersimpan';
  @override
  String get rbSectionExperienceTitle => 'Pengalaman Kerja & Proyek';
  @override
  String rbSectionExperienceSubtitle(int count) => '$count pengalaman kerja tersimpan';
  @override
  String get rbSectionCertificationTitle => 'Sertifikasi & Pelatihan';
  @override
  String rbSectionCertificationSubtitle(int count) => '$count sertifikat tersimpan';
  @override
  String get rbSectionTechSkillsTitle => 'Kemampuan Teknis';
  @override
  String rbSectionTechSkillsSubtitle(int count) => '$count keahlian teknis';
  @override
  String get rbSectionSoftSkillsTitle => 'Kemampuan Personal';
  @override
  String rbSectionSoftSkillsSubtitle(int count) => '$count soft skills (layout 3 kolom)';
  @override
  String get rbSectionCoverLetterTitle => 'Data Khusus Cover Letter';
  @override
  String get rbSectionCoverLetterSubtitle => 'Tempat/tgl lahir, alamat, dan berkas lampiran';

  // Resume Builder Form Labels & Hints
  @override
  String get cityCountryLabel => 'Kota & Negara (City, Country)';
  @override
  String get cityCountryHint => 'Contoh: Bandung, Indonesia';
  @override
  String get phoneNumberLabel => 'Nomor Telepon / WA';
  @override
  String get phoneNumberHint => '0000-0000-0000';
  @override
  String get emailLabel => 'Email';
  @override
  String get emailHint => 'fajar@email.com';
  @override
  String get linkedinLabel => 'LinkedIn URL (Opsional)';
  @override
  String get linkedinHint => 'linkedin.com/in/fajarpratama';
  @override
  String get portfolioLabel => 'Portofolio / GitHub URL (Opsional)';
  @override
  String get portfolioHint => 'github.com/fajarpratama';

  @override
  String get summaryLabel => 'Ringkasan Diri (Summary)';
  @override
  String get summaryHint => 'Jelaskan profil singkat, keahlian utama, dan pencapaian profesional kamu...';

  @override
  String get addEducationButton => '+ Tambah Pendidikan';
  @override
  String get addExperienceButton => '+ Tambah Pengalaman';
  @override
  String get addCertificationButton => '+ Tambah Sertifikasi';

  @override
  String get addTechSkillLabel => 'Tambah Hard Skill';
  @override
  String get addTechSkillHint => 'Misal: Flutter, Python, SQL...';
  @override
  String get addSoftSkillLabel => 'Tambah Soft Skill';
  @override
  String get addSoftSkillHint => 'Misal: Problem Solving, Teamwork...';

  @override
  String get birthPlaceDateLabel => 'Tempat, Tanggal Lahir';
  @override
  String get birthPlaceDateHint => 'Contoh: Bandung, 12 Januari 2002';
  @override
  String get fullAddressLabel => 'Alamat Lengkap KTP / Domisili';
  @override
  String get fullAddressHint => 'Contoh: Jl. Sukabirus No. 45, Bandung';
  @override
  String get lastEducationLabel => 'Pendidikan Terakhir (Lengkap)';
  @override
  String get lastEducationHint => 'Contoh: D4 Teknologi Rekayasa Multimedia - Universitas Telkom';
  @override
  String get targetJobPositionLabel => 'Posisi Pekerjaan Standar';
  @override
  String get targetJobPositionHint => 'Contoh: Mobile Developer / Software Engineer';
  @override
  String get maritalStatusLabel => 'Status Pernikahan';
  @override
  String get citizenshipLabel => 'Kewarganegaraan';
  @override
  String get attachmentListLabel => 'Daftar Berkas Lampiran Surat:';

  // Resume Builder Dialogs
  @override
  String get addEducation => 'Tambah Riwayat Pendidikan';
  @override
  String get editEducation => 'Edit Riwayat Pendidikan';
  @override
  String get institutionName => 'Nama Institusi / Universitas';
  @override
  String get institutionHint => 'Contoh: Universitas Gadjah Mada';
  @override
  String get degreeAndMajor => 'Gelar & Jurusan';
  @override
  String get degreeHint => 'Contoh: S1 Ilmu Komputer';
  @override
  String get educationPeriod => 'Periode Pendidikan';
  @override
  String get educationPeriodHint => 'Contoh: 2020 - 2024';
  @override
  String get gpaLabel => 'IPK / GPA (Opsional)';
  @override
  String get gpaHint => 'Contoh: 3.85 / 4.00';
  @override
  String get institutionLocation => 'Lokasi Institusi';
  @override
  String get institutionLocationHint => 'Contoh: Yogyakarta, Indonesia';
  @override
  String get educationActivities => 'Pencapaian / Aktivitas (1 baris per poin)';
  @override
  String get educationActivitiesHint => 'Contoh: Juara 1 UI/UX Competition\nKetua Himpunan Mahasiswa';
  @override
  String get resumeSavedSuccess => 'Data resume dan profil berhasil disimpan ke cloud!';

  @override
  String get addExperience => 'Tambah Pengalaman Kerja';
  @override
  String get editExperience => 'Edit Pengalaman Kerja';
  @override
  String get positionLabel => 'Posisi / Jabatan';
  @override
  String get positionHint => 'Contoh: Mobile Developer / Product Designer';
  @override
  String get workPeriod => 'Periode Kerja';
  @override
  String get workPeriodHint => 'Contoh: Sep 2023 - Sekarang';
  @override
  String get responsibilitiesLabel => 'Tanggung Jawab & Prestasi (1 baris per poin)';
  @override
  String get responsibilitiesHint => 'Contoh: Membangun 5 fitur utama dengan Flutter\nMeningkatkan retensi pengguna sebesar 20%';

  @override
  String get addCertification => 'Tambah Sertifikasi & Lisensi';
  @override
  String get editCertification => 'Edit Sertifikasi & Lisensi';
  @override
  String get certificateName => 'Nama Sertifikat / Lisensi';
  @override
  String get certificateHint => 'Contoh: Google Cloud Associate Engineer';
  @override
  String get issuerOrg => 'Penerbit / Organisasi';
  @override
  String get issuerHint => 'Contoh: Google / Coursera / Dicoding';
  @override
  String get obtainedYear => 'Tahun Perolehan';
  @override
  String get yearHint => 'Contoh: 2024';

  // Smart Job Parser
  @override
  String get smartParserTitle => 'Smart Parser';
  @override
  String get smartParserSubtitle => 'Tempel teks atau tautan lowongan';
  @override
  String get smartParserPasteHint => 'Tempel teks atau tautan lowongan…';
  @override
  String get smartParserButton => 'Ekstrak & Isi';
  @override
  String get smartParserPasteClipboard => 'Tempel Clipboard';
  @override
  String get smartParserClear => 'Hapus';
  @override
  String get smartParserSuccess => 'Data lowongan berhasil diekstrak!';
  @override
  String get smartParserNoText => 'Teks lowongan masih kosong.';
  @override
  String get smartParserDetectedBadge => 'Terdeteksi';
  @override
  String get smartParserApplyToForm => 'Terapkan ke Form';
  @override
  String get smartParserAutoFillBanner => 'Auto-Fill Lowongan';

  // Career & Currently Working Hub
  @override
  String get menuCareerTitle => 'Karir & Pengalaman';
  @override
  String get menuCareerSubtitle => 'Pekerjaan Aktif, Riwayat & CV ATS';
  @override
  String get careerScreenTitle => 'Perjalanan Karir';
  @override
  String get currentlyWorkingHeader => 'Pekerjaan Saat Ini';
  @override
  String get currentlyWorkingSubtitle => 'Posisi & tempat kerja aktif Anda';
  @override
  String get noCurrentlyWorking => 'Belum ada pekerjaan aktif';
  @override
  String get noCurrentlyWorkingDesc => 'Atur posisi Anda saat ini atau ubah status lamaran yang diterima.';
  @override
  String get setCurrentlyWorkingBtn => 'Atur Pekerjaan Aktif';
  @override
  String get workHistoryHeader => 'Riwayat Pekerjaan';
  @override
  String get workHistorySubtitle => 'Jejak pengalaman kerja & magang terdahulu';
  @override
  String get noWorkHistory => 'Belum ada riwayat kerja';
  @override
  String get noWorkHistoryDesc => 'Catat pengalaman kerja masa lalu untuk melengkapi CV ATS Anda.';
  @override
  String get addExperienceBtn => 'Tambah Pengalaman';
  @override
  String get isCurrentlyWorkingCheckbox => 'Saya masih bekerja di posisi ini';
  @override
  String get startDateLabel => 'Tanggal Mulai';
  @override
  String get endDateLabel => 'Tanggal Selesai';
  @override
  String get presentLabel => 'Sekarang';
  @override
  String get endJobConfirmTitle => 'Selesaikan Pekerjaan Ini?';
  @override
  String get endJobConfirmMessage => 'Atur tanggal selesai untuk memindahkannya ke riwayat kerja terdahulu.';
  @override
  String get deleteExperienceConfirmTitle => 'Hapus Pengalaman?';
  @override
  String get deleteExperienceConfirmMessage => 'Pengalaman kerja ini akan dihapus secara permanen.';
  @override
  String get acceptedPromptTitle => 'Selamat atas Pekerjaan Baru!';
  @override
  String get acceptedPromptMessage => 'Ingin jadikan lamaran ini sebagai Pekerjaan Aktif (Currently Working)?';
  @override
  String get acceptedPromptConfirm => 'Jadikan Pekerjaan Aktif';
  @override
  String get acceptedPromptLater => 'Nanti Saja';
  @override
  String get activeRoleBadge => 'Pekerjaan Aktif';
  @override
  String get careerMonthlySalary => 'Gaji Bulanan';
  @override
  String get careerAtsCardTitle => 'Generator Resume & CV ATS';
  @override
  String get careerAtsCardDesc => 'Buat CV ATS profesional dalam format PDF dari data karir Anda.';

  // Enums & Dynamic Values
  @override
  String localizedEmploymentType(EmploymentType type) => type.label;

  @override
  String localizedWorkSystem(WorkSystem system) => system.label;

  @override
  String localizedJobPortal(JobPortal portal) => portal.label;

  @override
  String localizedStatus(ApplicationStatus status) => status.label;

  @override
  String localizedResult(String result) => result;
}
