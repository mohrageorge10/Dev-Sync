import 'package:devsync/core/di/service_locator.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/app_bar/custom_app_bar.dart';
import 'package:devsync/core/shared/app_bar/devsync_logo.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/shared/headers/header.dart';
import 'package:devsync/core/shared/input_fields/app_search_field.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit_scope.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_state.dart';
import 'package:devsync/features/discover_project/presentation/widgets/advanced_projects_list.dart';
import 'package:devsync/features/discover_project/presentation/widgets/boost_matches_card.dart';
import 'package:devsync/features/discover_project/presentation/widgets/recommended_developers_section.dart';
import 'package:devsync/features/discover_project/presentation/widgets/welcome_header.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Home feed screen for authenticated users.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DiscoverCubitScope(child: _HomeView());
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  void _openSearch(BuildContext context, {int initialTab = 0}) {
    context.read<DiscoverCubit>().setTab(initialTab);
    Navigator.of(context)
        .pushNamed(AppRoutes.discoverSearch, arguments: initialTab);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DiscoverCubit>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: const CustomAppBar(
        title: 'DevSync',
        leading: Align(alignment: Alignment.center, child: DevSyncLogo()),
      ),
      body: GlassScaffoldBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: cubit.loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              spacing: 20,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BlocBuilder<DiscoverCubit, DiscoverState>(
                  buildWhen: (a, b) => a.userName != b.userName,
                  builder: (context, state) => WelcomeHeader(
                    greeting: state.greeting,
                    userName: state.userName,
                    onAiTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.matchHistory),
                  ),
                ),

                // Search bar shortcut.
                AppSearchField(
                  hintText: 'Search projects or developers',
                  prefixIcon: Icon(Icons.search, color: c.textSecondary),
                  onTap: () => _openSearch(context),
                ),

                // Profile completion prompt.
                BlocBuilder<DiscoverCubit, DiscoverState>(
                  buildWhen: (a, b) =>
                      a.showBoost != b.showBoost ||
                      a.profileStrength != b.profileStrength,
                  builder: (context, state) {
                    if (!state.showBoost || state.profileStrength >= 0.70) {
                      return const SizedBox.shrink();
                    }
                    return BoostMatchesCard(
                      strength: state.profileStrength,
                      onClosePressed: cubit.dismissBoost,
                      onCompletePressed: () async {
                        await ServiceLocator.get<ProfileController>()
                            .loadProfile();
                        if (!context.mounted) return;
                        await Navigator.of(context)
                            .pushNamed(AppRoutes.profileComplete);
                        if (context.mounted) cubit.loadData();
                      },
                    );
                  },
                ),

                Header(
                  title: 'Recommended for you',
                  title2: 'Top matching open builds',
                  text: 'See All',
                  onTap: () => _openSearch(context, initialTab: 0),
                ),
                const AdvancedProjectsList(),

                Header(
                  title: 'Recommended developers',
                  title2: 'Talent ready to collaborate',
                  text: 'See All',
                  onTap: () => _openSearch(context, initialTab: 1),
                ),
                  const RecommendedDevelopersSection(),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}
