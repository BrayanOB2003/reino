import 'dart:math' as math;
import 'dart:typed_data';

import '../core/cell.dart';
import '../map/tile_grid.dart';

/// A* sobre la cuadrícula, en 8 direcciones y sin cortar esquinas (no se pasa en
/// diagonal entre dos celdas bloqueadas). Heurística octil.
///
/// Reutiliza sus arreglos entre búsquedas para no crear basura con cientos de unidades.
class AStar {
  AStar(this.grid)
      : _g = Float64List(grid.width * grid.height),
        _parent = Int32List(grid.width * grid.height),
        _stamp = Int32List(grid.width * grid.height),
        _closed = Int32List(grid.width * grid.height);

  final TileGrid grid;
  final Float64List _g;
  final Int32List _parent;
  final Int32List _stamp; // búsqueda en la que se tocó la celda
  final Int32List _closed; // búsqueda en la que se cerró la celda
  int _search = 0;

  /// Celdas expandidas en la última búsqueda (para medir rendimiento).
  int lastExpanded = 0;

  static const _diag = math.sqrt2;
  static const _dirs = [
    (1, 0), (-1, 0), (0, 1), (0, -1), //
    (1, 1), (1, -1), (-1, 1), (-1, -1),
  ];

  /// Camino de [from] a [to] (ambas incluidas), o `null` si no se puede llegar.
  List<Cell>? findPath(Cell from, Cell to) {
    if (!grid.isWalkableCell(to) || !grid.isWalkableCell(from)) return null;
    if (from == to) return [from];
    final w = grid.width;
    _search++;
    lastExpanded = 0;
    final start = from.y * w + from.x;
    final goal = to.y * w + to.x;
    final open = _Heap();

    _touch(start, 0, -1);
    open.push(start, _h(from.x, from.y, to));

    while (open.isNotEmpty) {
      final current = open.pop();
      if (_closed[current] == _search) continue;
      _closed[current] = _search;
      lastExpanded++;
      if (current == goal) return _build(goal);

      final cx = current % w;
      final cy = current ~/ w;
      for (final (dx, dy) in _dirs) {
        final nx = cx + dx;
        final ny = cy + dy;
        if (!grid.isWalkable(nx, ny)) continue;
        final diagonal = dx != 0 && dy != 0;
        if (diagonal && (!grid.isWalkable(cx + dx, cy) || !grid.isWalkable(cx, cy + dy))) continue;
        final next = ny * w + nx;
        if (_closed[next] == _search) continue;
        final cost = _g[current] + (diagonal ? _diag : 1.0);
        if (_stamp[next] != _search || cost < _g[next]) {
          _touch(next, cost, current);
          open.push(next, cost + _h(nx, ny, to));
        }
      }
    }
    return null;
  }

  void _touch(int i, double g, int parent) {
    _stamp[i] = _search;
    _g[i] = g;
    _parent[i] = parent;
  }

  double _h(int x, int y, Cell to) {
    final dx = (x - to.x).abs();
    final dy = (y - to.y).abs();
    return (dx + dy) + (_diag - 2) * math.min(dx, dy);
  }

  List<Cell> _build(int goal) {
    final w = grid.width;
    final cells = <Cell>[];
    for (var i = goal; i != -1; i = _parent[i]) {
      cells.add(Cell(i % w, i ~/ w));
    }
    return cells.reversed.toList();
  }

  /// Quita puntos intermedios cuando hay línea recta libre entre ellos, para que las
  /// unidades no caminen en zigzag de celda en celda.
  List<Cell> smooth(List<Cell> path) {
    if (path.length <= 2) return path;
    final out = [path.first];
    var anchor = 0;
    for (var i = 2; i < path.length; i++) {
      if (!hasLineOfSight(path[anchor], path[i])) {
        out.add(path[i - 1]);
        anchor = i - 1;
      }
    }
    out.add(path.last);
    return out;
  }

  /// ¿Se puede ir en línea recta del centro de [a] al de [b] sin pisar celdas bloqueadas
  /// ni rozar esquinas? (Recorre todas las celdas que toca el segmento.)
  bool hasLineOfSight(Cell a, Cell b) {
    var x = a.x, y = a.y;
    final dx = (b.x - a.x).abs(), dy = (b.y - a.y).abs();
    final sx = b.x > a.x ? 1 : -1, sy = b.y > a.y ? 1 : -1;
    var ix = 0, iy = 0;
    while (ix < dx || iy < dy) {
      // ¿Qué borde cruza antes el segmento: el vertical o el horizontal?
      final d = (1 + 2 * ix) * dy - (1 + 2 * iy) * dx;
      if (d == 0) {
        // pasa justo por una esquina: tienen que estar libres las dos celdas que roza
        if (!grid.isWalkable(x + sx, y) || !grid.isWalkable(x, y + sy)) return false;
        x += sx;
        y += sy;
        ix++;
        iy++;
      } else if (d < 0) {
        x += sx;
        ix++;
      } else {
        y += sy;
        iy++;
      }
      if (!grid.isWalkable(x, y)) return false;
    }
    return true;
  }
}

/// Montículo binario de mínimos (índice de celda, prioridad).
class _Heap {
  final _items = <int>[];
  final _prio = <double>[];

  bool get isNotEmpty => _items.isNotEmpty;

  void push(int item, double prio) {
    _items.add(item);
    _prio.add(prio);
    var i = _items.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_prio[p] <= _prio[i]) break;
      _swap(i, p);
      i = p;
    }
  }

  int pop() {
    final top = _items.first;
    final lastItem = _items.removeLast();
    final lastPrio = _prio.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = lastItem;
      _prio[0] = lastPrio;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _items.length && _prio[l] < _prio[m]) m = l;
        if (r < _items.length && _prio[r] < _prio[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final t = _items[a];
    _items[a] = _items[b];
    _items[b] = t;
    final p = _prio[a];
    _prio[a] = _prio[b];
    _prio[b] = p;
  }
}
