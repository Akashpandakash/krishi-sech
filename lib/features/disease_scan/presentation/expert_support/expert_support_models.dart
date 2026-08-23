class ExpertSupportContext {
  const ExpertSupportContext({
    this.cropName,
    this.issue,
    this.severity,
    this.imagePath,
  });

  final String? cropName;
  final String? issue;
  final String? severity;
  final String? imagePath;

  bool get hasCrop => cropName?.trim().isNotEmpty == true;
  bool get hasIssue => issue?.trim().isNotEmpty == true;
  bool get hasSeverity => severity?.trim().isNotEmpty == true;
}

enum ExpertSupportLanguage { bengali, hindi, english }

class ExpertSupportRequest {
  const ExpertSupportRequest({
    required this.context,
    required this.problemDescription,
    required this.preferredLanguage,
    this.photoPath,
  });

  final ExpertSupportContext context;
  final String problemDescription;
  final ExpertSupportLanguage preferredLanguage;
  final String? photoPath;
}
