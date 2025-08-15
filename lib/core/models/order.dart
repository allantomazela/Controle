class Order {
  final String id;
  final String customerId;
  final String customerName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String status;
  final String? paymentStatus;
  final String? paymentMethod;
  final double total;
  final String? notes;
  final String? trackingNumber;

  Order({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.createdAt,
    this.updatedAt,
    required this.status,
    this.paymentStatus,
    this.paymentMethod,
    required this.total,
    this.notes,
    this.trackingNumber,
  });

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] ?? '',
      customerId: map['customer_id'] ?? '',
      customerName: map['customer_name'] ?? '',
      createdAt: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at']) : null,
      status: map['status'] ?? '',
      paymentStatus: map['payment_status'],
      paymentMethod: map['payment_method'],
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'],
      trackingNumber: map['tracking_number'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'customer_name': customerName,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'status': status,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'total': total,
      'notes': notes,
      'tracking_number': trackingNumber,
    };
  }

  Order copyWith({
    String? id,
    String? customerId,
    String? customerName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? status,
    String? paymentStatus,
    String? paymentMethod,
    double? total,
    String? notes,
    String? trackingNumber,
  }) {
    return Order(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      total: total ?? this.total,
      notes: notes ?? this.notes,
      trackingNumber: trackingNumber ?? this.trackingNumber,
    );
  }
}