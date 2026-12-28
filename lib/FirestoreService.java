import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/barang_model.dart';

class FirestoreService {
  final CollectionReference usersRef = FirebaseFirestore.instance.collection(
    'users',
  );

  final CollectionReference barangRef = FirebaseFirestore.instance.collection(
    'barang',
  );

  final CollectionReference suppliersRef = FirebaseFirestore.instance
      .collection('suppliers');

  final CollectionReference riwayatRef = FirebaseFirestore.instance.collection(
    'riwayat',
  );

  Future<dynamic> loginUser(String username, String password) async {
    final query = await usersRef
        .where('username', isEqualTo: username)
        .where('password', isEqualTo: password)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    final data = doc.data() as Map<String, dynamic>;
    data['docId'] = doc.id;
    return data;
  }

  Stream<QuerySnapshot> getBarangStream() {
    return barangRef.where('isActive', isEqualTo: 1).snapshots();
  }

  Stream<QuerySnapshot> getUsersStream() => usersRef.snapshots();

  Future<void> addUser(Map<String, dynamic> data) => usersRef.add(data);

  Future<void> updateUser(String docId, Map<String, dynamic> data) =>
      usersRef.doc(docId).update(data);

  Future<void> deleteUser(String docId) => usersRef.doc(docId).delete();

  Stream<QuerySnapshot> getSuppliersStream() => suppliersRef.snapshots();

  Future<void> addSupplier(Map<String, dynamic> data) =>
      suppliersRef.add(data);

  Future<void> updateSupplier(String docId, Map<String, dynamic> data) =>
      suppliersRef.doc(docId).update(data);

  Future<void> deleteSupplier(String docId) =>
      suppliersRef.doc(docId).delete();

  // Mengubah nilai dari Firestore menjadi integer
  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  // Memproses transaksi sekaligus mencatat riwayat
  Future<void> processStockTransaction({
    required Map<String, int> itemQuantities,
    required bool isStockIn,
    required String username,
    String? supplier,
  }) async {
    if (itemQuantities.isEmpty) return;

    if (username.trim().isEmpty) {
      throw Exception('Username tidak ditemukan.');
    }

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshots = <String, DocumentSnapshot>{};

      final List<Map<String, dynamic>> items = [];

      // Membaca seluruh data barang sebelum melakukan perubahan
      for (final docId in itemQuantities.keys) {
        final docRef = barangRef.doc(docId);
        final snap = await transaction.get(docRef);

        if (!snap.exists) {
          throw Exception('Data barang tidak ditemukan.');
        }

        snapshots[docId] = snap;
      }

      // Memproses perubahan stok setiap barang
      for (final entry in itemQuantities.entries) {
        final docId = entry.key;
        final delta = entry.value;

        if (delta <= 0) {
          throw Exception('Jumlah barang harus lebih dari 0.');
        }

        final snap = snapshots[docId]!;
        final data = snap.data() as Map<String, dynamic>;

        final currentQty = _toInt(data['quantity']);
        final threshold = _toInt(data['notification_threshold']);
        final name = (data['name'] ?? 'Barang').toString();
        final barangId = _toInt(data['barangid']);
        final price = _toInt(data['price']);
        final isActive = _toInt(data['isActive'] ?? 1);

        // Memastikan barang belum dihapus
        if (isActive != 1) {
          throw Exception('Barang "$name" sudah tidak aktif.');
        }

        // Menghitung stok setelah transaksi
        final newQty = isStockIn
            ? currentQty + delta
            : currentQty - delta;

        // Validasi stok keluar
        if (newQty < 0) {
          throw Exception(
            'Stok "$name" tidak mencukupi '
            '(sisa $currentQty, diminta keluar $delta).',
          );
        }

        // Menghitung status stok menggunakan BarangModel
        final newAlertState = BarangModel.calculateAlertState(
          newQty,
          threshold,
        );

        // Memperbarui stok barang
        transaction.update(barangRef.doc(docId), {
          'quantity': newQty,
          'alert_state': newAlertState,
        });

        // Menambahkan detail barang ke dalam riwayat transaksi
        items.add({
          'docId': docId,
          'barangid': barangId,
          'name': name,
          'quantity': delta,
          'price': price,
          'before': currentQty,
          'after': newQty,
        });
      }

      // Menyimpan satu riwayat untuk satu transaksi
      if (items.isNotEmpty) {
        final riwayatDoc = riwayatRef.doc();

        transaction.set(riwayatDoc, {
          'type': isStockIn
              ? 'transaksi_masuk'
              : 'transaksi_keluar',
          'title': isStockIn
              ? 'Transaksi Masuk'
              : 'Transaksi Keluar',
          'username': username.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'items': items,
          if (supplier != null && supplier.trim().isNotEmpty)
            'supplier': supplier.trim(),
        });
      }
    });
  }
}