// Smoke tests for SBA.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:sba/providers/bookmark_provider.dart';
import 'package:sba/providers/theme_provider.dart';
import 'package:sba/screens/home_screen.dart';
import 'package:sba/screens/splash_screen.dart';

void main() {
  testWidgets('Home renders the SBA title', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => BookmarkProvider()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('SBA'), findsOneWidget);
  });

  testWidgets('Splash shows the developer credit and app name',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onDone: () {})),
    );
    await tester.pump(); // build
    await tester.pump(const Duration(milliseconds: 700)); // let text fade in

    expect(find.text('SBA'), findsOneWidget);
    expect(find.text('Designed & built by Kalisa Ngabo Kevin'),
        findsOneWidget);

    // flush the pending auto-dismiss timer
    await tester.pump(const Duration(seconds: 3));
  });
}
