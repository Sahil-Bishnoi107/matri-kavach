import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// the app's text sizes: 16 for titles, 14 for body, 12 for small print, 20 only for the one name at the top of a page
class AppText{
  static TextStyle heading(BuildContext context,{Color color = const Color(0xFF2E3790)}){
    return TextStyle(fontFamily: Fonts.outfit,color: color,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20),height: 1.2);
  }

  static TextStyle title(BuildContext context,{Color color = const Color(0xFF1B1F4B),FontWeight weight = FontWeight.w600}){
    return TextStyle(fontFamily: Fonts.outfit,color: color,fontWeight: weight,fontSize: Responsive.font(context, 16));
  }

  static TextStyle body(BuildContext context,{Color color = const Color(0xFF1B1F4B),FontWeight weight = FontWeight.w600}){
    return TextStyle(fontFamily: Fonts.nunito,color: color,fontWeight: weight,fontSize: Responsive.font(context, 14));
  }

  static TextStyle small(BuildContext context,{Color color = const Color(0xFF6B7080),FontWeight weight = FontWeight.w600}){
    return TextStyle(fontFamily: Fonts.nunito,color: color,fontWeight: weight,fontSize: Responsive.font(context, 12));
  }

  // section headings like "ON THE WAY"
  static TextStyle label(BuildContext context,{Color color = const Color(0xFF6B7080)}){
    return TextStyle(fontFamily: Fonts.nunito,color: color,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.1);
  }
}
