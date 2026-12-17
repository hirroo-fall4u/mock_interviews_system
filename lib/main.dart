import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/providers/auth_provider.dart';
import 'features/home/providers/interview_history_provider.dart';
import 'features/interview_setup/providers/interview_setup_provider.dart';
import 'features/live_interview/providers/live_interview_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AiMockInterviewApp());
}

class AiMockInterviewApp extends StatefulWidget {
  const AiMockInterviewApp({super.key});

  @override
  State<AiMockInterviewApp> createState() => _AiMockInterviewAppState();
}

class _AiMockInterviewAppState extends State<AiMockInterviewApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _router = createAppRouter(_authProvider);
  }

  @override
  void dispose() {
    _router.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<InterviewHistoryProvider>(
          create: (_) => InterviewHistoryProvider(),
        ),
        ChangeNotifierProvider<InterviewSetupProvider>(
          create: (_) => InterviewSetupProvider(),
        ),
        ChangeNotifierProvider<LiveInterviewProvider>(
          create: (_) => LiveInterviewProvider(),
        ),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}
