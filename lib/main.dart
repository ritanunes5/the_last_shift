
import 'dart:async';

import 'package:flutter/foundation.dart';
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

class TheLastShiftApp extends StatefulWidget {
  final AuthProvider auth;

  const TheLastShiftApp({
    super.key,
    required this.auth,
  });

  @override
  State<TheLastShiftApp> createState() =>
      _TheLastShiftAppState();
}

class _TheLastShiftAppState
    extends State<TheLastShiftApp>
    with WidgetsBindingObserver {

  static const MethodChannel _immersiveChannel =
  MethodChannel('the_last_shift/immersive');

  Timer? _keyboardRestoreTimer;

  bool _keyboardWasVisible = false;

  bool get _isAndroid =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android;

  bool get _isKeyboardVisible =>
      WidgetsBinding.instance.platformDispatcher.views.any(
            (view) => view.viewInsets.bottom > 0,
      );

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _keyboardWasVisible = _isKeyboardVisible;
  }

  Future<void> _restoreImmersiveMode() async {
    if (!_isAndroid || !mounted || _isKeyboardVisible) {
      return;
    }

    final lifecycle =
        WidgetsBinding.instance.lifecycleState;

    if (lifecycle != null &&
        lifecycle != AppLifecycleState.resumed) {
      return;
    }

    try {
      await _immersiveChannel.invokeMethod<void>(
        'enableImmersive',
      );
    } on PlatformException catch (error) {
      debugPrint(
        'Erro ao recuperar modo imersivo: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      debugPrint(
        'Canal imersivo indisponível: $error',
      );
    }
  }

  @override
  void didChangeMetrics() {
    if (!_isAndroid) {
      return;
    }

    final keyboardVisible = _isKeyboardVisible;

    if (keyboardVisible) {
      _keyboardRestoreTimer?.cancel();
    }

    if (_keyboardWasVisible && !keyboardVisible) {
      _keyboardRestoreTimer?.cancel();

      _keyboardRestoreTimer = Timer(
        const Duration(milliseconds: 1100),
            () {
          unawaited(_restoreImmersiveMode());
        },
      );
    }

    _keyboardWasVisible = keyboardVisible;
  }

  @override
  void dispose() {
    _keyboardRestoreTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'The Last Shift',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      routerConfig: createRouter(widget.auth),
    );
  }
}
