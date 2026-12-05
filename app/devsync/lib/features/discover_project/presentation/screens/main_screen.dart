import 'dart:ui';

import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/services/firebase/presence_service.dart';
import 'package:devsync/core/services/firebase/push_notifications_service.dart';
import 'package:devsync/core/shared/nav_bar/app_bottom_nav_bar.dart';
import 'package:devsync/core/shared/tour/app_guided_tour.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit_scope.dart';
import 'package:devsync/features/discover_project/presentation/screens/home_screen.dart';
import 'package:devsync/features/my_projects/presentation/cubit/my_projects_cubit.dart';
import 'package:devsync/features/my_projects/presentation/screens/my_projects_screen.dart';
import 'package:devsync/features/my_teams/data/app_state.dart';
import 'package:devsync/features/my_teams/presentation/screens/my_teams_screen.dart';
import 'package:devsync/features/profile/presentation/screens/profile_tab_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Main app shell with floating glass auto-hide bottom nav and center expandable Hub.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final ValueNotifier<bool> _navVisible = ValueNotifier<bool>(true);
  bool _hubExpanded = false;

  @override
  void initState() {
    super.initState();
    if (ServiceLocator.isRegistered<PresenceService>()) {
      ServiceLocator.get<PresenceService>().start();
    }
    if (ServiceLocator.isRegistered<PushNotificationsService>()) {
      ServiceLocator.get<PushNotificationsService>().start();
    }
    if (ServiceLocator.isRegistered<DiscoverCubit>()) {
      ServiceLocator.get<DiscoverCubit>().loadData();
    }
    if (ServiceLocator.isRegistered<TeamsController>()) {
      ServiceLocator.get<TeamsController>().loadData();
    }
    if (ServiceLocator.isRegistered<MyProjectsCubit>()) {
      ServiceLocator.get<MyProjectsCubit>().loadData();
    }
    AppGuidedTour.replayTrigger.addListener(_onReplayTour);
    _maybeShowGuidedTour();
  }

  void _onReplayTour() {
    Future<void>.delayed(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      setState(() {
        _currentIndex = 0;
        _navVisible.value = true;
      });
      AppGuidedTour.show(
        context,
        onFocusTab: (index) {
          if (mounted) setState(() => _currentIndex = index);
        },
      );
    });
  }

  void _maybeShowGuidedTour() {
    if (AppGuidedTour.hasSeen) return;
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      AppGuidedTour.show(
        context,
        onFocusTab: (index) {
          if (mounted) setState(() => _currentIndex = index);
        },
      );
    });
  }

  @override
  void dispose() {
    AppGuidedTour.replayTrigger.removeListener(_onReplayTour);
    _navVisible.dispose();
    super.dispose();
  }

  bool _onScrollNotification(UserScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (_hubExpanded) return false;
    if (notification.direction == ScrollDirection.reverse && _navVisible.value) {
      _navVisible.value = false;
    } else if (notification.direction == ScrollDirection.forward &&
        !_navVisible.value) {
      _navVisible.value = true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return DiscoverCubitScope(
      child: Builder(
        builder: (shellContext) {
          final screens = [
            const HomeScreen(),
            BlocProvider.value(
              value: ServiceLocator.get<MyProjectsCubit>(),
              child: const MyProjectsScreen(embedded: true),
            ),
            TeamsScope(
              controller: ServiceLocator.get<TeamsController>(),
              child: const MyTeamsScreen(embedded: true),
            ),
            ProfileTabScreen(
              onProfileUpdated: () =>
                  shellContext.read<DiscoverCubit>().loadData(),
            ),
          ];

          return Scaffold(
            backgroundColor: context.colors.surface,
            body: Stack(
              children: [
                NotificationListener<UserScrollNotification>(
                  onNotification: _onScrollNotification,
                  child: IndexedStack(index: _currentIndex, children: screens),
                ),

                // Subtle frosted blur scrim when the center Hub is open (no heavy grey mask).
                if (_hubExpanded)
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => setState(() => _hubExpanded = false),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                  ),

                // Floating frosted-glass navigation bar (rebuilds independently of tab screens on scroll).
                Align(
                  alignment: Alignment.bottomCenter,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _navVisible,
                    builder: (_, visible, _) => AppBottomNavBar(
                      currentIndex: _currentIndex,
                      visible: visible,
                      isHubExpanded: _hubExpanded,
                      onToggleHub: () => setState(() {
                        _hubExpanded = !_hubExpanded;
                        if (_hubExpanded) _navVisible.value = true;
                      }),
                      onTap: (index) {
                        _navVisible.value = true;
                        setState(() {
                          _currentIndex = index;
                          _hubExpanded = false;
                        });
                      },
                      onOpenChats: () => Navigator.of(
                        shellContext,
                      ).pushNamed(AppRoutes.messagesInbox),
                      onOpenCommunity: () => Navigator.of(
                        shellContext,
                      ).pushNamed(AppRoutes.trackCommunities),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
