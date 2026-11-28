import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';
import 'wallet_screen.dart';

/// プライバシーポリシーのURL（公開したら差し替える）
const kPrivacyUrl = 'https://masahirouehara.github.io/shop-card-app/web/privacy.html';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Text(
            'このアプリは、氏名・メールアドレス・電話番号などの個人情報をお預かりしません。'
            'サーバーに保存するのは、どのカードをいつ保存したか・お気に入り・フォルダ分けだけです。',
            style: TextStyle(fontSize: 13, height: 1.7, color: Color(0xFF5A564E)),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('プライバシーポリシー'),
          trailing: const Icon(Icons.open_in_new, size: 18),
          onTap: () => launchUrl(Uri.parse(kPrivacyUrl), mode: LaunchMode.externalApplication),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.delete_outline, color: Color(0xFFB3261E)),
          title: const Text('すべてのデータを削除', style: TextStyle(color: Color(0xFFB3261E))),
          subtitle: const Text('保存したカード・フォルダを削除し、最初の状態に戻します'),
          enabled: !busy,
          onTap: _deleteAll,
        ),
      ]),
    );
  }

  Future<void> _deleteAll() async {
    final ok = await confirm(context, 'すべてのデータを削除しますか？', '保存したカードとフォルダがすべて削除されます。元に戻すことはできません。');
    if (!ok) return;
    setState(() => busy = true);
    try {
      await Store.instance.deleteAllData();
      if (!mounted) return;
      toast(context, 'データを削除しました');
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, '削除できませんでした。もう一度お試しください');
    }
  }
}
