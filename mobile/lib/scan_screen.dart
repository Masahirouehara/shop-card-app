import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'card_view.dart';
import 'detail_screen.dart';
import 'store.dart';
import 'wallet_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  final store = Store.instance;
  bool busy = false;
  String? message;
  String? lastRaw;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (busy) return;
    final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null || raw == lastRaw) return;
    lastRaw = raw;
    final id = parseCardId(raw);
    if (id == null) {
      setState(() => message = 'ショップカードのQRコードではないようです');
      return;
    }
    setState(() {
      busy = true;
      message = '読み込み中…';
    });
    try {
      if (store.wallet.containsKey(id)) {
        _open(id, already: true);
        return;
      }
      final card = await store.fetchCard(id);
      if (card == null) {
        setState(() {
          busy = false;
          message = 'このカードは見つかりませんでした';
        });
        return;
      }
      await store.addToWallet(id);
      if (!mounted) return;
      await controller.stop();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('カードを保存しました'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            CardView(card),
            const SizedBox(height: 12),
            Text('「取得日別」「場所別（${card.area.isEmpty ? 'エリア未設定' : card.area}）」に自動で整理されます。',
                style: const TextStyle(fontSize: 13, color: Color(0xFF7A766D))),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                store.setFav(id, true);
                Navigator.pop(c);
              },
              child: const Text('☆ お気に入りに追加'),
            ),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
          ],
        ),
      );
      _open(id);
    } catch (e) {
      setState(() {
        busy = false;
        message = '通信に失敗しました。もう一度お試しください';
        lastRaw = null;
      });
    }
  }

  void _open(String id, {bool already = false}) {
    if (!mounted) return;
    if (already) toast(context, 'このカードはすでに保存されています');
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DetailScreen(cardId: id)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('QRコードを読み取る'),
        actions: [
          IconButton(icon: const Icon(Icons.flash_on), tooltip: 'ライト', onPressed: () => controller.toggleTorch()),
        ],
      ),
      body: Stack(children: [
        MobileScanner(
          controller: controller,
          onDetect: _onDetect,
        ),
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(border: Border.all(color: Colors.white70, width: 3), borderRadius: BorderRadius.circular(18)),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 48,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
            child: Text(
              message ?? 'お店のQRコードを枠の中に写してください',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
      ]),
    );
  }
}
