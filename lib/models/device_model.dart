class Device {
  final String deviceId;
  final String status;
  final String operatingSystem;
  final String osVersion;
  final String deviceType;
  final String? enrollmentDate;
  final String? label;

  const Device({
    required this.deviceId,
    required this.status,
    required this.operatingSystem,
    required this.osVersion,
    required this.deviceType,
    this.enrollmentDate,
    this.label,
  });

  bool get isEnabled => status == 'HABILITADO';
  bool get hasValidId => deviceId != 'NA' && deviceId.isNotEmpty;

  factory Device.fromJson(Map<String, dynamic> json) => Device(
        deviceId: json['deviceId']?.toString() ?? 'NA',
        status: json['status']?.toString() ?? 'N/A',
        operatingSystem: json['operatingSystem']?.toString() ?? 'N/A',
        osVersion: json['osVersion']?.toString() ?? 'N/A',
        deviceType: json['deviceType']?.toString() ?? 'N/A',
        enrollmentDate: json['enrollmentDate']?.toString(),
        label: json['label']?.toString(),
      );
}
