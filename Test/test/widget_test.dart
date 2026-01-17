// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quant/main.dart';
import 'package:quant/state/app_state.dart';

void main() {
  testWidgets('App builds main screen', (WidgetTester tester) async {
    WidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();

    await tester.pumpWidget(ArithmeticApp(state: state));
    // Expect a vertical ellipsis icon for settings in the nav bar
    expect(find.byIcon(CupertinoIcons.ellipsis_vertical), findsOneWidget);
  });
}
