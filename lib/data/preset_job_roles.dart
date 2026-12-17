import '../models/job_role_model.dart';

/// Default preset job roles across all 8 finalized interview sectors.
const List<JobRoleModel> kPresetJobRoles = [
  // 1. IT & Engineering
  JobRoleModel(
    roleId: 'flutter_dev',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Flutter Developer',
    keywords: [
      'Dart',
      'Flutter',
      'State Management',
      'Widgets',
      'Firebase',
      'REST API',
    ],
  ),
  JobRoleModel(
    roleId: 'android_dev',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Android Developer',
    keywords: [
      'Kotlin',
      'Jetpack Compose',
      'Coroutines',
      'MVVM',
      'Room',
      'Android SDK',
    ],
  ),
  JobRoleModel(
    roleId: 'web_dev',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Web Developer',
    keywords: [
      'HTML',
      'CSS',
      'JavaScript',
      'TypeScript',
      'Responsive Design',
      'Web Performance',
    ],
  ),
  JobRoleModel(
    roleId: 'full_stack_dev',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Full Stack Developer',
    keywords: [
      'Frontend',
      'Backend',
      'REST API',
      'SQL',
      'Authentication',
      'Cloud Deployment',
    ],
  ),
  JobRoleModel(
    roleId: 'backend_dev',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Backend Engineer',
    keywords: [
      'APIs',
      'Microservices',
      'SQL',
      'NoSQL',
      'Authentication',
      'Caching',
    ],
  ),
  JobRoleModel(
    roleId: 'software_engineer',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Software Engineer',
    keywords: [
      'Data Structures',
      'Algorithms',
      'OOP',
      'System Design',
      'Databases',
      'Testing',
    ],
  ),
  JobRoleModel(
    roleId: 'data_analyst',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Data Analyst',
    keywords: [
      'SQL',
      'Python',
      'Data Visualization',
      'Statistics',
      'Excel',
      'Dashboards',
    ],
  ),
  JobRoleModel(
    roleId: 'ai_ml_engineer',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'AI/ML Engineer',
    keywords: [
      'Machine Learning',
      'Deep Learning',
      'LLMs',
      'PyTorch',
      'Model Evaluation',
      'Feature Engineering',
    ],
  ),
  JobRoleModel(
    roleId: 'cybersecurity_analyst',
    sectorName: InterviewSectors.itAndEngineering,
    roleName: 'Cybersecurity Analyst',
    keywords: [
      'Network Security',
      'OWASP',
      'Threat Modeling',
      'Incident Response',
      'IAM',
      'Encryption',
    ],
  ),

  // 2. General Management & HR
  JobRoleModel(
    roleId: 'hr_executive',
    sectorName: InterviewSectors.generalManagementAndHr,
    roleName: 'HR Executive',
    keywords: [
      'Talent Acquisition',
      'Onboarding',
      'Employee Relations',
      'HR Policies',
      'Performance Appraisal',
    ],
  ),
  JobRoleModel(
    roleId: 'hr_manager',
    sectorName: InterviewSectors.generalManagementAndHr,
    roleName: 'HR Manager',
    keywords: [
      'Workforce Planning',
      'Compensation',
      'Retention',
      'Labor Compliance',
      'Culture Building',
    ],
  ),
  JobRoleModel(
    roleId: 'business_analyst',
    sectorName: InterviewSectors.generalManagementAndHr,
    roleName: 'Business Analyst',
    keywords: [
      'Requirements Gathering',
      'BRD',
      'Process Mapping',
      'Stakeholder Management',
      'KPIs',
    ],
  ),
  JobRoleModel(
    roleId: 'project_manager',
    sectorName: InterviewSectors.generalManagementAndHr,
    roleName: 'Project Manager',
    keywords: [
      'Agile',
      'Scrum',
      'Risk Management',
      'Sprint Planning',
      'Delivery Timelines',
    ],
  ),
  JobRoleModel(
    roleId: 'operations_manager',
    sectorName: InterviewSectors.generalManagementAndHr,
    roleName: 'Operations Manager',
    keywords: [
      'Process Optimization',
      'Team Leadership',
      'KPIs',
      'Resource Planning',
      'Stakeholder Management',
    ],
  ),

  // 3. Government & Public Sector
  JobRoleModel(
    roleId: 'upsc_civil_services',
    sectorName: InterviewSectors.governmentAndPublicSector,
    roleName: 'Civil Services (UPSC / State PSC)',
    keywords: [
      'Public Administration',
      'Governance',
      'Current Affairs',
      'Ethics',
      'Policy Analysis',
    ],
  ),
  JobRoleModel(
    roleId: 'ssc_cgl_officer',
    sectorName: InterviewSectors.governmentAndPublicSector,
    roleName: 'SSC / Public Sector Officer',
    keywords: [
      'General Awareness',
      'Quantitative Aptitude',
      'Reasoning',
      'Public Policy',
      'Administration',
    ],
  ),

  // 4. Banking & Finance
  JobRoleModel(
    roleId: 'bank_po',
    sectorName: InterviewSectors.bankingAndFinance,
    roleName: 'Bank PO',
    keywords: [
      'Banking Awareness',
      'RBI Policies',
      'Financial Ratios',
      'Customer Service',
      'Credit Risk',
    ],
  ),
  JobRoleModel(
    roleId: 'financial_analyst',
    sectorName: InterviewSectors.bankingAndFinance,
    roleName: 'Financial Analyst',
    keywords: [
      'Financial Modeling',
      'Valuation',
      'Balance Sheet',
      'Cash Flow',
      'Risk Management',
    ],
  ),
  JobRoleModel(
    roleId: 'bank_clerk',
    sectorName: InterviewSectors.bankingAndFinance,
    roleName: 'Clerk',
    keywords: [
      'Retail Banking',
      'KYC',
      'Cash Handling',
      'Customer Operations',
      'NEFT/RTGS',
    ],
  ),
  JobRoleModel(
    roleId: 'credit_officer',
    sectorName: InterviewSectors.bankingAndFinance,
    roleName: 'Credit Officer',
    keywords: [
      'Credit Underwriting',
      'DSCR',
      'Current Ratio',
      'Working Capital',
      'NPA Management',
    ],
  ),
  JobRoleModel(
    roleId: 'banking_associate',
    sectorName: InterviewSectors.bankingAndFinance,
    roleName: 'Banking Associate',
    keywords: [
      'Account Operations',
      'Digital Banking',
      'Compliance',
      'Cross-Selling',
      'Customer Support',
    ],
  ),

  // 5. Healthcare & Pharma
  JobRoleModel(
    roleId: 'medical_officer',
    sectorName: InterviewSectors.healthcareAndPharma,
    roleName: 'Medical Officer',
    keywords: [
      'Clinical Diagnosis',
      'Patient Care',
      'Medical Ethics',
      'Emergency Triage',
      'Treatment Protocols',
    ],
  ),
  JobRoleModel(
    roleId: 'pharmacist_qa',
    sectorName: InterviewSectors.healthcareAndPharma,
    roleName: 'Pharmacist / Pharma QA',
    keywords: [
      'Pharmacology',
      'GMP',
      'Drug Safety',
      'Dosage Forms',
      'Regulatory Compliance',
    ],
  ),

  // 6. Sales, Marketing & Customer Operations
  JobRoleModel(
    roleId: 'digital_marketing_exec',
    sectorName: InterviewSectors.salesMarketingAndCustomerOps,
    roleName: 'Digital Marketing Executive',
    keywords: [
      'SEO',
      'SEM',
      'Content Strategy',
      'Conversion Rate',
      'Campaign Analytics',
    ],
  ),
  JobRoleModel(
    roleId: 'business_development_exec',
    sectorName: InterviewSectors.salesMarketingAndCustomerOps,
    roleName: 'Sales / Business Development Executive',
    keywords: [
      'Lead Generation',
      'Negotiation',
      'CRM',
      'Objection Handling',
      'Client Retention',
    ],
  ),

  // 7. Law & Legal Services
  JobRoleModel(
    roleId: 'corporate_legal_counsel',
    sectorName: InterviewSectors.lawAndLegalServices,
    roleName: 'Corporate Legal Associate',
    keywords: [
      'Contract Drafting',
      'Corporate Compliance',
      'Due Diligence',
      'Intellectual Property',
      'Dispute Resolution',
    ],
  ),
  JobRoleModel(
    roleId: 'litigation_advocate',
    sectorName: InterviewSectors.lawAndLegalServices,
    roleName: 'Litigation Advocate',
    keywords: [
      'Case Research',
      'Pleadings',
      'Evidence Act',
      'Constitutional Law',
      'Oral Advocacy',
    ],
  ),

  // 8. Education & Teaching
  JobRoleModel(
    roleId: 'school_teacher',
    sectorName: InterviewSectors.educationAndTeaching,
    roleName: 'School Teacher / Educator',
    keywords: [
      'Lesson Planning',
      'Classroom Management',
      'Pedagogy',
      'Student Assessment',
      'Inclusive Education',
    ],
  ),
  JobRoleModel(
    roleId: 'assistant_professor',
    sectorName: InterviewSectors.educationAndTeaching,
    roleName: 'College Lecturer / Assistant Professor',
    keywords: [
      'Curriculum Design',
      'Academic Research',
      'Mentoring',
      'Assessment Rubrics',
      'Higher Education',
    ],
  ),
];
