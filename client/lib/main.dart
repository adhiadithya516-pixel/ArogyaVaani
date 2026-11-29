import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'config/api_config.dart';
import 'providers/auth_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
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
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    final authProvider = context.read<AuthProvider>();

    _router = GoRouter(
      initialLocation: '/login',

      refreshListenable: authProvider,

      redirect: (context, state) {
        final isAuthenticated = authProvider.isAuthenticated;
        final location = state.matchedLocation;


        final isPublicRoute =
            location == '/login' ||
            location == '/register' ||
            location == '/forgot-password';

        // Allow backend connectivity testing without login.
        if (location == '/backend-test') {
          return null;
        }

        // Prevent unauthenticated users from accessing protected routes.
        if (!isAuthenticated && !isPublicRoute) {
          return '/login';
        }

        // Prevent authenticated users from returning to authentication screens.
        if (isAuthenticated && isPublicRoute) {
          return '/dashboard';
        }

        return null;
      },

      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),

        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),

        GoRoute(
          path: '/forgot-password',
          builder: (context, state) =>
              const ForgotPasswordScreen(),
        ),

        GoRoute(
          path: '/dashboard',
          builder: (context, state) =>
              const DashboardScreen(),
        ),

        GoRoute(
          path: '/backend-test',
          builder: (context, state) =>
              const BackendTestScreen(),
        ),
      ],

      errorBuilder: (context, state) {
        return Scaffold(
          body: Center(
            child: Text(
              'Page not found: ${state.error}',
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ArogyaVaani',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
        ),
        useMaterial3: true,
      ),
    );
  }
}

// BACKEND CONNECTIVITY TEST SCREEN

class BackendTestScreen extends StatefulWidget {
  const BackendTestScreen({super.key});

  @override
  State<BackendTestScreen> createState() =>
      _BackendTestScreenState();
}

class _BackendTestScreenState
    extends State<BackendTestScreen> {
  String status = 'Checking backend connection...';

  bool isConnected = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    checkBackend();
  }

  Future<void> checkBackend() async {
    setState(() {
      isLoading = true;
      status = 'Checking backend connection...';
    });

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/health'),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200 &&
          data is Map &&
          data['status'] == 'ok') {
        setState(() {
          isConnected = true;
          status = data['message'] ??
              'Backend connected successfully!';
        });
      } else {
        setState(() {
          isConnected = false;
          status =
              'Backend returned an unexpected response.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isConnected = false;
        status = 'Connection failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ArogyaVaani Backend Test'),
        centerTitle: true,
      ),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLoading
                    ? Icons.sync
                    : isConnected
                        ? Icons.check_circle
                        : Icons.error,
                size: 70,
                color: isLoading
                    ? Colors.orange
                    : isConnected
                        ? Colors.green
                        : Colors.red,
              ),

              const SizedBox(height: 20),

              const Text(
                'Backend Connectivity',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                status,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed:
                    isLoading ? null : checkBackend,
                child: const Text('Retry Connection'),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}