import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/store.dart';
import '../ui/liquid_theme.dart';
import 'home_dashboard.dart';
import 'ble_devices.dart';

class Workspace extends StatefulWidget {
  const Workspace({super.key, required this.store});
  final ResearchStore store;
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  ResearchStore get s => widget.store;
  int tab = 0;
  bool working = false, shareContext = false, autoCapture = false;
  Timer? captureTimer;
  String filter = '', imageKind = 'original';
  Uint8List? preview;
  Map<String, dynamic>? scanResult;
  final prompt = TextEditingController(), scale = TextEditingController();
  final backend = TextEditingController(), camera = TextEditingController();
  final selected = <String>{};
  @override
  void initState() {
    super.initState();
    backend.text = s.api;
    camera.text = s.cameraUrl;
  }

  @override
  void dispose() {
    captureTimer?.cancel();
    prompt.dispose();
    scale.dispose();
    backend.dispose();
    camera.dispose();
    super.dispose();
  }

  void notice(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (working) return;
    setState(() => working = true);
    try {
      await action();
    } catch (e) {
      notice(e.toString());
    }
    if (mounted) setState(() => working = false);
  }

  Widget gap([double height = 16]) => SizedBox(height: height);
  void switchTab(int value) {
    setState(() => tab = value);
    if (value == 3) {
      unawaited(s.loadChat());
    }
  }

  Widget title(String ru, String en) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Text(s.t(ru, en), style: Theme.of(context).textTheme.titleLarge),
  );
  Widget panel(Widget child) => Card(
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
  Widget empty(IconData icon, String heading, String body, {Widget? action}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            gap(),
            Text(
              heading,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            gap(8),
            Text(body, textAlign: TextAlign.center),
            if (action != null) ...[gap(), action],
          ],
        ),
      );
  @override
  Widget build(BuildContext context) {
    final destinations = [
      s.t('Главная', 'Home'),
      s.t('Измерения', 'Measurements'),
      s.t('Скан', 'Scan'),
      'AI Lab',
      s.t('Профиль', 'Profile'),
    ];
    const icons = [
      Icons.space_dashboard_outlined,
      Icons.timeline,
      Icons.center_focus_strong,
      Icons.auto_awesome_outlined,
      Icons.person_outline,
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = [dashboard, history, scan, lab, profile][tab]();
    return ResearchBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: const BrandMark(),
          actions: [
            if (s.demo) const Center(child: Chip(label: Text('DEMO'))),
            IconButton(
              tooltip: s.t('Обновить', 'Refresh'),
              onPressed: working ? null : () => run(s.refresh),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: tab,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: switchTab,
                  destinations: List.generate(
                    5,
                    (i) => NavigationRailDestination(
                      icon: Icon(icons[i]),
                      label: Text(destinations[i]),
                    ),
                  ),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        if (working) const LinearProgressIndicator(),
                        if (s.error != null)
                          MaterialBanner(
                            content: Text(
                              s.t(
                                'Сервер недоступен. Проверьте адрес в профиле.',
                                'Server unavailable. Check the address in Profile.',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => run(s.refresh),
                                child: Text(s.t('Повторить', 'Retry')),
                              ),
                            ],
                          ),
                        body,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: switchTab,
                destinations: List.generate(
                  5,
                  (i) => NavigationDestination(
                    icon: Icon(icons[i]),
                    label: destinations[i],
                  ),
                ),
              ),
      ),
    );
  }

  Widget dashboard() => HomeDashboard(
    store: s,
    onConnect: devicePage,
    onScan: () => switchTab(2),
    onAI: () => switchTab(3),
    onMeasurements: () => switchTab(1),
    onPlants: plantsPage,
  );

  String date(dynamic raw) =>
      DateTime.tryParse(raw?.toString() ?? '')
          ?.toLocal()
          .toString()
          .substring(0, 16) ??
      '—';
  String number(dynamic value, String unit) =>
      value == null ? s.t('Нет данных', 'No data') : '$value $unit';
  Widget metricRow(Map<String, dynamic> row) => Wrap(
    spacing: 24,
    runSpacing: 12,
    children: [
      Text(
        '${s.t('Температура', 'Temperature')}: ${number(row['temperature'], '°C')}',
      ),
      Text('${s.t('Влажность', 'Moisture')}: ${number(row['moisture'], '%')}'),
    ],
  );
  Widget imagePreview(String id, {String kind = 'original'}) =>
      FutureBuilder<Uint8List>(
        future: s.imageBytes(id, kind: kind),
        builder: (context, snapshot) => ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Container(
              color: Colors.black,
              child: snapshot.hasData
                  ? InteractiveViewer(
                      child: Image.memory(snapshot.data!, fit: BoxFit.contain),
                    )
                  : Center(
                      child: snapshot.hasError
                          ? const Icon(Icons.broken_image_outlined)
                          : const CircularProgressIndicator(),
                    ),
            ),
          ),
        ),
      );

  Widget history() {
    final rows = s.measurements
        .where(
          (m) =>
              date(m['captured_at']).contains(filter) ||
              (m['plant_name'] ?? '').toString().toLowerCase().contains(
                filter.toLowerCase(),
              ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('Измерения', 'Measurements'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        gap(),
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: s.t(
              'Поиск по дате или растению',
              'Search date or plant',
            ),
          ),
          onChanged: (v) => setState(() => filter = v),
        ),
        gap(),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: rows.isEmpty ? null : () => exportCsv(rows),
              icon: const Icon(Icons.download_outlined),
              label: const Text('CSV'),
            ),
            OutlinedButton.icon(
              onPressed: selected.length != 2 ? null : compare,
              icon: const Icon(Icons.compare_arrows),
              label: Text(
                s.t(
                  'Сравнить (${selected.length}/2)',
                  'Compare (${selected.length}/2)',
                ),
              ),
            ),
          ],
        ),
        if (rows.isEmpty)
          empty(
            Icons.timeline,
            s.t('Пока нет наблюдений', 'No observations yet'),
            s.t(
              'История появится после первого сканирования.',
              'History appears after your first scan.',
            ),
          ),
        if (rows.length > 1) ...[
          title('Динамика влажности', 'Moisture history'),
          SizedBox(height: 180, child: chart(rows.reversed.toList())),
        ],
        ...rows.map(
          (m) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Checkbox(
              value: selected.contains(m['id']),
              onChanged: (v) => setState(() {
                if (v == true && selected.length < 2) {
                  selected.add(m['id'] as String);
                } else {
                  selected.remove(m['id']);
                }
              }),
            ),
            title: Text(date(m['captured_at'])),
            subtitle: Text(
              '${number(m['temperature'], '°C')} · ${number(m['moisture'], '%')}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => detail(m),
          ),
        ),
      ],
    );
  }

  Widget chart(List<Map<String, dynamic>> rows) {
    final points = <FlSpot>[];
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['moisture'] is num) {
        points.add(
          FlSpot(i.toDouble(), (rows[i]['moisture'] as num).toDouble()),
        );
      }
    }
    if (points.length < 2) {
      return Center(
        child: Text(
          s.t(
            'Недостаточно показаний для графика',
            'Not enough readings for a chart',
          ),
        ),
      );
    }
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: points,
            color: Theme.of(context).colorScheme.primary,
            barWidth: 2,
            dotData: const FlDotData(show: true),
            isCurved: false,
          ),
        ],
      ),
    );
  }

  Future<void> exportCsv(List<Map<String, dynamic>> rows) async {
    String cell(dynamic v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
    final content = [
      'captured_at,temperature_c,moisture_percent,length_mm,method',
      ...rows.map(
        (m) => [
          m['captured_at'],
          m['temperature'],
          m['moisture'],
          m['analysis']?['metrics']?['length_mm'],
          m['analysis']?['method'],
        ].map(cell).join(','),
      ),
    ].join('\r\n');
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(utf8.encode(content), mimeType: 'text/csv')],
        fileNameOverrides: ['rhizon-measurements.csv'],
      ),
    );
  }

  Future<void> exportPdf(Map<String, dynamic> row) async {
    final document = pw.Document();
    final metrics = row['analysis']?['metrics'] ?? {};
    document.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Header(
            level: 0,
            child: pw.Text('RHIZON / Root observation report'),
          ),
          pw.Text('Captured: ${date(row['captured_at'])}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            data: [
              ['Parameter', 'Value'],
              ['Temperature (C)', '${row['temperature'] ?? 'No data'}'],
              ['Soil moisture (%)', '${row['moisture'] ?? 'No data'}'],
              [
                'Visible-root length (mm)',
                '${metrics['length_mm'] ?? 'Not calibrated'}',
              ],
              [
                'Visible-root diameter (mm)',
                '${metrics['diameter_mm'] ?? 'Not calibrated'}',
              ],
              ['Method', '${row['analysis']?['method'] ?? 'Not analyzed'}'],
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Research observation only. Segmentation is not a diagnosis. Physical dimensions need scale calibration. Model accuracy has not been established on RHIZON data.',
          ),
        ],
      ),
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(await document.save(), mimeType: 'application/pdf'),
        ],
        fileNameOverrides: ['rhizon-report.pdf'],
      ),
    );
  }

  void compare() {
    final rows = s.measurements
        .where((m) => selected.contains(m['id']))
        .toList();
    information(
      s.t('Сравнение наблюдений', 'Compare observations'),
      rows
          .map(
            (m) =>
                '${date(m['captured_at'])}\n${number(m['temperature'], '°C')} · ${number(m['moisture'], '%')}\n${s.t('Длина видимых корней', 'Visible-root length')}: ${number(m['analysis']?['metrics']?['length_mm'], 'mm')}',
          )
          .join('\n\n'),
    );
  }

  void detail(Map<String, dynamic> row) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Scaffold(
          appBar: AppBar(title: Text(date(row['captured_at']))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'original',
                      label: Text(s.t('Снимок', 'Image')),
                    ),
                    ButtonSegment(
                      value: 'overlay',
                      label: Text(s.t('Контуры', 'Overlay')),
                    ),
                    ButtonSegment(
                      value: 'mask',
                      label: Text(s.t('Маска', 'Mask')),
                    ),
                  ],
                  selected: {imageKind},
                  onSelectionChanged: (v) => update(() => imageKind = v.first),
                ),
                gap(),
                if (row['has_image'] != false)
                  imagePreview(row['id'] as String, kind: imageKind)
                else
                  panel(
                    Text(
                      s.t(
                        'Показания датчиков получены. Снимок камеры ещё не поступил.',
                        'Sensor readings received. Camera image pending.',
                      ),
                    ),
                  ),
                gap(),
                metricRow(row),
                gap(),
                Text(
                  row['analysis']?['warning']?.toString() ??
                      s.t('Анализ недоступен', 'Analysis unavailable'),
                ),
                gap(),
                Text(
                  '${s.t('Длина видимых корней', 'Visible-root length')}: ${number(row['analysis']?['metrics']?['length_mm'], 'mm')}',
                ),
                Text(
                  '${s.t('Диаметр', 'Diameter')}: ${number(row['analysis']?['metrics']?['diameter_mm'], 'mm')}',
                ),
                gap(),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await s.syncCloud(row);
                      notice(s.t('Сохранено в Supabase', 'Saved to Supabase'));
                    } catch (e) {
                      notice(e.toString());
                    }
                  },
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(s.t('Сохранить в облако', 'Save to cloud')),
                ),
                OutlinedButton(
                  onPressed: () => exportCsv([row]),
                  child: const Text('CSV'),
                ),
                OutlinedButton(
                  onPressed: () => exportPdf(row),
                  child: const Text('PDF'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> capture({bool gallery = false}) async => run(() async {
    Uint8List bytes;
    if (gallery) {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) {
        return;
      }
      bytes = await file.readAsBytes();
    } else {
      bytes = await s.capture();
    }
    final entered = scale.text.trim();
    final calibration = entered.isEmpty
        ? null
        : double.tryParse(entered.replaceAll(',', '.'));
    if (entered.isNotEmpty && (calibration == null || calibration <= 0)) {
      throw Exception(
        s.t('Масштаб должен быть больше нуля', 'Scale must be positive'),
      );
    }
    if (mounted) setState(() => preview = bytes);
    final result = await s.sendImage(bytes, scale: calibration);
    if (mounted) setState(() => scanResult = result);
  });
  Widget scan() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        s.t('Сканирование корня', 'Root scanning'),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      gap(8),
      Text(
        s.t(
          'Кадры ESP32-CAM поступают по Wi-Fi',
          'ESP32-CAM frames arrive over Wi-Fi',
        ),
      ),
      gap(24),
      scanCanvas(),
      gap(),
      TextField(
        controller: scale,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: s.t('Масштаб, мм/пиксель', 'Scale, mm/pixel'),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        s.t(
          'Необязательно. Без калибровки физические размеры в миллиметрах не рассчитываются.',
          'Optional. Physical dimensions in millimetres require calibration.',
        ),
        style: const TextStyle(color: quiet, fontSize: 12, height: 1.6),
      ),
      gap(),
      FilledButton.icon(
        onPressed: working ? null : () => capture(),
        icon: const Icon(Icons.camera_alt_outlined),
        label: Text(s.t('Получить кадр и обработать', 'Capture and process')),
      ),
      gap(8),
      OutlinedButton.icon(
        onPressed: working ? null : () => capture(gallery: true),
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: Text(s.t('Загрузить из галереи', 'Import from gallery')),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          s.t(
            'Автосъёмка каждые 30 секунд',
            'Capture automatically every 30 seconds',
          ),
        ),
        subtitle: Text(
          s.t(
            'Работает, пока приложение открыто. Прямая отправка с ESP не зависит от приложения.',
            'While the app is open. Direct ESP uploads work independently.',
          ),
        ),
        value: autoCapture,
        onChanged: (v) {
          setState(() => autoCapture = v);
          captureTimer?.cancel();
          if (v) {
            unawaited(capture());
            captureTimer = Timer.periodic(const Duration(seconds: 30), (_) {
              if (!working) {
                unawaited(capture());
              }
            });
          }
        },
      ),
      if (scanResult != null) ...[
        title('Результат обработки', 'Processing result'),
        Text(
          (scanResult?['analysis'] ?? scanResult)?['warning']?.toString() ??
              s.t('Кадр сохранён', 'Frame saved'),
        ),
        gap(12),
        if (s.demo && scanResult?['overlay_base64'] != null)
          Image.memory(base64Decode(scanResult!['overlay_base64'] as String)),
        Text(
          s.t(
            '3D требует серии перекрывающихся снимков с разных позиций и калибровки.',
            '3D needs overlapping images from different positions and calibration.',
          ),
        ),
      ],
    ],
  );

  Widget scanCanvas() {
    if (preview != null) {
      return AspectRatio(
        aspectRatio: 4 / 3,
        child: InteractiveViewer(
          child: Image.memory(preview!, fit: BoxFit.contain),
        ),
      );
    }
    final images = s.measurements.where((row) => row['has_image'] != false);
    if (images.isNotEmpty) {
      final latest = images.first;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          imagePreview(latest['id'] as String),
          gap(8),
          Text(
            '${s.t('Последний принятый кадр', 'Latest received frame')} · ${date(latest['captured_at'])}',
          ),
        ],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 240),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: empty(
          Icons.camera_alt_outlined,
          s.t('Ожидание кадра', 'Waiting for a frame'),
          s.t(
            'Подключитесь к сети камеры или загрузите снимок.',
            'Connect to the camera network or import an image.',
          ),
        ),
      ),
    );
  }

  Widget lab() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('AI Lab', style: Theme.of(context).textTheme.headlineMedium),
      gap(8),
      Text(s.t('Ассистент исследователя корней', 'Root research assistant')),
      gap(24),
      panel(
        Text(
          s.t(
            'Сегментация: базовый алгоритм, модель ещё не обучена на RHIZON. Точность не установлена.',
            'Segmentation: baseline algorithm; no model trained on RHIZON yet. Accuracy is not established.',
          ),
        ),
      ),
      gap(),
      ...s.messages.map(
        (m) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Align(
            alignment: m['role'] == 'user'
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 640),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: m['role'] == 'user'
                    ? const Color(0xFF183C2E)
                    : const Color(0xFF111A16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SelectableText(m['content'] as String),
            ),
          ),
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: shareContext,
        onChanged: (v) => setState(() => shareContext = v),
        title: Text(
          s.t(
            'Разрешить использование моих измерений',
            'Allow sharing my measurements',
          ),
        ),
        subtitle: Text(
          s.t(
            'Пять последних измерений будут переданы внешнему ИИ.',
            'The latest five measurements will be sent to external AI.',
          ),
        ),
      ),
      TextField(
        controller: prompt,
        minLines: 2,
        maxLines: 6,
        decoration: InputDecoration(
          labelText: s.t(
            'Вопрос о корне или результатах',
            'Ask about roots or results',
          ),
        ),
      ),
      gap(),
      FilledButton.icon(
        onPressed: working || !s.canChat
            ? null
            : () => run(() async {
                final text = prompt.text.trim();
                if (text.isEmpty) {
                  return;
                }
                final response = await s.request(
                  '/assistant',
                  body: {'message': text, 'share_measurements': shareContext},
                );
                if (mounted) {
                  setState(() {
                    s.messages.addAll([
                      {'role': 'user', 'content': text},
                      {'role': 'assistant', 'content': response['answer']},
                    ]);
                    prompt.clear();
                  });
                }
              }),
        icon: const Icon(Icons.arrow_upward),
        label: Text(s.t('Отправить', 'Send')),
      ),
      if (!s.canChat)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            s.t(
              'Войдите в кабинет, чтобы использовать ассистента. В локальном превью также нужен запущенный сервер.',
              'Sign in to use the assistant. Local preview also needs the backend running.',
            ),
          ),
        ),
    ],
  );

  Widget profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(s.researcher, style: Theme.of(context).textTheme.headlineMedium),
      gap(8),
      Text(s.demo ? 'Demo Mode' : s.cloud.auth.currentUser?.email ?? ''),
      if (!s.demo)
        TextButton.icon(
          onPressed: () => run(() async {
            final input = TextEditingController(text: s.researcher);
            final name = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(s.t('Имя исследователя', 'Researcher name')),
                content: TextField(controller: input),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(s.t('Отмена', 'Cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, input.text.trim()),
                    child: Text(s.t('Сохранить', 'Save')),
                  ),
                ],
              ),
            );
            input.dispose();
            if (name == null || name.isEmpty) {
              return;
            }
            await s.cloud.from('profiles').upsert({
              'id': s.cloud.auth.currentUser!.id,
              'full_name': name,
            });
            await s.refresh();
          }),
          icon: const Icon(Icons.edit_outlined),
          label: Text(s.t('Изменить имя', 'Edit name')),
        ),
      title('Подключение', 'Connection'),
      TextField(
        controller: backend,
        decoration: InputDecoration(
          labelText: s.t('Адрес AI backend', 'AI backend URL'),
        ),
      ),
      gap(12),
      TextField(
        controller: camera,
        decoration: const InputDecoration(labelText: 'ESP32-CAM URL'),
      ),
      gap(),
      FilledButton(
        onPressed: () => run(() async {
          for (final text in [backend.text, camera.text]) {
            final uri = Uri.tryParse(text);
            if (uri == null ||
                !['http', 'https'].contains(uri.scheme) ||
                uri.host.isEmpty) {
              throw Exception(
                s.t('Введите полный HTTP(S) адрес', 'Enter a full HTTP(S) URL'),
              );
            }
          }
          await s.settings(backend: backend.text, camera: camera.text);
          notice(s.t('Настройки сохранены', 'Settings saved'));
        }),
        child: Text(s.t('Сохранить адреса', 'Save addresses')),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('English'),
        value: s.english,
        onChanged: (v) => s.settings(en: v),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.telegram),
        title: const Text('Telegram'),
        subtitle: Text(
          s.t('Нужен серверный токен бота', 'Requires server-side bot token'),
        ),
        onTap: s.demo
            ? null
            : () => run(() async {
                final result = await s.request('/telegram/link-code', body: {});
                information(
                  'Telegram',
                  '${s.t('Отправьте вашему боту команду в течение 5 минут:', 'Send this command to your bot within five minutes:')}\n/start ${result['code']}',
                );
              }),
      ),
      if (!s.demo)
        OutlinedButton(
          onPressed: () => run(() async {
            final p = TextEditingController();
            final password = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(s.t('Новый пароль', 'New password')),
                content: TextField(controller: p, obscureText: true),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(s.t('Отмена', 'Cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, p.text),
                    child: Text(s.t('Сохранить', 'Save')),
                  ),
                ],
              ),
            );
            p.dispose();
            if (password != null) {
              if (password.length < 8) {
                throw Exception('Minimum 8 characters');
              }
              await s.cloud.auth.updateUser(UserAttributes(password: password));
              notice(s.t('Пароль обновлён', 'Password updated'));
            }
          }),
          child: Text(s.t('Изменить пароль', 'Change password')),
        ),
      gap(24),
      OutlinedButton.icon(
        onPressed: () {
          captureTimer?.cancel();
          s.leave();
        },
        icon: const Icon(Icons.logout),
        label: Text(s.t('Выйти', 'Sign out')),
      ),
    ],
  );

  void information(String heading, String body) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(heading)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(body),
          ),
        ),
      ),
    ),
  );

  Future<void> devicePage() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BleDevicesScreen(store: s)));
  }

  void plantsPage() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Scaffold(
          appBar: AppBar(title: Text(s.t('Мои растения', 'My plants'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                FilledButton.icon(
                  onPressed: s.demo
                      ? null
                      : () async {
                          final input = TextEditingController();
                          final value = await showDialog<String>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                s.t('Название растения', 'Plant name'),
                              ),
                              content: TextField(controller: input),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(s.t('Отмена', 'Cancel')),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, input.text.trim()),
                                  child: Text(s.t('Добавить', 'Add')),
                                ),
                              ],
                            ),
                          );
                          input.dispose();
                          if (value == null || value.isEmpty) return;
                          try {
                            await s.cloud.from('plants').insert({
                              'user_id': s.cloud.auth.currentUser!.id,
                              'name': value,
                            });
                            await s.refresh();
                            if (context.mounted) update(() {});
                          } catch (e) {
                            notice(e.toString());
                          }
                        },
                  icon: const Icon(Icons.add),
                  label: Text(s.t('Добавить растение', 'Add plant')),
                ),
                ...s.plants.map(
                  (p) => ListTile(
                    leading: const Icon(Icons.eco_outlined),
                    title: Text(p['name'] as String),
                  ),
                ),
                if (s.plants.isEmpty)
                  empty(
                    Icons.eco_outlined,
                    s.t(
                      'Создайте первое исследование',
                      'Start your first study',
                    ),
                    s.t(
                      'Добавьте растение для ведения наблюдений.',
                      'Add a plant to organize observations.',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
