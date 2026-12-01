import 'package:flutter/material.dart';
import 'package:simulation/simulation.dart';

/// Colores y piezas comunes de la interfaz (paneles de madera oscura, iconos del pack).
const hudText = Color(0xFFFFF8EA);
const hudMuted = Color(0xB3FFF8EA);
const hudAccent = Color(0xFFF2C14E);
const hudPanel = Color(0xE62B2118);

const hudNumber = TextStyle(color: hudText, fontSize: 18, fontWeight: FontWeight.w700);
const hudLabel = TextStyle(color: hudText, fontSize: 15, fontWeight: FontWeight.w600);
const hudSmall = TextStyle(color: hudMuted, fontSize: 13);

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(10)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: hudPanel, borderRadius: BorderRadius.circular(12)),
        child: child,
      );
}

/// Icono de un recurso con los sprites del pack. El de oro es una imagen de 128 px con el
/// dibujo de 24 px en el centro: se amplía y se recorta para igualarlo con los otros.
class ResourceIcon extends StatelessWidget {
  const ResourceIcon(this.resource, {super.key, this.size = 32});

  final Resource resource;
  final double size;

  static const _paths = {
    Resource.wood: 'assets/images/resources/wood/wood_resource.png',
    Resource.gold: 'assets/images/resources/gold/gold_resource.png',
    Resource.meat: 'assets/images/resources/meat/meat_resource.png',
  };

  @override
  Widget build(BuildContext context) {
    final side = resource == Resource.gold ? size * 4.8 : size;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: side,
          maxHeight: side,
          child: Image.asset(_paths[resource]!, width: side, height: side, filterQuality: FilterQuality.none),
        ),
      ),
    );
  }
}

/// Botón redondo pequeño (+/−).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.onPressed, this.tooltip});

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => IconButton.filled(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFF6B4A2B),
          foregroundColor: hudText,
          disabledBackgroundColor: const Color(0x406B4A2B),
          disabledForegroundColor: const Color(0x66FFF8EA),
        ),
      );
}
