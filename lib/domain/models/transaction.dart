/// Satu catatan perubahan koin: jam, jumlah (+/−), deskripsi (FR-TKO-05).
/// Immutable (NFR-ARS-11).
class Transaction {
  const Transaction({
    required this.hour,
    required this.amount,
    required this.description,
  });

  final int hour;
  final int amount;
  final String description;

  Transaction copyWith({int? hour, int? amount, String? description}) {
    return Transaction(
      hour: hour ?? this.hour,
      amount: amount ?? this.amount,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
        'hour': hour,
        'amount': amount,
        'description': description,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        hour: json['hour'] as int,
        amount: json['amount'] as int,
        description: json['description'] as String,
      );
}
