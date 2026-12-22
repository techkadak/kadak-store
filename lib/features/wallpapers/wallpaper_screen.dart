import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/configuration/app_config.dart';
import '../../shared/providers/app_providers.dart';

/// Wallpaper Backgrounds — 12 bundled faceless/abstract wallpapers.
/// Preview bada dikhta hai, favourite restart ke baad bhi rehta hai.
class WallpaperScreen extends ConsumerStatefulWidget {
  const WallpaperScreen({super.key});

  @override
  ConsumerState<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends ConsumerState<WallpaperScreen> {
  Set<String> _favourites = {};
  bool _onlyFavourites = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await ref.read(preferencesProvider.future);
    if (mounted) setState(() => _favourites = prefs.wallpaperFavourites);
  }

  Future<void> _toggle(String asset) async {
    final next = {..._favourites};
    if (!next.remove(asset)) next.add(asset);
    setState(() => _favourites = next);
    final prefs = await ref.read(preferencesProvider.future);
    await prefs.setWallpaperFavourites(next);
  }

  void _preview(String asset) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Stack(
          children: [
            Image.asset(asset, fit: BoxFit.cover),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                tooltip: 'Band karo',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final all = [for (var i = 1; i <= 12; i++) KadakAssets.wallpaper(i)];
    final shown = _onlyFavourites
        ? all.where(_favourites.contains).toList()
        : all;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallpaper Backgrounds'),
        actions: [
          IconButton(
            tooltip: _onlyFavourites ? 'Saare dikhao' : 'Sirf favourite',
            onPressed: () => setState(() => _onlyFavourites = !_onlyFavourites),
            icon: Icon(
              _onlyFavourites ? Icons.favorite : Icons.favorite_border,
              color: _onlyFavourites ? tokens.accent : null,
            ),
          ),
        ],
      ),
      body: shown.isEmpty
          ? Center(
              child: Text(
                'Abhi koi favourite wallpaper nahi hai.',
                style: TextStyle(color: tokens.textSecondary),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.56,
              ),
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final asset = shown[i];
                final favourite = _favourites.contains(asset);
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _preview(asset),
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            asset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                ColoredBox(color: tokens.surface),
                          ),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: IconButton(
                            tooltip: favourite
                                ? 'Favourite se hatao'
                                : 'Favourite karo',
                            onPressed: () => _toggle(asset),
                            icon: Icon(
                              favourite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: favourite ? tokens.accent : Colors.white,
                              shadows: const [
                                Shadow(color: Colors.black54, blurRadius: 6),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
