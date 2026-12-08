/// Model hadiah ekspedisi yang menunggu untuk diklaim (FR-EKS-04, FR-EKS-05).
class PendingReward {
  const PendingReward({
    required this.id,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.completedHour,
  });

  final String id;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int completedHour;

  PendingReward copyWith({
    String? id,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? completedHour,
  }) {
    return PendingReward(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      completedHour: completedHour ?? this.completedHour,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'petId': petId,
        'petName': petName,
        'destinationId': destinationId,
        'destinationName': destinationName,
        'completedHour': completedHour,
      };

  factory PendingReward.fromJson(Map<String, dynamic> json) => PendingReward(
        id: json['id'] as String,
        petId: json['petId'] as String,
        petName: json['petName'] as String,
        destinationId: json['destinationId'] as String,
        destinationName: json['destinationName'] as String,
        completedHour: json['completedHour'] as int,
      );
}

/// Hasil klaim hadiah dari server ekspedisi (SVC-02).
class ExpeditionReward {
  const ExpeditionReward({
    required this.coins,
    this.itemId,
  });

  final int coins;
  final String? itemId;
}
