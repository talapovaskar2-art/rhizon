import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() main) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Load the exact SDK Roboto/Material glyphs; Ahem test fonts cannot review RU UI.
  const base = 'test/fonts';
  for (final pair in {
    'Roboto': '$base/roboto-regular.ttf',
    'MaterialIcons': '$base/materialicons-regular.otf',
    'Manrope': 'assets/Manrope.ttf',
  }.entries) {
    final loader = FontLoader(pair.key);
    final bytes = await File(pair.value).readAsBytes();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
  await main();
}
