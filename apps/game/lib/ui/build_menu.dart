import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simulation/simulation.dart';

import '../state/providers.dart';
import 'theme.dart';

/// Menú de construcción. Fuera del modo construcción, un botón por edificio con su coste.
/// Dentro, la vista previa sigue el centro de la pantalla (arrastra el mapa para moverla)
/// y se confirma o cancela con los botones.
class BuildMenu extends ConsumerWidget {
  const BuildMenu({super.key});

  static const _names = {BuildingKind.house: 'Casa'};
  static const _icons = {BuildingKind.house: 'assets/images/buildings/blue/house_1.png'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameProvider);
    final placement = ref.watch(placementProvider);
    final summary = ref.watch(summaryProvider);

    if (placement.active) {
      final check = placement.check;
      final message = switch (check) {
        Placement.ok => 'Arrastra el mapa para elegir el sitio',
        Placement.blocked => 'No se puede construir aquí',
        Placement.tooExpensive => 'No hay recursos suficientes',
        Placement.unknownBuilding || null => '',
      };
      return Panel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(message, style: check == Placement.ok ? hudSmall : hudLabel.copyWith(color: const Color(0xFFFF9C8A))),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  onPressed: () {
                    game.setPlacement(null);
                    ref.read(placementProvider.notifier).cancel();
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('Cancelar'),
                  style: TextButton.styleFrom(foregroundColor: hudText),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: check == Placement.ok
                      ? () {
                          if (game.confirmPlacement()) ref.read(placementProvider.notifier).cancel();
                        }
                      : null,
                  icon: const Icon(Icons.check),
                  label: const Text('Construir aquí'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF3F8F4A)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Panel(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final entry in game.balance.buildings.entries)
            _BuildButton(
              name: _names[entry.key] ?? entry.key.name,
              icon: _icons[entry.key]!,
              cost: entry.value.cost,
              affordable: entry.value.cost.entries.every((c) => (summary.stock[c.key] ?? 0) >= c.value),
              onPressed: () {
                game.setPlacement(entry.key);
                ref.read(placementProvider.notifier).start(entry.key);
              },
            ),
        ],
      ),
    );
  }
}

class _BuildButton extends StatelessWidget {
  const _BuildButton({
    required this.name,
    required this.icon,
    required this.cost,
    required this.affordable,
    required this.onPressed,
  });

  final String name;
  final String icon;
  final Map<Resource, int> cost;
  final bool affordable;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Opacity(
          opacity: affordable ? 1 : 0.5,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(icon, height: 56, filterQuality: FilterQuality.none),
              Text(name, style: hudLabel),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in cost.entries) ...[
                    ResourceIcon(c.key, size: 22),
                    Text('${c.value}', style: hudSmall.copyWith(color: affordable ? hudText : const Color(0xFFFF9C8A))),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
