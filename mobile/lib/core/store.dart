import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ble_controller.dart';

class ResearchStore extends ChangeNotifier {
  ResearchStore({required this.configured});
  final bool configured;
  final ble = RhizonBle();
  bool demo = false, english = false;
  String? _previewToken;
  bool get canChat => signedIn && !demo || demo && _previewToken != null;
  String? error;
  String api = const String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  String cameraUrl = 'http://192.168.4.1', name = '';
  List<Map<String, dynamic>> measurements = [],
      devices = [],
      plants = [],
      messages = [];
  Timer? _poll;
  StreamSubscription<AuthState>? _auth;
  bool _refreshing = false;
  DateTime? _lastBleSaved;
  SupabaseClient get cloud => Supabase.instance.client;
  bool get signedIn => configured && cloud.auth.currentSession != null;
  String t(String ru, String en) => english ? en : ru;
  String get researcher =>
      name.isNotEmpty ? name : t('Исследователь', 'Researcher');
  Map<String, String> get headers => {
    if (demo && _previewToken != null) 'Authorization': 'Bearer $_previewToken',
    if (signedIn && !demo)
      'Authorization': 'Bearer ${cloud.auth.currentSession!.accessToken}',
  };
  Future<void> initialize() async {
    ble.addListener(_bleChanged);
    final p = await SharedPreferences.getInstance();
    api = p.getString('api') ?? api;
    cameraUrl = p.getString('camera') ?? cameraUrl;
    english = p.getBool('english') ?? false;
    if (configured) {
      _auth = cloud.auth.onAuthStateChange.listen((event) {
        if (event.session != null) {
          name =
              event.session!.user.userMetadata?['full_name'] as String? ?? '';
          unawaited(refresh());
        } else {
          measurements = [];
          devices = [];
          plants = [];
          messages = [];
          name = '';
        }
        notifyListeners();
      });
      if (signedIn) unawaited(refresh());
    }
    _poll = Timer.periodic(const Duration(seconds: 12), (_) {
      if (signedIn && !demo) unawaited(refresh());
    });
  }

  Future<void> loadChat() async {
    if (!canChat) {
      return;
    }
    try {
      messages = List<Map<String, dynamic>>.from(await request('/assistant'));
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  void _bleChanged() {
    notifyListeners();
    final reading = ble.telemetry;
    final now = DateTime.now();
    if (!signedIn ||
        demo ||
        !ble.active ||
        (_lastBleSaved != null &&
            now.difference(_lastBleSaved!).inSeconds < 10)) {
      return;
    }
    if (reading['temperature'] == null &&
        reading['moisture'] == null &&
        reading['soil_adc'] == null) {
      return;
    }
    _lastBleSaved = now;
    unawaited(_saveBle(reading));
  }

  Future<void> _saveBle(Map<String, dynamic> reading) async {
    try {
      await request(
        '/telemetry',
        body: {
          'device_name': ble.name,
          'temperature': reading['temperature'],
          'moisture': reading['moisture'],
          'soil_adc': reading['soil_adc'],
        },
      );
      await refresh();
    } catch (_) {
      error = t(
        'Показания видны по Bluetooth, но сервер пока их не сохранил.',
        'Bluetooth readings are available, but the server has not saved them.',
      );
      notifyListeners();
    }
  }

  Future<void> settings({String? backend, String? camera, bool? en}) async {
    if (backend != null) api = backend.replaceFirst(RegExp(r'/$'), '');
    if (camera != null) cameraUrl = camera.replaceFirst(RegExp(r'/$'), '');
    if (en != null) english = en;
    final p = await SharedPreferences.getInstance();
    await p.setString('api', api);
    await p.setString('camera', cameraUrl);
    await p.setBool('english', english);
    notifyListeners();
  }

  Future<void> enterDemo() async {
    demo = true;
    error = null;
    measurements = [];
    devices = [];
    plants = [];
    messages = [];
    notifyListeners();
    if (kIsWeb && const {'127.0.0.1', 'localhost'}.contains(Uri.base.host)) {
      try {
        final response = await http
            .post(
              Uri.parse('$api/local-preview/session'),
              headers: {'X-Rhizon-Preview': '1'},
            )
            .timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          _previewToken = jsonDecode(response.body)['token'] as String;
          notifyListeners();
          await loadChat();
        }
      } catch (_) {
        /* The interface remains usable when local AI is offline. */
      }
    }
  }

  Future<void> leave() async {
    _previewToken = null;
    await ble.disconnect();
    demo = false;
    if (signedIn) await cloud.auth.signOut();
    measurements = [];
    devices = [];
    plants = [];
    messages = [];
    notifyListeners();
  }

  Future<dynamic> request(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$api$path');
    final response = body == null
        ? await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 20))
        : await http
              .post(
                uri,
                headers: {...headers, 'Content-Type': 'application/json'},
                body: jsonEncode(body),
              )
              .timeout(const Duration(seconds: 75));
    if (response.statusCode >= 400) {
      throw Exception(
        jsonDecode(response.body)['detail']?.toString() ??
            'HTTP ${response.statusCode}',
      );
    }
    return jsonDecode(response.body);
  }

  Future<void> refresh() async {
    if (!signedIn || demo || _refreshing) return;
    _refreshing = true;
    try {
      final result = await Future.wait([
        request('/measurements'),
        request('/devices'),
      ]);
      measurements = List<Map<String, dynamic>>.from(result[0]);
      devices = List<Map<String, dynamic>>.from(result[1]);
      plants = List<Map<String, dynamic>>.from(
        await cloud.from('plants').select().order('created_at'),
      );
      final profile = await cloud
          .from('profiles')
          .select()
          .eq('id', cloud.auth.currentUser!.id)
          .maybeSingle();
      name =
          profile?['full_name'] as String? ??
          cloud.auth.currentUser?.userMetadata?['full_name'] as String? ??
          '';
      error = null;
    } catch (e) {
      error = e.toString();
    }
    _refreshing = false;
    notifyListeners();
  }

  Future<void> syncCloud(Map<String, dynamic> row) async {
    if (!signedIn || demo) return;
    final uid = cloud.auth.currentUser!.id;
    final path = row['has_image'] == false ? null : '$uid/${row['id']}.jpg';
    if (path != null) {
      await cloud.storage
          .from('root-images')
          .uploadBinary(
            path,
            await imageBytes(row['id'] as String),
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
    }
    final deviceId = row['device_id'];
    if (deviceId != null) {
      await cloud.from('devices').upsert({
        'id': deviceId,
        'user_id': uid,
        'name': 'RHIZON',
      });
    }
    await cloud.from('measurements').upsert({
      'id': row['id'],
      'user_id': uid,
      'device_id': deviceId,
      'captured_at': row['captured_at'],
      'temperature': row['temperature'],
      'moisture': row['moisture'],
      'analysis': row['analysis'],
      'image_path': path,
    });
  }

  Future<Uint8List> imageBytes(String id, {String kind = 'original'}) async {
    final r = await http
        .get(
          Uri.parse('$api/measurements/$id/image?kind=$kind'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Image unavailable (${r.statusCode})');
    }
    return r.bodyBytes;
  }

  Future<Map<String, dynamic>> sendImage(
    Uint8List bytes, {
    double? scale,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('$api${demo ? '/demo/analyze' : '/measurements'}'),
    );
    req.headers.addAll(headers);
    req.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: 'root.jpg'),
    );
    if (scale != null) req.fields['mm_per_pixel'] = scale.toString();
    final response = await http.Response.fromStream(await req.send())
        .timeout(const Duration(seconds: 90));
    if (response.statusCode >= 400) {
      throw Exception(jsonDecode(response.body)['detail']);
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (!demo) await refresh();
    return result;
  }

  Future<Uint8List> capture() async {
    final r = await http
        .get(Uri.parse('$cameraUrl/capture'))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200 || r.bodyBytes.isEmpty) {
      throw Exception(
        t(
          'Камера недоступна. Проверьте Wi-Fi.',
          'Camera unavailable. Check Wi-Fi.',
        ),
      );
    }
    return r.bodyBytes;
  }

  @override
  void dispose() {
    ble.removeListener(_bleChanged);
    ble.dispose();
    _poll?.cancel();
    _auth?.cancel();
    super.dispose();
  }
}
