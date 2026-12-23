# Macinity 3.6.4

## English

Macinity 3.6.4 unifies monitoring and utilities in a native Mac workspace. Developed by [thangldw](https://thangldw.github.io/) & Codex.

- New in 3.6.4: installing an update no longer freezes the app. In 3.6.3 the Download and install button hung instead of restarting. **If you have 3.6.3, install this version by hand from the DMG.** If Macinity cannot quit, the update is now cancelled and nothing changes.
- Since 3.6.3: Macinity can update itself. In Settings, Check for Updates now offers a Download and install button: it fetches the universal DMG, checks it against the release checksum, replaces this copy and restarts, moving the old version to the Trash. Nothing installs if the checksum or signature does not match.
- Since 3.6.2: page text no longer shows through the title and tabs while scrolling (a fault in 3.6.1). Since 3.6.1, storage, change tracking, reports and notifications no longer show Vietnamese text in English, Japanese or Chinese, the white strip behind the tabs of inactive windows is gone, and the app no longer opens in a plainer window without the sidebar button after a session that ended with its window closed.
- Health Check: Mac Health opens on one page that says whether the Mac is all right and gives one sentence and one next step for disk space, protection, speed, temperature and battery. Anything that could not be read is shown as unknown, never as fine. Security, Wi-Fi advice and slowness history are now fully translated.
- Liquid Glass on macOS 26 and later. The sidebar, page tabs, search field and main buttons use the system glass. Cards stay solid so text is easy to read. Older macOS versions keep the previous look.
- Friendlier design: the sidebar has six areas (Home, Clean & Organize, Mac Health, What's Running, Network & Devices, Toolbox), Home says how the Mac is doing in everyday words and offers common tasks, and Storage opens on a one-button cleanup.
- Duplicate Files, photo review and Storage Analyzer use the same folder menu. Duplicate Files and photo review skip files stored only in the cloud, hidden folders and app data in ~/Library, and Stop now really stops a duplicate scan.
- Large Files, Notes & Screenshots and Sort Photos by Month work on any folder you choose, including external disks. System, app and library-package folders are refused, and files stored only in the cloud are skipped rather than downloaded. If macOS fails to read text in images, the app now says so instead of treating them as having no text.
- Sort Photos by Month: moves photos and videos into YYYYMM folders by date taken (else created), with a preview, no overwriting and undo of the last sort.
- Notes & Screenshots: finds screenshots, photos of text, exact copies and damaged images; search the recognised text. Reads Japanese, Vietnamese with accents, Chinese and English, and search ignores accents. Reading happens on this Mac, at roughly 4 images per second.
- Large Files: finds big files you have not used for a while.
- Battery: a plain-language verdict from macOS health, charge cycles and charging history.
- Files removed by these tools go to the Trash and can be restored.

Download the universal DMG and matching SHA-256 from this release. Requires macOS 13+. **Ad-hoc signed, not notarized**: after a blocked first launch, use **System Settings → Privacy & Security → Open Anyway**. Never disable Gatekeeper. Quit older app copies before installing Macinity.app; keep only the version you intend to launch. The bundle ID and Macinity data directory remain compatible.

Current GUI performance, full VoiceOver, physical Intel/macOS 13, active Ethernet, real package/service/eject mutations and Accessibility window restoration are not fully verified. Sensor availability depends on hardware. No fan control, hard CPU caps, firewall, password extraction or privileged repair is provided. See [release readiness](../production/RELEASE-READINESS.md) and [utility boundaries](../product/SUPER-APP-EXPANSION.md).

## Tiếng Việt

Macinity 3.6.4 hợp nhất giám sát và tiện ích trong không gian quản lý Mac native. Phát triển bởi [thangldw](https://thangldw.github.io/) & Codex.

- Mới trong 3.6.4: cài bản cập nhật không còn làm treo app. Ở 3.6.3, nút Tải và cài bị treo thay vì khởi động lại. **Nếu đang dùng 3.6.3, hãy cài bản này bằng tay từ DMG.** Nếu Macinity không thoát được, bản cập nhật bị huỷ và không có gì thay đổi.
- Từ 3.6.3: Macinity tự cập nhật được. Trong Cài đặt, mục Kiểm tra cập nhật nay có nút Tải và cài: app tải DMG universal, đối chiếu với checksum của bản phát hành, thay bản hiện tại rồi khởi động lại, và chuyển bản cũ vào Thùng rác. Nếu checksum hoặc chữ ký không khớp thì không cài gì cả.
- Từ 3.6.2: chữ trong trang không còn lộ qua tiêu đề và hàng tab khi cuộn (lỗi của 3.6.1). Từ 3.6.1, phần dung lượng, theo dõi thay đổi, báo cáo và thông báo không còn lẫn tiếng Việt khi dùng tiếng Anh, Nhật hoặc Trung; hết dải trắng sau hàng tab ở cửa sổ không hoạt động; app không còn mở ra cửa sổ rút gọn thiếu nút thanh bên sau phiên trước đã đóng cửa sổ.
- Khám tổng quát: Sức khỏe máy mở ra một trang cho biết máy có ổn không, mỗi mục (dung lượng ổ đĩa, bảo vệ, tốc độ, nhiệt độ, pin) có một câu trả lời và một việc nên làm. Mục nào không đọc được thì ghi là chưa rõ, không coi là ổn. Trang Bảo mật, tư vấn Wi-Fi và lịch sử máy chậm đã được dịch đầy đủ.
- Liquid Glass trên macOS 26 trở lên. Thanh bên, tab trang, ô tìm kiếm và nút chính dùng chất liệu kính của hệ thống. Thẻ nội dung vẫn có nền đặc để dễ đọc. macOS cũ hơn giữ giao diện trước đây.
- Giao diện thân thiện hơn: thanh bên còn sáu khu vực (Trang chủ, Dọn dẹp & sắp xếp, Sức khỏe máy, Đang chạy gì, Mạng & thiết bị, Hộp công cụ), Trang chủ nói tình trạng máy bằng lời dễ hiểu và đưa ra các việc hay làm, còn Dung lượng mở ra màn dọn dẹp một nút bấm.
- Tệp trùng lặp, duyệt ảnh giống nhau và Phân tích dung lượng dùng chung menu chọn thư mục. Tệp trùng lặp và duyệt ảnh bỏ qua file chỉ có trên đám mây, thư mục ẩn và dữ liệu ứng dụng trong ~/Library; nút Dừng giờ dừng hẳn việc quét tệp trùng.
- Tệp lớn, Ghi chú & ảnh chụp màn hình và Sắp xếp ảnh theo tháng dùng được với thư mục bất kỳ bạn chọn, kể cả ổ ngoài. Thư mục hệ thống, ứng dụng và gói thư viện bị từ chối; file chỉ lưu trên đám mây được bỏ qua, không tải về. Nếu macOS không đọc được chữ trong ảnh, app sẽ báo thay vì coi như ảnh không có chữ.
- Sắp xếp ảnh theo tháng: chuyển ảnh và video vào thư mục YYYYMM theo ngày chụp (không có thì ngày tạo), có xem trước, không ghi đè và hoàn tác được lần gần nhất.
- Ghi chú & ảnh chụp màn hình: tìm ảnh chụp màn hình, ảnh chụp chữ, bản sao y hệt và ảnh hỏng; tìm theo chữ nhận được. Đọc được tiếng Nhật, tiếng Việt có dấu, tiếng Trung và tiếng Anh, tìm kiếm không cần gõ dấu. Chữ được đọc ngay trên máy, khoảng 4 ảnh mỗi giây.
- Tệp lớn: tìm tệp lớn lâu chưa dùng.
- Pin: đánh giá dễ hiểu từ sức khỏe macOS, số chu kỳ sạc và lịch sử sạc.
- Tệp bị loại bởi các công cụ này được chuyển vào Thùng rác và khôi phục được.

Tải DMG universal và SHA-256 cùng phiên bản. Yêu cầu macOS 13+. **Ký ad-hoc, chưa notarized**: nếu lần mở đầu bị chặn, dùng **System Settings → Privacy & Security → Open Anyway**. Không tắt Gatekeeper. Thoát các bản app cũ trước khi cài Macinity.app; chỉ giữ bản muốn sử dụng. Bundle ID và thư mục dữ liệu Macinity vẫn tương thích.

Hiệu năng GUI hiện tại, VoiceOver đầy đủ, Intel/macOS 13 thật, Ethernet hoạt động, thao tác package/dịch vụ/tháo ổ thật và khôi phục cửa sổ qua Accessibility chưa được kiểm chứng đầy đủ. Sensor phụ thuộc máy. Không có điều khiển quạt, hard CPU cap, firewall, lấy mật khẩu hoặc sửa hệ thống đặc quyền. Xem [release readiness](../production/RELEASE-READINESS.md) và [giới hạn tiện ích](../product/SUPER-APP-EXPANSION.md).

## 日本語

Macinity 3.6.4は監視と各ツールをMac管理用のnative workspaceに統合します。[thangldw](https://thangldw.github.io/) & Codexが開発しました。

- 3.6.4の新機能：アップデートのインストール中にアプリが固まる問題を修正しました。3.6.3では「ダウンロードしてインストール」を押すと再起動せずに固まります。**3.6.3をお使いの場合は、DMGから手動でインストールしてください。** Macinityを終了できない場合はアップデートを中止し、何も変更しません。
- 3.6.3以降：Macinityが自分自身をアップデートできるようになりました。設定の「アップデートを確認」に「ダウンロードしてインストール」ボタンが加わり、universal DMGを取得してリリースのチェックサムと照合し、このコピーを置き換えて再起動し、古いバージョンをゴミ箱へ移動します。チェックサムや署名が一致しない場合は何もインストールしません。
- 3.6.2以降：スクロール中にページの文字がタイトルとタブに透けて重なる問題（3.6.1の不具合）を修正しました。3.6.1からは、英語・日本語・中国語で、ストレージ、変更の追跡、レポート、通知にベトナム語が混ざらなくなりました。非アクティブなウィンドウのタブの後ろに出ていた白い帯も解消しました。ウィンドウを閉じて終了した後の起動で、サイドバーボタンのない簡易ウィンドウが開く問題も修正しました。
- 健康チェック：「Macの健康」を開くと、Macが大丈夫かどうかを1ページで示し、ディスク容量、保護、速度、温度、バッテリーごとに一文の答えと次の操作を表示します。読み取れない項目は「不明」とし、正常とは扱いません。セキュリティ、Wi-Fiのアドバイス、動作が遅い時間の履歴をすべて翻訳しました。
- macOS 26以降でLiquid Glassに対応。サイドバー、ページタブ、検索欄、主要ボタンがシステムのガラス素材になります。カードは読みやすさのため不透明のままです。それより古いmacOSでは従来の外観を維持します。
- 親しみやすいデザイン：サイドバーは6つのエリアになり、ホームはMacの状態を平易な言葉で伝えてよく使う操作を表示し、ストレージはワンボタンの掃除画面で開きます。
- 重複ファイル、写真の確認、容量分析で同じフォルダメニューを使えます。重複ファイルと写真の確認は、クラウドのみのファイル、隠しフォルダ、~/Library内のアプリデータをスキップし、「停止」で重複スキャンが確実に止まります。
- 「大きなファイル」「メモとスクリーンショット」「写真を月別に整理」で、外付けディスクを含む任意のフォルダを選べます。システム、アプリ、ライブラリパッケージのフォルダは選択できず、クラウドにのみ保存されたファイルはダウンロードせずスキップします。macOSが画像の文字を読み取れなかった場合は、文字なしと扱わずに通知します。
- 写真を月別に整理：写真と動画を撮影日（なければ作成日）でYYYYMMフォルダへ移動します。プレビュー付きで上書きせず、直前の振り分けを取り消せます。
- メモとスクリーンショット：スクリーンショット、文字の写真、同一コピー、破損画像を探し、認識した文字で検索できます。日本語、ベトナム語（声調記号付き）、中国語、英語を読み取り、検索では声調記号を無視します。読み取りはこのMac上で行い、1秒あたり約4枚です。
- 大きなファイル：長く使っていない大きなファイルを探します。
- バッテリー：macOSのヘルス情報、充電サイクル数、充電履歴に基づく平易な判定。
- これらのツールで取り除いたファイルはゴミ箱へ移動され、復元できます。

Universal DMGと対応するSHA-256を取得してください。macOS 13以降が必要です。**Ad-hoc署名、未notarized**です。初回起動が拒否された場合は **System Settings → Privacy & Security → Open Anyway** を使用し、Gatekeeperは無効にしないでください。旧バージョンを終了してからMacinity.appをインストールしてください。bundle IDとMacinityの保存先は維持します。

現行GUI性能、完全なVoiceOver、Intel/macOS 13実機、Ethernet、実際のpackage/service/取り出し操作、Accessibilityによる配置復元は十分に検証されていません。センサーは機種依存です。ファン制御、hard CPU cap、firewall、パスワード取得、特権修復は提供しません。[公開条件](../production/RELEASE-READINESS.md)と[ツールの制限](../product/SUPER-APP-EXPANSION.md)をご確認ください。
