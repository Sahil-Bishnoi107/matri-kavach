import 'dart:math';

import 'package:flutter/material.dart';

// The logo mark drawn large on the splash. The arch rises, the two circles pop in one after the other,
// the plus fades in, then the coral circle keeps a soft heartbeat.
class SplashMark extends StatefulWidget {
  const SplashMark({super.key});

  @override
  State<SplashMark> createState() => _SplashMarkState();
}

class _SplashMarkState extends State<SplashMark> with TickerProviderStateMixin {
  late AnimationController intro;
  late AnimationController beat;

  // design box 310 x 280: arch 160 wide and 280 tall, circles 140 and 126 across with a 14 gap
  static const double boxW = 310;
  static const double boxH = 280;

  @override
  void initState() {
    super.initState();
    intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    beat = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    intro.forward().then((_) {if(mounted){beat.repeat();}});
  }

  @override
  void dispose() {
    intro.dispose();
    beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: boxW/boxH,
      child: LayoutBuilder(
        builder: (context, box) {
          double s = box.maxWidth / boxW;
          return AnimatedBuilder(
            animation: Listenable.merge([intro, beat]),
            builder: (context, child) {
              double arch = _part(0.0, 0.5, Curves.easeOutCubic);
              double c1 = _part(0.25, 0.65, Curves.elasticOut);
              double c2 = _part(0.4, 0.8, Curves.elasticOut);
              double plus = _part(0.65, 0.9, Curves.easeOut);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,top: (1 - arch)*120*s,width: 160*s,height: 280*s,
                    child: Opacity(opacity: arch,child: _arch(s, plus)),
                  ),
                  Positioned(left: 170*s,top: 0,child: Transform.scale(scale: c1,child: _circle(140*s, const Color(0xFF527DFF)))),
                  Positioned(left: 177*s,top: 154*s,child: Transform.scale(scale: c2*_beat(),child: _circle(126*s, const Color(0xFFFF6B6B)))),
                ],
              );
            },
          );
        },
      ),
    );
  }

  double _part(double from,double to,Curve curve){
    return curve.transform(Interval(from, to).transform(intro.value));
  }

  // two quick beats then rest, like a pulse
  double _beat(){
    double t = beat.value;
    double a = t < 0.3 ? sin(t / 0.3 * pi) * 0.06 : 0;
    double b = t >= 0.3 && t < 0.55 ? sin((t - 0.3) / 0.25 * pi) * 0.04 : 0;
    return 1 + a + b;
  }
}

Widget _arch(double s,double plus){
  return Container(
    decoration: BoxDecoration(color: const Color(0xFF2E3790),borderRadius: BorderRadius.vertical(top: Radius.circular(80*s))),
    child: Stack(
      children: [
        Positioned(
          left: 60*s,top: 140*s,
          child: Opacity(
            opacity: plus,
            child: SizedBox(
              height: 40*s,width: 40*s,
              child: Stack(
                children: [
                  Positioned(left: 16*s,top: 0,child: Container(height: 40*s,width: 8*s,color: Colors.white,)),
                  Positioned(left: 0,top: 16*s,child: Container(height: 8*s,width: 40*s,color: Colors.white,)),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _circle(double size,Color color){
  return Container(height: size,width: size,decoration: BoxDecoration(color: color,shape: BoxShape.circle));
}