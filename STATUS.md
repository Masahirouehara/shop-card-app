# 進捗メモ（次回の再開用）

最終更新：2026年12月1日

## いまの状態（ひとことで）

- 個人用アプリ（Flutter）の **Android テスト版が Codemagic でビルドでき、実機で起動できた**
- 次は **iOS 版**。Apple Developer Program に登録してから進める
- お店用は Web 版（`web/`）。**まだ一般公開しておらず、本物の Firebase での通し確認も未実施**

## 決まっている方針

- 個人用はアプリ（iOS / Android）、お店用は当面 Web
- 漏洩すると困る情報は持たない。お客さまは匿名ログインで、保存するのは「どのカードをいつ保存したか・お気に入り・フォルダ」だけ。シークレット機能はなし
- 基本機能は無料。お店が「おすすめ情報」を配信するときに1回ごとに課金（試作では ¥300 の仮表示のみ、実際の決済は未実装）
- カードには任意で写真を入れられる（テンプレートでは右側の帯に表示。写真なしでも作れる）
- 画像は圧縮して Firestore に直接保存し、無料の Spark プランのまま運用する（Storage は Blaze プランが必要なため当面使わない）
- Mac はないので、iOS もクラウド（Codemagic）でビルドする

## 主要な情報

| 項目 | 値 |
| --- | --- |
| GitHub | https://github.com/Masahirouehara/shop-card-app （`main` ブランチ） |
| Firebase プロジェクト | `shop-card-app-123fc`（Auth：匿名・メール/パスワードを有効化済み、Firestore 作成済み） |
| パッケージ名 / バンドルID | `com.masahirouehara.shopcard`（Firebase に Android・iOS とも登録済み） |
| ビルド | Codemagic（GitHub でサインアップ済み、無料プラン＝ macOS M2 で月500分） |
| 最初の試作品（ブラウザで動くデモ） | https://claude.ai/artifact/BHSb8qJXttKWAPzvpEobQ5 |

## リポジトリの中身

| パス | 内容 |
| --- | --- |
| `mobile/` | 個人用アプリ（Flutter）。`android/` `ios/` は入れておらず、Codemagic で毎回 `flutter create` して作る |
| `mobile/lib/firebase_options.dart` | Firebase の接続設定（Android・iOS の値は入力済み） |
| `web/index.html` | Firebase 版の Web アプリ（お店用＋個人用）。QR は `…/web/?card=カードID` 形式 |
| `web/privacy.html` | プライバシーポリシーの下書き（**連絡先が未記入**） |
| `firestore.rules` | Firestore のセキュリティルール |
| `codemagic.yaml` | ビルド設定。`android-test`（APK）と `ios-testflight`（TestFlight 提出） |
| `prototype/index.html` | 最初の試作品（データはブラウザ内だけ） |

## Codemagic でつまずいた点（解決済み）

- Linux のマシンは無料プランで使えない → `mac_mini_m2` に変更
- lint で `List.removeLast()` の NoSuchMethodError → Java を 21 に変更
- 「Quick launch（App Preview）」はチーム向け有料機能なので使えない

## 次にやること

### A. iOS（いま進めるもの）

1. Apple Developer Program に登録（年会費 99 ドル、承認まで数日かかることがある）
2. App Store Connect で新規アプリを作成（バンドルID `com.masahirouehara.shopcard`、アプリ名「ショップカード」など）
3. App Store Connect の「ユーザとアクセス」→「統合」→「App Store Connect API」で API キーを作成（役割：App Manager 以上）。Issuer ID・Key ID・`.p8` ファイルを控える
4. Codemagic に API キーを登録する。連携の名前は **`App Store Connect`**（`codemagic.yaml` の名前と合わせる）
5. Codemagic の「Code signing identities」で、iOS の配布用証明書を作成（API キーを使って Codemagic 上で生成できる）
6. ワークフロー「iOS（TestFlight）」を実行 → 成功すれば TestFlight に届き、iPhone で試せる
   - iOS ビルドはまだ一度も実行していないので、初回はエラーが出る前提で、ログを Claude に渡して直す

### B. まだ終わっていない準備

- [ ] Firebase の「Firestore → ルール」に `firestore.rules` の中身を貼って「公開」（**未実施**）
- [ ] お店用 Web 版の公開方法を決める
  - 案1：リポジトリを Public にして GitHub Pages を有効化（Settings → Pages → `main` / `(root)`）→ https://masahirouehara.github.io/shop-card-app/web/
  - 案2：Private のまま Firebase Hosting で公開（パソコンに Node.js と Firebase CLI が必要）
  - 公開したら Firebase の「Authentication → 設定 → 承認済みドメイン」に公開先のドメインを追加
- [ ] 通しテスト：Web のお店用でカード作成 → 表示された QR を Android アプリで読み取り → 保存・フォルダ・おすすめ表示を確認
- [ ] `web/privacy.html` に連絡先を記入

### C. ストア公開までに必要なこと（あとで）

- Google Play デベロッパー登録（25 ドル、1回のみ）。個人アカウントは公開前にクローズドテストが求められることがある
- Google Play 向けの AAB ビルドと、署名用キーの作成（`codemagic.yaml` にワークフローを追加）
- ストア掲載用の情報（説明文・スクリーンショット・アイコン）
- アプリのアイコン（今は Flutter の初期アイコン）
- おすすめ情報の **プッシュ通知**（Cloud Functions が必要なので Firebase を Blaze プランにする）
- おすすめ情報の配信料金の **実際の決済**（お店用 Web 側で受け付ける想定）
- 店頭で使う QR を、スマホの標準カメラで読み取ったときにアプリが直接開くようにする（ユニバーサルリンク／App Links）

## 再開するときは

Claude に「shop-card-app の続きをやりたい。STATUS.md を読んで」と伝え、どこまで進んだか（Apple の登録状況、ルールの反映、Web の公開など）を一言添えれば、すぐ続きから始められます。
