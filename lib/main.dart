import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'data/repository/auth_repository.dart';
import 'data/repository/couple_repository.dart';
import 'data/repository/date_repository.dart';
import 'data/repository/moment_repository.dart';
import 'package:home_widget/home_widget.dart';

import 'data/utils/fcm_service.dart';
import 'data/utils/widget_callback.dart';
import 'firebase_options.dart';
import 'ui/auth/auth_provider.dart';
import 'ui/couple/couple_provider.dart';
import 'ui/dates/date_provider.dart';
import 'ui/home/home_provider.dart';
import 'ui/moment/moment_provider.dart';
import 'ui/splash/splash_screen.dart';
import 'ui/theme/app_theme.dart';
import 'data/utils/app_log.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // FCM (Batch 2): handler latar untuk menyegarkan widget saat
    // aplikasi ditutup + fondasi token perangkat. Kegagalan FCM
    // tidak boleh menghalangi aplikasi berjalan.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    // Tombol reaksi cepat di widget: callback latar, tanpa buka aplikasi.
    await HomeWidget.registerInteractivityCallback(widgetInteractivityCallback);
    await FcmService.initialize();
  } catch (e, stack) {
    AppLog.error('Main', 'Firebase initialization failed', e, stack);
  }

  // Inisialisasi locale formatting tanggal (id_ID) untuk intl
  try {
    await initializeDateFormatting('id_ID', null);
  } catch (e) {
    AppLog.error('Main', 'DateFormatting initialization failed', e);
  }

  runApp(const OurSpaceApp());
}

class OurSpaceApp extends StatelessWidget {
  const OurSpaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Repositories
        Provider<AuthRepository>(create: (_) => AuthRepository()),
        Provider<CoupleRepository>(create: (_) => CoupleRepository()),
        Provider<MomentRepository>(create: (_) => MomentRepository()),
        Provider<DateRepository>(create: (_) => DateRepository()),

        // Providers (ChangeNotifiers)
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            repository: context.read<AuthRepository>(),
          ),
        ),
        ChangeNotifierProvider<CoupleProvider>(
          create: (context) => CoupleProvider(
            repository: context.read<CoupleRepository>(),
          ),
        ),
        ChangeNotifierProvider<MomentProvider>(
          create: (context) => MomentProvider(
            repository: context.read<MomentRepository>(),
          ),
        ),
        ChangeNotifierProvider<DateProvider>(
          create: (context) => DateProvider(
            repository: context.read<DateRepository>(),
          ),
        ),
        ChangeNotifierProvider<HomeProvider>(
          create: (context) => HomeProvider(
            coupleRepository: context.read<CoupleRepository>(),
            momentRepository: context.read<MomentRepository>(),
            dateRepository: context.read<DateRepository>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'OurSpace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const SplashScreen(),
      ),
    );
  }
}
