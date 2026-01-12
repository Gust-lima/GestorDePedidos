import 'package:frontend/models/product.dart';

class OrderItem {
  final int id;
  final int productId;
  final int quantity;
  final Product? product;

  OrderItem({
    required this.id,
    required this.productId,
    required this.quantity,
    this.product,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: (json['id'] as int?) ?? ( ( () { print('Warning: OrderItem id is null, defaulting to -1'); return -1; } )() ),
      productId: (json['product_id'] as int?) ?? ( ( () { print('Warning: OrderItem product_id is null, defaulting to -1'); return -1; } )() ),
      quantity: (json['quantity'] as int?) ?? ( ( () { print('Warning: OrderItem quantity is null, defaulting to 0'); return 0; } )() ),
      product: json['product'] != null
          ? Product.fromJson(json['product'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'quantity': quantity,
      'product': product?.toJson(),
    };
  }
}
