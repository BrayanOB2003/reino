import 'dart:convert';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/services.dart';

/// Lee `assets/animations.json` (el mismo que usa el visor de sprites) y crea las
/// animaciones de Flame, para no repetir en el código tamaños ni número de fotogramas.
///
/// Regla por defecto: si el ancho es múltiplo del alto, es una tira de fotogramas
/// cuadrados; si no, una imagen fija. Las reglas del JSON se aplican en orden.
class AnimationCatalog {
  AnimationCatalog._(this._images, this._rules, this.defaultFps);

  final Images _images;
  final List<_Rule> _rules;
  final double defaultFps;

  static Future<AnimationCatalog> load(Images images, {AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString('assets/data/animations.json');
    final json = jsonDecode(text) as Map<String, dynamic>;
    final rules = [
      for (final r in (json['rules'] as List).cast<Map<String, dynamic>>()) _Rule.fromJson(r),
    ];
    return AnimationCatalog._(images, rules, (json['defaultFps'] as num? ?? 10).toDouble());
  }

  /// Cómo cortar una imagen de [width]×[height] en [path] (relativo a `assets/images/`).
  SheetSpec specFor(String path, int width, int height) {
    String? type;
    List<int>? frame;
    double? fps;
    for (final rule in _rules) {
      if (rule.matches(path)) {
        type = rule.type ?? type;
        frame = rule.frame ?? frame;
        fps = rule.fps ?? fps;
      }
    }
    type ??= width > height && width % height == 0 ? 'strip' : 'static';
    if (type == 'static') frame = [width, height];
    frame ??= [height, height];
    return SheetSpec(
      frameWidth: frame[0],
      frameHeight: frame[1],
      columns: width ~/ frame[0],
      rows: type == 'grid' ? height ~/ frame[1] : 1,
      stepTime: 1 / (fps ?? defaultFps),
    );
  }

  /// Animación de la fila [row] de [path] (relativo a `assets/images/`).
  Future<SpriteAnimation> animation(String path, {int row = 0, bool loop = true}) async {
    final image = await _images.load(path);
    final spec = specFor(path, image.width, image.height);
    return SpriteAnimation.fromFrameData(
      image,
      SpriteAnimationData.sequenced(
        amount: spec.columns,
        stepTime: spec.stepTime,
        textureSize: Vector2(spec.frameWidth.toDouble(), spec.frameHeight.toDouble()),
        texturePosition: Vector2(0, (row * spec.frameHeight).toDouble()),
        loop: loop,
      ),
    );
  }

  /// Tamaño de un fotograma de [path] (para dimensionar componentes).
  Future<Vector2> frameSize(String path) async {
    final image = await _images.load(path);
    final spec = specFor(path, image.width, image.height);
    return Vector2(spec.frameWidth.toDouble(), spec.frameHeight.toDouble());
  }
}

class SheetSpec {
  const SheetSpec({
    required this.frameWidth,
    required this.frameHeight,
    required this.columns,
    required this.rows,
    required this.stepTime,
  });

  final int frameWidth;
  final int frameHeight;
  final int columns;
  final int rows;
  final double stepTime;
}

class _Rule {
  _Rule(String match, this.type, this.frame, this.fps) : _pattern = match.split('/');

  factory _Rule.fromJson(Map<String, dynamic> json) => _Rule(
        json['match'] as String,
        json['type'] as String?,
        (json['frame'] as List?)?.cast<int>(),
        (json['fps'] as num?)?.toDouble(),
      );

  final List<String> _pattern;
  final String? type;
  final List<int>? frame;
  final double? fps;

  /// `*` = cualquier texto dentro de un nivel de carpeta, `**` = cualquier ruta (igual que
  /// en el visor).
  bool matches(String path) => _matchSegments(_pattern, 0, path.split('/'), 0);

  static bool _matchSegments(List<String> pat, int pi, List<String> parts, int si) {
    if (pi == pat.length) return si == parts.length;
    if (pat[pi] == '**') {
      for (var k = si; k <= parts.length; k++) {
        if (_matchSegments(pat, pi + 1, parts, k)) return true;
      }
      return false;
    }
    if (si == parts.length) return false;
    return _matchWildcard(pat[pi], parts[si]) && _matchSegments(pat, pi + 1, parts, si + 1);
  }

  static bool _matchWildcard(String pattern, String text) {
    final pieces = pattern.split('*');
    if (pieces.length == 1) return pattern == text;
    if (!text.startsWith(pieces.first) || !text.endsWith(pieces.last)) return false;
    var pos = pieces.first.length;
    final end = text.length - pieces.last.length;
    if (end < pos) return false;
    for (final piece in pieces.sublist(1, pieces.length - 1)) {
      final i = text.indexOf(piece, pos);
      if (i < 0 || i + piece.length > end) return false;
      pos = i + piece.length;
    }
    return true;
  }
}
