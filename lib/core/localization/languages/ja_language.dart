import '../../constants/app_enums.dart';
import 'base_language.dart';

/// Complete Japanese (日本語) localization for AppliQ.
class JaLanguage implements BaseLanguage {
  // Navigation
  @override
  String get navHome => 'ホーム';
  @override
  String get navApplications => '応募一覧';
  @override
  String get navSchedule => '日程';
  @override
  String get navStats => '統計';
  @override
  String get navAnalytics => '分析';
  @override
  String get navProfile => 'プロフィール';

  // Common Actions & Labels
  @override
  String get cancel => 'キャンセル';
  @override
  String get save => '保存';
  @override
  String get delete => '削除';
  @override
  String get edit => '編集';
  @override
  String get close => '閉じる';
  @override
  String get search => '検索...';
  @override
  String get filter => '絞り込み';
  @override
  String get sort => '並び替え';
  @override
  String get reset => 'リセット';
  @override
  String get apply => '適用';
  @override
  String get confirm => '確認';
  @override
  String get done => '完了';
  @override
  String get back => '戻る';
  @override
  String get retry => '再試行';
  @override
  String get loading => '読み込み中...';
  @override
  String get empty => 'データがありません';
  @override
  String get comingSoon => '近日公開';
  @override
  String get viewAll => 'すべて見る';
  @override
  String get openInDrive => 'Google ドライブで開く';
  @override
  String get scheduleDateLabel => '日程';
  @override
  String get connectionIssueTitle => '接続エラー';
  @override
  String get connectionIssueDesc => 'サーバーに接続できません。通信環境を確認するか、しばらくしてから再試行してください。';
  @override
  String get offlineModeBanner => 'オフラインモード • 保存済みデータを表示中';
  @override
  String get syncingData => 'データを同期中...';

  // Home Screen
  @override
  String get greetingMorning => 'おはようございます';
  @override
  String get greetingAfternoon => 'こんにちは';
  @override
  String get greetingEvening => 'こんばんは';
  @override
  String get greetingNight => 'おやすみなさい';
  @override
  String get homeSubtitle => '就職活動の進捗をスムーズに管理';
  @override
  String get homeSearchHint => '企業名または職種を検索...';
  @override
  String get statTotal => '総応募数';
  @override
  String get statActive => '選考中';
  @override
  String get statInterview => '面接中';
  @override
  String get statOffering => '内定・オファー';
  @override
  String get recentApplications => '最近の応募';
  @override
  String get quickAddApplication => '応募追加';
  @override
  String get quickSchedule => '日程';
  @override
  String get quickTemplate => 'テンプレート';
  @override
  String get quickExport => 'エクスポート';
  @override
  String get quickAddTooltip => '新しい応募を記録';
  @override
  String get upcomingReminders => '今後の予定・リマインダー';
  @override
  String get noReminders => '直近の面接や予定はありません';
  @override
  String get emptyRecentApps => '保存された応募はありません';
  @override
  String get emptyRecentAppsDesc => '応募している求人を追加して管理を始めましょう。';
  @override
  String get addFirstApp => '最初の応募を記録する';
  @override
  String get applicationSummary => '応募サマリー';
  @override
  String get statsButton => '統計';
  @override
  String get appliedLabel => '応募済み';
  @override
  String get nextSchedule => '次の予定';
  @override
  String get openMeetingLink => 'ミーティングに参加';
  @override
  String get viewDetails => '詳細を見る';
  @override
  String get followUpNeeded => 'フォローアップ推奨';
  @override
  String get sendFollowUpEmail => 'フォローアップメールを送る';
  @override
  String get appliedCompanies => '応募先企業';
  @override
  String get noAppliedCompanies => '応募先企業がまだ登録されていません。';
  @override
  String get salaryUndisclosed => '給与非公開';
  @override
  String get perMonth => ' / 月';
  @override
  String positionsCount(int count) => '$count 件の職種';
  @override
  String applicationsCount(int count) => '$count 件の応募';
  @override
  String staleAppSingle(String company) => '$company の応募は7日以上ステータスの更新がありません。';
  @override
  String staleAppMulti(int count, String company) => '$company を含む $count 件の応募が7日以上未更新です。';

  // Applications List Screen
  @override
  String get applicationsTitle => '応募一覧';
  @override
  String get allStatusTab => 'すべて';
  @override
  String get searchApplicationPlaceholder => '職種、企業名、勤務地を検索...';
  @override
  String get filterStatus => 'ステータスで絞り込み';
  @override
  String get filterPortal => '求人媒体';
  @override
  String get filterWorkSystem => '勤務形態';
  @override
  String get filterEmploymentType => '雇用形態';
  @override
  String get sortNewest => '応募日が新しい順';
  @override
  String get sortOldest => '応募日が古い順';
  @override
  String get sortCompanyAZ => '企業名 (昇順)';
  @override
  String get sortSalaryHighest => '給与が高い順';
  @override
  String get sortStarredFirst => 'お気に入りを優先';
  @override
  String get noApplicationsFound => '条件に一致する応募が見つかりません';
  @override
  String get clearFilters => 'フィルターを解除';
  @override
  String get deleteApplicationConfirmTitle => '応募を削除しますか？';
  @override
  String get deleteApplicationConfirmMessage => 'この応募および関連するすべての面接記録が完全に削除されます。';
  @override
  String get listView => 'リスト表示';
  @override
  String get kanbanBoard => 'カンバン表示';
  @override
  String get starred => 'お気に入り';
  @override
  String get emptyKanban => '該当なし';
  @override
  String get noApplicationsYet => '応募履歴がありません';
  @override
  String get noApplicationsYetMsg => '求人応募や面接ステップをスマートに記録しましょう。';
  @override
  String get newApplicationBtn => '新規応募を記録';

  // Application Detail Screen
  @override
  String get applicationDetailTitle => '応募詳細';
  @override
  String get overviewTab => '概要';
  @override
  String get timelineTab => '選考ステップ・記録';
  @override
  String get companyInfo => '企業情報';
  @override
  String get salaryDetails => '希望・提示給与';
  @override
  String get salaryExpectation => '希望給与';
  @override
  String get salaryOffered => '提示給与';
  @override
  String get appliedOn => '応募日';
  @override
  String get notesTitle => 'メモ・補足事項';
  @override
  String get noNotes => 'この応募に関するメモはありません。';
  @override
  String get jobUrlLabel => '求人ページURL';
  @override
  String get openJobUrl => 'リンクを開く';
  @override
  String get updateStatus => 'ステータスを変更';
  @override
  String get selectNewStatus => '応募ステータスを選択';
  @override
  String get addTimelineStage => 'ステップを追加';
  @override
  String get editTimelineStage => 'ステップを編集';
  @override
  String get deleteTimelineStage => 'ステップを削除';
  @override
  String get stageNameLabel => 'ステップ名 (例: 一次面接, 適性検査)';
  @override
  String get stageDateLabel => '日時・日程';
  @override
  String get stageNotesLabel => '面接内容・質問・フィードバック';
  @override
  String get cvAttachmentTitle => '添付書類';
  @override
  String get savedInDrive => 'Google ドライブに保存済み';
  @override
  String get uploadCvToDrive => '書類をアップロード';
  @override
  String get manageAttachment => '添付書類を管理';
  @override
  String get deleteFromDrive => 'Google ドライブから完全に削除';
  @override
  String get detachOnly => '添付連携のみ解除';
  @override
  String get updateStageStatusTitle => '選考状況の更新';
  @override
  String get stageOptionPassed => '合格 / 通過';
  @override
  String get stageOptionNext => '次回選考へ進む';
  @override
  String get stageOptionOffering => '内定 / オファー';
  @override
  String get stageOptionWaiting => '結果待ち';
  @override
  String get stageOptionFailed => '不通過 (お見送り)';
  @override
  String get deleteStageConfirmTitle => 'ステップを削除しますか？';
  @override
  String get deleteStageConfirmMessage => 'この選考ステップの記録を削除します。';
  @override
  String get noStagesRecorded => '登録された選考ステップはありません。';
  @override
  String get addStagePrompt => '面接、テスト、書類選考のステップを追加しましょう。';
  @override
  String get interviewerLabel => '面接官・採用担当';
  @override
  String get interviewerHint => '例: 山田太郎 (エンジニアリングマネージャー)';
  @override
  String get meetingLinkLabel => 'ミーティング / ビデオ通話URL';
  @override
  String get meetingLinkHint => 'https://meet.google.com/...';
  @override
  String get openMeetingButton => 'ミーティングを開く';
  @override
  String get quickStagesTitle => 'クイック候補';
  @override
  String get stageStatusResult => '選考結果・ステータス';
  @override
  String get stageNotesPlaceholder => '質問内容、手応え、フィードバックなど...';
  @override
  String get editApplicationTooltip => '応募を編集';
  @override
  String get deleteTooltip => '削除';
  @override
  String get jobSourceLabel => '求人媒体';
  @override
  String get openUrl => 'URLを開く';
  @override
  String get attachedDriveFiles => '添付ファイル (Google ドライブ)';
  @override
  String get noCvAttached => '履歴書は添付されていません。「編集」からアップロードできます。';
  @override
  String get recruitmentStages => '選考プロセス';
  @override
  String get addStageBtn => 'ステップ追加';
  @override
  String get noStagesMsg => 'まだ面接や選考の予定は記録されていません。';
  @override
  String get editStage => 'ステップを編集';
  @override
  String get deleteStage => 'ステップを削除';
  @override
  String get deleteStageConfirm => 'ステップを削除しますか？';
  @override
  String deleteStageMsg(String stageName) => '選考ステップ「$stageName」を削除しますか？';
  @override
  String get stageDeletedSuccess => 'ステップを削除しました';
  @override
  String get stageResultUpdated => '選考ステータスを更新しました';

  // Application Form Screen
  @override
  String get createApplicationTitle => '新規応募の登録';
  @override
  String get editApplicationTitle => '応募情報の編集';
  @override
  String get vacancyInfoSection => '求人情報';
  @override
  String get companyNameLabel => '企業名 *';

  @override
  String get aboutCompany => '企業について';

  @override
  String get companyAboutHint => '企業の概要を入力';

  @override
  String get companyAboutEmpty => '概要はまだありません。';

  @override
  String get companyAboutLoadError => '概要を読み込めませんでした。';

  @override
  String get companyAboutReload => '企業概要を再読み込み';

  @override
  String get companyAboutTooLong => '2,000文字以内で入力してください。';

  @override
  String get companyAboutNewHelp => '登録済みの概要は「企業を編集」から変更できます。';

  @override
  String get companyAboutAlreadyExists => '応募を保存しました。登録済みの企業概要が使われます。';

  @override
  String get companyAboutSaveError => '応募を保存しました。企業概要は保存できませんでした。「企業を編集」から再試行してください。';
  @override
  String get companyNameHint => '例: Google, Sony, トヨタ';
  @override
  String get companyNameRequired => '企業名を入力してください';
  @override
  String get positionTitleLabel => '職種・ポジション *';
  @override
  String get positionTitleHint => '例: シニア Flutter エンジニア';
  @override
  String get positionTitleRequired => '職種・ポジションを入力してください';
  @override
  String get locationLabel => '勤務地 / 本社所在地';
  @override
  String get locationHint => '例: 東京都港区, フルリモート';
  @override
  String get workTypeAndSystemSection => '雇用形態 & 勤務スタイル';
  @override
  String get employmentTypeLabel => '雇用形態';
  @override
  String get workSystemLabel => '勤務スタイル';
  @override
  String get jobPortalSection => '求人媒体 / 応募経路';
  @override
  String get otherPortalHint => '媒体名や紹介経路を入力';
  @override
  String get jobUrlSection => '求人URLリンク';
  @override
  String get jobUrlHint => 'https://linkedin.com/jobs/...';
  @override
  String get currentStatusSection => '現在のステータス';
  @override
  String get appliedDateLabel => '応募日';
  @override
  String get salarySection => '給与条件・オファー';
  @override
  String get salaryExpectationHint => '例: 6,000,000 (希望額)';
  @override
  String get salaryOfferedHint => '例: 6,500,000 (提示額)';
  @override
  String get notesSection => 'メモ・特記事項';
  @override
  String get notesHint => '応募条件、紹介者の連絡先、アピールポイントなど...';
  @override
  String get saveApplicationButton => '応募を保存';
  @override
  String get updateApplicationButton => '変更を保存';

  // Dashboard / Analytics Screen
  @override
  String get analyticsTitle => 'キャリア分析';
  @override
  String get pipelineFunnel => '選考ファネル';
  @override
  String get systemsAndPortals => '勤務形態 & 応募媒体';
  @override
  String get successRateTitle => '応募通過率・内定率';
  @override
  String get interviewCallsRate => '面接通過率';
  @override
  String get hiredRate => '内定獲得率';
  @override
  String get topPortals => '効果的な求人媒体';
  @override
  String get monthlyApplications => '月別応募推移';
  @override
  String get responseRate => '面接転換率';
  @override
  String get offerRate => 'オファー獲得率';
  @override
  String get totalApplicationsMetric => '総応募件数';
  @override
  String get interviewStageMetric => '面接回数 (Total)';
  @override
  String get offeringMetric => '内定獲得数 (Total)';
  @override
  String get hiredMetric => '承諾・就職';
  @override
  String get statusDistribution => '選考状況の内訳';
  @override
  String get stageMilestones => '選考ファネル（履歴）';
  @override
  String get currentStatusTab => '現在のステータス';
  @override
  String get milestonesReached => '到達フェーズ:';
  @override
  String get everInterviewed => '面接到達';
  @override
  String get everOffered => '内定・オファー獲得';
  @override
  String get workSystemDistribution => '勤務形態の内訳';
  @override
  String get noWorkSystemData => '勤務形態データがありません';
  @override
  String get portalSources => '求人媒体の内訳';
  @override
  String get noPortalData => '求人媒体データがありません';
  @override
  String get noAnalyticsDataTitle => '分析データがありません';
  @override
  String get noAnalyticsDataMessage => '応募を記録すると、通過率や媒体別の効果分析が自動でグラフ化されます。';

  // Schedule Screen
  @override
  String get scheduleTitle => '日程 & スケジュール';
  @override
  String get searchScheduleHint => '企業、職種、面接段階を検索...';
  @override
  String get upcomingTab => '今後の予定';
  @override
  String get allAgendaTab => '全スケジュール';
  @override
  String get noScheduleTitle => '予定がありません';
  @override
  String get noScheduleMessage => '選考ステップや期限が設定されていません。ステップを追加すると自動で反映されます。';
  @override
  String get refreshSchedule => '更新';
  @override
  String get noScheduleFoundTitle => '予定が見つかりません';
  @override
  String noScheduleFoundMessage(String query) => '「$query」に該当するスケジュールはありません。';
  @override
  String get resetSearch => '検索リセット';
  @override
  String get noUpcomingScheduleTitle => '直近の予定はありません';
  @override
  String get noUpcomingScheduleMessage => 'すべての予定が完了しているか、新しい予定が未設定です。';
  @override
  String get noPastScheduleMessage => '過去の面接履歴はありません。';
  @override
  String get sectionOverdue => '期限超過・要確認';
  @override
  String get sectionOverdueSubtitle => '更新・対応が必要な項目';
  @override
  String get sectionToday => '本日';
  @override
  String get sectionTodaySubtitle => '本日予定されているスケジュール';
  @override
  String get sectionThisWeek => '今週';
  @override
  String get sectionThisWeekSubtitle => '今後7日以内のスケジュール';
  @override
  String get sectionUpcoming => '来週以降';
  @override
  String get sectionUpcomingSubtitle => '8日以降のスケジュール';
  @override
  String get sectionHistory => '完了履歴';
  @override
  String get sectionHistorySubtitle => '過去の選考記録';
  @override
  String get interviewerPrefix => '面接官: ';
  @override
  String get openMeetingRoom => 'ミーティングに参加';
  @override
  String get syncToCalendar => 'カレンダーに同期';
  @override
  String get calendarSyncSuccess => 'Googleカレンダーを開いています...';
  @override
  String statusUpdatedTo(String status) => 'ステータスを$statusに更新しました';
  @override
  String get dragToMove => '長押し＆ドラッグでステータス変更';

  // Profile & Settings Screen
  @override
  String get profileTitle => 'プロフィール & 設定';
  @override
  String get accountSection => 'アカウント';
  @override
  String get preferencesSection => 'アプリ設定';
  @override
  String get dataSection => 'データ & バックアップ';
  @override
  String get aboutSection => 'AppliQ について';
  @override
  String get themeSetting => 'テーマ設定';
  @override
  String get accentSetting => 'アクセントカラー';
  @override
  String get languageSetting => '言語設定 (Language)';
  @override
  String get notificationsSetting => '通知 & リマインダー';
  @override
  String get exportDataSetting => 'データ出力 (Excel / CSV / PDF)';
  @override
  String get googleDriveSetting => 'Google ドライブ連携';
  @override
  String get connected => '連携済み';
  @override
  String get disconnected => '未連携';
  @override
  String get disconnectDriveConfirm => 'Google ドライブ連携を解除しますか？';
  @override
  String get disconnectDriveMessage => 'いつでも再連携して書類を管理できます。';
  @override
  String get logoutButton => 'ログアウト';
  @override
  String get logoutConfirmTitle => 'AppliQ からサインアウトしますか？';
  @override
  String get logoutConfirmMessage => 'データはクラウドに安全に保存されており、次回ログイン時に復元されます。';
  @override
  String get appVersion => 'アプリバージョン';

  // Edit Profile Screen
  @override
  String get editProfileTitle => 'プロフィール編集';
  @override
  String get googleEmailLabel => 'Googleアカウントのメール';
  @override
  String get googleEmailDesc => 'Googleから同期';
  @override
  String get fullNameLabel => '氏名';
  @override
  String get fullNameHint => '氏名を入力';
  @override
  String get fullNameEmptyError => '氏名を入力してください';
  @override
  String get usernameLabel => 'ユーザー名';
  @override
  String get phoneLabel => '電話番号 / WhatsApp';
  @override
  String get targetRoleLabel => '志望職種・目標ポジション';
  @override
  String get targetRoleHint => '例: シニア Flutter エンジニア / UIデザイナー';
  @override
  String get saveChangesButton => '変更を保存';
  @override
  String get deleteAccountButton => 'アカウント削除';
  @override
  String get deleteAccountConfirmTitle => 'アカウントを完全に削除しますか？';
  @override
  String get deleteAccountConfirmMessage => '応募履歴、面接ログ、メモなどすべてのデータが完全に削除されます。この操作は取り消せません。';
  @override
  String get profileUpdatedSuccess => 'プロフィールを更新しました！';
  @override
  String get accountDeletedSuccess => 'アカウントを削除しました';

  // Notification Sheet
  @override
  String get notificationCenterTitle => '通知センター';
  @override
  String get noUrgentReminders => '確認が必要な応募はありません';
  @override
  String activeRemindersCount(int count) => '$count 件のアクティブなリマインダー';
  @override
  String get pushNotificationTestTitle => 'プッシュ通知テスト';
  @override
  String get pushNotificationTestDesc => '端末のステータスバー通知をテストします。';
  @override
  String get testNotificationButton => 'テスト送信';
  @override
  String get testNotificationSentToast => 'テスト通知を端末に送信しました！';
  @override
  String get interviewAgendaSection => '予定';
  @override
  String get followUpNeededSection => '状況確認';
  @override
  String appliedDaysAgo(int days) => '$days 日前に応募';
  @override
  String get emailHrButton => '担当者に連絡';
  @override
  String get markAsReadButton => '既読にする';
  @override
  String get markAllAsReadButton => 'すべて既読';
  @override
  String get markedAsReadToast => '通知を既読にしました。';
  @override
  String get markedAllAsReadToast => 'すべてのフォローアップ通知を既読にしました。';
  @override
  String get allSchedulesSafeTitle => '新しい通知はありません';
  @override
  String get allSchedulesSafeDesc => '面接や試験の予定、応募後のリマインダーがここに表示されます。';

  // HR Templates Sheet
  @override
  String get hrTemplatesSheetTitle => '採用担当向けメールテンプレート';
  @override
  String get hrTemplatesSheetSubtitle => 'コピーしてすぐ使えるビジネス定型文';
  @override
  String get categoryAll => 'すべて';
  @override
  String get categoryFollowUp => '状況確認';
  @override
  String get categoryInterview => '面接調整';
  @override
  String get categoryOffering => '内定・条件面談';
  @override
  String get copySubjectButton => '件名をコピー';
  @override
  String get copyBodyButton => '本文をコピー';
  @override
  String copiedToast(String label) => '$label をクリップボードにコピーしました！';

  // Language Modal
  @override
  String get languageModalTitle => '言語を選択 (Language)';
  @override
  String get languageModalSubtitle => 'アプリの表示言語を選択してください';
  @override
  String get languageIdName => 'Bahasa Indonesia';
  @override
  String get languageIdSubtitle => 'インドネシア語 (Bahasa Indonesia)';
  @override
  String get languageEnName => 'English';
  @override
  String get languageEnSubtitle => '英語 (English)';
  @override
  String get languageJaName => '日本語';
  @override
  String get languageJaSubtitle => '日本語 (Japanese)';
  @override
  String get languageKoName => '한국어';
  @override
  String get languageKoSubtitle => '韓国語 (Korean)';
  @override
  String get languageComingSoonToast => 'この言語は次回のアップデートで利用可能になります！';

  // Export Sheet
  @override
  String get exportSheetTitle => '応募データのエクスポート';
  @override
  String get exportSheetSubtitle => '希望の形式で就職活動レポートをダウンロード';
  @override
  String get exportFormat => 'ファイル形式';
  @override
  String get exportDateRange => '対象期間';
  @override
  String get exportAllTime => '全期間';
  @override
  String get exportThisMonth => '今月';
  @override
  String get exportLast3Months => '直近3ヶ月';
  @override
  String get exportThisYear => '今年';
  @override
  String get exportButton => 'エクスポートして共有';
  @override
  String get exportSuccess => 'データをエクスポートしました！';
  @override
  String get exportEmpty => '出力対象のデータがありません。';

  // Toasts & Snackbars
  @override
  String get errorOccurred => 'エラーが発生しました。もう一度お試しください。';
  @override
  String get successSaved => '応募を保存しました。';
  @override
  String get successUpdated => '応募情報を更新しました。';
  @override
  String get successDeleted => '応募を削除しました。';
  @override
  String get fileUploadedDrive => 'Google ドライブにアップロードしました。';
  @override
  String get fileDeletedDrive => 'Google ドライブからファイルを削除しました。';
  @override
  String get attachmentDetached => 'ファイルの添付を解除しました。';
  @override
  String get fillRequiredFields => '企業名と職種を入力してください。';

  // Login Screen
  @override
  String get loginTagline => '就職活動のあらゆるステップを\nリアルタイムでスマートに追跡・管理。';
  @override
  String get signInWithGoogle => 'Google でログイン';
  @override
  String get termsPrefix => 'ログインすることで、AppliQ の ';
  @override
  String get termsOfService => '利用規約';
  @override
  String get andConjunction => ' および ';
  @override
  String get privacyPolicy => 'プライバシーポリシー';
  @override
  String get termsContent => 'AppliQ をご利用いただくにあたり、就職活動の適切な管理目的で利用することに同意するものとします。お客様のデータは業界標準の暗号化プロトコルにより安全に保管されます。';
  @override
  String get privacyContent => 'AppliQ はお客様のプライバシーを最優先に保護します。応募履歴や個人情報はアカウント保持者のみが閲覧可能であり、事前の同意なく第三者に提供されることはありません。';
  @override
  String welcomeUser(String name) => 'ようこそ、$name さん！';

  // Status Feedback Text
  @override
  String get feedbackSubmittedToday => '本日応募済み';
  @override
  String feedbackSubmittedDaysAgo(int days) => '$days 日前に応募済み';
  @override
  String get feedbackNoResponse30Days => '30日以上連絡なし';
  @override
  String get feedbackStayMotivated => '次のチャンスに向けて前進しましょう';
  @override
  String feedbackCurrentStage(String stageName) => '現在「$stageName」の段階です';

  // Legal (Terms of Service & Privacy Policy Modals)
  @override
  String get termsModalTitle => '利用規約';
  @override
  String get termsModalSubtitle => 'AppliQ 公式利用規約';
  @override
  List<Map<String, String>> get termsCards => [
    {
      'title': '1. 規約への同意 (Acceptance of Terms)',
      'content': 'AppliQ の登録、アクセス、または利用を開始することにより、お客様は本利用規約に拘束されることに同意したものとみなされます。本規約のいずれかの条項に同意いただけない場合は、サービスのご利用をお控えください。',
    },
    {
      'title': '2. アカウントとセキュリティ',
      'content': 'お客様は、ご自身のGoogleアカウント認証情報の機密性を維持する全責任を負います。アカウント配下で行われるすべての活動はお客様自身の責任となります。不正アクセス等に起因する損害について、AppliQは一切の責任を負いません。',
    },
    {
      'title': '3. 求人管理・トラッキングサービス',
      'content': 'AppliQ は、求人応募の記録、面接日程の管理、選考通過率の統計分析、および就職活動データの整理機能を提供します。本サービスは、転職・就職活動の生産性向上を支援するために「現状有姿 (as is)」で提供されます。',
    },
    {
      'title': '4. 知的財産権および著作権',
      'content': 'UI/UXデザイン、イラスト、3Dマスコット、AppliQロゴ、アーキテクチャ、およびソースコードは、Muhamad Sidik / Arch Studio (@Imyusi_) の独占的知的財産です。事前の書面による許可なく、本アプリを複製、再配布、リバースエンジニアリング、または権利主張することを固く禁じます。',
    },
    {
      'title': '5. 免責事項・非保証',
      'content': 'AppliQ は特定の企業からの採用・内定を保証するものではありません。サーバーの安定稼働とデータ同期の維持に最大限努めますが、外部ネットワークや第三者サービスの障害による損害については責任を負いません。',
    },
    {
      'title': '6. 利用規約の変更',
      'content': '法令遵守や新機能追加に伴い、本利用規約を随時改定する権利を留保します。改定後の規約は発効日とともに本画面上に掲載されます。',
    },
  ];

  @override
  String get privacyModalTitle => 'プライバシーポリシー';
  @override
  String get privacyModalSubtitle => '暗号化されたプライバシー保護';
  @override
  List<Map<String, String>> get privacyCards => [
    {
      'title': '1. 収集する情報',
      'content': 'AppliQ の利用において、以下の情報を収集します：Googleプロファイル情報（氏名、メールアドレス、プロフィール画像URL）、求人応募データ（企業名、ポジション、選考ステータス、給与、面接メモ）、および端末設定の環境設定。',
    },
    {
      'title': '2. 情報の利用目的',
      'content': '収集した情報は、就職活動トラッキング機能の提供（Supabaseクラウドデータベース同期、面接リマインダー通知、個人分析レポート作成、UI改善）のみに使用されます。',
    },
    {
      'title': '3. 暗号化とデータベースセキュリティ',
      'content': 'すべての通信は TLS/HTTPS 暗号化により保護され、Supabaseデータベース上の 行レベルセキュリティ (RLS) により厳重に管理されます。認証されたご自身のアカウントのみがデータへのアクセスおよび変更を行えます。',
    },
    {
      'title': '4. 第三者へのデータ非売却',
      'content': 'AppliQ は、お客様の応募履歴や個人情報を広告主や第三者に販売、貸与、共有することは一切ありません。',
    },
    {
      'title': '5. アカウントの完全削除と自己管理権',
      'content': 'お客様はいつでもプロフィールの更新、応募履歴のエクスポート、または「プロフィール編集」内の「アカウント削除」ボタンからすべての関連データを完全に削除する権利を有します。',
    },
  ];

  @override
  String get faqSheetTitle => 'よくあるご質問（FAQ）';
  @override
  String get faqSheetSubtitle => 'AppliQの主要機能と使い方に関するガイド';

  @override
  List<Map<String, String>> get faqList => [
    {
      'q': 'AppliQとはどのようなアプリですか？',
      'a': 'AppliQは、応募先ごとの選考管理（カンバンボード＆リスト表示）、面接日程のリマインダー、実務で使える採用担当向け文面テンプレート、選考通過率や年収データのリアルタイム分析までを完結できるスマートな就職・転職活動支援プラットフォームです。',
    },
    {
      'q': 'カンバンボード（ドラッグ＆ドロップ）機能の使い方を教えてください。',
      'a': '「応募」タブ右上の表示切替アイコンをタップするとカンバンボードに切り替わります。応募カードを長押ししてドラッグ＆ドロップするだけで、選考ステータス（応募済み・面接・内定・不採用）を直感的に更新できます。',
    },
    {
      'q': '「フォローアップが必要」とはどのような機能ですか？',
      'a': '「応募済み」ステータスのまま7日以上連絡や進捗がない案件は、ホーム画面に「フォローアップが必要」として自動表示されます。また7日目のタイミングで自動リマインダー通知が届くため、選考状況の確認連絡を見逃しません。',
    },
    {
      'q': '採用担当向けメールテンプレートはどのように活用できますか？',
      'a': '応募カードやアクションメニューから「採用担当向けテンプレート」を開けます。選考状況確認、面接日程調整、課題受領、内定承諾・条件交渉などの自然なビジネス定型文が4言語（日本語・英語・韓国語・インドネシア語）で用意されており、画面を閉じずにワンタップでコピーできます。',
    },
    {
      'q': '応募データのエクスポート形式は何に対応していますか？',
      'a': '「分析」タブのエクスポート機能では、列幅自動調整とパステルヘッダーが施されたExcel（.xlsx）スプレッドシート、および提出や印刷に適した洗練されたPDFレポートの2つの形式に対応しています。',
    },
    {
      'q': '面接リマインダー通知はどのように設定しますか？',
      'a': '応募詳細で面接日程を登録する際に日時を指定してください。プロフィール画面の「通知 & リマインダー」を有効にしておくことで、面接開始前に自動で通知アラームが届きます。',
    },
    {
      'q': 'キャリア分析ファネルはどのように見ればよいですか？',
      'a': '「分析」タブのファネルチャートでは、「応募 ➔ 面接 ➔ 内定 ➔ 承諾」の各選考ステップの通過率がリアルタイムで可視化されます。どの段階で課題があるかを客観的に把握し、書類選考や面接対策の改善に役立ちます。',
    },
    {
      'q': '職歴、給料、添付書類などの個人情報は安全ですか？',
      'a': '万全のセキュリティ体制を整えています。AppliQはSupabaseの行レベルセキュリティ（RLS）およびTLS暗号化を採用しており、あなたの登録情報や職務経歴、希望給与データに第三者がアクセスすることは一切できません。',
    },
    {
      'q': 'ダークモードやモノクロモードは設定できますか？',
      'a': 'はい。「プロフィール ➔ 一般設定」からライトモード、ダークモードの切り替えに加え、洗練されたミニマルなモノクロモードもお選びいただけます。',
    },
    {
      'q': 'アプリの表示言語を切り替えるにはどうすればよいですか？',
      'a': '「プロフィール ➔ 言語設定」から日本語、英語、韓国語、インドネシア語の4言語をいつでも自由に切り替えることができます。UI全体のテキストやテンプレートもすべて選択言語に連動します。',
    },
  ];

  // Settings & Bottom Sheets
  @override
  String get generalSettingsTitle => '一般設定';
  @override
  String get generalSettingsSubtitle => '外観およびアプリの環境設定をカスタマイズ';
  @override
  String get appearanceSection => '外観・テーマ';
  @override
  String get darkModeTitle => 'ダークモード';
  @override
  String get darkModeDesc => 'ダークテーマとライトテーマを切り替えます';
  @override
  String get monochromeTitle => 'モノクロモード';
  @override
  String get monochromeDesc => 'ミニマルなモノトーン配色を適用します';
  @override
  String get preferencesFormatSection => '環境設定・表示形式';
  @override
  String get appLanguageTitle => '表示言語 (Language)';
  @override
  String get appLanguageDesc => 'インターフェース言語を選択';
  @override
  String get defaultCurrencyTitle => 'デフォルト通貨';
  @override
  String get defaultCurrencyDesc => '給与表示の通貨単位フォーマット';
  @override
  String get dateFormatTitle => '日付の表示形式';
  @override
  String get dateFormatDesc => 'アプリ全体の日付フォーマット';
  @override
  String get feedbackHapticSection => '操作フィードバック & 並び順';
  @override
  String get hapticTitle => '触覚フィードバック (振動)';
  @override
  String get hapticDesc => 'ボタン操作時の軽いバイブレーション';
  @override
  String get defaultSortTitle => 'デフォルトの並び順';
  @override
  String get defaultSortDesc => '応募リストの自動並び替え設定';
  @override
  String get sortPickerTitle => '並び替え順の選択';
  @override
  String get sortPickerSubtitle => '求人応募リストの自動並び順';
  @override
  String get sortOptionNewest => '応募日が新しい順';
  @override
  String get sortOptionNewestDesc => '最新の応募をリストの最上部に表示します';
  @override
  String get sortOptionClosest => '締切・日程が近い順';
  @override
  String get sortOptionClosestDesc => '直近に予定がある応募を優先して表示します';
  @override
  String get sortOptionCompanyAZ => '企業名 (昇順 A-Z / 五十音)';
  @override
  String get sortOptionCompanyAZDesc => '企業名の五十音・アルファベット順に並べ替えます';
  @override
  String get sortOptionSalary => '給与が高い順';
  @override
  String get sortOptionSalaryDesc => '提示給与・希望給与が高い順に表示します';
  @override
  String get securitySettingsTitle => 'セキュリティ & 認証';
  @override
  String get securitySettingsSubtitle => 'Google アカウントとクラウドデータベースの保護';
  @override
  String get cloudSyncTitle => 'Google ドライブ クラウド同期';
  @override
  String get cloudSyncSubtitle => '履歴書・職務経歴書・ポートフォリオのクラウド保管';

  @override
  String get quickResume => '履歴書';

  @override
  String get menuExperienceTitle => '経歴・スキル';
  @override
  String get menuExperienceSubtitle => 'ATS履歴書・送付状';
  @override
  String get resumeBuilderTitle => '経歴と履歴書作成';
  @override
  String get previewCvAts => 'ATS履歴書プレビュー';
  @override
  String get coverLetterTitle => 'カバーレター';
  @override
  String get documentPreviewTitle => '書類プレビュー';
  @override
  String get customizeCoverLetter => 'カバーレター設定';
  @override
  String get digitalSignature => 'デジタル署名';
  @override
  String get uploadSignature => '署名をアップロード';
  @override
  String get changeSignature => '署名を変更';
  @override
  String get signatureActive => '署名が設定されています';
  @override
  String get applyChanges => '変更を適用';
  @override
  String get saveResume => '保存';

  // Resume Builder Sections
  @override
  String get rbSectionContactTitle => '基本情報・連絡先';
  @override
  String get rbSectionContactSubtitle => '氏名、連絡先、SNS・ポートフォリオ';
  @override
  String get rbSectionSummaryTitle => '自己PR・サマリー';
  @override
  String get rbSectionSummarySubtitle => '経歴の概要と自身の強み';
  @override
  String get rbSectionEducationTitle => '学歴';
  @override
  String rbSectionEducationSubtitle(int count) => '$count 件の学歴';
  @override
  String get rbSectionExperienceTitle => '職歴・プロジェクト経験';
  @override
  String rbSectionExperienceSubtitle(int count) => '$count 件の職歴';
  @override
  String get rbSectionCertificationTitle => '資格・免許';
  @override
  String rbSectionCertificationSubtitle(int count) => '$count 件の資格';
  @override
  String get rbSectionTechSkillsTitle => '技術スキル';
  @override
  String rbSectionTechSkillsSubtitle(int count) => '$count 件のスキル';
  @override
  String get rbSectionSoftSkillsTitle => 'ソフトスキル';
  @override
  String rbSectionSoftSkillsSubtitle(int count) => '$count 件のスキル';
  @override
  String get rbSectionCoverLetterTitle => 'カバーレター詳細情報';
  @override
  String get rbSectionCoverLetterSubtitle => '生年月日、住所、添付書類チェックリスト';

  // Resume Builder Form Labels & Hints
  @override
  String get cityCountryLabel => '居住地・国 (City, Country)';
  @override
  String get cityCountryHint => '例: 東京都, 日本';
  @override
  String get phoneNumberLabel => '電話番号 / WhatsApp';
  @override
  String get phoneNumberHint => '090-1234-5678';
  @override
  String get emailLabel => 'メールアドレス';
  @override
  String get emailHint => 'yamada@email.com';
  @override
  String get linkedinLabel => 'LinkedIn URL (任意)';
  @override
  String get linkedinHint => 'linkedin.com/in/yamada';
  @override
  String get portfolioLabel => 'ポートフォリオ / GitHub (任意)';
  @override
  String get portfolioHint => 'github.com/yamada';

  @override
  String get summaryLabel => '自己PR・職務要約 (Summary)';
  @override
  String get summaryHint => 'これまでの経歴、専門スキル、主な実績などを簡潔に記載してください...';

  @override
  String get addEducationButton => '+ 学歴を追加';
  @override
  String get addExperienceButton => '+ 職歴を追加';
  @override
  String get addCertificationButton => '+ 資格・免許を追加';

  @override
  String get addTechSkillLabel => '技術スキルの追加';
  @override
  String get addTechSkillHint => '例: Flutter, Python, SQL...';
  @override
  String get addSoftSkillLabel => 'ソフトスキルの追加';
  @override
  String get addSoftSkillHint => '例: 問題解決力, チームワーク...';

  @override
  String get birthPlaceDateLabel => '生年月日・出身地';
  @override
  String get birthPlaceDateHint => '例: 東京都, 2000年1月12日';
  @override
  String get fullAddressLabel => '現住所 (住民票/居住地)';
  @override
  String get fullAddressHint => '例: 東京都新宿区西新宿1-1-1';
  @override
  String get lastEducationLabel => '最終学歴 (学部・専攻)';
  @override
  String get lastEducationHint => '例: 東京大学 工学部 情報工学科';
  @override
  String get targetJobPositionLabel => '希望職種';
  @override
  String get targetJobPositionHint => '例: モバイルエンジニア / UIデザイナー';
  @override
  String get maritalStatusLabel => '配偶者・婚姻状況';
  @override
  String get citizenshipLabel => '国籍';
  @override
  String get attachmentListLabel => '添付書類一覧:';

  // Resume Builder Dialogs
  @override
  String get addEducation => '学歴の追加';
  @override
  String get editEducation => '学歴の編集';
  @override
  String get institutionName => '学校名・教育機関名';
  @override
  String get institutionHint => '例: 東京大学';
  @override
  String get degreeAndMajor => '学位・専攻';
  @override
  String get degreeHint => '例: 学士 (情報工学)';
  @override
  String get educationPeriod => '在籍期間';
  @override
  String get educationPeriodHint => '例: 2020年4月 - 2024年3月';
  @override
  String get gpaLabel => 'GPA / 成績評価 (任意)';
  @override
  String get gpaHint => '例: 3.85 / 4.00';
  @override
  String get institutionLocation => '学校所在地';
  @override
  String get institutionLocationHint => '例: 東京都文京区';
  @override
  String get educationActivities => '主な実績・活動 (1行1項目)';
  @override
  String get educationActivitiesHint => '例: UI/UXコンペティション優勝\n学生自治会 会長';
  @override
  String get resumeSavedSuccess => '履歴書とプロフィールをクラウドに保存しました！';

  @override
  String get addExperience => '職歴・プロジェクト経験の追加';
  @override
  String get editExperience => '職歴・プロジェクト経験の編集';
  @override
  String get positionLabel => '役職・ポジション';
  @override
  String get positionHint => '例: モバイル開発エンジニア';
  @override
  String get workPeriod => '勤務期間';
  @override
  String get workPeriodHint => '例: 2023年4月 - 現在';
  @override
  String get responsibilitiesLabel => '主な業務内容・実績 (1行1項目)';
  @override
  String get responsibilitiesHint => '例: Flutterを用いた主要機能の設計と開発\nユーザー継続率を20%改善';

  @override
  String get addCertification => '資格・免許の追加';
  @override
  String get editCertification => '資格・免許の編集';
  @override
  String get certificateName => '資格・検定名';
  @override
  String get certificateHint => '例: 応用情報技術者試験 / Google Cloud 認定';
  @override
  String get issuerOrg => '発行機関・主催団体';
  @override
  String get issuerHint => '例: IPA / Google / AWS';
  @override
  String get obtainedYear => '取得年月';
  @override
  String get yearHint => '例: 2024年3月';

  // Smart Job Parser
  @override
  String get smartParserTitle => 'スマートパーサー';
  @override
  String get smartParserSubtitle => '求人テキストまたはリンクを貼り付け';
  @override
  String get smartParserPasteHint => '求人テキストまたはリンクを貼り付け…';
  @override
  String get smartParserButton => '自動抽出';
  @override
  String get smartParserPasteClipboard => 'クリップボード貼付';
  @override
  String get smartParserClear => 'クリア';
  @override
  String get smartParserSuccess => '求人情報を抽出しました！';
  @override
  String get smartParserNoText => '求人テキストを入力してください。';
  @override
  String get smartParserDetectedBadge => '検出情報';
  @override
  String get smartParserApplyToForm => 'フォームに適用';
  @override
  String get smartParserAutoFillBanner => '求人情報を自動入力';

  // Career & Currently Working Hub
  @override
  String get menuCareerTitle => 'キャリアと経験';
  @override
  String get menuCareerSubtitle => '現在の職務・経歴・ATS履歴書';
  @override
  String get careerScreenTitle => 'キャリアの軌跡';
  @override
  String get currentlyWorkingHeader => '現在の勤務先';
  @override
  String get currentlyWorkingSubtitle => '現在就いている役職と勤務先';
  @override
  String get noCurrentlyWorking => '現在の職務は未設定です';
  @override
  String get noCurrentlyWorkingDesc => '現在の役職を追加するか、採用された応募をリンクしてください。';
  @override
  String get setCurrentlyWorkingBtn => '現在の職務を設定';
  @override
  String get workHistoryHeader => '職務経歴';
  @override
  String get workHistorySubtitle => '過去の職歴とマイルストーン';
  @override
  String get noWorkHistory => '過去の職歴がありません';
  @override
  String get noWorkHistoryDesc => '過去の職歴を記録してATS履歴書を完成させましょう。';
  @override
  String get addExperienceBtn => '経歴を追加';
  @override
  String get isCurrentlyWorkingCheckbox => '現在この役職で勤務中';
  @override
  String get startDateLabel => '開始日';
  @override
  String get endDateLabel => '終了日';
  @override
  String get presentLabel => '現在';
  @override
  String get endJobConfirmTitle => 'この職務を終了しますか？';
  @override
  String get endJobConfirmMessage => '終了日を設定して過去の職歴に移動します。';
  @override
  String get deleteExperienceConfirmTitle => '経歴を削除しますか？';
  @override
  String get deleteExperienceConfirmMessage => 'この経歴データは完全に削除されます。';
  @override
  String get acceptedPromptTitle => '採用おめでとうございます！';
  @override
  String get acceptedPromptMessage => 'この応募を現在の勤務先（Currently Working）として登録しますか？';
  @override
  String get acceptedPromptConfirm => '現在の職務に設定';
  @override
  String get acceptedPromptLater => 'あとで';
  @override
  String get activeRoleBadge => '在籍中';
  @override
  String get careerMonthlySalary => '月給';
  @override
  String get careerAtsCardTitle => 'ATS履歴書・職務経歴書生成';
  @override
  String get careerAtsCardDesc => '登録した経歴データからATS対応PDF履歴書を自動生成します。';

  // Enums & Dynamic Values
  @override
  String localizedEmploymentType(EmploymentType type) {
    switch (type) {
      case EmploymentType.fullTime:
        return '正社員';
      case EmploymentType.internship:
        return 'インターン';
      case EmploymentType.contract:
        return '契約社員';
      case EmploymentType.partTime:
        return 'パート・アルバイト';
      case EmploymentType.freelance:
        return '業務委託・フリーランス';
    }
  }

  @override
  String localizedWorkSystem(WorkSystem system) {
    switch (system) {
      case WorkSystem.onSite:
        return '出社 (オンサイト)';
      case WorkSystem.hybrid:
        return 'ハイブリッド';
      case WorkSystem.wfh:
        return 'フルリモート (在宅勤務)';
      case WorkSystem.remoteOverseas:
        return '海外リモート';
      case WorkSystem.flexible:
        return 'フレックス';
    }
  }

  @override
  String localizedJobPortal(JobPortal portal) {
    switch (portal) {
      case JobPortal.linkedIn:
        return 'LinkedIn';
      case JobPortal.jobStreet:
        return 'JobStreet';
      case JobPortal.glints:
        return 'Glints';
      case JobPortal.kalibrr:
        return 'Kalibrr';
      case JobPortal.dealls:
        return 'Dealls';
      case JobPortal.magangHub:
        return 'MagangHub';
      case JobPortal.techInAsia:
        return 'Tech in Asia';
      case JobPortal.referral:
        return 'リファラル・知人紹介';
      case JobPortal.directEmail:
        return '企業直接連絡・スカウト';
      case JobPortal.kitaLulus:
        return 'KitaLulus';
      case JobPortal.jobFair:
        return 'ジョブフェア';
      case JobPortal.website:
        return '企業採用サイト';
      case JobPortal.instagram:
        return 'SNS・ソーシャルメディア';
      case JobPortal.komunitas:
        return 'コミュニティ・勉強会';
      case JobPortal.freelance:
        return 'クラウドソーシング';
      case JobPortal.lainnya:
        return 'その他';
    }
  }

  @override
  String localizedStatus(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.applied:
        return '応募済み';
      case ApplicationStatus.interview:
        return '面接中';
      case ApplicationStatus.offering:
        return '内定・オファー';
      case ApplicationStatus.accepted:
        return '内定承諾';
      case ApplicationStatus.rejected:
        return '不通過';
      case ApplicationStatus.noResponse:
        return '未返信';
    }
  }

  @override
  String localizedResult(String result) {
    switch (result.trim().toLowerCase()) {
      case 'lolos':
      case 'selesai':
      case 'passed':
      case 'done':
      case '合格':
      case '通過':
        return '合格';
      case 'diterima':
      case 'offering':
      case 'accepted':
      case '内定':
        return '内定';
      case 'gagal':
      case 'ditolak':
      case 'failed':
      case 'rejected':
      case 'tidak lolos':
      case '不合格':
      case 'お見送り':
        return '不通過';
      case 'waiting':
      case 'menunggu':
      case '選考中':
      case '結果待ち':
      default:
        return '結果待ち';
    }
  }
}
