
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_users_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/reset_password_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_menu_screen.dart';
import '../screens/register_screen.dart';
import '../screens/leaderboard_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/character_selection_screen.dart';
import '../screens/game_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  const publicRoutes = [
    '/login',
    '/register',
    '/forgot',
    '/reset-password',
  ];

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isLoggedIn;
      final location = state.matchedLocation;
      final goingToPublic = publicRoutes.contains(location);

      if (auth.isRecoveringPassword) {
        if (location != '/reset-password') {
          return '/reset-password';
        }
        return null;
      }

      if (location == '/reset-password') {
        return null;
      }

      if (!loggedIn && !goingToPublic) return '/login';

      if (loggedIn && goingToPublic) return '/menu';

      final isAdminRoute = location.startsWith('/admin');
      if (loggedIn && isAdminRoute && !auth.isAdmin) return '/menu';

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/menu',
        builder: (_, _) => const MainMenuScreen(),
      ),
      GoRoute(
        path: '/select-character',
        builder: (_, _) => const CharacterSelectionScreen(),
      ),
      GoRoute(
        path: '/game',
        builder: (_, state) => GameScreen(
          characterAsset: state.extra as String,
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/ranking',
        builder: (_, _) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (_, _) => const AdminUsersScreen(),
      ),
    ],
  );
}
