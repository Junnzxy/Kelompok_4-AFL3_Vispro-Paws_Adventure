import 'item.dart';

/// Satu baris inventori: jenis barang + jumlahnya. Immutable (NFR-ARS-11).
class InventoryEntry {
  const InventoryEntry({required this.item, required this.quantity});

  final Item item;
  final int quantity;

  InventoryEntry copyWith({Item? item, int? quantity}) {
    return InventoryEntry(
      item: item ?? this.item,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() => {
        'item': item.toJson(),
        'quantity': quantity,
      };

  factory InventoryEntry.fromJson(Map<String, dynamic> json) => InventoryEntry(
        item: Item.fromJson(json['item'] as Map<String, dynamic>),
        quantity: json['quantity'] as int,
      );
}
