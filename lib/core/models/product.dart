class Product {
  final String id;
  final String name;
  final String description;
  final String sku;
  final String barcode;
  final String category;
  final double price;
  final double cost;
  final int stock;
  final int minStock;
  final int maxStock;
  final String unit;
  final String location;
  final String supplier;
  final String imageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId;
  final DateTime? lastSyncAt;
  final bool needsSync;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.sku,
    required this.barcode,
    required this.category,
    required this.price,
    required this.cost,
    required this.stock,
    required this.minStock,
    required this.maxStock,
    required this.unit,
    required this.location,
    required this.supplier,
    required this.imageUrl,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
    this.lastSyncAt,
    required this.needsSync,
  });

  Product copyWith({
    String? id,
    String? name,
    String? description,
    String? sku,
    String? barcode,
    String? category,
    double? price,
    double? cost,
    int? stock,
    int? minStock,
    int? maxStock,
    String? unit,
    String? location,
    String? supplier,
    String? imageUrl,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    DateTime? lastSyncAt,
    bool? needsSync,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      maxStock: maxStock ?? this.maxStock,
      unit: unit ?? this.unit,
      location: location ?? this.location,
      supplier: supplier ?? this.supplier,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      needsSync: needsSync ?? this.needsSync,
    );
  }
}