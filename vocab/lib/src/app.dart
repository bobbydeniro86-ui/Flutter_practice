import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'styles/app_colors.dart';
import 'home_page.dart';

/// The root widget for the Vocabulary Trainer app.
/// 
/// Uses Cupertino styling with dark theme for a clean, modern look.
/// Error handling is built into the widget tree via ErrorWidget customization.
class VocabTrainerApp extends StatefulWidget {
  const VocabTrainerApp({super.key});

  @override
  State<VocabTrainerApp> createState() => _VocabTrainerAppState();
}

class _VocabTrainerAppState extends State<VocabTrainerApp> {
  @override
  void initState() {
    super.initState();
    _setupErrorHandling();
  }
  
  /// Sets up custom error widget for production builds
  void _setupErrorHandling() {
    // Customize error widget for production - shows friendly message instead of red screen
    ErrorWidget.builder = (FlutterErrorDetails details) {
      // Log error in debug mode
      if (kDebugMode) {
        debugPrint('ErrorWidget triggered: ${details.exceptionAsString()}');
      }
      
      return Container(
        color: AppColors.background,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.exclamationmark_triangle,
                color: AppColors.secondaryText,
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                kDebugMode 
                    ? details.exceptionAsString().length > 200
                        ? '${details.exceptionAsString().substring(0, 200)}...'
                        : details.exceptionAsString()
                    : 'Please restart the app',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w300,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Vocabulary Trainer',
      debugShowCheckedModeBanner: false,
      theme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: AppColors.mint,
        scaffoldBackgroundColor: AppColors.background,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(
            color: AppColors.primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.15,
          ),
          navActionTextStyle: TextStyle(
            color: AppColors.primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w300,
          ),
          navTitleTextStyle: TextStyle(
            color: AppColors.primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      // Wrap home in a builder to catch any errors during navigation
      builder: (context, child) {
        return MediaQuery(
          // Prevent text scaling from breaking layouts
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.8, 1.3),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const VocabHomePage(),
    );
  }
}
