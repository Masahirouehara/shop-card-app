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

  /// 写真の幅（右側の帯）。写真があるときは文字の幅をこの分だけ狭くする。
  static const double kPhotoW = 116;

  Widget _template() {
    final c = parseColor(card.str('color'));
    final t = card.str('template');
    final name = card.name.isEmpty ? '店名' : card.name;
    final info = _info.join('\n');
    final photo = dataUrlBytes(card.data['photo'] as String?);
    final hp = photo != null;
    final logo = dataUrlBytes(card.data['logo'] as String?);
    final photoStrip = photo != null
        ? Positioned(right: 0, top: 0, bottom: 0, width: kPhotoW, child: Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true))
        : null;
    // 写真があるときの文字幅（左端の位置ごと）
    double tw(double left, double normal) => hp ? kCardW - kPhotoW - left - 12 : normal;
    Widget onPhotoBadge(Widget child, {bool circle = false}) => Positioned(
          right: 10,
          top: 10,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              shape: circle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: circle ? null : BorderRadius.circular(8),
            ),
            child: circle ? ClipOval(child: child) : ClipRRect(borderRadius: BorderRadius.circular(6), child: child),
          ),
        );
    switch (t) {
      case 'cafe':
        const f = 'Zen Maru Gothic';
        return Stack(children: [
          Positioned.fill(child: Container(color: Color.alphaBlend(c.withValues(alpha: 0.10), Colors.white))),
          if (photoStrip != null) photoStrip,
          Positioned(
            left: 22, top: 22,
            child: ClipOval(
              child: Container(width: 64, height: 64, color: c, alignment: Alignment.center,
                  child: _logoOr(Text(_initial, style: font(f, 28, color: Colors.white, bold: true, height: 1)))),
            ),
          ),
          Positioned(left: 100, top: hp ? 32 : 28, child: _text(name, font(f, hp ? 18 : 22, color: c, bold: true, height: 1.3), width: hp ? kPhotoW : 220)),
          Positioned(left: 101, top: 62, child: _text(card.str('category'), font(f, 10, color: const Color(0xFF8A7967)), width: hp ? kPhotoW : 220)),
          Positioned(left: 22, top: 100, child: _text(card.str('catch'), font(f, 11.5, color: const Color(0xFF5A4636), height: 1.5), width: tw(22, 296) + 6, maxLines: 2)),
          Positioned(left: 22, bottom: 14, child: SizedBox(width: hp ? tw(22, 0) + 6 : null, child: Text(info, softWrap: false, overflow: TextOverflow.clip, style: font('Noto Sans JP', 9.5, color: const Color(0xFF6B5A4A), height: 1.6)))),
        ]);
      case 'modern':
        const f = 'Noto Sans JP';
        return Container(
          color: c,
          child: Stack(children: [
            if (photoStrip != null) photoStrip,
            Positioned(left: 24, top: 22, child: _text(name, font(f, hp ? 20 : 26, color: Colors.white, bold: true, height: 1.3), width: tw(24, 220))),
            Positioned(left: 25, top: 62, child: _text(card.str('category'), font(f, 10, color: Colors.white70, spacing: 2), width: tw(25, 220))),
            Positioned(left: 24, top: 86, child: Container(width: 32, height: 3, color: Colors.white60)),
            Positioned(left: 24, top: 98, child: _text(card.str('catch'), font(f, 11, color: Colors.white.withValues(alpha: .9), height: 1.5), width: tw(24, 210), maxLines: 2)),
            if (logo != null)
              hp
                  ? onPhotoBadge(Image.memory(logo, fit: BoxFit.cover), circle: true)
                  : Positioned(right: 24, top: 24, child: ClipOval(child: Image.memory(logo, width: 52, height: 52, fit: BoxFit.cover))),
            Positioned(
              right: hp ? kPhotoW + 12 : 24,
              bottom: 16,
              child: SizedBox(
                width: hp ? tw(24, 0) : null,
                child: Text(info, textAlign: TextAlign.right, softWrap: false, overflow: TextOverflow.clip, style: font(f, 9.5, color: Colors.white.withValues(alpha: .85), height: 1.6)),
              ),
            ),
          ]),
        );
      case 'wa':
        const f = 'Shippori Mincho';
        final seal = Container(color: c, alignment: Alignment.center,
            child: _logoOr(Text(_initial, style: font(f, hp ? 20 : 24, color: Colors.white, bold: true, height: 1))));
        return Container(
          color: const Color(0xFFF7F3EA),
          child: Stack(children: [
            Positioned.fill(left: 8, top: 8, right: hp ? kPhotoW + 8 : 8, bottom: 8,
                child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: c.withValues(alpha: .45))))),
            if (photoStrip != null) photoStrip,
            if (hp)
              onPhotoBadge(seal)
            else
              Positioned(right: 24, top: 24, child: ClipRRect(borderRadius: BorderRadius.circular(4), child: SizedBox(width: 46, height: 46, child: seal))),
            Positioned(left: 28, top: 26, child: _text(card.str('category'), font(f, 10, color: c, spacing: 2), width: tw(28, 220))),
            Positioned(left: 28, top: 42, child: _text(name, font(f, hp ? 20 : 26, color: const Color(0xFF2B2B2B), bold: true, height: 1.3), width: tw(28, 220))),
            Positioned(left: 28, top: 86, child: _text(card.str('catch'), font(f, 11.5, color: const Color(0xFF444444), height: 1.5), width: tw(28, 250), maxLines: 2)),
            Positioned(left: 28, bottom: 18, child: SizedBox(width: hp ? tw(28, 0) : null, child: Text(info, softWrap: false, overflow: TextOverflow.clip, style: font(f, 9.5, color: const Color(0xFF555555), height: 1.6)))),
          ]),
        );
      default:
        const f = 'Noto Sans JP';
        return Container(
          color: Colors.white,
          child: Stack(children: [
            Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 10, color: c)),
            if (photoStrip != null) photoStrip,
            if (logo != null)
              hp
                  ? onPhotoBadge(Image.memory(logo, fit: BoxFit.cover))
                  : Positioned(right: 20, top: 20, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(logo, width: 56, height: 56, fit: BoxFit.cover))),
            Positioned(left: 28, top: 20, child: _text(card.str('category'), font(f, 10, color: c, bold: true, spacing: 1.2), width: tw(28, 230))),
            Positioned(left: 28, top: 36, child: _text(name, font(f, hp ? 20 : 24, bold: true, height: 1.3), width: tw(28, 230))),
            Positioned(left: 28, top: 76, child: _text(card.str('catch'), font(f, 11, color: const Color(0xFF555555), height: 1.5), width: tw(28, 230), maxLines: 2)),
            Positioned(left: 28, bottom: 16, child: SizedBox(width: hp ? tw(28, 0) : null, child: Text(info, softWrap: false, overflow: TextOverflow.clip, style: font(f, 9.5, color: const Color(0xFF444444), height: 1.6)))),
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
