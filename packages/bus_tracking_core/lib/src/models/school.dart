class School {
  const School({required this.id, required this.name, required this.city});

  final String id;
  final String name;
  final String city;

  factory School.fromMap(String id, Map<String, dynamic> map) {
    return School(
      id: id,
      name: (map['name'] as String?) ?? 'Montfort School Nagpur',
      city: (map['city'] as String?) ?? 'Nagpur',
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'city': city};
}
