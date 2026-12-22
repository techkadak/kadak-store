import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/utilities/format.dart';
import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';

/// Kadak Cleaner — sirf apni app cache, asal size, confirm ke baad delete.
/// User ki photo/video/document kabhi nahi chhuta.
class CleanerScreen extends ConsumerStatefulWidget {
  const CleanerScreen({super.key});

  @override
  ConsumerState<CleanerScreen> createState() => _CleanerScreenState();
}

class _CleanerScreenState extends ConsumerState<CleanerScreen> {
  int? _cacheBytes;
  bool _busy = false;

  Future<int> _dirSize(Directory dir) async {
    var total = 0;
    if (!await dir.exists()) return 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {}
      }
    }
    return total;
  }

  Future<void> _scan() async {
    setState(() => _busy = true);
    final dir = await getApplicationCacheDirectory();
    final size = await _dirSize(dir);
    if (mounted) {
      setState(() {
        _cacheBytes = size;
        _busy = false;
      });
    }
  }

  Future<void> _clear() async {
    final dir = await getApplicationCacheDirectory();
    if (await dir.exists()) {
      await for (final entity in dir.list()) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    }
    await _scan();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KadakSpacing.screenInset),
          children: [
            Text('Kadak Cleaner', style: text.headlineSmall),
            const SizedBox(height: KadakSpacing.sm),
            Text(
              'Sirf Kadak Store ki apni cache saaf hoti hai. '
              'Tumhari photo, video ya document kabhi delete nahi hote.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: KadakSpacing.xl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(KadakSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('App Cache', style: text.titleMedium),
                    const SizedBox(height: KadakSpacing.sm),
                    Text(
                      _cacheBytes == null
                          ? 'Scan karke asal size dekho'
                          : formatBytes(_cacheBytes),
                      style: text.displaySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: KadakSpacing.lg),
            FilledButton.icon(
              onPressed: _busy ? null : _scan,
              icon: const Icon(Icons.search),
              label: Text(_busy ? 'Scan ho raha hai…' : 'Scan Karo'),
            ),
            const SizedBox(height: KadakSpacing.md),
            OutlinedButton.icon(
              onPressed: (_busy || (_cacheBytes ?? 0) == 0)
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Cache saaf karein?'),
                          content: Text(
                            '${formatBytes(_cacheBytes)} cache delete hoga. '
                            'App dobara khulne par zaroori cheezein phir ban jayengi.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Nahi'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Haan, saaf karo'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await _clear();
                    },
              icon: Icon(Icons.cleaning_services, color: tokens.error),
              label: const Text('Cache Saaf Karo'),
            ),
          ],
        ),
      ),
    );
  }
}
