/// Model ekspedisi yang sedang berjalan (FR-EKS-02, FR-EKS-03).
class Expedition {
  const Expedition({
    required this.id,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.startHour,
    required this.endHour,
  });

  final String id;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int startHour;
  final int endHour;

  int remainingHours(int currentHour) {
    final diff = endHour - currentHour;
    return diff < 0 ? 0 : diff;
  }

  Expedition copyWith({
    String? id,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? startHour,
    int? endHour,
  }) {
    return Expedition(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'petId': petId,
        'petName': petName,
        'destinationId': destinationId,
        'destinationName': destinationName,
        'startHour': startHour,
        'endHour': endHour,
      };

  factory Expedition.fromJson(Map<String, dynamic> json) => Expedition(
        id: json['id'] as String,
        petId: json['petId'] as String,
        petName: json['petName'] as String,
        destinationId: json['destinationId'] as String,
        destinationName: json['destinationName'] as String,
        startHour: json['startHour'] as int,
        endHour: json['endHour'] as int,
      );
}
