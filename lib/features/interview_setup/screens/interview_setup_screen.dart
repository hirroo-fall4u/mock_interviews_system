import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/interview_session_model.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../live_interview/providers/live_interview_provider.dart';
import '../providers/interview_setup_provider.dart';

/// Screen 5: Interview Setup Screen (Sector, Role, Difficulty, Type, Question Count).
class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({super.key});

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  final _customCountController = TextEditingController(text: '8');
  String? _loadedUid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid != null && _loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<InterviewSetupProvider>().loadRoles(uid);
        }
      });
    }
  }

  @override
  void dispose() {
    _customCountController.dispose();
    super.dispose();
  }

  Future<void> _showCustomRoleDialog() async {
    final setup = context.read<InterviewSetupProvider>();
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;

    final result = await showDialog<({String roleName, String keywords})>(
      context: context,
      builder: (_) => _CustomRoleDialog(
        sectorLabel: sectorOptionForName(setup.selectedSectorName).displayLabel,
      ),
    );

    if (result == null || !mounted) return;

    final created = await setup.addCustomRole(
      userId: uid,
      roleName: result.roleName,
      keywordsInput: result.keywords,
    );
    if (!mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added custom role "${created.roleName}".'),
          backgroundColor: AppColors.navyPrimary,
        ),
      );
    }
  }

  Future<void> _startInterview() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final setup = context.read<InterviewSetupProvider>();
    final live = context.read<LiveInterviewProvider>();

    final uid = auth.firebaseUser?.uid;
    final role = setup.selectedRole;
    if (uid == null) return;

    if (role == null) {
      _showValidationError('Please select a job role or add a custom role.');
      return;
    }

    int count = setup.questionCount;
    if (setup.isCustomQuestionCount) {
      final parsed = int.tryParse(_customCountController.text.trim());
      if (parsed == null ||
          parsed < AppConstants.minCustomQuestions ||
          parsed > AppConstants.maxCustomQuestions) {
        _showValidationError(
          'Custom question count must be between ${AppConstants.minCustomQuestions} and ${AppConstants.maxCustomQuestions}.',
        );
        return;
      }
      count = parsed;
    }

    final ok = await live.startInterview(
      userId: uid,
      role: role,
      difficultyLevel: setup.difficultyLevel,
      interviewType: setup.interviewType,
      totalQuestions: count,
    );

    if (!mounted) return;
    if (ok) {
      final mockParam = live.isMockAiMode ? '?mock=1' : '';
      context.push('${AppRoutes.liveInterview}$mockParam');
    } else if (live.errorMessage != null) {
      _showValidationError(live.errorMessage!);
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.errorText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final setup = context.watch<InterviewSetupProvider>();
    final live = context.watch<LiveInterviewProvider>();
    final roles = setup.rolesForSelectedSector;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 64,
        titleSpacing: 18,
        title: Row(
          children: [
            _CircleIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onTap: live.isStarting ? null : () => context.pop(),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Setup Mock Interview',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
          children: [
                  if (setup.errorMessage != null) ...[
                    ErrorBanner(message: setup.errorMessage!),
                    const SizedBox(height: 14),
                  ],

                  // 1. Select Major Sector
                  const _SectionHeading('1. Select Major Sector'),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: kSectorOptions.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.35,
                    ),
                    itemBuilder: (context, index) {
                      final option = kSectorOptions[index];
                      final isSelected = setup.selectedSectorName ==
                          option.firestoreSectorName;
                      return _SectorCard(
                        option: option,
                        selected: isSelected,
                        onTap: () =>
                            setup.selectSector(option.firestoreSectorName),
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // 2. Select Job Role
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _SectionHeading('2. Select Job Role'),
                      if (setup.isLoadingRoles)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      ...roles.map((role) {
                        final isSelected =
                            setup.selectedRole?.roleId == role.roleId;
                        return _RoleChip(
                          label: role.roleName,
                          selected: isSelected,
                          onTap: () => setup.selectRole(role),
                        );
                      }),
                      _CustomRoleButton(
                        isLoading: setup.isSavingCustomRole,
                        onTap: setup.isSavingCustomRole
                            ? null
                            : _showCustomRoleDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 3. Difficulty Level
                  const _SectionHeading('3. Difficulty Level'),
                  const SizedBox(height: 10),
                  _SegmentedSelector(
                    options: DifficultyLevels.all,
                    selected: setup.difficultyLevel,
                    onSelected: setup.selectDifficulty,
                  ),
                  const SizedBox(height: 24),

                  // 4. Interview Type
                  const _SectionHeading('4. Interview Type'),
                  const SizedBox(height: 10),
                  _SegmentedSelector(
                    options: InterviewTypes.all,
                    selected: setup.interviewType,
                    onSelected: setup.selectInterviewType,
                  ),
                  const SizedBox(height: 24),

                  // 5. Number of Questions
                  const _SectionHeading('5. Number of Questions'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final preset in const [5, 8, 10])
                        _QuestionCountChip(
                          count: preset,
                          selected: !setup.isCustomQuestionCount &&
                              setup.questionCount == preset,
                          onTap: () {
                            setup.selectPresetQuestionCount(preset);
                            _customCountController.text = '$preset';
                          },
                        ),
                      const SizedBox(width: 4),
                      const Text(
                        'Custom',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(
                        width: 68,
                        height: 46,
                        child: TextField(
                          controller: _customCountController,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(2),
                          ],
                          onTap: () {
                            setup.enableCustomQuestionCount(
                              int.tryParse(_customCountController.text),
                            );
                          },
                          onChanged: (value) {
                            setup.enableCustomQuestionCount(int.tryParse(value));
                          },
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: setup.isCustomQuestionCount
                                    ? AppColors.navyPrimary
                                    : AppColors.border,
                                width: setup.isCustomQuestionCount ? 1.6 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
      // Bottom Start Interview CTA
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(
              top: BorderSide(color: AppColors.borderLight),
            ),
          ),
          child: PrimaryButton(
            label: live.isStarting
                ? 'Preparing Questions...'
                : 'Start Interview',
            isLoading: live.isStarting,
            onPressed: _startInterview,
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _SectorCard extends StatelessWidget {
  const _SectorCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final SectorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.selectedTileFill : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.navyPrimary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              option.icon,
              size: 20,
              color: selected ? AppColors.navyPrimary : AppColors.accentBlue,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                option.displayLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.navyChip : AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppColors.navyChip : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _CustomRoleButton extends StatelessWidget {
  const _CustomRoleButton({
    required this.isLoading,
    required this.onTap,
  });

  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warmSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.navyPrimary,
                ),
              )
            : const Text(
                '+ Custom Role',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navyPrimary,
                ),
              ),
      ),
    );
  }
}

class _SegmentedSelector extends StatelessWidget {
  const _SegmentedSelector({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.warmSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: options.map((option) {
          final isSelected = option == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  border: isSelected
                      ? Border.all(color: AppColors.border)
                      : null,
                ),
                child: Text(
                  option,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.navyPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _QuestionCountChip extends StatelessWidget {
  const _QuestionCountChip({
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 52,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.navyChip : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.navyChip : AppColors.border,
          ),
        ),
        child: Text(
          '$count',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _CustomRoleDialog extends StatefulWidget {
  const _CustomRoleDialog({required this.sectorLabel});

  final String sectorLabel;

  @override
  State<_CustomRoleDialog> createState() => _CustomRoleDialogState();
}

class _CustomRoleDialogState extends State<_CustomRoleDialog> {
  final _formKey = GlobalKey<FormState>();
  final _roleController = TextEditingController();
  final _keywordsController = TextEditingController();

  @override
  void dispose() {
    _roleController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text(
        'Add Custom Job Role',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sector: ${widget.sectorLabel}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.accentBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _roleController,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Job Role Name',
                hintText: 'e.g. Cloud Architect',
                counterText: '',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a role name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _keywordsController,
              decoration: const InputDecoration(
                labelText: 'Key Skills (optional)',
                hintText: 'e.g. AWS, Kubernetes, Security',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop((
                roleName: _roleController.text.trim(),
                keywords: _keywordsController.text.trim(),
              ));
            }
          },
          child: const Text('Add Role'),
        ),
      ],
    );
  }
}
