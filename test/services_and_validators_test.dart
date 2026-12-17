import 'package:ai_mock_interview/core/constants/app_constants.dart';
import 'package:ai_mock_interview/core/utils/date_formatter.dart';
import 'package:ai_mock_interview/core/utils/validators.dart';
import 'package:ai_mock_interview/data/preset_job_roles.dart';
import 'package:ai_mock_interview/features/live_interview/services/ai_interview_service.dart';
import 'package:ai_mock_interview/models/interview_session_model.dart';
import 'package:ai_mock_interview/models/job_role_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('validates email, name, phone, password, and answer', () {
      expect(AppValidators.validateEmail(''), isNotNull);
      expect(AppValidators.validateEmail('bad-email'), isNotNull);
      expect(AppValidators.validateEmail('maya@university.edu'), isNull);

      expect(AppValidators.validateFullName(''), isNotNull);
      expect(AppValidators.validateFullName('A'), isNotNull);
      expect(AppValidators.validateFullName('Rahul Sharma'), isNull);

      expect(AppValidators.validatePhone('', required: false), isNull);
      expect(AppValidators.validatePhone('', required: true), isNotNull);
      expect(AppValidators.validatePhone('9820451729', required: true), isNull);
      expect(AppValidators.validatePhone('0987654321kjhgfds', required: true), isNotNull);
      expect(AppValidators.validatePhone('98204 51729', required: true), isNotNull);
      expect(AppValidators.validatePhone('123456789', required: true), isNotNull);
      expect(AppValidators.validatePhone('12345678901', required: true), isNotNull);
      expect(AppValidators.validatePhone('+919820451729', required: true), isNotNull);

      expect(AppValidators.validatePassword('123'), isNotNull);
      expect(AppValidators.validatePassword('secret123'), isNull);

      expect(AppValidators.validateAnswer('   '), isNotNull);
      expect(AppValidators.validateAnswer('yes'), isNotNull);
      expect(
        AppValidators.validateAnswer(
          'I check Current Ratio and DSCR before approving working capital.',
        ),
        isNull,
      );
    });
  });

  group('AppFormatters & Sector Metadata', () {
    test('formats initials, first name, and covers all 8 sectors', () {
      expect(AppFormatters.initialsFromName('Rahul Sharma'), 'RS');
      expect(AppFormatters.firstName('Rahul Sharma'), 'Rahul');
      expect(kSectorOptions, hasLength(8));

      for (final sector in InterviewSectors.all) {
        final hasRole = kPresetJobRoles.any((r) => r.sectorName == sector);
        expect(hasRole, isTrue, reason: 'Missing preset role for $sector');
      }
    });
  });

  group('MockInterviewAiService', () {
    final service = MockInterviewAiService();
    final bankPo = kPresetJobRoles.firstWhere((r) => r.roleId == 'bank_po');

    test('generates requested number of unique questions', () async {
      final batch = await service.generateQuestions(
        role: bankPo,
        difficultyLevel: DifficultyLevels.medium,
        interviewType: InterviewTypes.technicalOrDomain,
        totalQuestions: 8,
      );

      expect(batch.isMock, isTrue);
      expect(batch.questions, hasLength(8));
      final texts = batch.questions.map((q) => q.questionText).toSet();
      expect(texts, hasLength(8));
    });

    test('evaluates answers and produces overall summary', () async {
      final eval = await service.evaluateAnswer(
        role: bankPo,
        difficultyLevel: DifficultyLevels.medium,
        interviewType: InterviewTypes.technicalOrDomain,
        questionText: 'How would you evaluate creditworthiness for a working capital loan?',
        userAnswer:
            'First I inspect 12 months of bank statements and GST filings, then check Current Ratio, DSCR, and credit bureau score because cash flow stability shows repayment capacity.',
      );

      expect(eval.isMock, isTrue);
      expect(eval.score, inInclusiveRange(0.0, 10.0));
      expect(eval.idealAnswer, isNotEmpty);
      expect(eval.strengths, isNotEmpty);
      expect(eval.weaknesses, isNotEmpty);
      expect(eval.suggestions, isNotEmpty);

      final summary = await service.generateOverallSummary(
        role: bankPo,
        difficultyLevel: DifficultyLevels.medium,
        interviewType: InterviewTypes.technicalOrDomain,
        evaluations: [
          EvaluatedQuestionInput(
            questionNumber: 1,
            questionText: 'Q1',
            userAnswer: 'A1',
            score: eval.score,
            strengths: eval.strengths,
            weaknesses: eval.weaknesses,
          ),
        ],
      );

      expect(summary.isMock, isTrue);
      expect(summary.overallSummary, contains('[Mock AI Evaluation]'));
      expect(summary.overallScore, inInclusiveRange(0.0, 10.0));
    });
  });
}
