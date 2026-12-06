// Zeichnet die Bauteil-Bilder der Demo (eigene Illustrationen).
//
//   flutter test tool/demo/render_demo_images.dart
//
// Schreibt nach assets/demo/.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _s = 600.0;

void main() {
  test('Demo-Bilder rendern', () async {
    final dir = Directory('assets/demo')..createSync(recursive: true);
    final images = <String, void Function(Canvas)>{
      'resistor': _resistor,
      'capacitor': _capacitor,
      'ic': _ic,
      'led': _led,
      'esp32': _esp32,
      'project': _project,
    };
    for (final e in images.entries) {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.drawRect(
        const Rect.fromLTWH(0, 0, _s, _s),
        Paint()..color = Colors.white,
      );
      e.value(c);
      final img = await rec.endRecording().toImage(_s.toInt(), _s.toInt());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${dir.path}/${e.key}.png',
      ).writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

void _shadow(Canvas c, Rect r, {double radius = 30}) => c.drawRRect(
  RRect.fromRectAndRadius(
    r.shift(const Offset(0, 14)),
    Radius.circular(radius),
  ),
  Paint()
    ..color = Colors.black.withValues(alpha: 0.12)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
);

void _resistor(Canvas c) {
  final wire = _stroke(const Color(0xFFB0B4B8), 14);
  c.drawLine(const Offset(40, 300), const Offset(560, 300), wire);
  const body = Rect.fromLTWH(170, 230, 260, 140);
  _shadow(c, body, radius: 70);
  c.drawRRect(
    RRect.fromRectAndRadius(body, const Radius.circular(70)),
    _fill(const Color(0xFFE3C9A0)),
  );
  // Farbringe: braun, schwarz, orange, gold (10 kΩ)
  final rings = [
    const Color(0xFF7B4A2A),
    Colors.black,
    const Color(0xFFF08A24),
    const Color(0xFFD4AF37),
  ];
  for (var i = 0; i < rings.length; i++) {
    final x = 220.0 + i * 45 + (i == 3 ? 25 : 0);
    c.drawRect(Rect.fromLTWH(x, 232, 22, 136), _fill(rings[i]));
  }
}

void _capacitor(Canvas c) {
  final leg = _stroke(const Color(0xFFB0B4B8), 12);
  c.drawLine(const Offset(260, 420), const Offset(260, 560), leg);
  c.drawLine(const Offset(340, 420), const Offset(340, 540), leg);
  const body = Rect.fromLTWH(190, 80, 220, 350);
  _shadow(c, body);
  c.drawRRect(
    RRect.fromRectAndRadius(body, const Radius.circular(30)),
    _fill(const Color(0xFF1E3A5F)),
  );
  c.drawRect(
    const Rect.fromLTWH(350, 80, 40, 350),
    _fill(const Color(0xFF9FB3C8)),
  );
  for (var i = 0; i < 5; i++) {
    c.drawRect(
      Rect.fromLTWH(358, 120 + i * 60.0, 24, 22),
      _fill(const Color(0xFF1E3A5F)),
    );
  }
  c.drawOval(
    const Rect.fromLTWH(190, 64, 220, 40),
    _fill(const Color(0xFFC7CDD3)),
  );
  c.drawLine(
    const Offset(230, 84),
    const Offset(370, 84),
    _stroke(Colors.black26, 4),
  );
}

void _ic(Canvas c) {
  final pin = _fill(const Color(0xFFC9CED1));
  for (var i = 0; i < 4; i++) {
    final y = 175.0 + i * 70;
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(120, y, 70, 30),
        const Radius.circular(6),
      ),
      pin,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(410, y, 70, 30),
        const Radius.circular(6),
      ),
      pin,
    );
  }
  const body = Rect.fromLTWH(170, 130, 260, 340);
  _shadow(c, body, radius: 20);
  c.drawRRect(
    RRect.fromRectAndRadius(body, const Radius.circular(20)),
    _fill(const Color(0xFF263238)),
  );
  c.drawArc(
    Rect.fromCircle(center: const Offset(300, 130), radius: 30),
    0,
    math.pi,
    true,
    _fill(const Color(0xFF11181C)),
  );
  c.drawCircle(const Offset(215, 180), 14, _fill(const Color(0xFF455A64)));
}

void _led(Canvas c) {
  final leg = _stroke(const Color(0xFFB0B4B8), 12);
  c.drawLine(const Offset(260, 400), const Offset(260, 570), leg);
  c.drawLine(const Offset(340, 400), const Offset(340, 530), leg);
  final dome = Path()
    ..moveTo(200, 400)
    ..lineTo(200, 230)
    ..arcToPoint(const Offset(400, 230), radius: const Radius.circular(100))
    ..lineTo(400, 400)
    ..close();
  c.drawPath(
    dome.shift(const Offset(0, 12)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
  );
  c.drawPath(dome, _fill(const Color(0xFFE53935)));
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(185, 390, 230, 34),
      const Radius.circular(8),
    ),
    _fill(const Color(0xFFC62828)),
  );
  c.drawOval(
    const Rect.fromLTWH(240, 170, 50, 110),
    _fill(Colors.white.withValues(alpha: 0.45)),
  );
}

void _esp32(Canvas c) {
  const board = Rect.fromLTWH(110, 60, 380, 480);
  _shadow(c, board, radius: 16);
  c.drawRRect(
    RRect.fromRectAndRadius(board, const Radius.circular(16)),
    _fill(const Color(0xFF1B1B1B)),
  );
  // Pinleisten
  for (var i = 0; i < 15; i++) {
    for (final x in [128.0, 452.0]) {
      c.drawCircle(
        Offset(x + 10, 120 + i * 27.0),
        8,
        _fill(const Color(0xFFD4AF37)),
      );
    }
  }
  // Modul mit Abschirmblech
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(185, 80, 230, 260),
      const Radius.circular(8),
    ),
    _fill(const Color(0xFF2B2B2B)),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(200, 150, 200, 175),
      const Radius.circular(6),
    ),
    _fill(const Color(0xFFC0C6CC)),
  );
  // Antenne
  final ant = _stroke(const Color(0xFFD4AF37), 8);
  final p = Path()..moveTo(210, 100);
  for (var i = 0; i < 6; i++) {
    p
      ..lineTo(210 + i * 32.0 + 16, 100)
      ..lineTo(210 + i * 32.0 + 16, 130)
      ..lineTo(210 + i * 32.0 + 32, 130)
      ..lineTo(210 + i * 32.0 + 32, 100);
  }
  c.drawPath(p, ant);
  // USB-Buchse und Taster
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(255, 480, 90, 70),
      const Radius.circular(8),
    ),
    _fill(const Color(0xFFB0B4B8)),
  );
  for (final x in [175.0, 385.0]) {
    c.drawRect(Rect.fromLTWH(x, 470, 40, 40), _fill(const Color(0xFF9E9E9E)));
    c.drawCircle(Offset(x + 20, 490), 11, _fill(const Color(0xFF424242)));
  }
}

void _project(Canvas c) {
  // Lochrasterplatine
  const pcb = Rect.fromLTWH(60, 110, 480, 380);
  _shadow(c, pcb, radius: 12);
  c.drawRRect(
    RRect.fromRectAndRadius(pcb, const Radius.circular(12)),
    _fill(const Color(0xFFD9A441)),
  );
  for (var x = 90.0; x < 530; x += 30) {
    for (var y = 140.0; y < 480; y += 30) {
      c.drawCircle(Offset(x, y), 6, _fill(const Color(0xFFB07D25)));
    }
  }
  // NE555
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(230, 220, 120, 160),
      const Radius.circular(8),
    ),
    _fill(const Color(0xFF263238)),
  );
  // Widerstände
  for (final y in [170.0, 420.0]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(140, y - 16, 100, 32),
        const Radius.circular(16),
      ),
      _fill(const Color(0xFFE3C9A0)),
    );
  }
  // Elko
  c.drawCircle(const Offset(450, 210), 48, _fill(const Color(0xFF1E3A5F)));
  c.drawCircle(const Offset(450, 210), 36, _fill(const Color(0xFF2E5486)));
  // LEDs
  c.drawCircle(const Offset(420, 380), 32, _fill(const Color(0xFFE53935)));
  c.drawCircle(const Offset(500, 380), 32, _fill(const Color(0xFFE53935)));
  c.drawCircle(
    const Offset(420, 380),
    60,
    _fill(const Color(0xFFFF5252).withValues(alpha: 0.25)),
  );
}
