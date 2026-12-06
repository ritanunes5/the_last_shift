import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'env.dart';
import 'providers/auth_provider.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  final auth = AuthProvider();
  if (auth.isLoggedIn) {
    await auth.loadProfile();
  }

  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: TheLastShiftApp(auth: auth),
    ),
  );
}

class TheLastShiftApp extends StatelessWidget {
  final AuthProvider auth;
  const TheLastShiftApp({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'The Last Shift',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      routerConfig: createRouter(auth),
    );
  }
}