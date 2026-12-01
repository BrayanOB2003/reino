import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simulation/simulation.dart';

import '../state/providers.dart';
import 'theme.dart';

/// Panel de oficios: el jugador decide cuántos peones recolectan cada recurso con +/−.
/// Los que no tienen oficio construyen las obras (o esperan si no hay).
class JobsPanel extends ConsumerWidget {
  const JobsPanel({super.key});

  static const _names = {Job.woodcutter: 'Leñadores', Job.miner: 'Mineros', Job.shepherd: 'Pastores'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(summaryProvider);
    final game = ref.watch(gameProvider);
    final free = summary.builders;

    return Panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final job in Job.assignable)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ResourceIcon(job.gathers!, size: 30),
                  const SizedBox(width: 6),
                  SizedBox(width: 92, child: Text(_names[job]!, style: hudLabel)),
                  RoundButton(
                    icon: Icons.remove,
                    tooltip: 'Quitar uno',
                    onPressed: (summary.jobTargets[job] ?? 0) > 0
                        ? () => game.sim.issue(SetJobTarget(job, summary.jobTargets[job]! - 1))
                        : null,
                  ),
                  SizedBox(
                    width: 52,
                    child: Text(
                      _count(summary.jobCounts[job] ?? 0, summary.jobTargets[job] ?? 0),
                      textAlign: TextAlign.center,
                      style: hudNumber,
                    ),
                  ),
                  RoundButton(
                    icon: Icons.add,
                    tooltip: free > 0 ? 'Añadir uno' : 'No hay peones libres',
                    onPressed: free > 0
                        ? () => game.sim.issue(SetJobTarget(job, (summary.jobCounts[job] ?? 0) + 1))
                        : null,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.handyman, color: hudAccent, size: 22),
              const SizedBox(width: 8),
              Text(
                summary.sitesPending > 0
                    ? 'Constructores: $free · obras: ${summary.sitesPending}'
                    : 'Libres: $free (construyen si hay obras)',
                style: hudSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "3" si el oficio está completo; "2/3" si faltan peones para llegar a lo pedido.
  static String _count(int current, int target) => current >= target ? '$current' : '$current/$target';
}
