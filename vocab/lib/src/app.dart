import 'package:flutter/cupertino.dart';
import 'styles/app_colors.dart';
import 'home_page.dart';

class VocabTrainerApp extends StatelessWidget {
  const VocabTrainerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      title: 'Vocabulary Trainer',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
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
      home: VocabHomePage(),
    );
  }
}
