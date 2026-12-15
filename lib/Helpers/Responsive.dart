import 'package:flutter/widgets.dart';

class Responsive {
  static double scale(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return (width / 400).clamp(0.85, 1.15);
  }

  static double font(BuildContext context, double size) {
    return size * scale(context);
  }

  static double icon(BuildContext context, double size) {
    return size * scale(context);
  }
}
