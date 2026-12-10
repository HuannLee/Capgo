import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/chat/presentation/screens/chat_list_screen.dart';
import '../../features/community/presentation/screens/community_hub_screen.dart';
import '../../features/feed/presentation/screens/comments_screen.dart';
import '../../features/feed/presentation/screens/create_post_screen.dart';
import '../../features/feed/presentation/screens/home_feed_screen.dart';
import '../../features/feed/presentation/screens/notifications_screen.dart';
import '../../features/feed/presentation/screens/search_screen.dart';
import '../../features/finance/presentation/screens/finance_overview_screen.dart';
import '../../features/games/presentation/screens/games_hub_screen.dart';
import '../../features/profile/presentation/screens/menu_screen.dart';
import '../../features/study/presentation/screens/study_utilities_hub_screen.dart';
import '../../features/testing_states/presentation/screens/testing_states_screen.dart';
import '../widgets/capgo_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/login',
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
      path: '/reset-password',
      builder: (_, _) => const ResetPasswordScreen(),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (_, _, child) => CapGoShell(child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const HomeFeedScreen(),
        ),
        GoRoute(
          path: '/chat',
          builder: (_, _) => const ChatListScreen(),
        ),
        GoRoute(
          path: '/utilities',
          builder: (_, _) => const StudyUtilitiesHubScreen(),
        ),
        GoRoute(
          path: '/games',
          builder: (_, _) => const GamesHubScreen(),
        ),
        GoRoute(
          path: '/menu',
          builder: (_, _) => const MenuScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/community',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const CommunityHubScreen(),
    ),
    GoRoute(
      path: '/feed/create',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const CreatePostScreen(),
    ),
    GoRoute(
      path: '/feed/comments/:postId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          CommentsScreen(postId: state.pathParameters['postId']!),
    ),
    GoRoute(
      path: '/feed/search',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const SearchScreen(),
    ),
    GoRoute(
      path: '/feed/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/finance',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const FinanceOverviewScreen(),
    ),
    GoRoute(
      path: '/testing-states',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const TestingStatesScreen(),
    ),
  ],
);
