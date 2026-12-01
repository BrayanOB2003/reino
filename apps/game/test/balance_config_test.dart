import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:simulation/simulation.dart';

void main() {
  test('balance.json del juego es válido', () {
    final json = jsonDecode(File('assets/data/balance.json').readAsStringSync()) as Map<String, dynamic>;
    final balance = Balance.fromJson(json);
    expect(balance.ticksPerSecond, greaterThan(0));
    expect(balance.carryCapacity, greaterThan(0));
  });
}
