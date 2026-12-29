import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/screens/admin_dashboard_screen.dart';
import '../../features/admin/screens/associate_dashboard_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/home/screens/home_shell.dart';
import '../../features/houses/screens/add_edit_house_screen.dart';
import '../../features/houses/screens/house_detail_screen.dart';
import '../../features/houses/screens/my_houses_screen.dart';
import '../../features/messages/screens/chat_screen.dart';
import '../../features/payments/screens/pass_payment_screen.dart';

class _RouterAuthRefresh extends ChangeNotifier {
  _RouterAuthRefresh(Ref ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterAuthRefresh(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;

      final authState = ref.read(authProvider);
      if (authState.isLoading) return null;

      final user = authState.value;
      final isAuthPage = loc == '/login' || loc == '/register';

      if (user == null && !isAuthPage) {
        if (loc.startsWith('/house/')) {
          return '/login?redirect=${Uri.encodeComponent(loc)}';
        }
        return '/login';
      }

      if (user != null) {
        final isPrivileged = user.isPrivileged;
        final isOwnerPublishing = user.isOwner &&
            (loc == '/add-house' ||
                loc == '/my-houses' ||
                loc.startsWith('/edit-house/'));
        final hasActivePass = user.hasActivePass;
        final isPaywall = loc == '/payment-pass';

        if (!isPrivileged &&
            !isOwnerPublishing &&
            !hasActivePass &&
            !isPaywall &&
            !isAuthPage) {
          return '/payment-pass';
        }

        if ((hasActivePass || isPrivileged) && isPaywall) {
          return '/';
        }

        if (loc.startsWith('/admin') && !user.isAdmin && !user.isSubAdmin) {
          return '/';
        }

        if (loc.startsWith('/associate') && !user.isAssociate) {
          return '/';
        }

        if (isAuthPage) {
          return '/';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (_, _) => const HomeShell(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) {
          final redirect = state.uri.queryParameters['redirect'];
          return LoginScreen(redirectPath: redirect);
        },
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/add-house',
        builder: (_, _) => const AddEditHouseScreen(),
      ),
      GoRoute(
        path: '/my-houses',
        builder: (_, _) => const MyHousesScreen(),
      ),
      GoRoute(
        path: '/edit-house/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return AddEditHouseScreen(houseId: id);
        },
      ),
      GoRoute(
        path: '/house/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return HouseDetailScreen(houseId: id);
        },
      ),
      GoRoute(
        path: '/payment-pass',
        builder: (_, _) => const PassPaymentScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/dashboard',
        builder: (_, _) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/chat/:houseId/:userId',
        builder: (_, state) {
          final houseId =
              int.tryParse(state.pathParameters['houseId'] ?? '') ?? 0;
          final userId =
              int.tryParse(state.pathParameters['userId'] ?? '') ?? 0;
          final name = state.uri.queryParameters['name'] ?? 'Propriétaire';
          final house = state.uri.queryParameters['house'] ?? '';
          return ChatScreen(
            houseId: houseId,
            otherUserId: userId,
            otherUserName: name,
            houseTitle: house,
          );
        },
      ),
      GoRoute(
        path: '/associate',
        builder: (_, _) => const AssociateDashboardScreen(),
      ),
      GoRoute(
        path: '/associate/dashboard',
        builder: (_, _) => const AssociateDashboardScreen(),
      ),
    ],
  );
});
