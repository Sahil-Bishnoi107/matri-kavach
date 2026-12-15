import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// Straight route line from the PHC to the hospital with the ambulance placed by progress (0..1).
class RouteProgress extends StatelessWidget {
  final double progress;
  final String from;
  final String to;
  final Color color;
  final bool pinEnd;
  const RouteProgress({super.key,required this.progress,required this.from,required this.to,this.color = const Color(0xFF15803D),this.pinEnd = false});

  @override
  Widget build(BuildContext context) {
    double p = progress.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 30,
          child: LayoutBuilder(
            builder: (context, box) {
              double w = box.maxWidth;
              double usable = w - 12;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(left: 6,right: 6,top: 17,child: Container(height: 4,decoration: BoxDecoration(color: const Color(0xFFE4E7EC),borderRadius: BorderRadius.circular(2)),)),
                  Positioned(left: 6,top: 17,child: Container(height: 4,width: usable * p,decoration: BoxDecoration(color: color,borderRadius: BorderRadius.circular(2)),)),
                  Positioned(left: 0,top: 13,child: Container(height: 12,width: 12,decoration: BoxDecoration(color: color,shape: BoxShape.circle),)),
                  if(!pinEnd) Positioned(right: 0,top: 13,child: Container(height: 12,width: 12,decoration: BoxDecoration(color: Colors.white,shape: BoxShape.circle,border: Border.all(color: const Color(0xFF15803D),width: 2.4)),)),
                  if(pinEnd) Positioned(right: -4,top: 0,child: SvgPicture.asset("assets/svg/pin.svg",height: 28,)),
                  Positioned(left: 6 + usable * p - 15,top: 0,child: SvgPicture.asset("assets/svg/ambulance_side.svg",height: 22,)),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4,),
        Row(
          children: [
            Expanded(child: Text(from,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),)),
            Text(to,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
          ],
        ),
      ],
    );
  }
}
