import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// Light blue band behind a page title, with the logo shapes in its corner. Used as PageFrame's background.
class PageBand extends StatelessWidget {
  final double bandHeight;
  final double shapesHeight;
  const PageBand({super.key,required this.bandHeight,required this.shapesHeight});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        height: bandHeight,width: double.infinity,
        color: const Color(0xFFECEFFD),
        alignment: Alignment.bottomRight,
        child: SvgPicture.asset("assets/svg/form_band.svg",height: shapesHeight,),
      ),
    );
  }
}