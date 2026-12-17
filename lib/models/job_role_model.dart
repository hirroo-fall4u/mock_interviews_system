import 'package:cloud_firestore/cloud_firestore.dart';

/// Supported `sector_name` values for the `job_roles` collection.
abstract final class InterviewSectors {
  static const String itAndEngineering = 'IT & Engineering';
  static const String generalManagementAndHr = 'General Management & HR';
  static const String governmentAndPublicSector = 'Government & Public Sector';
  static const String bankingAndFinance = 'Banking & Finance';
  static const String healthcareAndPharma = 'Healthcare & Pharma';
  static const String salesMarketingAndCustomerOps =
      'Sales, Marketing & Customer Operations';
  static const String lawAndLegalServices = 'Law & Legal Services';
  static const String educationAndTeaching = 'Education & Teaching';

  static const List<String> all = [
    itAndEngineering,
    generalManagementAndHr,
    governmentAndPublicSector,
    bankingAndFinance,
    healthcareAndPharma,
    salesMarketingAndCustomerOps,
    lawAndLegalServices,
    educationAndTeaching,
  ];
}

/// Firestore model for the `job_roles` collection.
class JobRoleModel {
  const JobRoleModel({
    required this.roleId,
    required this.sectorName,
    required this.roleName,
    required this.keywords,
    this.isCustom = false,
    this.createdBy,
    this.isActive = true,
  });

  final String roleId;
  final String sectorName;
  final String roleName;
  final List<String> keywords;
  final bool isCustom;
  final String? createdBy;
  final bool isActive;

  factory JobRoleModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return JobRoleModel.fromMap(data, documentId: doc.id);
  }

  factory JobRoleModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawKeywords = map['keywords'] as List<dynamic>? ?? const [];
    return JobRoleModel(
      roleId: (map['role_id'] as String?) ?? documentId ?? '',
      sectorName: (map['sector_name'] as String?) ?? '',
      roleName: (map['role_name'] as String?) ?? '',
      keywords: rawKeywords.map((e) => e.toString()).toList(),
      isCustom: (map['is_custom'] as bool?) ?? false,
      createdBy: map['created_by'] as String?,
      isActive: (map['is_active'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'role_id': roleId,
      'sector_name': sectorName,
      'role_name': roleName,
      'keywords': keywords,
      'is_custom': isCustom,
      'created_by': createdBy,
      'is_active': isActive,
    };
  }

  JobRoleModel copyWith({
    String? roleId,
    String? sectorName,
    String? roleName,
    List<String>? keywords,
    bool? isCustom,
    String? createdBy,
    bool? isActive,
  }) {
    return JobRoleModel(
      roleId: roleId ?? this.roleId,
      sectorName: sectorName ?? this.sectorName,
      roleName: roleName ?? this.roleName,
      keywords: keywords ?? this.keywords,
      isCustom: isCustom ?? this.isCustom,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
    );
  }
}
