import 'package:frontend/models/client.dart';
import 'package:frontend/models/order_item.dart';

class Order {
  final int id;
  final int clientId;
  final Client? client;
  final String orderType;
  final String paymentMethod;
  final double totalPrice;
  final String status;
  final DateTime createdAt;
  final List<OrderItem>? items;

  Order({
    required this.id,
    required this.clientId,
    this.client,
    required this.orderType,
    required this.paymentMethod,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: (json['id'] as int?) ?? ( ( () { print('Warning: Order id is null, defaulting to -1'); return -1; } )() ), // Valor padrão para id
      clientId: (json['client_id'] as int?) ?? ( ( () { print('Warning: Order client_id is null, defaulting to -1'); return -1; } )() ), // Valor padrão para clientId
      client: json['client'] != null ? Client.fromJson(json['client']) : null,
      orderType: json['order_type'] ?? 'unknown', // Valor padrão para orderType
      paymentMethod: json['payment_method'] ?? 'unknown', // Valor padrão para paymentMethod
      totalPrice: (json['total_price'] ?? 0).toDouble(), // Valor padrão para totalPrice
      status: json['status'] ?? 'unknown', // Valor padrão para status
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(), // Valor padrão para createdAt
      items: json['items'] != null
          ? (json['items'] as List)
              .map((i) => OrderItem.fromJson(i))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'client_id': clientId,
      'client': client?.toJson(),
      'order_type': orderType,
      'payment_method': paymentMethod,
      'total_price': totalPrice,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'items': items?.map((i) => i.toJson()).toList(),
    };
  }
}
