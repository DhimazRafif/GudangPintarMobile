import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'barang_form.dart';
import 'foto_barang.dart';
import 'model/barang_model.dart';
import 'services/barang_service.dart';

class BarangPage extends StatefulWidget {
  final String username;
  final String searchQuery;

  const BarangPage({
    super.key,
    required this.username,
    required this.searchQuery,
  });

  @override
  State<BarangPage> createState() => _BarangPageState();
}

class _BarangPageState extends State<BarangPage> {
  static const green = Color(0xFF0E8354);

  final _service = BarangService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _barangStream =
      _service.getBarang();

  String _kategori = 'Semua Kategori';
  String _status = 'Semua Status';

  final _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  void _pesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _bukaForm([BarangModel? barang]) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BarangForm(username: widget.username, barang: barang),
    );

    if (berhasil == true) {
      _pesan(
        barang == null
            ? 'Barang berhasil ditambahkan'
            : 'Barang berhasil diperbarui',
      );
    }
  }

  // Dialog perubahan stok
  Future<void> _dialogStok(BarangModel barang, bool tambah) async {
    int? input;
    final formKey = GlobalKey<FormState>();

    final jumlah = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tambah ? 'Tambah Stok' : 'Kurangi Stok'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(barang.name),
                Text('Stok saat ini: ${barang.quantity}'),

                const SizedBox(height: 16),

                TextFormField(
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Jumlah',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    input = int.tryParse(value);
                  },
                  validator: (value) {
                    final angka = int.tryParse(value ?? '');

                    if (angka == null || angka <= 0) {
                      return 'Jumlah harus lebih dari 0';
                    }

                    if (!tambah && angka > barang.quantity) {
                      return 'Stok tidak mencukupi';
                    }

                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, input);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (jumlah == null || !mounted) return;

    try {
      await _service.ubahStok(
        docId: barang.docId!,
        jumlah: jumlah,
        tambah: tambah,
        username: widget.username,
      );

      _pesan('Stok berhasil diperbarui');
    } catch (e) {
      _pesan(e.toString());
    }
  }

  // Konfirmasi penghapusan barang
  Future<void> _hapusBarang(BarangModel barang) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Barang'),
        content: Text('Apakah Anda yakin ingin menghapus ${barang.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await _service.hapusBarang(
        docId: barang.docId!,
        username: widget.username,
      );

      _pesan('Barang berhasil dihapus');
    } catch (e) {
      _pesan(e.toString());
    }
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'Menipis':
        return Colors.orange.shade800;
      case 'Stok Habis':
        return Colors.red.shade700;
      default:
        return green;
    }
  }

  Widget _dropdown(
    String value,
    List<String> pilihan,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: pilihan.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(
            item,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        );
      }).toList(),
      onChanged: (item) {
        if (item != null) onChanged(item);
      },
    );
  }

  Widget _cardBarang(BarangModel barang) {
    final warna = _warnaStatus(barang.alertState);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 82,
                    height: 82,
                    color: const Color(0xFFF3F6F5),
                    child: FotoBarang(image: barang.image),
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        barang.kategoriNama,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        _rupiah.format(barang.price),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: warna.withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    barang.alertState,
                    style: TextStyle(
                      color: warna,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  'Batas minimum: ${barang.notificationThreshold}',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),

            const Divider(height: 24),

            Row(
              children: [
                IconButton(
                  tooltip: 'Kurangi stok',
                  onPressed: barang.quantity <= 0
                      ? null
                      : () => _dialogStok(barang, false),
                  icon: const Icon(Icons.remove_circle_outline),
                ),

                Flexible(
                  child: Text(
                    '${barang.quantity}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Tambah stok',
                  onPressed: () => _dialogStok(barang, true),
                  icon: const Icon(Icons.add_circle_outline, color: green),
                ),

                const Spacer(),

                IconButton(
                  tooltip: 'Edit barang',
                  onPressed: () => _bukaForm(barang),
                  icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                ),

                IconButton(
                  tooltip: 'Hapus barang',
                  onPressed: () => _hapusBarang(barang),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        backgroundColor: green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Barang',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const Text(
              'Kelola barang, harga, dan stok gudang.',
              style: TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _dropdown(
                    _kategori,
                    ['Semua Kategori', ...BarangService.kategori.values],
                    (value) {
                      setState(() => _kategori = value);
                    },
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: _dropdown(
                    _status,
                    ['Semua Status', 'Aman', 'Menipis', 'Stok Habis'],
                    (value) {
                      setState(() => _status = value);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _barangStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Gagal memuat barang: ${snapshot.error}'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final barangList = snapshot.data!.docs
                      .map((doc) {
                        return BarangModel.fromFirestore(doc.data(), doc.id);
                      })
                      .where((barang) {
                        final namaSesuai = barang.name.toLowerCase().contains(
                          widget.searchQuery.trim().toLowerCase(),
                        );

                        final kategoriSesuai =
                            _kategori == 'Semua Kategori' ||
                            barang.kategoriNama == _kategori;

                        final statusSesuai =
                            _status == 'Semua Status' ||
                            barang.alertState == _status;

                        return namaSesuai && kategoriSesuai && statusSesuai;
                      })
                      .toList();

                  barangList.sort(
                    (a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                  );

                  if (barangList.isEmpty) {
                    return const Center(child: Text('Barang tidak ditemukan.'));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: barangList.length,
                    itemBuilder: (context, index) {
                      return _cardBarang(barangList[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
