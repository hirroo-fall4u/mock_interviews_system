import 'package:flutter/material.dart';

import '../../models/job_role_model.dart';

/// Application-wide constants and sector display metadata.
abstract final class AppConstants {
  static const String appName = 'AI Mock Interview';
  static const String appTagline = 'Practice Smart. Crack Interviews.';
  static const String appVersion = 'v2.4.0';

  /// Configurable Gemini model name for Firebase AI Logic.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.8-flash',
  );

  static const int minCustomQuestions = 1;
  static const int maxCustomQuestions = 20;
  static const double passingQuestionScore = 6.0;
}

/// UI presentation metadata for each of the 8 finalized Firestore sectors.
class SectorOption {
  const SectorOption({
    required this.firestoreSectorName,
    required this.displayLabel,
    required this.shortTag,
    required this.icon,
  });

  final String firestoreSectorName;
  final String displayLabel;
  final String shortTag;
  final IconData icon;
}

/// Ordered list of the 8 interview sectors matching the Interview Setup grid.
const List<SectorOption> kSectorOptions = [
  SectorOption(
    firestoreSectorName: InterviewSectors.itAndEngineering,
    displayLabel: 'IT & Engineering',
    shortTag: 'IT & Tech',
    icon: Icons.code_rounded,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.generalManagementAndHr,
    displayLabel: 'Management & HR',
    shortTag: 'Management',
    icon: Icons.groups_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.governmentAndPublicSector,
    displayLabel: 'Government & Public',
    shortTag: 'Gov & Public',
    icon: Icons.account_balance_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.bankingAndFinance,
    displayLabel: 'Banking & Finance',
    shortTag: 'Banking & Finance',
    icon: Icons.account_balance_wallet_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.healthcareAndPharma,
    displayLabel: 'Healthcare & Pharma',
    shortTag: 'Healthcare',
    icon: Icons.medical_services_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.salesMarketingAndCustomerOps,
    displayLabel: 'Sales & Marketing',
    shortTag: 'Sales & Mktg',
    icon: Icons.campaign_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.lawAndLegalServices,
    displayLabel: 'Law & Legal',
    shortTag: 'Law & Legal',
    icon: Icons.gavel_outlined,
  ),
  SectorOption(
    firestoreSectorName: InterviewSectors.educationAndTeaching,
    displayLabel: 'Education & Teaching',
    shortTag: 'Education',
    icon: Icons.school_outlined,
  ),
];

/// Returns UI metadata for a Firestore `sector_name`, defaulting cleanly.
SectorOption sectorOptionForName(String sectorName) {
  return kSectorOptions.firstWhere(
    (s) => s.firestoreSectorName == sectorName || s.displayLabel == sectorName,
    orElse: () => kSectorOptions.first,
  );
}
