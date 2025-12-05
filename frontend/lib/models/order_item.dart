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
      id: json['id'],
      productId: json['product_id'],
      quantity: json['quantity'],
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
