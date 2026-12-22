import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/interview_result_bundle.dart';
import '../../../services/interview_session_storage.dart';
import '../../../shared/widgets/category_pill.dart';
import '../../../shared/widgets/score_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../live_interview/providers/live_interview_provider.dart';
import '../providers/interview_history_provider.dart';

/// Screen 4: Home Dashboard with greeting, dynamic KPIs, CTA banner, and recent interviews.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen>
    with WidgetsBindingObserver {
  String? _loadedUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null && mounted) {
        context.read<LiveInterviewProvider>().loadSavedSessions(uid);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null && _loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<InterviewHistoryProvider>().loadHistory(uid);
          context.read<LiveInterviewProvider>().loadSavedSessions(uid);
        }
      });
    }
  }

  Future<void> _refresh() async {
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;
    await Future.wait([
      context.read<InterviewHistoryProvider>().loadHistory(uid, force: true),
      context.read<LiveInterviewProvider>().loadSavedSessions(uid),
    ]);
  }

  Future<void> _openSetup() async {
    await context.push(AppRoutes.setup);
    if (!mounted) return;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null) {
      await context.read<LiveInterviewProvider>().loadSavedSessions(uid);
    }
  }

  Future<void> _resumeInterview(SavedInterviewSession saved) async {
    final live = context.read<LiveInterviewProvider>();
    final resumed = live.resumeSavedSession(saved);
    if (!resumed || !mounted) return;

    final mockParam = saved.isMockAiMode ? '?mock=1' : '';
    await context.push('${AppRoutes.liveInterview}$mockParam');
    if (!mounted) return;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null) {
      await live.loadSavedSessions(uid);
    }
  }

  Future<void> _confirmDiscardSaved(SavedInterviewSession saved) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Discard Saved Interview?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Your saved ${saved.role.roleName} interview (Question ${saved.currentIndex + 1} of ${saved.questions.length}) will be removed.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorText,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Discard'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null) {
      await context
          .read<LiveInterviewProvider>()
          .discardSavedSession(uid, saved.session.sessionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final history = context.watch<InterviewHistoryProvider>();
    final live = context.watch<LiveInterviewProvider>();

    final uid = auth.firebaseUser?.uid;
    final savedSessions = uid == null
        ? const <SavedInterviewSession>[]
        : live.savedSessions
            .where((s) => s.session.userId == uid)
            .toList();

    final fullName = auth.displayName;
    final firstName = AppFormatters.firstName(fullName);
    final initials = AppFormatters.initialsFromName(fullName);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Dark navy header bar
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.navyPrimary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, $firstName 👋',
                              style: const TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Your interview prep at a glance',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => context.go(AppRoutes.profile),
                        child: CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Scrollable dashboard content
            Expanded(
              child: RefreshIndicator(
                color: AppColors.navyPrimary,
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  children: [
                    // Statistics Cards
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Completed\nInterviews',
                        value: '${history.completedCount}',
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: AppColors.accentBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Average Score',
                        value: history.completedCount == 0
                            ? '--'
                            : '${history.averageScore.toStringAsFixed(1)}/10',
                        icon: Icons.trending_up_rounded,
                        iconColor: AppColors.successText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Resume Interviews list card (shown when unfinished sessions exist)
              if (savedSessions.isNotEmpty) ...[
                _ResumeInterviewsCard(
                  sessions: savedSessions,
                  onResume: _resumeInterview,
                  onDiscard: _confirmDiscardSaved,
                ),
                const SizedBox(height: 18),
              ],

              // Main CTA Banner
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.navyPrimary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ready for your next\nmock interview?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.22,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Practice role-specific questions with instant scoring and structured feedback.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _openSetup,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.navyPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Start Mock Interview'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Recent Interviews Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Interviews',
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.history),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'View all',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (history.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ErrorBanner(
                    message: history.errorMessage!,
                    onRetry: _refresh,
                  ),
                ),

              if (history.isLoading && history.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: LoadingView(message: 'Loading your interviews...'),
                )
              else if (history.recentThree.isEmpty)
                EmptyStateView(
                  icon: Icons.assignment_outlined,
                  title: 'No completed interviews yet',
                  subtitle:
                      'Complete your first mock interview to unlock scores, AI feedback, and progress stats.',
                  actionLabel: 'Start Mock Interview',
                  onAction: _openSetup,
                )
              else
                ...history.recentThree.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RecentInterviewCard(
                      item: item,
                      onTap: () => context.push(
                        AppRoutes.resultPath(item.session.sessionId),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
          ],
        ),
      ),
    );
  }
}

class _ResumeInterviewsCard extends StatelessWidget {
  const _ResumeInterviewsCard({
    required this.sessions,
    required this.onResume,
    required this.onDiscard,
  });

  final List<SavedInterviewSession> sessions;
  final ValueChanged<SavedInterviewSession> onResume;
  final ValueChanged<SavedInterviewSession> onDiscard;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Resume Interviews',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${sessions.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < sessions.length; i++) ...[
            _ResumeInterviewItem(
              saved: sessions[i],
              onResume: () => onResume(sessions[i]),
              onDiscard: () => onDiscard(sessions[i]),
            ),
            if (i != sessions.length - 1) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),
            ],
          ],
        ],
      ),
    );
  }
}

class _ResumeInterviewItem extends StatelessWidget {
  const _ResumeInterviewItem({
    required this.saved,
    required this.onResume,
    required this.onDiscard,
  });

  final SavedInterviewSession saved;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final currentNumber = saved.currentIndex + 1;
    final total = saved.questions.length;
    final difficulty = saved.session.difficultyLevel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.blueTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.pause_circle_outline_rounded,
                color: AppColors.navyPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    saved.role.roleName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Question $currentNumber/$total • $difficulty',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            DifficultyPill(label: difficulty),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: onResume,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 19),
                  label: const Text('Resume'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onDiscard,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 42),
              ),
              child: const Text(
                'Discard',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: iconColor),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentInterviewCard extends StatelessWidget {
  const _RecentInterviewCard({
    required this.item,
    required this.onTap,
  });

  final InterviewHistorySummary item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sectorMeta = sectorOptionForName(item.displaySectorName);
    final date = item.session.completedAt ?? item.history.generatedAt;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.displayRoleName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Flexible(
                        child: CategoryPill(label: sectorMeta.shortTag),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        AppFormatters.shortDate(date),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ScoreBadge(score: item.history.totalScore),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
