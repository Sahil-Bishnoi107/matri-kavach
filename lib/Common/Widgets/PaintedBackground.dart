import 'dart:ui';
import 'package:flutter/material.dart';

// Drawn backgrounds. Shapes are laid out on a 390 wide board and scaled to the screen.
// kind: "route" (workspace), "contours", "hills" (nurse home), "wave" (pick emergency), "rings" (incoming),
// "cardRings" and "crosses" (decoration inside a coloured card).
class PaintedBackground extends StatelessWidget {
  final String kind;
  final double bandHeight;
  final Color color;
  const PaintedBackground({super.key,required this.kind,this.bandHeight = 180,this.color = const Color(0xFF15803D)});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(painter: _BackgroundPainter(kind: kind,bandHeight: bandHeight,color: color),size: Size.infinite,));
  }
}

const Color _teal = Color(0xFF15803D);
const Color _band = Color(0xFFE8F5EC);
const Color _tint = Color(0xFFCDEBD6);
const Color _red = Color(0xFFD92D20);

class _BackgroundPainter extends CustomPainter {
  final String kind;
  final double bandHeight;
  final Color color;
  _BackgroundPainter({required this.kind,required this.bandHeight,required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    double s = size.width / 390;
    if(kind == "cardRings"){_cardRings(canvas, size);return;}
    if(kind == "crosses"){_crosses(canvas, size);return;}
    if(kind == "wave" || kind == "rings"){_dots(canvas, size, kind == "rings" ? _red.withValues(alpha: 0.08) : _teal.withValues(alpha: 0.10));}
    canvas.save();
    canvas.scale(s, s);
    if(kind == "route"){_routeBand(canvas);}
    if(kind == "contours"){_contourBand(canvas);}
    if(kind == "hills"){_hills(canvas);}
    if(kind == "wave"){_wave(canvas);}
    if(kind == "rings"){_rings(canvas, const Offset(360, 40), [60, 110, 160, 210], _red.withValues(alpha: 0.08));}
    canvas.restore();
  }

  void _routeBand(Canvas canvas){
    canvas.drawRect(Rect.fromLTWH(0, 0, 390, bandHeight), Paint()..color = _band);
    for(double y = 60; y < bandHeight - 20; y += 40){_contour(canvas, y);}
    Paint ring = _stroke(_teal.withValues(alpha: 0.10), 1.2);
    canvas.drawOval(Rect.fromCenter(center: const Offset(320, 90),width: 76,height: 44), ring);
    canvas.drawOval(Rect.fromCenter(center: const Offset(320, 90),width: 44,height: 24), ring);
    Path route = Path()..moveTo(70, 250)..cubicTo(130, 250, 150, 170, 220, 170)..cubicTo(290, 170, 300, 110, 330, 96);
    _dashed(canvas, route, _stroke(_teal.withValues(alpha: 0.55), 2.2), 5, 6);
    canvas.drawCircle(const Offset(70, 250), 6, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(70, 250), 6, _stroke(_teal, 2.2));
    _pin(canvas, const Offset(330, 72), _teal);
  }

  void _contourBand(Canvas canvas){
    canvas.drawRect(Rect.fromLTWH(0, 0, 390, bandHeight), Paint()..color = _band);
    for(double y = 50; y < bandHeight; y += 40){_contour(canvas, y);}
  }

  void _hills(Canvas canvas){
    canvas.drawRect(const Rect.fromLTWH(0, 0, 390, 260), Paint()..color = _band);
    canvas.drawCircle(const Offset(318, 64), 22, Paint()..color = Colors.white.withValues(alpha: 0.7));
    canvas.drawCircle(const Offset(318, 64), 34, _stroke(Colors.white.withValues(alpha: 0.5), 1));
    Path far = Path()..moveTo(0, 186)..cubicTo(50, 150, 100, 140, 160, 160)..cubicTo(220, 180, 270, 130, 390, 150)..lineTo(390, 260)..lineTo(0, 260)..close();
    canvas.drawPath(far, Paint()..color = const Color(0xFFCDEBD6));
    Path near = Path()..moveTo(0, 214)..cubicTo(70, 186, 140, 200, 210, 190)..cubicTo(280, 180, 320, 172, 390, 186)..lineTo(390, 260)..lineTo(0, 260)..close();
    canvas.drawPath(near, Paint()..color = const Color(0xFFBFE3CB));
    Path road = Path()..moveTo(60, 236)..cubicTo(120, 214, 170, 220, 220, 196)..cubicTo(270, 172, 300, 170, 330, 160);
    canvas.drawPath(road, _stroke(Colors.white, 5));
    _dashed(canvas, road, _stroke(_teal.withValues(alpha: 0.35), 1.6), 4, 6);
    Paint tree = Paint()..color = _teal.withValues(alpha: 0.25);
    for(List<double> t in [[250, 176, 6, 16], [262, 172, 5, 13], [30, 200, 7, 18], [44, 204, 5, 13]]){
      canvas.drawPath(Path()..moveTo(t[0], t[1])..lineTo(t[0] + t[2], t[1] - t[3])..lineTo(t[0] + t[2] * 2, t[1])..close(), tree);
    }
    _building(canvas, const Offset(316, 128));
  }

  void _wave(Canvas canvas){
    Path band = Path()..moveTo(0, 0)..lineTo(390, 0)..lineTo(390, 176)..cubicTo(300, 196, 220, 160, 130, 178)..cubicTo(40, 196, 30, 196, 0, 184)..close();
    canvas.drawPath(band, Paint()..color = _band);
    for(double y in [50, 92, 134]){_contour(canvas, y);}
    canvas.save();
    canvas.translate(286, 54);
    Paint line = _stroke(_teal.withValues(alpha: 0.55), 2);
    Path shield = Path()..moveTo(40, 4)..lineTo(72, 16)..lineTo(72, 42)..cubicTo(72, 62, 58, 78, 40, 86)..cubicTo(22, 78, 8, 62, 8, 42)..lineTo(8, 16)..close();
    canvas.drawPath(shield, Paint()..color = Colors.white.withValues(alpha: 0.35));
    canvas.drawPath(shield, line);
    canvas.drawCircle(const Offset(36, 30), 6, line);
    canvas.drawPath(Path()..moveTo(24, 66)..cubicTo(24, 50, 29, 42, 37, 42)..cubicTo(43, 42, 46, 47, 46, 52), line);
    canvas.drawCircle(const Offset(50, 56), 7, Paint()..color = Colors.white.withValues(alpha: 0.6));
    canvas.drawCircle(const Offset(50, 56), 7, line);
    canvas.drawLine(const Offset(50, 52.5), const Offset(50, 59.5), line);
    canvas.drawLine(const Offset(46.5, 56), const Offset(53.5, 56), line);
    canvas.restore();
  }

  void _cardRings(Canvas canvas,Size size){
    Offset c = Offset(size.width - 40, 20);
    _rings(canvas, c, [40, 70, 100, 130], color.withValues(alpha: 0.10));
    canvas.drawCircle(c, 10, Paint()..color = color.withValues(alpha: 0.18));
  }

  void _crosses(Canvas canvas,Size size){
    Paint p = Paint()..color = color.withValues(alpha: 0.09);
    double r = size.width;
    for(List<double> c in [[r - 36, 22, 9], [r - 15, 60, 7], [r - 58, 64, 5.5], [r - 84, 16, 4]]){
      double x = c[0];
      double y = c[1];
      double a = c[2];
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y),width: a * 0.9,height: a * 2.6), const Radius.circular(1)), p);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y),width: a * 2.6,height: a * 0.9), const Radius.circular(1)), p);
    }
  }

  void _dots(Canvas canvas,Size size,Color c){
    Paint p = Paint()..color = c;
    for(double y = 2; y < size.height; y += 18){
      for(double x = 2; x < size.width; x += 18){
        canvas.drawCircle(Offset(x, y), 1.1, p);
      }
    }
  }

  void _rings(Canvas canvas,Offset c,List<double> radii,Color col){
    Paint p = _stroke(col, 1.3);
    for(double r in radii){canvas.drawCircle(c, r, p);}
  }

  void _contour(Canvas canvas,double y){
    Path p = Path()..moveTo(-20, y)..cubicTo(60, y - 30, 120, y + 30, 200, y)..cubicTo(280, y - 30, 340, y - 40, 420, y + 10);
    canvas.drawPath(p, _stroke(_teal.withValues(alpha: 0.10), 1.2));
  }

  void _pin(Canvas canvas,Offset top,Color c){
    double x = top.dx;
    double y = top.dy;
    Path pin = Path()..moveTo(x, y)..cubicTo(x - 9, y, x - 15, y + 7, x - 15, y + 15)..cubicTo(x - 15, y + 26, x, y + 38, x, y + 38)
      ..cubicTo(x, y + 38, x + 15, y + 26, x + 15, y + 15)..cubicTo(x + 15, y + 7, x + 9, y, x, y)..close();
    canvas.drawPath(pin, Paint()..color = c);
    Paint w = _stroke(Colors.white, 2.4);
    canvas.drawLine(Offset(x, y + 9), Offset(x, y + 21), w);
    canvas.drawLine(Offset(x - 6, y + 15), Offset(x + 6, y + 15), w);
  }

  void _building(Canvas canvas,Offset o){
    canvas.save();
    canvas.translate(o.dx, o.dy);
    Paint fill = Paint()..color = Colors.white;
    Paint line = _stroke(_teal, 1.6);
    canvas.drawRect(const Rect.fromLTWH(0, 10, 30, 24), fill);
    canvas.drawRect(const Rect.fromLTWH(0, 10, 30, 24), line);
    canvas.drawRect(const Rect.fromLTWH(8, 2, 14, 10), fill);
    canvas.drawRect(const Rect.fromLTWH(8, 2, 14, 10), line);
    Paint cross = _stroke(_red, 1.6);
    canvas.drawLine(const Offset(15, 4), const Offset(15, 10), cross);
    canvas.drawLine(const Offset(12, 7), const Offset(18, 7), cross);
    canvas.drawRect(const Rect.fromLTWH(5, 16, 5, 4), Paint()..color = _tint);
    canvas.drawRect(const Rect.fromLTWH(20, 16, 5, 4), Paint()..color = _tint);
    canvas.drawRect(const Rect.fromLTWH(12, 24, 6, 10), Paint()..color = _teal);
    canvas.restore();
  }

  void _dashed(Canvas canvas,Path path,Paint paint,double dash,double gap){
    for(PathMetric m in path.computeMetrics()){
      double d = 0;
      while(d < m.length){
        canvas.drawPath(m.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  Paint _stroke(Color c,double w){
    return Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round;
  }

  @override
  bool shouldRepaint(covariant _BackgroundPainter old) => old.kind != kind || old.bandHeight != bandHeight || old.color != color;
}
