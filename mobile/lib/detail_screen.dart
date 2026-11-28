import 'package:flutter/material.dart';

import 'card_view.dart';
import 'store.dart';
import 'wallet_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.cardId});
  final String cardId;
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final store = Store.instance;
  late Future<List<Offer>> _offers;

  @override
  void initState() {
    super.initState();
    _offers = store.offers(widget.cardId).catchError((_) => <Offer>[]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final w = store.wallet[widget.cardId];
        final c = store.cards[widget.cardId];
        if (w == null || c == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        final folderNames = store.folders.where((f) => w.folders.contains(f.id)).map((f) => f.name).toList();
        final rows = <(String, String)>[
          ('業種', c.str('category')),
          ('エリア', c.area),
          ('住所', c.str('address')),
          ('電話', c.str('tel')),
          ('営業時間', c.str('hours')),
          ('Web・SNS', c.str('web')),
        ].where((r) => r.$2.isNotEmpty).toList();
        return Scaffold(
          appBar: AppBar(title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              CardView(c),
              const SizedBox(height: 20),
              if (!c.gone)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _fav(!w.fav),
                      icon: Icon(w.fav ? Icons.star : Icons.star_border, color: w.fav ? const Color(0xFFE0A100) : null),
                      label: Text(w.fav ? 'お気に入り済み' : 'お気に入り'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _folders(w),
                      icon: const Icon(Icons.folder_outlined),
                      label: Text(folderNames.isEmpty ? 'フォルダ' : 'フォルダ（${folderNames.length}）'),
                    ),
                  ),
                ]),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
                onPressed: _remove,
                child: const Text('カードを削除'),
              ),
              FutureBuilder<List<Offer>>(
                future: _offers,
                builder: (context, snap) {
                  final list = snap.data ?? const <Offer>[];
                  if (list.isEmpty) return const SizedBox.shrink();
                  return _section('お店からのおすすめ', Column(children: [for (final o in list) _offer(o)]));
                },
              ),
              if (rows.isNotEmpty) _section('お店の情報', _table(rows)),
              _section(
                'このカードについて',
                _table([
                  ('取得日時', '${fmtDate(w.at)} ${w.at.hour}:${w.at.minute.toString().padLeft(2, '0')}'),
                  ('場所', c.area.isEmpty ? '未設定' : c.area),
                  if (folderNames.isNotEmpty) ('フォルダ', folderNames.join('、')),
                ]),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('お店がカードを更新すると、ここにも自動で反映されます。', style: TextStyle(fontSize: 13, color: Color(0xFF7A766D))),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF4A463F))),
          const SizedBox(height: 10),
          child,
        ]),
      );

  Widget _table(List<(String, String)> rows) => Container(
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE6E2D9)), borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF0ECE4)))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 80, child: Text(rows[i].$1, style: const TextStyle(fontSize: 13, color: Color(0xFF8A867D)))),
                Expanded(child: SelectableText(rows[i].$2)),
              ]),
            ),
        ]),
      );

  Widget _offer(Offer o) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFFFAF0), border: Border.all(color: const Color(0xFFF1E0BD)), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          if (o.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(o.body, style: const TextStyle(fontSize: 13, height: 1.6))),
          const SizedBox(height: 6),
          Text(
            o.until.isEmpty ? '期限なし' : '${isExpired(o.until) ? '掲載終了' : '掲載期限'}：${o.until.replaceAll('-', '/')}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF8A7A5A)),
          ),
        ]),
      );

  Future<void> _fav(bool v) async {
    try {
      await store.setFav(widget.cardId, v);
      if (mounted) toast(context, v ? 'お気に入りに追加しました' : 'お気に入りから外しました');
    } catch (_) {
      if (mounted) toast(context, '保存できませんでした');
    }
  }

  Future<void> _remove() async {
    final ok = await confirm(context, 'カードを削除しますか？', 'もう一度お店のQRコードを読み取れば、また保存できます。');
    if (!ok) return;
    try {
      await store.removeFromWallet(widget.cardId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) toast(context, '削除できませんでした');
    }
  }

  Future<void> _folders(WalletEntry w) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _FolderSheet(cardId: widget.cardId),
    );
  }
}

class _FolderSheet extends StatefulWidget {
  const _FolderSheet({required this.cardId});
  final String cardId;
  @override
  State<_FolderSheet> createState() => _FolderSheetState();
}

class _FolderSheetState extends State<_FolderSheet> {
  final store = Store.instance;
  final ctl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final w = store.wallet[widget.cardId];
        if (w == null) return const SizedBox(height: 120);
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('フォルダに追加', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (store.folders.isEmpty) const Text('まだフォルダがありません。', style: TextStyle(color: Color(0xFF7A766D))),
            for (final f in store.folders)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: w.folders.contains(f.id),
                title: Text(f.name),
                onChanged: (v) {
                  final nx = v == true ? [...w.folders, f.id] : w.folders.where((x) => x != f.id).toList();
                  store.setFolders(widget.cardId, nx).catchError((_) => toast(context, '保存できませんでした'));
                },
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: ctl, maxLength: 20, decoration: const InputDecoration(hintText: '新しいフォルダ名', counterText: ''))),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () async {
                  final n = ctl.text.trim();
                  if (n.isEmpty) return;
                  try {
                    final id = await store.createFolder(n);
                    await store.setFolders(widget.cardId, [...w.folders, id]);
                    ctl.clear();
                  } catch (_) {
                    if (context.mounted) toast(context, '作成できませんでした');
                  }
                },
                child: const Text('作成'),
              ),
            ]),
            const SizedBox(height: 16),
            FilledButton(style: accentButton, onPressed: () => Navigator.pop(context), child: const Text('完了')),
          ]),
        );
      },
    );
  }
}
