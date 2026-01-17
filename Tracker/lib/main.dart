import 'package:flutter/material.dart';
import 'services/tree_service.dart';
import 'screens/tree_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TreeService.initHive();

  // Initialize sample data on first run
  final treeService = TreeService();
  await treeService.initializeSampleData();

  runApp(const TrackerApp());
}

class TrackerApp extends StatelessWidget {
  const TrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'lists',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFFFFF),
          surface: Color(0xFF000000),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
          bodyMedium: TextStyle(
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.w300,
            letterSpacing: 0.3,
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF1a1a1a),
          surfaceTintColor: Colors.transparent,
        ),
        useMaterial3: true,
      ),
      home: const TreeScreen(),
    );
  }
}
