/// Contact page enquiry: the services a visitor wants, how to reach them and
/// a short description.
class ContactEnquiry {
  const ContactEnquiry({
    required this.fullName,
    required this.mobile,
    required this.services,
    required this.description,
    required this.submissionId,
    this.timeToComplete,
  });

  final String fullName;

  /// WhatsApp / mobile number.
  final String mobile;
  final List<String> services;
  final String description;

  /// One per visit to the form, so a retried request is stored and emailed once.
  final String submissionId;

  /// How long the visitor spent on the form; the backend uses it as a
  /// light anti-spam signal.
  final Duration? timeToComplete;

  Map<String, Object?> toMap() => {
    'fullName': fullName,
    'mobile': mobile,
    'services': services,
    'description': description,
    'submissionId': submissionId,
    if (timeToComplete != null) 'elapsedMs': timeToComplete!.inMilliseconds,
  };
}

enum SubmissionStatus { success, backendNotConnected, failure }

class SubmissionResult {
  const SubmissionResult(this.status, [this.message]);

  final SubmissionStatus status;
  final String? message;
}
