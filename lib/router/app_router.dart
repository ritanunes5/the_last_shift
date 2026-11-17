import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_menu_screen.dart';
import '../screens/register_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  const publicRoutes = ['/login', '/register', '/forgot'];

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isLoggedIn;
      final goingToPublic = publicRoutes.contains(state.matchedLocation);

      if (!loggedIn && !goingToPublic) return '/login';
      if (loggedIn && goingToPublic) return '/menu';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/menu', builder: (_, _) => const MainMenuScreen()),
    ],
  );
}