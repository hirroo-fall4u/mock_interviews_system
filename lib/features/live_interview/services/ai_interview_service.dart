import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/score_utils.dart';
import '../../../models/job_role_model.dart';

class GeneratedQuestionItem {
  const GeneratedQuestionItem({
    required this.questionNumber,
    required this.questionText,
    this.isMock = false,
  });

  final int questionNumber;
  final String questionText;
  final bool isMock;
}

class GeneratedQuestionsBatch {
  const GeneratedQuestionsBatch({
    required this.questions,
    required this.isMock,
    this.fallbackReason,
  });

  final List<GeneratedQuestionItem> questions;
  final bool isMock;
  final String? fallbackReason;
}

class AnswerEvaluationResult {
  const AnswerEvaluationResult({
    required this.score,
    required this.isCorrect,
    required this.relevance,
    required this.technicalCorrectness,
    required this.completeness,
    required this.strengths,
    required this.weaknesses,
    required this.idealAnswer,
    required this.suggestions,
    this.isMock = false,
    this.fallbackReason,
  });

  final double score;
  final bool isCorrect;
  final String relevance;
  final String technicalCorrectness;
  final String completeness;
  final String strengths;
  final String weaknesses;
  final String idealAnswer;
  final String suggestions;
  final bool isMock;
  final String? fallbackReason;
}

class EvaluatedQuestionInput {
  const EvaluatedQuestionInput({
    required this.questionNumber,
    required this.questionText,
    required this.userAnswer,
    required this.score,
    required this.strengths,
    required this.weaknesses,
  });

  final int questionNumber;
  final String questionText;
  final String userAnswer;
  final double score;
  final String strengths;
  final String weaknesses;
}

class OverallSummaryResult {
  const OverallSummaryResult({
    required this.overallScore,
    required this.strengths,
    required this.weaknesses,
    required this.improvementTips,
    required this.overallSummary,
    this.isMock = false,
    this.fallbackReason,
  });

  final double overallScore;
  final String strengths;
  final String weaknesses;
  final String improvementTips;
  final String overallSummary;
  final bool isMock;
  final String? fallbackReason;
}

/// Abstract contract for interview question generation and answer evaluation.
abstract class AiInterviewService {
  Future<GeneratedQuestionsBatch> generateQuestions({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required int totalQuestions,
  });

  Future<AnswerEvaluationResult> evaluateAnswer({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required String questionText,
    required String userAnswer,
  });

  Future<OverallSummaryResult> generateOverallSummary({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required List<EvaluatedQuestionInput> evaluations,
  });
}

/// Live Gemini integration via Firebase AI Logic (no API key embedded in client).
class FirebaseAiInterviewService implements AiInterviewService {
  FirebaseAiInterviewService({String? modelName})
      : _modelName = modelName ?? AppConstants.geminiModel;

  final String _modelName;

  GenerativeModel _buildModel({
    ThinkingLevel thinkingLevel = ThinkingLevel.low,
  }) {
    final googleAI = FirebaseAI.googleAI();
    return googleAI.generativeModel(
      model: _modelName,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        thinkingConfig: ThinkingConfig.withThinkingLevel(thinkingLevel),
      ),
    );
  }

  Map<String, dynamic> _decodeJsonObject(String raw) {
    final cleaned = _stripCodeFences(raw);
    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('AI response was not a JSON object.');
    }
    return decoded;
  }

  String _stripCodeFences(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      final lastFence = trimmed.lastIndexOf('```');
      if (firstNewline != -1 && lastFence > firstNewline) {
        return trimmed.substring(firstNewline + 1, lastFence).trim();
      }
    }
    return trimmed;
  }

  String _requireNonEmptyString(Map<String, dynamic> map, String key) {
    final value = map[key]?.toString().trim() ?? '';
    if (value.isEmpty) {
      throw FormatException('Missing or empty "$key" in AI response.');
    }
    return value;
  }

  double? _tryParseScore(dynamic rawScore) =>
      ScoreUtils.parseScoreToTenScale(rawScore);

  @override
  Future<GeneratedQuestionsBatch> generateQuestions({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required int totalQuestions,
  }) async {
    final model = _buildModel(thinkingLevel: ThinkingLevel.low);
    final keywordsText =
        role.keywords.isEmpty ? role.roleName : role.keywords.join(', ');

    final prompt = '''
You are a senior interviewer preparing a mock interview.
Generate exactly $totalQuestions distinct, realistic interview questions.

Context:
- Sector: ${role.sectorName}
- Job Role: ${role.roleName}
- Key Topics/Keywords: $keywordsText
- Difficulty Level: $difficultyLevel
- Interview Type: $interviewType

Rules:
1. Every question MUST be directly relevant to the job role and sector.
2. Match the requested interview type ($interviewType) and difficulty ($difficultyLevel).
3. Do NOT repeat or paraphrase the same question within the list.
4. Keep each question clear, natural, and focused on a single prompt.
5. Return ONLY valid JSON matching this exact structure:
{
  "questions": [
    { "questionNumber": 1, "questionText": "..." }
  ]
}
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Empty response from Gemini.');
    }

    final jsonMap = _decodeJsonObject(text);
    final rawList = jsonMap['questions'];
    if (rawList is! List || rawList.isEmpty) {
      throw const FormatException('AI response missing "questions" array.');
    }

    final seen = <String>{};
    final items = <GeneratedQuestionItem>[];
    for (final entry in rawList) {
      if (entry is! Map) continue;
      final qText = (entry['questionText'] ?? entry['question'] ?? '')
          .toString()
          .trim();
      if (qText.isEmpty) continue;
      final normalized = qText.toLowerCase();
      if (!seen.add(normalized)) continue;
      items.add(
        GeneratedQuestionItem(
          questionNumber: items.length + 1,
          questionText: qText,
        ),
      );
      if (items.length >= totalQuestions) break;
    }

    if (items.length < totalQuestions) {
      throw FormatException(
        'Expected $totalQuestions unique questions, received ${items.length}.',
      );
    }

    return GeneratedQuestionsBatch(questions: items, isMock: false);
  }

  @override
  Future<AnswerEvaluationResult> evaluateAnswer({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required String questionText,
    required String userAnswer,
  }) async {
    final model = _buildModel(thinkingLevel: ThinkingLevel.low);

    final prompt = '''
You are an expert technical and behavioral interviewer evaluating a candidate's mock interview answer.

Context:
- Sector: ${role.sectorName}
- Job Role: ${role.roleName}
- Difficulty: $difficultyLevel
- Interview Type: $interviewType
- Question: $questionText
- Candidate's Answer: $userAnswer

Evaluation Rules:
1. Evaluate based on actual meaning, reasoning, relevance, technical/domain correctness, and completeness — NOT simple keyword matching.
2. Accept different valid ways of explaining the same concept. Do NOT penalize a thorough answer just because it uses different wording.
3. Score fairly from 0.0 to 10.0 (one decimal place). Set "isCorrect" to true when score >= 6.0.
4. Provide a concise, high-quality "idealAnswer" and constructive, specific feedback.
5. Return ONLY valid JSON with these exact keys:
{
  "score": 8.0,
  "isCorrect": true,
  "relevance": "...",
  "technicalCorrectness": "...",
  "completeness": "...",
  "strengths": "...",
  "weaknesses": "...",
  "idealAnswer": "...",
  "suggestions": "..."
}
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Empty evaluation response from Gemini.');
    }

    final map = _decodeJsonObject(text);
    final score = _tryParseScore(map['score']);
    if (score == null) {
      throw const FormatException('Invalid score in AI evaluation.');
    }
    final isCorrect = map['isCorrect'] is bool
        ? map['isCorrect'] as bool
        : score >= AppConstants.passingQuestionScore;

    return AnswerEvaluationResult(
      score: score,
      isCorrect: isCorrect,
      relevance: map['relevance']?.toString().trim() ?? 'Relevant',
      technicalCorrectness:
          map['technicalCorrectness']?.toString().trim() ?? 'Evaluated',
      completeness: map['completeness']?.toString().trim() ?? 'Evaluated',
      strengths: _requireNonEmptyString(map, 'strengths'),
      weaknesses: _requireNonEmptyString(map, 'weaknesses'),
      idealAnswer: _requireNonEmptyString(map, 'idealAnswer'),
      suggestions: _requireNonEmptyString(map, 'suggestions'),
      isMock: false,
    );
  }

  @override
  Future<OverallSummaryResult> generateOverallSummary({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required List<EvaluatedQuestionInput> evaluations,
  }) async {
    final model = _buildModel(thinkingLevel: ThinkingLevel.low);

    final serialized = evaluations
        .map(
          (e) => {
            'questionNumber': e.questionNumber,
            'questionText': e.questionText,
            'userAnswer': e.userAnswer,
            'score': e.score,
            'strengths': e.strengths,
            'weaknesses': e.weaknesses,
          },
        )
        .toList();

    final prompt = '''
You are summarizing a completed mock interview session.

Context:
- Sector: ${role.sectorName}
- Job Role: ${role.roleName}
- Difficulty: $difficultyLevel
- Interview Type: $interviewType
- Per-question evaluations: ${jsonEncode(serialized)}

Return ONLY valid JSON with these exact keys:
{
  "overallScore": 8.0,
  "strengths": "2-3 concise sentences summarizing what the candidate did well.",
  "weaknesses": "2-3 concise sentences summarizing knowledge or explanation gaps.",
  "improvementTips": "2-3 concise, actionable tips for next practice.",
  "overallSummary": "1-2 sentence overall headline summary suitable for interview history."
}
''';

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Empty summary response from Gemini.');
    }

    final map = _decodeJsonObject(text);
    // Always compute overall score from exact floating-point mean of evaluated
    // questions so LLM arithmetic or scale slips cannot produce 0.0 / mismatches.
    final score = evaluations.isNotEmpty
        ? ScoreUtils.computeAverageScore(evaluations.map((e) => e.score))
        : (_tryParseScore(map['overallScore']) ?? 0.0);

    return OverallSummaryResult(
      overallScore: score,
      strengths: _requireNonEmptyString(map, 'strengths'),
      weaknesses: _requireNonEmptyString(map, 'weaknesses'),
      improvementTips: _requireNonEmptyString(map, 'improvementTips'),
      overallSummary: _requireNonEmptyString(map, 'overallSummary'),
      isMock: false,
    );
  }
}

/// Clearly labeled offline/fallback mock AI service for testing when Gemini AI
/// Logic is not yet enabled or reachable.
class MockInterviewAiService implements AiInterviewService {
  MockInterviewAiService({this.fallbackReason});

  final String? fallbackReason;

  @override
  Future<GeneratedQuestionsBatch> generateQuestions({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required int totalQuestions,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final pool = _buildQuestionPool(
      role: role,
      difficultyLevel: difficultyLevel,
      interviewType: interviewType,
    );

    final questions = List.generate(totalQuestions, (index) {
      final text = index < pool.length
          ? pool[index]
          : _buildExtraQuestion(role, difficultyLevel, interviewType, index + 1);
      return GeneratedQuestionItem(
        questionNumber: index + 1,
        questionText: text,
        isMock: true,
      );
    });

    return GeneratedQuestionsBatch(
      questions: questions,
      isMock: true,
      fallbackReason: fallbackReason,
    );
  }

  @override
  Future<AnswerEvaluationResult> evaluateAnswer({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required String questionText,
    required String userAnswer,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 550));

    final cleaned = userAnswer.trim();
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final wordCount = words.length;
    final lowerAnswer = cleaned.toLowerCase();

    final questionTerms = questionText
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 4)
        .toSet();
    final roleTerms = <String>{
      ...role.keywords.map((k) => k.toLowerCase()),
      ...role.roleName.toLowerCase().split(RegExp(r'\s+')),
    };

    final questionOverlap = questionTerms.where(lowerAnswer.contains).length;
    final roleOverlap = roleTerms.where((t) => t.length >= 3 && lowerAnswer.contains(t)).length;
    final hasReasoning = RegExp(
      r'\b(because|therefore|however|first|second|example|impact|measure|trade-?off|verify|step)\b',
    ).hasMatch(lowerAnswer);

    double score = 3.0;
    if (wordCount >= 12) score += 1.5;
    if (wordCount >= 28) score += 1.5;
    if (wordCount >= 50) score += 0.7;
    if (questionOverlap >= 1) score += 1.0;
    if (questionOverlap >= 3) score += 0.6;
    if (roleOverlap >= 1) score += 0.7;
    if (hasReasoning) score += 0.8;
    if (difficultyLevel == 'Hard') score -= 0.3;

    score = double.parse(score.clamp(2.0, 9.4).toStringAsFixed(1));
    final isCorrect = score >= AppConstants.passingQuestionScore;

    final topicHint = role.keywords.isNotEmpty
        ? role.keywords.take(3).join(', ')
        : role.roleName;

    final strengths = isCorrect
        ? 'Clear structure and relevant focus on key ${role.roleName} concepts.'
        : 'Addressed the prompt directly with an initial direction.';
    final weaknesses = wordCount < 25
        ? 'Answer is relatively brief and misses concrete metrics, trade-offs, or a real example.'
        : 'Could strengthen depth by explicitly connecting edge cases and measurable outcomes ($topicHint).';
    final suggestions =
        'Structure your response with core principles first, add one concrete real-world example, and mention measurable checks or edge cases.';
    final idealAnswer =
        'A strong ${role.roleName} response should define the core concept clearly, walk through a structured step-by-step approach referencing $topicHint, highlight trade-offs or risks, and conclude with a concrete example or metric.';

    return AnswerEvaluationResult(
      score: score,
      isCorrect: isCorrect,
      relevance: questionOverlap > 0 ? 'Directly relevant' : 'Partially aligned',
      technicalCorrectness: isCorrect ? 'Sound core reasoning' : 'Needs deeper accuracy',
      completeness: wordCount >= 30 ? 'Well-developed' : 'Brief coverage',
      strengths: strengths,
      weaknesses: weaknesses,
      idealAnswer: idealAnswer,
      suggestions: suggestions,
      isMock: true,
      fallbackReason: fallbackReason,
    );
  }

  @override
  Future<OverallSummaryResult> generateOverallSummary({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required List<EvaluatedQuestionInput> evaluations,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final rounded = ScoreUtils.computeAverageScore(
      evaluations.map((e) => e.score),
    );
    final goodCount =
        evaluations.where((e) => e.score >= AppConstants.passingQuestionScore).length;

    final strengths = goodCount > 0
        ? 'Demonstrated solid foundational grasp across $goodCount of ${evaluations.length} ${role.roleName} questions with clear core reasoning.'
        : 'Attempted all ${evaluations.length} questions consistently and stayed focused on the ${role.roleName} prompt.';
    final weaknesses =
        'Several responses stayed high-level and omitted deeper trade-offs, quantitative thresholds, or edge-case handling expected at $difficultyLevel difficulty.';
    final improvementTips =
        'Use the STAR or Problem-Approach-Result structure, anchor concepts with one concrete example, and explicitly state validation criteria.';
    final overallSummary =
        '[Mock AI Evaluation] Scored $rounded/10 across ${evaluations.length} $difficultyLevel questions for ${role.roleName}. Strengthen concrete examples and technical depth.';

    return OverallSummaryResult(
      overallScore: rounded,
      strengths: strengths,
      weaknesses: weaknesses,
      improvementTips: improvementTips,
      overallSummary: overallSummary,
      isMock: true,
      fallbackReason: fallbackReason,
    );
  }

  List<String> _buildQuestionPool({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
  }) {
    final r = role.roleName;
    final s = role.sectorName;
    final kw = role.keywords.isEmpty ? [r, s] : role.keywords;

    final behavioral = <String>[
      'Tell me about a challenging problem you faced related to $r and how you resolved it step by step.',
      'Describe a time you had to handle conflicting priorities under a tight deadline in $s. How did you communicate with stakeholders?',
      'How do you keep your skills sharp around ${kw.first} and handle constructive feedback on your work?',
      'Tell me about a mistake or oversight you caught early in a project. What process did you put in place afterward?',
      'Describe a situation where you had to explain a complex ${kw.first} decision to a non-technical or cross-functional partner.',
    ];

    final domain = <String>[
      if (role.roleId == 'bank_po' || role.sectorName == 'Banking & Finance') ...[
        'How would you evaluate the creditworthiness of a small retail business applying for a working capital loan, and which financial ratios would you inspect first?',
        'Explain the difference between Repo Rate and Reverse Repo Rate, and how an RBI rate hike impacts retail lending and deposit growth.',
        'A long-standing customer requests a waiver on a delayed EMI penalty due to a medical emergency. How do you balance policy compliance with customer retention?',
        'What red flags do you look for during KYC verification and early-stage NPA monitoring?',
        'Compare Current Ratio and Debt Service Coverage Ratio (DSCR) when assessing borrower liquidity.',
      ] else if (role.roleId == 'flutter_dev') ...[
        'Explain the difference between StatelessWidget and StatefulWidget, and how Flutter uses the Element tree and Keys during rebuilds.',
        'How do you structure state management in a growing Flutter app, and how do you avoid unnecessary widget tree rebuilds?',
        'Walk through how you integrate Firebase Authentication and Cloud Firestore cleanly with offline error handling in Flutter.',
        'How would you diagnose and fix UI jank caused by expensive builds or large scrollable lists in Flutter?',
        'Explain how Isolates, async/await, and Streams differ in Dart and when you choose each one.',
      ] else ...[
        'In the context of $r ($s), how do you apply ${kw.first} to solve a $difficultyLevel-level real-world scenario?',
        'What are the key trade-offs and common failure points when working with ${kw.length > 1 ? kw[1] : kw.first} as a $r?',
        'Walk through how you would audit quality, compliance, or accuracy when handling ${kw.length > 2 ? kw[2] : kw.first} on the job.',
        'Suppose requirements change mid-way during a critical $r deliverable. How would you adapt your ${kw.first} approach?',
        'What metrics or validation checks would you rely on to prove your $r solution works reliably in production?',
      ],
    ];

    if (interviewType == 'HR / Behavioral') {
      return [...behavioral, ...domain];
    }
    if (interviewType == 'Technical / Domain') {
      return [...domain, ...behavioral];
    }

    // Mixed: interleave domain & behavioral
    final mixed = <String>[];
    final maxLen = max(domain.length, behavioral.length);
    for (var i = 0; i < maxLen; i++) {
      if (i < domain.length) mixed.add(domain[i]);
      if (i < behavioral.length) mixed.add(behavioral[i]);
    }
    return mixed;
  }

  String _buildExtraQuestion(
    JobRoleModel role,
    String difficultyLevel,
    String interviewType,
    int number,
  ) {
    final kw = role.keywords;
    final topic = kw.isEmpty
        ? role.roleName
        : kw[(number - 1) % kw.length];
    return 'Question $number ($difficultyLevel • $interviewType): How would you approach a complex ${role.roleName} task centered on $topic, and how would you verify the outcome?';
  }
}

/// Primary coordinator that calls Gemini via Firebase AI Logic and transparently
/// falls back to [MockInterviewAiService] if AI Logic is not yet enabled/reachable.
class InterviewAiCoordinator implements AiInterviewService {
  InterviewAiCoordinator({
    FirebaseAiInterviewService? liveService,
  }) : _liveService = liveService ?? FirebaseAiInterviewService();

  final FirebaseAiInterviewService _liveService;
  static const Duration _aiRequestTimeout = Duration(seconds: 25);

  @override
  Future<GeneratedQuestionsBatch> generateQuestions({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required int totalQuestions,
  }) async {
    try {
      return await _liveService
          .generateQuestions(
            role: role,
            difficultyLevel: difficultyLevel,
            interviewType: interviewType,
            totalQuestions: totalQuestions,
          )
          .timeout(_aiRequestTimeout);
    } catch (e, stack) {
      final mock = MockInterviewAiService(fallbackReason: e.toString());
      debugPrint('AI ERROR: $e');
      debugPrint('$stack');
      return mock.generateQuestions(
        role: role,
        difficultyLevel: difficultyLevel,
        interviewType: interviewType,
        totalQuestions: totalQuestions,
      );
    }
  }

  @override
  Future<AnswerEvaluationResult> evaluateAnswer({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required String questionText,
    required String userAnswer,
  }) async {
    try {
      return await _liveService
          .evaluateAnswer(
            role: role,
            difficultyLevel: difficultyLevel,
            interviewType: interviewType,
            questionText: questionText,
            userAnswer: userAnswer,
          )
          .timeout(_aiRequestTimeout);
    } catch (e, stack) {
      final mock = MockInterviewAiService(fallbackReason: e.toString());
      debugPrint('AI ERROR: $e');
      debugPrint('$stack');
      return mock.evaluateAnswer(
        role: role,
        difficultyLevel: difficultyLevel,
        interviewType: interviewType,
        questionText: questionText,
        userAnswer: userAnswer,
      );
    }
  }

  @override
  Future<OverallSummaryResult> generateOverallSummary({
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required List<EvaluatedQuestionInput> evaluations,
  }) async {
    try {
      return await _liveService
          .generateOverallSummary(
            role: role,
            difficultyLevel: difficultyLevel,
            interviewType: interviewType,
            evaluations: evaluations,
          )
          .timeout(_aiRequestTimeout);
    } catch (e, stack) {
      final mock = MockInterviewAiService(fallbackReason: e.toString());
      debugPrint('AI ERROR: $e');
      debugPrint('$stack');
      return mock.generateOverallSummary(
        role: role,
        difficultyLevel: difficultyLevel,
        interviewType: interviewType,
        evaluations: evaluations,
      );
    }
  }
}
