import 'package:flutter_test/flutter_test.dart';
import 'package:gudang_pintar/model/barang_model.dart';
import 'package:gudang_pintar/model/supplier_model.dart';

void main() {
  group('SupplierModel.generateNextCode', () {
    test('returns PEM-001 when list is empty', () {
      expect(SupplierModel.generateNextCode([]), 'PEM-001');
    });

    test('increments highest PEM code', () {
      const suppliers = [
        SupplierModel(docId: '1', kode: 'PEM-001', nama: 'PT Sumber Segar'),
        SupplierModel(docId: '2', kode: 'PEM-005', nama: 'CV Alat Tulis Jaya'),
        SupplierModel(docId: '3', kode: 'PEM-003', nama: 'PT Sumber Pangan'),
      ];
      expect(SupplierModel.generateNextCode(suppliers), 'PEM-006');
    });

    test('handles malformed codes gracefully', () {
      const suppliers = [
        SupplierModel(docId: '1', kode: 'CUSTOM', nama: 'Lainnya'),
        SupplierModel(docId: '2', kode: 'pem-012', nama: 'PT Maju'),
      ];
      expect(SupplierModel.generateNextCode(suppliers), 'PEM-013');
    });
  });

  group('BarangModel.calculateAlertState', () {
    test('returns Stok Habis when quantity is 0 or less', () {
      expect(BarangModel.calculateAlertState(0, 5), 'Stok Habis');
      expect(BarangModel.calculateAlertState(-1, 5), 'Stok Habis');
    });

    test('returns Menipis when quantity is at or below threshold', () {
      expect(BarangModel.calculateAlertState(5, 5), 'Menipis');
      expect(BarangModel.calculateAlertState(1, 5), 'Menipis');
    });

    test('returns Aman when quantity is above threshold', () {
      expect(BarangModel.calculateAlertState(6, 5), 'Aman');
      expect(BarangModel.calculateAlertState(100, 10), 'Aman');
    });
  });

  group('BarangModel.fromFirestore', () {
    test('parses supplier as null when absent in Firestore document', () {
      final barang = BarangModel.fromFirestore({
        'barangid': 1,
        'name': 'Air Mineral',
        'quantity': 10,
        'price': 3000,
        'notification_threshold': 5,
        'alert_state': 'Aman',
        'categoryid': 2,
        'isActive': 1,
      }, 'doc1');

      expect(barang.docId, 'doc1');
      expect(barang.supplier, isNull);
      expect(barang.kategoriNama, 'Makanan & Minuman');
    });

    test('parses optional supplier field when present', () {
      final barang = BarangModel.fromFirestore({
        'barangid': 2,
        'name': 'Buku Tulis',
        'quantity': 15,
        'price': 5000,
        'notification_threshold': 5,
        'alert_state': 'Aman',
        'categoryid': 1,
        'isActive': 1,
        'supplier': 'CV Alat Tulis Jaya',
      }, 'doc2');

      expect(barang.supplier, 'CV Alat Tulis Jaya');
      expect(barang.kategoriNama, 'Kebutuhan & ATK');
    });
  });
}
