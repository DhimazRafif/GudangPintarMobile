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

  Future<void> addSupplier(Map<String, dynamic> data) => suppliersRef.add(data);

  Future<void> updateSupplier(String docId, Map<String, dynamic> data) =>
      suppliersRef.doc(docId).update(data);

  Future<void> deleteSupplier(String docId) => suppliersRef.doc(docId).delete();

  Future<void> processStockTransaction({
    required Map<String, int> itemQuantities,
    required bool isStockIn,
    required String username,
    String? supplier,
  }) async {
    if (itemQuantities.isEmpty) {
      throw Exception('Pilih minimal satu barang.');
    }

    if (username.trim().isEmpty) {
      throw Exception('Username tidak tersedia.');
    }

    final db = FirebaseFirestore.instance;
    final riwayatRef = db.collection('riwayat').doc();

    await db.runTransaction((transaction) async {
      final snapshots = <String, DocumentSnapshot>{};

      final List<Map<String, dynamic>> riwayatItems = [];

      // Mengambil seluruh data barang
      for (final docId in itemQuantities.keys) {
        final docRef = barangRef.doc(docId);

        final snap = await transaction.get(docRef);

        if (!snap.exists) {
          throw Exception('Data barang tidak ditemukan.');
        }

        snapshots[docId] = snap;
      }

      // Memproses perubahan stok
      for (final entry in itemQuantities.entries) {
        final docId = entry.key;
        final delta = entry.value;

        if (delta <= 0) {
          throw Exception('Jumlah transaksi harus lebih dari 0.');
        }

        final snap = snapshots[docId]!;

        final data = snap.data() as Map<String, dynamic>;

        if (data['isActive'] != 1) {
          throw Exception('Barang sudah tidak aktif.');
        }

        final currentQty = data['quantity'] is num
            ? (data['quantity'] as num).toInt()
            : int.tryParse(data['quantity'].toString()) ?? 0;

        final threshold = data['notification_threshold'] is num
            ? (data['notification_threshold'] as num).toInt()
            : int.tryParse(
          data['notification_threshold'].toString(),
        ) ??
            0;

        final name = (data['name'] ?? 'Barang').toString();

        final newQty = isStockIn
            ? currentQty + delta
            : currentQty - delta;

        if (newQty < 0) {
          throw Exception(
            'Stok "$name" tidak mencukupi '
                '(sisa $currentQty, diminta keluar $delta).',
          );
        }

        final newAlertState = BarangModel.calculateAlertState(
          newQty,
          threshold,
        );

        // Memperbarui stok dan status barang
        transaction.update(barangRef.doc(docId), {
          'quantity': newQty,
          'alert_state': newAlertState,
        });

        // Menambahkan detail barang ke riwayat
        riwayatItems.add({
          'docId': docId,
          'nama': name,
          'sebelum': currentQty,
          'sesudah': newQty,
          'jumlah': delta,
        });
      }

      // Menyimpan satu riwayat untuk satu transaksi
      transaction.set(riwayatRef, {
        'jenis': isStockIn
            ? 'Transaksi Masuk'
            : 'Transaksi Keluar',
        'username': username.trim(),
        'waktu': FieldValue.serverTimestamp(),
        'items': riwayatItems,
        if (isStockIn &&
            supplier != null &&
            supplier.trim().isNotEmpty)
          'supplier': supplier.trim(),
      });
    });
  }
}
