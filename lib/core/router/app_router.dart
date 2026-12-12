import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/chat/presentation/screens/chat_list_screen.dart';
import '../../features/chat/presentation/screens/chat_room_screen.dart';
import '../../features/chat/presentation/screens/chat_secondary_screens.dart';
import '../../features/chat/presentation/screens/friends_screens.dart';
import '../../features/chat/presentation/screens/group_management_screens.dart';
import '../../features/chat/presentation/screens/video_call_screens.dart';
import '../../features/community/presentation/screens/campus_events_screens.dart';
import '../../features/community/presentation/screens/campus_utilities_screens.dart';
import '../../features/community/presentation/screens/community_detail_screen.dart';
import '../../features/community/presentation/screens/community_hub_screen.dart';
import '../../features/feed/presentation/screens/comments_screen.dart';
import '../../features/feed/presentation/screens/create_post_screen.dart';
import '../../features/feed/presentation/screens/home_feed_screen.dart';
import '../../features/feed/presentation/screens/notifications_screen.dart';
import '../../features/feed/presentation/screens/search_screen.dart';
import '../../features/finance/presentation/screens/finance_budget_report_screen.dart';
import '../../features/finance/presentation/screens/finance_group_screen.dart';
import '../../features/finance/presentation/screens/finance_overview_screen.dart';
import '../../features/finance/presentation/screens/finance_savings_recurring_screen.dart';
import '../../features/finance/presentation/screens/transaction_form_screen.dart';
import '../../features/finance/presentation/screens/transaction_history_screen.dart';
import '../../features/games/presentation/screens/game_rules_screen.dart';
import '../../features/games/presentation/screens/games_hub_screen.dart';
import '../../features/games/presentation/screens/games_leaderboard_screen.dart';
import '../../features/games/presentation/screens/sliding_puzzle_screen.dart';
import '../../features/games/presentation/screens/xo_game_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/menu_screen.dart';
import '../../features/profile/presentation/screens/privacy_security_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/saved_items_screen.dart';
import '../../features/profile/presentation/screens/settings_preferences_screen.dart';
import '../../features/study/presentation/screens/semester_plan_screen.dart';
import '../../features/study/presentation/screens/self_study_screen.dart';
import '../../features/study/presentation/screens/semester_transcript_screen.dart';
import '../../features/documents/library_screen.dart';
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
          routes: [
            GoRoute(
              path: 'documents',
              builder: (_, _) => const LibraryScreen(),
            ),
            GoRoute(
              path: 'self-study',
              builder: (_, _) =>
                  const SelfStudyAccountScope(builder: SelfStudyScreen.new),
            ),
          ],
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
      path: '/community/events',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const CampusEventsScreen(),
    ),
    GoRoute(
      path: '/community/events/:eventId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          EventDetailScreen(eventId: state.pathParameters['eventId']!),
    ),
    GoRoute(
      path: '/community/map',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const CampusMapScreen(),
    ),
    GoRoute(
      path: '/community/rooms',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const StudyRoomBookingScreen(),
    ),
    GoRoute(
      path: '/community/lost-found',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const LostFoundScreen(),
    ),
    GoRoute(
      path: '/community/:communityId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          CommunityDetailScreen(communityId: state.pathParameters['communityId']!),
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
      path: '/chat/search',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const ChatSearchScreen(),
    ),
    GoRoute(
      path: '/chat/new',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const NewMessageScreen(),
    ),
    GoRoute(
      path: '/chat/create-group',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const CreateGroupScreen(),
    ),
    GoRoute(
      path: '/chat/scheduled',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const ScheduledMessagesScreen(),
    ),
    GoRoute(
      path: '/chat/friends',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const FriendsHubScreen(),
    ),
    GoRoute(
      path: '/chat/peer/:peerId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          PeerProfileScreen(peerId: state.pathParameters['peerId']!),
    ),
    GoRoute(
      path: '/chat/room/:conversationId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          ChatRoomScreen(conversationId: state.pathParameters['conversationId']!),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/info',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          GroupInfoScreen(conversationId: state.pathParameters['conversationId']!),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/media',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => GroupSharedMediaScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/members',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => GroupMembersScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/permissions',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => GroupPermissionsScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/polls',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => GroupPollsScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
    GoRoute(
      path: '/chat/group/:conversationId/pinned',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => PinnedBoardScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
    GoRoute(
      path: '/chat/call/:conversationId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => VideoCallScreen(
        conversationId: state.pathParameters['conversationId']!,
        initialMode: state.uri.queryParameters['mode'] ?? 'outgoing',
      ),
    ),
    GoRoute(
      path: '/utilities/semesters',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const SemesterPlanScreen(),
    ),
    GoRoute(
      path: '/utilities/grades',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const SemesterTranscriptScreen(),
    ),
    GoRoute(
      path: '/finance',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const FinanceOverviewScreen(),
    ),
    GoRoute(
      path: '/finance/add',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => TransactionFormScreen(
        autoOpenOcr: state.uri.queryParameters['ocr'] == '1',
      ),
    ),
    GoRoute(
      path: '/finance/edit/:txId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => TransactionFormScreen(
        transactionId: state.pathParameters['txId'],
      ),
    ),
    GoRoute(
      path: '/finance/history',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const TransactionHistoryScreen(),
    ),
    GoRoute(
      path: '/finance/budget-report',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => FinanceBudgetReportScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0,
      ),
    ),
    GoRoute(
      path: '/finance/savings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => FinanceSavingsRecurringScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0,
      ),
    ),
    GoRoute(
      path: '/finance/group',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => FinanceGroupScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0,
      ),
    ),
    GoRoute(
      path: '/games/leaderboard',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const GamesLeaderboardScreen(),
    ),
    GoRoute(
      path: '/games/rules',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const GameRulesScreen(),
    ),
    GoRoute(
      path: '/games/xo',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const XoGameScreen(),
    ),
    GoRoute(
      path: '/games/puzzle',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const SlidingPuzzleScreen(),
    ),
    GoRoute(
      path: '/profile',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/profile/edit',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const EditProfileScreen(),
    ),
    GoRoute(
      path: '/profile/saved',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const SavedItemsScreen(),
    ),
    GoRoute(
      path: '/profile/privacy-security',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => PrivacySecurityScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0,
      ),
    ),
    GoRoute(
      path: '/profile/settings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => SettingsPreferencesScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0,
      ),
    ),
    GoRoute(
      path: '/testing-states',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, _) => const TestingStatesScreen(),
    ),
  ],
);
