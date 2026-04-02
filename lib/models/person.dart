import 'package:hive/hive.dart';

part 'person.g.dart';

@HiveType(typeId: 0)
class Person extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  String? phoneNumber; // Optional phone number for contact integration

  Person({
    required this.id,
    required this.name,
    this.phoneNumber,
  });

  Person copyWith({
    String? id,
    String? name,
    String? phoneNumber,
  }) {
    return Person(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }
}
