import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';

// Thin route strip under the proposed hospital: a square at the PHC, a dotted line and a coral circle at the hospital.
class RouteMap extends StatelessWidget {
  final String from;
  final int eta;
  const RouteMap({super.key,required this.from,required this.eta});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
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
    const Color indigo = Color(0xFF2E3790);
    double y = 12;
    canvas.drawLine(Offset(6, y), Offset(size.width - 8, y), Paint()..color = const Color(0xFFE3E6F0)..strokeWidth = 3);
    Paint dash = Paint()..color = indigo..strokeWidth = 3;
    for(double x = 10; x < size.width - 14; x += 10){canvas.drawLine(Offset(x, y), Offset(x + 3, y), dash);}
    canvas.drawRect(Rect.fromLTWH(0, y - 6, 12, 12), Paint()..color = indigo);
    canvas.drawCircle(Offset(size.width - 8, y), 8, Paint()..color = const Color(0xFFFF6B6B));
    Paint cross = Paint()..color = Colors.white..strokeWidth = 2;
    canvas.drawLine(Offset(size.width - 8, y - 4), Offset(size.width - 8, y + 4), cross);
    canvas.drawLine(Offset(size.width - 12, y), Offset(size.width - 4, y), cross);
    _text(canvas, from, 0, 32, FontWeight.w600, const Color(0xFF6B7080), false, size.width);
    _text(canvas, trf("{0} min", [eta]), size.width, 32, FontWeight.w700, const Color(0xFF1B1F4B), true, size.width);
  }

  void _text(Canvas canvas,String text,double x,double y,FontWeight weight,Color color,bool right,double width){
    TextPainter tp = TextPainter(text: TextSpan(text: text,style: TextStyle(fontFamily: Fonts.urbanist,fontSize: 12,fontWeight: weight,color: color)),textDirection: TextDirection.ltr)..layout(maxWidth: width * 0.6);
    tp.paint(canvas, Offset(right ? x - tp.width : x, y - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => old.from != from || old.eta != eta;
}