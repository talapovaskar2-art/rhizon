import 'dart:convert';

/// Nordic UART notifications can split JSON into default-MTU 20-byte packets.
/// Newlines terminate records; a partial packet is never presented as a reading.
class BleJsonDecoder {
  final List<int> _pending = [];
  void reset() => _pending.clear();
  List<Map<String, dynamic>> add(List<int> bytes) {
    _pending.addAll(bytes);
    if (_pending.length > 4096) {
      reset();
      throw const FormatException('BLE frame exceeds 4096 bytes');
    }
    final result = <Map<String, dynamic>>[];
    var newline = _pending.indexOf(10);
    while (newline >= 0) {
      final frame = _pending.sublist(0, newline);
      _pending.removeRange(0, newline + 1);
      if (frame.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(frame));
        if (decoded is Map<String, dynamic> && decoded['active'] is bool) {
          result.add(decoded);
        }
      }
      newline = _pending.indexOf(10);
    }
    return result;
  }
}
