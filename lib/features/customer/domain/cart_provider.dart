import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartItem {
  final String itemId;
  final String shopId;
  final String name;
  final double price;
  int quantity;

  CartItem({
    required this.itemId,
    required this.shopId,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  Map<String, dynamic> toMap() => {
    'id': itemId,
    'name': name,
    'price': price,
    'quantity': quantity,
  };
}

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => [];

  String? get shopId => state.isEmpty ? null : state.first.shopId;

  double get subtotal =>
      state.fold(0, (sum, i) => sum + i.price * i.quantity);

  void addItem(CartItem item) {
    // If adding from a different shop, cart must be cleared first (UI handles prompt)
    final existing = state.indexWhere((e) => e.itemId == item.itemId);
    if (existing >= 0) {
      state = [
        for (final e in state)
          if (e.itemId == item.itemId)
            CartItem(
              itemId: e.itemId,
              shopId: e.shopId,
              name: e.name,
              price: e.price,
              quantity: e.quantity + 1,
            )
          else
            e,
      ];
    } else {
      state = [...state, item];
    }
  }

  void removeItem(String itemId) {
    state = state.where((e) => e.itemId != itemId).toList();
  }

  void updateQuantity(String itemId, int qty) {
    if (qty <= 0) {
      removeItem(itemId);
      return;
    }
    state = [
      for (final e in state)
        if (e.itemId == itemId)
          CartItem(
            itemId: e.itemId,
            shopId: e.shopId,
            name: e.name,
            price: e.price,
            quantity: qty,
          )
        else
          e,
    ];
  }

  void clear() => state = [];
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);
