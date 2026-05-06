import 'package:flutter/material.dart';

class XecuoiaLogo extends StatelessWidget {
  final double width;

  const XecuoiaLogo({super.key, this.width = 220});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/xecuoia.png',
      width: width,
      fit: BoxFit.contain,
    );
  }
}
