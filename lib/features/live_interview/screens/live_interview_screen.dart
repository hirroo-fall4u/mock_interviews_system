import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../home/providers/interview_history_provider.dart';
import '../providers/live_interview_provider.dart';

enum _AnswerInputMode { keyboard, voice }

enum _ExitAction { cancel, save, discard }

/// Screen 6: Live AI Interview Screen with Keyboard & Voice (Speech-to-Text) modes.
class LiveInterviewScreen extends StatefulWidget {
  const LiveInterviewScreen({
    super.key,
    this.initialMockNotice = false,
  });

  final bool initialMockNotice;

  @override
  State<LiveInterviewScreen> createState() => _LiveInterviewScreenState();
}

class _LiveInterviewScreenState extends State<LiveInterviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _answerController = TextEditingController();
  final _answerFocusNode = FocusNode();
  final SpeechToText _speech = SpeechToText();

  int _syncedQuestionIndex = -1;
  _AnswerInputMode _inputMode = _AnswerInputMode.keyboard;

  bool _speechAvailable = false;
  bool _speechInitialized = false;
  bool _isListening = false;
  bool _isStartingMic = false;
  double _soundLevel = 0.0;
  String _speechBaseText = '';
  String? _voiceError;

  Timer? _listeningTimer;
  int _elapsedSeconds = 0;

  @override
  void dispose() {
    _listeningTimer?.cancel();
    if (_isListening) {
      unawaited(_speech.stop());
    }
    _answerController.dispose();
    _answerFocusNode.dispose();
    super.dispose();
  }

  void _syncControllerWithQuestion(LiveInterviewProvider live) {
    if (_syncedQuestionIndex != live.currentIndex) {
      _syncedQuestionIndex = live.currentIndex;
      final draft = live.draftForCurrentQuestion();
      _answerController.value = TextEditingValue(
        text: draft,
        selection: TextSelection.collapsed(offset: draft.length),
      );
      _speechBaseText = draft.trim();
    }
  }

  Future<void> _selectInputMode(_AnswerInputMode mode) async {
    if (_inputMode == mode && mode == _AnswerInputMode.keyboard) {
      _answerFocusNode.requestFocus();
      return;
    }

    if (mode == _AnswerInputMode.keyboard) {
      await _stopListening();
      if (!mounted) return;
      setState(() {
        _inputMode = _AnswerInputMode.keyboard;
        _voiceError = null;
      });
      _answerFocusNode.requestFocus();
      return;
    }

    // Switching to Voice mode: hide keyboard and begin mic capture.
    FocusScope.of(context).unfocus();
    setState(() {
      _inputMode = _AnswerInputMode.voice;
      _voiceError = null;
    });
    if (!_isListening) {
      await _startListening();
    }
  }

  Future<bool> _ensureSpeechInitialized() async {
    if (_speechInitialized) return _speechAvailable;
    try {
      final available = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
      if (!mounted) return false;
      setState(() {
        _speechInitialized = true;
        _speechAvailable = available;
        if (!available) {
          _voiceError =
              'Speech recognition is unavailable on this device. Please allow microphone permission or use Keyboard.';
        }
      });
      return available;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _speechInitialized = true;
        _speechAvailable = false;
        _voiceError =
            'Could not access the microphone. Check permissions or switch to Keyboard.';
      });
      return false;
    }
  }

  Future<void> _startListening() async {
    if (_isListening || _isStartingMic) return;
    _isStartingMic = true;
    try {
      final ready = await _ensureSpeechInitialized();
      if (!ready || !mounted) return;

      _speechBaseText = _answerController.text.trim();
      _elapsedSeconds = 0;
      _startTimer();

      setState(() {
        _isListening = true;
        _voiceError = null;
        _soundLevel = 0.0;
      });

      await _speech.listen(
        onResult: _onSpeechResult,
        onSoundLevelChange: (level) {
          if (!mounted || !_isListening) return;
          final normalized = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
          setState(() => _soundLevel = normalized);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (_) {
      _stopTimer();
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _soundLevel = 0.0;
        _voiceError =
            'Unable to start listening right now. Tap to retry or switch to Keyboard.';
      });
    } finally {
      _isStartingMic = false;
    }
  }

  Future<void> _stopListening() async {
    _stopTimer();
    if (_isListening) {
      try {
        await _speech.stop();
      } catch (_) {
        // Ignore stop errors during teardown/switch.
      }
    }
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _soundLevel = 0.0;
    });
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    final spoken = result.recognizedWords.trim();
    final combined = _speechBaseText.isEmpty
        ? spoken
        : (spoken.isEmpty ? _speechBaseText : '$_speechBaseText $spoken');

    _answerController.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );
    context.read<LiveInterviewProvider>().updateDraftAnswer(combined);

    if (result.finalResult) {
      _speechBaseText = combined.trim();
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') {
      _stopTimer();
      setState(() {
        _isListening = false;
        _soundLevel = 0.0;
      });
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    _stopTimer();
    setState(() {
      _isListening = false;
      _soundLevel = 0.0;
      _voiceError = error.errorMsg == 'error_permission'
          ? 'Microphone permission denied. Enable it in settings or use Keyboard.'
          : 'Voice input stopped (${error.errorMsg}). Tap to retry or switch to Keyboard.';
    });
  }

  void _startTimer() {
    _listeningTimer?.cancel();
    _listeningTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isListening) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _stopTimer() {
    _listeningTimer?.cancel();
    _listeningTimer = null;
  }

  String _formatElapsed(int seconds) {
    final mins = seconds ~/ 60;
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _confirmExit() async {
    final live = context.read<LiveInterviewProvider>();
    if (live.isSubmitting) return;
    await _stopListening();
    if (!mounted) return;

    final action = await showDialog<_ExitAction>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Exit Interview?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'Save your progress to continue later from the Home screen, or discard this interview.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actionsAlignment: MainAxisAlignment.end,
          actionsOverflowButtonSpacing: 8,
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_ExitAction.cancel),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorText,
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_ExitAction.discard),
              child: const Text('Discard & Exit'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_ExitAction.save),
              child: const Text('Save & Exit'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null || action == _ExitAction.cancel) return;

    if (action == _ExitAction.save) {
      live.updateDraftAnswer(_answerController.text);
      await live.saveCurrentSession();
      if (!mounted) return;
      live.clearActiveSessionInMemory();
      context.go(AppRoutes.home);
      return;
    }

    final uid = context.read<AuthProvider>().firebaseUser?.uid ??
        live.session?.userId;
    final activeSessionId = live.session?.sessionId;
    if (uid != null && activeSessionId != null) {
      await live.discardSavedSession(uid, activeSessionId);
    } else {
      live.clearActiveSessionInMemory();
    }
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _submitAnswer() async {
    FocusScope.of(context).unfocus();
    await _stopListening();
    if (!mounted) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final live = context.read<LiveInterviewProvider>();
    final completedSessionId =
        await live.submitCurrentAnswer(_answerController.text);

    if (!mounted) return;
    if (completedSessionId != null) {
      final uid = context.read<AuthProvider>().firebaseUser?.uid;
      if (uid != null) {
        await context
            .read<InterviewHistoryProvider>()
            .loadHistory(uid, force: true);
      }
      if (!mounted) return;
      final mockParam = live.isMockAiMode ? '?mock=1' : '';
      live.abandonSession();
      context.go('${AppRoutes.resultPath(completedSessionId)}$mockParam');
    } else if (live.errorMessage == null) {
      _formKey.currentState?.reset();
      _elapsedSeconds = 0;
      _voiceError = null;
      _syncControllerWithQuestion(live);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = context.watch<LiveInterviewProvider>();
    _syncControllerWithQuestion(live);

    if (!live.hasActiveSession) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyStateView(
              icon: Icons.quiz_outlined,
              title: 'No active interview session',
              subtitle:
                  'Configure a sector, role, and difficulty to start a new AI mock interview.',
              actionLabel: 'Setup Mock Interview',
              onAction: () => context.go(AppRoutes.setup),
            ),
          ),
        ),
      );
    }

    final session = live.session!;
    final question = live.currentQuestion!;
    final roleName = live.role?.roleName ?? session.roleId;
    final showMockNotice = widget.initialMockNotice || live.isMockAiMode;
    final isVoiceMode = _inputMode == _AnswerInputMode.voice;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Top header + progress bar
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Material(
                          color: AppColors.surface,
                          shape: const CircleBorder(
                            side: BorderSide(color: AppColors.border),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: live.isSubmitting ? null : _confirmExit,
                            child: const SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Question ${question.questionNumber} of ${live.totalQuestions}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 42),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: live.progress,
                        minHeight: 6,
                        backgroundColor: AppColors.warmSurfaceAlt,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.navyPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    children: [
                      // Role • Difficulty badge
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.blueTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$roleName • ${session.difficultyLevel}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      ),

                      if (showMockNotice) ...[
                        const SizedBox(height: 12),
                        const MockAiNoticeBanner(),
                      ],

                      const SizedBox(height: 14),

                      // AI Question Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    color: AppColors.navyPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.smart_toy_outlined,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'AI Interviewer',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              question.questionText,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        isVoiceMode
                            ? 'Your Answer (Voice-to-Text)'
                            : 'Your Answer',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Answer card with embedded Voice-to-Text status bar
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _answerController,
                              focusNode: _answerFocusNode,
                              enabled: !live.isSubmitting,
                              minLines: isVoiceMode ? 5 : 8,
                              maxLines: 12,
                              textAlignVertical: TextAlignVertical.top,
                              scrollPadding: const EdgeInsets.only(bottom: 140),
                              validator: AppValidators.validateAnswer,
                              onChanged: (value) {
                                live.updateDraftAnswer(value);
                                if (!_isListening) {
                                  _speechBaseText = value.trim();
                                }
                              },
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textPrimary,
                                height: 1.45,
                              ),
                              decoration: InputDecoration(
                                hintText: isVoiceMode
                                    ? 'Tap the mic bar below and start speaking...'
                                    : 'Type your answer clearly here...',
                                alignLabelWithHint: true,
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                            if (isVoiceMode)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: live.isSubmitting
                                      ? null
                                      : () {
                                          if (_isListening) {
                                            _stopListening();
                                          } else {
                                            _startListening();
                                          }
                                        },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.warmSurface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _isListening
                                            ? AppColors.navyPrimary
                                                .withValues(alpha: 0.25)
                                            : AppColors.borderLight,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _VoiceWaveform(
                                            isListening: _isListening,
                                            soundLevel: _soundLevel,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: _isListening
                                                ? AppColors.errorText
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _isListening
                                              ? 'Listening... (${_formatElapsed(_elapsedSeconds)})'
                                              : 'Tap to speak',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: _isListening
                                                ? AppColors.textPrimary
                                                : AppColors.textSecondary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      if (_voiceError != null && isVoiceMode) ...[
                        const SizedBox(height: 10),
                        ErrorBanner(
                          message: _voiceError!,
                          onRetry: _startListening,
                        ),
                      ],

                      if (live.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        ErrorBanner(
                          message: live.errorMessage!,
                          onRetry: _submitAnswer,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Mode Toggle + Submit Button
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(
                    top: BorderSide(color: AppColors.borderLight),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _InputModeToggle(
                      mode: _inputMode,
                      enabled: !live.isSubmitting,
                      onChanged: _selectInputMode,
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: live.isSubmitting
                          ? (live.isLastQuestion
                              ? 'Generating Final Report...'
                              : 'Evaluating Answer...')
                          : (live.isLastQuestion
                              ? 'Submit & Finish Interview'
                              : 'Submit & Next Question'),
                      isLoading: live.isSubmitting,
                      onPressed: _submitAnswer,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputModeToggle extends StatelessWidget {
  const _InputModeToggle({
    required this.mode,
    required this.enabled,
    required this.onChanged,
  });

  final _AnswerInputMode mode;
  final bool enabled;
  final ValueChanged<_AnswerInputMode> onChanged;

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
        children: [
          _ModeTab(
            icon: Icons.keyboard_outlined,
            label: 'Keyboard',
            selected: mode == _AnswerInputMode.keyboard,
            onTap: enabled ? () => onChanged(_AnswerInputMode.keyboard) : null,
          ),
          _ModeTab(
            icon: Icons.mic_none_rounded,
            label: 'Voice',
            selected: mode == _AnswerInputMode.voice,
            onTap: enabled ? () => onChanged(_AnswerInputMode.voice) : null,
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            border: selected ? Border.all(color: AppColors.border) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color:
                    selected ? AppColors.navyPrimary : AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.navyPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceWaveform extends StatelessWidget {
  const _VoiceWaveform({
    required this.isListening,
    required this.soundLevel,
  });

  final bool isListening;
  final double soundLevel;

  static const List<double> _baseHeights = [
    0.25,
    0.45,
    0.35,
    0.7,
    0.95,
    0.55,
    0.8,
    0.4,
    0.65,
    0.9,
    0.5,
    0.3,
    0.6,
    0.4,
    0.25,
    0.5,
    0.75,
    0.35,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(_baseHeights.length, (i) {
          final waveFactor = isListening
              ? (0.35 + (soundLevel * 0.65)) *
                  (0.7 + 0.3 * math.sin(i * 1.1 + soundLevel * 6.0))
              : 0.22;
          final height = (26 * _baseHeights[i] * waveFactor).clamp(4.0, 26.0);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            width: 2.5,
            height: height,
            decoration: BoxDecoration(
              color: isListening
                  ? AppColors.navyPrimary
                  : AppColors.textMuted.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}
