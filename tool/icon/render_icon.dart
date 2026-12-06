// Erzeugt das App-Icon (eigener Entwurf: Bauteil in der Hosentasche auf
// Platinen-Grün). Aufruf:
//
//   flutter test tool/icon/render_icon.dart
//   dart run flutter_launcher_icons
//
// Schreibt nach assets/icon/.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _green = Color(0xFF2E7D6B);
const _greenDark = Color(0xFF17493E);
const _trace = Color(0xFF5FB39C);
const _pocket = Color(0xFFF4EFE3);
const _pocketShade = Color(0xFFDCD3BE);
const _stitch = Color(0xFFB9AD92);
const _chip = Color(0xFF263238);
const _chipTop = Color(0xFF37474F);
const _pin = Color(0xFFC9CED1);
const _copper = Color(0xFFE0A84A);

enum _Variant { full, foreground, monochrome }

void main() {
  test('App-Icon rendern', () async {
    final dir = Directory('assets/icon')..createSync(recursive: true);
    for (final v in _Variant.values) {
      final bytes = await _render(v, 1024);
      File('${dir.path}/icon_${v.name}.png').writeAsBytesSync(bytes);
    }
  });
}

Future<List<int>> _render(_Variant v, double size) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.scale(size / 1024);

  if (v == _Variant.full) {
    _background(c);
    c.translate(512, 512);
    c.scale(0.9);
    c.translate(-512, -540);
    _motif(c, mono: false);
  } else {
    // Adaptive Icons: Android rückt die Ebene um 16 % ein; so liegt das
    // Motiv in der sicheren Zone.
    c.translate(512, 512);
    c.scale(0.9);
    c.translate(-512, -550);
    _motif(c, mono: v == _Variant.monochrome);
  }

  final img = await rec.endRecording().toImage(size.toInt(), size.toInt());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void _background(Canvas c) {
  const rect = Rect.fromLTWH(0, 0, 1024, 1024);
  c.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_green, _greenDark],
      ).createShader(rect),
  );

  // Leiterbahnen mit Durchkontaktierungen
  final trace = Paint()
    ..color = _trace.withValues(alpha: 0.35)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 14
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final via = Paint()..color = _trace.withValues(alpha: 0.35);
  final hole = Paint()..color = _greenDark.withValues(alpha: 0.9);
  final paths = [
    [const Offset(-20, 180), const Offset(170, 180), const Offset(260, 90)],
    [const Offset(-20, 300), const Offset(120, 300), const Offset(200, 380)],
    [const Offset(1044, 210), const Offset(860, 210), const Offset(790, 140)],
    [const Offset(1044, 820), const Offset(880, 820), const Offset(800, 900)],
    [const Offset(-20, 860), const Offset(150, 860), const Offset(230, 940)],
    [const Offset(640, -20), const Offset(640, 60), const Offset(720, 120)],
  ];
  for (final p in paths) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (final o in p.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    c.drawPath(path, trace);
    c.drawCircle(p.last, 22, via);
    c.drawCircle(p.last, 9, hole);
  }
}

void _motif(Canvas c, {required bool mono}) {
  Color col(Color x) => mono ? Colors.white : x;

  // --- Chip (DIP-8), leicht schräg, ragt oben aus der Tasche
  c.save();
  c.translate(512, 420);
  c.rotate(-10 * math.pi / 180);
  const body = Rect.fromLTWH(-150, -250, 300, 380);
  if (!mono) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        body.shift(const Offset(10, 14)),
        const Radius.circular(34),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
  }
  // Beinchen links/rechts
  final pin = Paint()..color = col(_pin);
  for (var i = 0; i < 4; i++) {
    final y = -205.0 + i * 82;
    for (final x in [-200.0, 150.0]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 50, 36),
          const Radius.circular(8),
        ),
        pin,
      );
    }
  }
  c.drawRRect(
    RRect.fromRectAndRadius(body, const Radius.circular(34)),
    Paint()..color = col(_chip),
  );
  if (!mono) {
    c.drawRRect(
      RRect.fromRectAndRadius(body.deflate(16), const Radius.circular(24)),
      Paint()..color = _chipTop,
    );
  }
  // Kerbe und Pin-1-Markierung
  final mark = Paint()
    ..color = mono ? Colors.black : _chip
    ..blendMode = mono ? BlendMode.clear : BlendMode.srcOver;
  c.drawArc(
    Rect.fromCircle(center: const Offset(0, -250), radius: 44),
    0,
    math.pi,
    true,
    mark,
  );
  c.drawCircle(
    const Offset(-90, -170),
    20,
    mono ? mark : (Paint()..color = _copper),
  );
  c.restore();

  // --- Tasche
  final pocket = Path()
    ..moveTo(232, 520)
    ..lineTo(792, 520)
    ..lineTo(792, 800)
    ..quadraticBezierTo(792, 850, 750, 870)
    ..lineTo(540, 950)
    ..quadraticBezierTo(512, 962, 484, 950)
    ..lineTo(274, 870)
    ..quadraticBezierTo(232, 850, 232, 800)
    ..close();
  if (!mono) {
    c.drawPath(
      pocket.shift(const Offset(0, 14)),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
  }
  if (mono) {
    // Tasche ausschneiden, damit der Chip dahinter verschwindet,
    // dann als Fläche mit Abstand zum Chip zeichnen.
    c.drawPath(
      pocket,
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 36,
    );
  }
  c.drawPath(pocket, Paint()..color = col(_pocket));
  if (!mono) {
    // Umschlag oben
    c.drawRect(
      const Rect.fromLTWH(232, 520, 560, 70),
      Paint()..color = _pocketShade,
    );
  }
  // Ziernaht
  final stitch = Paint()
    ..color = mono ? Colors.black : _stitch
    ..blendMode = mono ? BlendMode.clear : BlendMode.srcOver
    ..style = PaintingStyle.stroke
    ..strokeWidth = 12
    ..strokeCap = StrokeCap.round;
  final seam = Path()
    ..moveTo(272, 630)
    ..lineTo(752, 630)
    ..lineTo(752, 790)
    ..quadraticBezierTo(752, 822, 724, 834)
    ..lineTo(530, 908)
    ..quadraticBezierTo(512, 915, 494, 908)
    ..lineTo(300, 834)
    ..quadraticBezierTo(272, 822, 272, 790)
    ..close();
  for (final m in seam.computeMetrics()) {
    for (double d = 0; d < m.length; d += 46) {
      c.drawPath(m.extractPath(d, d + 24), stitch);
    }
  }
}
