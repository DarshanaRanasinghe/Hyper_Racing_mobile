import 'package:go_router/go_router.dart';
import '../features/splash/screens/splash_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/home/screens/leaderboard_screen.dart';
import '../features/home/screens/navigation_shell.dart';
import '../features/search/screens/search_screen.dart';
import '../features/search/screens/player_profile_screen.dart';
import '../features/chat/screens/bet_waiting_screen.dart';
import '../features/chat/screens/chat_list_screen.dart';
import '../features/chat/screens/chat_room_screen.dart';
import '../features/bet/screens/bet_result_screen.dart';
import '../features/bet/screens/race_waiting_screen.dart';
import '../features/dev/screens/dev_test_panel_screen.dart';
import '../features/profile/screens/edit_profile_screen.dart';
import '../features/profile/screens/profile_screen.dart';

class AppRouter {
  static const String homeTab = 'home';
  static const String searchTab = 'search';
  static const String chatTab = 'chat';
  static const String profileTab = 'profile';

  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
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
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/dev-panel',
        builder: (context, state) => const DevTestPanelScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return NavigationShell(
            navigationShell: navigationShell,
            child: navigationShell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: homeTab,
                builder: (context, state) => const HomeDashboardScreen(),
              ),
              GoRoute(
                path: '/leaderboard',
                builder: (context, state) => const LeaderboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                name: searchTab,
                builder: (context, state) => const SearchScreen(),
              ),
              GoRoute(
                path: '/player/:userId',
                builder: (context, state) => PlayerProfileScreen(
                  userId: state.pathParameters['userId']!,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chats',
                name: chatTab,
                builder: (context, state) => const ChatListScreen(),
              ),
              GoRoute(
                path: '/chat/:chatId',
                builder: (context, state) {
                  final extra = state.extra as Map<String, dynamic>;
                  return ChatRoomScreen(
                    chatId: state.pathParameters['chatId']!,
                    otherUserId: extra['otherUserId'] as String,
                    otherUsername: extra['otherUsername'] as String,
                    otherAvatarColor: extra['otherAvatarColor'] as String,
                    otherAvatarUrl: extra['otherAvatarUrl'] as String,
                  );
                },
              ),
              GoRoute(
                path: '/bet-waiting/:betId',
                builder: (context, state) {
                  final betId = state.pathParameters['betId']!;
                  final extra = state.extra as Map<String, dynamic>;
                  return BetWaitingScreen(
                    betId: betId,
                    coinAmount: extra['coinAmount'] as int,
                    otherUsername: extra['otherUsername'] as String,
                    chatId: extra['chatId'] as String,
                  );
                },
              ),
              GoRoute(
                path: '/race-waiting/:betId',
                builder: (context, state) {
                  final betId = state.pathParameters['betId']!;
                  final extra = state.extra as Map<String, dynamic>;
                  return RaceWaitingScreen(
                    betId: betId,
                    coinAmount: extra['coinAmount'] as int,
                    currentUserId: extra['currentUserId'] as String,
                    otherUsername: extra['otherUsername'] as String,
                    chatId: extra['chatId'] as String,
                  );
                },
              ),
              GoRoute(
                path: '/bet-result/:betId',
                builder: (context, state) {
                  final betId = state.pathParameters['betId']!;
                  final extra = state.extra as Map<String, dynamic>? ?? {};
                  return BetResultScreen(
                    betId: betId,
                    isWinner: extra['isWinner'] as bool,
                    coinAmount: extra['coinAmount'] as int,
                    otherUsername: extra['otherUsername'] as String,
                    currentUserId: extra['currentUserId'] as String,
                    chatId: extra['chatId'] as String,
                    otherUserId: extra['otherUserId'] as String? ?? '',
                    otherAvatarColor:
                        extra['otherAvatarColor'] as String? ?? '',
                    otherAvatarUrl: extra['otherAvatarUrl'] as String? ?? '',
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: profileTab,
                builder: (context, state) => const ProfileScreen(),
              ),
              GoRoute(
                path: '/profile/edit',
                builder: (context, state) => const EditProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
