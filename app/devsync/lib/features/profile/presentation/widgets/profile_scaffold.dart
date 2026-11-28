import 'package:devsync/core/shared/app_bar/devsync_logo.dart';
import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

// Shared scrollable scaffold with optional sticky footer for profile screens.
class ProfileScaffold extends StatelessWidget {
  const ProfileScaffold({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.actions,
    this.showBack = true,
    this.showBrandLogo = false,
  });

  final String title;
  final Widget child;
  final Widget? footer;
  final List<Widget>? actions;
  final bool showBack;
  final bool showBrandLogo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        backgroundColor: c.backgroundPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: c.textPrimary,
        titleTextStyle: AppStyles.title16Bold(context),
        automaticallyImplyLeading: false,
        leadingWidth: showBrandLogo ? 64 : null,
        leading: showBrandLogo
            ? const Padding(
                padding: EdgeInsets.only(left: 16),
                child: Align(alignment: Alignment.center, child: DevSyncLogo()),
              )
            : showBack && Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        titleSpacing: showBrandLogo ? 8 : null,
        title: Text(title),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.border),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: child,
              ),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: c.backgroundPrimary,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}
