import 'dart:math' as math;

/// Posición en el mapa, en tiles (puede tener decimales mientras una unidad camina).
class TilePos {
  const TilePos(this.x, this.y);

  final double x;
  final double y;

  double distanceTo(TilePos other) => math.sqrt(math.pow(other.x - x, 2) + math.pow(other.y - y, 2));

  /// Avanza hacia [target] como mucho [step] tiles.
  TilePos moveTowards(TilePos target, double step) {
    final d = distanceTo(target);
    if (d <= step || d == 0) return target;
    return TilePos(x + (target.x - x) / d * step, y + (target.y - y) / d * step);
  }

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}
