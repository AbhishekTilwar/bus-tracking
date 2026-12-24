class ChildStudent {
  const ChildStudent({
    required this.id,
    required this.name,
    required this.grade,
    required this.parentId,
    required this.schoolId,
    required this.busId,
  });

  final String id;
  final String name;
  final String grade;
  final String parentId;
  final String schoolId;
  final String busId;

  factory ChildStudent.fromMap(String id, Map<String, dynamic> map) {
    return ChildStudent(
      id: id,
      name: (map['name'] as String?) ?? 'Student',
      grade: (map['grade'] as String?) ?? '',
      parentId: (map['parentId'] as String?) ?? '',
      schoolId: (map['schoolId'] as String?) ?? '',
      busId: (map['busId'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'grade': grade,
    'parentId': parentId,
    'schoolId': schoolId,
    'busId': busId,
  };
}
