import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simulation/simulation.dart';

import '../state/providers.dart';
import 'theme.dart';

/// Barra superior: recursos (con los iconos del pack) y población actual / máxima.
class ResourceBar extends ConsumerWidget {
  const ResourceBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(summaryProvider);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in Resource.values) ...[
            ResourceIcon(r, size: 36),
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 14),
              child: Text('${summary.stock[r] ?? 0}', style: hudNumber),
            ),
          ],
          const Icon(Icons.groups, color: hudText, size: 26),
          const SizedBox(width: 6),
          Text('${summary.population}/${summary.populationCap}', style: hudNumber),
        ],
      ),
    );
  }
}
