import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'store.dart';

/// カードの基準サイズ（Web版と同じ 340×206 で描き、表示幅に合わせて拡大縮小する）
const double kCardW = 340, kCardH = 206;

Color parseColor(String? hex, [Color fallback = const Color(0xFF333333)]) {
  if (hex == null) return fallback;
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
  if (h.length != 6) return fallback;
  final v = int.tryParse(h, radix: 16);
  return v == null ? fallback : Color(0xFF000000 | v);
}

final Map<String, Uint8List?> _imgCache = {};
Uint8List? dataUrlBytes(String? url) {
  if (url == null || !url.startsWith('data:')) return null;
  return _imgCache.putIfAbsent(url, () {
    try {
      return base64Decode(url.substring(url.indexOf(',') + 1));
    } catch (_) {
      return null;
    }
  });
}

TextStyle font(String family, double size, {Color color = const Color(0xFF222222), bool bold = false, double? spacing, double height = 1.4}) {
  final base = TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, letterSpacing: spacing, height: height);
  try {
    return GoogleFonts.getFont(family, textStyle: base);
  } catch (_) {
    return base;
  }
}

class CardView extends StatelessWidget {
  const CardView(this.card, {super.key});
  final ShopCard card;

  @override
  Widget build(BuildContext context) {
    if (card.gone) {
      return AspectRatio(
        aspectRatio: kCardW / kCardH,
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFFF3F1EC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFD9D5CB))),
          alignment: Alignment.center,
          child: const Text('このカードはお店によって削除されました', style: TextStyle(color: Color(0xFF8A867D), fontSize: 13)),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: kCardW / kCardH,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(width: kCardW, height: kCardH, child: card.str('mode') == 'free' ? _free() : _template()),
          ),
        ),
      ),
    );
  }

  List<String> get _info => [
        card.str('address'),
        if (card.str('tel').isNotEmpty) 'TEL ${card.str('tel')}',
        card.str('hours'),
        card.str('web'),
      ].where((s) => s.isNotEmpty).take(3).toList();

  String get _initial => card.name.trim().isEmpty ? '?' : card.name.trim().characters.first;

  Widget _logoOr(Widget fallback, {BoxFit fit = BoxFit.cover}) {
    final b = dataUrlBytes(card.data['logo'] as String?);
    return b == null ? fallback : Image.memory(b, fit: fit, gaplessPlayback: true);
  }

  Widget _text(String s, TextStyle st, {double? width, int maxLines = 1, TextAlign align = TextAlign.left}) =>
      SizedBox(width: width, child: Text(s, style: st, maxLines: maxLines, overflow: TextOverflow.ellipsis, textAlign: align, softWrap: maxLines > 1));

  Widget _template() {
    final c = parseColor(card.str('color'));
    final t = card.str('template');
    final name = card.name.isEmpty ? '店名' : card.name;
    final info = _info.join('\n');
    switch (t) {
      case 'cafe':
        const f = 'Zen Maru Gothic';
        return Stack(children: [
          Positioned.fill(child: Container(color: Color.alphaBlend(c.withValues(alpha: 0.10), Colors.white))),
          Positioned(
            left: 22, top: 22,
            child: ClipOval(
              child: Container(width: 64, height: 64, color: c, alignment: Alignment.center,
                  child: _logoOr(Text(_initial, style: font(f, 28, color: Colors.white, bold: true, height: 1)))),
            ),
          ),
          Positioned(left: 100, top: 28, child: _text(name, font(f, 22, color: c, bold: true, height: 1.3), width: 220)),
          Positioned(left: 101, top: 62, child: _text(card.str('category'), font(f, 10, color: const Color(0xFF8A7967)), width: 220)),
          Positioned(left: 22, top: 100, child: _text(card.str('catch'), font(f, 11.5, color: const Color(0xFF5A4636), height: 1.5), width: 296, maxLines: 2)),
          Positioned(left: 22, bottom: 14, child: Text(info, style: font('Noto Sans JP', 9.5, color: const Color(0xFF6B5A4A), height: 1.6))),
        ]);
      case 'modern':
        const f = 'Noto Sans JP';
        final logo = dataUrlBytes(card.data['logo'] as String?);
        return Container(
          color: c,
          child: Stack(children: [
            Positioned(left: 24, top: 22, child: _text(name, font(f, 26, color: Colors.white, bold: true, height: 1.3), width: 220)),
            Positioned(left: 25, top: 62, child: _text(card.str('category'), font(f, 10, color: Colors.white70, spacing: 2), width: 220)),
            Positioned(left: 24, top: 86, child: Container(width: 32, height: 3, color: Colors.white60)),
            Positioned(left: 24, top: 98, child: _text(card.str('catch'), font(f, 11, color: Colors.white.withValues(alpha: .9), height: 1.5), width: 210, maxLines: 2)),
            if (logo != null)
              Positioned(right: 24, top: 24, child: ClipOval(child: Image.memory(logo, width: 52, height: 52, fit: BoxFit.cover))),
            Positioned(right: 24, bottom: 16, child: Text(info, textAlign: TextAlign.right, style: font(f, 9.5, color: Colors.white.withValues(alpha: .85), height: 1.6))),
          ]),
        );
      case 'wa':
        const f = 'Shippori Mincho';
        return Container(
          color: const Color(0xFFF7F3EA),
          child: Stack(children: [
            Positioned.fill(left: 8, top: 8, right: 8, bottom: 8,
                child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: c.withValues(alpha: .45))))),
            Positioned(
              right: 24, top: 24,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(width: 46, height: 46, color: c, alignment: Alignment.center,
                    child: _logoOr(Text(_initial, style: font(f, 24, color: Colors.white, bold: true, height: 1)))),
              ),
            ),
            Positioned(left: 28, top: 26, child: _text(card.str('category'), font(f, 10, color: c, spacing: 2), width: 220)),
            Positioned(left: 28, top: 42, child: _text(name, font(f, 26, color: const Color(0xFF2B2B2B), bold: true, height: 1.3), width: 220)),
            Positioned(left: 28, top: 86, child: _text(card.str('catch'), font(f, 11.5, color: const Color(0xFF444444), height: 1.5), width: 250, maxLines: 2)),
            Positioned(left: 28, bottom: 18, child: Text(info, style: font(f, 9.5, color: const Color(0xFF555555), height: 1.6))),
          ]),
        );
      default:
        const f = 'Noto Sans JP';
        final logo = dataUrlBytes(card.data['logo'] as String?);
        return Container(
          color: Colors.white,
          child: Stack(children: [
            Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 10, color: c)),
            if (logo != null)
              Positioned(right: 20, top: 20, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(logo, width: 56, height: 56, fit: BoxFit.cover))),
            Positioned(left: 28, top: 20, child: _text(card.str('category'), font(f, 10, color: c, bold: true, spacing: 1.2), width: 230)),
            Positioned(left: 28, top: 36, child: _text(name, font(f, 24, bold: true, height: 1.3), width: 230)),
            Positioned(left: 28, top: 76, child: _text(card.str('catch'), font(f, 11, color: const Color(0xFF555555), height: 1.5), width: 230, maxLines: 2)),
            Positioned(left: 28, bottom: 16, child: Text(info, style: font(f, 9.5, color: const Color(0xFF444444), height: 1.6))),
          ]),
        );
    }
  }

  Widget _free() {
    final d = card.data['design'] is Map ? Map<String, dynamic>.from(card.data['design']) : <String, dynamic>{};
    final els = (d['els'] as List?) ?? const [];
    final bgImg = dataUrlBytes(d['bgImg'] as String?);
    return Container(
      color: parseColor(d['bg'] as String?, Colors.white),
      child: Stack(clipBehavior: Clip.hardEdge, children: [
        if (bgImg != null) Positioned.fill(child: Image.memory(bgImg, fit: BoxFit.cover)),
        for (final raw in els)
          if (raw is Map) _freeEl(Map<String, dynamic>.from(raw)),
      ]),
    );
  }

  Widget _freeEl(Map<String, dynamic> el) {
    final x = (el['x'] as num?)?.toDouble() ?? 0, y = (el['y'] as num?)?.toDouble() ?? 0;
    if (el['type'] == 'img') {
      final b = dataUrlBytes(el['src'] as String?);
      if (b == null) return const SizedBox.shrink();
      return Positioned(left: x, top: y, child: Image.memory(b, width: (el['w'] as num?)?.toDouble() ?? 100));
    }
    return Positioned(
      left: x,
      top: y,
      child: Text(
        (el['text'] ?? '').toString(),
        softWrap: false,
        style: font((el['font'] ?? 'Noto Sans JP').toString(), (el['size'] as num?)?.toDouble() ?? 14,
            color: parseColor(el['color'] as String?), bold: el['bold'] == true, height: 1.35),
      ),
    );
  }
}
