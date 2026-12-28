import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'model/barang_model.dart';
import 'services/firestore_service.dart';
import 'login_page.dart';
import 'kelola_akun_page.dart';
import 'supplier_page.dart';
import 'transaksi_page.dart';

import 'barang_page.dart';
import 'riwayat_page.dart';
import 'foto_barang.dart';

class DashboardPage extends StatefulWidget {
  final String username;
  final String role;

  const DashboardPage({super.key, required this.username, required this.role});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const Color _primaryGreen = Color(0xFF0E8354);

  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  int _selectedNavIndex = 0;
  String _searchQuery = '';
  String _selectedKategori = 'Semua Kategori';
  String _selectedStatus = 'Semua Status';

  bool get _isAdmin => widget.role == 'Admin';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRupiah(int price) {
    final str = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp$buffer';
  }

  List<BarangModel> _filterBarang(List<BarangModel> activeBarang) {
    return activeBarang.where((item) {
      final matchSearch = item.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      final matchKategori =
          _selectedKategori == 'Semua Kategori' ||
          item.kategoriNama == _selectedKategori;
      final matchStatus =
          _selectedStatus == 'Semua Status' ||
          item.alertState == _selectedStatus;
      return matchSearch && matchKategori && matchStatus;
    }).toList();
  }

  String get _searchHint {
    switch (_selectedNavIndex) {
      case 1:
        return 'cari pemasok...';
      case 2:
        return 'cari barang atau kategori...';
      case 3:
        return 'cari barang...';
      case 4:
        return 'cari riwayat barang...';
      case 5:
        return 'cari akun...';
      default:
        return 'cari barang...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_filled, color: _primaryGreen),
        label: 'Dashboard',
      ),
      const NavigationDestination(
        icon: Icon(Icons.local_shipping_outlined),
        selectedIcon: Icon(Icons.local_shipping, color: _primaryGreen),
        label: 'Supplier',
      ),
      const NavigationDestination(
        icon: Icon(Icons.swap_horiz_outlined),
        selectedIcon: Icon(Icons.swap_horiz, color: _primaryGreen),
        label: 'Transaksi',
      ),
      const NavigationDestination(
        icon: Icon(Icons.inventory_2_outlined),
        selectedIcon: Icon(
          Icons.inventory_2,
          color: _primaryGreen,
        ),
        label: 'Barang',
      ),
      const NavigationDestination(
        icon: Icon(Icons.history_outlined),
        selectedIcon: Icon(
          Icons.history,
          color: _primaryGreen,
        ),
        label: 'Riwayat',
      ),
      if (_isAdmin)
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person, color: _primaryGreen),
          label: 'Akun',
        ),
    ];

    final safeIndex = _selectedNavIndex >= destinations.length
        ? 0
        : _selectedNavIndex;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Gudang Pintar',
          style: TextStyle(
            color: _primaryGreen,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, color: _primaryGreen),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: _searchHint,
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                filled: true,
                fillColor: const Color(0xFFF3F6F5),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: _primaryGreen,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(safeIndex),
      bottomNavigationBar: NavigationBar(
        labelBehavior:
          NavigationDestinationLabelBehavior.onlyShowSelected,
        selectedIndex: safeIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedNavIndex = index;
            _searchController.clear();
            _searchQuery = '';
          });
        },
        backgroundColor: Colors.white,
        indicatorColor: _primaryGreen.withOpacity(0.15),
        destinations: destinations,
      ),
    );
  }

  Widget _buildBody(int safeIndex) {
    switch (safeIndex) {
      case 0:
        return StreamBuilder<QuerySnapshot>(
          stream: _firestoreService.getBarangStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: _primaryGreen),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Gagal memuat data barang: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];
            final activeBarang = docs.map((doc) {
              return BarangModel.fromFirestore(
                doc.data() as Map<String, dynamic>,
                doc.id,
              );
            }).toList();

            final makananCount = activeBarang
                .where((b) => b.categoryid == 2)
                .length;
            final atkCount = activeBarang
                .where((b) => b.categoryid == 1)
                .length;
            final stokHabisList = activeBarang
                .where((b) => b.quantity <= b.notificationThreshold)
                .toList();
            final filtered = _filterBarang(activeBarang);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daftar Barang',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pantau jumlah dan status stok barang di gudang.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  _buildSummaryCard(
                    icon: Icons.coffee,
                    count: makananCount,
                    label: 'Makanan & Minuman',
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryCard(
                    icon: Icons.attach_file,
                    count: atkCount,
                    label: 'Kebutuhan & ATK',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Peringatan Stok',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (stokHabisList.isEmpty)
                          Text(
                            'Semua stok barang aman.',
                            style: TextStyle(color: Colors.grey.shade600),
                          )
                        else
                          ...stokHabisList.map(
                            (item) => Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.alertState,
                                            style: TextStyle(
                                              color:
                                                  item.alertState ==
                                                      'Stok Habis'
                                                  ? Colors.red
                                                  : Colors.orange,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'Sisa : ${item.quantity}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                if (item != stokHabisList.last)
                                  Divider(
                                    height: 20,
                                    color: Colors.grey.shade200,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kategori Barang',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _selectedKategori,
                          decoration: _dropdownDecoration(),
                          items: const [
                            DropdownMenuItem(
                              value: 'Semua Kategori',
                              child: Text('Semua Kategori'),
                            ),
                            DropdownMenuItem(
                              value: 'Makanan & Minuman',
                              child: Text('Makanan & Minuman'),
                            ),
                            DropdownMenuItem(
                              value: 'Kebutuhan & ATK',
                              child: Text('Kebutuhan & ATK'),
                            ),
                            DropdownMenuItem(
                              value: 'Lainnya',
                              child: Text('Lainnya'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedKategori = val);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Status Stok',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _selectedStatus,
                          decoration: _dropdownDecoration(),
                          items: const [
                            DropdownMenuItem(
                              value: 'Semua Status',
                              child: Text('Semua Status'),
                            ),
                            DropdownMenuItem(
                              value: 'Aman',
                              child: Text('Aman'),
                            ),
                            DropdownMenuItem(
                              value: 'Menipis',
                              child: Text('Menipis'),
                            ),
                            DropdownMenuItem(
                              value: 'Stok Habis',
                              child: Text('Stok Habis'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedStatus = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: Text(
                        'Barang tidak ditemukan.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.68,
                          ),
                      itemBuilder: (context, index) {
                        return _buildBarangCard(filtered[index]);
                      },
                    ),
                ],
              ),
            );
          },
        );
      case 1:
        return SupplierPage(
          isAdmin: _isAdmin,
          searchQuery: _searchQuery,
        );

      case 2:
        return TransaksiPage(
          searchQuery: _searchQuery,
          username: widget.username,
        );

      case 3:
        return BarangPage(
          username: widget.username,
          searchQuery: _searchQuery,
        );

      case 4:
        return RiwayatPage(
          searchQuery: _searchQuery,
        );

      case 5:
      default:
        if (!_isAdmin) {
          return _buildPlaceholderPage(
            icon: Icons.lock_outline,
            title: 'Akses Ditolak',
            subtitle: 'Halaman akun hanya dapat diakses oleh Admin.',
          );
        }
        return KelolaAkunPage(
          currentUsername: widget.username,
          searchQuery: _searchQuery,
        );
    }
  }

  Widget _buildPlaceholderPage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required int count,
    required String label,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: _primaryGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.black87, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildBarangCard(BarangModel item) {
    final bool isHabis = item.alertState == 'Stok Habis';
    final bool isMenipis = item.alertState == 'Menipis';
    final Color badgeColor = isHabis
        ? Colors.red
        : isMenipis
        ? Colors.orange
        : _primaryGreen;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF3F6F5),
                child: FotoBarang(image: item.image),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Harga: ${_formatRupiah(item.price)}',
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
          const SizedBox(height: 2),
          Text(
            'Jumlah: ${item.quantity} unit',
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              item.alertState,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _dropdownDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
