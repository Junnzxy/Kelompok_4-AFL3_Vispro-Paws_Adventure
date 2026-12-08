/// Jenis barang, sesuai field 'type' dari ShopService.
enum ItemType { food, medicine, supplement, toy }

/// Satu jenis barang di toko/inventori. Immutable (NFR-ARS-11).
class Item {
  const Item({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    this.hunger,
  });

  final String id;
  final String name;
  final int price;
  final ItemType type;

  /// Pengurangan Lapar, hanya untuk makanan (null jika bukan makanan).
  final int? hunger;

  Item copyWith({
    String? id,
    String? name,
    int? price,
    ItemType? type,
    int? hunger,
  }) {
    return Item(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      type: type ?? this.type,
      hunger: hunger ?? this.hunger,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'type': type.name,
        if (hunger != null) 'hunger': hunger,
      };

  factory Item.fromJson(Map<String, dynamic> json) => Item(
        id: json['id'] as String,
        name: json['name'] as String,
        price: json['price'] as int,
        type: ItemType.values.byName(json['type'] as String),
        hunger: json['hunger'] as int?,
      );

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.id == id &&
      other.name == name &&
      other.price == price &&
      other.type == type &&
      other.hunger == hunger;

  @override
  int get hashCode => Object.hash(id, name, price, type, hunger);
}
