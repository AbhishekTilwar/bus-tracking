class Bus {
  const Bus({
    required this.id,
    required this.busNumber,
    required this.driverId,
    required this.isActive,
    required this.schoolId,
    this.routeName,
  });

  final String id;
  final String busNumber;
  final String driverId;
  final bool isActive;
  final String schoolId;
  final String? routeName;

  factory Bus.fromMap(String id, Map<String, dynamic> map) {
    return Bus(
      id: id,
      busNumber: (map['busNumber'] as String?) ?? '',
      driverId: (map['driverId'] as String?) ?? '',
      isActive: (map['isActive'] as bool?) ?? false,
      schoolId: (map['schoolId'] as String?) ?? '',
      routeName: map['routeName'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'busNumber': busNumber,
    'driverId': driverId,
    'isActive': isActive,
    'schoolId': schoolId,
    if (routeName != null) 'routeName': routeName,
  };
}
