import 'package:material_ui/material_ui.dart';

import 'core/store.dart';
import 'screens/auth.dart';
import 'screens/workspace.dart';

class RhizonApp extends StatelessWidget {
  const RhizonApp({super.key, required this.store});
  final ResearchStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => MaterialApp(
      title: 'RHIZON',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Manrope',
        scaffoldBackgroundColor: const Color(0xFF081520),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF79E8C3),
          onPrimary: Color(0xFF09271F),
          surface: Color(0xFF132632),
          onSurface: Color(0xFFF0F6F6),
          onSurfaceVariant: Color(0xFFB2C3CA),
          outline: Color(0xFF46616F),
          secondary: Color(0xFFFFAA8E),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xAA14212B),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 20,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF304451)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF79E8C3), width: 1.4),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 50),
            foregroundColor: const Color(0xFFE3ECEF),
            side: const BorderSide(color: Color(0xFF46616F)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xEB10212D),
          indicatorColor: Color(0xFF79E8C3),
        ),
        navigationRailTheme: const NavigationRailThemeData(
          backgroundColor: Color(0x9910202C),
          indicatorColor: Color(0xFF79E8C3),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: store.signedIn || store.demo
          ? Workspace(store: store)
          : AuthScreen(store: store),
    ),
  );
}
