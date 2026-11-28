// Firebase の接続設定。
// Android / iOS の値は、google-services.json と GoogleService-Info.plist から取ったもの。
// これらはアプリに埋め込む前提の公開情報で、データはセキュリティルールで守る。

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static const String projectId = 'shop-card-app-123fc';

  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('このアプリは iOS と Android のみ対応しています');
    }
  }

  // google-services.json（パッケージ名 com.masahirouehara.shopcard）の値
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBaCX_1T6gaXjd9-hip-s5pFxZjZDo3qMI',
    appId: '1:233835195759:android:3d983b1f1edca338d6cc9a',
    messagingSenderId: '233835195759',
    projectId: projectId,
    storageBucket: 'shop-card-app-123fc.firebasestorage.app',
  );

  // GoogleService-Info.plist（バンドルID com.masahirouehara.shopcard）の値
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDurKSjYOM-_MbIg6oO33fEjq9dk6II-5c',
    appId: '1:233835195759:ios:1113ccdf4a217dd4d6cc9a',
    messagingSenderId: '233835195759',
    projectId: projectId,
    storageBucket: 'shop-card-app-123fc.firebasestorage.app',
    iosBundleId: 'com.masahirouehara.shopcard',
  );
}
