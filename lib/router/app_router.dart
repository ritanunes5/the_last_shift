import 'package:go_router/go_router.dart';

import '../models/night.dart';
import '../game/admin_test_config.dart';
import '../providers/auth_provider.dart';
import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_users_screen.dart';
import '../screens/admin_test_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/reset_password_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_menu_screen.dart';
import '../screens/register_screen.dart';
import '../screens/leaderboard_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/night_selection_screen.dart';
import '../screens/character_selection_screen.dart';
import '../screens/configured_game_screen.dart';
import '../screens/admin_scores_screen.dart';
import '../screens/admin_game_settings_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/about_screen.dart';
import '../screens/admin_notifications_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  const publicRoutes = ['/login', '/register', '/forgot', '/reset-password'];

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

      if (!loggedIn && !goingToPublic) {
        return '/login';
      }

      if (loggedIn && goingToPublic) {
        return '/menu';
      }

      final isAdminRoute = location.startsWith('/admin');

      if (loggedIn && isAdminRoute && !auth.isAdmin) {
        return '/menu';
      }

      final isAdminTestRoute =
          location == '/admin/test' || location.startsWith('/admin/test/');

      if (isAdminTestRoute && !auth.canAccessAdminTest) {
        return '/menu';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),

      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),

      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),

      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),

      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),

      GoRoute(path: '/menu', builder: (_, _) => const MainMenuScreen()),

      GoRoute(
        path: '/select-night',
        builder: (_, _) => const NightSelectionScreen(),
      ),

      GoRoute(
        path: '/select-character',
        redirect: (_, state) {
          if (state.extra is! Night) {
            return '/select-night';
          }

          return null;
        },
        builder: (_, state) =>
            CharacterSelectionScreen(night: state.extra as Night),
      ),

      GoRoute(
        path: '/game',
        redirect: (_, state) {
          final data = state.extra;

          if (data is! Map<String, dynamic> ||
              data['characterAsset'] is! String ||
              data['nightId'] is! int ||
              data['nightNumber'] is! int) {
            return '/select-night';
          }

          return null;
        },
        builder: (_, state) {
          final data = state.extra as Map<String, dynamic>;

          return ConfiguredGameScreen(
            characterAsset: data['characterAsset'] as String,
            nightId: data['nightId'] as int,
            nightNumber: data['nightNumber'] as int,
          );
        },
      ),

      // NOTIFICACOES DO JOGADOR
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),

      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),

      GoRoute(path: '/ranking', builder: (_, _) => const LeaderboardScreen()),

      GoRoute(path: '/admin', builder: (_, _) => const AdminDashboardScreen()),

      GoRoute(
        path: '/admin/users',
        builder: (_, _) => const AdminUsersScreen(),
      ),

      // ENVIO ADMINISTRATIVO DE NOTIFICACOES
      GoRoute(
        path: '/admin/notifications',
        redirect: (_, _) async {
          final allowed = await auth.verifyAdminTestAccess();

          if (!allowed) {
            return auth.isLoggedIn ? '/menu' : '/login';
          }

          return null;
        },
        builder: (_, _) => const AdminNotificationsScreen(),
      ),

      GoRoute(
        path: '/admin/scores',
        redirect: (_, _) async {
          final allowed = await auth.verifyAdminTestAccess();

          if (!allowed) {
            return auth.isLoggedIn ? '/menu' : '/login';
          }

          return null;
        },
        builder: (_, _) => const AdminScoresScreen(),
      ),

      GoRoute(
        path: '/admin/game-settings',
        redirect: (_, _) async {
          final allowed = await auth.verifyAdminTestAccess();

          if (!allowed) {
            return auth.isLoggedIn ? '/menu' : '/login';
          }

          return null;
        },
        builder: (_, _) => const AdminGameSettingsScreen(),
      ),

      // MODO DE TESTE EXCLUSIVO PARA ADMINISTRADORES
      GoRoute(
        path: '/admin/test/game',
        redirect: (_, state) async {
          final allowed = await auth.verifyAdminTestAccess();

          if (!allowed) {
            return auth.isLoggedIn ? '/menu' : '/login';
          }

          final config = state.extra;

          if (config is! AdminTestConfig) {
            return '/admin/test';
          }

          if (config.nightNumber < 1 || config.nightNumber > 3) {
            return '/admin/test';
          }

          return null;
        },
        builder: (_, state) {
          final config = state.extra as AdminTestConfig;

          return ConfiguredGameScreen(
            characterAsset: config.characterAsset,
            nightNumber: config.nightNumber,
            testConfig: config,
          );
        },
      ),

      GoRoute(
        path: '/admin/test',
        redirect: (_, _) async {
          final allowed = await auth.verifyAdminTestAccess();

          if (!allowed) {
            return auth.isLoggedIn ? '/menu' : '/login';
          }

          return null;
        },
        builder: (_, _) => const AdminTestScreen(),
      ),
    ],
  );
}
