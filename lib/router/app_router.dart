import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/food_log/screens/log_food_screen.dart';
import '../features/insights/screens/insights_screen.dart';
import '../features/ai_coach/screens/chat_screen.dart';
import '../features/meal_plan/screens/meal_plan_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../core/widgets/app_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/dashboard',
  routes: [
    // ── Shell Route with Bottom Navigation ──────────────────────
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => AppScaffold(child: child),
      routes: [
        GoRoute(
          path: '/dashboard',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: DashboardScreen(),
          ),
        ),
        GoRoute(
          path: '/insights',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: InsightsScreen(),
          ),
        ),
        GoRoute(
          path: '/meal-plan',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: MealPlanScreen(),
          ),
        ),
        GoRoute(
          path: '/ai-coach',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ChatScreen(),
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ProfileScreen(),
          ),
        ),
      ],
    ),

    // ── Full-screen routes (outside bottom nav) ─────────────────
    GoRoute(
      path: '/log-food',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const LogFoodScreen(),
    ),
  ],
);
