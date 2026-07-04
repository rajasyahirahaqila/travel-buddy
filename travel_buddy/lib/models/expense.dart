class Expense {
  int? id;
  String name;
  String category;
  double amount;
  String paidBy;
  String splitMethod;
  int participants;
  double perPerson;
  String country;
  String tripName;

  Expense({
    this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.paidBy,
    this.splitMethod = 'Equal',
    this.participants = 4,
    this.perPerson = 0,
    required this.country,
    required this.tripName,
  });

  // Builds an Expense from one JSON object returned by the API.
  // Mirrors the mapping your teammate already does inline in loadExpenses().
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],
      name: json['title'],
      category: json['category'],
      amount: double.parse(json['amount'].toString()),
      paidBy: json['paid_by'],
      splitMethod: json['split_method'] ?? 'Equal',
      participants: json['participants'] ?? 4,
      perPerson: double.parse((json['per_person'] ?? 0).toString()),
      country: json['country'] ?? 'Indonesia',
      tripName: json['trip_name'] ?? 'Bali Getaway',
    );
  }
}