import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/barang_model.dart';

class BarangService {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  static const kategori = {
    1: 'Kebutuhan & ATK',
    2: 'Makanan & Minuman',
    3: 'Lainnya',
  };

  // Mengambil barang yang masih aktif
  Stream<QuerySnapshot<Map<String, dynamic>>> getBarang() {
    return db.collection('barang').where('isActive', isEqualTo: 1).snapshots();
  }

  // Mengambil riwayat dari aktivitas terbaru
  Stream<QuerySnapshot<Map<String, dynamic>>> getRiwayat() {
    return db
        .collection('riwayat')
        .orderBy('waktu', descending: true)
        .snapshots();
  }

  // Mencatat perubahan barang
  void _simpanRiwayat(
    Transaction transaction, {
    required String jenis,
    required String username,
    required String docId,
    required String nama,
    required dynamic sebelum,
    required dynamic sesudah,
  }) {
    final ref = db.collection('riwayat').doc();

    transaction.set(ref, {
      'jenis': jenis,
      'username': username,
      'waktu': FieldValue.serverTimestamp(),
      'items': [
        {'docId': docId, 'nama': nama, 'sebelum': sebelum, 'sesudah': sesudah},
      ],
    });
  }

  // Menambahkan barang baru
  Future<void> tambahBarang({
    required String nama,
    required int harga,
    required int stok,
    required int batas,
    required int kategoriId,
    required String username,
    String? image,
  }) async {
    if (nama.trim().isEmpty ||
        harga < 0 ||
        stok < 0 ||
        batas < 0 ||
        !kategori.containsKey(kategoriId)) {
      throw Exception('Data barang tidak valid.');
    }

    final barangRef = db.collection('barang').doc();
    final counterRef = db.collection('counters').doc('barang');

    await db.runTransaction((transaction) async {
      final counter = await transaction.get(counterRef);

      final lastId = counter.data()?['lastId'];

      if (lastId is! int) {
        throw Exception('Counter barang belum tersedia atau tidak valid.');
      }

      final idBaru = lastId + 1;

      final status = BarangModel.calculateAlertState(stok, batas);

      transaction.update(counterRef, {'lastId': idBaru});

      transaction.set(barangRef, {
        'barangid': idBaru,
        'name': nama.trim(),
        'price': harga,
        'quantity': stok,
        'notification_threshold': batas,
        'alert_state': status,
        'categoryid': kategoriId,
        'isActive': 1,
        'image': image,
      });

      _simpanRiwayat(
        transaction,
        jenis: 'Tambah Barang',
        username: username,
        docId: barangRef.id,
        nama: nama.trim(),
        sebelum: '-',
        sesudah: stok,
      );
    });
  }

  // Mengubah informasi barang
  Future<void> editBarang({
    required String docId,
    required String nama,
    required int harga,
    required int batas,
    required int kategoriId,
    required String username,
    required bool fotoDiubah,
    String? image,
  }) async {
    if (nama.trim().isEmpty ||
        harga < 0 ||
        batas < 0 ||
        !kategori.containsKey(kategoriId)) {
      throw Exception('Data barang tidak valid.');
    }

    final ref = db.collection('barang').doc(docId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists || snapshot.data()?['isActive'] != 1) {
        throw Exception('Barang tidak ditemukan.');
      }

      final lama = BarangModel.fromFirestore(snapshot.data()!, snapshot.id);

      final status = BarangModel.calculateAlertState(lama.quantity, batas);

      final perubahan = <String, dynamic>{
        'name': nama.trim(),
        'price': harga,
        'notification_threshold': batas,
        'categoryid': kategoriId,
        'alert_state': status,
      };

      if (fotoDiubah) {
        perubahan['image'] = image;
      }

      transaction.update(ref, perubahan);

      void catat(String jenis, dynamic sebelum, dynamic sesudah) {
        _simpanRiwayat(
          transaction,
          jenis: jenis,
          username: username,
          docId: docId,
          nama: nama.trim(),
          sebelum: sebelum,
          sesudah: sesudah,
        );
      }

      if (lama.name != nama.trim()) {
        catat('Ubah Nama', lama.name, nama.trim());
      }

      if (lama.price != harga) {
        catat('Ubah Harga', lama.price, harga);
      }

      if (lama.categoryid != kategoriId) {
        catat('Ubah Kategori', lama.kategoriNama, kategori[kategoriId]);
      }

      if (lama.notificationThreshold != batas) {
        catat('Ubah Batas Stok', lama.notificationThreshold, batas);
      }

      if (fotoDiubah && lama.image != image) {
        catat(
          'Ubah Foto',
          lama.image == null ? 'Tanpa foto' : 'Foto lama',
          image == null ? 'Tanpa foto' : 'Foto baru',
        );
      }
    });
  }

  // Menambah atau mengurangi stok manual
  Future<void> ubahStok({
    required String docId,
    required int jumlah,
    required bool tambah,
    required String username,
  }) async {
    if (jumlah <= 0) {
      throw Exception('Jumlah harus lebih dari 0.');
    }

    final ref = db.collection('barang').doc(docId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists || snapshot.data()?['isActive'] != 1) {
        throw Exception('Barang tidak ditemukan.');
      }

      final barang = BarangModel.fromFirestore(snapshot.data()!, snapshot.id);

      final stokLama = barang.quantity;

      final stokBaru = tambah ? stokLama + jumlah : stokLama - jumlah;

      if (stokBaru < 0) {
        throw Exception('Stok tidak mencukupi.');
      }

      final status = BarangModel.calculateAlertState(
        stokBaru,
        barang.notificationThreshold,
      );

      transaction.update(ref, {'quantity': stokBaru, 'alert_state': status});

      _simpanRiwayat(
        transaction,
        jenis: tambah ? 'Tambah Stok' : 'Kurangi Stok',
        username: username,
        docId: docId,
        nama: barang.name,
        sebelum: stokLama,
        sesudah: stokBaru,
      );
    });
  }

  // Menonaktifkan barang
  Future<void> hapusBarang({
    required String docId,
    required String username,
  }) async {
    final ref = db.collection('barang').doc(docId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists || snapshot.data()?['isActive'] != 1) {
        throw Exception('Barang sudah tidak aktif.');
      }

      final barang = BarangModel.fromFirestore(snapshot.data()!, snapshot.id);

      transaction.update(ref, {'isActive': 0});

      _simpanRiwayat(
        transaction,
        jenis: 'Hapus Barang',
        username: username,
        docId: docId,
        nama: barang.name,
        sebelum: 'Aktif',
        sesudah: 'Dihapus',
      );
    });
  }
}
