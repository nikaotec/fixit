import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'firebase_options.dart';
import 'providers/user_provider.dart';
import 'presentation/providers/route_provider.dart';
import 'presentation/providers/schedule_provider.dart';
import 'presentation/screens/agenda_screen.dart';
import 'presentation/screens/availability_config_screen.dart';
import 'presentation/screens/assign_order_screen.dart';
import 'presentation/screens/manager_monitoring_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'presentation/widgets/voice_command_overlay.dart';
import 'theme/app_theme.dart';
import 'screens/dashboard_screen.dart';
import 'services/local_notification_service.dart';
import 'services/push_notification_service.dart';
import 'screens/quotation_editor_screen.dart';
import 'screens/quotation_preview_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/route_screen.dart';
import 'screens/tracking_share_screen.dart';
import 'screens/order_tracking_screen.dart';
import 'screens/technician_search_screen.dart';
import 'models/user_profile.dart';

import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'core/di/injection.dart';
import 'services/offline_sync_manager.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await FMTCObjectBoxBackend().initialise();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Ignore missing .env in non-dev environments.
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final firestore = FirebaseFirestore.instance;
  firestore.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await LocalNotificationService.initialize();
  await setupDependencies();
  await OfflineSyncManager.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()..tryAutoLogin()),
        ChangeNotifierProvider(create: (_) => RouteProvider()),
        ChangeNotifierProvider(create: (_) => ScheduleProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  GoRouter? _router;
  bool _pushInitialized = false;
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_router == null) {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      _router = GoRouter(
        refreshListenable: userProvider,
        initialLocation: '/splash',
        observers: [FirebaseAnalyticsObserver(analytics: _analytics)],
        routes: [
          GoRoute(
            path: '/splash',
            builder: (context, state) => const AnimatedSplashScreen(),
          ),
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(path: '/login', builder: (context, state) => LoginScreen()),
          GoRoute(
            path: '/quotation-editor/:orderId',
            builder: (context, state) => QuotationEditorScreen(
              orderId: state.pathParameters['orderId']!,
              initialDescription: state.uri.queryParameters['itemDescription'],
            ),
          ),
          GoRoute(
            path: '/quotation-preview/:quotationId',
            builder: (context, state) => QuotationPreviewScreen(
              quotationId: state.pathParameters['quotationId']!,
            ),
          ),
          GoRoute(
            path: '/edit-profile',
            builder: (context, state) =>
                EditProfileScreen(profile: state.extra as UserProfileModel),
          ),
          GoRoute(
            path: '/route',
            builder: (context, state) => const RouteScreen(),
          ),
          GoRoute(
            path: '/tracking-share/:orderId',
            builder: (context, state) => TrackingShareScreen(
              orderId: state.pathParameters['orderId']!,
            ),
          ),
          GoRoute(
            path: '/track/:orderId/:hash',
            builder: (context, state) => OrderTrackingScreen(
              orderId: state.pathParameters['orderId']!,
              trackingHash: state.pathParameters['hash']!,
            ),
          ),
          GoRoute(
            path: '/technician-search',
            builder: (context, state) => const TechnicianSearchScreen(),
          ),
          GoRoute(
            path: '/agenda',
            builder: (context, state) => const AgendaScreen(),
          ),
          GoRoute(
            path: '/agenda/config',
            builder: (context, state) => const AvailabilityConfigScreen(),
          ),
          GoRoute(
            path: '/agenda/monitoring',
            builder: (context, state) => const ManagerMonitoringScreen(),
          ),
          GoRoute(
            path: '/agenda/assign/:orderId',
            builder: (context, state) => AssignOrderScreen(
              orderId: state.pathParameters['orderId']!,
            ),
          ),
        ],
        redirect: (context, state) {
          final loc = state.uri.toString();
          if (loc == '/splash') return null;

          final isLoggingIn = loc == '/login';
          if (!userProvider.isAuthenticated) {
            return isLoggingIn ? null : '/login';
          }
          if (isLoggingIn) {
            return '/';
          }
          return null;
        },
      );
    }
    if (!_pushInitialized) {
      _pushInitialized = true;
      PushNotificationService.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return MaterialApp.router(
      key: ValueKey('app_${userProvider.locale.languageCode}_${userProvider.locale.countryCode}'),
      title: 'FixIt',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: userProvider.themeMode,
      locale: userProvider.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      builder: (context, child) {
        return VoiceCommandOverlay(child: child!);
      },
    );
  }
}
