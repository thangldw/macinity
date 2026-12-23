# Macinity changelog

## English

### Macinity 3.6.4 — 2026-12-23

Ad-hoc signed, not notarized. Fixes the in-app updater added in 3.6.3, which hung while quitting and then replaced the app underneath the running copy without restarting. The updater now quits correctly, cancels without changes if the app is still running after 30 seconds, and checks that the downloaded app is the expected Macinity version. People on 3.6.3 should install 3.6.4 by hand.

### Macinity 3.6.3 — 2026-12-23

Ad-hoc signed, not notarized. Macinity can install its own updates: Check for Updates in Settings now offers a Download and install button that fetches the universal DMG, verifies it against the release checksum, replaces the running copy and restarts, moving the old version to the Trash. It refuses to install on a checksum or signature mismatch, and only runs when Macinity is in the Applications folder.

### Macinity 3.6.2 — 2026-12-23

Ad-hoc signed, not notarized. Fixes page text showing through the title and tabs while scrolling on macOS 26 and later, introduced in 3.6.1. The title and tabs now sit on the page colour.

### Macinity 3.6.1 — 2026-12-23

Ad-hoc signed, not notarized. Status messages, notes, reports and notifications in the storage and change modules are translated to English, Japanese and Chinese instead of showing Vietnamese, and the localization lint now checks them. Inactive windows no longer show a white strip behind the tabs. The app ignores saved window state, so a session that ended with no window no longer makes later launches use the fallback window.

### Macinity 3.6.0 — 2026-12-23

Ad-hoc signed, not notarized. Mac Health opens on a new Health Check page: one overall answer, then one sentence and one next step per topic. Technical notes on the health pages are folded away. Sentences in Security, Wi-Fi advice, Wi-Fi history and slowness history that appeared in English are translated, including those with values inside.

### Macinity 3.5.0 — 2026-12-23

Ad-hoc signed, not notarized. Liquid Glass on macOS 26 and later for the sidebar, page tabs, search field and main buttons; cards stay solid and older macOS versions keep the previous look. Release builds now record the SDK they were built with, without which macOS kept the old window style.

### Macinity 3.4.0 — 2026-12-23

Ad-hoc signed, not notarized. Friendlier design: the sidebar has six areas with page tabs, Home states how the Mac is doing in everyday words and offers common tasks, and Storage opens on a one-button cleanup.

### Macinity 3.3.4 — 2026-12-23

Ad-hoc signed, not notarized. Duplicate Files, photo review and Storage Analyzer use the shared folder menu. Duplicate Files and photo review skip online-only cloud files, hidden folders and app data in ~/Library, and refuse system folders. Stop now stops a running duplicate scan.

### Macinity 3.3.3 — 2026-12-23

Ad-hoc signed, not notarized. Large Files, Notes & Screenshots and Sort Photos by Month work on any folder, including external disks; system, app and library-package folders are refused and online-only cloud files are skipped. Files trashed from an external disk can be restored in the app. A failed text recognition is reported instead of being treated as no text. Installation links point to the GitHub repository.

### Macinity 3.3.2 — 2026-12-23

Ad-hoc signed, not notarized. Notes & Screenshots now reads Japanese, Vietnamese (with accents) and Chinese as well as English, and search ignores accents and spaces.

### Macinity 3.3.1 — 2026-12-23

Ad-hoc signed, not notarized. File Utilities gains Large Files: find big files you have not opened for a while in Downloads, Documents, Desktop or Movies and move chosen ones to the Trash (restorable). File Utilities also gains Sort Photos by Month: moves photos and videos into YYYYMM folders by date taken (falling back to date created) or by date created, with a preview, no overwriting and one-step undo. It also gains Notes & Screenshots: finds screenshots, photos of text (read on this Mac with on-device text recognition), exact copies and damaged images in a folder, lets you search the recognised text, and moves chosen files to the Trash. Battery & Thermal adds a plain-language battery verdict from macOS health, charge cycles and recorded charging history.

### Macinity 3.3.0 — 2026-12-22

Ad-hoc signed, not notarized. Quick Clean can now free space immediately (permanently delete only what Macinity itself moved to the Trash, after confirmation) and covers more developer caches. New Disk Guardian explains what fills the disk, including cloud-mirror folders, purgeable space, local Time Machine snapshots and container VM disks, can make iCloud Drive files online-only, and shows a menu-bar badge when space runs low. Wi-Fi gets plain-language findings, failing-layer diagnosis and an opt-in quality history. Smart Diagnostics gains an opt-in "slowness over time" log. A read-only Security screen reports FileVault, Gatekeeper, SIP, firewall and pending updates. Cleanup has a dry run, and Disk Guardian and the dry run can export Markdown reports with personal paths and cloud account names removed. Recording features are off until enabled, local only, and bounded to 7 days.

### Macinity 3.2.0 — 2026-11-17

Adds a menu-bar quick panel, `macinity://` links, opt-in clipboard history with local snippets, Open/Snooze on health notifications, a weekly Mac report, ⌘K tool search and near-duplicate photo review (similar photos are grouped with a keep/remove suggestion; removals go to the Trash only after confirmation). See the [user guide](docs/USER-GUIDE.md).

### Macinity 3.1.0 — 2026-10-16

Action Center adds favorites and existing-state summaries. Smart Diagnostics adds explicit, timestamped symptom analysis and comparable-observation deltas. Work Profiles extends compatible workspace presets with reviewed audio/Keep Awake steps and per-step results. See [scope and verification](docs/product/ACTION-WORKFLOWS.md). Macinity branding, the utility suite, battery history and separate Disk/Network navigation are included.

### Macinity 3.0.0

The native interface adds live monitoring, hardware profiles and available mapped sensors, Sleep Inspector, Wi-Fi/LAN observations and explicit diagnostics, optional health history/baselines, sensor recording/exports, smart alerts, session connection changes, app dossiers, growth/workspace tools and local reports. Existing installer evidence, reviewed storage actions and recovery remain.

### Compatibility and trust

Bundle ID, executable/module identifiers and the existing support-data directory remain compatible. English, Vietnamese, Japanese and Simplified Chinese are packaged. The explicitly authorized distribution is ad-hoc signed and not notarized. No Homebrew, firewall, fan control, automatic CPU cap/suspension, exclusive snapshot-byte accounting or calibrated CPU-Z/HWMonitor parity is claimed.

### Validation and known limits

Tests, source/locale checks, universal packaging and exact release artifact verification are recorded in [readiness](docs/production/RELEASE-READINESS.md). Current foreground profiling, physical Intel/macOS 13/Ethernet, full VoiceOver, Japanese critical-copy review and native notification delivery remain unverified. Earlier resource deviations are not a current-package pass. Prior Macinity releases remain in [GitHub release history](https://github.com/thangldw/macinity/releases).

## Tiếng Việt

### Macinity 3.6.4 — 2026-12-23

Ký ad-hoc, chưa notarized. Sửa tính năng tự cập nhật thêm ở 3.6.3: app bị treo khi thoát, rồi bị thay file trong lúc còn chạy và không khởi động lại. Nay app thoát đúng cách, huỷ mà không thay đổi gì nếu sau 30 giây app vẫn chạy, và kiểm tra app tải về đúng là phiên bản Macinity cần cài. Ai đang dùng 3.6.3 nên cài 3.6.4 bằng tay.

### Macinity 3.6.3 — 2026-12-23

Ký ad-hoc, chưa notarized. Macinity tự cài được bản cập nhật: mục Kiểm tra cập nhật trong Cài đặt nay có nút Tải và cài — tải DMG universal, đối chiếu checksum của bản phát hành, thay bản đang chạy rồi khởi động lại và chuyển bản cũ vào Thùng rác. App từ chối cài nếu checksum hoặc chữ ký không khớp, và chỉ chạy khi Macinity nằm trong thư mục Applications.

### Macinity 3.6.2 — 2026-12-23

Ký ad-hoc, chưa notarized. Sửa lỗi chữ trong trang lộ qua tiêu đề và hàng tab khi cuộn trên macOS 26 trở lên, phát sinh từ 3.6.1. Tiêu đề và hàng tab nay nằm trên nền màu của trang.

### Macinity 3.6.1 — 2026-12-23

Ký ad-hoc, chưa notarized. Trạng thái, ghi chú, báo cáo và thông báo ở phần dung lượng và theo dõi thay đổi đã có bản tiếng Anh, Nhật, Trung thay vì hiện tiếng Việt; bộ kiểm tra bản dịch nay quét cả các câu này. Cửa sổ không hoạt động không còn dải trắng sau hàng tab. App bỏ qua trạng thái cửa sổ đã lưu, nên phiên kết thúc khi không có cửa sổ không còn khiến các lần mở sau dùng cửa sổ dự phòng.

### Macinity 3.6.0 — 2026-12-23

Ký ad-hoc, chưa notarized. Sức khỏe máy mở ra trang Khám tổng quát mới: một câu trả lời chung, rồi mỗi mục một câu và một việc nên làm. Ghi chú kỹ thuật ở các trang sức khỏe được thu gọn. Các câu còn hiện tiếng Anh ở Bảo mật, tư vấn Wi-Fi, lịch sử Wi-Fi và lịch sử máy chậm đã được dịch, kể cả câu có số liệu bên trong.

### Macinity 3.5.0 — 2026-12-23

Ký ad-hoc, chưa notarized. Liquid Glass trên macOS 26 trở lên cho thanh bên, tab trang, ô tìm kiếm và nút chính; thẻ nội dung vẫn có nền đặc và macOS cũ hơn giữ giao diện trước đây. Bản phát hành nay ghi đúng SDK đã dùng để build; thiếu thông tin này, macOS giữ kiểu cửa sổ cũ.

### Macinity 3.4.0 — 2026-12-23

Ký ad-hoc, chưa notarized. Giao diện thân thiện hơn: thanh bên còn sáu khu vực với các tab trang, Trang chủ nói tình trạng máy bằng lời dễ hiểu và đưa ra việc hay làm, Dung lượng mở ra màn dọn dẹp một nút bấm.

### Macinity 3.3.4 — 2026-12-23

Ký ad-hoc, chưa notarized. Tệp trùng lặp, duyệt ảnh và Phân tích dung lượng dùng chung menu chọn thư mục. Tệp trùng lặp và duyệt ảnh bỏ qua file chỉ có trên đám mây, thư mục ẩn và dữ liệu ứng dụng trong ~/Library, đồng thời từ chối thư mục hệ thống. Nút Dừng giờ dừng hẳn việc quét tệp trùng.

### Macinity 3.3.3 — 2026-12-23

Ký ad-hoc, chưa notarized. Tệp lớn, Ghi chú & ảnh chụp màn hình và Sắp xếp ảnh theo tháng dùng được với thư mục bất kỳ, kể cả ổ ngoài; thư mục hệ thống, ứng dụng và gói thư viện bị từ chối, file chỉ lưu trên đám mây được bỏ qua. File xóa từ ổ ngoài khôi phục được trong app. Lỗi đọc chữ được báo rõ thay vì coi như không có chữ. Link cài đặt trỏ tới repo GitHub.

### Macinity 3.3.2 — 2026-12-23

Ký ad-hoc, chưa notarized. Ghi chú & ảnh chụp màn hình giờ đọc được tiếng Nhật, tiếng Việt có dấu và tiếng Trung bên cạnh tiếng Anh; tìm kiếm bỏ qua dấu và khoảng trắng.

### Macinity 3.3.1 — 2026-12-23

Ký ad-hoc, chưa notarized. Tiện ích tệp có thêm Tệp lớn: tìm tệp lớn lâu chưa mở trong Downloads, Documents, Desktop hoặc Movies và chuyển tệp được chọn vào Thùng rác (khôi phục được). Tiện ích tệp còn có Sắp xếp ảnh theo tháng: chuyển ảnh và video vào thư mục YYYYMM theo ngày chụp (không có thì ngày tạo) hoặc theo ngày tạo, có xem trước, không ghi đè và hoàn tác một bước. Cũng có Ghi chú & ảnh chụp màn hình: tìm ảnh chụp màn hình, ảnh chụp chữ (đọc chữ ngay trên máy), bản sao y hệt và ảnh hỏng trong một thư mục, cho tìm theo chữ nhận được và chuyển tệp chọn vào Thùng rác. Pin & Nhiệt có thêm đánh giá pin bằng ngôn ngữ dễ hiểu từ sức khỏe macOS, số chu kỳ sạc và lịch sử sạc đã ghi.

### Macinity 3.3.0 — 2026-12-22

Ký ad-hoc, chưa notarized. Dọn nhanh giờ có thể giải phóng dung lượng ngay (chỉ xóa hẳn những gì chính Macinity đã chuyển vào Trash, sau khi xác nhận) và bao phủ thêm cache lập trình. Disk Guardian mới giải thích thứ đang chiếm ổ đĩa — thư mục đồng bộ cloud, dung lượng purgeable, bản chụp Time Machine cục bộ, đĩa ảo container — có thể chuyển tệp iCloud Drive sang chỉ-trên-iCloud và hiện huy hiệu trên menu bar khi sắp hết chỗ. Wi-Fi có diễn giải dễ hiểu, xác định tầng mạng bị lỗi và lịch sử chất lượng tùy chọn. Smart Diagnostics thêm nhật ký "máy chậm theo thời gian" tùy chọn. Màn hình Bảo mật chỉ-đọc báo FileVault, Gatekeeper, SIP, tường lửa và bản cập nhật đang chờ. Dọn dẹp có chạy thử, và Disk Guardian cùng chạy thử có thể xuất báo cáo Markdown đã ẩn đường dẫn cá nhân và tên tài khoản cloud. Các tính năng ghi nhật ký mặc định tắt, chỉ lưu cục bộ, giữ tối đa 7 ngày.

### Macinity 3.2.0 — 2026-11-17

Thêm bảng nhanh trên menu bar, liên kết `macinity://`, lịch sử clipboard tùy chọn kèm snippet cục bộ, Mở/Tạm hoãn trên thông báo sức khỏe, báo cáo Mac hàng tuần, tìm công cụ bằng ⌘K và duyệt ảnh gần trùng (nhóm ảnh giống nhau, gợi ý giữ/loại; chỉ chuyển vào Trash sau khi xác nhận). Xem [hướng dẫn](docs/USER-GUIDE.md).

### Macinity 3.1.0 — 2026-10-16

Trung tâm thao tác thêm mục yêu thích và tóm tắt trạng thái hiện có. Chẩn đoán thông minh phân tích theo triệu chứng, có thời điểm và so sánh mẫu mới. Hồ sơ làm việc giữ tương thích preset cũ, thêm âm thanh/Giữ máy thức có xem trước và kết quả từng bước. Bao gồm nhận diện Macinity, nhóm tiện ích, lịch sử pin và điều hướng Disk/Network riêng.

### Macinity 3.0.0

Native UI bổ sung live monitoring, hardware profile/sensor mapped khả dụng, Sleep Inspector, Wi-Fi/LAN/diagnostics theo nút, health history/baseline tùy chọn, sensor recording/export, smart alerts, connection changes trong phiên, app dossiers/growth/workspace/local reports. Giữ installer evidence, storage actions có review và recovery.

### Compatibility và trust

Bundle ID/executable/module/thư mục dữ liệu hiện có giữ tương thích. Đóng gói Anh/Việt/Nhật/Trung giản thể. Distribution đã được chọn ký ad-hoc/chưa notarized. Không Homebrew/firewall/fan control/automatic CPU cap-suspension/exclusive snapshot bytes/calibrated CPU-Z/HWMonitor parity.

### Validation và giới hạn

[Readiness](docs/production/RELEASE-READINESS.md) ghi tests/source/locale/universal/artifact checks. Foreground profiling/IntelmacOS 13Ethernet vật lý/full VoiceOver/Japanese copy/OS notification chưa proof. Resource deviations cũ không proofpackage mới. Release Macinity cũ giữ trong [GitHubhistory](https://github.com/thangldw/macinity/releases).

## 日本語

### Macinity 3.6.4 — 2026-12-23

Ad-hoc署名、未notarized。3.6.3で追加したアプリ内アップデートを修正しました。終了時に固まり、実行中のままアプリが置き換えられ、再起動しない問題がありました。正しく終了するようにし、30秒後も実行中の場合は何も変更せず中止し、ダウンロードしたアプリが想定したMacinityのバージョンかどうかも確認します。3.6.3をお使いの方は3.6.4を手動でインストールしてください。

### Macinity 3.6.3 — 2026-12-23

Ad-hoc署名、未notarized。Macinityが自分のアップデートをインストールできます。設定の「アップデートを確認」に「ダウンロードしてインストール」ボタンが加わり、universal DMGを取得してリリースのチェックサムで検証し、実行中のコピーを置き換えて再起動し、古いバージョンをゴミ箱へ移動します。チェックサムや署名が一致しない場合はインストールを拒否し、Macinityがアプリケーションフォルダにあるときに限り実行します。

### Macinity 3.6.2 — 2026-12-23

Ad-hoc署名、未notarized。macOS 26以降で、スクロール中にページの文字がタイトルとタブに透けて重なる3.6.1の不具合を修正しました。タイトルとタブの背後をページの色にしました。

### Macinity 3.6.1 — 2026-12-23

Ad-hoc署名、未notarized。ストレージと変更の追跡の状態表示、注記、レポート、通知がベトナム語のまま表示されていた箇所を英語・日本語・中国語に翻訳し、ローカライズ検査の対象に加えました。非アクティブなウィンドウのタブの後ろに出ていた白い帯を解消しました。保存済みのウィンドウ状態を無視するようにし、ウィンドウのない状態で終了した後に予備ウィンドウが開き続ける問題を修正しました。

### Macinity 3.6.0 — 2026-12-23

Ad-hoc署名、未notarized。「Macの健康」は新しい健康チェックのページで開きます。全体の答えに続き、項目ごとに一文と次の操作を表示します。技術的な注記は折りたたみました。セキュリティ、Wi-Fiのアドバイス、Wi-Fi履歴、動作が遅い時間の履歴で英語のまま表示されていた文を、値を含む文も含めて翻訳しました。

### Macinity 3.5.0 — 2026-12-23

Ad-hoc署名、未notarized。macOS 26以降でサイドバー、ページタブ、検索欄、主要ボタンがLiquid Glassに対応。カードは不透明のままで、古いmacOSでは従来の外観を維持します。リリースビルドに使用したSDKを正しく記録するようにしました。この記録がないと、macOSは古いウィンドウ形式を使います。

### Macinity 3.4.0 — 2026-12-23

Ad-hoc署名、未notarized。親しみやすいデザイン：サイドバーは6エリアとページタブになり、ホームはMacの状態を平易な言葉で伝えてよく使う操作を表示し、ストレージはワンボタンの掃除画面で開きます。

### Macinity 3.3.4 — 2026-12-23

Ad-hoc署名、未notarized。重複ファイル、写真の確認、容量分析で共通のフォルダメニューを使えます。重複ファイルと写真の確認は、クラウドのみのファイル、隠しフォルダ、~/Library内のアプリデータをスキップし、システムフォルダは選択できません。「停止」で実行中の重複スキャンが止まります。

### Macinity 3.3.3 — 2026-12-23

Ad-hoc署名、未notarized。「大きなファイル」「メモとスクリーンショット」「写真を月別に整理」で外付けディスクを含む任意のフォルダを選べます。システム、アプリ、ライブラリパッケージのフォルダは選択できず、クラウドのみのファイルはスキップします。外付けディスクからゴミ箱へ移したファイルをアプリ内で復元できます。文字認識の失敗は文字なしと扱わず通知します。インストール案内のリンクはGitHubリポジトリを指します。

### Macinity 3.3.2 — 2026-12-23

Ad-hoc署名、未notarized。「メモとスクリーンショット」が英語に加えて日本語、ベトナム語（声調記号付き）、中国語を読み取れるようになり、検索では声調記号と空白を無視します。

### Macinity 3.3.1 — 2026-12-23

Ad-hoc署名、未notarized。ファイルユーティリティに「大きなファイル」を追加：Downloads、Documents、Desktop、Moviesで長く開いていない大きなファイルを探し、選んだものをゴミ箱へ移動します（復元可能）。ファイルユーティリティには「写真を月別に整理」（動画も対象）も追加：撮影日（なければ作成日）または作成日でYYYYMMフォルダに移動し、プレビュー、上書きなし、1手で取り消しに対応します。さらに「メモとスクリーンショット」も追加：フォルダ内のスクリーンショット、文字の写真（端末内の文字認識で読み取り）、完全に同一のコピー、破損画像を探し、認識した文字で検索でき、選んだファイルをゴミ箱へ移動します。バッテリー＆温度には、macOSのヘルス情報、充電サイクル数、記録した充電履歴に基づく平易なバッテリー判定を追加。

### Macinity 3.3.0 — 2026-12-22

Ad-hoc署名、未notarized。クイック清掃は、確認後にMacinityがTrashへ移したものだけを完全削除して即座に空きを作れるようになり、開発者向けキャッシュの対象も拡大。新しいDisk Guardianは、クラウド同期フォルダ、purgeable領域、ローカルTime Machineスナップショット、コンテナVMディスクなど容量を占めるものを説明し、iCloud Driveのファイルをオンライン専用にでき、空きが少ないときはメニューバーにバッジを表示します。Wi-Fiには平易な診断、障害レイヤーの特定、任意の品質履歴が加わります。Smart Diagnosticsには任意の「時間経過での遅さ」ログを追加。読み取り専用のセキュリティ画面はFileVault、Gatekeeper、SIP、ファイアウォール、保留中のアップデートを表示します。清掃にはドライランがあり、Disk Guardianとドライランは個人のパスとクラウドアカウント名を除いたMarkdownレポートを出力できます。記録機能は既定でオフ、ローカルのみ、最長7日です。

### Macinity 3.2.0 — 2026-11-17

メニューバーのクイックパネル、`macinity://`リンク、任意のクリップボード履歴とローカルスニペット、ヘルス通知の開く/スヌーズ、週次Macレポート、⌘Kツール検索、類似写真レビュー（似た写真をグループ化し残す/削除の候補を提示。削除は確認後にTrashへ移動）を追加。[ユーザーガイド](docs/USER-GUIDE.md)を参照。

### Macinity 3.1.0 — 2026-10-16

アクションセンターにお気に入りと既存状態の概要を追加。スマート診断は症状別の時刻付き分析と新しい観測の比較を提供します。作業プロファイルは旧preset互換を維持し、確認付きの音声・スリープ防止と各ステップの結果を追加します。Macinity、各ツール、バッテリー履歴、Disk/Networkの個別画面を含みます。

### Macinity 3.0.0

Native UIにlive monitoring、hardware profile/available mapped sensor、Sleep Inspector、Wi-Fi/LANと明示diagnostics、optional health history/baseline、sensor record/export、smart alert、session connection change、appdossier/growth/workspace/local reportを追加。Installer evidence、reviewed storage action/recoveryを維持。

### Compatibilityとtrust

Bundle ID/executable/module/既存データ保存先を互換維持。英語・ベトナム語・日本語・簡体字中国語を同梱。配布は明示承認されたad-hoc/unnotarized。Homebrew/firewall/fan control/autoCPU cap-suspension/exclusive snapshot bytes/calibratedCPU-Z/HWMonitorparityの主張なし。

### Validationと制限

[Readiness](docs/production/RELEASE-READINESS.md)にtests/source/locale/universal/artifactcheckを記録。Currentforeground/physicalIntelmacOS 13Ethernet/full VoiceOver/Japanese copy/OS notification未検証、以前resourceはnewpackagepassではありません。以前のリリースは[GitHubhistory](https://github.com/thangldw/macinity/releases)に保持。
