import 'package:flutter/cupertino.dart';

class Design {
  // Colors
  static const Color background = Color(0xFF000000);
  static const Color card = Color(0xFF0C0C0C);
  static const Color cardOutline = Color(0xFF1C1C1C);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFF8C8C8C);
  static const Color dimRed = Color(0xFF6B3333);

  // Spacing scale (base-4)
  static const double xs = 4;
  static const double s = 6;
  static const double m = 8;
  static const double l = 10;
  static const double xl = 12;

  static const BorderSide hairline = BorderSide(color: cardOutline, width: 0.5);

  // Typography per spec
  static const TextStyle content = TextStyle(
    color: primaryText,
    fontSize: 18,
    height: 1.1,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w300,
  );

  static const TextStyle title = TextStyle(
    color: primaryText,
    fontSize: 15,
    fontWeight: FontWeight.w300,
  );

  static const TextStyle body = TextStyle(
    color: secondaryText,
    fontSize: 14,
    fontWeight: FontWeight.w300,
  );

  static const TextStyle action = TextStyle(
    color: primaryText,
    fontSize: 13,
    fontWeight: FontWeight.w300,
  );
}
