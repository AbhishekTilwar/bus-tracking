class ParentProfile {
  const ParentProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.schoolId,
    required this.childrenIds,
    this.phone,
  });

  final String id;
  final String name;
  final String email;
  final String schoolId;
  final List<String> childrenIds;
  final String? phone;

  factory ParentProfile.fromMap(String id, Map<String, dynamic> map) {
    final rawChildren = map['childrenIds'];
    final ids = rawChildren is Iterable
        ? rawChildren.map((e) => e.toString()).toList()
        : <String>[];
    return ParentProfile(
      id: id,
      name: (map['name'] as String?) ?? 'Parent',
      email: (map['email'] as String?) ?? '',
      schoolId: (map['schoolId'] as String?) ?? '',
      childrenIds: ids,
      phone: map['phone'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'schoolId': schoolId,
    'childrenIds': childrenIds,
    if (phone != null) 'phone': phone,
  };
}
