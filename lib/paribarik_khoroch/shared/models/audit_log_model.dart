class AuditLogModel {
  final String id;
  final DateTime timestamp;
  final String action;
  final String targetType;
  final String targetId;
  final String details;
  final String performedBy;

  AuditLogModel({
    required this.id,
    required this.timestamp,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.details,
    required this.performedBy,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'action': action,
    'targetType': targetType,
    'targetId': targetId,
    'details': details,
    'performedBy': performedBy,
  };

  factory AuditLogModel.fromMap(Map<String, dynamic> map) {
    return AuditLogModel(
      id: map['id'] ?? '',
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
      action: map['action'] ?? '',
      targetType: map['targetType'] ?? '',
      targetId: map['targetId'] ?? '',
      details: map['details'] ?? '',
      performedBy: map['performedBy'] ?? '',
    );
  }
}

