class Expense {
  int? id;
  int? tripId;
  int? paidById;

  String name;
  String category;
  double amount;
  String paidBy;
  String splitMethod;
  int participants;
  double perPerson;
  String country;
  String tripName;

  List<dynamic> splits;

  Expense({
    this.id,
    this.tripId,
    this.paidById,
    required this.name,
    required this.category,
    required this.amount,
    required this.paidBy,
    this.splitMethod = 'Equal',
    this.participants = 0,
    this.perPerson = 0,
    required this.country,
    required this.tripName,
    this.splits = const [],
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],

      tripId: json['trip_id'],

      paidById: json['paid_by_id'],

      name: json['title'] ?? '',

      category: json['category'] ?? '',

      amount: double.parse((json['amount'] ?? 0).toString()),

      paidBy: json['paid_by'] ?? '',

      splitMethod: json['split_method'] ?? 'Equal',

      participants: json['participants'] ?? 0,

      perPerson: double.parse((json['per_person'] ?? 0).toString()),

      country: json['country'] ?? '',

      tripName: json['trip_name'] ?? '',

      splits: json['splits'] ?? [],
    );
  }
}
