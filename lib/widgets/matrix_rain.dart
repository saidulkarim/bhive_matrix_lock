import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class MatrixRain extends StatefulWidget {
  const MatrixRain(
      {super.key,
      this.speed = 1,
      this.density = .8,
      this.hiddenText = '',
      this.pointer});
  final double speed, density;
  final String hiddenText;
  final ValueNotifier<Offset?>? pointer;
  @override
  State<MatrixRain> createState() => _MatrixRainState();
}

class _MatrixRainState extends State<MatrixRain>
    with SingleTickerProviderStateMixin {
  late final RainEngine engine;
  late final Ticker ticker;
  Duration last = Duration.zero;
  @override
  void initState() {
    super.initState();
    engine = RainEngine();
    ticker = createTicker((elapsed) {
      final dt = ((elapsed - last).inMicroseconds / 1000000)
          .clamp(0.0, .05)
          .toDouble();
      last = elapsed;
      engine.advance(dt, widget.speed, widget.pointer?.value);
    })
      ..start();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        engine.hiddenText = widget.hiddenText;
        engine.resize(Size(c.maxWidth, c.maxHeight), widget.density);
        return RepaintBoundary(
            child: CustomPaint(
                painter: RainPainter(engine),
                size: Size(c.maxWidth, c.maxHeight)));
      });
  @override
  void dispose() {
    ticker.dispose();
    engine.dispose();
    super.dispose();
  }
}

class StreamColumn {
  StreamColumn(
      this.x, this.y, this.speed, this.length, this.brightness, this.glyphs);
  double x, y, speed, brightness;
  int length;
  List<int> glyphs;
}

class RainEngine extends ChangeNotifier {
  static const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヲン';
  final random = Random();
  final columns = <StreamColumn>[];
  Size size = Size.zero;
  double step = 17;
  double density = -1;
  String hiddenText = '';
  double accumulator = 0;
  final cache = <int, TextPainter>{};
  void resize(Size next, double nextDensity) {
    if (next == size && density == nextDensity) return;
    density = nextDensity;
    size = next;
    columns.clear();
    step = (size.width / 90).clamp(15.0, 22.0).toDouble();
    for (var i = 0; i < (size.width / step).ceil(); i++) {
      if (random.nextDouble() > density) continue;
      columns.add(StreamColumn(
          i * step,
          random.nextDouble() * size.height,
          30 + random.nextDouble() * 95,
          8 + random.nextInt(22),
          .22 + random.nextDouble() * .7,
          List.generate(32, (_) => random.nextInt(alphabet.length))));
    }
  }

  int trailLength(StreamColumn c) => hiddenText.isNotEmpty &&
          columns.isNotEmpty &&
          c == columns[columns.length ~/ 2]
      ? max(c.length, hiddenText.runes.length + 3)
      : c.length;
  void advance(double dt, double speed, Offset? pointer) {
    accumulator += dt;
    if (accumulator < 1 / 20) return;
    final elapsed = accumulator;
    accumulator = 0;
    for (final c in columns) {
      // Pause only the visible stream under the pointer.
      if (pointer != null &&
          pointer.dx >= c.x &&
          pointer.dx < c.x + step &&
          pointer.dy >= c.y - (trailLength(c) - 1) * step &&
          pointer.dy < c.y + step) {
        continue;
      }
      c.y += c.speed * elapsed * speed;
      if (random.nextDouble() < .15) {
        c.glyphs[random.nextInt(c.glyphs.length)] =
            random.nextInt(alphabet.length);
      }
      if (c.y > size.height + trailLength(c) * step) {
        c.y = -random.nextDouble() * size.height * .7;
        c.speed = 30 + random.nextDouble() * 95;
      }
    }
    notifyListeners();
  }

  TextPainter glyph(int index, int level) =>
      cache.putIfAbsent(index * 16 + level, () {
        final head = level == 15;
        return TextPainter(
            text: TextSpan(
                text: alphabet[index],
                style: TextStyle(
                    fontFamily: 'Consolas',
                    fontFamilyFallback: const ['Yu Gothic', 'Meiryo'],
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: head
                        ? const Color(0xffb4ffcf)
                        : Color.fromARGB(
                            (level * 17).clamp(0, 255).toInt(), 0, 170, 65),
                    shadows: head
                        ? const [
                            Shadow(color: Color(0xff00ff41), blurRadius: 9)
                          ]
                        : null)),
            textDirection: TextDirection.ltr)
          ..layout();
      });
  @override
  void dispose() {
    for (final p in cache.values) {
      p.dispose();
    }
    super.dispose();
  }
}

class RainPainter extends CustomPainter {
  RainPainter(this.engine) : super(repaint: engine);
  final RainEngine engine;
  @override
  void paint(Canvas canvas, Size size) {
    for (final c in engine.columns) {
      for (var i = 0; i < engine.trailLength(c); i++) {
        final y = c.y - i * engine.step;
        if (y < -engine.step || y > size.height) continue;
        final level = i == 0
            ? 15
            : (pow(1 - i / engine.trailLength(c), 2) * c.brightness * 14)
                .round()
                .clamp(0, 14)
                .toInt();
        final message = engine.hiddenText;
        if (message.isNotEmpty &&
            c == engine.columns[engine.columns.length ~/ 2] &&
            i >= 2 &&
            i - 2 < message.runes.length) {
          final ch = String.fromCharCode(
              message.runes.elementAt(message.runes.length - 1 - (i - 2)));
          final p = TextPainter(
              text: TextSpan(
                  text: ch,
                  style: TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(
                          (max(2, level) * 17).clamp(0, 255).toInt(),
                          0,
                          170,
                          65))),
              textDirection: TextDirection.ltr)
            ..layout();
          p.paint(canvas, Offset(c.x, y));
          p.dispose();
        } else if (level > 0) {
          engine
              .glyph(c.glyphs[i % c.glyphs.length], level)
              .paint(canvas, Offset(c.x, y));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant RainPainter oldDelegate) =>
      oldDelegate.engine != engine;
}
