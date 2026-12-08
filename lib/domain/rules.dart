import 'models/item.dart';

abstract final class Rules {
  static const int startingCoins = 100;
  static const int walletRecentLimit = 20;
  static const int inventoryCapacity = 10;
  static const int minBuyQuantity = 1;
  static const int maxBuyQuantity = 5;
  static const int maxToyOwned = 1;
  static const int sellPricePercent = 50;

  static const Item initialBiskuit = Item(
    id: 'biskuit',
    name: 'Biskuit',
    price: 10,
    type: ItemType.food,
    hunger: 15,
  );
  static const Item ikanItem = Item(
    id: 'ikan',
    name: 'Ikan Bakar',
    price: 25,
    type: ItemType.food,
    hunger: 35,
  );
  static const Item obatItem = Item(
    id: 'obat',
    name: 'Obat',
    price: 40,
    type: ItemType.medicine,
  );
  static const Item vitaminItem = Item(
    id: 'vitamin',
    name: 'Vitamin',
    price: 35,
    type: ItemType.supplement,
  );
  static const Item bolaItem = Item(
    id: 'bola',
    name: 'Bola',
    price: 30,
    type: ItemType.toy,
  );
  static const List<Item> knownItems = [
    initialBiskuit,
    ikanItem,
    obatItem,
    vitaminItem,
    bolaItem,
  ];
  static const int initialBiskuitCount = 2;

  static Item? findItemById(String id) {
    for (final item in knownItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  static int sellPriceOf(Item item) => item.price * sellPricePercent ~/ 100;
}
