import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// Light grey page with a title row on top, used by every screen.
// background is painted behind everything (see PaintedBackground). largeTitle puts the title under the buttons.
class PageFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? kicker;
  final bool showBack;
  final bool showSwitch;
  final bool largeTitle;
  final Widget? background;
  final Color color;
  final Widget child;
  final Widget? bottom;
  const PageFrame({super.key,required this.title,this.subtitle,this.kicker,this.showBack = true,this.showSwitch = true,this.largeTitle = false,this.background,this.color = const Color(0xFFF5F7FA),required this.child,this.bottom});

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    return Container(
      color: color,
      child: Stack(
        children: [
          if(background != null) Positioned.fill(child: background!),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(width*0.04, 12, width*0.04, 4),
                  child: Row(
                    children: [
                      if(showBack) _squareButton("assets/svg/ic_back.svg", () => Navigator.pop(context)),
                      if(showBack) const SizedBox(width: 12,),
                      Expanded(child: largeTitle ? const SizedBox(height: 40,) : _titleBlock(context, title, subtitle, null, 21)),
                      if(showSwitch) const SizedBox(width: 12,),
                      if(showSwitch) _squareButton("assets/svg/ic_switch.svg", () => Navigator.popUntil(context, (r) => r.isFirst)),
                    ],
                  ),
                ),
                if(largeTitle) Padding(
                  padding: EdgeInsets.fromLTRB(width*0.04, 10, width*0.04, 0),
                  child: _titleBlock(context, title, subtitle, kicker, 26),
                ),
                Expanded(child: child),
                if(bottom != null) Container(
                  padding: EdgeInsets.fromLTRB(width*0.04, 12, width*0.04, 12 + MediaQuery.of(context).padding.bottom),
                  decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE4E7EC)))),
                  child: bottom,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _titleBlock(BuildContext context,String title,String? subtitle,String? kicker,double size){
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if(kicker != null) Text(kicker,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
      if(kicker != null) const SizedBox(height: 2,),
      Text(title,maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, size),height: 1.15),),
      if(subtitle != null) const SizedBox(height: 3,),
      if(subtitle != null) Text(subtitle,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
    ],
  );
}

Widget _squareButton(String svg,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      height: 40,width: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(8),border: Border.all(color: const Color(0xFFCDEBD6))),
      child: SvgPicture.asset(svg,height: 18,),
    ),
  );
}
