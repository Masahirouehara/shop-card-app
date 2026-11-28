# shop-card-app

お店のショップカード（名刺のようなカード）をデジタル化するアプリです。

- **お店用アプリ**：テンプレートで簡単に、または自由なデザインでお店のカードを作り、QRコードを発行します。有料オプションで、カードを保存したお客さまに「おすすめ情報」を配信できます。
- **個人用アプリ**：店頭のQRコードを読み取ると、カードが自分のフォルダに保存されます。フォルダは「すべて・お気に入り・取得日別・場所別・自分で作るフォルダ」です。

## 試作品（prototype）

`prototype/index.html` は、お店用と個人用の両方の画面を1つにまとめた、ブラウザで動く試作品です。ファイルをブラウザで開けば、そのまま試せます。

試作版の制限：

- データは開いているブラウザの中（localStorage）だけに保存されます。クラウドとはまだつながっていません。
- 「場所別」は、お店が入力したエリアで分けています。
- おすすめ情報の配信料金（1回 ¥300）は仮の金額で、実際の請求は発生しません。

## Firebase版（web）

`web/index.html` は、データを Firebase（Authentication・Firestore）に保存する版です。お店のスマホで作ったカードを、別のスマホで読み取って保存できます。

- お店：メールアドレスとパスワードでログインして、カードの作成・編集・おすすめ情報の配信を行う
- お客さま：ログイン操作なし（匿名ログイン）で、QRを読み取ってカードを保存する
- QRコードの中身は `https://…/web/?card=カードID` 形式のURL。スマホの標準カメラで読み取っても、アプリが開いてカードが保存される
- 画像（ロゴ・背景など）は小さく圧縮して Firestore に直接保存（無料の Spark プランのまま使える）

### データ構造

```
cards/{cardId}                     お店のカード（ownerUid・デザイン・店舗情報・latestOffer）
cards/{cardId}/offers/{offerId}    おすすめ情報
users/{uid}/wallet/{cardId}        保存日時・お気に入り・所属フォルダ
users/{uid}/folders/{folderId}     フォルダ名
```

### 公開手順

1. **セキュリティルールを反映する**：Firebaseコンソール →「Firestore」→「ルール」タブに、`firestore.rules` の中身を貼り付けて「公開」
2. **GitHub Pages を有効にする**：このリポジトリの「Settings」→「Pages」→ Source を「Deploy from a branch」、Branch を `main` / `(root)` にして「Save」
3. 数分後に https://masahirouehara.github.io/shop-card-app/web/ で開ける
4. **承認済みドメインを追加する**：Firebaseコンソール →「Authentication」→「設定」→「承認済みドメイン」に `masahirouehara.github.io` を追加

## 個人用アプリ（Flutter・`mobile/`）

App Store / Google Play に出すための個人用アプリです。お店用は当面 Web 版（`web/`）を使います。

- QRコードをアプリ内のカメラで読み取り、カードを保存（Web版のQR形式にそのまま対応）
- フォルダ：すべて・お気に入り・取得日別・場所別・自分で作るフォルダ
- お店からのおすすめ情報の表示
- 「設定」から、すべてのデータとアカウントを削除できる（ストアの審査要件）
- 個人情報は預からない（匿名ログイン）
- パッケージ名／バンドルID：`com.masahirouehara.shopcard`

`android/` と `ios/` のフォルダはリポジトリに入れず、ビルドのたびに Codemagic 上で `flutter create` して作ります（`codemagic.yaml` を参照）。

### ビルドまでの準備

1. Firebase コンソールで Android アプリ（パッケージ名 `com.masahirouehara.shopcard`）と iOS アプリ（バンドルID `com.masahirouehara.shopcard`）を登録し、`google-services.json` と `GoogleService-Info.plist` の値を `mobile/lib/firebase_options.dart` に入れる
2. [Codemagic](https://codemagic.io) に GitHub アカウントでサインアップし、このリポジトリを追加する
3. ワークフロー「Android テスト版（APK）」を実行すると、Android スマホに入れて試せる APK ができる
4. iOS は Apple Developer Program 登録後、Codemagic に App Store Connect の API キーを登録してから「iOS（TestFlight）」を実行する

プライバシーポリシー：`web/privacy.html`（公開前に連絡先を記入する）

## 方針

- 漏洩すると困る情報（暗証番号など）は扱わないサービスにする。利用者側で保存するのは、どのカードをいつ保存したか・お気に入り・フォルダ分けだけ。

## 今後の予定

- Flutter で iOS／Android のアプリにする
- Firebase（認証・データベース・画像保存）につなぐ
- QR コードにはカードIDだけを入れ、カードの中身はクラウドに置く（お店がカードを更新すると、お客さまの手元にも反映される）
