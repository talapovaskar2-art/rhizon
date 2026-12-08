import 'package:material_ui/material_ui.dart';

import '../core/store.dart';
import '../ui/liquid_theme.dart';

class BleDevicesScreen extends StatelessWidget {
  const BleDevicesScreen({super.key, required this.store});
  final ResearchStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.ble,
    builder: (context, _) {
      final ble = store.ble;
      final busy = ble.searching || ble.connecting;
      return ResearchBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(store.t('Подключить RHIZON', 'Connect RHIZON')),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    GlassPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.bluetooth_searching,
                            size: 48,
                            color: mint,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            store.t(
                              'Ваш ESP32 рядом?',
                              'Is your ESP32 nearby?',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            store.t(
                              'Подайте питание на ESP32 DevKit с прошивкой RHIZON. Разрешите Bluetooth. После выбора прибора приложение подключится и отправит команду запуска.',
                              'Power on your ESP32 DevKit running RHIZON firmware. Allow Bluetooth access. Select the device to connect and send the start command.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: quiet, height: 1.7),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: busy ? null : ble.scan,
                            icon: const Icon(Icons.bluetooth_searching),
                            label: Text(
                              store.t(
                                busy ? 'Идёт подключение…' : 'Найти мой RHIZON',
                                busy ? 'Connecting…' : 'Find my RHIZON',
                              ),
                            ),
                          ),
                          if (busy)
                            const Padding(
                              padding: EdgeInsets.only(top: 20),
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ),
                    ),
                    if (ble.error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          ble.error!,
                          style: const TextStyle(
                            color: Color(0xFFFFB4AB),
                            height: 1.6,
                          ),
                        ),
                      ),
                    if (ble.connected) ...[
                      const SizedBox(height: 20),
                      GlassPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.bluetooth_connected,
                                  color: mint,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    ble.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusPill(
                                  text: store.t('Подключён', 'Connected'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              store.t(
                                ble.active
                                    ? 'Прибор подтвердил запуск. Сигналы поступают по Bluetooth.'
                                    : ble.receivedAt != null
                                    ? 'Прибор остановлен. Нажмите «Запустить», чтобы продолжить.'
                                    : 'Связь установлена. Ожидаем первый ответ прибора.',
                                ble.active
                                    ? 'Start acknowledged. Device signals arrive over Bluetooth.'
                                    : ble.receivedAt != null
                                    ? 'Device stopped. Press Start to continue.'
                                    : 'Connected. Waiting for the first device response.',
                              ),
                              style: const TextStyle(color: quiet, height: 1.6),
                            ),
                            if (ble.receivedAt != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${store.t('Последний ответ', 'Latest response')}: ${ble.receivedAt!.toLocal().toString().substring(11, 19)}',
                                  style: const TextStyle(
                                    color: quiet,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                            if (ble.telemetry['soil_adc'] != null &&
                                ble.telemetry['moisture'] == null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Text(
                                  '${store.t('Сырой сигнал влажности', 'Raw moisture signal')}: ${ble.telemetry['soil_adc']}. ${store.t('Для процентов нужна калибровка.', 'Calibrate to obtain a percentage.')}',
                                  style: const TextStyle(
                                    color: quiet,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    try {
                                      await ble.command(
                                        ble.active ? 'STOP' : 'START',
                                      );
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  store.t(
                                                    'Команда не доставлена. Переподключитесь.',
                                                    'Command failed. Reconnect your device.',
                                                  ),
                                                ),
                                              ),
                                            );
                                      }
                                    }
                                  },
                                  icon: Icon(
                                    ble.active ? Icons.pause : Icons.play_arrow,
                                  ),
                                  label: Text(
                                    store.t(
                                      ble.active ? 'Остановить' : 'Запустить',
                                      ble.active ? 'Stop' : 'Start',
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: ble.disconnect,
                                  child: Text(
                                    store.t('Отключить', 'Disconnect'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (ble.found.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      Text(
                        store.t('Найденные приборы', 'Nearby devices'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...ble.found.map(
                        (result) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GlassPanel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: ListTile(
                              leading: const Icon(Icons.sensors, color: mint),
                              title: Text(
                                result.device.platformName.isEmpty
                                    ? 'RHIZON ESP32'
                                    : result.device.platformName,
                              ),
                              subtitle: Text(
                                result.device.remoteId.str,
                                style: const TextStyle(color: quiet),
                              ),
                              trailing: FilledButton(
                                onPressed: busy || result.device.isConnected
                                    ? null
                                    : () => ble.connect(result.device),
                                child: Text(
                                  store.t(
                                    result.device.isConnected
                                        ? 'Подключён'
                                        : 'Подключить',
                                    result.device.isConnected
                                        ? 'Connected'
                                        : 'Connect',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      store.t(
                        'Фото камеры будут передаваться по Wi-Fi, когда ESP32-CAM будет готова. Bluetooth сейчас отвечает за подключение, запуск и показания датчиков.',
                        'Camera images will arrive over Wi-Fi when ESP32-CAM is ready. Bluetooth handles connection, start/stop and sensor readings.',
                      ),
                      style: const TextStyle(
                        color: quiet,
                        fontSize: 12,
                        height: 1.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
