import 'package:flutter/foundation.dart';

import '../models/transaction.dart';
import '../result.dart';

abstract class WalletRepository extends ChangeNotifier {
  List<Transaction> get transactions;
  int get balance;
  Result<Transaction> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });
}
