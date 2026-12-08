import 'package:paws_adventure/domain/models/item.dart';

/// Data barang untuk test, sama dengan katalog ShopService (SVC-01).
const biskuit = Item(id: 'biskuit', name: 'Biskuit', price: 10, type: ItemType.food, hunger: 15);
const ikan = Item(id: 'ikan', name: 'Ikan Bakar', price: 25, type: ItemType.food, hunger: 35);
const obat = Item(id: 'obat', name: 'Obat', price: 40, type: ItemType.medicine);
const vitamin = Item(id: 'vitamin', name: 'Vitamin', price: 35, type: ItemType.supplement);
const bola = Item(id: 'bola', name: 'Bola', price: 30, type: ItemType.toy);
