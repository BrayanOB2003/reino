import '../core/tile_pos.dart';
import 'resource.dart';

/// Tipos de fuente de recursos.
enum NodeKind {
  /// Da madera; al agotarse queda como tocón y vuelve a crecer.
  tree(Resource.wood),

  /// Da oro; es finito: al agotarse desaparece.
  gold(Resource.gold),

  /// Pasta por la pradera; al empezar a trabajarla se sacrifica y da carne.
  sheep(Resource.meat);

  const NodeKind(this.resource);
  final Resource resource;
}

/// Una fuente de recursos en el mapa: árbol, piedra de oro u oveja.
class ResourceNode {
  ResourceNode({required this.id, required this.kind, required this.pos, required this.maxAmount})
      : amount = maxAmount;

  final int id;
  final NodeKind kind;

  /// Posición en tiles (las ovejas se mueven; árboles y oro, no).
  TilePos pos;
  final int maxAmount;
  int amount;

  /// Peón que trabaja en cada lado: [0] izquierda, [1] derecha.
  final List<int?> slots = [null, null];

  // --- árboles ---
  double regrowTimer = 0;

  // --- ovejas ---
  bool slaughtered = false;
  TilePos? wanderTarget;
  bool facingLeft = false;

  /// Ya no existe en el mapa (oro agotado u oveja consumida).
  bool removed = false;

  Resource get resource => kind.resource;
  bool get isEmpty => amount <= 0;

  /// ¿Se puede trabajar ahora mismo?
  bool get available => !removed && !isEmpty;

  /// La oveja camina si no está reservada ni sacrificada.
  bool get isMoving => kind == NodeKind.sheep && !slaughtered && wanderTarget != null && slots.every((s) => s == null);

  int? freeSlot() {
    if (slots[0] == null) return 0;
    if (slots[1] == null) return 1;
    return null;
  }

  void release(int pawnId) {
    for (var i = 0; i < slots.length; i++) {
      if (slots[i] == pawnId) slots[i] = null;
    }
  }
}
