import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/services/notification_service.dart';
import 'viewmodels/settings_model.dart';
import 'viewmodels/task_store.dart';
import 'views/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 全屏沉浸：内容延伸到状态栏与导航栏下方，自己用 SafeArea 控制留白
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final settings = SettingsModel();
  await settings.load();

  // 通知初始化失败不影响使用，内部已经兜住
  await NotificationService.instance.init();
  await settings.applyNotifications();

  final store = TaskStore();
  // 不阻塞首帧：先让界面起来（显示骨架），数据到了再刷新
  store.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: store),
      ],
      child: const WeekListApp(),
    ),
  );
}

class WeekListApp extends StatelessWidget {
  const WeekListApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();

    return MaterialApp(
      title: 'WeekList',
      debugShowCheckedModeBanner: false,
      // 系统组件（时间选择器、日期选择器等）走中文
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      locale: const Locale('zh', 'CN'),
      themeMode: settings.themeMode,
      theme: AppTheme.build(
        accent: settings.accent,
        brightness: Brightness.light,
        fontScale: settings.fontScale,
      ),
      darkTheme: AppTheme.build(
        accent: settings.accent,
        brightness: Brightness.dark,
        fontScale: settings.fontScale,
      ),
      home: const HomeShell(),
      builder: (context, child) {
        // 锁住文字缩放，避免系统超大字号把版式撑烂（字体大小在应用内可调）
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
