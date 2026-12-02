import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// The academy's icon, cut from the logo without the name underneath, which
/// would be unreadable at this size. It keeps its own colours.
class BrandLogo extends StatelessWidget {
  const BrandLogo({this.height = 32, super.key});

  static const String asset = 'assets/images/logo_mark.png';

  /// Width divided by height of the image file.
  static const double _aspectRatio = 359 / 240;

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      // Holds the space while the image loads, so nothing jumps.
      width: height * _aspectRatio,
      filterQuality: FilterQuality.medium,
      semanticLabel: AppLocalizations.of(context).appName,
    );
  }
}
