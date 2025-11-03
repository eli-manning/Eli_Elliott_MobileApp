class Person {
  final String id;
  final String name;
  final String? password;

  Person({
    required this.id,
    required this.name,
    this.password,
  });
}
