import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import 'build_menu.dart';
import 'jobs_panel.dart';
import 'resource_bar.dart';

/// Pantalla de juego: el mundo de Flame con la interfaz de Flutter encima.
///
/// La cámara se controla aquí con gestos de Flutter: arrastrar para mover, pellizcar o la
/// rueda del ratón para el zoom. (En la fase 2 no hay toques sobre unidades: el control
/// es indirecto.)
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, this.showManagement = true, this.extraOverlay});

  /// Paneles de gestión (oficios, construcción). La prueba de rendimiento los oculta.
  final bool showManagement;
  final Widget? extraOverlay;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

Vector2 _v(Offset o) => Vector2(o.dx, o.dy);

class _GameScreenState extends ConsumerState<GameScreen> {
  double _lastScale = 1;

  @override
  void initState() {
    super.initState();
    final game = ref.read(gameProvider);
    game.onSummary = (s) => ref.read(summaryProvider.notifier).publish(s);
    game.onPlacement = (p) => ref.read(placementProvider.notifier).report(p);
  }

  @override
  Widget build(BuildContext context) {
    final game = ref.watch(gameProvider);
    return Scaffold(
      body: Stack(
        children: [
          Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent) {
                game.zoomBy(event.scrollDelta.dy > 0 ? 0.9 : 1.1, _v(event.localPosition));
              }
            },
            child: GestureDetector(
              onScaleStart: (_) => _lastScale = 1,
              onScaleUpdate: (d) {
                game.panBy(_v(d.focalPointDelta));
                if (d.scale != 1) {
                  game.zoomBy(d.scale / _lastScale, _v(d.localFocalPoint));
                  _lastScale = d.scale;
                }
              },
              child: GameWidget(game: game),
            ),
          ),
          const SafeArea(child: Align(alignment: Alignment.topLeft, child: Padding(padding: EdgeInsets.all(12), child: ResourceBar()))),
          if (widget.showManagement) ...[
            const SafeArea(child: Align(alignment: Alignment.bottomLeft, child: Padding(padding: EdgeInsets.all(12), child: JobsPanel()))),
            const SafeArea(child: Align(alignment: Alignment.bottomRight, child: Padding(padding: EdgeInsets.all(12), child: BuildMenu()))),
            const _CenterMarker(),
          ],
          ?widget.extraOverlay,
        ],
      ),
    );
  }
}

/// Cruz en el centro de la pantalla mientras se coloca un edificio.
class _CenterMarker extends ConsumerWidget {
  const _CenterMarker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(placementProvider).active) return const SizedBox.shrink();
    return const IgnorePointer(child: Center(child: Icon(Icons.add, color: Color(0xCCFFFFFF), size: 28)));
  }
}
