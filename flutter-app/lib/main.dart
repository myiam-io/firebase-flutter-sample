import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myiam_firebase_flutter_sdk/myiam_firebase_flutter_sdk.dart';
import 'package:myiam_flutter_sdk/myiam_flutter_sdk.dart';

import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/dashboard_screen.dart';

const _useEmulator = bool.fromEnvironment('USE_EMULATOR')
    || String.fromEnvironment('USE_EMULATOR') == 'true'; // dart-define-from-file 호환

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (_useEmulator) {
    await _connectToEmulators();
  }

  runApp(
    ProviderScope(
      overrides: [
        authConfigProvider.overrideWithValue(
          const MyiamConfig(
            serviceUid: String.fromEnvironment('SERVICE_UID'),
            oauth2ClientId: String.fromEnvironment('OAUTH2_CLIENT_ID'),
            apiKey: String.fromEnvironment('API_KEY'),
            redirectScheme: String.fromEnvironment('REDIRECT_SCHEME'),
            redirectHost: String.fromEnvironment('REDIRECT_HOST'),
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

Future<void> _connectToEmulators() async {
  final host = (!kIsWeb && Platform.isAndroid) ? '10.0.2.2' : 'localhost';
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(firebaseAuthProvider);

    return MaterialApp(
      title: 'MyIAM + Firebase',
      theme: ThemeData(
        colorSchemeSeed: Colors.deepOrange,
        useMaterial3: true,
      ),
      home: switch (authState) {
        FirebaseAuthLoading() => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        FirebaseAuthAuthenticated() => const DashboardScreen(),
        FirebaseAuthUnauthenticated() => const HomeScreen(),
        FirebaseAuthError() => const HomeScreen(),
      },
    );
  }
}
