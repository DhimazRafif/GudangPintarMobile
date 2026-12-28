class SupplierModel {
  final String docId;
  final String kode;
  final String nama;

  const SupplierModel({
    required this.docId,
    required this.kode,
    required this.nama,
  });

  factory SupplierModel.fromFirestore(Map<String, dynamic> data, String docId) {
    return SupplierModel(
      docId: docId,
      kode: (data['kode'] ?? '').toString(),
      nama: (data['nama'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'kode': kode, 'nama': nama};
  }

  static String generateNextCode(List<SupplierModel> suppliers) {
    final pattern = RegExp(r'^PEM-(\d+)$', caseSensitive: false);
    int maxNum = 0;

    for (final supplier in suppliers) {
      final match = pattern.firstMatch(supplier.kode.trim());
      if (match != null) {
        final number = int.tryParse(match.group(1)!) ?? 0;
        if (number > maxNum) {
          maxNum = number;
        }
      }
    }

    final nextNum = maxNum + 1;
    return 'PEM-${nextNum.toString().padLeft(3, '0')}';
  }
}
