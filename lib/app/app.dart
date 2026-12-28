import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/auth/login_screen.dart';
import '../features/shell/food_shell.dart';
import '../state/food_controller.dart';
import '../widgets/common.dart';
import 'theme.dart';

class ChizenFoodApp extends StatefulWidget {
  const ChizenFoodApp({super.key});

  @override
  State<ChizenFoodApp> createState() => _ChizenFoodAppState();
}

class _ChizenFoodAppState extends State<ChizenFoodApp> {
  late final FoodController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FoodController();
    _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FoodScope(
      controller: _controller,
      child: MaterialApp(
        title: 'CHIZEN Food',
        debugShowCheckedModeBanner: false,
        theme: buildFoodTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        scrollBehavior: const _FoodScrollBehavior(),
        home: const _RootGate(),
      ),
    );
  }
}

class _FoodScrollBehavior extends MaterialScrollBehavior {
  const _FoodScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);

    if (c.me != null && c.status == FoodStatus.ready) {
      return const FoodShell();
    }

    if (c.status == FoodStatus.failure) {
      return MessageScreen(
        icon: c.me == null ? '⚠️' : '📡',
        title: 'تعذر تحميل البيانات',
        message: c.dataError ?? 'حدث خطأ غير متوقع',
        actionLabel: '🔄 إعادة المحاولة',
        onAction: c.retry,
        secondaryLabel: c.me != null ? 'تسجيل الخروج' : null,
        onSecondary: c.me != null ? c.signOut : null,
      );
    }

    if (c.status == FoodStatus.signedOut && c.me == null) {
      return const LoginScreen();
    }

    if (c.status == FoodStatus.loading && c.me != null) {
      return const BootScreen(message: 'جاري تحميل بيانات شيزن فود...');
    }

    return const BootScreen(message: 'جاري تجهيز التطبيق...');
  }
}
