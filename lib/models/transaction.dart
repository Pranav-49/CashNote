import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 1)
class Transaction extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String personId;

  @HiveField(2)
  late double amount; // Positive = given, Negative = received

  @HiveField(3)
  late DateTime date;

  @HiveField(4)
  String? note;

  Transaction({
    required this.id,
    required this.personId,
    required this.amount,
    required this.date,
    this.note,
  });

  Transaction copyWith({
    String? id,
    String? personId,
    double? amount,
    DateTime? date,
    String? note,
  }) {
    return Transaction(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }
}
