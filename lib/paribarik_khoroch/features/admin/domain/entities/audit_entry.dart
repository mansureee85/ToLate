class AuditEntry {
  final String id;
  final String action;
  final String category; // branding, theme, content, featureFlags, adminManagement
  final String fieldChanged;
  final dynamic oldValue;
  final dynamic newValue;
  final String performedBy;
  final String performedByName;
  final String performedByRole;
  final DateTime timestamp;
  final String deviceInfo;
  final String appVersion;

  const AuditEntry({
    required this.id,
    required this.action,
    required this.category,
    required this.fieldChanged,
    required this.oldValue,
    required this.newValue,
    required this.performedBy,
    required this.performedByName,
    required this.performedByRole,
    required this.timestamp,
    this.deviceInfo = 'Flutter Mobile',
    this.appVersion = '1.0.0',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action': action,
      'category': category,
      'fieldChanged': fieldChanged,
      'oldValue': oldValue,
      'newValue': newValue,
      'performedBy': performedBy,
      'performedByName': performedByName,
      'performedByRole': performedByRole,
      'timestamp': timestamp.toIso8601String(),
      'deviceInfo': deviceInfo,
      'appVersion': appVersion,
    };
  }

  factory AuditEntry.fromMap(Map<String, dynamic> map, String id) {
    return AuditEntry(
      id: id,
      action: map['action'] as String? ?? '',
      category: map['category'] as String? ?? 'branding',
      fieldChanged: map['fieldChanged'] as String? ?? '',
      oldValue: map['oldValue'],
      newValue: map['newValue'],
      performedBy: map['performedBy'] as String? ?? '',
      performedByName: map['performedByName'] as String? ?? 'Admin',
      performedByRole: map['performedByRole'] as String? ?? 'admin',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
      deviceInfo: map['deviceInfo'] as String? ?? 'Flutter Mobile',
      appVersion: map['appVersion'] as String? ?? '1.0.0',
    );
  }
}

