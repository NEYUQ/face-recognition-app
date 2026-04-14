/// Model matching the API CheckinResult schema.
class CheckinResult {
  final bool matched;
  final String? employeeId;
  final String? name;
  final String? department;
  final double? similarity;
  final String timestamp;
  final String message;

  CheckinResult({
    required this.matched,
    this.employeeId,
    this.name,
    this.department,
    this.similarity,
    required this.timestamp,
    required this.message,
  });

  factory CheckinResult.fromJson(Map<String, dynamic> json) {
    return CheckinResult(
      matched: json['matched'] as bool,
      employeeId: json['employee_id'] as String?,
      name: json['name'] as String?,
      department: json['department'] as String?,
      similarity: (json['similarity'] as num?)?.toDouble(),
      timestamp: json['timestamp'] as String,
      message: json['message'] as String,
    );
  }
}
