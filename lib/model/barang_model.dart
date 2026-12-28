class BarangModel {
  final String? docId;
  final int barangid;
  final String name;
  final int quantity;
  final int price;
  final int notificationThreshold;
  final String alertState;
  final int categoryid;
  final int isActive;
  final String? image;
  final String? supplier;

  const BarangModel({
    this.docId,
    required this.barangid,
    required this.name,
    required this.quantity,
    required this.price,
    required this.notificationThreshold,
    required this.alertState,
    required this.categoryid,
    required this.isActive,
    this.image,
    this.supplier,
  });

  factory BarangModel.fromFirestore(Map<String, dynamic> data, String docId) {
    final rawSupplier =
        data['supplier'] ?? data['supplier_name'] ?? data['supplierName'];
    return BarangModel(
      docId: docId,
      barangid: (data['barangid'] ?? 0).toInt(),
      name: data['name'] ?? '',
      quantity: (data['quantity'] ?? 0).toInt(),
      price: (data['price'] ?? 0).toInt(),
      notificationThreshold: (data['notification_threshold'] ?? 0).toInt(),
      alertState: data['alert_state'] ?? 'Aman',
      categoryid: _toInt(data['categoryid'], defaultValue: 1),
      isActive: (data['isActive'] ?? 1).toInt(),
      image: data['image'],
      supplier: rawSupplier?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'barangid': barangid,
      'name': name,
      'quantity': quantity,
      'price': price,
      'notification_threshold': notificationThreshold,
      'alert_state': alertState,
      'categoryid': categoryid,
      'isActive': isActive,
      'image': image,
      if (supplier != null) 'supplier': supplier,
    };
  }

  static String calculateAlertState(int quantity, int notificationThreshold) {
    if (quantity <= 0) return 'Stok Habis';
    if (quantity <= notificationThreshold) return 'Menipis';
    return 'Aman';
  }

  static _toInt(dynamic value, {int defaultValue = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  String get kategoriNama {
    switch (categoryid) {
      case 1:
        return 'Kebutuhan & ATK';
      case 2:
        return 'Makanan & Minuman';
      default:
        return 'Lainnya';
    }
  }
}
