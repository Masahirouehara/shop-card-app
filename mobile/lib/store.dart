import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// お店のカード（Web版のお店用アプリが Firestore の cards/{id} に保存したもの）
class ShopCard {
  ShopCard(this.id, this.data, {this.gone = false});
  final String id;
  final Map<String, dynamic> data;

  /// お店がカードを削除した
  final bool gone;

  String str(String k) => (data[k] ?? '').toString();
  String get name => str('name');
  String get area => str('area');
  Map<String, dynamic>? get latestOffer => data['latestOffer'] is Map ? Map<String, dynamic>.from(data['latestOffer']) : null;

  bool get hasActiveOffer {
    final o = latestOffer;
    if (o == null) return false;
    return !isExpired((o['until'] ?? '').toString());
  }
}

class WalletEntry {
  WalletEntry(this.cardId, Map<String, dynamic> d)
      : at = DateTime.fromMillisecondsSinceEpoch((d['at'] as num?)?.toInt() ?? 0),
        fav = d['fav'] == true,
        folders = List<String>.from((d['folders'] as List?) ?? const []);
  final String cardId;
  final DateTime at;
  final bool fav;
  final List<String> folders;
}

class Folder {
  Folder(this.id, Map<String, dynamic> d)
      : name = (d['name'] ?? '').toString(),
        at = (d['at'] as num?)?.toInt() ?? 0;
  final String id;
  final String name;
  final int at;
}

class Offer {
  Offer(this.id, Map<String, dynamic> d)
      : title = (d['title'] ?? '').toString(),
        body = (d['body'] ?? '').toString(),
        until = (d['until'] ?? '').toString(),
        at = (d['at'] as num?)?.toInt() ?? 0;
  final String id, title, body, until;
  final int at;
}

bool isExpired(String until) {
  if (until.isEmpty) return false;
  final d = DateTime.tryParse('${until}T23:59:59');
  return d != null && d.isBefore(DateTime.now());
}

/// QRコードの中身からカードIDを取り出す。
/// 形式：https://…/web/?card=ID または shopcard:ID
String? parseCardId(String raw) {
  final idRe = RegExp(r'^[a-z0-9]{6,30}$', caseSensitive: false);
  final uri = Uri.tryParse(raw.trim());
  final q = uri?.queryParameters['card'];
  if (q != null && idRe.hasMatch(q)) return q;
  final m = RegExp(r'^shopcard:([a-z0-9]{6,30})$', caseSensitive: false).firstMatch(raw.trim());
  return m?.group(1);
}

String newId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final r = Random.secure();
  return List.generate(10, (_) => chars[r.nextInt(chars.length)]).join();
}

/// 利用者のデータ（保存カード・フォルダ）と、保存しているカードの中身を購読して持つ。
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  final _db = FirebaseFirestore.instance;
  String? uid;
  bool ready = false;
  String? error;

  final Map<String, WalletEntry> wallet = {};
  final Map<String, ShopCard> cards = {};
  List<Folder> folders = [];

  final List<StreamSubscription> _subs = [];
  final Map<String, StreamSubscription> _cardSubs = {};

  CollectionReference<Map<String, dynamic>> get _walletRef => _db.collection('users').doc(uid).collection('wallet');
  CollectionReference<Map<String, dynamic>> get _folderRef => _db.collection('users').doc(uid).collection('folders');

  Future<void> start() async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) await auth.signInAnonymously();
      uid = auth.currentUser!.uid;
      _subs.add(_walletRef.snapshots().listen((s) {
        wallet
          ..clear()
          ..addEntries(s.docs.map((d) => MapEntry(d.id, WalletEntry(d.id, d.data()))));
        _syncCards();
        ready = true;
        notifyListeners();
      }, onError: _onError));
      _subs.add(_folderRef.snapshots().listen((s) {
        folders = s.docs.map((d) => Folder(d.id, d.data())).toList()..sort((a, b) => a.at.compareTo(b.at));
        notifyListeners();
      }, onError: _onError));
    } catch (e) {
      _onError(e);
    }
  }

  void _onError(Object e) {
    debugPrint('Store error: $e');
    error = '接続できませんでした。電波の良い所でアプリを開き直してください。';
    ready = true;
    notifyListeners();
  }

  void _syncCards() {
    for (final id in wallet.keys) {
      if (_cardSubs.containsKey(id)) continue;
      _cardSubs[id] = _db.collection('cards').doc(id).snapshots().listen((d) {
        cards[id] = d.exists ? ShopCard(id, d.data()!) : ShopCard(id, const {}, gone: true);
        notifyListeners();
      }, onError: (_) {
        cards[id] = ShopCard(id, const {}, gone: true);
        notifyListeners();
      });
    }
    for (final id in _cardSubs.keys.toList()) {
      if (!wallet.containsKey(id)) {
        _cardSubs.remove(id)?.cancel();
        cards.remove(id);
      }
    }
  }

  /// 保存済みで、中身を読み込めたカード（新しい順）
  List<WalletEntry> entries() {
    final l = wallet.values.where((w) => cards.containsKey(w.cardId)).toList();
    l.sort((a, b) => b.at.compareTo(a.at));
    return l;
  }

  Future<ShopCard?> fetchCard(String id) async {
    final d = await _db.collection('cards').doc(id).get();
    if (!d.exists) return null;
    final c = ShopCard(id, d.data()!);
    cards[id] = c;
    return c;
  }

  Future<void> addToWallet(String id) async {
    await _walletRef.doc(id).set({'at': DateTime.now().millisecondsSinceEpoch, 'fav': false, 'folders': <String>[]});
  }

  Future<void> setFav(String id, bool v) => _walletRef.doc(id).set({'fav': v}, SetOptions(merge: true));

  Future<void> setFolders(String id, List<String> f) => _walletRef.doc(id).set({'folders': f}, SetOptions(merge: true));

  Future<void> removeFromWallet(String id) => _walletRef.doc(id).delete();

  Future<String> createFolder(String name) async {
    final id = newId();
    await _folderRef.doc(id).set({'name': name, 'at': DateTime.now().millisecondsSinceEpoch});
    return id;
  }

  Future<void> deleteFolder(String id) async {
    await _folderRef.doc(id).delete();
    for (final w in wallet.values) {
      if (w.folders.contains(id)) await setFolders(w.cardId, w.folders.where((x) => x != id).toList());
    }
  }

  Future<List<Offer>> offers(String cardId) async {
    final s = await _db.collection('cards').doc(cardId).collection('offers').get();
    final l = s.docs.map((d) => Offer(d.id, d.data())).toList()..sort((a, b) => b.at.compareTo(a.at));
    return l;
  }

  /// この端末の利用者データをすべて削除し、匿名アカウントも削除する。
  Future<void> deleteAllData() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    for (final s in _cardSubs.values) {
      await s.cancel();
    }
    _cardSubs.clear();
    final w = await _walletRef.get();
    for (final d in w.docs) {
      await d.reference.delete();
    }
    final f = await _folderRef.get();
    for (final d in f.docs) {
      await d.reference.delete();
    }
    await FirebaseAuth.instance.currentUser?.delete();
    wallet.clear();
    cards.clear();
    folders = [];
    uid = null;
    ready = false;
    notifyListeners();
    await start();
  }
}
