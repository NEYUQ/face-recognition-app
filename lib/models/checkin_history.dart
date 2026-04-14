/// A single check-in history record.
class CheckinHistoryItem {
  final String employeeId;
  final String name;
  final String? department;
  final double similarity;
  final String timestamp;

  CheckinHistoryItem({
    required this.employeeId,
    required this.name,
    this.department,
    required this.similarity,
    required this.timestamp,
  });

  factory CheckinHistoryItem.fromJson(Map<String, dynamic> json) {
    return CheckinHistoryItem(
      employeeId: json['employee_id'] as String,
      name: json['name'] as String,
      department: json['department'] as String?,
      similarity: (json['similarity'] as num).toDouble(),
      timestamp: json['timestamp'] as String,
    );
  }
}

/// Response containing check-in history.
class CheckinHistoryResponse {
  final int total;
  final List<CheckinHistoryItem> records;

  CheckinHistoryResponse({
    required this.total,
    required this.records,
  });

  factory CheckinHistoryResponse.fromJson(Map<String, dynamic> json) {
    return CheckinHistoryResponse(
      total: json['total'] as int,
      records: (json['records'] as List)
          .map((e) => CheckinHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
