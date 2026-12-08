import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';

import '../core/store.dart';
import '../ui/liquid_theme.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({
    super.key,
    required this.store,
    required this.onConnect,
    required this.onScan,
    required this.onAI,
    required this.onMeasurements,
    required this.onPlants,
  });
  final ResearchStore store;
  final VoidCallback onConnect, onScan, onAI, onMeasurements, onPlants;
  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  ResearchStore get s => widget.store;
  int days = 7;
  String series = 'moisture';
  Widget gap([double height = 20]) => SizedBox(height: height);
  List<Map<String, dynamic>> get recent {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return s.measurements
        .where(
          (m) =>
              DateTime.tryParse(m['captured_at']?.toString() ?? '')
                  ?.isAfter(cutoff) ==
              true,
        )
        .toList()
        .reversed
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1000;
    final latest = s.measurements.isEmpty
        ? <String, dynamic>{}
        : s.measurements.first;
    final temp = s.ble.telemetry['temperature'] ?? latest['temperature'];
    final moisture = s.ble.telemetry['moisture'] ?? latest['moisture'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 20,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('Обзор исследования', 'Research overview'),
                  style: TextStyle(
                    fontSize: wide ? 32 : 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  s.t(
                    'Здравствуйте, ${s.researcher}. Всё важное — в одном месте.',
                    'Welcome, ${s.researcher}. Everything that matters, together.',
                  ),
                  style: const TextStyle(color: quiet, fontSize: 13),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .06),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .12),
                    ),
                  ),
                  child: Row(
                    children: [7, 30]
                        .map(
                          (d) => ChoiceChip(
                            showCheckmark: false,
                            selected: days == d,
                            label: Text(s.t('$d дней', '$d days')),
                            onSelected: (_) => setState(() => days = d),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: s.t('Обновить наблюдения', 'Refresh observations'),
                  onPressed: s.demo ? null : s.refresh,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
          ],
        ),
        gap(28),
        LayoutBuilder(
          builder: (context, constraints) {
            final device = devicePanel();
            final camera = cameraPanel();
            if (constraints.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [device, gap(), camera],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: device),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: camera),
              ],
            );
          },
        ),
        gap(),
        LayoutBuilder(
          builder: (context, constraints) {
            final metricWidth = constraints.maxWidth >= 760
                ? (constraints.maxWidth - 48) / 4
                : (constraints.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                metric(
                  'Температура',
                  'Temperature',
                  temp,
                  '°C',
                  Icons.thermostat_outlined,
                  coral,
                  metricWidth,
                ),
                metric(
                  'Влажность',
                  'Moisture',
                  moisture,
                  '%',
                  Icons.water_drop_outlined,
                  mint,
                  metricWidth,
                ),
                metric(
                  'Наблюдения',
                  'Observations',
                  s.measurements.length,
                  '',
                  Icons.timeline,
                  const Color(0xFFB3BEFC),
                  metricWidth,
                ),
                metric(
                  'Растения',
                  'Plants',
                  s.plants.length,
                  '',
                  Icons.eco_outlined,
                  const Color(0xFFE0D3A5),
                  metricWidth,
                ),
              ],
            );
          },
        ),
        gap(),
        LayoutBuilder(
          builder: (context, constraints) {
            final trend = trendPanel();
            final ai = assistantPanel();
            if (constraints.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [trend, gap(), ai],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: trend),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: ai),
              ],
            );
          },
        ),
        gap(),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('Последние наблюдения', 'Recent observations'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onMeasurements,
                    child: Text(s.t('Вся история', 'View all')),
                  ),
                ],
              ),
              if (s.measurements.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Row(
                    children: [
                      const Icon(Icons.history, color: quiet),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          s.t(
                            'Измерений пока нет. Подключите RHIZON, чтобы начать исследование.',
                            'No observations yet. Connect RHIZON to start your study.',
                          ),
                          style: const TextStyle(color: quiet, height: 1.6),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...s.measurements
                    .take(3)
                    .map(
                      (m) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.sensors, color: mint),
                        title: Text(
                          DateTime.tryParse(m['captured_at'].toString())
                                  ?.toLocal()
                                  .toString()
                                  .substring(0, 16) ??
                              '—',
                        ),
                        subtitle: Text(
                          '${m['temperature'] ?? '—'} °C  ·  ${m['moisture'] ?? '—'} %',
                        ),
                        trailing: const Icon(Icons.arrow_forward, size: 18),
                        onTap: widget.onMeasurements,
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget metric(
    String ru,
    String en,
    dynamic value,
    String unit,
    IconData icon,
    Color color,
    double width,
  ) => SizedBox(
    width: width,
    child: GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t(ru, en),
                  style: const TextStyle(color: quiet, fontSize: 12),
                ),
              ),
              Icon(icon, color: color, size: 19),
            ],
          ),
          gap(18),
          RichText(
            text: TextSpan(
              style: DefaultTextStyle.of(context).style,
              children: [
                TextSpan(
                  text: value == null ? '—' : value.toString(),
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: paper,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(color: quiet, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(
            s.t(
              value == null
                  ? 'Нет данных'
                  : unit.isEmpty
                  ? 'В вашем кабинете'
                  : 'Последнее показание',
              value == null
                  ? 'No data'
                  : unit.isEmpty
                  ? 'In your workspace'
                  : 'Latest reading',
            ),
            style: const TextStyle(color: quiet, fontSize: 11),
          ),
        ],
      ),
    ),
  );
  Widget devicePanel() => GlassPanel(
    minHeight: 315,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.sensors, color: mint, size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'RHIZON',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ),
            StatusPill(
              text: s.ble.connected
                  ? s.t('Подключён', 'Connected')
                  : s.t('Не подключён', 'Offline'),
              color: s.ble.connected ? mint : quiet,
            ),
          ],
        ),
        gap(22),
        Row(
          children: [
            SizedBox(
              width: 105,
              height: 105,
              child: CustomPaint(
                painter: _ConnectionRing(s.ble.connected, s.ble.active),
                child: Icon(
                  s.ble.connected ? Icons.bluetooth_connected : Icons.bluetooth,
                  color: mint,
                  size: 34,
                ),
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.ble.connected
                        ? s.ble.name
                        : s.t('Готовы к открытию?', 'Ready to discover?'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    s.t(
                      s.ble.active
                          ? 'Прибор подтвердил запуск измерений.'
                          : s.ble.connected
                          ? s.ble.receivedAt != null
                                ? 'Измерения остановлены. Можно запустить прибор.'
                                : 'Связь установлена. Ожидаем ответ прибора.'
                          : 'Подключите ESP32 по Bluetooth и запустите прибор.',
                      s.ble.active
                          ? 'The device acknowledged measurement start.'
                          : s.ble.connected
                          ? s.ble.receivedAt != null
                                ? 'Measurements stopped. You can start the device.'
                                : 'Connected. Waiting for device status.'
                          : 'Connect your ESP32 over Bluetooth to get started.',
                    ),
                    style: const TextStyle(
                      color: quiet,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        gap(22),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: widget.onConnect,
            icon: Icon(
              s.ble.connected
                  ? Icons.settings_bluetooth
                  : Icons.bluetooth_searching,
              size: 18,
            ),
            label: Text(
              s.t(
                s.ble.connected ? 'Управлять прибором' : 'Подключить RHIZON',
                s.ble.connected ? 'Manage device' : 'Connect RHIZON',
              ),
            ),
          ),
        ),
      ],
    ),
  );
  Widget cameraPanel() => GlassPanel(
    minHeight: 315,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.t('Окно в корневую систему', 'A window into the roots'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(width: 8),
            StatusPill(
              text: s.t('Камера', 'Camera'),
              color: quiet,
              icon: Icons.camera_alt_outlined,
            ),
          ],
        ),
        gap(20),
        if (s.measurements.any((row) => row['has_image'] != false))
          FutureBuilder<Uint8List>(
            future: s.imageBytes(
              s.measurements.firstWhere(
                    (row) => row['has_image'] != false,
                  )['id']
                  as String,
            ),
            builder: (context, snapshot) => ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: snapshot.hasData
                    ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                    : Center(
                        child: snapshot.hasError
                            ? const Icon(
                                Icons.broken_image_outlined,
                                color: quiet,
                              )
                            : const CircularProgressIndicator(),
                      ),
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .08)),
            ),
            child: Column(
              children: [
                const Icon(Icons.camera_outlined, color: quiet, size: 34),
                const SizedBox(height: 10),
                Text(
                  s.t('Снимки ещё не поступили', 'No camera images yet'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.t(
                    'Здесь появится первый кадр с ESP32-CAM.',
                    'Your first ESP32-CAM image will appear here.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: quiet, fontSize: 12),
                ),
              ],
            ),
          ),
        gap(12),
        TextButton.icon(
          onPressed: widget.onScan,
          icon: const Icon(Icons.arrow_forward, size: 17),
          label: Text(s.t('Открыть сканирование', 'Open scanner')),
        ),
      ],
    ),
  );
  Widget trendPanel() {
    final points = <FlSpot>[];
    final data = recent;
    for (var i = 0; i < data.length; i++) {
      final value = data[i][series];
      if (value is num) {
        points.add(FlSpot(i.toDouble(), value.toDouble()));
      }
    }
    return GlassPanel(
      minHeight: 345,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              Text(
                s.t('Динамика измерений', 'Measurement trends'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'moisture',
                    label: Text(s.t('Влажность', 'Moisture')),
                  ),
                  ButtonSegment(
                    value: 'temperature',
                    label: Text(s.t('Температура', 'Temperature')),
                  ),
                ],
                selected: {series},
                onSelectionChanged: (values) =>
                    setState(() => series = values.first),
              ),
            ],
          ),
          gap(12),
          Text(
            s.t('За последние $days дней', 'Over the last $days days'),
            style: const TextStyle(color: quiet, fontSize: 12),
          ),
          gap(22),
          SizedBox(
            height: 165,
            child: points.length < 2
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.show_chart, color: quiet, size: 32),
                        gap(10),
                        Text(
                          s.t(
                            'График появится после первых измерений',
                            'Your trend starts with the first measurements',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: quiet, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : LineChart(
                    LineChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(drawVerticalLine: false),
                      titlesData: const FlTitlesData(
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: points,
                          color: series == 'moisture' ? mint : coral,
                          barWidth: 2.5,
                          isCurved: false,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: mint.withValues(alpha: .08),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget assistantPanel() => GlassPanel(
    minHeight: 345,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: coral.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.auto_awesome_outlined,
            color: coral,
            size: 23,
          ),
        ),
        gap(18),
        Text(
          s.t('Взгляд глубже с ИИ', 'Go deeper with AI'),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        gap(10),
        Text(
          s.t(
            'Обсудите наблюдения, разберитесь в показаниях и спланируйте следующий эксперимент.',
            'Discuss observations, understand measurements and plan your next experiment.',
          ),
          style: const TextStyle(color: quiet, fontSize: 12, height: 1.8),
        ),
        gap(20),
        OutlinedButton.icon(
          onPressed: widget.onAI,
          icon: const Icon(Icons.arrow_forward, size: 17),
          label: Text(s.t('Спросить ассистента', 'Ask the assistant')),
        ),
        gap(12),
        Text(
          s.t(
            'На базе Groq · без выдуманных диагнозов',
            'Powered by Groq · no invented diagnoses',
          ),
          style: const TextStyle(color: quiet, fontSize: 10),
        ),
      ],
    ),
  );
}

class _ConnectionRing extends CustomPainter {
  _ConnectionRing(this.connected, this.active);
  final bool connected, active;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 6;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x25FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi *
          2 *
          (active
              ? 1
              : connected
              ? .65
              : .12),
      false,
      Paint()
        ..color = mint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ConnectionRing oldDelegate) =>
      connected != oldDelegate.connected || active != oldDelegate.active;
}
