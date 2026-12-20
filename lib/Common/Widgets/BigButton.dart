import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

class BigButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? svg;
  final bool outlined;
  final String? trailingSvg;
  const BigButton({super.key,required this.label,required this.color,required this.onTap,this.icon,this.svg,this.outlined = false,this.trailingSvg});

  @override
  Widget build(BuildContext context) {
    bool disabled = onTap == null;
    Color bg = outlined ? Colors.white : (disabled ? const Color(0xFFEDEFF5) : color);
    Color fg = outlined ? color : (disabled ? const Color(0xFF6B7080) : Colors.white);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        height: 56,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg,borderRadius: BorderRadius.zero,border: outlined ? Border.all(color: const Color(0xFFD0D4E4)) : null),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if(svg != null) SvgPicture.asset(svg!,height: 18,colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),),
            if(icon != null && svg == null) Icon(icon,color: fg,size: Responsive.icon(context, 19),),
            if(icon != null || svg != null) const SizedBox(width: 8,),
            Text(tr(label),style: TextStyle(fontFamily: Fonts.urbanist,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
            if(trailingSvg != null && !disabled) const SizedBox(width: 10,),
            if(trailingSvg != null && !disabled) SvgPicture.asset(trailingSvg!,height: 18,colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),),
          ],
        ),
      ),
    );
  }
}
