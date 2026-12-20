import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// White page with a back arrow and title on top, used by every screen.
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
  final String? topNote;
  final VoidCallback? onLogout;
  const PageFrame({super.key,this.topNote,this.onLogout,required this.title,this.subtitle,this.kicker,this.showBack = true,this.showSwitch = true,this.largeTitle = false,this.background,this.color = const Color(0xFFFFFFFF),required this.child,this.bottom});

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
                  padding: EdgeInsets.fromLTRB(width*0.05, 12, width*0.05, 4),
                  child: Row(
                    children: [
                      if(onLogout != null) _iconButton("assets/svg/ic_logout.svg", onLogout!),
                      if(showBack && onLogout == null) _iconButton("assets/svg/ic_back.svg", () => Navigator.pop(context)),
                      if(showBack || onLogout != null) const SizedBox(width: 12,),
                      Expanded(child: largeTitle ? (topNote == null ? const SizedBox(height: 34,) : Text(tr(topNote!),textAlign: TextAlign.right,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)) : _titleBlock(context, title, subtitle, null, 21)),
                      if(showSwitch && onLogout == null) const SizedBox(width: 12,),
                      if(showSwitch && onLogout == null) _iconButton("assets/svg/ic_switch.svg", () => Navigator.popUntil(context, (r) => r.isFirst)),
                      const SizedBox(width: 10,),
                      const LangSwitch(),
                    ],
                  ),
                ),
                if(largeTitle && title.isNotEmpty) Padding(
                  padding: EdgeInsets.fromLTRB(width*0.05, 10, width*0.05, 0),
                  child: _titleBlock(context, title, subtitle, kicker, 32),
                ),
                Expanded(child: child),
                if(bottom != null) Container(
                  padding: EdgeInsets.fromLTRB(width*0.05, 14, width*0.05, 14 + MediaQuery.of(context).padding.bottom),
                  decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE3E6F0)))),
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
      if(kicker != null) Text(tr(kicker),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
      if(kicker != null) const SizedBox(height: 2,),
      Text(tr(title),maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, size),height: 1.12,letterSpacing: -0.5),),
      if(subtitle != null) const SizedBox(height: 4,),
      if(subtitle != null) Text(tr(subtitle),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14)),),
    ],
  );
}

Widget _iconButton(String svg,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: SizedBox(
      height: 34,width: 34,
      child: Center(child: SvgPicture.asset(svg,height: 22,)),
    ),
  );
}