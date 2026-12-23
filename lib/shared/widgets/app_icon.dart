import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../design_system/tokens/kadak_tokens.dart';
import '../models/catalog_app.dart';

/// Asal official app icon. Icon na mile toh emoji fallback —
/// developer ki profile photo kabhi icon nahi banti.
class AppIcon extends StatelessWidget {
  const AppIcon({
    super.key,
    required this.app,
    required this.tokens,
    this.size = 56,
  });

  final CatalogApp app;
  final KadakTokens tokens;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Text(app.emoji, style: TextStyle(fontSize: size * 0.45)),
    );
    final url = app.iconUrl;
    if (url == null) return fallback;
    final image = url.toLowerCase().endsWith('.svg')
        ? SvgPicture.network(
            url,
            width: size,
            height: size,
            placeholderBuilder: (_) => fallback,
          )
        : CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, _) => fallback,
            errorWidget: (_, _, _) => fallback,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: SizedBox(width: size, height: size, child: image),
    );
  }
}
