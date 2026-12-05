import 'package:devsync/core/animations/app_fade_slide.dart';
import 'package:devsync/core/animations/app_shimmer.dart';
import 'package:devsync/core/routing/app_routes.dart';
import 'package:devsync/core/shared/feedback/app_feedback.dart';
import 'package:devsync/core/shared/glass/app_glass.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_cubit.dart';
import 'package:devsync/features/discover_project/presentation/cubit/discover/discover_state.dart';
import 'package:devsync/features/discover_project/presentation/widgets/advanced_project.dart';
import 'package:devsync/features/discover_project/presentation/widgets/apply_project_sheet.dart';
import 'package:devsync/features/discover_project/presentation/widgets/cancel_application_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// List of recommended projects on the home feed.
class AdvancedProjectsList extends StatelessWidget {
  const AdvancedProjectsList({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DiscoverCubit, DiscoverState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Column(
            children: [
              ProjectCardShimmer(),
              SizedBox(height: 12),
              ProjectCardShimmer(),
            ],
          );
        }

        final items = state.recommendedProjects;
        final cubit = context.read<DiscoverCubit>();

        if (items.isEmpty) {
          final c = context.colors;
          return GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.subtleBlueSurface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.rocket_launch_outlined,
                      size: 20,
                      color: c.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No open projects yet',
                    style: AppStyles.body14Bold(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Check back soon or launch your own project squad.',
                    textAlign: TextAlign.center,
                    style: AppStyles.body12Secondary(context),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.createProject),
                    style: TextButton.styleFrom(
                      backgroundColor: c.subtleBlueSurface,
                      foregroundColor: c.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      'Create Project',
                      style: AppStyles.body12Bold(context, color: c.primary),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              AppFadeSlide(
                delay: Duration(milliseconds: 50 * i),
                child: AdvancedProject(
                  badgeText: items[i].type,
                  timeAgoText: items[i].createdAgo,
                  title: items[i].title,
                  description: items[i].description,
                  matchPercentageText: items[i].matchPercentageText,
                  matchReasonText: items[i].matchReason,
                  projectIcon: items[i].icon,
                  techStacks: items[i].tags,
                  membersText: items[i].membersFilledText,
                  isSaved: state.isProjectSaved(items[i].id),
                  isApplied: state.isProjectApplied(items[i].id),
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.projectDetails,
                    arguments: items[i],
                  ),
                  onBookmarkPressed: () {
                    final wasSaved = state.isProjectSaved(items[i].id);
                    cubit.toggleProjectSaved(items[i].id);
                    AppFeedback.show(
                      context,
                      message: wasSaved
                          ? 'Removed "${items[i].title}" from saved.'
                          : 'Saved "${items[i].title}" to Saved.',
                      type: wasSaved
                          ? AppFeedbackType.info
                          : AppFeedbackType.success,
                    );
                  },
                  onQuickApplyPressed: () async {
                    final project = items[i];
                    if (state.isProjectApplied(project.id)) {
                      final confirmed = await showCancelApplicationDialog(
                        context,
                        projectTitle: project.title,
                      );
                      if (!confirmed || !context.mounted) return;
                      await cubit.cancelApplication(project.id);
                      if (!context.mounted) return;
                      AppFeedback.show(
                        context,
                        title: 'Application cancelled',
                        message:
                            'Withdrew your request to join "${project.title}".',
                        type: AppFeedbackType.info,
                      );
                      return;
                    }
                    final res = await showApplyProjectSheet(
                      context,
                      project: project,
                    );
                    if (res == null || !context.mounted) return;
                    cubit.applyToProject(
                      project.id,
                      pitch: res.pitch,
                      role: res.role,
                    );
                    AppFeedback.show(
                      context,
                      title: 'Application sent',
                      message:
                          'Applied as ${res.role} to join "${project.title}".',
                      type: AppFeedbackType.success,
                    );
                  },
                ),
              ),
              if (i != items.length - 1) const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
