import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'services/barang_service.dart';

class RiwayatPage extends StatefulWidget {
  final String searchQuery;

  const RiwayatPage({super.key, required this.searchQuery});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  static const green = Color(0xFF0E8354);

  final _service = BarangService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _riwayatStream =
      _service.getRiwayat();

  final _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final List<String> _pilihanFilter = [
    'Semua Aktivitas',
    'Tambah Barang',
    'Hapus Barang',
    'Tambah Stok',
    'Kurangi Stok',
    'Ubah Harga',
    'Ubah Kategori',
    'Ubah Nama',
    'Ubah Batas Stok',
    'Ubah Foto',
    'Transaksi Masuk',
    'Transaksi Keluar',
  ];

  String _filter = 'Semua Aktivitas';

  int _halaman = 1;

  static const int _perHalaman = 10;

  @override
  void didUpdateWidget(covariant RiwayatPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.searchQuery != widget.searchQuery) {
      _halaman = 1;
    }
  }

  String _formatWaktu(dynamic waktu) {
    if (waktu is! Timestamp) {
      return 'Menyimpan...';
    }

    return DateFormat('dd/MM/yyyy HH:mm').format(waktu.toDate().toLocal());
  }

  String _formatNilai(String jenis, dynamic nilai) {
    if (jenis == 'Ubah Harga' && nilai is num) {
      return _rupiah.format(nilai);
    }

    return nilai?.toString() ?? '-';
  }

  Color _warna(String jenis) {
    switch (jenis) {
      case 'Tambah Barang':
      case 'Tambah Stok':
      case 'Transaksi Masuk':
        return green;

      case 'Hapus Barang':
      case 'Kurangi Stok':
      case 'Transaksi Keluar':
        return Colors.red.shade700;

      default:
        return Colors.blue.shade700;
    }
  }

  IconData _icon(String jenis) {
    switch (jenis) {
      case 'Tambah Stok':
      case 'Transaksi Masuk':
        return Icons.arrow_downward;

      case 'Kurangi Stok':
      case 'Transaksi Keluar':
        return Icons.arrow_upward;

      case 'Tambah Barang':
        return Icons.inventory_2_outlined;

      case 'Hapus Barang':
        return Icons.delete_outline;

      case 'Ubah Harga':
        return Icons.payments_outlined;

      case 'Ubah Foto':
        return Icons.camera_alt_outlined;

      default:
        return Icons.edit_outlined;
    }
  }

  Widget _itemRiwayat(String jenis, Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['nama']?.toString() ?? '-',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              Expanded(
                child: Text(
                  _formatNilai(jenis, item['sebelum']),
                  style: const TextStyle(color: Colors.black54),
                ),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.arrow_forward,
                  size: 18,
                  color: Colors.black45,
                ),
              ),

              Expanded(
                child: Text(
                  _formatNilai(jenis, item['sesudah']),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: _warna(jenis),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardRiwayat(Map<String, dynamic> data, String id) {
    final jenis = data['jenis']?.toString() ?? '-';

    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);

    final warna = _warna(jenis);

    final supplier = data['supplier']?.toString() ?? '';

    return Card(
      key: ValueKey(id),
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: warna.withAlpha(25),
                  child: Icon(_icon(jenis), color: warna, size: 18),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    jenis,
                    style: TextStyle(color: warna, fontWeight: FontWeight.bold),
                  ),
                ),

                Text(
                  _formatWaktu(data['waktu']),
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),

            const Divider(height: 22),

            if (items.isNotEmpty) _itemRiwayat(jenis, items.first),

            if (items.length > 1)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  'Lihat ${items.length - 1} barang lainnya',
                  style: const TextStyle(fontSize: 13, color: green),
                ),
                children: items.skip(1).map((item) {
                  return _itemRiwayat(jenis, item);
                }).toList(),
              ),

            if (supplier.isNotEmpty)
              Text(
                'Supplier: $supplier',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),

            const SizedBox(height: 10),

            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 16,
                  color: Colors.black45,
                ),

                const SizedBox(width: 5),

                Expanded(
                  child: Text(
                    data['username']?.toString() ?? '-',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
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
    return ColoredBox(
      color: const Color(0xFFF7F9F8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
            ),

            const Text(
              'Riwayat aktivitas dan perubahan barang.',
              style: TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _filter,
              isExpanded: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.filter_alt_outlined),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _pilihanFilter.map((jenis) {
                return DropdownMenuItem(value: jenis, child: Text(jenis));
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _filter = value;
                  _halaman = 1;
                });
              },
            ),

            const SizedBox(height: 14),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _riwayatStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Gagal memuat riwayat: ${snapshot.error}'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final query = widget.searchQuery.trim().toLowerCase();

                  final hasil = snapshot.data!.docs.where((doc) {
                    final data = doc.data();

                    final jenis = data['jenis']?.toString() ?? '';

                    final items = List<Map<String, dynamic>>.from(
                      data['items'] ?? [],
                    );

                    final sesuaiFilter =
                        _filter == 'Semua Aktivitas' || jenis == _filter;

                    final sesuaiSearch =
                        query.isEmpty ||
                        items.any((item) {
                          final nama = item['nama']?.toString() ?? '';

                          return nama.toLowerCase().contains(query) ||
                              (jenis == 'Ubah Nama' &&
                                  item['sebelum']
                                      .toString()
                                      .toLowerCase()
                                      .contains(query));
                        });

                    return sesuaiFilter && sesuaiSearch;
                  }).toList();

                  if (hasil.isEmpty) {
                    return const Center(
                      child: Text('Riwayat tidak ditemukan.'),
                    );
                  }

                  final totalHalaman = (hasil.length / _perHalaman).ceil();

                  final halamanAktif = _halaman.clamp(1, totalHalaman).toInt();

                  final awal = (halamanAktif - 1) * _perHalaman;

                  final dataHalaman = hasil
                      .skip(awal)
                      .take(_perHalaman)
                      .toList();

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          key: ValueKey('$halamanAktif-$_filter-$query'),
                          itemCount: dataHalaman.length,
                          itemBuilder: (context, index) {
                            final doc = dataHalaman[index];

                            return _cardRiwayat(doc.data(), doc.id);
                          },
                        ),
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: halamanAktif > 1
                                ? () {
                                    setState(() {
                                      _halaman = halamanAktif - 1;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),

                          Text('Halaman $halamanAktif dari $totalHalaman'),

                          IconButton(
                            onPressed: halamanAktif < totalHalaman
                                ? () {
                                    setState(() {
                                      _halaman = halamanAktif + 1;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ],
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
