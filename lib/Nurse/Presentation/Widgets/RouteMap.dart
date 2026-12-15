import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';

// Small drawn map on top of the proposed hospital card: roads, the route, the PHC and a hospital pin.
class RouteMap extends StatelessWidget {
  final String from;
  final int eta;
  const RouteMap({super.key,required this.from,required this.eta});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: CustomPaint(painter: _MapPainter(from: from,eta: eta)),
    );
  }
}

class _MapPainter extends CustomPainter {
  final String from;
  final int eta;
  _MapPainter({required this.from,required this.eta});

  @override
  void paint(Canvas canvas, Size size) {
    double sx = size.width / 356;
    double sy = size.height / 150;
    Offset p(double x,double y) => Offset(x * sx, y * sy);
    const Color teal = Color(0xFF15803D);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE8F5EC));
    Paint road = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 7..strokeCap = StrokeCap.round;
    canvas.drawPath(Path()..moveTo(p(-10, 118).dx, p(-10, 118).dy)..lineTo(p(120, 104).dx, p(120, 104).dy)..lineTo(p(210, 60).dx, p(210, 60).dy)..lineTo(p(370, 42).dx, p(370, 42).dy), road);
    canvas.drawLine(p(60, -10), p(82, 160), road);
    canvas.drawLine(p(180, -10), p(238, 160), road);
    canvas.drawLine(p(120, 104), p(170, 160), road);
    Paint contour = Paint()..color = teal.withValues(alpha: 0.10)..style = PaintingStyle.stroke..strokeWidth = 1;
    canvas.drawPath(Path()..moveTo(p(-10, 30).dx, p(-10, 30).dy)..cubicTo(p(60, 10).dx, p(60, 10).dy, p(110, 50).dx, p(110, 50).dy, p(170, 30).dx, p(170, 30).dy)..cubicTo(p(230, 10).dx, p(230, 10).dy, p(300, 0).dx, p(300, 0).dy, p(370, 20).dx, p(370, 20).dy), contour);
    Paint route = Paint()..color = teal..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    canvas.drawPath(Path()..moveTo(p(46, 112).dx, p(46, 112).dy)..lineTo(p(120, 104).dx, p(120, 104).dy)..lineTo(p(210, 60).dx, p(210, 60).dy)..lineTo(p(298, 46).dx, p(298, 46).dy), route);
    canvas.drawCircle(p(46, 112), 8, Paint()..color = Colors.white);
    canvas.drawCircle(p(46, 112), 8, Paint()..color = teal..style = PaintingStyle.stroke..strokeWidth = 3);
    Offset pin = p(298, 18);
    Path pinPath = Path()..moveTo(pin.dx, pin.dy)..cubicTo(pin.dx - 10, pin.dy, pin.dx - 17, pin.dy + 8, pin.dx - 17, pin.dy + 17)
      ..cubicTo(pin.dx - 17, pin.dy + 29, pin.dx, pin.dy + 43, pin.dx, pin.dy + 43)..cubicTo(pin.dx, pin.dy + 43, pin.dx + 17, pin.dy + 29, pin.dx + 17, pin.dy + 17)
      ..cubicTo(pin.dx + 17, pin.dy + 8, pin.dx + 10, pin.dy, pin.dx, pin.dy)..close();
    canvas.drawPath(pinPath, Paint()..color = teal);
    Paint cross = Paint()..color = Colors.white..strokeWidth = 2.6..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pin.dx, pin.dy + 10), Offset(pin.dx, pin.dy + 23), cross);
    canvas.drawLine(Offset(pin.dx - 6.5, pin.dy + 16.5), Offset(pin.dx + 6.5, pin.dy + 16.5), cross);
    Offset mid = p(183, 83);
    RRect tag = RRect.fromRectAndRadius(Rect.fromCenter(center: mid,width: 70,height: 26), const Radius.circular(6));
    canvas.drawRRect(tag, Paint()..color = Colors.white);
    canvas.drawRRect(tag, Paint()..color = const Color(0xFFCDEBD6)..style = PaintingStyle.stroke);
    _text(canvas, "$eta min", mid, 13, FontWeight.w700, teal);
    _text(canvas, from, Offset(p(46, 0).dx, p(0, 134).dy), 11, FontWeight.w600, const Color(0xFF475467));
  }

  void _text(Canvas canvas,String text,Offset center,double size,FontWeight weight,Color color){
    TextPainter tp = TextPainter(text: TextSpan(text: text,style: TextStyle(fontFamily: Fonts.urbanist,fontSize: size,fontWeight: weight,color: color)),textDirection: TextDirection.ltr)..layout();
    double x = (center.dx - tp.width / 2).clamp(4, double.infinity);
    tp.paint(canvas, Offset(x, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => old.from != from || old.eta != eta;
}
