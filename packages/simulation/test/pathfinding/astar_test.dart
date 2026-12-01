import 'package:simulation/simulation.dart';
import 'package:test/test.dart';

void main() {
  test('camino recto sin obstáculos', () {
    final astar = AStar(TileGrid.fromAscii(['.....']));
    expect(astar.findPath(const Cell(0, 0), const Cell(4, 0)), hasLength(5));
  });

  test('rodea un muro por el hueco', () {
    final grid = TileGrid.fromAscii([
      '..#..',
      '..#..',
      '.....',
    ]);
    final path = AStar(grid).findPath(const Cell(0, 0), const Cell(4, 0))!;
    expect(path.every(grid.isWalkableCell), isTrue);
    expect(path, contains(const Cell(2, 2)));
  });

  test('devuelve null si no hay camino', () {
    final grid = TileGrid.fromAscii(['..#..', '..#..']);
    expect(AStar(grid).findPath(const Cell(0, 0), const Cell(4, 0)), isNull);
  });

  test('no corta esquinas en diagonal entre dos bloqueos', () {
    final grid = TileGrid.fromAscii([
      '.#',
      '#.',
    ]);
    expect(AStar(grid).findPath(const Cell(0, 0), const Cell(1, 1)), isNull);
  });

  test('usa diagonales: el camino es el más corto', () {
    final path = AStar(TileGrid.fromAscii(['....', '....', '....', '....'])).findPath(const Cell(0, 0), const Cell(3, 3))!;
    expect(path, hasLength(4)); // 3 pasos en diagonal
  });

  test('el suavizado quita puntos en línea recta pero no atraviesa muros', () {
    final grid = TileGrid.fromAscii([
      '.....',
      '.###.',
      '.....',
    ]);
    final astar = AStar(grid);
    final path = astar.findPath(const Cell(0, 0), const Cell(4, 2))!;
    final smooth = astar.smooth(path);
    expect(smooth.length, lessThan(path.length));
    for (var i = 0; i < smooth.length - 1; i++) {
      expect(astar.hasLineOfSight(smooth[i], smooth[i + 1]), isTrue);
    }
    expect(astar.hasLineOfSight(const Cell(0, 0), const Cell(4, 2)), isFalse);
  });

  test('reutiliza memoria entre búsquedas sin mezclar resultados', () {
    final grid = TileGrid.fromAscii(['.....', '.###.', '.....']);
    final astar = AStar(grid);
    for (var i = 0; i < 50; i++) {
      expect(astar.findPath(const Cell(0, 0), const Cell(4, 0)), hasLength(5));
      expect(astar.findPath(const Cell(0, 2), const Cell(4, 2)), hasLength(5));
    }
  });
}
