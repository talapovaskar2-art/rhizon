import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'ble_protocol.dart';

const rhizonService = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
const rhizonRx = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
const rhizonTx = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

class RhizonBle extends ChangeNotifier {
  BluetoothDevice? device;
  BluetoothCharacteristic? _control;
  StreamSubscription<List<int>>? _values;
  StreamSubscription<BluetoothConnectionState>? _connection;
  bool searching = false, connecting = false, active = false;
  String? error;
  List<ScanResult> found = [];
  Map<String, dynamic> telemetry = {};
  DateTime? receivedAt;
  final _decoder = BleJsonDecoder();
  bool get connected => device?.isConnected ?? false;
  String get name => device?.platformName.isNotEmpty == true
      ? device!.platformName
      : 'RHIZON ESP32';

  Future<void> scan() async {
    if (searching || connecting) {
      return;
    }
    error = null;
    found = [];
    searching = true;
    notifyListeners();
    StreamSubscription<List<ScanResult>>? listener;
    try {
      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        await FlutterBluePlus.turnOn();
      }
      listener = FlutterBluePlus.onScanResults.listen((results) {
        found = results
            .where(
              (r) =>
                  r.device.platformName.toUpperCase().contains('RHIZON') ||
                  r.advertisementData.serviceUuids.any(
                    (s) => s.str128.toLowerCase() == rhizonService,
                  ),
            )
            .toList();
        notifyListeners();
      });
      await FlutterBluePlus.startScan(
        withServices: [Guid(rhizonService)],
        webOptionalServices: [Guid(rhizonService)],
        timeout: const Duration(seconds: 8),
      );
      if (!kIsWeb) {
        await Future<void>.delayed(const Duration(seconds: 8));
      }
      await FlutterBluePlus.stopScan();
      if (found.isEmpty) {
        error = 'RHIZON не найден. Проверьте питание ESP32 и BLE-прошивку.';
      }
    } catch (_) {
      error = 'Поиск Bluetooth не выполнен. Разрешите доступ, включите Bluetooth и повторите.';
    } finally {
      await listener?.cancel();
      searching = false;
      notifyListeners();
    }
  }

  Future<void> connect(BluetoothDevice target) async {
    if (connecting) {
      return;
    }
    connecting = true;
    error = null;
    notifyListeners();
    try {
      if (device != null) {
        await disconnect();
      }
      device = target;
      await target.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 15),
        mtu: null,
      );
      final services = await target.discoverServices();
      BluetoothCharacteristic? status;
      for (final service in services) {
        if (service.uuid.str128.toLowerCase() != rhizonService) {
          continue;
        }
        for (final characteristic in service.characteristics) {
          if (characteristic.uuid.str128.toLowerCase() == rhizonRx) {
            _control = characteristic;
          }
          if (characteristic.uuid.str128.toLowerCase() == rhizonTx) {
            status = characteristic;
          }
        }
      }
      if (_control == null || status == null) {
        throw StateError('RHIZON service missing');
      }
      _values = status.onValueReceived.listen(_accept);
      await status.setNotifyValue(true);
      _accept(await status.read());
      _connection = target.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          active = false;
          _control = null;
          telemetry = {};
          receivedAt = null;
          notifyListeners();
        }
      });
      await command('START');
    } catch (_) {
      await disconnect();
      error = 'Не удалось запустить ESP32. Нужна прошивка RHIZON с BLE-сервисом управления.';
    } finally {
      connecting = false;
      notifyListeners();
    }
  }

  void _accept(List<int> bytes) {
    if (bytes.isEmpty) {
      return;
    }
    try {
      for (final value in _decoder.add(bytes)) {
        telemetry = value;
        active = value['active'] == true;
        receivedAt = DateTime.now();
        error = null;
        notifyListeners();
      }
    } catch (_) {
      error = 'ESP32 отправил неизвестный формат данных';
      notifyListeners();
    }
  }

  Future<void> command(String command) async {
    final control = _control;
    if (control == null || !connected) {
      throw StateError('ESP32 not connected');
    }
    await control.write(utf8.encode('$command\n'), withoutResponse: false);
    // Active state is set only by an actual acknowledgement from firmware.
  }

  Future<void> disconnect() async {
    await _values?.cancel();
    await _connection?.cancel();
    _values = null;
    _connection = null;
    _control = null;
    final previous = device;
    device = null;
    active = false;
    telemetry = {};
    receivedAt = null;
    _decoder.reset();
    if (previous?.isConnected == true) {
      await previous!.disconnect();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_values?.cancel());
    unawaited(_connection?.cancel());
    if (device?.isConnected == true) {
      unawaited(device!.disconnect());
    }
    super.dispose();
  }
}
