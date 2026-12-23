import 'package:flutter/material.dart';

import '../../../design_system/tokens/kadak_tokens.dart';

class KadakSearchBar extends StatelessWidget {
  const KadakSearchBar({
    super.key,
    required this.controller,
    required this.tokens,
    required this.onChanged,
    this.hint = 'App ya category search karo',
    this.autofocus = false,
  });

  final TextEditingController controller;
  final KadakTokens tokens;
  final ValueChanged<String> onChanged;
  final String hint;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      autofocus: autofocus,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search, color: tokens.accent),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
      ),
    );
  }
}
