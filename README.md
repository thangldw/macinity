# Macinity for macOS

## English

Macinity 3.2.0 unifies monitoring and utilities in a native Mac workspace. Developed by [thangldw](https://thangldw.github.io/) & Codex.

- Action Center collects favorites and recent workflows; Smart Diagnostics explains observed CPU, memory, storage and network conditions. Work Profiles preview selected workspace, audio and Keep Awake actions.
- Utilities cover startup/background inventory, Keep Awake, external drives/file locks, ports, batch rename with preview/undo, SHA-256, folder comparison, package/runtime inspection and device/workspace management.
- Battery details and charge/discharge history, clearer sensor groups, independent Disk and Network screens, automatic application inventory and Wi-Fi access tools extend monitoring.
- English, Vietnamese, Japanese and Simplified Chinese; language and appearance live in Settings.

### New in 3.2

Adds a menu-bar quick panel, `macinity://` links, opt-in clipboard history with local snippets, Open/Snooze on health notifications, a weekly Mac report, ⌘K tool search and near-duplicate photo review (similar photos are grouped with a keep/remove suggestion; removals go to the Trash only after confirmation). See the [user guide](docs/USER-GUIDE.md).

### Install and release status

Macinity 3.2.0 is published. Use the [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0) for published assets; a local build is not a published download. The release is ad-hoc signed and **not notarized**. macOS may require **System Settings → Privacy & Security → Open Anyway** after the first blocked launch. Do not disable Gatekeeper or remove quarantine. Requirements: macOS 13+, ARM64 or x86_64; physical Intel/macOS 13 verification remains incomplete. Homebrew installation is unavailable; `packaging/homebrew/macinity.rb` is an unpublished draft cask.

Download the DMG and matching SHA-256 file, verify the checksum, open the disk image, read the first-launch guide and drag Macinity.app into Applications. Upgrades keep your data: the bundle identifier `com.thang.toolbox` and the `~/Library/Application Support/Toolbox` directory intentionally remain unchanged.

### What you can do

- Live monitoring: process identities and trends, CPU/memory, disk/network rates, battery/thermal and optional menu-bar status.
- Hardware: machine profile, available mapped CPU/GPU temperatures, fan RPM, battery temperature and observed system power, with freshness and missing readings.
- Wi-Fi/LAN: interface/IP/gateway/DNS/media/carrier observations, Wi-Fi signal/channel/link rate and explicit nearby scans.
- Network measurements: destination DNS/TCP443 checks and 20-probe ICMP latency/loss/jitter by button; cancel and retained timestamps.
- Health: default-off bounded local history, median baselines, session sensor charts/JSON/CSV and opt-in in-app alerts.
- Network changes: opt-in session connection/path observations; no packet capture or firewall.
- Storage/projects: folder allocation, duplicate candidates, selected-root rebuildable artifacts, developer workspace and growth checkpoints.
- Applications: dossiers and evidence-linked leftovers; evidence is not deletion permission. CPU priority changes require explicit review.
- Changes/recovery: installer evidence, comparisons, reviewed eligible moves to Trash and recovery to an unoccupied original path.

### Privacy and limits

No account, telemetry, analytics, automatic deletion or cloud sync. Explicit network probes contact the destinations you enter; update checking contacts GitHub. History is optional and bounded. Permissions expand coverage, never authorize deletion. Physical sensor mappings are model dependent; link rate is not Internet speed, snapshots do not establish exclusive bytes, and connection observations are not a firewall. See [Privacy](PRIVACY.md), [Security](SECURITY.md) and [release readiness](docs/production/RELEASE-READINESS.md) for executed checks and remaining limits.

### Build, contribute and documentation

Requires Swift 6 on macOS 13+. `swift test` needs full Xcode for XCTest; Command Line Tools can run the smoke scripts and the release build. From `apps/macinity`, run `swift test`, the smoke scripts `./scripts/test_core.sh`, `./scripts/test_storage.sh`, `./scripts/test_changes.sh`, `./scripts/test_app.sh` and `./scripts/test_monitoring.sh`, then `./scripts/lint_localizations.swift`. Build with `./scripts/build_app.sh` (host architecture) or `./scripts/build_universal.sh` (ARM64 + x86_64), then `./scripts/build_dmg.sh`. The app is `apps/macinity/dist/Macinity.app`; the source executable and modules use `Macinity`. `script/build_and_run.sh` builds and launches it. Verify with `./scripts/verify_release.sh --allow-adhoc`; this checks structural integrity, not Apple notarization. From the repository root, `bash tests/documentation_contract.sh` checks the documentation.

Read [User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Operations](docs/OPERATIONS.md), [Release operations](docs/OPERATIONS-RELEASE.md), [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md). Previous Macinity releases remain in GitHub's immutable tag/release history. [Apache License 2.0](LICENSE).

## Tiếng Việt

Macinity 3.2.0 hợp nhất giám sát và tiện ích trong một workspace quản lý Mac native. Phát triển bởi [thangldw](https://thangldw.github.io/) & Codex.

- Action Center gom mục yêu thích và thao tác gần đây; Smart Diagnostics giải thích trạng thái CPU, bộ nhớ, dung lượng và mạng quan sát được. Work Profiles cho xem trước thao tác workspace, âm thanh và Keep Awake.
- Tiện ích gồm startup/background, Keep Awake, ổ ngoài/file đang mở, cổng, đổi tên hàng loạt có preview/hoàn tác, SHA-256, so sánh thư mục, package/runtime và quản lý thiết bị/workspace.
- Bổ sung thông tin pin và lịch sử sạc xả, nhóm cảm biến dễ đọc, màn hình Disk và Network riêng, tự quét ứng dụng và tiện ích Wi-Fi.
- Hỗ trợ tiếng Anh, Việt, Nhật và Trung giản thể; ngôn ngữ và giao diện nằm trong Settings.

### Mới trong 3.2

Thêm bảng nhanh trên menu bar, liên kết `macinity://`, lịch sử clipboard tùy chọn kèm snippet cục bộ, Mở/Tạm hoãn trên thông báo sức khỏe, báo cáo Mac hàng tuần, tìm công cụ bằng ⌘K và duyệt ảnh gần trùng (nhóm ảnh giống nhau, gợi ý giữ/loại; chỉ chuyển vào Trash sau khi xác nhận). Xem [hướng dẫn](docs/USER-GUIDE.md).

### Cài đặt và trạng thái release

Macinity 3.2.0 đã phát hành. Tải artifact đã công bố từ [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0); bản build cục bộ không phải bản phát hành. Release ký ad-hoc và **chưa notarize**. Khi lần mở đầu bị chặn, macOS có thể yêu cầu **System Settings → Privacy & Security → Open Anyway**. Không tắt Gatekeeper hay xóa quarantine. Yêu cầu macOS 13+, ARM64 hoặc x86_64; kiểm chứng trên máy Intel/macOS 13 thật còn thiếu. Chưa cài được qua Homebrew; `packaging/homebrew/macinity.rb` là bản nháp cask chưa công bố.

Tải DMG và file SHA-256 cùng phiên bản, xác minh checksum, mở disk image, đọc hướng dẫn mở lần đầu và kéo Macinity.app vào Applications. Nâng cấp vẫn giữ dữ liệu: bundle identifier `com.thang.toolbox` và thư mục `~/Library/Application Support/Toolbox` được giữ nguyên có chủ đích.

### Chức năng

- Giám sát trực tiếp: định danh và xu hướng process, CPU/bộ nhớ, tốc độ disk/network, pin/nhiệt độ và trạng thái menu bar tùy chọn.
- Phần cứng: hồ sơ máy, nhiệt độ CPU/GPU đã map (nếu có), RPM quạt, nhiệt độ pin và công suất hệ thống quan sát được, kèm độ mới và số đo thiếu.
- Wi-Fi/LAN: interface/IP/gateway/DNS/media/carrier, tín hiệu/kênh/link rate Wi-Fi và quét mạng lân cận khi bấm nút.
- Đo mạng: kiểm tra DNS/TCP443 tới đích đã nhập và 20 probe ICMP đo latency/loss/jitter theo nút bấm; có hủy và giữ timestamp kết quả cũ.
- Health: lịch sử cục bộ có giới hạn, mặc định tắt, baseline trung vị, biểu đồ cảm biến theo phiên, xuất JSON/CSV và cảnh báo trong app khi bật.
- Thay đổi mạng: quan sát kết nối/đường đi trong phiên khi bật; không bắt gói tin, không phải firewall.
- Storage/projects: phân bổ thư mục, ứng viên trùng lặp, artifact dựng lại được trong thư mục gốc đã chọn, developer workspace và mốc tăng trưởng.
- Applications: hồ sơ ứng dụng và phần còn sót có bằng chứng; bằng chứng không phải quyền xóa. Đổi priority CPU cần duyệt rõ ràng.
- Changes/recovery: bằng chứng installer, so sánh, duyệt trước khi chuyển file đủ điều kiện vào Trash và khôi phục khi đường dẫn gốc còn trống.

### Privacy và giới hạn

Không account, telemetry, analytics, tự xóa hay cloud sync. Probe chủ động chỉ kết nối tới đích bạn nhập; kiểm tra cập nhật kết nối GitHub. Lịch sử là tùy chọn và có giới hạn. Quyền hệ thống mở rộng phạm vi quan sát, không cấp quyền xóa. Mapping cảm biến phụ thuộc model; link rate không phải tốc độ Internet, snapshot không chứng minh dung lượng độc quyền và quan sát kết nối không phải firewall. Xem [Privacy](PRIVACY.md), [Security](SECURITY.md) và [release readiness](docs/production/RELEASE-READINESS.md) về các kiểm tra đã chạy và giới hạn còn lại.

### Build, đóng góp và tài liệu

Cần Swift 6 trên macOS 13+. `swift test` cần full Xcode cho XCTest; Command Line Tools chạy được smoke script và release build. Từ `apps/macinity`, chạy `swift test`, các smoke script `./scripts/test_core.sh`, `./scripts/test_storage.sh`, `./scripts/test_changes.sh`, `./scripts/test_app.sh` và `./scripts/test_monitoring.sh`, rồi `./scripts/lint_localizations.swift`. Build bằng `./scripts/build_app.sh` (kiến trúc máy hiện tại) hoặc `./scripts/build_universal.sh` (ARM64 + x86_64), rồi `./scripts/build_dmg.sh`. App nằm ở `apps/macinity/dist/Macinity.app`; executable và module trong source dùng `Macinity`. `script/build_and_run.sh` build rồi mở app. `./scripts/verify_release.sh --allow-adhoc` kiểm tra tính toàn vẹn cấu trúc, không chứng minh Apple notarization. Từ thư mục gốc repository, `bash tests/documentation_contract.sh` kiểm tra tài liệu.

Xem [User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Operations](docs/OPERATIONS.md), [Release operations](docs/OPERATIONS-RELEASE.md), [Contributing](CONTRIBUTING.md) và [Changelog](CHANGELOG.md). Các release Macinity trước đó vẫn nằm trong lịch sử tag/release bất biến trên GitHub. [Apache License 2.0](LICENSE).

## 日本語

Macinity 3.2.0 は、監視と各種ツールを Mac 管理用の native workspace に統合します。[thangldw](https://thangldw.github.io/) & Codex が開発しました。

- Action Center はお気に入りと最近の操作をまとめ、Smart Diagnostics は観測した CPU・メモリ・容量・ネットワークの状態を説明します。Work Profiles は workspace・音声・Keep Awake の操作を事前に確認できます。
- 起動項目・バックグラウンド項目、Keep Awake、外部ドライブとファイルロック、ポート、プレビューと取り消し付きの一括名称変更、SHA-256、フォルダ比較、package/runtime の確認、デバイスと workspace の管理を提供します。
- バッテリー詳細と充放電履歴、整理したセンサーグループ、独立した Disk/Network 画面、アプリの自動一覧、Wi-Fi ツールで監視を拡張します。
- 英語・ベトナム語・日本語・簡体字中国語に対応し、言語と外観は Settings で変更できます。

### 3.2 の新機能

メニューバーのクイックパネル、`macinity://` リンク、任意のクリップボード履歴とローカルスニペット、ヘルス通知の開く/スヌーズ、週次 Mac レポート、⌘K ツール検索、類似写真レビュー（似た写真をグループ化し残す/削除の候補を提示。削除は確認後に Trash へ移動）を追加しました。[ユーザーガイド](docs/USER-GUIDE.md)を参照してください。

### インストールと release 状況

Macinity 3.2.0 を公開しました。公開済みの artifact は [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0) から入手してください。ローカル build は公開版ではありません。Ad-hoc 署名で **notarize されていません**。初回起動がブロックされた場合、**System Settings → Privacy & Security → Open Anyway** が必要なことがあります。Gatekeeper の無効化や quarantine の削除はしないでください。macOS 13 以降、ARM64 または x86_64 が必要です。実機の Intel/macOS 13 での検証は未完了です。Homebrew ではインストールできません。`packaging/homebrew/macinity.rb` は未公開の cask 草案です。

同じ version の DMG と SHA-256 ファイルをダウンロードして checksum を確認し、disk image を開いて初回起動ガイドを読み、Macinity.app を Applications へドラッグします。アップグレード時にデータを保持するため、bundle identifier `com.thang.toolbox` と `~/Library/Application Support/Toolbox` ディレクトリは意図的に変更していません。

### 機能

- ライブ監視：process の識別と推移、CPU/メモリ、disk/network の速度、バッテリー/温度、任意のメニューバー表示。
- ハードウェア：マシン情報、利用可能な mapped CPU/GPU 温度、ファン RPM、バッテリー温度、観測したシステム電力。鮮度と欠測を表示します。
- Wi-Fi/LAN：interface/IP/gateway/DNS/media/carrier、Wi-Fi の信号・チャネル・link rate、ボタン操作による周辺スキャン。
- ネットワーク測定：入力した宛先への DNS/TCP443 チェックと 20 回の ICMP probe による latency/loss/jitter。キャンセルと以前の timestamp を保持します。
- Health：初期状態でオフの上限付きローカル履歴、中央値ベースライン、セッションのセンサーグラフと JSON/CSV、任意のアプリ内アラート。
- ネットワーク変化：任意で有効にするセッション中の接続/経路の観測。パケットキャプチャやファイアウォールではありません。
- Storage/projects：フォルダ容量、重複候補、選択したルート内の再生成可能な artifact、developer workspace と増加チェックポイント。
- Applications：アプリの詳細と証拠付きの残存ファイル。証拠は削除許可ではありません。CPU priority の変更には明示的な確認が必要です。
- Changes/recovery：インストーラーの証拠と比較、確認後の対象ファイルの Trash への移動、元のパスが空いている場合の復元。

### Privacy と制限

アカウント、テレメトリ、アナリティクス、自動削除、クラウド同期はありません。明示的な probe は入力した宛先にのみ接続し、アップデート確認は GitHub に接続します。履歴は任意で上限付きです。権限は観測範囲を広げますが、削除を許可するものではありません。センサーの mapping は機種に依存します。link rate はインターネット速度ではなく、snapshot は専有容量を、接続の観測はファイアウォール機能を証明しません。実行した検証と残る制限は [Privacy](PRIVACY.md)、[Security](SECURITY.md)、[release readiness](docs/production/RELEASE-READINESS.md) に記載しています。

### Build・貢献・資料

macOS 13 以降で Swift 6 が必要です。`swift test` には XCTest のため完全な Xcode が必要で、smoke script と release build は Command Line Tools でも実行できます。`apps/macinity` で `swift test`、smoke script `./scripts/test_core.sh`、`./scripts/test_storage.sh`、`./scripts/test_changes.sh`、`./scripts/test_app.sh`、`./scripts/test_monitoring.sh`、続いて `./scripts/lint_localizations.swift` を実行します。`./scripts/build_app.sh`（現在のアーキテクチャ）または `./scripts/build_universal.sh`（ARM64 + x86_64）で build し、`./scripts/build_dmg.sh` を実行します。App は `apps/macinity/dist/Macinity.app`、source の実行ファイルと module は `Macinity` です。`script/build_and_run.sh` で build と起動ができます。`./scripts/verify_release.sh --allow-adhoc` は構造の整合性を確認するもので、Apple notarization を証明しません。リポジトリのルートで `bash tests/documentation_contract.sh` を実行するとドキュメントを検証できます。

[User guide](docs/USER-GUIDE.md)、[Architecture](docs/ARCHITECTURE.md)、[Operations](docs/OPERATIONS.md)、[Release operations](docs/OPERATIONS-RELEASE.md)、[Contributing](CONTRIBUTING.md)、[Changelog](CHANGELOG.md) を参照してください。以前の Macinity release は GitHub の変更不可な tag/release 履歴に残っています。[Apache License 2.0](LICENSE)。
