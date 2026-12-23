import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

class KadakBadge extends StatelessWidget {
  const KadakBadge({
    super.key,
    required this.label,
    required this.tokens,
    this.filled = false,
  });

  final String label;
  final KadakTokens tokens;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: filled ? tokens.accent : tokens.surfaceRaised,
        borderRadius: tokens.buttonBorderRadius,
        border: filled
            ? null
            : Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: filled ? tokens.onAccent : tokens.textSecondary,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class NewTodayBadge extends StatelessWidget {
  const NewTodayBadge({super.key, required this.tokens});
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) =>
      KadakBadge(label: 'NEW TODAY', tokens: tokens, filled: true);
}

/// Rank badge — 1 gold, 2 silver, 3 bronze, baki compact number.
class RankingBadge extends StatelessWidget {
  const RankingBadge({super.key, required this.rank, required this.tokens});

  final int rank;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (rank) {
      1 => (const Color(0xFFF5C542), const Color(0xFF3A2A00), '🥇 #1'),
      2 => (const Color(0xFFC9CED6), const Color(0xFF2A2E35), '🥈 #2'),
      3 => (const Color(0xFFD08A4E), const Color(0xFF331C08), '🥉 #3'),
      _ => (tokens.surfaceRaised, tokens.textSecondary, '#$rank'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: tokens.buttonBorderRadius,
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Rank movement — asal snapshot se; data na ho toh kuch nahi dikhta.
class RankMovementIndicator extends StatelessWidget {
  const RankMovementIndicator({
    super.key,
    required this.movement,
    required this.isNewEntry,
    required this.tokens,
  });

  final int? movement;
  final bool isNewEntry;
  final KadakTokens tokens;

  @override
  Widget build(BuildContext context) {
    if (isNewEntry) {
      return KadakBadge(label: 'NEW Entry', tokens: tokens, filled: true);
    }
    final m = movement;
    if (m == null) return const SizedBox.shrink();
    if (m == 0) {
      return Text(
        '— Unchanged',
        style: TextStyle(color: tokens.textMuted, fontSize: 11),
      );
    }
    final rising = m > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          rising ? Icons.arrow_upward : Icons.arrow_downward,
          size: 13,
          color: rising ? tokens.success : tokens.error,
        ),
        Text(
          rising ? ' Rising $m' : ' Falling ${-m}',
          style: TextStyle(
            color: rising ? tokens.success : tokens.error,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
