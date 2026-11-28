import 'package:flutter/material.dart';

import 'card_view.dart';
import 'detail_screen.dart';
import 'main.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';
import 'store.dart';

String fmtDate(DateTime d) => '${d.year}年${d.month}月${d.day}日';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final store = Store.instance;
  String folder = 'all'; // all / fav / date / place / f:<id>

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('マイカード', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '設定',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen())),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('QRを読み取る'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.error != null) return _center(store.error!);
          if (!store.ready) return const Center(child: CircularProgressIndicator());
          if (folder.startsWith('f:') && !store.folders.any((f) => 'f:${f.id}' == folder)) folder = 'all';
          return Column(children: [
            _chips(),
            Expanded(child: _body()),
          ]);
        },
      ),
    );
  }

  Widget _center(String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF7A766D), height: 1.8)),
        ),
      );

  Widget _chips() {
    final items = <MapEntry<String, String>>[
      const MapEntry('all', 'すべて'),
      const MapEntry('fav', '★ お気に入り'),
      const MapEntry('date', '取得日別'),
      const MapEntry('place', '場所別'),
      ...store.folders.map((f) => MapEntry('f:${f.id}', f.name)),
    ];
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          for (final e in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: folder == e.key,
                showCheckmark: false,
                onSelected: (_) => setState(() => folder = e.key),
              ),
            ),
          ActionChip(avatar: const Icon(Icons.add, size: 18), label: const Text('フォルダ'), onPressed: _newFolder),
        ],
      ),
    );
  }

  Future<void> _newFolder() async {
    final name = await askText(context, '新しいフォルダ', '例：仕事用、行きたいお店');
    if (name == null || name.isEmpty) return;
    try {
      final id = await store.createFolder(name);
      setState(() => folder = 'f:$id');
    } catch (_) {
      if (mounted) toast(context, '作成できませんでした');
    }
  }

  Widget _body() {
    final all = store.entries();
    if (folder == 'date' || folder == 'place') {
      if (all.isEmpty) return _center('まだカードがありません。\nお店のQRコードを読み取ってみましょう。');
      final groups = <String, List<WalletEntry>>{};
      for (final w in all) {
        final k = folder == 'date' ? fmtDate(w.at) : (store.cards[w.cardId]!.area.isEmpty ? 'エリア未設定' : store.cards[w.cardId]!.area);
        groups.putIfAbsent(k, () => []).add(w);
      }
      final keys = groups.keys.toList();
      if (folder == 'place') keys.sort();
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          for (final k in keys) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 10),
              child: Text('${folder == 'place' ? '📍 ' : ''}$k  ${groups[k]!.length}枚',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5A564E))),
            ),
            for (final w in groups[k]!) _item(w),
          ],
        ],
      );
    }
    var list = all;
    String empty = 'まだカードがありません。\nお店のQRコードを読み取ってみましょう。';
    if (folder == 'fav') {
      list = all.where((w) => w.fav).toList();
      empty = 'お気に入りはまだありません。\nカードを開いて「お気に入り」を押すとここに入ります。';
    } else if (folder.startsWith('f:')) {
      final id = folder.substring(2);
      list = all.where((w) => w.folders.contains(id)).toList();
      empty = 'このフォルダは空です。\nカードを開いて「フォルダ」から追加できます。';
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        if (folder.startsWith('f:'))
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => _deleteFolder(folder.substring(2)), child: const Text('このフォルダを削除')),
          ),
        if (list.isEmpty) SizedBox(height: 300, child: _center(empty)),
        for (final w in list) _item(w),
      ],
    );
  }

  Future<void> _deleteFolder(String id) async {
    final ok = await confirm(context, 'このフォルダを削除しますか？', '中のカードは削除されません。');
    if (!ok) return;
    try {
      await store.deleteFolder(id);
      setState(() => folder = 'all');
    } catch (_) {
      if (mounted) toast(context, '削除できませんでした');
    }
  }

  Widget _item(WalletEntry w) {
    final c = store.cards[w.cardId]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(cardId: w.cardId))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardView(c),
          const SizedBox(height: 8),
          Row(children: [
            if (w.fav) const Padding(padding: EdgeInsets.only(right: 4), child: Text('★', style: TextStyle(color: Color(0xFFE0A100)))),
            Expanded(child: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (c.hasActiveOffer)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(99)),
                child: const Text('おすすめあり', style: TextStyle(fontSize: 11, color: Color(0xFF8A5A00), fontWeight: FontWeight.w700)),
              ),
            Text(fmtDate(w.at), style: const TextStyle(fontSize: 12, color: Color(0xFF8A867D))),
          ]),
        ]),
      ),
    );
  }
}

/* ---- 共通の小さな部品 ---- */

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = '削除する'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('やめる')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB3261E)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}

Future<String?> askText(BuildContext context, String title, String hint) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(controller: ctl, autofocus: true, maxLength: 20, decoration: InputDecoration(hintText: hint)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('やめる')),
        FilledButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: const Text('作成')),
      ],
    ),
  );
}

ButtonStyle get accentButton => FilledButton.styleFrom(backgroundColor: kAccent, minimumSize: const Size.fromHeight(48));
