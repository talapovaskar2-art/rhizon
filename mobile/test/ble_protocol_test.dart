import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhizon/core/ble_protocol.dart';

void main() {
  test('ATT MTU fragments preserve full acknowledged status, including UTF8', () {
    final decoder = BleJsonDecoder();
    final bytes = utf8.encode(
      '${jsonEncode({'active': true, 'temperature': 23.5, 'moisture': null, 'camera': 'подготовка'})}\n',
    );
    final frames = <Map<String, dynamic>>[];
    for (var i = 0; i < bytes.length; i += 20) {
      frames.addAll(
        decoder.add(
          bytes.sublist(i, i + 20 > bytes.length ? bytes.length : i + 20),
        ),
      );
    }
    expect(frames.length, 1);
    expect(frames.single['active'], true);
    expect(frames.single['temperature'], 23.5);
    expect(frames.single['moisture'], null);
    expect(frames.single['camera'], 'подготовка');
  });
  test('Oversized peer data cannot retain an unbounded buffer', () {
    final decoder = BleJsonDecoder();
    expect(() => decoder.add(List.filled(4097, 65)), throwsFormatException);
    expect(
      decoder.add(utf8.encode('{"active":false}\n')).single['active'],
      false,
    );
  });
}
