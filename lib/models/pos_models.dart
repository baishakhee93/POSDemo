class ProductModel {
  final String id;
  final String name;
  final String unit;
  final int pricePaise;
  final String icon;
  int stock;

  ProductModel({
    required this.id,
    required this.name,
    required this.unit,
    required this.pricePaise,
    required this.icon,
    this.stock = 100,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] ?? json['productId'] ?? '',
      name: json['name'] ?? 'Product',
      unit: json['unit'] ?? 'pcs',
      pricePaise: json['pricePaise'] ?? ((json['price'] ?? 0.0) * 100).toInt(),
      icon: json['icon'] ?? '🛍️',
      stock: json['stock'] ?? 100,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'pricePaise': pricePaise,
        'icon': icon,
        'stock': stock,
      };
}

class CartItemModel {
  final ProductModel product;
  int quantity;

  CartItemModel({required this.product, this.quantity = 1});

  int get totalPaise => product.pricePaise * quantity;
}

class OrderModel {
  final String orderId;
  final double amount;
  final String paymentStatus;
  final String? paytmTransactionId;
  final String paymentMode;
  final String? payerName;
  final int createdAt;

  OrderModel({
    required this.orderId,
    required this.amount,
    required this.paymentStatus,
    this.paytmTransactionId,
    required this.paymentMode,
    this.payerName,
    required this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      orderId: json['orderId'] ?? '',
      amount: (json['amount'] ?? 0.0).toDouble(),
      paymentStatus: json['paymentStatus'] ?? 'PENDING',
      paytmTransactionId: json['paytmTransactionId'],
      paymentMode: json['paymentMode'] ?? 'CASH',
      payerName: json['payerName'],
      createdAt: json['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}
