# Macinity for macOS

## English

Macinity is a native macOS app that puts system monitoring and everyday utilities in one workspace. The current release is 3.2.0. Website: <https://thangldw.github.io/macinity/>.

### Install

Download `Macinity-3.2.0.dmg` and its SHA-256 file from the [v3.2.0 release](https://github.com/thangldw/macinity/releases/tag/v3.2.0), verify the checksum, open the disk image and drag Macinity.app into Applications.

- Requirements: macOS 13 or later, Apple silicon or Intel (universal build).
- The release is ad-hoc signed and not notarized. After the first blocked launch, open **System Settings → Privacy & Security → Open Anyway**. Do not disable Gatekeeper.
- Upgrading keeps your data: the bundle identifier and the Application Support folder are unchanged on purpose.
- There is no Homebrew cask yet; `packaging/homebrew/macinity.rb` is an unpublished draft.

### Features

- Monitoring: processes, CPU, memory, disk and network rates, battery and thermal state, optional menu-bar status and a menu-bar quick panel.
- Hardware: machine profile, mapped CPU/GPU temperatures where available, fan speed, battery history and observed system power.
- Network: Wi-Fi/LAN details, nearby scans on request, DNS/TCP checks and ICMP latency, loss and jitter measured when you press the button.
- Health: optional local history with baselines, sensor charts with JSON/CSV export, opt-in alerts and a weekly Mac report.
- Storage and apps: folder sizes, duplicate and near-duplicate photo review, rebuildable project artifacts, app dossiers and leftovers. Nothing is deleted without your review; removals go to the Trash.
- Utilities: Action Center, Smart Diagnostics, Work Profiles, Keep Awake, startup items, ports, file locks, batch rename with undo, SHA-256, folder comparison, clipboard history, ⌘K tool search and `macinity://` links.
- Languages: English, Vietnamese, Japanese and Simplified Chinese.

### Privacy

No account, telemetry, analytics, automatic deletion or cloud sync. Network probes contact only the destinations you enter, and the update check contacts GitHub. See [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md) and [release readiness](docs/production/RELEASE-READINESS.md) for the checks that were run and the known limits.

### Build from source

Requires Swift 6 and full Xcode. From `apps/macinity`:

- `swift test` and `./scripts/test_monitoring.sh` run the tests.
- `./scripts/lint_localizations.swift` checks the four localizations.
- `./scripts/build_universal.sh` then `./scripts/build_dmg.sh` produce `dist/Macinity.app` and the DMG.
- `./scripts/verify_release.sh --allow-adhoc` checks the package structure (not notarization).

From the repository root, `bash tests/documentation_contract.sh` checks the trilingual docs and their links.

### Documentation

[User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Operations](docs/OPERATIONS.md), [Release operations](docs/OPERATIONS-RELEASE.md), [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md). Licensed under the [Apache License 2.0](LICENSE).

## Tiếng Việt

Macinity là ứng dụng macOS native gom việc giám sát hệ thống và các tiện ích hằng ngày vào một chỗ. Phiên bản hiện tại là 3.2.0. Website: <https://thangldw.github.io/macinity/>.

### Cài đặt

Tải `Macinity-3.2.0.dmg` và file SHA-256 từ [release v3.2.0](https://github.com/thangldw/macinity/releases/tag/v3.2.0), kiểm tra checksum, mở disk image rồi kéo Macinity.app vào Applications.

- Yêu cầu: macOS 13 trở lên, Apple silicon hoặc Intel (bản universal).
- Bản phát hành ký ad-hoc và chưa notarize (not notarized). Sau lần mở đầu bị chặn, vào **System Settings → Privacy & Security → Open Anyway**. Không tắt Gatekeeper.
- Nâng cấp giữ nguyên dữ liệu: bundle identifier và thư mục Application Support được giữ nguyên có chủ đích.
- Chưa có Homebrew cask; `packaging/homebrew/macinity.rb` là bản nháp chưa công bố.

### Tính năng

- Giám sát: tiến trình, CPU, bộ nhớ, tốc độ ổ đĩa và mạng, pin và nhiệt độ, trạng thái trên menu bar (tùy chọn) và bảng nhanh trên menu bar.
- Phần cứng: thông tin máy, nhiệt độ CPU/GPU khi có, tốc độ quạt, lịch sử pin và công suất hệ thống quan sát được.
- Mạng: thông tin Wi-Fi/LAN, quét mạng xung quanh theo yêu cầu, kiểm tra DNS/TCP và đo độ trễ, mất gói, jitter ICMP khi bấm nút.
- Sức khỏe máy: lịch sử cục bộ tùy chọn kèm baseline, biểu đồ cảm biến xuất JSON/CSV, cảnh báo tùy chọn và báo cáo Mac hằng tuần.
- Lưu trữ và ứng dụng: dung lượng thư mục, duyệt file trùng và ảnh gần trùng, artifact dự án có thể build lại, hồ sơ ứng dụng và file sót lại. Không xóa gì khi bạn chưa duyệt; file bị loại được chuyển vào Trash.
- Tiện ích: Action Center, Smart Diagnostics, Work Profiles, Keep Awake, mục khởi động, cổng, file đang bị khóa, đổi tên hàng loạt có hoàn tác, SHA-256, so sánh thư mục, lịch sử clipboard, tìm công cụ bằng ⌘K và liên kết `macinity://`.
- Ngôn ngữ: Anh, Việt, Nhật và Trung giản thể.

### Quyền riêng tư

Không tài khoản, telemetry, analytics, tự động xóa hay đồng bộ đám mây. Các phép đo mạng chỉ kết nối tới đích bạn nhập, còn kiểm tra cập nhật kết nối tới GitHub. Xem [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md) và [release readiness](docs/production/RELEASE-READINESS.md) để biết các kiểm tra đã chạy và giới hạn còn lại.

### Build từ mã nguồn

Cần Swift 6 và Xcode đầy đủ. Trong `apps/macinity`:

- `swift test` và `./scripts/test_monitoring.sh` chạy test.
- `./scripts/lint_localizations.swift` kiểm tra bốn bản dịch.
- `./scripts/build_universal.sh` rồi `./scripts/build_dmg.sh` tạo `dist/Macinity.app` và DMG.
- `./scripts/verify_release.sh --allow-adhoc` kiểm tra cấu trúc gói (không phải notarization).

Từ thư mục gốc, `bash tests/documentation_contract.sh` kiểm tra tài liệu ba ngôn ngữ và các liên kết.

### Tài liệu

[Hướng dẫn sử dụng](docs/USER-GUIDE.md), [Kiến trúc](docs/ARCHITECTURE.md), [Vận hành](docs/OPERATIONS.md), [Vận hành release](docs/OPERATIONS-RELEASE.md), [Đóng góp](CONTRIBUTING.md) và [Changelog](CHANGELOG.md). Giấy phép [Apache License 2.0](LICENSE).

## 日本語

Macinityは、システム監視と日常的なユーティリティを1つのワークスペースにまとめたネイティブmacOSアプリです。現在のリリースは3.2.0です。Webサイト: <https://thangldw.github.io/macinity/>。

### インストール

[v3.2.0リリース](https://github.com/thangldw/macinity/releases/tag/v3.2.0)から`Macinity-3.2.0.dmg`とSHA-256ファイルをダウンロードし、チェックサムを確認してからディスクイメージを開き、Macinity.appをApplicationsへドラッグします。

- 動作環境: macOS 13以降、Apple siliconまたはIntel（ユニバーサルビルド）。
- リリースはad-hoc署名で、公証されていません（not notarized）。初回起動がブロックされたら **System Settings → Privacy & Security → Open Anyway** を開いてください。Gatekeeperは無効にしないでください。
- アップグレードしてもデータは保持されます。bundle identifierとApplication Supportフォルダは意図的に変更していません。
- Homebrew caskはまだありません。`packaging/homebrew/macinity.rb`は未公開の下書きです。

### 機能

- 監視: プロセス、CPU、メモリ、ディスクとネットワークの速度、バッテリーと温度、任意のメニューバー表示とメニューバーのクイックパネル。
- ハードウェア: マシン情報、取得できる場合のCPU/GPU温度、ファン回転数、バッテリー履歴、観測したシステム電力。
- ネットワーク: Wi-Fi/LANの詳細、要求時の周辺スキャン、DNS/TCPチェック、ボタン操作で測るICMPの遅延・損失・ジッター。
- ヘルス: ベースライン付きの任意のローカル履歴、JSON/CSVで書き出せるセンサーグラフ、任意のアラート、週次Macレポート。
- ストレージとアプリ: フォルダ容量、重複ファイルと類似写真のレビュー、再ビルド可能なプロジェクト成果物、アプリ情報と残存ファイル。確認なしに削除はせず、削除したものはTrashへ移動します。
- ユーティリティ: Action Center、Smart Diagnostics、Work Profiles、Keep Awake、起動項目、ポート、ファイルロック、取り消し可能な一括名称変更、SHA-256、フォルダ比較、クリップボード履歴、⌘Kツール検索、`macinity://`リンク。
- 言語: 英語、ベトナム語、日本語、簡体字中国語。

### プライバシー

アカウント、テレメトリー、アナリティクス、自動削除、クラウド同期はありません。ネットワーク測定は入力した宛先にのみ接続し、アップデート確認はGitHubに接続します。実施した検証と既知の制限は[PRIVACY.md](PRIVACY.md)、[SECURITY.md](SECURITY.md)、[release readiness](docs/production/RELEASE-READINESS.md)を参照してください。

### ソースからのビルド

Swift 6とフル版のXcodeが必要です。`apps/macinity`で実行します。

- `swift test`と`./scripts/test_monitoring.sh`でテストを実行します。
- `./scripts/lint_localizations.swift`で4言語のローカライズを確認します。
- `./scripts/build_universal.sh`の後に`./scripts/build_dmg.sh`を実行すると`dist/Macinity.app`とDMGができます。
- `./scripts/verify_release.sh --allow-adhoc`はパッケージ構造を確認します（公証の確認ではありません）。

リポジトリのルートで`bash tests/documentation_contract.sh`を実行すると、3言語のドキュメントとリンクを確認できます。

### ドキュメント

[ユーザーガイド](docs/USER-GUIDE.md)、[アーキテクチャ](docs/ARCHITECTURE.md)、[運用](docs/OPERATIONS.md)、[リリース運用](docs/OPERATIONS-RELEASE.md)、[コントリビューション](CONTRIBUTING.md)、[変更履歴](CHANGELOG.md)。ライセンスは[Apache License 2.0](LICENSE)です。
