/// Generador de números aleatorios con semilla, igual en todas las plataformas
/// (`dart:math` Random puede variar entre la VM y la web). Algoritmo: xorshift32.
class Rng {
  Rng(int seed) : _state = seed == 0 ? 0x9E3779B9 : seed & 0xFFFFFFFF;

  int _state;

  int _next() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x & 0xFFFFFFFF;
    return _state;
  }

  /// Entero en [0, max).
  int nextInt(int max) => _next() % max;

  /// Decimal en [0, 1).
  double nextDouble() => _next() / 4294967296.0;
}
