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
  static const int initialBiskuitCount = 2;

  static int sellPriceOf(Item item) => item.price * sellPricePercent ~/ 100;
}
