import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:workmanager/workmanager.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'utils/constants.dart';

void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) {
    NotificationService().checkAndSendNotifications();
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase for mobile
    await Firebase.initializeApp();

    // Initialize Supabase
    try {
      await Supabase.initialize(
        url: Constants.supabaseUrl,
        anonKey: Constants.supabaseAnonKey,
      );
      print('Supabase initialized successfully');
    } catch (e) {
      print('Supabase initialization failed: $e');
      // Don't throw error, let app continue with limited functionality
    }

    // Initialize Workmanager for background tasks
    try {
      await Workmanager().initialize(callbackDispatcher);
    } catch (e) {
      print('Workmanager initialization failed: $e');
    }

    // Initialize Notification Service
    try {
      await NotificationService().initialize();
    } catch (e) {
      print('Notification service initialization failed: $e');
    }
  } catch (e) {
    print('Initialization error: $e');
  }

  runApp(const TodoReminderApp());
}

class TodoReminderApp extends StatelessWidget {
  const TodoReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo Reminder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _checkInitialization();
  }

  void _checkInitialization() {
    // Wait a bit for initialization to complete
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    try {
      return StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.session != null) {
            return const HomeScreen();
          }
          return const LoginScreen();
        },
      );
    } catch (e) {
      return const Scaffold(
        body: Center(
          child: Text('Initialization error. Please restart the app.'),
        ),
      );
    }
  }
}
