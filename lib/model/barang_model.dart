class BarangModel {
  final int barangid;
  final String name;
  final int quantity;
  final int price;
  final int notificationThreshold;
  final String alertState;
  final int categoryid;
  final int isActive;
  final String? image;

  const BarangModel({
    required this.barangid,
    required this.name,
    required this.quantity,
    required this.price,
    required this.notificationThreshold,
    required this.alertState,
    required this.categoryid,
    required this.isActive,
    this.image,
  });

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
