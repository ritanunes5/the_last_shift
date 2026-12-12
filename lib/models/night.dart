class Night {
  final int id;
  final int number;
  final String name;
  final String difficulty;

  const Night({
    required this.id,
    required this.number,
    required this.name,
    required this.difficulty,
  });

  factory Night.fromMap(Map<String, dynamic> map) {
    return Night(
      id: map['id'] as int,
      number: map['number'] as int,
      name: map['name'] as String,
      difficulty: map['difficulty'] as String,
    );
  }
}