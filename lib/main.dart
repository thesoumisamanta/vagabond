import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vagabond/core/di/injection_container.dart';
import 'package:vagabond/core/network/api_endpoints.dart';
import 'package:vagabond/core/routing/app_router.dart';
import 'package:vagabond/core/services/notification_service.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_event.dart';
import 'package:vagabond/features/post/presentation/bloc/post_bloc.dart';
import 'package:vagabond/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';
import 'package:vagabond/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initDependencyInjection();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await NotificationService.initialize();

  // Pass all uncaught Flutter errors to Crashlytics
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  const MethodChannel channel = MethodChannel("app.vagabond.com/config");
  final String? baseUrl = await channel.invokeMethod("getBaseUrl");
  ApiEndpoints.baseUrl = baseUrl ?? '';

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  late final FirebaseAnalyticsObserver _observer = FirebaseAnalyticsObserver(analytics: _analytics);
  late final GoRouter _router = appRouter(_observer);
  late final AuthBloc _authBloc = sl<AuthBloc>()..add(const AppStarted());

  @override
  void initState() {
    super.initState();
    NotificationService.setCallbacks(
      onTokenRefresh: (token) async {
        _authBloc.add(SyncFcmTokenRequested(token: token));
      },
      onNotificationTap: (data) {
        final chatId = data['chatId']?.toString();
        final postId = data['postId']?.toString();
        final userId = data['userId']?.toString();
        if (chatId != null && chatId.isNotEmpty) {
          _router.push('/chat/$chatId');
        } else if (postId != null && postId.isNotEmpty) {
          _router.push('/post/$postId');
        } else if (userId != null && userId.isNotEmpty) {
          _router.push('/profile/$userId');
        } else {
          _router.push('/notifications');
        }
      },
    );
  }

  @override
  void dispose() {
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider<PostBloc>(create: (context) => sl<PostBloc>()),
        BlocProvider<ChatBloc>(create: (context) => sl<ChatBloc>()),
        BlocProvider<NotificationBloc>(create: (context) => sl<NotificationBloc>()),
        BlocProvider<StoryBloc>(create: (context) => sl<StoryBloc>()),
      ],
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: MaterialApp.router(
          title: AppStrings.appTitle,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              systemOverlayStyle: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
              ),
            ),
          ),
          routerConfig: _router,
        ),
      ),
    );
  }
}
