class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.schoolId,
    required this.assignedBusId,
    this.phone,
  });

  final String id;
  final String name;
  final String email;
  final String schoolId;
  final String assignedBusId;
  final String? phone;

  factory DriverProfile.fromMap(String id, Map<String, dynamic> map) {
    return DriverProfile(
      id: id,
      name: (map['name'] as String?) ?? 'Driver',
      email: (map['email'] as String?) ?? '',
      schoolId: (map['schoolId'] as String?) ?? '',
      assignedBusId: (map['assignedBusId'] as String?) ?? '',
      phone: map['phone'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'schoolId': schoolId,
    'assignedBusId': assignedBusId,
    if (phone != null) 'phone': phone,
  };
}
