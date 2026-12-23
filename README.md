# Macinity for macOS

[English](#english) · [Tiếng Việt](#tiếng-việt) · [日本語](#日本語) · [Donate](https://ko-fi.com/thangldw)

## English

Macinity is a free, open-source Mac app that tells you in plain words how your Mac is doing and helps you tidy it up. It is native, runs on your Mac only, and never deletes anything on its own. The current release is 3.6.4.

![Macinity home page with common tasks](docs/images/home.png)

### What it does

- **Free up space:** clear caches, find large files you no longer use, remove duplicates and similar photos, and uninstall apps with their leftovers.
- **Check your Mac:** one page answers whether disk, protection, speed, temperature and battery are all right, with one next step for each.
- **Find what slows it down:** see which apps use the processor, memory, disk and network, now and over time.
- **Tidy photos:** sort photos and videos into month folders, and find old screenshots and photos of text by searching the words in them.
- **Fix Wi-Fi problems:** see where the connection fails and get advice you can act on.
- **Everyday tools:** clipboard history, keep awake, work profiles, startup items, batch rename with undo, and ⌘K search across every tool.

Available in English, Vietnamese, Japanese and Simplified Chinese, in light and dark.

### Install

1. Download `Macinity-3.6.4.dmg` from the [v3.6.4 release](https://github.com/thangldw/macinity/releases/tag/v3.6.4).
2. Open it and drag Macinity.app into Applications.
3. Open Macinity. macOS blocks the first launch because the app is ad-hoc signed and not notarized by Apple. Go to **System Settings → Privacy & Security → Open Anyway**. Do not turn off Gatekeeper.

Requires macOS 13 or later, on Apple silicon or Intel. To check the download, compare its SHA-256 with the `.sha256` file in the release.

### Update

Open **Settings → Check for Updates**, then choose **Download and install**. Macinity checks the download against the release checksum, restarts, and moves the old version to the Trash. Your data is kept.

**On 3.6.3, install 3.6.4 by hand:** the update button in that version freezes the app.

### Privacy and safety

- No account, telemetry, ads or cloud sync.
- Nothing is removed without your review. Files you remove go to the Trash. Deleting for good, such as emptying the Trash or removing a local snapshot, is a separate step that you confirm.
- It connects to the internet only when you ask: to check for or download an update, to test a network address you enter, or to run a tool that needs it.

Details: [Privacy](PRIVACY.md), [Security](SECURITY.md) and [known limits](docs/production/RELEASE-READINESS.md).

### Support Macinity

Macinity is free and has no paid features. If it helps you, a donation supports further work on it.

- [Donate on Ko-fi](https://ko-fi.com/thangldw), once or monthly.
- [Sponsor on GitHub](https://github.com/sponsors/thangldw).

Donations are voluntary and do not unlock anything. Starring the repository or [reporting a problem](https://github.com/thangldw/macinity/issues) helps too.

### Build from source

Requires full Xcode with Swift 6.

```sh
cd apps/macinity
swift test                    # run the tests
./scripts/build_universal.sh
./scripts/build_dmg.sh        # create dist/Macinity.app and the DMG
```

More: [User guide](docs/USER-GUIDE.md), [Architecture](docs/ARCHITECTURE.md), [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md).

### License

[Apache License 2.0](LICENSE). Developed by [thangldw](https://github.com/thangldw).

## Tiếng Việt

Macinity là app Mac miễn phí, mã nguồn mở, cho bạn biết tình trạng máy bằng lời dễ hiểu và giúp dọn dẹp máy. App được viết riêng cho macOS, chỉ chạy trên máy bạn và không bao giờ tự xoá gì. Phiên bản hiện tại là 3.6.4.

![Trang chủ Macinity với các việc hay làm](docs/images/home.png)

### App làm được gì

- **Giải phóng dung lượng:** dọn cache, tìm file lớn lâu không dùng, bỏ file trùng và ảnh giống nhau, gỡ app kèm file còn sót.
- **Khám máy:** một trang cho biết ổ đĩa, bảo vệ, tốc độ, nhiệt độ và pin có ổn không, mỗi mục kèm một việc nên làm.
- **Tìm nguyên nhân máy chậm:** xem app nào đang dùng nhiều bộ xử lý, bộ nhớ, ổ đĩa và mạng, lúc này và theo thời gian.
- **Sắp xếp ảnh:** chia ảnh và video vào thư mục theo tháng, tìm lại ảnh chụp màn hình và ảnh chụp chữ bằng chính chữ trong ảnh.
- **Xử lý Wi-Fi trục trặc:** xem kết nối hỏng ở đâu và nhận lời khuyên làm theo được.
- **Công cụ hằng ngày:** lịch sử clipboard, giữ máy thức, hồ sơ làm việc, mục khởi động, đổi tên hàng loạt có hoàn tác, và tìm mọi công cụ bằng ⌘K.

Có tiếng Anh, Việt, Nhật và Trung giản thể, giao diện sáng và tối.

### Cài đặt

1. Tải `Macinity-3.6.4.dmg` từ [bản phát hành v3.6.4](https://github.com/thangldw/macinity/releases/tag/v3.6.4).
2. Mở file và kéo Macinity.app vào Applications.
3. Mở Macinity. macOS sẽ chặn lần mở đầu vì app ký ad-hoc và chưa được Apple chứng thực (not notarized). Vào **System Settings → Privacy & Security → Open Anyway**. Không tắt Gatekeeper.

Cần macOS 13 trở lên, chạy trên Apple silicon hoặc Intel. Để kiểm tra file tải về, so mã SHA-256 với file `.sha256` trong bản phát hành.

### Cập nhật

Mở **Cài đặt → Kiểm tra cập nhật**, rồi chọn **Tải và cài**. Macinity đối chiếu file tải về với checksum của bản phát hành, khởi động lại và chuyển bản cũ vào Thùng rác. Dữ liệu của bạn được giữ nguyên.

**Nếu đang dùng 3.6.3, hãy cài 3.6.4 bằng tay:** nút cập nhật ở bản đó làm treo app.

### Riêng tư và an toàn

- Không tài khoản, không thu thập dữ liệu, không quảng cáo, không đồng bộ đám mây.
- Không bỏ gì khi bạn chưa duyệt. File bạn bỏ được chuyển vào Thùng rác. Xoá hẳn, như dọn Thùng rác hoặc xoá snapshot trên máy, là bước riêng cần bạn xác nhận.
- Chỉ kết nối Internet khi bạn yêu cầu: kiểm tra hoặc tải bản cập nhật, thử địa chỉ mạng bạn nhập, hoặc chạy công cụ cần mạng.

Chi tiết: [Quyền riêng tư](PRIVACY.md), [Bảo mật](SECURITY.md) và [các giới hạn đã biết](docs/production/RELEASE-READINESS.md).

### Ủng hộ Macinity

Macinity miễn phí và không có tính năng trả tiền. Nếu app giúp ích cho bạn, một khoản ủng hộ sẽ giúp tôi tiếp tục phát triển.

- [Ủng hộ qua Ko-fi](https://ko-fi.com/thangldw), một lần hoặc hằng tháng.
- [Tài trợ qua GitHub](https://github.com/sponsors/thangldw).

Việc ủng hộ là tự nguyện và không mở khoá thêm gì. Gắn sao cho repo hoặc [báo lỗi](https://github.com/thangldw/macinity/issues) cũng là giúp đỡ.

### Build từ mã nguồn

Cần Xcode đầy đủ với Swift 6.

```sh
cd apps/macinity
swift test                    # chạy test
./scripts/build_universal.sh
./scripts/build_dmg.sh        # tạo dist/Macinity.app và DMG
```

Xem thêm: [Hướng dẫn sử dụng](docs/USER-GUIDE.md), [Kiến trúc](docs/ARCHITECTURE.md), [Đóng góp](CONTRIBUTING.md) và [Lịch sử thay đổi](CHANGELOG.md).

### Giấy phép

[Apache License 2.0](LICENSE). Phát triển bởi [thangldw](https://github.com/thangldw).

## 日本語

Macinityは、Macの状態をわかりやすい言葉で伝え、整理を手伝う無料のオープンソースアプリです。macOS専用に作られ、お使いのMac上だけで動作し、勝手に何かを削除することはありません。現在のバージョンは3.6.4です。

![よく使う操作が並ぶMacinityのホーム画面](docs/images/home.png)

### できること

- **空き容量を増やす：** キャッシュの掃除、使っていない大きなファイルの検索、重複ファイルや似た写真の整理、アプリと残存ファイルの削除ができます。
- **Macの健康チェック：** ディスク、保護、速度、温度、バッテリーに問題がないかを1ページで示し、それぞれ次の操作を1つ案内します。
- **遅い原因を探す：** プロセッサ、メモリ、ディスク、ネットワークを多く使うアプリを、現在と過去の両方で確認できます。
- **写真の整理：** 写真と動画を月別フォルダに分け、スクリーンショットや文字の写真を、写っている文字で検索できます。
- **Wi-Fiの問題を調べる：** 接続がどこで失敗しているかを確認し、実行できるアドバイスを表示します。
- **日常のツール：** クリップボード履歴、スリープ防止、作業プロファイル、起動項目、取り消し可能な一括名称変更、⌘Kでの全ツール検索。

英語、ベトナム語、日本語、簡体字中国語と、ライト・ダークの両方の外観に対応しています。

### インストール

1. [v3.6.4リリース](https://github.com/thangldw/macinity/releases/tag/v3.6.4)から`Macinity-3.6.4.dmg`をダウンロードします。
2. 開いて、Macinity.appをアプリケーションフォルダへドラッグします。
3. Macinityを開きます。ad-hoc署名でAppleの公証を受けていない（not notarized）ため、初回起動はmacOSにブロックされます。**System Settings → Privacy & Security → Open Anyway** を選んでください。Gatekeeperは無効にしないでください。

macOS 13以降が必要です。Apple siliconとIntelの両方で動作します。ダウンロードを確認するには、SHA-256をリリースの`.sha256`ファイルと比べてください。

### アップデート

**設定 → アップデートを確認** を開き、**ダウンロードしてインストール** を選びます。Macinityはダウンロードをリリースのチェックサムと照合し、再起動して、古いバージョンをゴミ箱へ移動します。データはそのまま残ります。

**3.6.3をお使いの場合は、3.6.4を手動でインストールしてください。** 3.6.3のアップデートボタンを押すとアプリが固まります。

### プライバシーと安全性

- アカウント、データ収集、広告、クラウド同期はありません。
- 確認なしに削除することはありません。削除したファイルはゴミ箱へ移動します。ゴミ箱を空にする、ローカルスナップショットを消すなどの完全な削除は、確認が必要な別の操作です。
- インターネットに接続するのは、アップデートの確認やダウンロード、入力したアドレスの接続テスト、通信が必要なツールの実行を指示したときだけです。

詳細：[プライバシー](PRIVACY.md)、[セキュリティ](SECURITY.md)、[既知の制限](docs/production/RELEASE-READINESS.md)。

### Macinityを支援する

Macinityは無料で、有料機能はありません。お役に立てたら、寄付で今後の開発を支援していただけます。

- [Ko-fiで寄付する](https://ko-fi.com/thangldw)（1回または毎月）。
- [GitHubでスポンサーになる](https://github.com/sponsors/thangldw)。

寄付は任意で、追加機能が使えるようになるものではありません。スターを付けることや[問題の報告](https://github.com/thangldw/macinity/issues)も助けになります。

### ソースからのビルド

Swift 6を含むフル版のXcodeが必要です。

```sh
cd apps/macinity
swift test                    # テストを実行
./scripts/build_universal.sh
./scripts/build_dmg.sh        # dist/Macinity.appとDMGを作成
```

関連資料：[ユーザーガイド](docs/USER-GUIDE.md)、[アーキテクチャ](docs/ARCHITECTURE.md)、[コントリビューション](CONTRIBUTING.md)、[変更履歴](CHANGELOG.md)。

### ライセンス

[Apache License 2.0](LICENSE)。開発：[thangldw](https://github.com/thangldw)。
