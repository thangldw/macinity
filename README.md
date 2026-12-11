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

Macinity 3.2.0 is published. Use the [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0) for published assets; a local build is not a published download. The release is ad-hoc signed and **not notarized**. macOS may require **System Settings → Privacy & Security → Open Anyway** after the first blocked launch. Do not disable Gatekeeper or remove quarantine. Requirements: macOS 13+, ARM64 or x86_64; physical Intel/macOS 13 verification remains incomplete. Homebrew installation is unavailable.

Download the DMG and matching SHA-256 file, verify the checksum, open the disk image, read the first-launch guide and drag Macinity.app into Applications. Retain your data when upgrading: bundle ID the existing bundle identifier and the existing Application Support directory intentionally remain unchanged.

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

Build with Swift 6 and full Xcode. From `apps/macinity`, run `swift test`, `./scripts/test_monitoring.sh`, `./scripts/lint_localizations.swift`, `./scripts/build_universal.sh` and `./scripts/build_dmg.sh`. The resulting app is `dist/Macinity.app`; the source executable and modules use `Macinity`. Verify with `./scripts/verify_release.sh --allow-adhoc`; this checks structural integrity, not Apple notarization.

Read [User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Operations](docs/OPERATIONS.md), [Release operations](docs/OPERATIONS-RELEASE.md), [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md). Previous Macinity releases remain in GitHub's immutable tag/release history. [Apache License 2.0](LICENSE).

## Tiếng Việt

Macinity 3.2.0 hợp nhất giám sát và tiện ích trong không gian quản lý Mac native. Phát triển bởi [thangldw](https://thangldw.github.io/) & Codex.

- Action Center gom mục yêu thích và thao tác gần đây; Smart Diagnostics giải thích trạng thái CPU, bộ nhớ, dung lượng và mạng quan sát được. Work Profiles cho xem trước thao tác workspace, âm thanh và Keep Awake.
- Tiện ích gồm startup/background, Keep Awake, ổ ngoài/file đang mở, cổng, đổi tên hàng loạt có preview/hoàn tác, SHA-256, so sánh thư mục, package/runtime và quản lý thiết bị/workspace.
- Bổ sung thông tin pin/lịch sử sạc xả, nhóm cảm biến dễ đọc, tách Disk/Network, tự quét ứng dụng và tiện ích Wi-Fi.
- Hỗ trợ Anh, Việt, Nhật và Trung giản thể; ngôn ngữ/giao diện nằm trong Settings.

### Mới trong 3.2

Thêm bảng nhanh trên menu bar, liên kết `macinity://`, lịch sử clipboard tùy chọn kèm snippet cục bộ, Mở/Tạm hoãn trên thông báo sức khỏe, báo cáo Mac hàng tuần, tìm công cụ bằng ⌘K và duyệt ảnh gần trùng (nhóm ảnh giống nhau, gợi ý giữ/loại; chỉ chuyển vào Trash sau khi xác nhận). Xem [hướng dẫn](docs/USER-GUIDE.md).

### Cài đặt và trạng thái release

Macinity 3.2.0 đã phát hành. Tải artifact đã công bố từ [release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0); local build không phải download đã phát hành. Release ký ad-hoc và **chưa notarize**. Khi lần mở đầu bị chặn, macOS có thể yêu cầu **System Settings → Privacy & Security → Open Anyway**. Không tắt Gatekeeper/xóa quarantine. Yêu cầu macOS 13+, ARM64/x86_64; kiểm chứng Intel/macOS 13 vật lý còn thiếu. Chưa có Homebrew.

Tải DMG và SHA-256 cùng phiên bản, xác minh checksum, mở disk image, đọc hướng dẫn và kéo Macinity.app vào Applications. Khi nâng cấp giữ dữ liệu: bundle ID bundle identifier hiện có và thư mục Application Support hiện có được giữ nguyên có chủ đích.

### Chức năng

- Giám sát: identity/trend process, CPU/memory, tốc độ disk/network, battery/thermal, menu-bar tùy chọn.
- Phần cứng: profile máy, nhiệt độ CPU/GPU mapped khả dụng, RPM quạt, nhiệt pin/công suất hệ thống quan sát; freshness/missing rõ ràng.
- Wi-Fi/LAN: interface/IP/gateway/DNS/media/carrier, signal/channel/link rate và nearby scan theo nút.
- Phép đo mạng: DNS/TCP443 tới đích nhập và20probe ICMP latency/loss/jitter; cancel và timestamp kết quả cũ.
- Health: history local bounded mặc định tắt, baseline median, sensor chart phiên/JSON/CSV, in-app alert opt-in.
- Thay đổi mạng: connection/path observations trong RAM phiên opt-in; không packet capture/firewall.
- Storage/projects: allocation thư mục, duplicate candidates, artifact rebuildable trong root đã chọn, developer workspace/growth checkpoints.
- Applications: dossier/leftover có evidence; evidence không phải quyền xóa. Đổi priority CPU cần review rõ ràng.
- Changes/recovery: evidence installer/comparison, duyệt trước khi chuyển file đủ điều kiện vào Trash, restore khi path gốc trống.

### Privacy và giới hạn

Không account/telemetry/analytics/tự xóa/cloud sync. Probe explicit kết nối đích bạn nhập; checkupdate kết nối GitHub. History tùy chọn/bounded. Quyền mở coverage không cấp quyền xóa. Mapping sensor theo model; linkrate không Internet speed, snapshot không proofexclusivebytes, quan sát connection không firewall. [Privacy](PRIVACY.md), [Security](SECURITY.md), [release readiness](docs/production/RELEASE-READINESS.md) ghi checks đã chạy và giới hạn.

### Build, đóng góp và tài liệu

Build bằng Swift 6 và bộ Xcode đầy đủ. Từ `apps/macinity`, chạy `swift test`, `./scripts/test_monitoring.sh`, `./scripts/lint_localizations.swift`, `./scripts/build_universal.sh`, `./scripts/build_dmg.sh`. App là `dist/Macinity.app`; executable/module trong source dùng `Macinity`. `./scripts/verify_release.sh --allow-adhoc` kiểm tra tính toàn vẹn của bộ cài, không chứng minh notarization.

Xem [User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Operations](docs/OPERATIONS.md), [Release operations](docs/OPERATIONS-RELEASE.md), [Contributing](CONTRIBUTING.md), [Changelog](CHANGELOG.md). Release Macinity trước đó giữ trong tag/release history trên GitHub. [Apache-2.0](LICENSE).

## 日本語

Macinity 3.2.0は監視と各ツールをMac管理用のnative workspaceに統合します。[thangldw](https://thangldw.github.io/) & Codexが開発しました。

- Action Centerはお気に入りと最近の操作、Smart DiagnosticsはCPU・メモリ・容量・ネットワークの観測結果を表示します。Work Profilesはworkspace・音声・Keep Awake操作を事前確認します。
- 起動項目、Keep Awake、外部ドライブとファイルロック、ポート、一括名称変更と取り消し、SHA-256、フォルダ比較、package/runtime、デバイスとworkspace管理を追加しました。
- バッテリー詳細と充放電履歴、整理したセンサー、独立したDisk/Network画面、アプリの自動一覧、Wi-Fiツールを提供します。
- 英語・ベトナム語・日本語・簡体字に対応し、言語と外観はSettingsで変更できます。

### 3.2の新機能

メニューバーのクイックパネル、`macinity://`リンク、任意のクリップボード履歴とローカルスニペット、ヘルス通知の開く/スヌーズ、週次Macレポート、⌘Kツール検索、類似写真レビュー（似た写真をグループ化し残す/削除の候補を提示。削除は確認後にTrashへ移動）を追加。[ユーザーガイド](docs/USER-GUIDE.md)を参照。

### インストールとrelease状況

Macinity 3.2.0を公開しました。[Release page](https://github.com/thangldw/macinity/releases/tag/v3.2.0)に公開されたartifactを使用してください。Localbuildは公開downloadではありません。Ad-hoc署名で**notarize されていません**。初回起動がblockedの場合、**System Settings → Privacy & Security → Open Anyway**が必要なことがあります。Gatekeeper無効化/quarantine削除はしません。macOS 13+/ARM64/x86_64、physicalIntel/macOS 13検証は未完。Homebrewなし。

同versionのDMG/SHA-256をdownloadしてchecksum確認、diskimage内guideを読みMacinity.appをApplicationsへ。Upgrade時のデータを保持するためbundleID 既存bundle identifierと既存Application Supportディレクトリを意図的に維持します。

### 機能

- ライブ監視：processidentity/trend、CPU/memory、disk/networkrate、battery/thermal、optionalmenu-bar。
- Hardware：machineprofile、利用可能なmappedCPU/GPUtemp、fanRPM、batterytemp/観測systempower、freshness/missing表示。
- Wi-Fi/LAN：interface/IP/gateway/DNS/media/carrier、signal/channel/linkrate、明示nearby scan。
- Network測定：入力destinationのDNS/TCP443と20ICMPprobe latency/loss/jitter、cancel/以前のtimestamp保持。
- Health：初期offのboundedlocalhistory、medianbaseline、sessionchart/JSON/CSV、opt-inin-appalert。
- Networkchanges：opt-insessionconnection/path観測、packet capture/firewallなし。
- Storage/projects：folderallocation/duplicatecandidate、選択root内rebuildableartifact、developerworkspace/growthcheckpoint。
- Applications：dossier/evidence-linkedleftover。Evidenceは削除許可ではなく、CPUpriority変更は明示reviewが必要。
- Changes/recovery：installerevidence/comparison、review後のeligibleTrash移動、元pathが空の場合のrestore。

### Privacyと制限

Account/telemetry/analytics/自動削除/cloud syncなし。明示probeは入力先へ、updatecheckはGitHubへ接続。Historyはoptional/bounded。権限はcoverageを広げますが削除許可ではありません。Sensorはmodel依存、linkrateはInternet速度ではなくsnapshotのexclusivebytesやfirewallを証明しません。[Privacy](PRIVACY.md)、[Security](SECURITY.md)、[release readiness](docs/production/RELEASE-READINESS.md)に検証と制限を記載。

### Build・貢献・資料

Swift 6 và bộ Xcode đầy đủでbuild。`apps/macinity`から`swift test`、`./scripts/test_monitoring.sh`、`./scripts/lint_localizations.swift`、`./scripts/build_universal.sh`、`./scripts/build_dmg.sh`。Appは`dist/Macinity.app`、source実行ファイル/moduleは`Macinity`です。`./scripts/verify_release.sh --allow-adhoc`はstructuralintegrityでApple notarization証明ではありません。

[User guide](docs/USER-GUIDE.md)、[Architecture](docs/ARCHITECTURE.md)、[Operations](docs/OPERATIONS.md)、[Release operations](docs/OPERATIONS-RELEASE.md)、[Contributing](CONTRIBUTING.md)、[Changelog](CHANGELOG.md)を参照。以前のMacinity releaseはGitHubtag/release historyで保持。[Apache-2.0](LICENSE)。
