import 'package:aquera/features/cart/providers/cart_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CartProvider', () {
    test('limits distinct product IDs but allows quantity increases', () {
      final cart = CartProvider();

      expect(cart.add('water-1'), isTrue);
      expect(cart.add('water-2'), isTrue);
      expect(cart.add('water-3'), isTrue);
      expect(cart.add('water-1'), isTrue);
      expect(cart.add('water-4'), isFalse);
      expect(cart.quantities, {'water-1': 2, 'water-2': 1, 'water-3': 1});
    });

    test(
      'removes a line when its quantity reaches zero and clears on demand',
      () {
        final cart = CartProvider();
        cart.add('water-1');
        cart.add('water-2');

        cart.setQuantity('water-1', 0);
        expect(cart.quantities, {'water-2': 1});

        cart.clear();
        expect(cart.items, isEmpty);
      },
    );

    test('clears cart when the authenticated user changes', () {
      final cart = CartProvider();
      addTearDown(cart.dispose);

      cart.bindToUser('customer-1');
      cart.add('water-1');
      cart.bindToUser('customer-1');
      expect(cart.quantities, {'water-1': 1});

      cart.bindToUser('customer-2');
      expect(cart.items, isEmpty);

      cart.add('water-2');
      cart.bindToUser(null);
      expect(cart.items, isEmpty);
    });
  });
}
