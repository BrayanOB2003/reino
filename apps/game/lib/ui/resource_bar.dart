import 'package:flutter/material.dart';
import 'package:simulation/simulation.dart';

import '../reino_game.dart';

/// Barra de recursos (widgets de Flutter sobre el juego), con los iconos del pack.
///
/// Usa un ValueNotifier provisional; la decisión Riverpod vs Bloc es de la fase 2.
class ResourceBar extends StatelessWidget {
  const ResourceBar({super.key, required this.game});

  final ReinoGame game;

  static const _icons = {
    Resource.wood: 'assets/images/resources/wood/wood_resource.png',
    Resource.gold: 'assets/images/resources/gold/gold_resource.png',
    Resource.meat: 'assets/images/resources/meat/meat_resource.png',
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xCC2B2118), borderRadius: BorderRadius.circular(10)),
          child: ValueListenableBuilder<Map<Resource, int>>(
            valueListenable: game.stock,
            builder: (context, stock, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final r in Resource.values) ...[
                  _icon(r),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Text(
                      '${stock[r]}',
                      style: const TextStyle(color: Color(0xFFFFF8EA), fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _icon(Resource r) {
    // El icono de oro es una imagen de 128 px con el dibujo de 24 px en el centro: se amplía
    // y se recorta para que se vea del mismo tamaño que los otros.
    final big = r == Resource.gold;
    final side = big ? 192.0 : 40.0;
    return SizedBox(
      width: 40,
      height: 40,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: side,
          maxHeight: side,
          child: Image.asset(_icons[r]!, width: side, height: side, filterQuality: FilterQuality.none),
        ),
      ),
    );
  }
}
