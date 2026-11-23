import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'data/local_repository.dart';
import 'features/calibration/calibration_page.dart';
import 'features/shell/app_shell.dart';
import 'features/summary/session_summary_page.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final controller = AppController(repository: LocalRepository());
  await controller.load();
  runApp(SpineLineApp(controller: controller));
}

class SpineLineApp extends StatelessWidget {
  const SpineLineApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final preview = Uri.base.queryParameters['screen'];
    Widget home;
    if (preview == 'summary' && controller.todaySessions.isNotEmpty) {
      home = SessionSummaryPage(
        record: controller.todaySessions.first,
        appController: controller,
      );
    } else if (preview == 'calibration') {
      home = CalibrationPage(onCompleted: () {});
    } else {
      home = AppShell(
        controller: controller,
        initialIndex: switch (preview) {
          'trends' => 1,
          'settings' => 2,
          _ => 0,
        },
        openMonitorOnStart: preview == 'monitor',
      );
    }

    return MaterialApp(
      title: '脊线',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );
  }
}
